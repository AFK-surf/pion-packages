"""Unit tests for scripts/sqlite_main_reuse.py."""

from __future__ import annotations

import base64
from datetime import datetime, timezone
import io
import os
import pathlib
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
            with mock.patch.dict(os.environ, {"GITHUB_TOKEN": "", "GITHUB_OUTPUT": str(out_file)}, clear=False):
                with mock.patch("sys.stdout", new_callable=io.StringIO):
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
                raise sqlite_main_reuse.BudgetExceededError("API time budget exhausted")
            return base_api(path)

        skip, reason = self._eval(api=budget_api)
        self.assertFalse(skip)
        self.assertIn("budget exhausted", reason)
        self.assertFalse(any(f"/actions/runs/{PREV_RUN_ID}/jobs" in p for p in seen_paths))

        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with (
                mock.patch.dict(
                    os.environ,
                    {**base_env(), "GITHUB_TOKEN": "tok", "GITHUB_OUTPUT": str(out_file)},
                    clear=False,
                ),
                mock.patch.object(sqlite_main_reuse, "make_github_getter", return_value=budget_api),
                mock.patch.object(sqlite_main_reuse, "default_git_info", return_value=(TREE_SHA, PARENT_SHA, False)),
                mock.patch("sys.stdout", new_callable=io.StringIO),
            ):
                rc = sqlite_main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(out_file.read_text(encoding="utf-8"), "skip_all=false\n")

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


if __name__ == "__main__":
    unittest.main()
