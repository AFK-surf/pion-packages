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
        if fail_on and fail_on in path:
            raise urllib.error.URLError("boom")
        parsed = urllib.parse.urlsplit(path)
        qs = urllib.parse.parse_qs(parsed.query)
        if parsed.path.endswith("/actions/workflows/ci.yml/runs"):
            return {
                "total_count": len(runs_list) if runs_total is None else runs_total,
                "workflow_runs": runs_list,
            }
        if parsed.path.endswith(f"/actions/runs/{RUN_ID}/jobs"):
            return {
                "total_count": len(jobs_list) if jobs_total is None else jobs_total,
                "jobs": jobs_list,
            }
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


if __name__ == "__main__":
    unittest.main()
