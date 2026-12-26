"""Unit tests for scripts/ci_path_gate.py."""

from __future__ import annotations

import io
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
REPO_ROOT = SCRIPTS_DIR.parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import ci_path_gate  # noqa: E402


class CiPathGateTest(unittest.TestCase):
    def _env(self, event: str = "pull_request") -> dict[str, str]:
        return {"GITHUB_EVENT_NAME": event}

    def test_real_repo_closures_include_previously_missing_deps(self) -> None:
        sqlite_closure = ci_path_gate.package_closure(REPO_ROOT, "packages/sqlite/interop")
        self.assertIn("packages/prop", sqlite_closure)
        self.assertIn("packages/url", sqlite_closure)
        self.assertIn("packages/sqlite_sql", sqlite_closure)
        self.assertIn("packages/sqlite_storage", sqlite_closure)

        limbo_closure = ci_path_gate.package_closure(REPO_ROOT, "packages/tls13/limbo")
        for dep in ("packages/hpke", "packages/mlkem1024", "packages/mlkem768", "packages/mlkem_core", "packages/webpki_roots"):
            self.assertIn(dep, limbo_closure)

        quic_closure = ci_path_gate.package_closure(REPO_ROOT, "packages/quic/interop/pq/driver")
        self.assertIn("packages/quic", quic_closure)
        self.assertIn("packages/tls13", quic_closure)
        self.assertNotIn("packages/sqlite", quic_closure)

    def test_sqlite_only_pr_and_merge_group(self) -> None:
        for event in ("pull_request", "merge_group"):
            with self.subTest(event=event):
                data_out, _ = ci_path_gate.evaluate_gates(
                    "data", self._env(event), REPO_ROOT, lambda _: ["packages/sqlite_sql/src/exec.pion"]
                )
                self.assertEqual(
                    data_out,
                    {"ctgrind": "false", "unicode": "false", "tzdb": "false", "pinyin": "false"},
                )
                interop_out, _ = ci_path_gate.evaluate_gates(
                    "interop", self._env(event), REPO_ROOT, lambda _: ["packages/sqlite_sql/src/exec.pion"]
                )
                self.assertEqual(interop_out["crypto_slow"], "false")
                self.assertEqual(interop_out["x509_limbo"], "false")
                self.assertEqual(interop_out["quic_tls_interop"], "false")
                self.assertEqual(interop_out["sqlite_interop"], "true")
                self.assertEqual(interop_out["wasm32_sqlite_storage"], "false")
                self.assertEqual(interop_out["wasm32_sqlite"], "true")
                self.assertEqual(interop_out["wasm32_hpke"], "false")
                self.assertEqual(interop_out["wasm32_any"], "true")
                self.assertEqual(interop_out["wasm32_paths"], "packages/sqlite")
                self.assertEqual(interop_out["wasm32_names"], "sqlite")
                self.assertEqual(interop_out["need_pion"], "true")

    def test_unrelated_package_skips_pion_and_all_optional_steps(self) -> None:
        interop_out, _ = ci_path_gate.evaluate_gates(
            "interop", self._env("pull_request"), REPO_ROOT, lambda _: ["packages/seep/src/main.pion"]
        )
        self.assertEqual(interop_out["need_pion"], "false")
        self.assertEqual(interop_out["wasm32_any"], "false")
        self.assertEqual(interop_out["wasm32_paths"], "")
        self.assertEqual(interop_out["wasm32_names"], "")
        self.assertEqual(interop_out["quic_tls_interop"], "false")
        self.assertEqual(interop_out["sqlite_interop"], "false")

    def test_shared_transitive_dep_triggers_both_sides(self) -> None:
        # packages/crypto is depended on by crypto/slow, tls13/limbo, quic/tls13 interop, sqlite interop, sqlite wasm, and hpke wasm.
        interop_out, _ = ci_path_gate.evaluate_gates(
            "interop", self._env("merge_group"), REPO_ROOT, lambda _: ["packages/crypto/src/lib.pion"]
        )
        for key in ("crypto_slow", "x509_limbo", "quic_tls_interop", "sqlite_interop", "wasm32_sqlite", "wasm32_hpke"):
            self.assertEqual(interop_out[key], "true", key)
        self.assertEqual(interop_out["wasm32_sqlite_storage"], "false")
        self.assertEqual(interop_out["wasm32_names"], "sqlite,hpke")

    def test_previously_missing_deps_now_trigger(self) -> None:
        out_prop, _ = ci_path_gate.evaluate_gates(
            "interop", self._env("pull_request"), REPO_ROOT, lambda _: ["packages/prop/src/lib.pion"]
        )
        self.assertEqual(out_prop["sqlite_interop"], "true")
        self.assertEqual(out_prop["wasm32_sqlite"], "true")

        out_mlkem, _ = ci_path_gate.evaluate_gates(
            "interop", self._env("pull_request"), REPO_ROOT, lambda _: ["packages/mlkem1024/src/lib.pion"]
        )
        self.assertEqual(out_mlkem["x509_limbo"], "true")
        self.assertEqual(out_mlkem["quic_tls_interop"], "true")

    def test_data_gates_match_exact_owners(self) -> None:
        cases = [
            (["packages/crypto_accel/native/aes_gcm.c"], {"ctgrind": "true", "unicode": "false", "tzdb": "false", "pinyin": "false"}),
            (["scripts/unicode_ucd.py"], {"ctgrind": "false", "unicode": "true", "tzdb": "false", "pinyin": "false"}),
            (["packages/tzdb/tools/gen_tzdb.py"], {"ctgrind": "false", "unicode": "false", "tzdb": "true", "pinyin": "false"}),
            (["packages/pinyin/data/pinyin.pion"], {"ctgrind": "false", "unicode": "false", "tzdb": "false", "pinyin": "true"}),
        ]
        for files, want in cases:
            with self.subTest(files=files):
                got, _ = ci_path_gate.evaluate_gates("data", self._env("pull_request"), REPO_ROOT, lambda _, f=files: f)
                self.assertEqual(got, want)

    def test_non_pr_global_triggers_and_errors_fail_open(self) -> None:
        for event in ("push", "workflow_dispatch", ""):
            with self.subTest(event=event):
                data_out, _ = ci_path_gate.evaluate_gates("data", self._env(event), REPO_ROOT, lambda _: [])
                self.assertTrue(all(v == "true" for v in data_out.values()))
                interop_out, _ = ci_path_gate.evaluate_gates("interop", self._env(event), REPO_ROOT, lambda _: [])
                self.assertEqual(interop_out["need_pion"], "true")
                self.assertEqual(interop_out["wasm32_names"], "sqlite_storage,sqlite,hpke")

        for gfile in ci_path_gate.GLOBAL_TRIGGERS:
            with self.subTest(global_file=gfile):
                got, _ = ci_path_gate.evaluate_gates("interop", self._env("pull_request"), REPO_ROOT, lambda _, g=gfile: [g])
                self.assertEqual(got["wasm32_names"], "sqlite_storage,sqlite,hpke")
                self.assertEqual(got["quic_tls_interop"], "true")
                self.assertEqual(got["sqlite_interop"], "true")

        def boom(_: pathlib.Path) -> list[str]:
            raise ci_path_gate.GateError("no parent")

        got, _ = ci_path_gate.evaluate_gates("interop", self._env("merge_group"), REPO_ROOT, boom)
        self.assertEqual(got["need_pion"], "true")
        self.assertEqual(got["wasm32_names"], "sqlite_storage,sqlite,hpke")

    def test_real_git_diff_and_rename_handling(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            repo = pathlib.Path(td)
            subprocess.run(["git", "init", "-q", str(repo)], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.email", "t@example.com"], check=True)
            subprocess.run(["git", "-C", str(repo), "config", "user.name", "t"], check=True)
            (repo / "packages/crypto_accel").mkdir(parents=True)
            (repo / "packages/crypto_accel/a.c").write_text("int x;\n", encoding="utf-8")
            subprocess.run(["git", "-C", str(repo), "add", "."], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "base"], check=True)
            # Single-commit repo has no HEAD^1 -> must fail-open.
            got_single, _ = ci_path_gate.evaluate_gates("data", self._env("pull_request"), repo)
            self.assertTrue(all(v == "true" for v in got_single.values()))

            # Rename out of crypto_accel still triggers ctgrind (--no-renames).
            (repo / "packages/other").mkdir(parents=True)
            subprocess.run(["git", "-C", str(repo), "mv", "packages/crypto_accel/a.c", "packages/other/b.c"], check=True)
            subprocess.run(["git", "-C", str(repo), "commit", "-qm", "mv"], check=True)
            got_mv, _ = ci_path_gate.evaluate_gates("data", self._env("pull_request"), repo)
            self.assertEqual(got_mv["ctgrind"], "true")
            self.assertEqual(got_mv["unicode"], "false")

    def test_prefix_boundary_and_main_output(self) -> None:
        # `packages/sqlite_other` must NOT match `packages/sqlite`.
        got, _ = ci_path_gate.evaluate_gates(
            "interop", self._env("pull_request"), REPO_ROOT, lambda _: ["packages/sqlite_other/src/main.pion"]
        )
        self.assertEqual(got["sqlite_interop"], "false")
        self.assertEqual(got["need_pion"], "false")

        with tempfile.TemporaryDirectory() as td:
            out_file = pathlib.Path(td) / "out"
            with mock.patch.dict(os.environ, {"GITHUB_EVENT_NAME": "push", "GITHUB_OUTPUT": str(out_file)}, clear=False):
                with mock.patch("sys.stdout", new_callable=io.StringIO):
                    rc = ci_path_gate.main(["--mode", "data", "--repo-root", str(REPO_ROOT)])
            self.assertEqual(rc, 0)
            self.assertEqual(
                out_file.read_text(encoding="utf-8"),
                "ctgrind=true\nunicode=true\ntzdb=true\npinyin=true\n",
            )


if __name__ == "__main__":
    unittest.main()
