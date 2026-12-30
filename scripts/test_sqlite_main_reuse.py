"""Unit tests for scripts/sqlite_main_reuse.py."""

from __future__ import annotations

import base64
from datetime import datetime, timezone
import http.client
import io
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock
import urllib.error
import urllib.parse
import zipfile

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
REPO_ROOT = SCRIPTS_DIR.parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import sqlite_main_reuse  # noqa: E402

REPO = "AFK-surf/pion-packages"
MAIN_SHA = "1" * 40
PARENT_SHA = "2" * 40
PR_HEAD_SHA = "3" * 40
PREV_SHA = "4" * 40
TREE_SHA = "5" * 40
OTHER_SHA = "6" * 40
SCOPE_HASH = "a" * 64
OTHER_SCOPE_HASH = "b" * 64
PR_RUN_ID = 9001
FB_RUN_ID = 9002
PREV_RUN_ID = 8001
CUR_RUN_ID = 9999
ARTIFACT_ID = 7001
ORACLE_ARM64_ART_ID = 7901
ORACLE_WIN_ART_ID = 7902
ORACLE_ARM64_HASH = "0123456789ab"
ORACLE_WIN_HASH = "fedcba987654"
ORACLE_ARM64_ART_NAME = "sqlite-oracle-key-linux-arm64"
ORACLE_WIN_ART_NAME = "sqlite-oracle-key-windows-x64"
ORACLE_ARM64_KEY = f"sqlite-oracle-v1-Linux-ARM64-3550000-c3408626159420e3-{ORACLE_ARM64_HASH}"
ORACLE_WIN_KEY = f"sqlite-oracle-v1-Windows-X64-3550000-c3408626159420e3-{ORACLE_WIN_HASH}"
NOW_UTC = datetime(2026, 12, 26, 14, 30, 0, tzinfo=timezone.utc)
BUCKET = "2026-12-26-h12"

SQLITE_WF = REPO_ROOT / ".github" / "workflows" / "sqlite-platforms.yml"
CI_WF = REPO_ROOT / ".github" / "workflows" / "ci.yml"
PION_REV = sqlite_main_reuse.parse_pion_rev(CI_WF.read_text(encoding="utf-8"))
JOB_NAMES = [
    "SQLite Linux ARM64 (unit + C interop)",
    "SQLite Windows x86_64 (sqlite_storage + 2-process lock/kill)",
    "SQLite Windows x86_64 (sqlite suite A)",
    "SQLite Windows x86_64 (sqlite suite B)",
]


def base_env(**overrides: str) -> dict[str, str]:
    env = {
        "GITHUB_EVENT_NAME": "push",
        "GITHUB_REF": "refs/heads/main",
        "GITHUB_SHA": MAIN_SHA,
        "GITHUB_REPOSITORY": REPO,
        "GITHUB_RUN_ID": str(CUR_RUN_ID),
        "PUSH_BEFORE": PARENT_SHA,
    }
    env.update(overrides)
    return env


def make_job(name: str, sha: str, **overrides: object) -> dict[str, object]:
    job: dict[str, object] = {
        "name": name,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "head_sha": sha,
    }
    job.update(overrides)
    return job


def make_proof_zip(
    text: str | bytes,
    filename: str = "proof.txt",
    extra_entries: list[tuple[str, bytes]] | None = None,
    external_attr: int = 0o100644 << 16,
) -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        info = zipfile.ZipInfo(filename)
        info.external_attr = external_attr
        raw = text.encode("ascii") if isinstance(text, str) else text
        zf.writestr(info, raw)
        if extra_entries:
            for extra_name, extra_data in extra_entries:
                zf.writestr(extra_name, extra_data)
    return buf.getvalue()


def make_pr_run(run_id: int, head_sha: str, **overrides: object) -> dict[str, object]:
    pr_num = overrides.pop("pr_num", 783)
    base_ref = overrides.pop("base_ref", "main")
    base_repo_url = overrides.pop("base_repo_url", f"https://api.github.com/repos/{REPO}")
    run: dict[str, object] = {
        "id": run_id,
        "event": "pull_request",
        "head_sha": head_sha,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "path": ".github/workflows/sqlite-platforms.yml",
        "head_repository": {"full_name": REPO},
        "pull_requests": [
            {
                "number": pr_num,
                "head": {"sha": head_sha},
                "base": {"ref": base_ref, "repo": {"url": base_repo_url}},
            }
        ],
    }
    run.update(overrides)
    return run


def make_artifact(
    artifact_id: int = ARTIFACT_ID,
    name: str = "sqlite-scope-proof",
    expired: bool = False,
    size_in_bytes: int = 256,
) -> dict[str, object]:
    return {
        "id": artifact_id,
        "name": name,
        "expired": expired,
        "size_in_bytes": size_in_bytes,
    }


def make_oracle_key_zip(
    text: str | bytes,
    filename: str = "oracle-key.txt",
    extra_entries: list[tuple[str, bytes]] | None = None,
    external_attr: int = 0o100644 << 16,
) -> bytes:
    return make_proof_zip(text, filename=filename, extra_entries=extra_entries, external_attr=external_attr)


def make_oracle_key_artifacts(
    arm_id: int = ORACLE_ARM64_ART_ID,
    win_id: int = ORACLE_WIN_ART_ID,
) -> list[dict[str, object]]:
    return [
        make_artifact(arm_id, name=ORACLE_ARM64_ART_NAME, size_in_bytes=128),
        make_artifact(win_id, name=ORACLE_WIN_ART_NAME, size_in_bytes=128),
    ]


def default_oracle_bytes(
    arm_id: int = ORACLE_ARM64_ART_ID,
    win_id: int = ORACLE_WIN_ART_ID,
    arm_key: str = ORACLE_ARM64_KEY,
    win_key: str = ORACLE_WIN_KEY,
) -> dict[int, bytes]:
    return {
        arm_id: make_oracle_key_zip(f"{arm_key}\n"),
        win_id: make_oracle_key_zip(f"{win_key}\n"),
    }


def find_workflow_path_coverage_errors(repo_root: pathlib.Path, workflow_text: str) -> list[str]:
    closure = sqlite_main_reuse._sqlite_closure(repo_root)
    sections: dict[str, list[str]] = {}
    cur_event: str | None = None
    in_paths = False
    for raw_line in workflow_text.splitlines():
        if raw_line in ("  push:", "  pull_request:"):
            cur_event = raw_line.strip().rstrip(":")
            sections[cur_event] = []
            in_paths = False
            continue
        if cur_event is not None:
            if raw_line.startswith("  ") and not raw_line.startswith("    "):
                cur_event = None
                in_paths = False
                continue
            if raw_line.strip() == "paths:":
                in_paths = True
                continue
            if in_paths:
                stripped = raw_line.strip()
                if stripped.startswith("- "):
                    val = stripped[2:].strip().strip("'\"")
                    sections[cur_event].append(val)
                elif stripped:
                    in_paths = False

    errors: list[str] = []
    for event in ("push", "pull_request"):
        if event not in sections:
            errors.append(f"missing {event} section")
            continue
        entries = sections[event]
        if not entries:
            errors.append(f"empty paths list for {event}")
            continue
        if "pion.lock" not in entries:
            errors.append(f"{event}.paths missing pion.lock")
        prefixes = {
            e[:-3]
            for e in entries
            if not e.startswith("!") and e.endswith("/**")
        }
        exclusions = {
            e[1:-3] if e[1:].endswith("/**") else e[1:]
            for e in entries
            if e.startswith("!")
        }
        for pkg_dir in sorted(closure):
            if not sqlite_main_reuse.ci_path_gate._matches_any([pkg_dir], prefixes):
                errors.append(f"{event}.paths missing recursive SQLite closure dir: {pkg_dir}")
            if sqlite_main_reuse.ci_path_gate._matches_any([pkg_dir], exclusions):
                errors.append(f"{event}.paths excludes SQLite closure dir: {pkg_dir}")
    return errors


def make_api(
    *,
    pulls: list[dict[str, object]] | None = None,
    pr_tree: str = TREE_SHA,
    pr_runs: list[dict[str, object]] | None = None,
    pr_runs_total: int | None = None,
    fb_runs: list[dict[str, object]] | None = None,
    pr_jobs: list[dict[str, object]] | None = None,
    jobs_by_run: dict[int, list[dict[str, object]]] | None = None,
    artifacts_by_run: dict[int, list[dict[str, object]]] | None = None,
    artifacts_total_by_run: dict[int, int] | None = None,
    push_runs: list[dict[str, object]] | None = None,
    prev_jobs: list[dict[str, object]] | None = None,
    prev_pion_rev: str = PION_REV,
    warm_slots: set[str] | None = None,
    oracle_keys: dict[str, dict[str, object]] | None = None,
    oracle_total_override: int | None = None,
    compare_resp: dict[str, object] | None = None,
    cache_bucket: str = BUCKET,
    cache_size: int = 1024,
    cache_total_override: int | None = None,
    fail_on: str | None = None,
):
    pulls_list = (
        [
            {
                "number": 783,
                "base": {"ref": "main", "sha": PARENT_SHA},
                "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
            }
        ]
        if pulls is None
        else pulls
    )
    pr_runs_list = [make_pr_run(PR_RUN_ID, PR_HEAD_SHA)] if pr_runs is None else pr_runs
    fb_runs_list = [] if fb_runs is None else fb_runs
    pr_jobs_list = [make_job(n, PR_HEAD_SHA) for n in JOB_NAMES] if pr_jobs is None else pr_jobs
    push_runs_list = (
        [
            {
                "id": PREV_RUN_ID,
                "event": "push",
                "head_sha": PREV_SHA,
                "status": "completed",
                "conclusion": "success",
                "run_attempt": 1,
                "path": ".github/workflows/sqlite-platforms.yml",
                "created_at": "2026-12-26T12:10:00Z",
            }
        ]
        if push_runs is None
        else push_runs
    )
    prev_jobs_list = [make_job(n, PREV_SHA) for n in JOB_NAMES] if prev_jobs is None else prev_jobs
    slots = {slot for slot, _ in sqlite_main_reuse.CAS_SLOTS} if warm_slots is None else warm_slots
    artifacts_map = (
        {PR_RUN_ID: make_oracle_key_artifacts()}
        if artifacts_by_run is None
        else artifacts_by_run
    )
    oracle_map = (
        {
            ORACLE_ARM64_KEY: {"ref": "refs/heads/main", "size_in_bytes": 1024},
            ORACLE_WIN_KEY: {"ref": "refs/heads/main", "size_in_bytes": 1024},
        }
        if oracle_keys is None
        else oracle_keys
    )

    def get(path: str):
        if fail_on and fail_on in path:
            raise urllib.error.URLError("boom")
        parsed = urllib.parse.urlsplit(path)
        qs = urllib.parse.parse_qs(parsed.query)
        if "/compare/" in parsed.path:
            if compare_resp is not None:
                return compare_resp
            return {
                "status": "ahead",
                "total_commits": 2,
                "files": [{"filename": "packages/sqlite/src/lib.pion"}, {"filename": "README.md"}],
            }
        if parsed.path.endswith(f"/commits/{MAIN_SHA}/pulls"):
            return pulls_list
        if parsed.path.endswith(f"/git/commits/{PR_HEAD_SHA}"):
            return {"tree": {"sha": pr_tree}}
        if parsed.path.endswith("/actions/workflows/sqlite-platforms.yml/runs"):
            event = qs.get("event", [""])[0]
            if event == "pull_request":
                if "head_sha" in qs:
                    return {
                        "total_count": len(pr_runs_list) if pr_runs_total is None else pr_runs_total,
                        "workflow_runs": pr_runs_list,
                    }
                return {"total_count": max(100, len(fb_runs_list)), "workflow_runs": fb_runs_list}
            if event == "push":
                return {"total_count": len(push_runs_list), "workflow_runs": push_runs_list}
        if "/actions/runs/" in parsed.path and parsed.path.endswith("/artifacts"):
            rid = int(parsed.path.split("/actions/runs/", 1)[1].split("/", 1)[0])
            arts = artifacts_map.get(rid, [])
            total = (artifacts_total_by_run or {}).get(rid, len(arts))
            return {"total_count": total, "artifacts": arts}
        if "/actions/runs/" in parsed.path and parsed.path.endswith("/jobs"):
            rid = int(parsed.path.split("/actions/runs/", 1)[1].split("/", 1)[0])
            if jobs_by_run and rid in jobs_by_run:
                jl = jobs_by_run[rid]
                return {"total_count": len(jl), "jobs": jl}
            if rid == PR_RUN_ID:
                return {"total_count": len(pr_jobs_list), "jobs": pr_jobs_list}
            if rid == PREV_RUN_ID:
                return {"total_count": len(prev_jobs_list), "jobs": prev_jobs_list}
        if parsed.path.endswith("/contents/.github/workflows/ci.yml"):
            text = f"env:\n  PION_REV: {prev_pion_rev}\n"
            return {"encoding": "base64", "content": base64.b64encode(text.encode()).decode()}
        if parsed.path.endswith("/actions/caches"):
            key_prefix = qs.get("key", [""])[0]
            entries = []
            for slot, plat in sqlite_main_reuse.CAS_SLOTS:
                full = f"pion-packages-cas-{slot}-{plat}-0123456789abcdef-none-{cache_bucket}"
                if slot in slots and full.startswith(key_prefix):
                    entries.append({"key": full, "ref": "refs/heads/main", "size_in_bytes": cache_size})
            for full_key, meta in oracle_map.items():
                if full_key.startswith(key_prefix):
                    item: dict[str, object] = {
                        "key": full_key,
                        "ref": meta.get("ref", "refs/heads/main"),
                        "size_in_bytes": meta.get("size_in_bytes", 1024),
                    }
                    if "created_at" in meta:
                        item["created_at"] = meta["created_at"]
                    if "last_accessed_at" in meta:
                        item["last_accessed_at"] = meta["last_accessed_at"]
                    entries.append(item)
            override = cache_total_override
            if key_prefix.startswith("sqlite-oracle-") and oracle_total_override is not None:
                override = oracle_total_override
            return {
                "total_count": len(entries) if override is None else override,
                "actions_caches": entries,
            }
        raise AssertionError(f"unexpected API call: {path}")

    return get


def make_bytes_map(mapping: dict[int, bytes]):
    def get_bytes(path: str, max_bytes: int) -> bytes:
        aid = int(path.split("/actions/artifacts/", 1)[1].split("/", 1)[0])
        data = mapping[aid]
        if len(data) > max_bytes:
            raise sqlite_main_reuse.ReuseError(f"artifact zip exceeds {max_bytes} bytes")
        return data

    return get_bytes


def _git_init_repo(repo: pathlib.Path, pion_toml: str, files: dict[str, str]) -> str:
    subprocess.run(["git", "init", "-q", str(repo)], check=True)
    subprocess.run(["git", "-C", str(repo), "config", "user.email", "t@example.com"], check=True)
    subprocess.run(["git", "-C", str(repo), "config", "user.name", "t"], check=True)
    (repo / "pion.toml").write_text(pion_toml, encoding="utf-8")
    for rel, content in files.items():
        target = repo / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")
    subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
    subprocess.run(["git", "-C", str(repo), "commit", "-qm", "init"], check=True)
    return subprocess.run(
        ["git", "-C", str(repo), "rev-parse", "HEAD"],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()


def _minimal_sqlite_files(extra: dict[str, str] | None = None) -> dict[str, str]:
    files: dict[str, str] = {}
    for pkg in sqlite_main_reuse.SQLITE_ROOT_PACKAGES:
        files[f"{pkg}/pion.toml"] = '[package]\nname = "x"\n'
    files["packages/sqlite/src/lib.pion"] = "fn main() {}\n"
    files["packages/other/pion.toml"] = '[package]\nname = "other"\n'
    files["packages/other/src/lib.pion"] = "fn other() {}\n"
    for infra in sqlite_main_reuse.SQLITE_INFRA_FILES:
        files[infra] = "# infra\n"
    files[".github/workflows/ci.yml"] = f"env:\n  PION_REV: {PION_REV}\n"
    if extra:
        files.update(extra)
    return files


def _minimal_root_toml(
    *,
    members: list[str] | None = None,
    deps: list[tuple[str, str]] | None = None,
    reg_url: str = "https://github.com/AFK-surf/pion-packages.git",
) -> str:
    m_list = members if members is not None else ["packages/sqlite", "packages/other"]
    d_list = (
        deps
        if deps is not None
        else [("sqlite", "packages/sqlite"), ("other", "packages/other")]
    )
    lines = ["[workspace]", "members = ["]
    for m in m_list:
        lines.append(f'  "{m}",')
    lines.append("]")
    lines.append("[workspace.dependencies]")
    for k, v in d_list:
        lines.append(f'{k} = {{ path = "{v}" }}')
    lines.append("[registry]")
    lines.append(f'url = "{reg_url}"')
    return "\n".join(lines) + "\n"


class _FakeResponse:
    def __init__(self, body: bytes, status: int = 200, headers: dict[str, str] | None = None):
        self._bio = io.BytesIO(body)
        self.status = status
        self.headers = headers or {}

    def read(self, n: int = -1) -> bytes:
        return self._bio.read(n)

    def __enter__(self):
        return self

    def __exit__(self, *_exc):
        return False


class SqliteMainReuseTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.sqlite_wf = SQLITE_WF.read_text(encoding="utf-8")
        cls.ci_wf = CI_WF.read_text(encoding="utf-8")

    def _eval(
        self,
        env=None,
        api=None,
        git_info=(TREE_SHA, PARENT_SHA, False),
        get_bytes=None,
        scope_hash=SCOPE_HASH,
        check_relevance=None,
    ):
        return sqlite_main_reuse.evaluate_reuse(
            base_env() if env is None else env,
            self.sqlite_wf,
            self.ci_wf,
            make_api() if api is None else api,
            lambda: git_info,
            now_utc=NOW_UTC,
            check_relevance=(lambda _e, _r: ("relevant", "test-relevant")) if check_relevance is None else check_relevance,
            get_bytes=make_bytes_map(default_oracle_bytes()) if get_bytes is None else get_bytes,
            get_scope_hash=lambda _r, _c: scope_hash,
        )

    def test_exact_pr_match_and_warm_bucket_skips(self) -> None:
        skip, reason = self._eval()
        self.assertTrue(skip, reason)
        self.assertIn("reused PR #783 run 9001", reason)
        self.assertIn("exact base+tree", reason)
        self.assertIn("3 CAS slots present", reason)
        self.assertIn("2 exact oracle caches present", reason)
        self.assertIn(BUCKET, reason)

    def test_concurrent_unrelated_merge_same_scope_hash_skips(self) -> None:
        # PR was based on an older main SHA and has a different full tree SHA,
        # but its sqlite-scope-proof matches main's HEAD scope hash.
        proof = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        artifact_list_calls: list[str] = []
        base_api = make_api(
            pulls=[
                {
                    "number": 783,
                    "base": {"ref": "main", "sha": "8" * 40},
                    "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                }
            ],
            pr_tree="9" * 40,
            artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID), *make_oracle_key_artifacts()]},
        )

        def counting_api(path: str):
            if "/artifacts?" in path:
                artifact_list_calls.append(path)
            return base_api(path)

        skip, reason = self._eval(
            api=counting_api,
            get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof), **default_oracle_bytes()}),
        )
        self.assertTrue(skip, reason)
        self.assertIn("scope proof", reason)
        self.assertIn("reused PR #783 run 9001", reason)
        self.assertEqual(len(artifact_list_calls), 1)

    def test_cross_pr_sqlite_change_scope_hash_mismatch_runs(self) -> None:
        proof = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, OTHER_SCOPE_HASH)
        api = make_api(
            pulls=[
                {
                    "number": 783,
                    "base": {"ref": "main", "sha": "8" * 40},
                    "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                }
            ],
            pr_tree="9" * 40,
            artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
        )
        skip, reason = self._eval(api=api, get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof)}))
        self.assertFalse(skip)
        self.assertIn("scope_hash mismatch", reason)

    def test_mismatch_base_tree_or_workflow_edit_runs(self) -> None:
        skip, _ = self._eval(api=make_api(pr_tree="9" * 40))
        self.assertFalse(skip)
        skip, _ = self._eval(
            api=make_api(
                pulls=[
                    {
                        "number": 783,
                        "base": {"ref": "main", "sha": "8" * 40},
                        "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                    }
                ]
            )
        )
        self.assertFalse(skip)
        skip, _ = self._eval(git_info=(TREE_SHA, PARENT_SHA, True))
        self.assertFalse(skip)

    def test_mq_batch_push_disables_exact_tree_and_reuses_via_scope_proof(self) -> None:
        batch_env = base_env(PUSH_BEFORE="7" * 40)
        status, reason = sqlite_main_reuse.evaluate_relevance(
            batch_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["README.md"],
            get_parents=lambda _: [PARENT_SHA],
        )
        self.assertEqual(status, "relevant")
        self.assertIn("PUSH_BEFORE mismatch; require PR reuse proof", reason)

        # Even when base.sha == parent_sha and pr_tree == head_tree, exact tree match
        # is forbidden when PUSH_BEFORE != parent_sha.
        skip_no_proof, _ = self._eval(env=batch_env, api=make_api())
        self.assertFalse(skip_no_proof)

        # With a valid scope proof, MQ batch push reuses the green PR run.
        proof = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        api = make_api(artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID), *make_oracle_key_artifacts()]})
        skip_with_proof, reason = self._eval(
            env=batch_env,
            api=api,
            get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof), **default_oracle_bytes()}),
        )
        self.assertTrue(skip_with_proof, reason)
        self.assertIn("scope proof", reason)

        # Compare API reporting protected workflow change, rename, non-ahead, or truncation fails closed.
        bad_compares = [
            {"status": "ahead", "total_commits": 2, "files": [{"filename": ".github/workflows/sqlite-platforms.yml"}]},
            {"status": "ahead", "total_commits": 2, "files": [{"filename": "scripts/moved.py", "previous_filename": "scripts/sqlite_main_reuse.py"}]},
            {"status": "diverged", "total_commits": 2, "files": [{"filename": "README.md"}]},
            {"status": "ahead", "total_commits": 251, "files": [{"filename": "README.md"}]},
            {"status": "ahead", "total_commits": 2, "files": [{"filename": f"f{i}.txt"} for i in range(300)]},
            {"status": "ahead", "total_commits": 2, "files": "not-a-list"},
        ]
        for cmp_body in bad_compares:
            with self.subTest(compare=cmp_body.get("status"), commits=cmp_body.get("total_commits"), nfiles=len(cmp_body["files"]) if isinstance(cmp_body["files"], list) else "bad"):
                bad_api = make_api(
                    artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
                    compare_resp=cmp_body,
                )
                skip_bad, _ = self._eval(
                    env=batch_env,
                    api=bad_api,
                    get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof)}),
                )
                self.assertFalse(skip_bad)

        # Compare API error fails closed.
        skip_cmp_err, _ = self._eval(
            env=batch_env,
            api=make_api(artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]}, fail_on="/compare/"),
            get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof)}),
        )
        self.assertFalse(skip_cmp_err)

    def test_mq_batch_push_local_history_detects_earlier_workflow_edit(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td) / "repo"
            repo.mkdir()
            before_sha = _git_init_repo(repo, _minimal_root_toml(), _minimal_sqlite_files())

            # First commit in batch modifies sqlite-platforms.yml.
            (repo / ".github/workflows/sqlite-platforms.yml").write_text("# modified wf\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "wf edit"], check=True)

            # Second (tip) commit only modifies README.md, so HEAD^1..HEAD looks clean.
            (repo / "README.md").write_text("docs only\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "docs"], check=True)
            head_sha = subprocess.run(
                ["git", "-C", str(repo), "rev-parse", "HEAD"],
                check=True,
                capture_output=True,
                text=True,
            ).stdout.strip()
            parent_sha = subprocess.run(
                ["git", "-C", str(repo), "rev-parse", "HEAD^1"],
                check=True,
                capture_output=True,
                text=True,
            ).stdout.strip()
            head_tree = subprocess.run(
                ["git", "-C", str(repo), "rev-parse", "HEAD^{tree}"],
                check=True,
                capture_output=True,
                text=True,
            ).stdout.strip()

            def no_api(path: str):
                raise AssertionError(f"unexpected API call when local batch diff detects wf change: {path}")

            skip, reason = sqlite_main_reuse.evaluate_reuse(
                base_env(GITHUB_SHA=head_sha, PUSH_BEFORE=before_sha),
                self.sqlite_wf,
                self.ci_wf,
                no_api,
                lambda: (head_tree, parent_sha, False),
                now_utc=NOW_UTC,
                check_relevance=lambda _e, _r: ("relevant", "PUSH_BEFORE mismatch; require PR reuse proof"),
                repo_root=repo,
                get_scope_hash=lambda _r, _c: SCOPE_HASH,
            )
            self.assertFalse(skip)
            self.assertIn("protected workflow file changed", reason)

            # Diverged local PUSH_BEFORE (not an ancestor of HEAD) fails closed with 0 API calls.
            subprocess.run(["git", "-C", str(repo), "checkout", "--orphan", "other-root"], check=True, capture_output=True)
            (repo / "README.md").write_text("other root\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "orphan"], check=True)
            orphan_sha = subprocess.run(
                ["git", "-C", str(repo), "rev-parse", "HEAD"],
                check=True,
                capture_output=True,
                text=True,
            ).stdout.strip()
            subprocess.run(["git", "-C", str(repo), "checkout", "-q", head_sha], check=True)
            skip_div, reason_div = sqlite_main_reuse.evaluate_reuse(
                base_env(GITHUB_SHA=head_sha, PUSH_BEFORE=orphan_sha),
                self.sqlite_wf,
                self.ci_wf,
                no_api,
                lambda: (head_tree, parent_sha, False),
                now_utc=NOW_UTC,
                check_relevance=lambda _e, _r: ("relevant", "PUSH_BEFORE mismatch; require PR reuse proof"),
                repo_root=repo,
                get_scope_hash=lambda _r, _c: SCOPE_HASH,
            )
            self.assertFalse(skip_div)
            self.assertIn("not an ancestor", reason_div)

    def test_candidate_run_requires_main_base_and_primary_pr_number(self) -> None:
        proof = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        bad_runs = [
            ("empty_prs", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[])),
            ("missing_prs", {k: v for k, v in make_pr_run(PR_RUN_ID, PR_HEAD_SHA).items() if k != "pull_requests"}),
            ("non_main_base", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, base_ref="release/1.0")),
            (
                "mixed_main_and_release",
                make_pr_run(
                    PR_RUN_ID,
                    PR_HEAD_SHA,
                    pull_requests=[
                        {"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main", "repo": {"url": f"https://api.github.com/repos/{REPO}"}}},
                        {"number": 784, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "release/1.0", "repo": {"url": f"https://api.github.com/repos/{REPO}"}}},
                    ],
                ),
            ),
            ("wrong_base_repo_url", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, base_repo_url="https://api.github.com/repos/evil/pion-packages")),
            ("spoofed_base_repo_url", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, base_repo_url=f"https://api.github.com/repos/evil/{REPO}")),
            ("base_repo_missing", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main"}}])),
            ("base_repo_none", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main", "repo": None}}])),
            ("base_repo_empty", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main", "repo": {}}}])),
            ("base_repo_id_only", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main", "repo": {"id": 1}}}])),
            ("base_repo_null_fields", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": PR_HEAD_SHA}, "base": {"ref": "main", "repo": {"full_name": None, "url": None}}}])),
            ("head_sha_mismatch_in_prs", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pull_requests=[{"number": 783, "head": {"sha": OTHER_SHA}, "base": {"ref": "main", "repo": {"url": f"https://api.github.com/repos/{REPO}"}}}])),
            ("wrong_pr_number_primary", make_pr_run(PR_RUN_ID, PR_HEAD_SHA, pr_num=999)),
        ]
        for label, bad_run in bad_runs:
            with self.subTest(case=label):
                # In primary pass every case above must be rejected.
                fb = [] if label == "wrong_pr_number_primary" else [bad_run]
                api = make_api(
                    pr_runs=[bad_run],
                    fb_runs=fb,
                    artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID), *make_oracle_key_artifacts()]},
                )
                skip, _ = self._eval(
                    api=api,
                    get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof), **default_oracle_bytes()}),
                )
                self.assertFalse(skip, f"{label} unexpectedly allowed reuse")

        # In fallback pass, valid base.ref=="main" same-repo run is accepted regardless of PR number.
        fb_run = make_pr_run(FB_RUN_ID, OTHER_SHA, pr_num=555)
        fb_proof = sqlite_main_reuse.format_scope_proof(FB_RUN_ID, OTHER_SHA, SCOPE_HASH)
        fb_api = make_api(
            pulls=[],
            fb_runs=[fb_run],
            jobs_by_run={FB_RUN_ID: [make_job(n, OTHER_SHA) for n in JOB_NAMES]},
            artifacts_by_run={FB_RUN_ID: [make_artifact(7555), *make_oracle_key_artifacts()]},
        )
        skip_fb, reason_fb = self._eval(
            env=base_env(PUSH_BEFORE="7" * 40),
            api=fb_api,
            get_bytes=make_bytes_map({7555: make_proof_zip(fb_proof), **default_oracle_bytes()}),
        )
        self.assertTrue(skip_fb, reason_fb)

    def test_repo_url_matches_requires_positive_evidence(self) -> None:
        for bad in (
            None,
            {},
            {"id": 1},
            {"full_name": None, "url": None},
            {"full_name": ""},
            {"url": ""},
            {"full_name": "evil/repo"},
            {"url": f"https://api.github.com/repos/evil/{REPO}"},
            {"full_name": REPO, "url": "https://api.github.com/repos/evil/other"},
            {"full_name": "evil/other", "url": f"https://api.github.com/repos/{REPO}"},
        ):
            with self.subTest(repo_obj=bad):
                self.assertFalse(sqlite_main_reuse._repo_url_matches(bad, REPO))

        for good in (
            {"full_name": REPO},
            {"url": f"https://api.github.com/repos/{REPO}"},
            {"full_name": REPO, "url": f"https://api.github.com/repos/{REPO}"},
        ):
            with self.subTest(repo_obj=good):
                self.assertTrue(sqlite_main_reuse._repo_url_matches(good, REPO))

    def test_mq_batch_push_fallback_scans_recent_runs_with_cap_and_dedup(self) -> None:
        # HEAD's commit is an unrelated PR with no sqlite-platforms run;
        # fallback scans recent successful PR runs and finds FB_RUN_ID.
        fb_sha = "c" * 40
        fb_proof = sqlite_main_reuse.format_scope_proof(FB_RUN_ID, fb_sha, SCOPE_HASH)
        fork_run = make_pr_run(9010, "d" * 40, head_repository={"full_name": "evil/pion-packages"})
        missing_repo_run = make_pr_run(9011, "e" * 40, head_repository=None)
        retry_run = make_pr_run(9012, "f" * 40, run_attempt=2)
        fb_run = make_pr_run(FB_RUN_ID, fb_sha)
        # First 4 same-repo runs have wrong scope hashes; 5th (FB_RUN_ID) hits.
        wrong_runs = [make_pr_run(9100 + i, f"{i:040x}") for i in range(4)]
        # A 6th valid run must not be consulted when capped at 5 artifacts.
        sixth_run = make_pr_run(9200, "9" * 40)

        artifacts_by_run = {
            9100 + i: [make_artifact(7100 + i)] for i in range(4)
        }
        artifacts_by_run[FB_RUN_ID] = [make_artifact(7200), *make_oracle_key_artifacts()]
        artifacts_by_run[9200] = [make_artifact(7300), *make_oracle_key_artifacts()]

        bytes_map = {
            7100 + i: make_proof_zip(
                sqlite_main_reuse.format_scope_proof(9100 + i, f"{i:040x}", OTHER_SCOPE_HASH)
            )
            for i in range(4)
        }
        bytes_map[7200] = make_proof_zip(fb_proof)
        bytes_map[7300] = make_proof_zip(
            sqlite_main_reuse.format_scope_proof(9200, "9" * 40, SCOPE_HASH)
        )
        bytes_map.update(default_oracle_bytes())

        # Case 1: 5th same-repo artifact matches -> reuse succeeds.
        seen_job_runs: list[int] = []
        base_api = make_api(
            pulls=[],
            fb_runs=[fork_run, missing_repo_run, retry_run, *wrong_runs, fb_run, sixth_run],
            jobs_by_run={FB_RUN_ID: [make_job(n, fb_sha) for n in JOB_NAMES]},
            artifacts_by_run=artifacts_by_run,
        )

        def tracking_api(path: str):
            parsed_path = urllib.parse.urlsplit(path).path
            if "/actions/runs/" in parsed_path and parsed_path.endswith("/jobs"):
                rid = int(parsed_path.split("/actions/runs/", 1)[1].split("/", 1)[0])
                seen_job_runs.append(rid)
            return base_api(path)

        skip, reason = self._eval(
            env=base_env(PUSH_BEFORE="7" * 40),
            api=tracking_api,
            get_bytes=make_bytes_map(bytes_map),
        )
        self.assertTrue(skip, reason)
        self.assertIn(f"run {FB_RUN_ID}", reason)
        self.assertIn("recent-run scope proof", reason)
        # CAS warm check runs first (warmer job), then matched fallback run jobs.
        self.assertEqual(seen_job_runs, [PREV_RUN_ID, FB_RUN_ID])

        # Case 2: 5 wrong same-repo runs before sixth_run -> cap stops before 6th.
        extra_wrong = make_pr_run(9104, f"{4:040x}")
        artifacts_by_run[9104] = [make_artifact(7104)]
        bytes_map[7104] = make_proof_zip(
            sqlite_main_reuse.format_scope_proof(9104, f"{4:040x}", OTHER_SCOPE_HASH)
        )
        base_api_cap = make_api(
            pulls=[],
            fb_runs=[*wrong_runs, extra_wrong, sixth_run],
            artifacts_by_run=artifacts_by_run,
        )
        checked_art_runs: list[int] = []

        def cap_api(path: str):
            if "/actions/runs/" in path and "/artifacts?" in path:
                rid = int(path.split("/actions/runs/", 1)[1].split("/", 1)[0])
                checked_art_runs.append(rid)
            return base_api_cap(path)

        skip_cap, _ = self._eval(
            env=base_env(PUSH_BEFORE="7" * 40),
            api=cap_api,
            get_bytes=make_bytes_map(bytes_map),
        )
        self.assertFalse(skip_cap)
        self.assertEqual(len(checked_art_runs), 5)
        self.assertNotIn(9200, checked_art_runs)

        # Case 3: run already inspected in primary pass is deduplicated in fallback.
        primary_calls: list[int] = []
        pr_api = make_api(
            pr_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA)],
            fb_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA)],
            pr_tree="9" * 40,
            artifacts_by_run={PR_RUN_ID: []},
        )

        def dedup_api(path: str):
            if "/actions/runs/" in path and "/artifacts?" in path:
                rid = int(path.split("/actions/runs/", 1)[1].split("/", 1)[0])
                primary_calls.append(rid)
            return pr_api(path)

        skip_dedup, _ = self._eval(api=dedup_api, get_bytes=make_bytes_map({}))
        self.assertFalse(skip_dedup)
        self.assertEqual(primary_calls, [PR_RUN_ID])

        # Case 4: fallback matching proof still rejected if a job had attempt 2.
        bad_fb_api = make_api(
            pulls=[],
            fb_runs=[fb_run],
            jobs_by_run={FB_RUN_ID: [make_job(n, fb_sha, run_attempt=2 if i == 3 else 1) for i, n in enumerate(JOB_NAMES)]},
            artifacts_by_run={FB_RUN_ID: [make_artifact(7200)]},
        )
        skip_bad_fb, reason_bad_fb = self._eval(
            env=base_env(PUSH_BEFORE="7" * 40),
            api=bad_fb_api,
            get_bytes=make_bytes_map({7200: make_proof_zip(fb_proof)}),
        )
        self.assertFalse(skip_bad_fb)
        self.assertIn("run_attempt=2", reason_bad_fb)

    def test_fork_pr_rejected_in_primary_and_fallback(self) -> None:
        proof = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        # Fork in pulls head.repo.
        for bad_repo in ({"full_name": "attacker/pion-packages"}, None):
            with self.subTest(head_repo=bad_repo):
                api = make_api(
                    pulls=[
                        {
                            "number": 783,
                            "base": {"ref": "main", "sha": PARENT_SHA},
                            "head": {"sha": PR_HEAD_SHA, "repo": bad_repo},
                        }
                    ],
                    fb_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA, head_repository=bad_repo)],
                    artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
                )
                skip, _ = self._eval(api=api, get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof)}))
                self.assertFalse(skip)

        # Same-repo PR metadata, but run's head_repository is a fork.
        api_fork_run = make_api(
            pr_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA, head_repository={"full_name": "attacker/pion-packages"})],
            fb_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA, head_repository={"full_name": "attacker/pion-packages"})],
            artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
        )
        skip, _ = self._eval(api=api_fork_run, get_bytes=make_bytes_map({ARTIFACT_ID: make_proof_zip(proof)}))
        self.assertFalse(skip)

    def test_parse_scope_proof_zip_rejects_malformed_and_mismatched(self) -> None:
        good = sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        ok, _ = sqlite_main_reuse.parse_scope_proof_zip(make_proof_zip(good), PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        self.assertTrue(ok)
        # Also accepts without trailing newline.
        ok, _ = sqlite_main_reuse.parse_scope_proof_zip(make_proof_zip(good.rstrip("\n")), PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        self.assertTrue(ok)

        bad_cases = [
            ("empty_zip", b""),
            ("corrupt_zip", b"not a zip"),
            ("oversize_zip", b"x" * (sqlite_main_reuse.MAX_PROOF_ZIP_BYTES + 1)),
            ("traversal_parent", make_proof_zip(good, filename="../proof.txt")),
            ("traversal_sub", make_proof_zip(good, filename="sub/proof.txt")),
            ("traversal_abs", make_proof_zip(good, filename="/proof.txt")),
            ("wrong_filename", make_proof_zip(good, filename="other.txt")),
            ("extra_file", make_proof_zip(good, extra_entries=[("extra.txt", b"x")])),
            ("symlink_mode", make_proof_zip(good, external_attr=0o120777 << 16)),
            ("dir_entry", make_proof_zip(good, filename="proof.txt/")),
            ("oversize_decompressed", make_proof_zip(b"a" * (sqlite_main_reuse.MAX_PROOF_TEXT_BYTES + 1))),
            ("empty_file", make_proof_zip(b"")),
            ("non_ascii", make_proof_zip(b"v1 9001 \xff\n")),
            ("crlf", make_proof_zip(good.rstrip("\n") + "\r\n")),
            ("extra_line", make_proof_zip(good + "extra\n")),
            ("double_newline", make_proof_zip(good + "\n")),
            ("leading_zero_run_id", make_proof_zip(f"v1 0{PR_RUN_ID} {PR_HEAD_SHA} {SCOPE_HASH}\n")),
            ("wrong_version", make_proof_zip(f"v2 {PR_RUN_ID} {PR_HEAD_SHA} {SCOPE_HASH}\n")),
            ("wrong_run_id", make_proof_zip(sqlite_main_reuse.format_scope_proof(PR_RUN_ID + 1, PR_HEAD_SHA, SCOPE_HASH))),
            ("wrong_head_sha", make_proof_zip(sqlite_main_reuse.format_scope_proof(PR_RUN_ID, OTHER_SHA, SCOPE_HASH))),
            ("wrong_scope_hash", make_proof_zip(sqlite_main_reuse.format_scope_proof(PR_RUN_ID, PR_HEAD_SHA, OTHER_SCOPE_HASH))),
        ]
        for label, payload in bad_cases:
            with self.subTest(case=label):
                ok, reason = sqlite_main_reuse.parse_scope_proof_zip(payload, PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
                self.assertFalse(ok, f"{label} unexpectedly passed: {reason}")

        # Encrypted entry rejected (set GPBF bit 0 in local and central headers).
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as zf:
            zf.writestr("proof.txt", good.encode("ascii"))
        enc_bytes = bytearray(buf.getvalue())
        self.assertEqual(enc_bytes[0:4], b"PK\x03\x04")
        enc_bytes[6] |= 0x01
        cd_off = enc_bytes.find(b"PK\x01\x02")
        self.assertGreater(cd_off, 0)
        enc_bytes[cd_off + 8] |= 0x01
        ok, reason = sqlite_main_reuse.parse_scope_proof_zip(bytes(enc_bytes), PR_RUN_ID, PR_HEAD_SHA, SCOPE_HASH)
        self.assertFalse(ok)
        self.assertIn("encrypted", reason)

        # Duplicate, expired, oversized, or truncated artifact metadata rejected.
        art_bad_cases = [
            ([make_artifact(1), make_artifact(2)], None),
            ([make_artifact(1, expired=True)], None),
            ([make_artifact(1, size_in_bytes=sqlite_main_reuse.MAX_PROOF_ZIP_BYTES + 1)], None),
            ([make_artifact(1, size_in_bytes=0)], None),
            ([make_artifact(1)], 2),
        ]
        for arts, total in art_bad_cases:
            with self.subTest(arts=arts, total=total):
                api = make_api(
                    pulls=[
                        {
                            "number": 783,
                            "base": {"ref": "main", "sha": "8" * 40},
                            "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                        }
                    ],
                    artifacts_by_run={PR_RUN_ID: arts},
                    artifacts_total_by_run=None if total is None else {PR_RUN_ID: total},
                )
                skip, _ = self._eval(api=api, get_bytes=make_bytes_map({1: make_proof_zip(good), 2: make_proof_zip(good)}))
                self.assertFalse(skip)

    def test_cross_host_redirect_strips_auth_and_blocks_http(self) -> None:
        seen: list[tuple[str, str | None, str | None]] = []

        def fake_opener(req, timeout: float):
            _ = timeout
            seen.append((req.full_url, req.get_header("Authorization"), req.get_header("X-github-api-version")))
            if len(seen) == 1:
                raise urllib.error.HTTPError(
                    req.full_url,
                    302,
                    "Found",
                    {"Location": "https://storage.example.test/artifact.zip"},
                    io.BytesIO(b""),
                )
            if len(seen) == 2:
                # Redirecting back to api.github.com must NOT restore Authorization.
                raise urllib.error.HTTPError(
                    req.full_url,
                    302,
                    "Found",
                    {"Location": "https://api.github.com/final.zip"},
                    io.BytesIO(b""),
                )
            return _FakeResponse(b"ok-zip", headers={"Content-Length": "6"})

        _get_json, get_bytes = sqlite_main_reuse.make_github_client("secret-tok", opener=fake_opener)
        data = get_bytes("repos/a/b/actions/artifacts/1/zip", 1024)
        self.assertEqual(data, b"ok-zip")
        self.assertEqual(len(seen), 3)
        self.assertEqual(seen[0][1], "Bearer secret-tok")
        self.assertIsNone(seen[1][1])
        self.assertIsNone(seen[1][2])
        self.assertIsNone(seen[2][1])
        self.assertIsNone(seen[2][2])

        # Downgrade to http:// rejected.
        def http_redirect(req, timeout: float):
            _ = timeout
            raise urllib.error.HTTPError(
                req.full_url, 302, "Found", {"Location": "http://storage.example.test/a.zip"}, io.BytesIO(b"")
            )

        _, gb_http = sqlite_main_reuse.make_github_client("secret-tok", opener=http_redirect)
        with self.assertRaises(sqlite_main_reuse.ReuseError):
            gb_http("repos/a/b/actions/artifacts/1/zip", 1024)

        # Userinfo in redirect URL rejected.
        def userinfo_redirect(req, timeout: float):
            _ = timeout
            raise urllib.error.HTTPError(
                req.full_url, 302, "Found", {"Location": "https://u:p@storage.example.test/a.zip"}, io.BytesIO(b"")
            )

        _, gb_ui = sqlite_main_reuse.make_github_client("secret-tok", opener=userinfo_redirect)
        with self.assertRaises(sqlite_main_reuse.ReuseError):
            gb_ui("repos/a/b/actions/artifacts/1/zip", 1024)

        # Redirect loop rejected.
        def loop_redirect(req, timeout: float):
            _ = timeout
            raise urllib.error.HTTPError(
                req.full_url, 302, "Found", {"Location": "https://api.github.com/again"}, io.BytesIO(b"")
            )

        _, gb_loop = sqlite_main_reuse.make_github_client("secret-tok", opener=loop_redirect)
        with self.assertRaises(sqlite_main_reuse.ReuseError):
            gb_loop("repos/a/b/actions/artifacts/1/zip", 1024)

        # Oversized Content-Length rejected.
        def big_cl(req, timeout: float):
            _ = (req, timeout)
            return _FakeResponse(b"x", headers={"Content-Length": "99999"})

        _, gb_cl = sqlite_main_reuse.make_github_client("secret-tok", opener=big_cl)
        with self.assertRaises(sqlite_main_reuse.ReuseError):
            gb_cl("repos/a/b/actions/artifacts/1/zip", 1024)

        # Oversized body without Content-Length rejected.
        def big_body(req, timeout: float):
            _ = (req, timeout)
            return _FakeResponse(b"x" * 1025)

        _, gb_body = sqlite_main_reuse.make_github_client("secret-tok", opener=big_body)
        with self.assertRaises(sqlite_main_reuse.ReuseError):
            gb_body("repos/a/b/actions/artifacts/1/zip", 1024)

    def test_attempt_2_or_skipped_or_failed_job_runs(self) -> None:
        skip, _ = self._eval(api=make_api(pr_runs=[make_pr_run(PR_RUN_ID, PR_HEAD_SHA, run_attempt=2)]))
        self.assertFalse(skip)
        bad_jobs = [make_job(n, PR_HEAD_SHA, run_attempt=2 if i == 0 else 1) for i, n in enumerate(JOB_NAMES)]
        skip, _ = self._eval(api=make_api(pr_jobs=bad_jobs))
        self.assertFalse(skip)
        skipped_jobs = [make_job(n, PR_HEAD_SHA, conclusion="skipped" if i == 2 else "success") for i, n in enumerate(JOB_NAMES)]
        skip, _ = self._eval(api=make_api(pr_jobs=skipped_jobs))
        self.assertFalse(skip)

    def test_cold_bucket_pion_rev_bump_missing_cas_or_oracle_cache_runs(self) -> None:
        # Prior push:main run before 12:00Z bucket boundary or in a later bucket.
        for bad_ts in ("2026-12-26T11:59:59Z", "2026-12-26T16:00:00Z"):
            with self.subTest(created_at=bad_ts):
                skip, _ = self._eval(
                    api=make_api(
                        push_runs=[
                            {
                                "id": PREV_RUN_ID,
                                "event": "push",
                                "head_sha": PREV_SHA,
                                "status": "completed",
                                "conclusion": "success",
                                "run_attempt": 1,
                                "path": ".github/workflows/sqlite-platforms.yml",
                                "created_at": bad_ts,
                            }
                        ]
                    )
                )
                self.assertFalse(skip)
        # Prior push:main run used a different PION_REV.
        skip, _ = self._eval(api=make_api(prev_pion_rev="a" * 40))
        self.assertFalse(skip)
        # Prior push:main run itself skipped a job.
        prev_skipped = [make_job(n, PREV_SHA, conclusion="skipped" if i == 1 else "success") for i, n in enumerate(JOB_NAMES)]
        skip, _ = self._eval(api=make_api(prev_jobs=prev_skipped))
        self.assertFalse(skip)
        # One CAS slot missing or wrong bucket or zero bytes; must fail before any PR/artifact scan.
        for bad_cas in (
            {"warm_slots": {"sqlite-platforms", "sqlite-win-storage"}},
            {"cache_bucket": "2026-12-26-h08"},
            {"cache_size": 0},
        ):
            with self.subTest(bad_cas=bad_cas):
                called_paths: list[str] = []
                cas_api = make_api(**bad_cas)

                def track_cas(path: str):
                    called_paths.append(path)
                    return cas_api(path)

                skip, _ = self._eval(api=track_cas)
                self.assertFalse(skip)
                self.assertFalse(any("/pulls" in p or "/artifacts" in p for p in called_paths))

        # Exact oracle cache key checks: stale old keys even if freshly accessed in this bucket (0/2),
        # partial match (1/2), zero size, wrong ref, truncated lookup, missing/duplicate/expired
        # oracle-key artifacts, and malformed oracle-key zip payloads must all refuse to skip.
        stale_arm = f"sqlite-oracle-v1-Linux-ARM64-3550000-c3408626159420e3-{'deadbeef0000'}"
        stale_win = f"sqlite-oracle-v1-Windows-X64-3550000-c3408626159420e3-{'cafebabe0000'}"
        fresh_ts = {"created_at": "2026-12-26T12:15:00Z", "last_accessed_at": "2026-12-26T12:15:00Z"}
        for oracle_case, okwargs in (
            ("stale_both_0_of_2", {"oracle_keys": {stale_arm: fresh_ts, stale_win: fresh_ts}}),
            ("only_arm64_1_of_2", {"oracle_keys": {ORACLE_ARM64_KEY: fresh_ts, stale_win: fresh_ts}}),
            ("only_win_1_of_2", {"oracle_keys": {stale_arm: fresh_ts, ORACLE_WIN_KEY: fresh_ts}}),
            ("empty_oracles", {"oracle_keys": {}}),
            ("arm64_zero_size", {"oracle_keys": {ORACLE_ARM64_KEY: {"size_in_bytes": 0}, ORACLE_WIN_KEY: {"size_in_bytes": 1024}}}),
            ("win_wrong_ref", {"oracle_keys": {ORACLE_ARM64_KEY: {"size_in_bytes": 1024}, ORACLE_WIN_KEY: {"ref": "refs/heads/other", "size_in_bytes": 1024}}}),
            ("truncated_lookup", {"oracle_keys": {}, "oracle_total_override": 101}),
            ("missing_arm64_artifact", {"artifacts_by_run": {PR_RUN_ID: [make_artifact(ORACLE_WIN_ART_ID, name=ORACLE_WIN_ART_NAME)]}}),
            ("missing_win_artifact", {"artifacts_by_run": {PR_RUN_ID: [make_artifact(ORACLE_ARM64_ART_ID, name=ORACLE_ARM64_ART_NAME)]}}),
            ("expired_oracle_artifact", {"artifacts_by_run": {PR_RUN_ID: [make_artifact(ORACLE_ARM64_ART_ID, name=ORACLE_ARM64_ART_NAME, expired=True), make_artifact(ORACLE_WIN_ART_ID, name=ORACLE_WIN_ART_NAME)]}}),
            ("duplicate_oracle_artifact", {"artifacts_by_run": {PR_RUN_ID: [*make_oracle_key_artifacts(), make_artifact(7903, name=ORACLE_ARM64_ART_NAME)]}}),
            ("oversized_oracle_artifact", {"artifacts_by_run": {PR_RUN_ID: [make_artifact(ORACLE_ARM64_ART_ID, name=ORACLE_ARM64_ART_NAME, size_in_bytes=sqlite_main_reuse.MAX_ORACLE_KEY_ZIP_BYTES + 1), make_artifact(ORACLE_WIN_ART_ID, name=ORACLE_WIN_ART_NAME)]}}),
            ("truncated_artifacts_list", {"artifacts_total_by_run": {PR_RUN_ID: 3}}),
        ):
            with self.subTest(oracle_case=oracle_case):
                skip, _ = self._eval(api=make_api(**okwargs))
                self.assertFalse(skip, f"{oracle_case} unexpectedly skipped")

        # Malformed oracle-key zip contents fail closed.
        for label, bad_zip in (
            ("wrong_filename", make_oracle_key_zip(f"{ORACLE_ARM64_KEY}\n", filename="other.txt")),
            ("traversal", make_oracle_key_zip(f"{ORACLE_ARM64_KEY}\n", filename="../oracle-key.txt")),
            ("extra_entry", make_oracle_key_zip(f"{ORACLE_ARM64_KEY}\n", extra_entries=[("extra.txt", b"x")])),
            ("wrong_platform", make_oracle_key_zip(f"{ORACLE_WIN_KEY}\n")),
            ("crlf", make_oracle_key_zip(f"{ORACLE_ARM64_KEY}\r\n")),
            ("double_newline", make_oracle_key_zip(f"{ORACLE_ARM64_KEY}\n\n")),
            ("trailing_space", make_oracle_key_zip(f"{ORACLE_ARM64_KEY} \n")),
            ("uppercase_hex", make_oracle_key_zip("sqlite-oracle-v1-Linux-ARM64-3550000-c3408626159420e3-ABCDEF012345\n")),
            ("short_hash", make_oracle_key_zip("sqlite-oracle-v1-Linux-ARM64-3550000-c3408626159420e3-0123456789a\n")),
        ):
            with self.subTest(bad_oracle_zip=label):
                skip, _ = self._eval(
                    get_bytes=make_bytes_map({ORACLE_ARM64_ART_ID: bad_zip, ORACLE_WIN_ART_ID: make_oracle_key_zip(f"{ORACLE_WIN_KEY}\n")})
                )
                self.assertFalse(skip, f"{label} unexpectedly skipped")

        # Missing artifact downloader refuses to skip even when CAS is warm.
        skip_no_dl, _ = sqlite_main_reuse.evaluate_reuse(
            base_env(),
            self.sqlite_wf,
            self.ci_wf,
            make_api(),
            lambda: (TREE_SHA, PARENT_SHA, False),
            now_utc=NOW_UTC,
            check_relevance=lambda _e, _r: ("relevant", "test-relevant"),
            get_bytes=None,
            get_scope_hash=lambda _r, _c: SCOPE_HASH,
        )
        self.assertFalse(skip_no_dl)

        # 2/2 exact keys matched (even without timestamps) skips cleanly.
        skip_exact, reason_exact = self._eval(
            api=make_api(
                oracle_keys={
                    ORACLE_ARM64_KEY: {"ref": "refs/heads/main", "size_in_bytes": 512},
                    ORACLE_WIN_KEY: {"ref": "refs/heads/main", "size_in_bytes": 512},
                    stale_arm: fresh_ts,
                }
            )
        )
        self.assertTrue(skip_exact, reason_exact)
        self.assertIn("2 exact oracle caches present", reason_exact)

    def test_non_main_api_errors_truncation_and_missing_token_fail_closed(self) -> None:
        for overrides in (
            {"GITHUB_EVENT_NAME": "pull_request"},
            {"GITHUB_EVENT_NAME": "workflow_dispatch"},
            {"GITHUB_REF": "refs/heads/feat/x"},
            {"GITHUB_SHA": "bad"},
            {"GITHUB_SHA": MAIN_SHA + "\n"},
            {"GITHUB_REPOSITORY": REPO + "\n"},
        ):
            with self.subTest(overrides=overrides):
                skip, _ = self._eval(env=base_env(**overrides))
                self.assertFalse(skip)

        # Single-line validators reject trailing newlines.
        self.assertIsNone(sqlite_main_reuse._SHA_RE.fullmatch(MAIN_SHA + "\n"))
        self.assertIsNone(sqlite_main_reuse._SHA256_RE.fullmatch(SCOPE_HASH + "\n"))
        self.assertIsNone(sqlite_main_reuse._RUN_ID_RE.fullmatch("123\n"))
        self.assertIsNone(sqlite_main_reuse._REPO_RE.fullmatch(REPO + "\n"))

        for fail_on in ("/pulls", "/git/commits/", "/runs", "/jobs", "/contents/", "/caches"):
            with self.subTest(fail_on=fail_on):
                skip, _ = self._eval(api=make_api(fail_on=fail_on))
                self.assertFalse(skip)

        skip, _ = self._eval(api=make_api(pr_runs_total=101))
        self.assertFalse(skip)
        skip, _ = self._eval(api=make_api(warm_slots=set(), cache_total_override=101))
        self.assertFalse(skip)

        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        **base_env(PUSH_BEFORE=PARENT_SHA),
                        "GITHUB_TOKEN": "",
                        "GITHUB_OUTPUT": str(out_file),
                    },
                    clear=False,
                ),
                mock.patch.object(
                    sqlite_main_reuse,
                    "evaluate_relevance",
                    return_value=("relevant", "test-relevant"),
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")

    def test_api_time_budget_exhausted_fails_closed_and_exits_zero(self) -> None:
        now = [100.0]
        calls: list[float] = []

        def fake_clock() -> float:
            return now[0]

        def fake_opener(req, timeout: float):
            _ = req
            calls.append(timeout)
            # First call stays within budget; second call overshoots budget during read.
            now[0] += 12.0 if len(calls) == 1 else 15.0
            return io.BytesIO(b"[]")

        getter, _ = sqlite_main_reuse.make_github_client(
            "tok", timeout_s=10.0, budget_s=25.0, clock=fake_clock, opener=fake_opener
        )
        self.assertEqual(getter("repos/a/b/commits/x/pulls"), [])
        with self.assertRaises(sqlite_main_reuse.BudgetExceededError):
            getter("repos/a/b/actions/runs")
        with self.assertRaises(sqlite_main_reuse.BudgetExceededError):
            getter("repos/a/b/actions/caches")
        self.assertEqual(calls, [10.0, 10.0])

        # Remaining timeout clamps to 0.05s floor (never inflated to 0.5s) and catches read overshoot.
        now_t = [0.0]
        timeouts: list[float] = []

        def small_rem_opener(req, timeout: float):
            _ = req
            timeouts.append(timeout)
            return _FakeResponse(b"[]")

        # remaining=0.2s -> timeout=0.2s.
        g_rem, _ = sqlite_main_reuse.make_github_client(
            "tok", timeout_s=10.0, budget_s=0.2, clock=lambda: now_t[0], opener=small_rem_opener
        )
        g_rem("repos/a/b/pulls")
        self.assertAlmostEqual(timeouts[-1], 0.2, places=6)

        # remaining=0.01s -> timeout=0.05s floor.
        g_floor, _ = sqlite_main_reuse.make_github_client(
            "tok", timeout_s=10.0, budget_s=0.01, clock=lambda: now_t[0], opener=small_rem_opener
        )
        g_floor("repos/a/b/pulls")
        self.assertAlmostEqual(timeouts[-1], 0.05, places=6)

        # Read finishes after deadline -> raises BudgetExceededError immediately.
        class _SlowResponse:
            headers: dict[str, str] = {}
            status = 200

            def read(self, _n: int = -1) -> bytes:
                now_t[0] += 5.0
                return b"[]"

            def __enter__(self):
                return self

            def __exit__(self, *_exc):
                return False

        now_t[0] = 0.0
        g_slow, gb_slow = sqlite_main_reuse.make_github_client(
            "tok", timeout_s=10.0, budget_s=1.0, clock=lambda: now_t[0], opener=lambda _r, timeout: _SlowResponse()
        )
        with self.assertRaises(sqlite_main_reuse.BudgetExceededError):
            g_slow("repos/a/b/pulls")
        now_t[0] = 0.0
        with self.assertRaises(sqlite_main_reuse.BudgetExceededError):
            gb_slow("repos/a/b/actions/artifacts/1/zip", 1024)

        # http.client.IncompleteRead fails closed and main() exits 0.
        def incomplete_api(_path: str):
            raise http.client.IncompleteRead(b"partial", 10)

        skip_inc, reason_inc = self._eval(api=incomplete_api)
        self.assertFalse(skip_inc)
        self.assertIn("API/git error", reason_inc)

        with tempfile.TemporaryDirectory() as td:
            out_inc = pathlib.Path(td) / "out_inc"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        **base_env(PUSH_BEFORE=PARENT_SHA),
                        "GITHUB_TOKEN": "tok",
                        "GITHUB_OUTPUT": str(out_inc),
                        "REPO_ROOT": str(REPO_ROOT),
                    },
                    clear=False,
                ),
                mock.patch.object(sqlite_main_reuse, "evaluate_relevance", return_value=("relevant", "test-relevant")),
                mock.patch.object(sqlite_main_reuse, "make_github_client", return_value=(incomplete_api, make_bytes_map({}))),
                mock.patch.object(sqlite_main_reuse, "default_git_info", return_value=(TREE_SHA, PARENT_SHA, False)),
                mock.patch.object(sqlite_main_reuse, "compute_sqlite_scope_hash", return_value=SCOPE_HASH),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc_inc = sqlite_main_reuse.main([])
            self.assertEqual(rc_inc, 0)
            self.assertEqual(out_inc.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")

        # IncompleteRead during artifact byte download also fails closed.
        def incomplete_bytes(_path: str, _max_bytes: int) -> bytes:
            raise http.client.IncompleteRead(b"zip", 20)

        api_with_art = make_api(
            pulls=[
                {
                    "number": 783,
                    "base": {"ref": "main", "sha": "8" * 40},
                    "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                }
            ],
            artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
        )
        skip_inc_b, reason_inc_b = self._eval(api=api_with_art, get_bytes=incomplete_bytes)
        self.assertFalse(skip_inc_b)
        self.assertIn("API/git error", reason_inc_b)

        # BudgetExceededError inside primary jobs check and artifact check must propagate immediately.
        seen_paths: list[str] = []
        base_api = make_api(
            pulls=[
                {
                    "number": 783,
                    "base": {"ref": "main", "sha": "8" * 40},
                    "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                }
            ],
            fb_runs=[make_pr_run(FB_RUN_ID, "c" * 40)],
        )

        def pr_job_budget_api(path: str):
            seen_paths.append(path)
            if f"/actions/runs/{PR_RUN_ID}/jobs" in path:
                raise sqlite_main_reuse.BudgetExceededError("API request budget exhausted")
            return base_api(path)

        skip, reason = self._eval(api=pr_job_budget_api)
        self.assertFalse(skip)
        self.assertIn("API request budget", reason)
        self.assertFalse(any("per_page=15" in p for p in seen_paths))

        seen_paths.clear()
        base_api_art = make_api(
            pulls=[
                {
                    "number": 783,
                    "base": {"ref": "main", "sha": "8" * 40},
                    "head": {"sha": PR_HEAD_SHA, "repo": {"full_name": REPO}},
                }
            ],
            artifacts_by_run={PR_RUN_ID: [make_artifact(ARTIFACT_ID)]},
            fb_runs=[make_pr_run(FB_RUN_ID, "c" * 40)],
        )

        def art_budget_bytes(path: str, max_bytes: int) -> bytes:
            _ = (path, max_bytes)
            raise sqlite_main_reuse.BudgetExceededError("artifact budget exhausted")

        skip, reason = self._eval(api=base_api_art, get_bytes=art_budget_bytes)
        self.assertFalse(skip)
        self.assertIn("artifact budget exhausted", reason)

        # Also verify budget error inside warmer loop and main() exits 0.
        seen_paths.clear()
        base_api_warmer = make_api(
            push_runs=[
                {
                    "id": 8002,
                    "event": "push",
                    "head_sha": "6" * 40,
                    "status": "completed",
                    "conclusion": "success",
                    "run_attempt": 1,
                    "path": ".github/workflows/sqlite-platforms.yml",
                    "created_at": "2026-12-26T12:20:00Z",
                },
                {
                    "id": PREV_RUN_ID,
                    "event": "push",
                    "head_sha": PREV_SHA,
                    "status": "completed",
                    "conclusion": "success",
                    "run_attempt": 1,
                    "path": ".github/workflows/sqlite-platforms.yml",
                    "created_at": "2026-12-26T12:10:00Z",
                },
            ]
        )

        def budget_api(path: str):
            seen_paths.append(path)
            if "/actions/runs/8002/jobs" in path:
                raise sqlite_main_reuse.BudgetExceededError("API request budget exhausted")
            return base_api_warmer(path)

        skip, reason = self._eval(api=budget_api)
        self.assertFalse(skip)
        self.assertIn("API request budget", reason)
        self.assertFalse(any(f"/actions/runs/{PREV_RUN_ID}/jobs" in p for p in seen_paths))

        seen_paths.clear()
        cli_stdout = io.StringIO()
        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        **base_env(PUSH_BEFORE=PARENT_SHA),
                        "GITHUB_TOKEN": "tok",
                        "GITHUB_OUTPUT": str(out_file),
                        "REPO_ROOT": str(REPO_ROOT),
                    },
                    clear=False,
                ),
                mock.patch.object(
                    sqlite_main_reuse,
                    "evaluate_relevance",
                    return_value=("relevant", "test-relevant"),
                ),
                mock.patch.object(sqlite_main_reuse, "_utc_now", return_value=NOW_UTC),
                mock.patch.object(sqlite_main_reuse, "make_github_client", return_value=(budget_api, make_bytes_map({}))),
                mock.patch.object(sqlite_main_reuse, "default_git_info", return_value=(TREE_SHA, PARENT_SHA, False)),
                mock.patch.object(sqlite_main_reuse, "compute_sqlite_scope_hash", return_value=SCOPE_HASH),
                mock.patch("sys.stdout", cli_stdout),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")
            self.assertIn("API request budget", cli_stdout.getvalue())
            self.assertTrue(any("/actions/runs/8002/jobs" in p for p in seen_paths))

    def test_malformed_created_at_skipped_and_continues_to_valid_warmer(self) -> None:
        push_runs = [
            {
                "id": 8002,
                "event": "push",
                "head_sha": "6" * 40,
                "status": "completed",
                "conclusion": "success",
                "run_attempt": 1,
                "path": ".github/workflows/sqlite-platforms.yml",
                "created_at": "not-a-timestamp",
            },
            {
                "id": PREV_RUN_ID,
                "event": "push",
                "head_sha": PREV_SHA,
                "status": "completed",
                "conclusion": "success",
                "run_attempt": 1,
                "path": ".github/workflows/sqlite-platforms.yml",
                "created_at": "2026-12-26T12:10:00Z",
            },
        ]
        skip, reason = self._eval(api=make_api(push_runs=push_runs))
        self.assertTrue(skip)
        self.assertIn(f"push:main run {PREV_RUN_ID}", reason)

    def test_compute_sqlite_scope_hash_sensitivity_and_sparse_checkout(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td) / "repo"
            repo.mkdir()
            ci_base = f"env:\n  PION_REV: {PION_REV}\n"
            root_toml = _minimal_root_toml()
            _git_init_repo(repo, root_toml, _minimal_sqlite_files())
            h_base = sqlite_main_reuse.compute_sqlite_scope_hash(repo, ci_base)
            self.assertRegex(h_base, r"^[0-9a-f]{64}$")

            # Sparse checkout without .pion files must produce the exact same hash.
            sparse = pathlib.Path(td) / "sparse"
            subprocess.run(["git", "clone", "--no-checkout", "--local", str(repo), str(sparse)], check=True, capture_output=True)
            subprocess.run(["git", "-C", str(sparse), "sparse-checkout", "init", "--no-cone"], check=True, capture_output=True)
            patterns = ["/pion.toml", "/packages/*/pion.toml", "/packages/sqlite/interop/pion.toml", "/packages/sqlite/interop/adversarial_driver/pion.toml", "/packages/sqlite/interop/win_lock/pion.toml", "/.github/workflows/ci.yml"]
            subprocess.run(["git", "-C", str(sparse), "sparse-checkout", "set", *patterns], check=True, capture_output=True)
            subprocess.run(["git", "-C", str(sparse), "checkout", "-q", "HEAD"], check=True, capture_output=True)
            self.assertFalse((sparse / "packages/sqlite/src/lib.pion").exists())
            self.assertEqual(sqlite_main_reuse.compute_sqlite_scope_hash(sparse, ci_base), h_base)

            # Unrelated edits leave hash unchanged.
            (repo / "packages/other/src/lib.pion").write_text("fn other() { let x = 1 }\n", encoding="utf-8")
            (repo / "pion.toml").write_text(
                _minimal_root_toml(
                    members=["packages/sqlite", "packages/other", "packages/extra"],
                    deps=[("sqlite", "packages/sqlite"), ("other", "packages/other"), ("extra", "packages/extra")],
                ),
                encoding="utf-8",
            )
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "unrelated"], check=True)
            self.assertEqual(sqlite_main_reuse.compute_sqlite_scope_hash(repo, ci_base + "\n# harmless\n"), h_base)

            # PION_REV change alters hash.
            self.assertNotEqual(
                sqlite_main_reuse.compute_sqlite_scope_hash(repo, f"env:\n  PION_REV: {'a' * 40}\n"),
                h_base,
            )

            # Helper to commit a mutation and assert hash changes relative to prev.
            def commit_and_hash(msg: str) -> str:
                subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
                subprocess.run(["git", "-C", str(repo), "commit", "-qm", msg], check=True)
                return sqlite_main_reuse.compute_sqlite_scope_hash(repo, ci_base)

            # SQLite source edit.
            (repo / "packages/sqlite/src/lib.pion").write_text("fn main() { let y = 2 }\n", encoding="utf-8")
            h_src = commit_and_hash("sqlite src")
            self.assertNotEqual(h_src, h_base)

            # File mode change inside SQLite closure.
            os.chmod(repo / "packages/sqlite/src/lib.pion", 0o755)
            h_mode = commit_and_hash("sqlite mode")
            self.assertNotEqual(h_mode, h_src)

            # SQLite infra file edit.
            (repo / "scripts/ci_test_tmp.sh").write_text("# infra v2\n", encoding="utf-8")
            h_infra = commit_and_hash("infra")
            self.assertNotEqual(h_infra, h_mode)

            # pion.lock added.
            (repo / "pion.lock").write_text("version = 1\n", encoding="utf-8")
            h_lock = commit_and_hash("lock")
            self.assertNotEqual(h_lock, h_infra)

            # registry_url change.
            (repo / "pion.toml").write_text(
                _minimal_root_toml(
                    members=["packages/sqlite", "packages/other", "packages/extra"],
                    deps=[("sqlite", "packages/sqlite"), ("other", "packages/other"), ("extra", "packages/extra")],
                    reg_url="https://example.invalid/registry.git",
                ),
                encoding="utf-8",
            )
            h_reg = commit_and_hash("reg")
            self.assertNotEqual(h_reg, h_lock)

            # Parent member prefix added in root pion.toml.
            (repo / "pion.toml").write_text(
                _minimal_root_toml(
                    members=["packages", "packages/sqlite", "packages/other", "packages/extra"],
                    deps=[("sqlite", "packages/sqlite"), ("other", "packages/other"), ("extra", "packages/extra")],
                    reg_url="https://example.invalid/registry.git",
                ),
                encoding="utf-8",
            )
            h_parent = commit_and_hash("parent member")
            self.assertNotEqual(h_parent, h_reg)

            # Remapping a workspace dep referenced by a SQLite closure pion.toml alters hash.
            (repo / "packages/other/pion.toml").write_text('[package]\nname = "shared_dep"\n', encoding="utf-8")
            (repo / "packages/extra/pion.toml").parent.mkdir(parents=True, exist_ok=True)
            (repo / "packages/extra/pion.toml").write_text('[package]\nname = "shared_dep"\n', encoding="utf-8")
            (repo / "packages/sqlite/pion.toml").write_text(
                '[package]\nname = "sqlite"\n[dependencies]\nshared_dep = { workspace = true }\n',
                encoding="utf-8",
            )
            (repo / "pion.toml").write_text(
                _minimal_root_toml(
                    members=["packages", "packages/sqlite"],
                    deps=[("sqlite", "packages/sqlite"), ("shared_dep", "packages/other")],
                    reg_url="https://example.invalid/registry.git",
                ),
                encoding="utf-8",
            )
            h_ws1 = commit_and_hash("ws ref 1")
            (repo / "pion.toml").write_text(
                _minimal_root_toml(
                    members=["packages", "packages/sqlite"],
                    deps=[("sqlite", "packages/sqlite"), ("shared_dep", "packages/extra")],
                    reg_url="https://example.invalid/registry.git",
                ),
                encoding="utf-8",
            )
            h_ws2 = commit_and_hash("ws ref 2")
            self.assertNotEqual(h_ws1, h_ws2)

            # workspace = true dependency expansion reaches transitive source files for both relevance and hash.
            (repo / "packages/extra/src").mkdir(parents=True, exist_ok=True)
            (repo / "packages/extra/src/ws.pion").write_text("fn ws() {}\n", encoding="utf-8")
            h_ws3 = commit_and_hash("ws dep src edit")
            self.assertNotEqual(h_ws3, h_ws2)
            expanded = sqlite_main_reuse._sqlite_closure(repo)
            self.assertIn("packages/extra", expanded)
            status_ws, _ = sqlite_main_reuse.evaluate_relevance(
                base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge"),
                repo,
                get_changed_files=lambda _: ["packages/extra/src/ws.pion"],
                get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
            )
            self.assertEqual(status_ws, "relevant")

            # Missing workspace dep key fails closed in _sqlite_closure and evaluate_relevance.
            (repo / "packages/sqlite/pion.toml").write_text(
                '[package]\nname = "sqlite"\n[dependencies]\nmissing_ws = { workspace = true }\n',
                encoding="utf-8",
            )
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "missing from root pion.toml"):
                sqlite_main_reuse._sqlite_closure(repo)
            status_miss_ws, _ = sqlite_main_reuse.evaluate_relevance(
                base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge"),
                repo,
                get_changed_files=lambda _: ["README.md"],
                get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
            )
            self.assertEqual(status_miss_ws, "must_run")

            # Non-canonical root pion.toml fails closed with ReuseError.
            (repo / "pion.toml").write_text("[ workspace ]\nmembers = []\n", encoding="utf-8")
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "non-canonical root pion.toml"):
                sqlite_main_reuse.compute_sqlite_scope_hash(repo, ci_base)

    def test_non_canonical_root_toml_fails_closed_with_zero_api_calls(self) -> None:
        api_calls: list[str] = []

        def counting_api(path: str):
            api_calls.append(path)
            raise AssertionError(f"unexpected API call: {path}")

        def bad_scope(_r: pathlib.Path, _c: str) -> str:
            raise sqlite_main_reuse.ReuseError("non-canonical root pion.toml")

        skip, reason = sqlite_main_reuse.evaluate_reuse(
            base_env(PUSH_BEFORE="7" * 40),
            self.sqlite_wf,
            self.ci_wf,
            counting_api,
            lambda: (TREE_SHA, PARENT_SHA, False),
            now_utc=NOW_UTC,
            check_relevance=lambda _e, _r: ("relevant", "PUSH_BEFORE mismatch; require PR reuse proof"),
            get_scope_hash=bad_scope,
        )
        self.assertFalse(skip)
        self.assertIn("non-canonical root pion.toml", reason)
        self.assertEqual(api_calls, [])

    def test_evaluate_relevance_pr_push_and_dispatch(self) -> None:
        base_toml = (
            "[workspace]\n"
            'members = ["packages/sqlite"]\n'
            "[workspace.dependencies]\n"
            'sqlite = { path = "packages/sqlite" }\n'
            "[registry]\n"
            'url = "https://github.com/AFK-surf/pion-packages.git"\n'
        )
        unrelated_toml = (
            "[workspace]\n"
            'members = ["packages/sqlite", "packages/mldsa65"]\n'
            "[workspace.dependencies]\n"
            'sqlite = { path = "packages/sqlite" }\n'
            'mldsa65 = { path = "packages/mldsa65" }\n'
            "[registry]\n"
            'url = "https://github.com/AFK-surf/pion-packages.git"\n'
        )
        sqlite_toml = (
            "[workspace]\n"
            'members = ["packages/sqlite", "packages/sqlite_sql"]\n'
            "[workspace.dependencies]\n"
            'sqlite = { path = "packages/sqlite" }\n'
            'sqlite_sql = { path = "packages/sqlite_sql" }\n'
            "[registry]\n"
            'url = "https://github.com/AFK-surf/pion-packages.git"\n'
        )
        ci_same_rev_after = self.ci_wf + "\n# harmless comment\n"
        ci_bumped_rev = self.ci_wf.replace(f"  PION_REV: {PION_REV}", f"  PION_REV: {'a' * 40}", 1)
        self.assertNotEqual(ci_bumped_rev, self.ci_wf)

        pr_env = base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/999/merge")
        push_env = base_env(GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main", PUSH_BEFORE=PARENT_SHA)

        # Irrelevant PR (unrelated pkg + unrelated pion.toml + non-PION_REV ci.yml edit).
        status, reason = sqlite_main_reuse.evaluate_relevance(
            pr_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["packages/mldsa65/src/lib.pion", "catalog.json", "pion.toml", ".github/workflows/ci.yml"],
            get_file_at_rev=lambda _r, rev, path: (
                (base_toml if rev == "HEAD^1" else unrelated_toml)
                if path == "pion.toml"
                else (self.ci_wf if rev == "HEAD^1" else ci_same_rev_after)
            ),
            get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
        )
        self.assertEqual(status, "irrelevant", reason)

        def no_api(path: str):
            raise AssertionError(f"unexpected API call on PR: {path}")

        skip_irrel, _ = sqlite_main_reuse.evaluate_reuse(
            pr_env,
            self.sqlite_wf,
            self.ci_wf,
            no_api,
            check_relevance=lambda _e, _r: ("irrelevant", "unrelated"),
        )
        self.assertTrue(skip_irrel)
        skip_rel, _ = sqlite_main_reuse.evaluate_reuse(
            pr_env,
            self.sqlite_wf,
            self.ci_wf,
            no_api,
            check_relevance=lambda _e, _r: ("relevant", "matched packages/sqlite_sql"),
        )
        self.assertFalse(skip_rel)

        # PR with != 2 parents returns must_run.
        status, _ = sqlite_main_reuse.evaluate_relevance(
            pr_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["README.md"],
            get_parents=lambda _: [PARENT_SHA],
        )
        self.assertEqual(status, "must_run")

        # Relevant triggers: SQLite closure, infra script, PION_REV change, pion.toml touching sqlite.
        for changed_file in (
            "packages/sqlite_sql/src/exec.pion",
            "packages/prop/src/lib.pion",
            "packages/sqlite/interop/win_lock/run.py",
            "pion.lock",
            ".github/workflows/sqlite-platforms.yml",
            "scripts/ci_path_gate.py",
            "scripts/sqlite_main_reuse.py",
            "scripts/run_sqlite_win_suite.py",
        ):
            with self.subTest(changed_file=changed_file):
                status, _ = sqlite_main_reuse.evaluate_relevance(
                    pr_env,
                    REPO_ROOT,
                    get_changed_files=lambda _, cf=changed_file: [cf],
                    get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
                )
                self.assertEqual(status, "relevant")

        status, _ = sqlite_main_reuse.evaluate_relevance(
            pr_env,
            REPO_ROOT,
            get_changed_files=lambda _: [".github/workflows/ci.yml"],
            get_file_at_rev=lambda _r, rev, _p: self.ci_wf if rev == "HEAD^1" else ci_bumped_rev,
            get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
        )
        self.assertEqual(status, "relevant")

        status, _ = sqlite_main_reuse.evaluate_relevance(
            pr_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["pion.toml"],
            get_file_at_rev=lambda _r, rev, _p: base_toml if rev == "HEAD^1" else sqlite_toml,
            get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
        )
        self.assertEqual(status, "relevant")

        parent_toml = (
            "[workspace]\n"
            'members = ["packages"]\n'
            "[workspace.dependencies]\n"
            'sqlite = { path = "packages/sqlite" }\n'
            "[registry]\n"
            'url = "https://github.com/AFK-surf/pion-packages.git"\n'
        )
        status, _ = sqlite_main_reuse.evaluate_relevance(
            pr_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["pion.toml"],
            get_file_at_rev=lambda _r, rev, _p: base_toml if rev == "HEAD^1" else parent_toml,
            get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
        )
        self.assertEqual(status, "relevant")

        # push:main with matching PUSH_BEFORE and irrelevant diff skips with 0 API calls.
        status, _ = sqlite_main_reuse.evaluate_relevance(
            push_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["packages/mldsa65/src/lib.pion"],
            get_parents=lambda _: [PARENT_SHA],
        )
        self.assertEqual(status, "irrelevant")
        skip_push, _ = sqlite_main_reuse.evaluate_reuse(
            push_env,
            self.sqlite_wf,
            self.ci_wf,
            no_api,
            check_relevance=lambda _e, _r: ("irrelevant", "unrelated"),
        )
        self.assertTrue(skip_push)

        # Missing, malformed, or zero PUSH_BEFORE returns must_run with 0 API calls.
        for bad_before in ("", "not-a-sha", "0" * 40):
            with self.subTest(bad_before=bad_before):
                bad_env = base_env(GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main", PUSH_BEFORE=bad_before)
                status, _ = sqlite_main_reuse.evaluate_relevance(
                    bad_env,
                    REPO_ROOT,
                    get_changed_files=lambda _: ["README.md"],
                    get_parents=lambda _: [PARENT_SHA],
                )
                self.assertEqual(status, "must_run")
                skip_bad, _ = sqlite_main_reuse.evaluate_reuse(
                    bad_env,
                    self.sqlite_wf,
                    self.ci_wf,
                    no_api,
                    lambda: (TREE_SHA, PARENT_SHA, False),
                    now_utc=NOW_UTC,
                    repo_root=REPO_ROOT,
                )
                self.assertFalse(skip_bad)

        # push:main with non-1 parent fails closed to must_run.
        status, _ = sqlite_main_reuse.evaluate_relevance(
            push_env,
            REPO_ROOT,
            get_changed_files=lambda _: ["README.md"],
            get_parents=lambda _: [PARENT_SHA, OTHER_SHA],
        )
        self.assertEqual(status, "must_run")

        # Missing manifest (GateError) in sparse checkout also returns must_run with 0 API calls.
        def boom_changed(_root: pathlib.Path) -> list[str]:
            raise sqlite_main_reuse.ci_path_gate.GateError("missing manifest")

        status, _ = sqlite_main_reuse.evaluate_relevance(
            push_env,
            REPO_ROOT,
            get_changed_files=boom_changed,
            get_parents=lambda _: [PARENT_SHA],
        )
        self.assertEqual(status, "must_run")
        skip_gate_err, _ = sqlite_main_reuse.evaluate_reuse(
            push_env,
            self.sqlite_wf,
            self.ci_wf,
            no_api,
            lambda: (TREE_SHA, PARENT_SHA, False),
            now_utc=NOW_UTC,
            check_relevance=lambda _e, _r: ("must_run", "missing manifest"),
        )
        self.assertFalse(skip_gate_err)

        status, _ = sqlite_main_reuse.evaluate_relevance(
            base_env(GITHUB_EVENT_NAME="workflow_dispatch"),
            REPO_ROOT,
        )
        self.assertEqual(status, "must_run")

    def test_main_pr_writes_proof_for_relevant_pr_and_skips_when_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td) / "repo"
            repo.mkdir()
            _git_init_repo(repo, _minimal_root_toml(), _minimal_sqlite_files())

            subprocess.run(["git", "-C", str(repo), "checkout", "-qb", "pr"], check=True)
            (repo / "packages/sqlite/src/lib.pion").write_text("fn main() { let z = 3 }\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "commit", "-qam", "sqlite change"], check=True)
            pr_head = subprocess.run(
                ["git", "-C", str(repo), "rev-parse", "HEAD"],
                check=True,
                capture_output=True,
                text=True,
            ).stdout.strip()
            subprocess.run(["git", "-C", str(repo), "checkout", "-q", "-"], check=True)
            subprocess.run(["git", "-C", str(repo), "merge", "--no-ff", "-qm", "merge pr", "pr"], check=True)

            out_file = pathlib.Path(td) / "out"
            proof_file = pathlib.Path(td) / "proof" / "proof.txt"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/457/merge",
                        "GITHUB_RUN_ID": str(PR_RUN_ID),
                        "PR_HEAD_SHA": pr_head,
                        "PROOF_OUT": str(proof_file),
                        "GITHUB_TOKEN": "",
                        "GITHUB_OUTPUT": str(out_file),
                        "REPO_ROOT": str(repo),
                    },
                    clear=False,
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=true\n")
            expected_hash = sqlite_main_reuse.compute_sqlite_scope_hash(
                repo, (repo / ".github/workflows/ci.yml").read_text(encoding="utf-8")
            )
            self.assertEqual(
                proof_file.read_text(encoding="ascii"),
                f"v1 {PR_RUN_ID} {pr_head} {expected_hash}\n",
            )

            # Invalid PR_HEAD_SHA suppresses proof writing without failing the job.
            out_bad = pathlib.Path(td) / "out_bad"
            proof_bad = pathlib.Path(td) / "proof_bad" / "proof.txt"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/457/merge",
                        "GITHUB_RUN_ID": str(PR_RUN_ID),
                        "PR_HEAD_SHA": "not-a-sha",
                        "PROOF_OUT": str(proof_bad),
                        "GITHUB_OUTPUT": str(out_bad),
                        "REPO_ROOT": str(repo),
                    },
                    clear=False,
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_bad.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")
            self.assertFalse(proof_bad.exists())

            # Non-canonical root pion.toml suppresses proof writing and exits 0.
            (repo / "pion.toml").write_text("[ workspace ]\nmembers = []\n", encoding="utf-8")
            out_nc = pathlib.Path(td) / "out_nc"
            proof_nc = pathlib.Path(td) / "proof_nc" / "proof.txt"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/457/merge",
                        "GITHUB_RUN_ID": str(PR_RUN_ID),
                        "PR_HEAD_SHA": pr_head,
                        "PROOF_OUT": str(proof_nc),
                        "GITHUB_OUTPUT": str(out_nc),
                        "REPO_ROOT": str(repo),
                    },
                    clear=False,
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_nc.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")
            self.assertFalse(proof_nc.exists())

    def test_main_pr_irrelevant_end_to_end_real_merge_commit(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.email", "t@example.com"], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.name", "t"], check=True)
            for pkg in sqlite_main_reuse.SQLITE_ROOT_PACKAGES:
                pdir = repo / pkg
                pdir.mkdir(parents=True, exist_ok=True)
                (pdir / "pion.toml").write_text('[package]\nname = "x"\n', encoding="utf-8")
            (repo / "README.md").write_text("base\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "base"], check=True)

            subprocess.run(["git", "-C", str(repo), "checkout", "-qb", "pr"], check=True)
            (repo / "README.md").write_text("docs change\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "commit", "-qam", "pr docs"], check=True)

            subprocess.run(["git", "-C", str(repo), "checkout", "-q", "-"], check=True)
            subprocess.run(
                ["git", "-C", str(repo), "merge", "--no-ff", "-qm", "merge pr", "pr"],
                check=True,
            )

            out_file = repo / "out"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/456/merge",
                        "GITHUB_TOKEN": "",
                        "GITHUB_OUTPUT": str(out_file),
                        "REPO_ROOT": str(repo),
                    },
                    clear=False,
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=true\nwrite_proof=false\n")

    def test_workspace_dep_alias_precedence_and_conflict_fail_closed(self) -> None:
        def assert_main_pr_no_proof(
            repo: pathlib.Path, td: str, tag: str, expected_substr: str
        ) -> None:
            out_file = pathlib.Path(td) / f"out-{tag}"
            proof_file = pathlib.Path(td) / f"proof-{tag}" / "proof.txt"
            stdout_buf = io.StringIO()
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/1/merge",
                        "GITHUB_RUN_ID": str(PR_RUN_ID),
                        "PR_HEAD_SHA": PR_HEAD_SHA,
                        "PROOF_OUT": str(proof_file),
                        "GITHUB_OUTPUT": str(out_file),
                        "REPO_ROOT": str(repo),
                    },
                    clear=False,
                ),
                mock.patch.object(sqlite_main_reuse, "_git_head_parents", return_value=[PARENT_SHA, PR_HEAD_SHA]),
                mock.patch.object(sqlite_main_reuse.ci_path_gate, "_git_changed_files", return_value=["README.md"]),
                mock.patch("sys.stdout", stdout_buf),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")
            self.assertIn(expected_substr, stdout_buf.getvalue())
            self.assertFalse(proof_file.exists())

        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td) / "repo"
            repo.mkdir()
            extra = {
                "packages/zstd/pion.toml": '[package]\nname = "zstd"\n',
                "packages/zstd/src/lib.pion": "fn z() {}\n",
                "packages/zstd_alt/pion.toml": '[package]\nname = "zstd"\n',
                "packages/zstd_alt/src/lib.pion": "fn za() {}\n",
                "packages/seep_fs/pion.toml": '[package]\nname = "seep_fs"\n',
                "packages/seep_fs/src/lib.pion": "fn s() {}\n",
                "packages/sqlite/interop/win_lock/pion.toml": (
                    '[package]\nname = "win_lock"\n'
                    "[dependencies]\n"
                    'seep_fs = { workspace = true, package = "zstd" }\n'
                ),
            }
            alias_toml = _minimal_root_toml(
                members=["packages/sqlite", "packages/zstd", "packages/zstd_alt", "packages/seep_fs"],
                deps=[("sqlite", "packages/sqlite"), ("zstd", "packages/zstd")],
            )
            _git_init_repo(repo, alias_toml, _minimal_sqlite_files(extra))

            # Valid fallback to alias key `zstd` when direct key `seep_fs` is absent and target name == "zstd".
            closure_alias = sqlite_main_reuse._sqlite_closure(repo)
            self.assertIn("packages/zstd", closure_alias)
            self.assertNotIn("packages/seep_fs", closure_alias)

            # Direct key `seep_fs` present with `package = "zstd"` must always fail closed
            # regardless of whether target `[package].name` is "seep_fs" or "zstd".
            for tag, target_dir in (("mismatch-name", "packages/seep_fs"), ("matching-name", "packages/zstd_alt")):
                with self.subTest(conflict=tag):
                    conflict_toml = _minimal_root_toml(
                        members=["packages/sqlite", "packages/zstd", "packages/zstd_alt", "packages/seep_fs"],
                        deps=[
                            ("sqlite", "packages/sqlite"),
                            ("zstd", "packages/zstd"),
                            ("seep_fs", target_dir),
                        ],
                    )
                    (repo / "pion.toml").write_text(conflict_toml, encoding="utf-8")
                    with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "matched root key `seep_fs`"):
                        sqlite_main_reuse._sqlite_closure(repo)
                    with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "matched root key `seep_fs`"):
                        sqlite_main_reuse.compute_sqlite_scope_hash(
                            repo, f"env:\n  PION_REV: {PION_REV}\n"
                        )
                    for ev, ref, parents in (
                        ("pull_request", "refs/pull/1/merge", [PARENT_SHA, PR_HEAD_SHA]),
                        ("push", "refs/heads/main", [PARENT_SHA]),
                    ):
                        status, reason = sqlite_main_reuse.evaluate_relevance(
                            base_env(GITHUB_EVENT_NAME=ev, GITHUB_REF=ref, PUSH_BEFORE=PARENT_SHA),
                            repo,
                            get_changed_files=lambda _: ["pion.toml"],
                            get_file_at_rev=lambda _r, rev, _p, ct=conflict_toml: alias_toml if rev == "HEAD^1" else ct,
                            get_parents=lambda _, ps=parents: ps,
                        )
                        self.assertEqual(status, "must_run", reason)
                    assert_main_pr_no_proof(repo, td, tag, "matched root key `seep_fs`")

            # Deleting direct key `seep_fs` to fall back to `zstd` marks root pion.toml change relevant.
            direct_toml = _minimal_root_toml(
                members=["packages/sqlite", "packages/zstd", "packages/zstd_alt", "packages/seep_fs"],
                deps=[
                    ("sqlite", "packages/sqlite"),
                    ("zstd", "packages/zstd"),
                    ("seep_fs", "packages/seep_fs"),
                ],
            )
            (repo / "pion.toml").write_text(alias_toml, encoding="utf-8")
            status_del, reason_del = sqlite_main_reuse.evaluate_relevance(
                base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge"),
                repo,
                get_changed_files=lambda _: ["pion.toml"],
                get_file_at_rev=lambda _r, rev, _p: direct_toml if rev == "HEAD^1" else alias_toml,
                get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
            )
            self.assertEqual(status_del, "relevant", reason_del)
            self.assertIn("seep_fs", reason_del)

            # Valid direct key with matching package alias: `zstd = { workspace = true, package = "zstd" }`.
            (repo / "packages/sqlite/interop/win_lock/pion.toml").write_text(
                '[package]\nname = "win_lock"\n'
                "[dependencies]\n"
                'zstd = { workspace = true, package = "zstd" }\n',
                encoding="utf-8",
            )
            closure_direct = sqlite_main_reuse._sqlite_closure(repo)
            self.assertIn("packages/zstd", closure_direct)

            # Negative case 1: alias-less direct hit `foo = { workspace = true }` whose target name is "other".
            (repo / "packages/other/pion.toml").write_text('[package]\nname = "other"\n', encoding="utf-8")
            (repo / "packages/sqlite/interop/win_lock/pion.toml").write_text(
                '[package]\nname = "win_lock"\n'
                "[dependencies]\n"
                "foo = { workspace = true }\n",
                encoding="utf-8",
            )
            foo_toml = _minimal_root_toml(
                members=["packages/sqlite", "packages/other"],
                deps=[("sqlite", "packages/sqlite"), ("foo", "packages/other")],
            )
            (repo / "pion.toml").write_text(foo_toml, encoding="utf-8")
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "package name `other`"):
                sqlite_main_reuse._sqlite_closure(repo)
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "package name `other`"):
                sqlite_main_reuse.compute_sqlite_scope_hash(
                    repo, f"env:\n  PION_REV: {PION_REV}\n"
                )
            status_foo, reason_foo = sqlite_main_reuse.evaluate_relevance(
                base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge"),
                repo,
                get_changed_files=lambda _: ["README.md"],
                get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
            )
            self.assertEqual(status_foo, "must_run", reason_foo)
            assert_main_pr_no_proof(repo, td, "foo-bad-name", "package name `other`")

            # Negative case 2: alias fallback `seep_fs = { workspace = true, package = "zstd" }`
            # (only `zstd` in root) whose target manifest has `[package].name = "other"`.
            (repo / "packages/zstd/pion.toml").write_text('[package]\nname = "other"\n', encoding="utf-8")
            (repo / "packages/sqlite/interop/win_lock/pion.toml").write_text(
                '[package]\nname = "win_lock"\n'
                "[dependencies]\n"
                'seep_fs = { workspace = true, package = "zstd" }\n',
                encoding="utf-8",
            )
            (repo / "pion.toml").write_text(alias_toml, encoding="utf-8")
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "package name `other`"):
                sqlite_main_reuse._sqlite_closure(repo)
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, "package name `other`"):
                sqlite_main_reuse.compute_sqlite_scope_hash(
                    repo, f"env:\n  PION_REV: {PION_REV}\n"
                )
            status_alias_bad, reason_alias_bad = sqlite_main_reuse.evaluate_relevance(
                base_env(GITHUB_EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge"),
                repo,
                get_changed_files=lambda _: ["README.md"],
                get_parents=lambda _: [PARENT_SHA, PR_HEAD_SHA],
            )
            self.assertEqual(status_alias_bad, "must_run", reason_alias_bad)
            assert_main_pr_no_proof(repo, td, "alias-bad-name", "package name `other`")

            # Missing `[package].name` fails closed.
            (repo / "packages/zstd/pion.toml").write_text("[package]\n", encoding="utf-8")
            with self.assertRaisesRegex(sqlite_main_reuse.ReuseError, r"\[package\]\.name"):
                sqlite_main_reuse._sqlite_closure(repo)

    def test_workflow_static_paths_cover_full_sqlite_closure(self) -> None:
        self.assertEqual(find_workflow_path_coverage_errors(REPO_ROOT, self.sqlite_wf), [])

    def test_workflow_static_paths_rejects_missing_workspace_dep_closure(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td) / "repo"
            repo.mkdir()
            extra = {
                "packages/zstd/pion.toml": '[package]\nname = "zstd"\n',
                "packages/sqlite/interop/win_lock/pion.toml": (
                    '[package]\nname = "win_lock"\n'
                    "[dependencies]\n"
                    "zstd = { workspace = true }\n"
                ),
            }
            root_toml = _minimal_root_toml(
                members=["packages/sqlite", "packages/zstd", "packages/other"],
                deps=[("sqlite", "packages/sqlite"), ("zstd", "packages/zstd"), ("other", "packages/other")],
            )
            _git_init_repo(repo, root_toml, _minimal_sqlite_files(extra))
            wf_without_zstd = "\n".join(
                line for line in self.sqlite_wf.splitlines() if "packages/zstd" not in line
            )
            errors = find_workflow_path_coverage_errors(repo, wf_without_zstd)
            self.assertTrue(errors)
            self.assertTrue(any("packages/zstd" in err for err in errors), errors)

    def test_workflow_oracle_cache_and_proof_artifact_config(self) -> None:
        self.assertNotIn("$RUNNER_TEMP/sqlite/sqlite3", self.sqlite_wf)
        self.assertNotIn("actions/cache@", self.sqlite_wf)
        self.assertEqual(
            self.sqlite_wf.count("actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02"),
            3,
        )
        self.assertIn("name: sqlite-scope-proof", self.sqlite_wf)
        self.assertIn("name: sqlite-oracle-key-linux-arm64", self.sqlite_wf)
        self.assertIn("name: sqlite-oracle-key-windows-x64", self.sqlite_wf)
        self.assertEqual(self.sqlite_wf.count("oracle-key.txt"), 4)
        self.assertEqual(
            self.sqlite_wf.splitlines().count("        if: github.event_name == 'pull_request'"),
            4,
        )
        self.assertEqual(self.sqlite_wf.count("if-no-files-found: error"), 3)
        self.assertEqual(self.sqlite_wf.count("retention-days: 7"), 3)
        self.assertEqual(self.sqlite_wf.count("actions/cache/restore@0057852bfaa89a56745cba8c7296529d2fc39830"), 2)
        self.assertEqual(self.sqlite_wf.count("actions/cache/save@0057852bfaa89a56745cba8c7296529d2fc39830"), 2)
        self.assertEqual(
            self.sqlite_wf.count("if: github.ref == 'refs/heads/main' && steps.sqlite-oracle-cache.outputs.cache-hit != 'true'"),
            2,
        )
        self.assertEqual(self.sqlite_wf.count("$RUNNER_TEMP/sqlite-oracle/sqlite3"), 3)
        self.assertIn("sqlite-oracle-v1-${{ runner.os }}-${{ runner.arch }}-3550000-c3408626159420e3-", self.sqlite_wf)
        self.assertIn("has_dll=0", self.sqlite_wf)
        self.assertIn("dll=%s", self.sqlite_wf)
        self.assertIn("dll=$has_dll", self.sqlite_wf)
        self.assertFalse(hasattr(sqlite_main_reuse, "make_github_getter"))
        self.assertFalse(hasattr(sqlite_main_reuse, "ORACLE_CACHE_PREFIXES"))

    def test_must_run_overrides_earlier_relevant_file(self) -> None:
        base_toml = (
            "[workspace]\n"
            'members = ["packages/sqlite"]\n'
            "[workspace.dependencies]\n"
            'sqlite = { path = "packages/sqlite" }\n'
            "[registry]\n"
            'url = "https://github.com/AFK-surf/pion-packages.git"\n'
        )
        non_canon_toml = base_toml.replace("[workspace]", "[ workspace ]", 1)
        ci_bumped = self.ci_wf.replace(f"  PION_REV: {PION_REV}", f"  PION_REV: {'a' * 40}", 1)
        self.assertNotEqual(ci_bumped, self.ci_wf)
        push_env = base_env(GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main", PUSH_BEFORE=PARENT_SHA)

        cases = [
            ["pion.toml", "packages/sqlite/src/x.pion"],
            ["packages/sqlite/src/x.pion", "pion.toml"],
            [".github/workflows/ci.yml", "pion.toml"],
        ]
        base_api = make_api()
        for changed_list in cases:
            with self.subTest(changed=changed_list):
                def _show(_r: pathlib.Path, rev: str, path: str) -> str:
                    if path == "pion.toml":
                        return base_toml if rev == "HEAD^1" else non_canon_toml
                    return self.ci_wf if rev == "HEAD^1" else ci_bumped

                api_calls: list[str] = []

                def _counting_api(path: str):
                    api_calls.append(path)
                    return base_api(path)

                status, reason = sqlite_main_reuse.evaluate_relevance(
                    push_env,
                    REPO_ROOT,
                    get_changed_files=lambda _r, cl=changed_list: cl,
                    get_file_at_rev=_show,
                    get_parents=lambda _r: [PARENT_SHA],
                )
                self.assertEqual(status, "must_run", reason)

                skip_eval, _ = sqlite_main_reuse.evaluate_reuse(
                    push_env,
                    self.sqlite_wf,
                    self.ci_wf,
                    _counting_api,
                    lambda: (TREE_SHA, PARENT_SHA, False),
                    now_utc=NOW_UTC,
                    check_relevance=lambda e, r, cl=changed_list: sqlite_main_reuse.evaluate_relevance(
                        e,
                        r,
                        get_changed_files=lambda _r2: cl,
                        get_file_at_rev=_show,
                        get_parents=lambda _r2: [PARENT_SHA],
                    ),
                    repo_root=REPO_ROOT,
                )
                self.assertFalse(skip_eval)
                self.assertEqual(api_calls, [])

                with tempfile.TemporaryDirectory() as td:
                    out_file = pathlib.Path(td) / "out"
                    with (
                        mock.patch.dict(
                            os.environ,
                            {**push_env, "GITHUB_TOKEN": "tok", "GITHUB_OUTPUT": str(out_file), "REPO_ROOT": str(REPO_ROOT)},
                            clear=False,
                        ),
                        mock.patch.object(sqlite_main_reuse.ci_path_gate, "_git_changed_files", return_value=changed_list),
                        mock.patch.object(sqlite_main_reuse.ci_path_gate, "_git_show_file", side_effect=_show),
                        mock.patch.object(sqlite_main_reuse, "_git_head_parents", return_value=[PARENT_SHA]),
                        mock.patch.object(sqlite_main_reuse, "make_github_client", return_value=(_counting_api, make_bytes_map({}))),
                        mock.patch("sys.stdout", new_callable=io.StringIO),
                    ):
                        rc = sqlite_main_reuse.main([])
                    self.assertEqual(rc, 0)
                    self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\nwrite_proof=false\n")
                    self.assertEqual(api_calls, [])

    def test_main_pr_irrelevant_does_not_require_github_token(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with (
                mock.patch.dict(
                    os.environ,
                    {
                        "GITHUB_EVENT_NAME": "pull_request",
                        "GITHUB_REF": "refs/pull/123/merge",
                        "GITHUB_TOKEN": "",
                        "GITHUB_OUTPUT": str(out_file),
                    },
                    clear=False,
                ),
                mock.patch.object(
                    sqlite_main_reuse,
                    "evaluate_relevance",
                    return_value=("irrelevant", "no SQLite-relevant paths changed"),
                ),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=true\nwrite_proof=false\n")

    def test_sparse_checkout_patterns_include_full_sqlite_closure(self) -> None:
        patterns = [
            "/.github/workflows/ci.yml",
            "/.github/workflows/sqlite-platforms.yml",
            "/pion.toml",
            "/pion.lock",
            "/scripts/ci_path_gate.py",
            "/scripts/sqlite_main_reuse.py",
            "/scripts/run_sqlite_win_suite.py",
            "/packages/*/pion.toml",
            "/packages/sqlite/interop/pion.toml",
            "/packages/sqlite/interop/adversarial_driver/pion.toml",
            "/packages/sqlite/interop/win_lock/pion.toml",
        ]
        for pat in patterns:
            self.assertIn(pat, self.sqlite_wf)

        with tempfile.TemporaryDirectory() as td:
            checkout = pathlib.Path(td) / "sparse"
            subprocess.run(
                ["git", "clone", "--no-checkout", "--local", str(REPO_ROOT), str(checkout)],
                check=True,
                capture_output=True,
            )
            subprocess.run(
                ["git", "-C", str(checkout), "sparse-checkout", "init", "--no-cone"],
                check=True,
                capture_output=True,
            )
            subprocess.run(
                ["git", "-C", str(checkout), "sparse-checkout", "set", *patterns],
                check=True,
                capture_output=True,
            )
            subprocess.run(
                ["git", "-C", str(checkout), "checkout", "-q", "HEAD"],
                check=True,
                capture_output=True,
            )
            closure = sqlite_main_reuse._sqlite_closure(checkout)
            full_closure = sqlite_main_reuse._sqlite_closure(REPO_ROOT)
            self.assertEqual(closure, full_closure)
            # Also confirm compute_sqlite_scope_hash matches full repo inside sparse checkout.
            self.assertEqual(
                sqlite_main_reuse.compute_sqlite_scope_hash(checkout, self.ci_wf),
                sqlite_main_reuse.compute_sqlite_scope_hash(REPO_ROOT, self.ci_wf),
            )

    def test_default_git_info_detects_win_suite_runner_change(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.email", "t@example.com"], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.name", "t"], check=True)
            (repo / "scripts").mkdir(parents=True)
            (repo / "scripts/run_sqlite_win_suite.py").write_text("# v1\n", encoding="utf-8")
            (repo / "README.md").write_text("base\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "base"], check=True)

            (repo / "README.md").write_text("docs\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "commit", "-qam", "docs only"], check=True)
            old_cwd = os.getcwd()
            try:
                os.chdir(repo)
                _tree, _parent, wf_changed = sqlite_main_reuse.default_git_info()
                self.assertFalse(wf_changed)

                (repo / "scripts/run_sqlite_win_suite.py").write_text("# v2\n", encoding="utf-8")
                subprocess.run(["git", "-C", str(repo), "commit", "-qam", "runner change"], check=True)
                _tree, _parent, wf_changed = sqlite_main_reuse.default_git_info()
                self.assertTrue(wf_changed)
            finally:
                os.chdir(old_cwd)


if __name__ == "__main__":
    unittest.main()
