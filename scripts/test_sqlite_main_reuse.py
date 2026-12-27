"""Unit tests for scripts/sqlite_main_reuse.py."""

from __future__ import annotations

import base64
from datetime import datetime, timezone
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
PR_RUN_ID = 9001
PREV_RUN_ID = 8001
CUR_RUN_ID = 9999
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


def make_api(
    *,
    pulls: list[dict[str, object]] | None = None,
    pr_tree: str = TREE_SHA,
    pr_runs: list[dict[str, object]] | None = None,
    pr_runs_total: int | None = None,
    pr_jobs: list[dict[str, object]] | None = None,
    push_runs: list[dict[str, object]] | None = None,
    prev_jobs: list[dict[str, object]] | None = None,
    prev_pion_rev: str = PION_REV,
    warm_slots: set[str] | None = None,
    cache_bucket: str = BUCKET,
    cache_size: int = 1024,
    cache_total_override: int | None = None,
    fail_on: str | None = None,
):
    pulls_list = (
        [{"number": 783, "base": {"ref": "main", "sha": PARENT_SHA}, "head": {"sha": PR_HEAD_SHA}}]
        if pulls is None
        else pulls
    )
    pr_runs_list = (
        [
            {
                "id": PR_RUN_ID,
                "event": "pull_request",
                "head_sha": PR_HEAD_SHA,
                "status": "completed",
                "conclusion": "success",
                "run_attempt": 1,
                "path": ".github/workflows/sqlite-platforms.yml",
            }
        ]
        if pr_runs is None
        else pr_runs
    )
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

    def get(path: str):
        if fail_on and fail_on in path:
            raise urllib.error.URLError("boom")
        parsed = urllib.parse.urlsplit(path)
        qs = urllib.parse.parse_qs(parsed.query)
        if parsed.path.endswith(f"/commits/{MAIN_SHA}/pulls"):
            return pulls_list
        if parsed.path.endswith(f"/git/commits/{PR_HEAD_SHA}"):
            return {"tree": {"sha": pr_tree}}
        if parsed.path.endswith("/actions/workflows/sqlite-platforms.yml/runs"):
            event = qs.get("event", [""])[0]
            if event == "pull_request":
                return {
                    "total_count": len(pr_runs_list) if pr_runs_total is None else pr_runs_total,
                    "workflow_runs": pr_runs_list,
                }
            if event == "push":
                return {"total_count": len(push_runs_list), "workflow_runs": push_runs_list}
        if parsed.path.endswith(f"/actions/runs/{PR_RUN_ID}/jobs"):
            return {"total_count": len(pr_jobs_list), "jobs": pr_jobs_list}
        if parsed.path.endswith(f"/actions/runs/{PREV_RUN_ID}/jobs"):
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
            return {
                "total_count": len(entries) if cache_total_override is None else cache_total_override,
                "actions_caches": entries,
            }
        raise AssertionError(f"unexpected API call: {path}")

    return get


class SqliteMainReuseTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.sqlite_wf = SQLITE_WF.read_text(encoding="utf-8")
        cls.ci_wf = CI_WF.read_text(encoding="utf-8")

    def _eval(self, env=None, api=None, git_info=(TREE_SHA, PARENT_SHA, False)):
        return sqlite_main_reuse.evaluate_reuse(
            base_env() if env is None else env,
            self.sqlite_wf,
            self.ci_wf,
            make_api() if api is None else api,
            lambda: git_info,
            now_utc=NOW_UTC,
            check_relevance=lambda _e, _r: ("relevant", "test-relevant"),
        )

    def test_exact_pr_match_and_warm_bucket_skips(self) -> None:
        skip, reason = self._eval()
        self.assertTrue(skip)
        self.assertIn("reused PR #783 run 9001", reason)
        self.assertIn(BUCKET, reason)

    def test_mismatch_base_tree_or_workflow_edit_runs(self) -> None:
        skip, _ = self._eval(api=make_api(pr_tree="9" * 40))
        self.assertFalse(skip)
        skip, _ = self._eval(
            api=make_api(pulls=[{"number": 783, "base": {"ref": "main", "sha": "8" * 40}, "head": {"sha": PR_HEAD_SHA}}])
        )
        self.assertFalse(skip)
        skip, _ = self._eval(git_info=(TREE_SHA, PARENT_SHA, True))
        self.assertFalse(skip)

    def test_attempt_2_or_skipped_or_failed_job_runs(self) -> None:
        skip, _ = self._eval(
            api=make_api(
                pr_runs=[
                    {
                        "id": PR_RUN_ID,
                        "event": "pull_request",
                        "head_sha": PR_HEAD_SHA,
                        "status": "completed",
                        "conclusion": "success",
                        "run_attempt": 2,
                        "path": ".github/workflows/sqlite-platforms.yml",
                    }
                ]
            )
        )
        self.assertFalse(skip)
        bad_jobs = [make_job(n, PR_HEAD_SHA, run_attempt=2 if i == 0 else 1) for i, n in enumerate(JOB_NAMES)]
        skip, _ = self._eval(api=make_api(pr_jobs=bad_jobs))
        self.assertFalse(skip)
        skipped_jobs = [make_job(n, PR_HEAD_SHA, conclusion="skipped" if i == 2 else "success") for i, n in enumerate(JOB_NAMES)]
        skip, _ = self._eval(api=make_api(pr_jobs=skipped_jobs))
        self.assertFalse(skip)

    def test_cold_bucket_pion_rev_bump_or_missing_cas_runs(self) -> None:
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
        # One CAS slot missing or wrong bucket or zero bytes.
        skip, _ = self._eval(api=make_api(warm_slots={"sqlite-platforms", "sqlite-win-storage"}))
        self.assertFalse(skip)
        skip, _ = self._eval(api=make_api(cache_bucket="2026-12-26-h08"))
        self.assertFalse(skip)
        skip, _ = self._eval(api=make_api(cache_size=0))
        self.assertFalse(skip)

    def test_non_main_api_errors_truncation_and_missing_token_fail_closed(self) -> None:
        for overrides in (
            {"GITHUB_EVENT_NAME": "pull_request"},
            {"GITHUB_EVENT_NAME": "workflow_dispatch"},
            {"GITHUB_REF": "refs/heads/feat/x"},
            {"GITHUB_SHA": "bad"},
        ):
            with self.subTest(overrides=overrides):
                skip, _ = self._eval(env=base_env(**overrides))
                self.assertFalse(skip)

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
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\n")

    def test_api_time_budget_exhausted_fails_closed_and_exits_zero(self) -> None:
        now = [100.0]
        calls: list[float] = []

        def fake_clock() -> float:
            return now[0]

        def fake_opener(req, timeout: float):
            _ = req
            calls.append(timeout)
            # Advance past the 25s budget after the first request.
            now[0] += 30.0
            return io.BytesIO(b"[]")

        getter = sqlite_main_reuse.make_github_getter(
            "tok", timeout_s=10.0, budget_s=25.0, clock=fake_clock, opener=fake_opener
        )
        # First call runs with capped timeout=10.0s; second call hits deadline immediately without opening.
        self.assertEqual(getter("repos/a/b/commits/x/pulls"), [])
        with self.assertRaises(sqlite_main_reuse.BudgetExceededError):
            getter("repos/a/b/actions/caches")
        self.assertEqual(calls, [10.0])

        # Also verify evaluate_reuse stops immediately (even inside warmer loop) and main() exits 0.
        seen_paths: list[str] = []
        base_api = make_api(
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
            return base_api(path)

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
                    {**base_env(PUSH_BEFORE=PARENT_SHA), "GITHUB_TOKEN": "tok", "GITHUB_OUTPUT": str(out_file)},
                    clear=False,
                ),
                mock.patch.object(
                    sqlite_main_reuse,
                    "evaluate_relevance",
                    return_value=("relevant", "test-relevant"),
                ),
                mock.patch.object(sqlite_main_reuse, "_utc_now", return_value=NOW_UTC),
                mock.patch.object(sqlite_main_reuse, "make_github_getter", return_value=budget_api),
                mock.patch.object(sqlite_main_reuse, "default_git_info", return_value=(TREE_SHA, PARENT_SHA, False)),
                mock.patch("sys.stdout", cli_stdout),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\n")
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

        # PR with 0 API calls returns skip_all=True when irrelevant and False when relevant.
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

        # Parent directory added in pion.toml must trigger SQLite relevance.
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

        # push:main with mismatched PUSH_BEFORE (multi-commit push) returns must_run and NEVER enters PR reuse.
        status, _ = sqlite_main_reuse.evaluate_relevance(
            base_env(GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main", PUSH_BEFORE="7" * 40),
            REPO_ROOT,
            get_changed_files=lambda _: ["README.md"],
            get_parents=lambda _: [PARENT_SHA],
        )
        self.assertEqual(status, "must_run")

        # Even with a valid PR exact-tree + warm-bucket API mock, must_run returns False with 0 API calls.
        api_calls: list[str] = []
        base_api = make_api()

        def counting_api(path: str):
            api_calls.append(path)
            return base_api(path)

        skip_multi, _ = sqlite_main_reuse.evaluate_reuse(
            base_env(GITHUB_EVENT_NAME="push", GITHUB_REF="refs/heads/main", PUSH_BEFORE="7" * 40),
            self.sqlite_wf,
            self.ci_wf,
            counting_api,
            lambda: (TREE_SHA, PARENT_SHA, False),
            now_utc=NOW_UTC,
            repo_root=REPO_ROOT,
        )
        self.assertFalse(skip_multi)
        self.assertEqual(api_calls, [])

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
            counting_api,
            lambda: (TREE_SHA, PARENT_SHA, False),
            now_utc=NOW_UTC,
            check_relevance=lambda _e, _r: ("must_run", "missing manifest"),
        )
        self.assertFalse(skip_gate_err)
        self.assertEqual(api_calls, [])

        # workflow_dispatch always returns must_run.
        status, _ = sqlite_main_reuse.evaluate_relevance(
            base_env(GITHUB_EVENT_NAME="workflow_dispatch"),
            REPO_ROOT,
        )
        self.assertEqual(status, "must_run")

    def test_main_pr_irrelevant_end_to_end_real_merge_commit(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.email", "t@example.com"], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.name", "t"], check=True)
            # Minimal sqlite closure manifests so _union_closures succeeds offline.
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
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=true\n")

    def test_workflow_static_paths_cover_full_sqlite_closure(self) -> None:
        closure = sqlite_main_reuse.ci_path_gate._union_closures(
            REPO_ROOT, sqlite_main_reuse.SQLITE_ROOT_PACKAGES
        )
        sections: dict[str, list[str]] = {}
        cur_event: str | None = None
        in_paths = False
        for raw_line in self.sqlite_wf.splitlines():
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

        for event in ("push", "pull_request"):
            self.assertIn(event, sections)
            entries = sections[event]
            self.assertTrue(entries, f"empty paths list for {event}")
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
                self.assertTrue(
                    sqlite_main_reuse.ci_path_gate._matches_any([pkg_dir], prefixes),
                    f"{event}.paths missing recursive SQLite closure dir: {pkg_dir}",
                )
                self.assertFalse(
                    sqlite_main_reuse.ci_path_gate._matches_any([pkg_dir], exclusions),
                    f"{event}.paths excludes SQLite closure dir: {pkg_dir}",
                )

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
                        mock.patch.object(sqlite_main_reuse, "make_github_getter", return_value=_counting_api),
                        mock.patch("sys.stdout", new_callable=io.StringIO),
                    ):
                        rc = sqlite_main_reuse.main([])
                    self.assertEqual(rc, 0)
                    self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\n")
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
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=true\n")

    def test_sparse_checkout_patterns_include_full_sqlite_closure(self) -> None:
        patterns = [
            "/.github/workflows/ci.yml",
            "/.github/workflows/sqlite-platforms.yml",
            "/pion.toml",
            "/scripts/ci_path_gate.py",
            "/scripts/sqlite_main_reuse.py",
            "/scripts/run_sqlite_win_suite.py",
            "/packages/*/pion.toml",
            "/packages/sqlite/interop/pion.toml",
            "/packages/sqlite/interop/adversarial_driver/pion.toml",
        ]
        # Verify the exact patterns appear in the workflow file.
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
            closure = sqlite_main_reuse.ci_path_gate._union_closures(
                checkout, sqlite_main_reuse.SQLITE_ROOT_PACKAGES
            )
            full_closure = sqlite_main_reuse.ci_path_gate._union_closures(
                REPO_ROOT, sqlite_main_reuse.SQLITE_ROOT_PACKAGES
            )
            self.assertEqual(closure, full_closure)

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
