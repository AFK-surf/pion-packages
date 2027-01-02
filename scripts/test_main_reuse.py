"""Unit tests for scripts/main_reuse.py."""

from __future__ import annotations

import pathlib
import sys
import unittest
import urllib.error
import urllib.parse

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import main_reuse  # noqa: E402

SHA = "a" * 40
REPO = "AFK-surf/pion-packages"
RUN_ID = 123456
UCD_HASH = "1" * 64
TZDB_HASH = "2" * 64
PINYIN_HASH = "3" * 64
GO_HASH = "4" * 64

WORKFLOW_PATH = SCRIPTS_DIR.parent / ".github" / "workflows" / "ci.yml"

EXPECTED_CACHES = {
    "valgrind-debs-v1-Linux-X64-ubuntu-26.04-2.43-2ubuntu2.8",
    f"ucd-16.0.0-{UCD_HASH}",
    f"tzdb-data-{TZDB_HASH}",
    f"pinyin-data-{PINYIN_HASH}",
    "x509-limbo-5a527272010712a5f27ba70eaacb3cc3e72f30cd",
    "openssl-3.5.10-Linux-X64-static-v1",
    f"quic-interop-go-v2-Linux-X64-{GO_HASH}",
}


def base_env(**overrides: str) -> dict[str, str]:
    env = {
        "GITHUB_EVENT_NAME": "push",
        "GITHUB_REF": "refs/heads/main",
        "GITHUB_SHA": SHA,
        "GITHUB_REPOSITORY": REPO,
        "RUNNER_OS": "Linux",
        "RUNNER_ARCH": "X64",
        "OS_ID": "ubuntu-26.04",
        "LIBC_VER": "2.43-2ubuntu2.8",
        "HASH_UNICODE_UCD": UCD_HASH,
        "HASH_TZDB": TZDB_HASH,
        "HASH_PINYIN": PINYIN_HASH,
        "HASH_QUIC_GO_SUM": GO_HASH,
    }
    env.update(overrides)
    return env


def make_run(**overrides: object) -> dict[str, object]:
    run: dict[str, object] = {
        "id": RUN_ID,
        "event": "merge_group",
        "head_sha": SHA,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "path": ".github/workflows/ci.yml",
    }
    run.update(overrides)
    return run


def make_job(name: str, **overrides: object) -> dict[str, object]:
    job: dict[str, object] = {
        "name": name,
        "status": "completed",
        "conclusion": "success",
        "run_attempt": 1,
        "head_sha": SHA,
    }
    job.update(overrides)
    return job


def make_api(
    runs: list[dict[str, object]] | None = None,
    jobs: list[dict[str, object]] | None = None,
    caches: set[str] | None = None,
    runs_total: int | None = None,
    jobs_total: int | None = None,
    cache_entries: dict[str, dict[str, object]] | None = None,
    fail_on: str | None = None,
    jobs_by_run: dict[int, list[dict[str, object]]] | None = None,
    jobs_total_by_run: dict[int, int] | None = None,
    recorded_paths: list[str] | None = None,
):
    runs_list = [make_run()] if runs is None else runs
    jobs_list = (
        [
            make_job("Data tables and crypto_accel ctgrind"),
            make_job("Protocol interop and slow vectors"),
            make_job("fmt, check, test and wasm32 (all packages)"),
        ]
        if jobs is None
        else jobs
    )
    warm_caches = EXPECTED_CACHES if caches is None else caches

    def get(path: str):
        if recorded_paths is not None:
            recorded_paths.append(path)
        if fail_on and fail_on in path:
            raise urllib.error.URLError("boom")
        parsed = urllib.parse.urlsplit(path)
        qs = urllib.parse.parse_qs(parsed.query)
        if parsed.path.endswith("/actions/workflows/ci.yml/runs"):
            return {
                "total_count": len(runs_list) if runs_total is None else runs_total,
                "workflow_runs": runs_list,
            }
        if "/actions/runs/" in parsed.path and parsed.path.endswith("/jobs"):
            rid = int(parsed.path.split("/actions/runs/", 1)[1].split("/jobs", 1)[0])
            if jobs_by_run is not None and rid in jobs_by_run:
                rj = jobs_by_run[rid]
                rt = len(rj) if not jobs_total_by_run or rid not in jobs_total_by_run else jobs_total_by_run[rid]
                return {"total_count": rt, "jobs": rj}
            if rid == RUN_ID:
                return {
                    "total_count": len(jobs_list) if jobs_total is None else jobs_total,
                    "jobs": jobs_list,
                }
            raise AssertionError(f"unexpected run id in jobs lookup: {rid}")
        if parsed.path.endswith("/actions/caches"):
            key = qs.get("key", [""])[0]
            ref = qs.get("ref", [""])[0]
            if cache_entries and key in cache_entries:
                return cache_entries[key]
            # Mirror GitHub's prefix-match semantics.
            hits = [
                {"key": k, "ref": "refs/heads/main", "size_in_bytes": 1024}
                for k in sorted(warm_caches)
                if k.startswith(key) and ref == "refs/heads/main"
            ]
            return {"total_count": len(hits), "actions_caches": hits}
        raise AssertionError(f"unexpected API call: {path}")

    return get


class MainReuseTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.wf_text = WORKFLOW_PATH.read_text(encoding="utf-8")

    def test_exact_first_attempt_merge_group_and_warm_caches_skips_both(self) -> None:
        res, reasons = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": True})
        self.assertIn("reused merge_group run", reasons["skip_data_and_ctgrind"])
        self.assertIn("4 main cache(s) warm", reasons["skip_data_and_ctgrind"])
        self.assertIn("3 main cache(s) warm", reasons["skip_interop_and_vectors"])

    def test_run_attempt_2_never_skips(self) -> None:
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(runs=[make_run(run_attempt=2)]))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})

    def test_job_attempt_2_never_skips_that_job(self) -> None:
        jobs = [
            make_job("Data tables and crypto_accel ctgrind", run_attempt=2),
            make_job("Protocol interop and slow vectors", run_attempt=1),
        ]
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(jobs=jobs))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_bool_run_attempt_rejected(self) -> None:
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(runs=[make_run(run_attempt=True)]))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})

    def test_job_failure_skipped_cancelled_never_skips(self) -> None:
        for bad in ("failure", "skipped", "cancelled"):
            with self.subTest(conclusion=bad):
                jobs = [
                    make_job("Data tables and crypto_accel ctgrind", conclusion=bad),
                    make_job("Protocol interop and slow vectors", conclusion="success"),
                ]
                res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(jobs=jobs))
                self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_api_error_empty_and_non_main_push_never_skip(self) -> None:
        for fail_on in ("/runs", "/jobs", "/caches"):
            with self.subTest(fail_on=fail_on):
                res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(fail_on=fail_on))
                self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(runs=[]))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        for overrides in (
            {"GITHUB_EVENT_NAME": "pull_request"},
            {"GITHUB_EVENT_NAME": "workflow_dispatch"},
            {"GITHUB_EVENT_NAME": "merge_group"},
            {"GITHUB_REF": "refs/heads/feat/x"},
            {"GITHUB_SHA": "not-a-sha"},
        ):
            with self.subTest(overrides=overrides):
                res, _ = main_reuse.evaluate_reuse(base_env(**overrides), self.wf_text, make_api())
                self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})

    def test_missing_or_prefix_only_or_empty_cache_fails_closed(self) -> None:
        # Missing one interop cache: only interop runs; data-and-ctgrind still skips.
        caches = set(EXPECTED_CACHES) - {"openssl-3.5.10-Linux-X64-static-v1"}
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(caches=caches))
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": False})

        # Prefix match with different suffix must NOT pass exact-key check.
        prefix_only = (set(EXPECTED_CACHES) - {f"tzdb-data-{TZDB_HASH}"}) | {f"tzdb-data-{TZDB_HASH}-other"}
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(caches=prefix_only))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

        # Zero-byte cache entry fails closed.
        zero_byte = {
            f"pinyin-data-{PINYIN_HASH}": {
                "total_count": 1,
                "actions_caches": [
                    {"key": f"pinyin-data-{PINYIN_HASH}", "ref": "refs/heads/main", "size_in_bytes": 0}
                ],
            }
        }
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(cache_entries=zero_byte))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_truncated_responses_and_duplicate_jobs_fail_closed(self) -> None:
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(runs_total=101))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(jobs_total=101))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        dup_jobs = [
            make_job("Data tables and crypto_accel ctgrind"),
            make_job("Data tables and crypto_accel ctgrind"),
            make_job("Protocol interop and slow vectors"),
        ]
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(jobs=dup_jobs))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_unknown_cache_key_bump_or_missing_hash_fails_closed(self) -> None:
        res, _ = main_reuse.evaluate_reuse(base_env(HASH_UNICODE_UCD=""), self.wf_text, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

        bumped = self.wf_text.replace("openssl-3.5.10-", "openssl-3.5.11-")
        res, reasons = main_reuse.evaluate_reuse(base_env(), bumped, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": False})
        self.assertIn("openssl-3.5.11-", reasons["skip_interop_and_vectors"])

        added_save = self.wf_text.replace(
            "      - name: Check 60s duration target\n",
            "      - uses: actions/cache/save@0057852bfaa89a56745cba8c7296529d2fc39830\n"
            "        with:\n"
            "          path: /tmp/x\n"
            "          key: unknown-${{ hashFiles('new.lock') }}\n"
            "      - name: Check 60s duration target\n",
            1,
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), added_save, make_api())
        # Only verify `ci` isn't our target; check explicit target injection too.
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": True})

        added_target_save = self.wf_text.replace(
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
            "      - uses: actions/cache/save@0057852bfaa89a56745cba8c7296529d2fc39830\n"
            "        with:\n"
            "          path: /tmp/x\n"
            "          key: unknown-${{ hashFiles('new.lock') }}\n"
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), added_target_save, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_wrong_workflow_path_or_head_sha_rejected(self) -> None:
        res, _ = main_reuse.evaluate_reuse(
            base_env(), self.wf_text, make_api(runs=[make_run(path=".github/workflows/other.yml")])
        )
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        jobs = [
            make_job("Data tables and crypto_accel ctgrind", head_sha="b" * 40),
            make_job("Protocol interop and slow vectors"),
        ]
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, make_api(jobs=jobs))
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_combined_cache_or_setup_pion_save_or_changed_valgrind_fmt_fails_closed(self) -> None:
        combined = self.wf_text.replace(
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
            "      - uses: actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830 # v4\n"
            "        with:\n"
            "          path: /tmp/x\n"
            "          key: foo-v1\n"
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), combined, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

        pion_save = self.wf_text.replace(
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job interop-and-vectors duration:",
            "      - uses: AFK-surf/pion/.github/actions/setup-pion@a4bf0c26783db2fb37084e23e341a0f429042d5c\n"
            "        with:\n"
            "          mode: save # inline comment\n"
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job interop-and-vectors duration:",
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), pion_save, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": False})

        valgrind_changed = self.wf_text.replace("valgrind-debs-v1-", "valgrind-debs-v2-")
        res, _ = main_reuse.evaluate_reuse(base_env(), valgrind_changed, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

        no_key_save = self.wf_text.replace(
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
            "      - uses: actions/cache/save@0057852bfaa89a56745cba8c7296529d2fc39830 # v4\n"
            "        with:\n"
            "          path: /tmp/x\n"
            "      - name: Check 60s duration target\n        if: always()\n        run: |\n          ELAPSED=$(( $(date +%s) - JOB_START_EPOCH ))\n          echo \"Job data-and-ctgrind duration:",
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), no_key_save, make_api())
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": True})

    def test_in_progress_merge_group_reuses_completed_jobs_and_reach(self) -> None:
        recorded: list[str] = []
        runs = [make_run(status="in_progress", conclusion=None)]
        jobs = [
            make_job("fmt, check, test and wasm32 (all packages)", status="completed", conclusion="success"),
            make_job("Data tables and crypto_accel ctgrind", status="completed", conclusion="success"),
            make_job("Protocol interop and slow vectors", status="in_progress", conclusion=None),
        ]
        res, reasons = main_reuse.evaluate_reuse(
            base_env(), self.wf_text, make_api(runs=runs, jobs=jobs, recorded_paths=recorded)
        )
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": False})
        self.assertIn("run=in_progress", reasons["skip_data_and_ctgrind"])
        self.assertIn("status='in_progress'", reasons["skip_interop_and_vectors"])
        # Runs endpoint must NOT filter by status=success.
        runs_calls = [p for p in recorded if "/actions/workflows/ci.yml/runs" in p]
        self.assertEqual(len(runs_calls), 1)
        self.assertNotIn("status", urllib.parse.parse_qs(urllib.parse.urlsplit(runs_calls[0]).query))
        # Jobs endpoint is memoized across target jobs.
        self.assertEqual(sum(1 for p in recorded if p.endswith(f"/actions/runs/{RUN_ID}/jobs?per_page=100")), 1)

        reach_id, reach_reason = main_reuse.select_reach_run(REPO, SHA, self.wf_text, make_api(runs=runs, jobs=jobs))
        self.assertEqual(reach_id, RUN_ID)
        self.assertIn("run=in_progress", reach_reason)

    def test_run_status_and_conclusion_guards_fail_closed(self) -> None:
        bad_runs = [
            ("completed_failure", {"status": "completed", "conclusion": "failure"}),
            ("completed_cancelled", {"status": "completed", "conclusion": "cancelled"}),
            ("completed_null", {"status": "completed", "conclusion": None}),
            ("in_progress_failure", {"status": "in_progress", "conclusion": "failure"}),
            ("in_progress_cancelled", {"status": "in_progress", "conclusion": "cancelled"}),
            ("queued_null", {"status": "queued", "conclusion": None}),
            ("attempt_2", {"status": "in_progress", "conclusion": None, "run_attempt": 2}),
            ("bool_id", {"id": True}),
            ("zero_id", {"id": 0}),
        ]
        for label, overrides in bad_runs:
            with self.subTest(case=label):
                api = make_api(runs=[make_run(**overrides)])
                res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, api)
                self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
                reach_id, _ = main_reuse.select_reach_run(REPO, SHA, self.wf_text, api)
                self.assertIsNone(reach_id)

    def test_multi_run_descending_selection_and_no_masking(self) -> None:
        older_id, newer_id = 100, 200
        all_ok_jobs = [
            make_job("fmt, check, test and wasm32 (all packages)"),
            make_job("Data tables and crypto_accel ctgrind"),
            make_job("Protocol interop and slow vectors"),
        ]
        # Newly-spawned empty in_progress run falls through to older completed/success run.
        runs = [
            make_run(id=older_id, status="completed", conclusion="success"),
            make_run(id=newer_id, status="in_progress", conclusion=None),
        ]
        api = make_api(runs=runs, jobs_by_run={newer_id: [], older_id: all_ok_jobs})
        res, reasons = main_reuse.evaluate_reuse(base_env(), self.wf_text, api)
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": True})
        self.assertIn(f"run {older_id}", reasons["skip_data_and_ctgrind"])
        reach_id, _ = main_reuse.select_reach_run(REPO, SHA, self.wf_text, api)
        self.assertEqual(reach_id, older_id)

        # Completed run lacking job entry must fail closed (do NOT fall through).
        api_completed_empty = make_api(
            runs=[
                make_run(id=older_id, status="completed", conclusion="success"),
                make_run(id=newer_id, status="completed", conclusion="success"),
            ],
            jobs_by_run={newer_id: [], older_id: all_ok_jobs},
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_completed_empty)
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_completed_empty)[0])

        # Newer in_progress run with data=success and interop=in_progress:
        # data uses newer run; interop fails closed instead of masking with older run.
        api_mixed = make_api(
            runs=runs,
            jobs_by_run={
                newer_id: [
                    make_job("fmt, check, test and wasm32 (all packages)", status="completed", conclusion="success"),
                    make_job("Data tables and crypto_accel ctgrind", status="completed", conclusion="success"),
                    make_job("Protocol interop and slow vectors", status="in_progress", conclusion=None),
                ],
                older_id: all_ok_jobs,
            },
        )
        res, reasons = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_mixed)
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": False})
        self.assertIn(f"run {newer_id}", reasons["skip_data_and_ctgrind"])
        self.assertIn(f"run {newer_id}", reasons["skip_interop_and_vectors"])
        self.assertEqual(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_mixed)[0], newer_id)

        # Newer failed/cancelled run must never be masked by older passing run.
        for bad in ("failure", "cancelled"):
            with self.subTest(newer_conclusion=bad):
                api_newer_bad = make_api(
                    runs=[
                        make_run(id=older_id, status="completed", conclusion="success"),
                        make_run(id=newer_id, status="completed", conclusion=bad),
                    ],
                    jobs_by_run={newer_id: all_ok_jobs, older_id: all_ok_jobs},
                )
                res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_newer_bad)
                self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
                self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_newer_bad)[0])

        # Newer in_progress run with failed job must never be masked by older passing run.
        api_newer_job_fail = make_api(
            runs=runs,
            jobs_by_run={
                newer_id: [
                    make_job("fmt, check, test and wasm32 (all packages)", status="completed", conclusion="failure"),
                    make_job("Data tables and crypto_accel ctgrind", status="completed", conclusion="failure"),
                    make_job("Protocol interop and slow vectors", status="in_progress", conclusion=None),
                ],
                older_id: all_ok_jobs,
            },
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_newer_job_fail)
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_newer_job_fail)[0])

        # Truncated jobs list on newer run must fail closed (do NOT fall through).
        api_truncated = make_api(
            runs=runs,
            jobs_by_run={newer_id: [], older_id: all_ok_jobs},
            jobs_total_by_run={newer_id: 101},
        )
        res, _ = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_truncated)
        self.assertEqual(res, {"skip_data_and_ctgrind": False, "skip_interop_and_vectors": False})
        self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_truncated)[0])

        # Older cancelled run does NOT block newer eligible run.
        api_older_cancelled = make_api(
            runs=[
                make_run(id=older_id, status="completed", conclusion="cancelled"),
                make_run(id=newer_id, status="in_progress", conclusion=None),
            ],
            jobs_by_run={newer_id: all_ok_jobs},
        )
        res, reasons = main_reuse.evaluate_reuse(base_env(), self.wf_text, api_older_cancelled)
        self.assertEqual(res, {"skip_data_and_ctgrind": True, "skip_interop_and_vectors": True})
        self.assertIn(f"run {newer_id}", reasons["skip_data_and_ctgrind"])
        self.assertEqual(main_reuse.select_reach_run(REPO, SHA, self.wf_text, api_older_cancelled)[0], newer_id)

    def test_select_reach_run_guards_and_cli(self) -> None:
        import io
        import os
        from unittest import mock

        # Truncated runs list, wrong ci job name, and invalid repo/sha fail closed.
        self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, make_api(runs_total=101))[0])
        self.assertIsNone(main_reuse.select_reach_run("bad", SHA, self.wf_text, make_api())[0])
        self.assertIsNone(main_reuse.select_reach_run(REPO, "not-a-sha", self.wf_text, make_api())[0])
        renamed = self.wf_text.replace(
            "    name: fmt, check, test and wasm32 (all packages)",
            "    name: renamed ci job",
            1,
        )
        self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, renamed, make_api())[0])

        # Bad ci job states fail closed.
        for bad in (
            {"status": "in_progress", "conclusion": None},
            {"status": "completed", "conclusion": "failure"},
            {"status": "completed", "conclusion": "cancelled"},
            {"run_attempt": 2},
            {"head_sha": "b" * 40},
        ):
            with self.subTest(bad_ci_job=bad):
                jobs = [make_job("fmt, check, test and wasm32 (all packages)", **bad)]
                self.assertIsNone(main_reuse.select_reach_run(REPO, SHA, self.wf_text, make_api(jobs=jobs))[0])

        # CLI mode emits only run ID to stdout and exits 0 (using GH_TOKEN).
        out = io.StringIO()
        err = io.StringIO()
        with mock.patch.dict(
            os.environ,
            {"GITHUB_TOKEN": "", "GH_TOKEN": "tok", "CI_WORKFLOW_PATH": str(WORKFLOW_PATH)},
            clear=False,
        ):
            with mock.patch.object(main_reuse, "make_github_getter", return_value=make_api()):
                with mock.patch("sys.stdout", out), mock.patch("sys.stderr", err):
                    rc = main_reuse.main(["--select-reach-run", "--repo", REPO, "--head-sha", SHA])
        self.assertEqual(rc, 0)
        self.assertEqual(out.getvalue().strip(), str(RUN_ID))
        self.assertIn("selected merge_group run", err.getvalue())

        # Missing token fails open with empty stdout and exit 0.
        out = io.StringIO()
        err = io.StringIO()
        with mock.patch.dict(os.environ, {"GITHUB_TOKEN": "", "GH_TOKEN": ""}, clear=False):
            with mock.patch("sys.stdout", out), mock.patch("sys.stderr", err):
                rc = main_reuse.main(["--select-reach-run", "--repo", REPO, "--head-sha", SHA])
        self.assertEqual(rc, 0)
        self.assertEqual(out.getvalue(), "")
        self.assertIn("missing GITHUB_TOKEN/GH_TOKEN", err.getvalue())

    def test_main_without_token_exits_zero_and_writes_false(self) -> None:
        import io
        import os
        import tempfile
        from unittest import mock

        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with mock.patch.dict(os.environ, {"GITHUB_TOKEN": "", "GITHUB_OUTPUT": str(out_file)}, clear=False):
                with mock.patch("sys.stdout", new_callable=io.StringIO):
                    rc = main_reuse.main([])
            self.assertEqual(rc, 0)
            self.assertEqual(
                out_file.read_text(encoding="utf-8"),
                "skip_data_and_ctgrind=false\nskip_interop_and_vectors=false\n",
            )


class TestMergeGroupReachReuse(unittest.TestCase):
    def setUp(self) -> None:
        self.wf_text = WORKFLOW_PATH.read_text(encoding="utf-8")
        self.ci_job = main_reuse.extract_job_block(self.wf_text, "ci")
        self.steps = main_reuse._split_job_steps(self.ci_job)

    def _find_step(self, step_name: str) -> list[str]:
        for group in self.steps:
            for line in group:
                if line.strip() == f"- name: {step_name}" or line.strip() == f"name: {step_name}":
                    return group
        raise AssertionError(f"step `{step_name}` not found in `ci` job")

    @staticmethod
    def _extract_run_script(step_lines: list[str]) -> str:
        import textwrap

        for idx, line in enumerate(step_lines):
            if line.strip() == "run: |":
                return textwrap.dedent("\n".join(step_lines[idx + 1 :])) + "\n"
        raise AssertionError("`run: |` block not found in step")

    def _extract_test_validator(self) -> str:
        import re

        run_script = self._extract_run_script(self._find_step("pionc test"))
        m = re.search(
            r'python3 - "\$RUNNER_TEMP/test\.json" "\$rc" "\$WRITE_REACH" "\$BASELINE" <<\'EOF\'\n(.*?)\nEOF',
            run_script,
            re.S,
        )
        self.assertIsNotNone(m, "Python validator heredoc not found in pionc test step")
        return m.group(1) + "\n"

    def _make_test_json(
        self,
        *,
        pkgs: int = 238,
        total: int = 1656,
        passed: int | None = None,
        failed: int = 0,
        deps_skipped: int = 0,
        ok: bool = True,
        selection: dict[str, object] | None = None,
        reach_snapshot: dict[str, object] | None = None,
        include_selection: bool = True,
    ) -> dict[str, object]:
        passed_n = total if passed is None else passed
        doc: dict[str, object] = {
            "ok": ok,
            "packages": [f"pkg_{i}" for i in range(pkgs)],
            "total": total,
            "passed": passed_n,
            "failed": failed,
            "deps_skipped": deps_skipped,
            "tests": [{"pkg": f"pkg_{i % pkgs}", "name": f"t_{i}", "ok": i < passed_n} for i in range(total)],
        }
        if include_selection and selection is not None:
            doc["selection"] = selection
        if reach_snapshot is not None:
            doc["reach_snapshot"] = reach_snapshot
        return doc

    def _make_selection(
        self,
        *,
        pkgs: int = 238,
        mode: str = "affected",
        cand: int = 16248,
        chosen: int = 1656,
        fallback_first: dict[str, object] | None = None,
    ) -> dict[str, object]:
        skipped = cand - chosen
        entries: list[dict[str, object]] = []
        for i in range(pkgs):
            if i == 0 and fallback_first is not None:
                entries.append(fallback_first)
            elif i == 0:
                entries.append({"package": f"pkg_{i}", "candidates": chosen, "selected": chosen, "skipped": 0})
            elif i == 1:
                rem = cand - chosen
                entries.append({"package": f"pkg_{i}", "candidates": rem, "selected": 0, "skipped": rem})
            else:
                entries.append({"package": f"pkg_{i}", "candidates": 0, "selected": 0, "skipped": 0})
        return {"mode": mode, "packages": entries}

    def test_ci_reach_step_wires_merge_group_and_keeps_guards(self) -> None:
        reach = "\n".join(self._find_step("Find the merge queue's reach snapshot"))
        self.assertIn("github.event_name == 'merge_group'", reach)
        self.assertIn("steps.cas-cold.outputs.cold != 'true'", reach)
        self.assertIn("MERGE_BASE_SHA: ${{ github.event.merge_group.base_sha }}", reach)
        self.assertIn("timeout-minutes: 3", self.ci_job)
        keep = "\n".join(self._find_step("Keep the reach snapshot for the main push of this tree"))
        self.assertIn("github.event_name == 'merge_group' && steps.test.outputs.snapshot == 'true'", keep)
        self.assertIn("if: ${{ !((github.event_name == 'workflow_dispatch' && github.ref == 'refs/heads/main' && inputs.pion_rev != '' && steps.cas-cold.outputs.cold == 'true')", "\n".join(self._find_step("pionc test")))

    def test_set_args_stacks_write_reach_and_affected_from(self) -> None:
        import subprocess
        import tempfile

        run_script = self._extract_run_script(self._find_step("pionc test"))
        lines = run_script.splitlines()
        snippet_lines = []
        for line in lines:
            if line.startswith("sh scripts/ci_test_tmp.sh "):
                break
            snippet_lines.append(line)
        snippet = "\n".join(snippet_lines) + '\nprintf "%s\\n" "$@"\n'

        cases = [
            ("", "", []),
            ("true", "", ["--write-reach", "/tmp/rt/reach-snap/snap.json"]),
            ("", "/tmp/base/snap.json", ["--affected-from", "/tmp/base/snap.json"]),
            (
                "true",
                "/tmp/base/snap.json",
                ["--write-reach", "/tmp/rt/reach-snap/snap.json", "--affected-from", "/tmp/base/snap.json"],
            ),
        ]
        for shell in ("sh", "bash"):
            for write_reach, baseline, expected in cases:
                with tempfile.TemporaryDirectory() as td:
                    rt = str(pathlib.Path(td) / "rt")
                    env = {"PATH": "/usr/bin:/bin", "RUNNER_TEMP": rt, "WRITE_REACH": write_reach, "BASELINE": baseline}
                    proc = subprocess.run([shell, "-c", snippet], env=env, text=True, capture_output=True, check=True)
                    got = [ln.replace(rt, "/tmp/rt") for ln in proc.stdout.splitlines() if ln]
                    self.assertEqual(got, expected, msg=f"{shell} write={write_reach!r} base={baseline!r}")

    def test_reach_validator_reuse_and_write_matrix(self) -> None:
        import json
        import subprocess
        import tempfile

        validator = self._extract_test_validator()

        def run_val(doc: dict[str, object], rc: str, write: str, baseline: str) -> subprocess.CompletedProcess[str]:
            with tempfile.TemporaryDirectory() as td:
                p = pathlib.Path(td) / "test.json"
                p.write_text(json.dumps(doc), encoding="utf-8")
                return subprocess.run(
                    [sys.executable, "-B", "-", str(p), rc, write, baseline],
                    input=validator,
                    text=True,
                    capture_output=True,
                )

        good_sel = self._make_selection(cand=16248, chosen=1656)
        ok_res = run_val(
            self._make_test_json(total=1656, selection=good_sel, reach_snapshot={"written": True}),
            "0",
            "true",
            "/base.json",
        )
        self.assertEqual(ok_res.returncode, 0, ok_res.stdout + ok_res.stderr)

        # Exit 4 (snapshot not written for non-dup reason) passes with warning.
        no_snap_res = run_val(
            self._make_test_json(
                total=1656, selection=good_sel, reach_snapshot={"written": False, "error": "reach_unavailable"}
            ),
            "4",
            "true",
            "/base.json",
        )
        self.assertEqual(no_snap_res.returncode, 0, no_snap_res.stdout + no_snap_res.stderr)
        self.assertIn("::warning title=reach snapshot not written::", no_snap_res.stdout)

        # Exit 4 with dup_test_name must hard-fail.
        dup_res = run_val(
            self._make_test_json(
                total=1656, selection=good_sel, reach_snapshot={"written": False, "error": "dup_test_name"}
            ),
            "4",
            "true",
            "/base.json",
        )
        self.assertNotEqual(dup_res.returncode, 0)

        # Exit 0 while writing must prove reach_snapshot.written is True.
        for bad_snap in (None, {"written": False}):
            res = run_val(
                self._make_test_json(total=1656, selection=good_sel, reach_snapshot=bad_snap),
                "0",
                "true",
                "/base.json",
            )
            self.assertNotEqual(res.returncode, 0, msg=f"bad_snap={bad_snap!r}")

        # Selection invariants must hold under reuse+write.
        bad_selections = [
            self._make_selection(mode="full", cand=16248, chosen=1656),
            self._make_selection(cand=7799, chosen=1656),
            {"mode": "affected", "packages": [{"package": "p", "candidates": 16248, "selected": 1656, "skipped": 10}] + [{"package": f"q_{i}", "candidates": 0, "selected": 0, "skipped": 0} for i in range(237)]},
            self._make_selection(
                cand=16248,
                chosen=1656,
                fallback_first={"package": "pkg_0", "candidates": 1656, "selected": 1655, "skipped": 1, "fallback_reason": "env_changed"},
            ),
        ]
        for bad_sel in bad_selections:
            res = run_val(
                self._make_test_json(total=1656, selection=bad_sel, reach_snapshot={"written": True}),
                "0",
                "true",
                "/base.json",
            )
            self.assertNotEqual(res.returncode, 0, msg=f"bad_sel={bad_sel['mode']}")

        # total != chosen fails.
        res = run_val(
            self._make_test_json(total=1655, selection=good_sel, reach_snapshot={"written": True}),
            "0",
            "true",
            "/base.json",
        )
        self.assertNotEqual(res.returncode, 0)

        # write-only (no baseline) requires full run without selection AND written=True on rc=0.
        res = run_val(
            self._make_test_json(total=7800, include_selection=False, reach_snapshot={"written": True}),
            "0",
            "true",
            "",
        )
        self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
        res_missing_snap = run_val(
            self._make_test_json(total=7800, include_selection=False, reach_snapshot=None),
            "0",
            "true",
            "",
        )
        self.assertNotEqual(res_missing_snap.returncode, 0)

    def test_find_reach_step_merge_group_reuse_and_fail_open(self) -> None:
        import json
        import os
        import stat
        import subprocess
        import tempfile

        script = self._extract_run_script(self._find_step("Find the merge queue's reach snapshot"))

        def git(repo: pathlib.Path, *args: str) -> str:
            return subprocess.run(
                ["git", "-C", str(repo), *args],
                check=True,
                text=True,
                capture_output=True,
                env={
                    "PATH": os.environ["PATH"],
                    "GIT_AUTHOR_NAME": "t",
                    "GIT_AUTHOR_EMAIL": "t@example.com",
                    "GIT_COMMITTER_NAME": "t",
                    "GIT_COMMITTER_EMAIL": "t@example.com",
                },
            ).stdout.strip()

        def run_case(
            *,
            event_name: str = "merge_group",
            merge_base_sha: str | None = None,
            api_run_id: str = "424242",
            snap_tree: str | None = None,
            snap_verified: bool = True,
            snap_pkgs: int = 238,
            download_ok: bool = True,
            unrelated_sha: bool = False,
        ) -> tuple[str, str]:
            with tempfile.TemporaryDirectory() as td:
                root = pathlib.Path(td)
                repo = root / "repo"
                repo.mkdir()
                git(repo, "init", "-b", "main")
                (repo / "a.txt").write_text("base\n", encoding="utf-8")
                git(repo, "add", "a.txt")
                git(repo, "commit", "-m", "base")
                base_sha = git(repo, "rev-parse", "HEAD")
                base_tree = git(repo, "rev-parse", "HEAD^{tree}")

                (repo / "b.txt").write_text("head\n", encoding="utf-8")
                git(repo, "add", "b.txt")
                git(repo, "commit", "-m", "head")
                head_sha = git(repo, "rev-parse", "HEAD")

                other_sha = "f" * 40
                if unrelated_sha:
                    git(repo, "checkout", "--orphan", "other")
                    (repo / "c.txt").write_text("other\n", encoding="utf-8")
                    git(repo, "add", "c.txt")
                    git(repo, "commit", "-m", "other")
                    other_sha = git(repo, "rev-parse", "HEAD")
                    git(repo, "checkout", "main")

                scripts_dir = repo / "scripts"
                scripts_dir.mkdir()
                (scripts_dir / "main_reuse.py").write_text(
                    "import sys\n"
                    "assert '--select-reach-run' in sys.argv, sys.argv\n"
                    f"assert '--repo' in sys.argv and sys.argv[sys.argv.index('--repo') + 1] == {REPO!r}, sys.argv\n"
                    "assert '--head-sha' in sys.argv, sys.argv\n"
                    f"print({api_run_id!r})\n",
                    encoding="utf-8",
                )

                bin_dir = root / "bin"
                bin_dir.mkdir()
                gh_path = bin_dir / "gh"
                tree_to_write = base_tree if snap_tree is None else snap_tree
                snap_body = json.dumps(
                    {
                        "format": "reach-snap-v2",
                        "hash_mode": "noline-v1",
                        "verified": snap_verified,
                        "packages": [{"package": f"p{i}"} for i in range(snap_pkgs)],
                    }
                )
                gh_path.write_text(
                    "#!/bin/sh\n"
                    'if [ "$1" = "run" ] && [ "$2" = "download" ]; then\n'
                    f'  if [ "{1 if download_ok else 0}" -ne 1 ]; then exit 1; fi\n'
                    '  D=""\n'
                    '  while [ $# -gt 0 ]; do\n'
                    '    if [ "$1" = "-D" ]; then D="$2"; shift 2; else shift; fi\n'
                    "  done\n"
                    '  mkdir -p "$D"\n'
                    f'  printf "%s\\n" "{tree_to_write}" > "$D/tree"\n'
                    f"  cat <<'SNAP' > \"$D/snap.json\"\n{snap_body}\nSNAP\n"
                    "  exit 0\n"
                    "fi\n"
                    "exit 1\n",
                    encoding="utf-8",
                )
                gh_path.chmod(gh_path.stat().st_mode | stat.S_IXUSR)

                out_file = root / "gh_out"
                out_file.write_text("", encoding="utf-8")
                runner_temp = root / "rt"
                runner_temp.mkdir()
                target = other_sha if unrelated_sha else (base_sha if merge_base_sha is None else merge_base_sha)
                env = {
                    "PATH": f"{bin_dir}:{os.environ['PATH']}",
                    "GITHUB_OUTPUT": str(out_file),
                    "RUNNER_TEMP": str(runner_temp),
                    "REPO": REPO,
                    "EVENT_NAME": event_name,
                    "GITHUB_SHA": head_sha,
                    "PR_BASE_SHA": "",
                    "MERGE_BASE_SHA": target,
                    "CAS_HIT": "true",
                    "CAS_COLD": "false",
                }
                proc = subprocess.run(
                    ["bash", "-euo", "pipefail", "-c", script],
                    cwd=repo,
                    env=env,
                    text=True,
                    capture_output=True,
                )
                self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
                return out_file.read_text(encoding="utf-8"), proc.stdout

        # Matching base_sha succeeds with baseline set and verified NOT set.
        out, log = run_case()
        self.assertIn("baseline=", out)
        self.assertNotIn("verified=", out)
        self.assertIn("for merge_group", log)

        # Fail-open cases: exit 0, empty outputs.
        for name, kwargs in [
            ("empty_sha", {"merge_base_sha": ""}),
            ("short_sha", {"merge_base_sha": "deadbeef"}),
            ("invalid_sha", {"merge_base_sha": "not-a-sha"}),
            ("unrelated_sha", {"unrelated_sha": True}),
            ("no_run", {"api_run_id": ""}),
            ("download_fail", {"download_ok": False}),
            ("tree_mismatch", {"snap_tree": "0" * 40}),
            ("unverified_snap", {"snap_verified": False}),
            ("too_few_pkgs", {"snap_pkgs": 10}),
        ]:
            out, _ = run_case(**kwargs)
            self.assertEqual(out, "", msg=f"case={name} unexpectedly produced output: {out!r}")


if __name__ == "__main__":
    unittest.main()
