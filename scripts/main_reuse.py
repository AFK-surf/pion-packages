"""Decide on `push: main` whether CI jobs already passed in `merge_group`.

Fail-closed by design: any API error, missing/truncated response, retry
(`run_attempt != 1`), non-success conclusion, missing/unknown save-cache key,
or non-`push: main` context resolves to `false` (run the job as usual) and
exits 0 so transient API glitches do not turn `main` red.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from typing import Any, Callable

WORKFLOW_PATH = ".github/workflows/ci.yml"
DEFAULT_BRANCH_REF = "refs/heads/main"
CI_JOB_ID = "ci"
CI_JOB_NAME = "fmt, check, test and wasm32 (all packages)"
VALGRIND_KEY_LINE = 'echo "key=valgrind-debs-v1-${RUNNER_OS}-${RUNNER_ARCH}-${os_id}-${libc_ver}" >> "$GITHUB_OUTPUT"'

TARGET_JOBS: tuple[tuple[str, str, str], ...] = (
    ("skip_data_and_ctgrind", "data-and-ctgrind", "Data tables and crypto_accel ctgrind"),
    ("skip_interop_and_vectors", "interop-and-vectors", "Protocol interop and slow vectors"),
)

HASH_ENV_MAP: dict[str, str] = {
    "'scripts/unicode_ucd.py'": "HASH_UNICODE_UCD",
    "'packages/tzdb/tools/gen_tzdb.py'": "HASH_TZDB",
    "'packages/pinyin/tools/gen_pinyin.py'": "HASH_PINYIN",
    "'packages/quic/interop/go/go.sum', 'packages/quic/interop/pq/go.sum'": "HASH_QUIC_GO_SUM",
}

_SHA_RE = re.compile(r"^[0-9a-f]{40}$")
_SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
_REPO_RE = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$")
_SAFE_TOKEN_RE = re.compile(r"^[A-Za-z0-9._-]+$")
_EXPR_RE = re.compile(r"\$\{\{\s*(.*?)\s*\}\}")
_HASH_FILES_RE = re.compile(r"^hashFiles\((.*)\)$")
_JOB_HEADER_RE = re.compile(r"^  ([A-Za-z0-9_-]+):\s*(?:#.*)?$")

ApiGetter = Callable[[str], Any]


class ReuseError(Exception):
    """Fail-closed error carrying a short diagnostic reason."""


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
    # Strip unquoted trailing YAML comment (` # ...`).
    if " #" in val:
        val = val.split(" #", 1)[0].strip()
    elif val.startswith("#"):
        return ""
    return val


def extract_job_block(workflow_text: str, job_id: str) -> str:
    """Return the raw YAML text of `jobs.<job_id>` (2-space indented block)."""
    lines = workflow_text.splitlines()
    in_jobs = False
    start: int | None = None
    end = len(lines)
    for idx, line in enumerate(lines):
        if not in_jobs:
            if line.strip() == "jobs:" and not line.startswith(" "):
                in_jobs = True
            continue
        if line and not line[0].isspace() and not line.startswith("#"):
            if start is not None:
                end = idx
            break
        m = _JOB_HEADER_RE.match(line)
        if m:
            if start is not None:
                end = idx
                break
            if m.group(1) == job_id:
                start = idx + 1
    if start is None:
        raise ReuseError(f"job `{job_id}` not found in workflow")
    return "\n".join(lines[start:end])


def _split_job_steps(job_block: str) -> list[list[str]]:
    """Split a job block's `steps:` list into per-step line groups."""
    lines = job_block.splitlines()
    steps_idx: int | None = None
    steps_indent = 0
    for idx, line in enumerate(lines):
        stripped = line.lstrip(" ")
        indent = len(line) - len(stripped)
        if stripped == "steps:" or stripped.startswith("steps: #"):
            steps_idx = idx + 1
            steps_indent = indent
            break
    if steps_idx is None:
        raise ReuseError("job has no `steps:` block")

    step_groups: list[list[str]] = []
    cur: list[str] | None = None
    dash_indent: int | None = None
    for line in lines[steps_idx:]:
        stripped = line.lstrip(" ")
        if not stripped or stripped.startswith("#"):
            if cur is not None:
                cur.append(line)
            continue
        indent = len(line) - len(stripped)
        if indent <= steps_indent and not (indent == steps_indent and stripped.startswith("- ")):
            break
        if stripped.startswith("- ") and (dash_indent is None or indent == dash_indent):
            dash_indent = indent
            if cur is not None:
                step_groups.append(cur)
            cur = [line]
        elif cur is not None:
            cur.append(line)
    if cur is not None:
        step_groups.append(cur)
    return step_groups


def _extract_job_name(job_block: str, job_id: str) -> str:
    job_name = ""
    for line in job_block.splitlines():
        if line.startswith("    name:"):
            job_name = _unquote_yaml_scalar(line.split(":", 1)[1])
            break
    if not job_name or "${{" in job_name:
        raise ReuseError(f"job `{job_id}` has missing or dynamic `name:`")
    return job_name


def parse_job_name_and_save_keys(workflow_text: str, job_id: str) -> tuple[str, list[str], str]:
    """Extract `(job_name, raw_save_cache_keys, job_block)` for `job_id`.

    Fail-closed if the job uses combined `actions/cache@`, `setup-pion` with
    `mode: save`, or any `actions/cache/save@` step without a literal `with.key`.
    """
    job_block = extract_job_block(workflow_text, job_id)
    job_name = _extract_job_name(job_block, job_id)

    raw_keys: list[str] = []
    for step_lines in _split_job_steps(job_block):
        uses = ""
        mode_val = ""
        in_with = False
        with_indent = 0
        key_val: str | None = None
        for idx, line in enumerate(step_lines):
            stripped = line.lstrip(" ")
            indent = len(line) - len(stripped)
            body = stripped[2:].lstrip(" ") if idx == 0 and stripped.startswith("- ") else stripped
            eff_indent = indent + (len(stripped) - len(body)) if idx == 0 and stripped.startswith("- ") else indent
            if not body or body.startswith("#"):
                continue
            if in_with and eff_indent <= with_indent:
                in_with = False
            if body.startswith("uses:"):
                uses = _unquote_yaml_scalar(body.split(":", 1)[1])
            elif body == "with:" or body.startswith("with: #"):
                in_with = True
                with_indent = eff_indent
            elif in_with and body.startswith("key:"):
                if key_val is not None:
                    raise ReuseError(f"job `{job_id}` has duplicate `with.key` in cache save step")
                key_val = _unquote_yaml_scalar(body.split(":", 1)[1])
            elif in_with and body.startswith("mode:"):
                mode_val = _unquote_yaml_scalar(body.split(":", 1)[1])

        if uses.startswith("actions/cache@"):
            raise ReuseError(f"job `{job_id}` uses combined `{uses}` (unsupported)")
        if "setup-pion" in uses and mode_val == "save":
            raise ReuseError(f"job `{job_id}` saves Pion CAS via `{uses}` (unsupported)")
        if uses.startswith("actions/cache/save@"):
            if not key_val:
                raise ReuseError(f"job `{job_id}` has `actions/cache/save` step without literal `with.key`")
            raw_keys.append(key_val)
    return job_name, raw_keys, job_block


def resolve_cache_key(raw_key: str, job_block: str, env: dict[str, str]) -> str:
    """Resolve a workflow cache key template using runner/hash env vars strictly."""
    def replace_expr(match: re.Match[str]) -> str:
        expr = match.group(1).strip()
        if expr == "runner.os":
            val = env.get("RUNNER_OS", "")
            if not _SAFE_TOKEN_RE.match(val):
                raise ReuseError(f"invalid RUNNER_OS `{val}`")
            return val
        if expr == "runner.arch":
            val = env.get("RUNNER_ARCH", "")
            if not _SAFE_TOKEN_RE.match(val):
                raise ReuseError(f"invalid RUNNER_ARCH `{val}`")
            return val
        if expr == "steps.valgrind-key.outputs.key":
            if VALGRIND_KEY_LINE not in job_block:
                raise ReuseError("valgrind-key format changed in workflow")
            runner_os = env.get("RUNNER_OS", "")
            runner_arch = env.get("RUNNER_ARCH", "")
            os_id = env.get("OS_ID", "")
            libc_ver = env.get("LIBC_VER", "")
            for name, val in (
                ("RUNNER_OS", runner_os),
                ("RUNNER_ARCH", runner_arch),
                ("OS_ID", os_id),
                ("LIBC_VER", libc_ver),
            ):
                if not _SAFE_TOKEN_RE.match(val):
                    raise ReuseError(f"invalid {name} `{val}` for valgrind cache key")
            return f"valgrind-debs-v1-{runner_os}-{runner_arch}-{os_id}-{libc_ver}"
        hm = _HASH_FILES_RE.match(expr)
        if hm:
            arg = hm.group(1).strip()
            env_name = HASH_ENV_MAP.get(arg)
            if env_name is None:
                raise ReuseError(f"unknown hashFiles() arguments: `{arg}`")
            digest = env.get(env_name, "")
            if not _SHA256_RE.match(digest):
                raise ReuseError(f"missing or invalid {env_name} for hashFiles({arg})")
            return digest
        raise ReuseError(f"unsupported expression in cache key: `${{{{ {expr} }}}}`")

    resolved = _EXPR_RE.sub(replace_expr, raw_key)
    if not resolved or "${{" in resolved or "}}" in resolved or "\n" in resolved:
        raise ReuseError(f"unresolved cache key template: `{raw_key}`")
    return resolved


def make_github_getter(token: str, timeout_s: float = 10.0) -> ApiGetter:
    def get(path: str) -> Any:
        url = f"https://api.github.com/{path.lstrip('/')}"
        req = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "pion-packages-main-reuse",
            },
        )
        with urllib.request.urlopen(req, timeout=timeout_s) as resp:
            return json.loads(resp.read().decode("utf-8"))

    return get


def _cache_exists(repo: str, exact_key: str, get_json: ApiGetter, memo: dict[str, bool]) -> tuple[bool, str]:
    if exact_key in memo:
        return memo[exact_key], "cached"
    query = urllib.parse.urlencode({"key": exact_key, "ref": DEFAULT_BRANCH_REF, "per_page": 100})
    data = get_json(f"repos/{repo}/actions/caches?{query}")
    if not isinstance(data, dict):
        raise ReuseError(f"malformed cache response for `{exact_key}`")
    entries = data.get("actions_caches")
    total = data.get("total_count")
    if not isinstance(entries, list) or type(total) is not int:
        raise ReuseError(f"missing fields in cache response for `{exact_key}`")
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        if (
            entry.get("key") == exact_key
            and entry.get("ref") == DEFAULT_BRANCH_REF
            and type(entry.get("size_in_bytes")) is int
            and entry["size_in_bytes"] > 0
        ):
            memo[exact_key] = True
            return True, "present"
    if total > len(entries):
        memo[exact_key] = False
        return False, f"cache lookup truncated ({len(entries)}/{total}) for `{exact_key}`"
    memo[exact_key] = False
    return False, f"cache missing on {DEFAULT_BRANCH_REF}: `{exact_key}`"


def _fetch_merge_group_runs(
    repo: str,
    sha: str,
    get_json: ApiGetter,
    workflow_path: str = WORKFLOW_PATH,
) -> list[dict[str, Any]]:
    """Fetch first-pass `merge_group` runs for `sha`, newest `id` first.

    Does NOT filter `status=success`: a `merge_group` run may still be
    `in_progress` (conclusion `None`) while an individual job (such as `ci` or
    `data-and-ctgrind`) has already completed with `success`.
    """
    wf_name = os.path.basename(workflow_path)
    runs_query = urllib.parse.urlencode({"event": "merge_group", "head_sha": sha, "per_page": 100})
    runs_data = get_json(f"repos/{repo}/actions/workflows/{wf_name}/runs?{runs_query}")
    if not isinstance(runs_data, dict):
        raise ReuseError("malformed workflow_runs response")
    runs = runs_data.get("workflow_runs")
    runs_total = runs_data.get("total_count")
    if not isinstance(runs, list) or type(runs_total) is not int:
        raise ReuseError("missing fields in workflow_runs response")
    if runs_total > len(runs):
        raise ReuseError(f"workflow_runs truncated ({len(runs)}/{runs_total})")

    candidates = [
        r
        for r in runs
        if isinstance(r, dict)
        and r.get("event") == "merge_group"
        and r.get("head_sha") == sha
        and r.get("path") == workflow_path
        and type(r.get("id")) is int
        and r["id"] > 0
    ]
    candidates.sort(key=lambda r: r["id"], reverse=True)
    return candidates


def _check_run_eligibility(run: dict[str, Any]) -> tuple[bool, str]:
    run_id = run["id"]
    if not _is_exact_int(run.get("run_attempt"), 1):
        return False, f"merge_group run {run_id} run_attempt={run.get('run_attempt')!r} (must be 1)"
    status = run.get("status")
    conclusion = run.get("conclusion")
    if status == "completed" and conclusion == "success":
        return True, status
    if status == "in_progress" and conclusion is None:
        return True, status
    return False, f"merge_group run {run_id} status={status!r} conclusion={conclusion!r}"


def _fetch_run_jobs(
    repo: str,
    run_id: int,
    get_json: ApiGetter,
    memo: dict[int, list[dict[str, Any]]],
) -> list[dict[str, Any]]:
    if run_id in memo:
        return memo[run_id]
    jobs_data = get_json(f"repos/{repo}/actions/runs/{run_id}/jobs?per_page=100")
    if not isinstance(jobs_data, dict):
        raise ReuseError(f"malformed jobs response for run {run_id}")
    jobs = jobs_data.get("jobs")
    jobs_total = jobs_data.get("total_count")
    if not isinstance(jobs, list) or type(jobs_total) is not int:
        raise ReuseError(f"missing fields in jobs response for run {run_id}")
    if jobs_total > len(jobs):
        raise ReuseError(f"jobs list truncated ({len(jobs)}/{jobs_total}) for run {run_id}")
    memo[run_id] = jobs
    return jobs


def select_completed_job_run(
    candidate_runs: list[dict[str, Any]],
    repo: str,
    sha: str,
    job_name: str,
    get_json: ApiGetter,
    jobs_memo: dict[int, list[dict[str, Any]]],
) -> tuple[int, str]:
    """Return `(run_id, run_status)` for the newest eligible run where `job_name` succeeded.

    Fail-closed semantics across multiple runs (inspected newest `id` first):
    - If the newest run is not eligible (`run_attempt != 1`, failed/cancelled,
      or queued), stop immediately so an older passing run never masks it.
    - If an `in_progress` run has no job entry for `job_name` yet, continue to
      the next older eligible run (avoids letting a newly-spawned empty run
      shadow a completed run for the exact same `head_sha`).
    - If a `completed` run lacks `job_name`, or any run has duplicate entries
      for `job_name`, or the job is still running / failed / retried / mismatched
      SHA, stop immediately and raise `ReuseError`.
    """
    if not candidate_runs:
        raise ReuseError(f"no merge_group run for {sha}")

    for run in candidate_runs:
        run_id = run["id"]
        eligible, detail = _check_run_eligibility(run)
        if not eligible:
            raise ReuseError(detail)
        run_status = detail
        jobs = _fetch_run_jobs(repo, run_id, get_json, jobs_memo)
        matched_jobs = [j for j in jobs if isinstance(j, dict) and j.get("name") == job_name]
        if not matched_jobs:
            if run_status == "in_progress":
                continue
            raise ReuseError(f"expected 1 job named `{job_name}` in run {run_id}, found 0")
        if len(matched_jobs) != 1:
            raise ReuseError(f"expected 1 job named `{job_name}` in run {run_id}, found {len(matched_jobs)}")
        job = matched_jobs[0]
        if job.get("status") != "completed" or job.get("conclusion") != "success":
            raise ReuseError(
                f"job `{job_name}` in run {run_id} status={job.get('status')!r} conclusion={job.get('conclusion')!r}"
            )
        if not _is_exact_int(job.get("run_attempt"), 1):
            raise ReuseError(f"job `{job_name}` in run {run_id} run_attempt={job.get('run_attempt')!r} (must be 1)")
        if job.get("head_sha") != sha:
            raise ReuseError(f"job `{job_name}` in run {run_id} head_sha mismatch ({job.get('head_sha')!r} != {sha!r})")
        return run_id, run_status

    raise ReuseError(f"no merge_group run with completed `{job_name}` job for {sha}")


def select_reach_run(
    repo: str,
    sha: str,
    workflow_text: str,
    get_json: ApiGetter,
    workflow_path: str = WORKFLOW_PATH,
    job_id: str = CI_JOB_ID,
    expected_name: str = CI_JOB_NAME,
) -> tuple[int | None, str]:
    """Return `(run_id, reason)` for the `merge_group` run whose `ci` job succeeded."""
    if not _REPO_RE.match(repo):
        return None, f"invalid repo `{repo}`"
    if not _SHA_RE.match(sha):
        return None, f"invalid head_sha `{sha}`"
    try:
        job_name = _extract_job_name(extract_job_block(workflow_text, job_id), job_id)
        if job_name != expected_name:
            raise ReuseError(f"job `{job_id}` name changed (`{job_name}` != `{expected_name}`)")
        candidate_runs = _fetch_merge_group_runs(repo, sha, get_json, workflow_path=workflow_path)
        run_id, run_status = select_completed_job_run(candidate_runs, repo, sha, job_name, get_json, {})
        return run_id, f"selected merge_group run {run_id} (attempt 1, run={run_status}, job=`{job_name}` succeeded)"
    except (urllib.error.URLError, TimeoutError, OSError, ValueError, KeyError, TypeError, ReuseError) as exc:
        return None, str(exc)


def evaluate_reuse(
    env: dict[str, str],
    workflow_text: str,
    get_json: ApiGetter,
    workflow_path: str = WORKFLOW_PATH,
) -> tuple[dict[str, bool], dict[str, str]]:
    """Return `(skip_flags, reasons)` for all target jobs, fail-closed."""
    results = {out_key: False for out_key, _, _ in TARGET_JOBS}
    reasons = {out_key: "" for out_key, _, _ in TARGET_JOBS}

    def fail_all(reason: str) -> tuple[dict[str, bool], dict[str, str]]:
        for out_key, _, _ in TARGET_JOBS:
            results[out_key] = False
            reasons[out_key] = reason
        return results, reasons

    if env.get("GITHUB_EVENT_NAME") != "push" or env.get("GITHUB_REF") != DEFAULT_BRANCH_REF:
        return fail_all(
            f"not push to {DEFAULT_BRANCH_REF} (event={env.get('GITHUB_EVENT_NAME')!r}, ref={env.get('GITHUB_REF')!r})"
        )
    sha = env.get("GITHUB_SHA", "")
    if not _SHA_RE.match(sha):
        return fail_all(f"invalid GITHUB_SHA `{sha}`")
    repo = env.get("GITHUB_REPOSITORY", "")
    if not _REPO_RE.match(repo):
        return fail_all(f"invalid GITHUB_REPOSITORY `{repo}`")

    try:
        candidate_runs = _fetch_merge_group_runs(repo, sha, get_json, workflow_path=workflow_path)
    except (urllib.error.URLError, TimeoutError, OSError, ValueError, KeyError, TypeError, ReuseError) as exc:
        return fail_all(f"API error: {exc}")

    if not candidate_runs:
        return fail_all(f"no eligible first-attempt merge_group run for {sha}")

    jobs_memo: dict[int, list[dict[str, Any]]] = {}
    cache_memo: dict[str, bool] = {}
    for out_key, job_id, expected_name in TARGET_JOBS:
        try:
            job_name, raw_keys, job_block = parse_job_name_and_save_keys(workflow_text, job_id)
            if job_name != expected_name:
                raise ReuseError(f"job `{job_id}` name changed (`{job_name}` != `{expected_name}`)")
            run_id, run_status = select_completed_job_run(candidate_runs, repo, sha, job_name, get_json, jobs_memo)

            resolved_keys = [resolve_cache_key(k, job_block, env) for k in raw_keys]
            for exact_key in resolved_keys:
                ok, why = _cache_exists(repo, exact_key, get_json, cache_memo)
                if not ok:
                    raise ReuseError(why)

            results[out_key] = True
            reasons[out_key] = (
                f"reused merge_group run {run_id} (attempt 1, run={run_status}, {len(resolved_keys)} main cache(s) warm)"
            )
        except (urllib.error.URLError, TimeoutError, OSError, ValueError, KeyError, TypeError, ReuseError) as exc:
            results[out_key] = False
            reasons[out_key] = str(exc)

    return results, reasons


def _main_select_reach_run(argv: list[str], env: dict[str, str]) -> int:
    parser = argparse.ArgumentParser(prog="main_reuse.py --select-reach-run")
    parser.add_argument("--repo", required=True)
    parser.add_argument("--head-sha", required=True)
    args = parser.parse_args(argv)

    token = env.get("GITHUB_TOKEN") or env.get("GH_TOKEN") or ""
    if not token:
        print("missing GITHUB_TOKEN/GH_TOKEN", file=sys.stderr)
        return 0
    wf_path = env.get("CI_WORKFLOW_PATH", WORKFLOW_PATH)
    try:
        with open(wf_path, encoding="utf-8") as fh:
            workflow_text = fh.read()
    except OSError as exc:
        print(f"failed to read {wf_path}: {exc}", file=sys.stderr)
        return 0
    run_id, reason = select_reach_run(
        args.repo,
        args.head_sha,
        workflow_text,
        make_github_getter(token),
        workflow_path=WORKFLOW_PATH,
    )
    if run_id is not None:
        print(run_id)
        print(reason, file=sys.stderr)
    else:
        print(reason, file=sys.stderr)
    return 0


def main(argv: list[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    env = dict(os.environ)
    if args and args[0] == "--select-reach-run":
        return _main_select_reach_run(args[1:], env)

    wf_path = env.get("CI_WORKFLOW_PATH", WORKFLOW_PATH)
    results = {out_key: False for out_key, _, _ in TARGET_JOBS}
    reasons = {out_key: "uninitialized" for out_key, _, _ in TARGET_JOBS}

    token = env.get("GITHUB_TOKEN", "")
    if not token:
        reasons = {out_key: "missing GITHUB_TOKEN" for out_key, _, _ in TARGET_JOBS}
    else:
        try:
            with open(wf_path, encoding="utf-8") as fh:
                workflow_text = fh.read()
            results, reasons = evaluate_reuse(
                env,
                workflow_text,
                make_github_getter(token),
                workflow_path=WORKFLOW_PATH,
            )
        except OSError as exc:
            reasons = {out_key: f"failed to read {wf_path}: {exc}" for out_key, _, _ in TARGET_JOBS}

    out_path = env.get("GITHUB_OUTPUT", "")
    if out_path:
        with open(out_path, "a", encoding="utf-8") as fh:
            for out_key, _, _ in TARGET_JOBS:
                fh.write(f"{out_key}={'true' if results[out_key] else 'false'}\n")

    for out_key, job_id, _ in TARGET_JOBS:
        state = "skip" if results[out_key] else "run"
        msg = f"{job_id}: {state} ({reasons[out_key]})"
        print(msg if results[out_key] else f"::notice title=main-reuse::{msg}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
