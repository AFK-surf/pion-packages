"""Decide whether `sqlite-platforms.yml` can skip a PR or `push: main` run.

Confirmed-irrelevant PRs and single-commit `push: main` commits (where `PUSH_BEFORE == HEAD^1`
and no SQLite-relevant path changed, matching the workflow `paths:` filter semantics) skip
with zero GitHub API calls. Any unsafe or ambiguous state (`must_run`, including missing or
mismatched `PUSH_BEFORE`, non-2-parent PRs, missing manifests, git errors, or non-canonical
`pion.toml`) fails closed to `skip_all=false` with zero API calls and never enters PR reuse.
SQLite-relevant `push: main` commits skip only when an exact-tree first-attempt PR run passed
all 4 jobs AND the current 4-hour main CAS bucket is already warmed by a same-`PION_REV`
`push: main` run; otherwise all 4 jobs run to keep main green and CAS warm.
"""

from __future__ import annotations

import base64
from datetime import datetime, timedelta, timezone
import json
import os
import pathlib
import re
import subprocess
import sys
import time
from typing import Any, Callable
import urllib.error
import urllib.parse
import urllib.request

_SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(_SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(_SCRIPTS_DIR))

import ci_path_gate  # noqa: E402

SQLITE_WORKFLOW_PATH = ".github/workflows/sqlite-platforms.yml"
CI_WORKFLOW_PATH = ".github/workflows/ci.yml"
DEFAULT_BRANCH_REF = "refs/heads/main"

SQLITE_ROOT_PACKAGES: tuple[str, ...] = (
    "packages/sqlite",
    "packages/sqlite_storage",
    "packages/sqlite_sql",
    "packages/sqlite_crypto",
    "packages/sqlite_ext",
    "packages/sqlite_verify_core",
    "packages/sqlite/interop",
    "packages/sqlite/interop/adversarial_driver",
)

SQLITE_INFRA_FILES: frozenset[str] = frozenset({
    SQLITE_WORKFLOW_PATH,
    "scripts/ci_test_tmp.sh",
    "scripts/sqlite_main_reuse.py",
    "scripts/ci_path_gate.py",
    "scripts/run_sqlite_win_suite.py",
})

TARGET_JOB_IDS: tuple[str, ...] = (
    "linux-arm64",
    "windows-storage-and-lock",
    "windows-sqlite-even",
    "windows-sqlite-odd",
)

CAS_SLOTS: tuple[tuple[str, str], ...] = (
    ("sqlite-platforms", "linux-arm64"),
    ("sqlite-win-storage", "win32-x64"),
    ("sqlite-win-sqlite", "win32-x64"),
)

_SHA_RE = re.compile(r"^[0-9a-f]{40}$")
_REPO_RE = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")
_PION_REV_RE = re.compile(r"^  PION_REV: ([0-9a-f]{40})$", re.M)
_JOB_HEADER_RE = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")

ApiGetter = Callable[[str], Any]
GitInfoGetter = Callable[[], tuple[str, str, bool]]


class ReuseError(Exception):
    """Fail-closed error carrying a short diagnostic reason."""


class BudgetExceededError(ReuseError):
    """Raised immediately when the global API time budget is exhausted."""


def _is_exact_int(val: Any, expected: int) -> bool:
    return type(val) is int and val == expected


def _unquote_yaml_scalar(raw: str) -> str:
    val = raw.strip()
    if val.startswith(("'", '"')):
        quote = val[0]
        end = val.find(quote, 1)
        if end != -1:
            return val[1:end]
        return val
    if " #" in val:
        val = val.split(" #", 1)[0].strip()
    elif val.startswith("#"):
        return ""
    return val


def parse_job_names(workflow_text: str, job_ids: tuple[str, ...] = TARGET_JOB_IDS) -> list[str]:
    """Extract literal `jobs.<id>.name` strings for every target job."""
    lines = workflow_text.splitlines()
    in_jobs = False
    current_id: str | None = None
    found: dict[str, str] = {}
    for line in lines:
        if not in_jobs:
            if line.strip() == "jobs:" and not line.startswith(" "):
                in_jobs = True
            continue
        if line and not line[0].isspace() and not line.startswith("#"):
            break
        m = _JOB_HEADER_RE.match(line)
        if m:
            current_id = m.group(1)
            continue
        if current_id in job_ids and line.startswith("    name:"):
            if current_id in found:
                raise ReuseError(f"duplicate name for job `{current_id}`")
            name = _unquote_yaml_scalar(line.split(":", 1)[1])
            if not name or "${{" in name:
                raise ReuseError(f"job `{current_id}` has missing or dynamic name")
            found[current_id] = name
    missing = [jid for jid in job_ids if jid not in found]
    if missing:
        raise ReuseError(f"missing job name(s) in workflow: {', '.join(missing)}")
    return [found[jid] for jid in job_ids]


def parse_pion_rev(ci_workflow_text: str) -> str:
    matches = _PION_REV_RE.findall(ci_workflow_text)
    if len(matches) != 1:
        raise ReuseError(f"expected exactly 1 PION_REV in {CI_WORKFLOW_PATH}, found {len(matches)}")
    return matches[0]


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def bucket_info(now_utc: datetime) -> tuple[str, datetime]:
    """Return `(YYYY-MM-DD-hHH, bucket_start_utc)` for setup-pion's 4-hour UTC bucket."""
    utc = now_utc.astimezone(timezone.utc)
    start_hour = (utc.hour // 4) * 4
    start = datetime(utc.year, utc.month, utc.day, start_hour, 0, 0, tzinfo=timezone.utc)
    return f"{start.strftime('%Y-%m-%d')}-h{start_hour:02d}", start


def _parse_iso_utc(raw: str) -> datetime:
    if not isinstance(raw, str) or not raw:
        raise ReuseError(f"invalid timestamp {raw!r}")
    dt = datetime.fromisoformat(raw.replace("Z", "+00:00"))
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def default_git_info(repo_root: pathlib.Path | None = None) -> tuple[str, str, bool]:
    """Return `(head_tree, first_parent_sha, workflow_changed)` from local checkout."""
    git_prefix = ["git"] if repo_root is None else ["git", "-C", str(repo_root)]
    parents_out = subprocess.run(
        git_prefix + ["rev-list", "--parents", "-n", "1", "HEAD"],
        capture_output=True,
        text=True,
    )
    if parents_out.returncode != 0:
        raise ReuseError("failed to inspect HEAD parents")
    parts = parents_out.stdout.strip().split()
    if len(parts) != 2 or not _SHA_RE.match(parts[1]):
        raise ReuseError(f"expected exactly 1 parent on HEAD, got {len(parts) - 1}")
    parent_sha = parts[1]

    tree_out = subprocess.run(
        git_prefix + ["rev-parse", "HEAD^{tree}"],
        capture_output=True,
        text=True,
    )
    tree_sha = tree_out.stdout.strip()
    if tree_out.returncode != 0 or not _SHA_RE.match(tree_sha):
        raise ReuseError("failed to inspect HEAD tree")

    wf_diff = subprocess.run(
        git_prefix
        + [
            "diff",
            "--quiet",
            parent_sha,
            "HEAD",
            "--",
            SQLITE_WORKFLOW_PATH,
            "scripts/sqlite_main_reuse.py",
            "scripts/ci_path_gate.py",
            "scripts/run_sqlite_win_suite.py",
        ],
        capture_output=True,
    )
    if wf_diff.returncode not in (0, 1):
        raise ReuseError(f"workflow diff failed (rc={wf_diff.returncode})")
    return tree_sha, parent_sha, wf_diff.returncode == 1


def _git_head_parents(repo_root: pathlib.Path) -> list[str]:
    proc = subprocess.run(
        ["git", "-C", str(repo_root), "rev-list", "--parents", "-n", "1", "HEAD"],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise ReuseError(f"failed to inspect HEAD parents (rc={proc.returncode})")
    parts = proc.stdout.strip().split()
    if not parts or not _SHA_RE.match(parts[0]):
        raise ReuseError("malformed rev-list --parents output")
    parents = parts[1:]
    for sha in parents:
        if not _SHA_RE.match(sha):
            raise ReuseError(f"invalid parent sha `{sha}`")
    return parents


def evaluate_relevance(
    env: dict[str, str],
    repo_root: pathlib.Path,
    get_changed_files: Callable[[pathlib.Path], list[str]] | None = None,
    get_file_at_rev: Callable[[pathlib.Path, str, str], str] | None = None,
    get_parents: Callable[[pathlib.Path], list[str]] | None = None,
) -> tuple[str, str]:
    """Return `("irrelevant" | "relevant" | "must_run", reason)`; strictly fail-closed."""
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    if event == "pull_request":
        is_pr = True
    elif event == "push" and ref == DEFAULT_BRANCH_REF:
        is_pr = False
    else:
        return "must_run", f"event={event!r} ref={ref!r} always runs"

    changed_fn = ci_path_gate._git_changed_files if get_changed_files is None else get_changed_files
    show_fn = ci_path_gate._git_show_file if get_file_at_rev is None else get_file_at_rev
    parents_fn = _git_head_parents if get_parents is None else get_parents

    try:
        parents = parents_fn(repo_root)
        if is_pr:
            if len(parents) != 2:
                return "must_run", f"expected 2 parents on PR merge commit, got {len(parents)}"
        else:
            if len(parents) != 1:
                return "must_run", f"expected 1 parent on push:main commit, got {len(parents)}"
            push_before = env.get("PUSH_BEFORE", "")
            if not _SHA_RE.match(push_before) or push_before != parents[0]:
                return (
                    "must_run",
                    f"PUSH_BEFORE mismatch (before={push_before[:8] or '<missing>'}, parent={parents[0][:8]})",
                )

        changed = changed_fn(repo_root)
        sqlite_closure = ci_path_gate._union_closures(repo_root, SQLITE_ROOT_PACKAGES)
        relevant_reason: str | None = None

        for raw in changed:
            p = ci_path_gate._normalize_repo_path(raw)
            if p in SQLITE_INFRA_FILES or ci_path_gate._matches_any([p], sqlite_closure):
                if relevant_reason is None:
                    relevant_reason = f"matched {p}"
                continue
            if p == CI_WORKFLOW_PATH:
                before_ci = show_fn(repo_root, "HEAD^1", CI_WORKFLOW_PATH)
                after_ci = show_fn(repo_root, "HEAD", CI_WORKFLOW_PATH)
                try:
                    before_rev = parse_pion_rev(before_ci)
                    after_rev = parse_pion_rev(after_ci)
                except ReuseError as exc:
                    return "must_run", f"PION_REV check failed in {CI_WORKFLOW_PATH}: {exc}"
                if before_rev != after_rev and relevant_reason is None:
                    relevant_reason = f"PION_REV changed in {CI_WORKFLOW_PATH}"
                continue
            if p == ci_path_gate.ROOT_MANIFEST_PATH:
                before_toml = show_fn(repo_root, "HEAD^1", ci_path_gate.ROOT_MANIFEST_PATH)
                after_toml = show_fn(repo_root, "HEAD", ci_path_gate.ROOT_MANIFEST_PATH)
                targets = ci_path_gate.changed_root_manifest_targets(before_toml, after_toml)
                if targets is None:
                    return "must_run", "root pion.toml global/unrecognized change"
                if ci_path_gate._matches_any_or_parent(sorted(targets), sqlite_closure):
                    if relevant_reason is None:
                        relevant_reason = "root pion.toml touched SQLite closure"
                continue

        if relevant_reason is not None:
            return "relevant", relevant_reason
        return "irrelevant", "no SQLite-relevant paths changed (ignoring unrelated pion.toml / non-PION_REV ci.yml edits)"
    except (ci_path_gate.GateError, ReuseError, subprocess.SubprocessError, OSError, ValueError, TypeError) as exc:
        return "must_run", f"relevance check error: {exc}"


def make_github_getter(
    token: str,
    timeout_s: float = 10.0,
    budget_s: float = 25.0,
    clock: Callable[[], float] = time.monotonic,
    opener: Callable[..., Any] = urllib.request.urlopen,
) -> ApiGetter:
    deadline = clock() + budget_s

    def get(path: str) -> Any:
        remaining = deadline - clock()
        if remaining <= 0:
            raise BudgetExceededError("API request budget exhausted")
        req_timeout = max(0.5, min(timeout_s, remaining))
        url = f"https://api.github.com/{path.lstrip('/')}"
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-sqlite-main-reuse",
            },
        )
        with opener(req, timeout=req_timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))

    return get


def _require_all_jobs_succeeded(
    get_json: ApiGetter,
    repo: str,
    run_id: int,
    expected_sha: str,
    job_names: list[str],
    require_attempt_one: bool,
) -> None:
    jobs_data = get_json(f"repos/{repo}/actions/runs/{run_id}/jobs?per_page=100")
    if not isinstance(jobs_data, dict):
        raise ReuseError(f"malformed jobs response for run {run_id}")
    jobs = jobs_data.get("jobs")
    total = jobs_data.get("total_count")
    if not isinstance(jobs, list) or type(total) is not int:
        raise ReuseError(f"missing fields in jobs response for run {run_id}")
    if total > len(jobs):
        raise ReuseError(f"jobs list truncated ({len(jobs)}/{total}) for run {run_id}")

    for name in job_names:
        matched = [j for j in jobs if isinstance(j, dict) and j.get("name") == name]
        if len(matched) != 1:
            raise ReuseError(f"expected 1 job named `{name}` in run {run_id}, found {len(matched)}")
        job = matched[0]
        if job.get("status") != "completed" or job.get("conclusion") != "success":
            raise ReuseError(f"job `{name}` in run {run_id} not successful ({job.get('status')}/{job.get('conclusion')})")
        if job.get("head_sha") != expected_sha:
            raise ReuseError(f"job `{name}` head_sha mismatch in run {run_id}")
        if require_attempt_one and not _is_exact_int(job.get("run_attempt"), 1):
            raise ReuseError(f"job `{name}` run_attempt={job.get('run_attempt')!r} in run {run_id}")


def _fetch_pion_rev_at_ref(get_json: ApiGetter, repo: str, ref: str) -> str:
    doc = get_json(f"repos/{repo}/contents/{CI_WORKFLOW_PATH}?ref={urllib.parse.quote(ref, safe='')}")
    if not isinstance(doc, dict) or doc.get("encoding") != "base64" or not isinstance(doc.get("content"), str):
        raise ReuseError(f"malformed contents response for {CI_WORKFLOW_PATH} at {ref}")
    raw = base64.b64decode(doc["content"]).decode("utf-8")
    return parse_pion_rev(raw)


def _check_bucket_warm(
    get_json: ApiGetter,
    repo: str,
    sha: str,
    current_run_id: int | None,
    pion_rev: str,
    job_names: list[str],
    bucket_tag: str,
    bucket_start: datetime,
) -> tuple[bool, str]:
    query = urllib.parse.urlencode(
        {"event": "push", "branch": "main", "status": "success", "per_page": 30}
    )
    runs_data = get_json(f"repos/{repo}/actions/workflows/sqlite-platforms.yml/runs?{query}")
    if not isinstance(runs_data, dict):
        return False, "malformed push workflow_runs response"
    runs = runs_data.get("workflow_runs")
    if not isinstance(runs, list):
        return False, "missing workflow_runs in push response"

    bucket_end = bucket_start + timedelta(hours=4)
    warmer_id: int | None = None
    for run in runs:
        if not isinstance(run, dict):
            continue
        rid = run.get("id")
        rsha = run.get("head_sha")
        if (
            type(rid) is not int
            or rid == current_run_id
            or not isinstance(rsha, str)
            or not _SHA_RE.match(rsha)
            or rsha == sha
            or run.get("event") != "push"
            or run.get("status") != "completed"
            or run.get("conclusion") != "success"
            or run.get("path") != SQLITE_WORKFLOW_PATH
        ):
            continue
        try:
            created = _parse_iso_utc(run.get("created_at", ""))
            if not (bucket_start <= created < bucket_end):
                continue
            _require_all_jobs_succeeded(get_json, repo, rid, rsha, job_names, require_attempt_one=False)
            if _fetch_pion_rev_at_ref(get_json, repo, rsha) != pion_rev:
                continue
        except BudgetExceededError:
            raise
        except (urllib.error.URLError, TimeoutError, OSError, ValueError, KeyError, TypeError, ReuseError):
            continue
        warmer_id = rid
        break

    if warmer_id is None:
        return False, f"no prior full push:main run in bucket {bucket_tag} for PION_REV {pion_rev[:8]}"

    for slot, platform in CAS_SLOTS:
        prefix = f"pion-packages-cas-{slot}-{platform}-"
        cq = urllib.parse.urlencode({"key": prefix, "ref": DEFAULT_BRANCH_REF, "per_page": 100})
        data = get_json(f"repos/{repo}/actions/caches?{cq}")
        if not isinstance(data, dict):
            return False, f"malformed caches response for slot {slot}"
        entries = data.get("actions_caches")
        total = data.get("total_count")
        if not isinstance(entries, list) or type(total) is not int:
            return False, f"missing fields in caches response for slot {slot}"
        hit = any(
            isinstance(entry, dict)
            and entry.get("ref") == DEFAULT_BRANCH_REF
            and isinstance(entry.get("key"), str)
            and entry["key"].startswith(prefix)
            and entry["key"].endswith(f"-{bucket_tag}")
            and type(entry.get("size_in_bytes")) is int
            and entry["size_in_bytes"] > 0
            for entry in entries
        )
        if not hit:
            if total > len(entries):
                return False, f"cache lookup truncated ({len(entries)}/{total}) for slot {slot}"
            return False, f"main CAS cold for slot {slot} in bucket {bucket_tag}"

    return True, f"bucket {bucket_tag} warmed by push:main run {warmer_id} (3 CAS slots present)"


def evaluate_reuse(
    env: dict[str, str],
    sqlite_workflow_text: str,
    ci_workflow_text: str,
    get_json: ApiGetter,
    get_git_info: GitInfoGetter | None = None,
    now_utc: datetime | None = None,
    check_relevance: Callable[[dict[str, str], pathlib.Path], tuple[str, str]] | None = None,
    repo_root: pathlib.Path | None = None,
) -> tuple[bool, str]:
    """Return `(skip_all, reason)`, always fail-closed."""
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    rel_fn = evaluate_relevance if check_relevance is None else check_relevance
    root = pathlib.Path(".") if repo_root is None else repo_root
    git_info_fn = (lambda: default_git_info(root)) if get_git_info is None else get_git_info

    rel_status, rel_reason = rel_fn(env, root)
    if rel_status == "must_run":
        return False, f"must run: {rel_reason}"

    if event == "pull_request":
        if rel_status == "irrelevant":
            return True, f"irrelevant PR: {rel_reason}"
        return False, f"SQLite-relevant PR: {rel_reason}"

    if event != "push" or ref != DEFAULT_BRANCH_REF:
        return False, f"not push to {DEFAULT_BRANCH_REF}"

    if rel_status == "irrelevant":
        return True, f"irrelevant main push: {rel_reason}"

    sha = env.get("GITHUB_SHA", "")
    if not _SHA_RE.match(sha):
        return False, f"invalid GITHUB_SHA `{sha}`"
    repo = env.get("GITHUB_REPOSITORY", "")
    if not _REPO_RE.match(repo):
        return False, f"invalid GITHUB_REPOSITORY `{repo}`"

    current_run_id: int | None = None
    raw_run_id = env.get("GITHUB_RUN_ID", "")
    if raw_run_id.isdigit():
        current_run_id = int(raw_run_id)

    try:
        job_names = parse_job_names(sqlite_workflow_text)
        pion_rev = parse_pion_rev(ci_workflow_text)
        head_tree, parent_sha, wf_changed = git_info_fn()
        if wf_changed:
            return False, f"{SQLITE_WORKFLOW_PATH} changed in commit"

        pulls = get_json(f"repos/{repo}/commits/{sha}/pulls")
        if not isinstance(pulls, list) or not pulls:
            return False, f"no associated pull request for {sha}"

        matched_pr_run: tuple[int, int] | None = None
        last_reason = "no matching pull_request run with identical base and tree"
        for pr in pulls:
            if not isinstance(pr, dict):
                continue
            pr_num = pr.get("number")
            base = pr.get("base") or {}
            head = pr.get("head") or {}
            pr_head_sha = head.get("sha", "")
            if (
                type(pr_num) is not int
                or base.get("ref") != "main"
                or base.get("sha") != parent_sha
                or not isinstance(pr_head_sha, str)
                or not _SHA_RE.match(pr_head_sha)
            ):
                continue
            commit_doc = get_json(f"repos/{repo}/git/commits/{pr_head_sha}")
            pr_tree = ((commit_doc.get("tree") if isinstance(commit_doc, dict) else None) or {}).get("sha", "")
            if pr_tree != head_tree:
                last_reason = f"PR #{pr_num} tree mismatch ({pr_tree[:8]} != {head_tree[:8]})"
                continue

            runs_query = urllib.parse.urlencode(
                {"event": "pull_request", "head_sha": pr_head_sha, "status": "success", "per_page": 100}
            )
            runs_data = get_json(f"repos/{repo}/actions/workflows/sqlite-platforms.yml/runs?{runs_query}")
            if not isinstance(runs_data, dict):
                last_reason = f"malformed workflow_runs response for PR #{pr_num}"
                continue
            runs = runs_data.get("workflow_runs")
            runs_total = runs_data.get("total_count")
            if not isinstance(runs, list) or type(runs_total) is not int:
                last_reason = f"missing fields in workflow_runs for PR #{pr_num}"
                continue
            if runs_total > len(runs):
                last_reason = f"workflow_runs truncated ({len(runs)}/{runs_total}) for PR #{pr_num}"
                continue

            candidates = [
                r for r in runs
                if isinstance(r, dict)
                and r.get("event") == "pull_request"
                and r.get("head_sha") == pr_head_sha
                and r.get("status") == "completed"
                and r.get("conclusion") == "success"
                and _is_exact_int(r.get("run_attempt"), 1)
                and r.get("path") == SQLITE_WORKFLOW_PATH
                and type(r.get("id")) is int
            ]
            if not candidates:
                last_reason = f"no successful first-attempt pull_request run for PR #{pr_num} ({pr_head_sha[:8]})"
                continue

            run_id = max(r["id"] for r in candidates)
            try:
                _require_all_jobs_succeeded(get_json, repo, run_id, pr_head_sha, job_names, require_attempt_one=True)
            except ReuseError as exc:
                last_reason = str(exc)
                continue
            matched_pr_run = (pr_num, run_id)
            break

        if matched_pr_run is None:
            return False, last_reason

        now = _utc_now() if now_utc is None else now_utc
        bucket_tag, bucket_start = bucket_info(now)
        warm, warm_reason = _check_bucket_warm(
            get_json, repo, sha, current_run_id, pion_rev, job_names, bucket_tag, bucket_start
        )
        if not warm:
            return False, warm_reason

        pr_num, run_id = matched_pr_run
        return True, f"reused PR #{pr_num} run {run_id} (exact base+tree, attempt 1, all 4 jobs green; {warm_reason})"
    except (urllib.error.URLError, TimeoutError, OSError, ValueError, KeyError, TypeError, ReuseError) as exc:
        return False, f"API/git error: {exc}"


def main(argv: list[str] | None = None) -> int:
    _ = argv
    env = dict(os.environ)
    repo_root = pathlib.Path(env.get("REPO_ROOT", ".")).resolve()
    sqlite_wf = pathlib.Path(env.get("SQLITE_WORKFLOW_PATH") or (repo_root / SQLITE_WORKFLOW_PATH))
    ci_wf = pathlib.Path(env.get("CI_WORKFLOW_PATH") or (repo_root / CI_WORKFLOW_PATH))

    skip_all = False
    reason = "uninitialized"
    event = env.get("GITHUB_EVENT_NAME", "")
    ref = env.get("GITHUB_REF", "")
    rel_status, rel_reason = evaluate_relevance(env, repo_root)

    if rel_status == "must_run":
        skip_all = False
        reason = f"must run: {rel_reason}"
    elif event == "pull_request":
        if rel_status == "irrelevant":
            skip_all = True
            reason = f"irrelevant PR: {rel_reason}"
        else:
            skip_all = False
            reason = f"SQLite-relevant PR: {rel_reason}"
    elif event == "push" and ref == DEFAULT_BRANCH_REF:
        if rel_status == "irrelevant":
            skip_all = True
            reason = f"irrelevant main push: {rel_reason}"
        else:
            token = env.get("GITHUB_TOKEN", "")
            if not token:
                reason = "missing GITHUB_TOKEN"
            else:
                try:
                    sqlite_text = sqlite_wf.read_text(encoding="utf-8")
                    ci_text = ci_wf.read_text(encoding="utf-8")
                    skip_all, reason = evaluate_reuse(
                        env,
                        sqlite_text,
                        ci_text,
                        make_github_getter(token),
                        check_relevance=lambda _e, _r: (rel_status, rel_reason),
                        repo_root=repo_root,
                    )
                except OSError as exc:
                    reason = f"failed to read workflow file: {exc}"
    else:
        reason = f"not push to {DEFAULT_BRANCH_REF}"

    out_path = env.get("GITHUB_OUTPUT", "")
    if out_path:
        with open(out_path, "a", encoding="utf-8") as fh:
            fh.write(f"skip_all={'true' if skip_all else 'false'}\n")

    msg = f"sqlite-platforms: {'skip' if skip_all else 'run'} ({reason})"
    print(msg if skip_all else f"::notice title=sqlite-main-reuse::{msg}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
