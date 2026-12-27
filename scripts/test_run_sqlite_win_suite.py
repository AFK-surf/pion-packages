"""Unit tests for scripts/run_sqlite_win_suite.py."""

from __future__ import annotations

import contextlib
import io
import json
import pathlib
import shlex
import sys
import tempfile
import textwrap
import unittest

SCRIPTS_DIR = pathlib.Path(__file__).resolve().parent
if str(SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPTS_DIR))

import run_sqlite_win_suite  # noqa: E402


class RunSqliteWinSuiteTest(unittest.TestCase):
    def _write_fake_runner(self, directory: pathlib.Path, script_body: str) -> str:
        runner = directory / "fake_runner.py"
        runner.write_text(textwrap.dedent(script_body), encoding="utf-8")
        wrapper = directory / "run_fake.sh"
        wrapper.write_text(
            f"#!/bin/sh\nexec {shlex.quote(sys.executable)} -B {shlex.quote(str(runner))} \"$@\"\n",
            encoding="utf-8",
        )
        wrapper.chmod(0o755)
        return str(wrapper)

    def _write_build_json(self, directory: pathlib.Path, exe: str, tests: list[str], ok: bool = True) -> str:
        path = directory / "build.json"
        doc = {
            "ok": ok,
            "binaries": [{"binary": exe, "tests": tests, "env": {"FAKE_ENV": "1"}}],
        }
        path.write_text(json.dumps(doc), encoding="utf-8")
        return str(path)

    def test_partition_completeness_and_permutation_order(self) -> None:
        total = 53
        even_idxs, even_chunks, even_order = run_sqlite_win_suite.build_chunk_plan(total, 0, 2, 4, 4)
        odd_idxs, odd_chunks, odd_order = run_sqlite_win_suite.build_chunk_plan(total, 1, 2, 4, 4)

        self.assertEqual(sorted(even_idxs + odd_idxs), list(range(total)))
        self.assertEqual(len(set(even_idxs) & set(odd_idxs)), 0)
        self.assertEqual(sorted(even_order), list(range(len(even_chunks))))
        self.assertEqual(sorted(odd_order), list(range(len(odd_chunks))))
        # Alternating from both ends: hi, lo, hi-1, lo+1, ...
        self.assertEqual(even_order[:4], [len(even_chunks) - 1, 0, len(even_chunks) - 2, 1])
        self.assertEqual(odd_order[:4], [len(odd_chunks) - 1, 0, len(odd_chunks) - 2, 1])
        # Middle chunk finishes last.
        self.assertEqual(even_order[-1], len(even_chunks) // 2 - (1 if len(even_chunks) % 2 == 0 else 0))
        self.assertEqual(odd_order[-1], len(odd_chunks) // 2 - (1 if len(odd_chunks) % 2 == 0 else 0))
        self.assertEqual([i for c in even_chunks for i in c], even_idxs)
        self.assertEqual([i for c in odd_chunks for i in c], odd_idxs)

    def test_dynamic_work_stealing_deterministic_barrier(self) -> None:
        # With 2 workers and 3 chunks (0: [0,2], 1: [4,6], 2: [8,10]):
        # Submission order is [2, 0, 1]. Chunk 2 (first submitted) blocks waiting
        # for a marker file created by chunk 1. A static assignment ([2, 1] and [0])
        # deadlocks because worker A waits on chunk 2 and never reaches chunk 1.
        # Only a dynamic worker pool lets the worker that finishes chunk 0 steal
        # chunk 1 and unblock chunk 2.
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            marker = d / "unblock.flag"
            exe = self._write_fake_runner(
                d,
                f"""
                import pathlib, sys, time
                assert sys.argv[1] == "-2"
                token = sys.argv[2]
                idxs = sys.argv[3:]
                marker = pathlib.Path({str(marker)!r})
                if "8" in idxs:
                    deadline = time.monotonic() + 8.0
                    while not marker.exists() and time.monotonic() < deadline:
                        time.sleep(0.02)
                    if not marker.exists():
                        print("timed out waiting for marker", file=sys.stderr)
                        sys.exit(9)
                if "4" in idxs:
                    marker.write_text("ok", encoding="utf-8")
                eol = "\\r\\n" if "0" in idxs else "\\n"
                for _ in idxs:
                    sys.stdout.write(token + eol)
                sys.stdout.write(token + eol)
                sys.stdout.flush()
                """,
            )
            tests = [f"test_{i}" for i in range(12)]
            bj = self._write_build_json(d, exe, tests)
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(bj, 0, 2, workers=2, chunk_size=2, build_s="1", top_slow=3)
            self.assertEqual(rc, 0, buf.getvalue())
            out = buf.getvalue()
            self.assertIn("windows-sqlite suite 0/2: build_s=1s", out)
            self.assertIn("chunks=3 verified_ran=6 planned=6 total_pkg=12", out)
            self.assertIn("failed_chunks=0/3", out)
            self.assertIn("top 3 slow chunks:", out)

    def test_early_exit_zero_detected_via_completion_tokens(self) -> None:
        # Simulate index 0 calling os::exit(0) after emitting only 1 token (< K+1=3),
        # skipping index 2 in the same chunk [0, 2].
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            exe = self._write_fake_runner(
                d,
                """
                import sys
                assert sys.argv[1] == "-2"
                token = sys.argv[2]
                sys.stdout.write(token + "\\n")
                sys.stdout.flush()
                sys.exit(0)
                """,
            )
            tests = [f"t_{i}" for i in range(4)]
            bj = self._write_build_json(d, exe, tests)
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(bj, 0, 2, workers=1, chunk_size=2, build_s="0", top_slow=1)
            self.assertEqual(rc, 1)
            out = buf.getvalue()
            self.assertIn("incomplete completion tokens: got 1/3", out)
            self.assertIn("suspect_early_exit_index=2", out)
            self.assertIn("verified_ran=0 planned=2", out)
            self.assertIn("failed_chunks=1/1", out)

    def test_failing_chunk_and_non_utf8_bytes(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            exe = self._write_fake_runner(
                d,
                """
                import os, sys
                assert os.environ.get("FAKE_ENV") == "1"
                assert sys.argv[1] == "-2"
                token = sys.argv[2]
                idxs = sys.argv[3:]
                if "3" in idxs:
                    sys.stdout.buffer.write(b"boom out \\xff\\xfe\\n")
                    sys.stderr.buffer.write(b"boom err \\x80\\x81\\n")
                    sys.stdout.buffer.flush()
                    sys.stderr.buffer.flush()
                    sys.exit(7)
                for _ in idxs:
                    sys.stdout.buffer.write(token.encode("ascii") + b"\\n")
                sys.stdout.buffer.write(token.encode("ascii") + b"\\n")
                """,
            )
            tests = [f"t_{i}" for i in range(10)]
            bj = self._write_build_json(d, exe, tests)
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(bj, 1, 2, workers=2, chunk_size=2, build_s="2", top_slow=2)
            self.assertEqual(rc, 1)
            out = buf.getvalue()
            self.assertIn("::error title=test chunk failed::suite 1/2", out)
            self.assertIn("rc=7", out)
            self.assertIn("boom out", out)
            self.assertIn("boom err", out)
            self.assertIn("verified_ran=3 planned=5", out)
            self.assertIn("failed_chunks=1/3", out)

    def test_missing_executable_records_error_and_summary(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            missing = str(d / "does_not_exist_bin")
            bj = self._write_build_json(d, missing, ["a", "b"])
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(bj, 0, 1, workers=1, chunk_size=2, build_s="0", top_slow=1)
            self.assertEqual(rc, 1)
            out = buf.getvalue()
            self.assertIn("rc=None error=", out)
            self.assertIn("verified_ran=0 planned=2", out)
            self.assertIn("failed_chunks=1/1", out)

    def test_parameter_and_json_validation(self) -> None:
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(10, -1, 2, 4, 4)
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(10, 2, 2, 4, 4)
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(10, 0, 2, 0, 4)
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(10, 0, 2, 4, 0)
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(0, 0, 2, 4, 4)

        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            bad_ok = self._write_build_json(d, "/bin/true", ["a"], ok=False)
            with self.assertRaises(ValueError):
                run_sqlite_win_suite.run_suite(bad_ok, 0, 1, 1, 1, "0")
            empty_tests = self._write_build_json(d, "/bin/true", [], ok=True)
            with self.assertRaises(ValueError):
                run_sqlite_win_suite.run_suite(empty_tests, 0, 1, 1, 1, "0")


if __name__ == "__main__":
    unittest.main()
