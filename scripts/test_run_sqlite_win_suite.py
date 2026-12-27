"""Unit tests for scripts/run_sqlite_win_suite.py."""

from __future__ import annotations

import contextlib
import io
import json
import math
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

    def _write_build_json(
        self,
        directory: pathlib.Path,
        exe: str,
        tests: list[object],
        ok: bool = True,
    ) -> str:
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

    def test_lpt_cross_shard_partition_and_priority(self) -> None:
        slow_names = list(run_sqlite_win_suite.SLOW_TEST_WEIGHTS.keys())
        self.assertEqual(len(slow_names), 15)
        for name, weight in run_sqlite_win_suite.SLOW_TEST_WEIGHTS.items():
            self.assertTrue(isinstance(weight, float) and math.isfinite(weight) and weight > 0, name)

        # Case 1: all 15 real slow tests + normal tests + duplicate slow/normal names
        cases = [
            ("real_15_plus_dups", slow_names + [f"normal_{i}" for i in range(37)] + [slow_names[0], "normal_0"]),
            ("all_heavy", slow_names[:10]),
            ("zero_heavy", [f"plain_{i}" for i in range(29)]),
        ]
        for label, names in cases:
            for mod in (1, 2, 3, 4):
                all_idxs: list[int] = []
                shard_loads: list[float] = []
                for rem in range(mod):
                    idxs, chunks, order = run_sqlite_win_suite.build_chunk_plan(
                        len(names), rem, mod, workers=4, chunk_size=2, test_names=names
                    )
                    all_idxs.extend(idxs)
                    self.assertEqual([i for c in chunks for i in c], idxs, f"{label} mod={mod} rem={rem}")
                    self.assertEqual(sorted(order), list(range(len(chunks))), f"{label} mod={mod} rem={rem}")
                    heavy_in_shard = [i for i in idxs if names[i] in run_sqlite_win_suite.SLOW_TEST_WEIGHTS]
                    # Every heavy test is chunk_size=1 and ordered strictly before normal chunks.
                    heavy_cids = [cid for cid, c in enumerate(chunks) if any(i in heavy_in_shard for i in c)]
                    self.assertEqual(heavy_cids, list(range(len(heavy_in_shard))))
                    for cid in heavy_cids:
                        self.assertEqual(len(chunks[cid]), 1)
                    self.assertEqual(order[: len(heavy_cids)], heavy_cids)
                    # Heavy chunks are sorted by (-weight, index).
                    heavy_keys = [
                        (-run_sqlite_win_suite.SLOW_TEST_WEIGHTS[chunks_i_name], chunks[cid][0])
                        for cid in heavy_cids
                        for chunks_i_name in (names[chunks[cid][0]],)
                    ]
                    self.assertEqual(heavy_keys, sorted(heavy_keys))
                    shard_loads.append(
                        sum(run_sqlite_win_suite.SLOW_TEST_WEIGHTS[names[i]] for i in heavy_in_shard)
                    )
                self.assertEqual(sorted(all_idxs), list(range(len(names))), f"{label} mod={mod}")
                if mod == 2 and label == "real_15_plus_dups":
                    # LPT balances the 15+1 heavy tests tightly across 2 shards.
                    self.assertLessEqual(abs(shard_loads[0] - shard_loads[1]), 20.0, shard_loads)

    def test_lpt_parity_shift_immunity(self) -> None:
        # Place the 5 heaviest tests at even indices [0, 2, 4, 6, 8], then shift
        # by inserting 1, 2, 3 dummy tests at the head. Regardless of parity shift,
        # LPT must balance them evenly across rem=0 and rem=1 and partition cleanly.
        top5 = [
            "SQLITE_FULL on ANALYZE rolls back sqlite_stat1 cleanly in autocommit and explicit tx (DELETE & WAL)",
            "cross-process C SQLite and Pion mutual exclusion in DELETE and WAL modes",
            "tables made by CREATE TABLE AS SELECT open again",
            "a check of the stored schema is worth nothing after its transaction",
            "names stored before the schema cookie was set back stay taken after a rollback",
        ]
        base: list[str] = []
        for i in range(5):
            base.append(top5[i])
            base.append(f"filler_{i}")
        for shift in (0, 1, 2, 3):
            names = [f"head_{k}" for k in range(shift)] + base
            s0, c0, o0 = run_sqlite_win_suite.build_chunk_plan(
                len(names), 0, 2, workers=4, chunk_size=2, test_names=names
            )
            s1, c1, o1 = run_sqlite_win_suite.build_chunk_plan(
                len(names), 1, 2, workers=4, chunk_size=2, test_names=names
            )
            self.assertEqual(sorted(s0 + s1), list(range(len(names))))
            w0 = sum(run_sqlite_win_suite.SLOW_TEST_WEIGHTS.get(names[i], 0.0) for i in s0)
            w1 = sum(run_sqlite_win_suite.SLOW_TEST_WEIGHTS.get(names[i], 0.0) for i in s1)
            # Weights [85, 75, 65, 60, 50] -> LPT gives (85, 60)=145 vs (75, 65, 50)=190.
            self.assertEqual(sorted([w0, w1]), [145.0, 190.0], f"shift={shift}: w0={w0} w1={w1}")
            h0 = [i for i in s0 if names[i] in run_sqlite_win_suite.SLOW_TEST_WEIGHTS]
            h1 = [i for i in s1 if names[i] in run_sqlite_win_suite.SLOW_TEST_WEIGHTS]
            self.assertEqual(len(h0) + len(h1), 5)
            self.assertTrue(all(len(c) == 1 for c in c0[: len(h0)]))
            self.assertTrue(all(len(c) == 1 for c in c1[: len(h1)]))
            self.assertEqual(o0[: len(h0)], list(range(len(h0))))
            self.assertEqual(o1[: len(h1)], list(range(len(h1))))

    def test_lpt_invalid_weights_and_length_mismatch(self) -> None:
        with self.assertRaises(ValueError):
            run_sqlite_win_suite.build_chunk_plan(
                3, 0, 2, 2, 2, test_names=["a", "b"]
            )
        for bad_weight in (0, -1.0, float("nan"), float("inf"), float("-inf"), True, False, "10"):
            with self.subTest(bad_weight=bad_weight):
                with self.assertRaises(ValueError):
                    run_sqlite_win_suite.build_chunk_plan(
                        2, 0, 2, 2, 2, test_names=["slow", "fast"], slow_weights={"slow": bad_weight}  # type: ignore[dict-item]
                    )

    def test_run_suite_dispatches_heavy_dict_entries_first_and_logs_counts(self) -> None:
        heavy_a = "SQLITE_FULL on ANALYZE rolls back sqlite_stat1 cleanly in autocommit and explicit tx (DELETE & WAL)"
        heavy_b = "cross-process C SQLite and Pion mutual exclusion in DELETE and WAL modes"
        heavy_c = "tables made by CREATE TABLE AS SELECT open again"
        # Put heavy entries as dict {"name": ...} alongside normal and renamed entries.
        tests: list[object] = [
            {"name": "normal_0"},
            {"name": "normal_1"},
            {"name": heavy_c},
            {"name": "renamed_old_slow_test"},
            {"name": "normal_2"},
            {"name": heavy_a},
            {"name": "normal_3"},
            {"name": heavy_b},
            {"name": "normal_4"},
            {"name": "normal_5"},
        ]
        # With mod=2: LPT assigns heavy_a (85) -> rem=0, heavy_b (75) -> rem=1, heavy_c (65) -> rem=1.
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            log_path = d / "invocations.log"
            exe = self._write_fake_runner(
                d,
                f"""
                import pathlib, sys
                assert sys.argv[1] == "-2"
                token = sys.argv[2]
                idxs = sys.argv[3:]
                with open({str(log_path)!r}, "a", encoding="utf-8") as fh:
                    fh.write(",".join(idxs) + "\\n")
                for _ in idxs:
                    sys.stdout.write(token + "\\n")
                sys.stdout.write(token + "\\n")
                sys.stdout.flush()
                """,
            )
            bj = self._write_build_json(d, exe, tests)
            # Run rem=1 with workers=1 so invocation order strictly equals submission order.
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(
                    bj, rem=1, mod=2, workers=1, chunk_size=2, build_s="3", top_slow=3
                )
            self.assertEqual(rc, 0, buf.getvalue())
            invocations = log_path.read_text(encoding="utf-8").splitlines()
            # heavy_b is index 7 (75.0), heavy_c is index 2 (65.0). Both must run first as chunk_size=1.
            self.assertEqual(invocations[:2], ["7", "2"])
            out = buf.getvalue()
            self.assertIn("slow_chunks=2 slow_matched=2/3", out)
            self.assertIn("verified_ran=5 planned=5 total_pkg=10", out)
            self.assertIn("failed_chunks=0/", out)

            # Verify rem=0 gets heavy_a (index 5, weight 85.0) alone first.
            log_path.unlink()
            buf0 = io.StringIO()
            with contextlib.redirect_stdout(buf0):
                rc0 = run_sqlite_win_suite.run_suite(
                    bj, rem=0, mod=2, workers=1, chunk_size=2, build_s="3", top_slow=3
                )
            self.assertEqual(rc0, 0, buf0.getvalue())
            invocations0 = log_path.read_text(encoding="utf-8").splitlines()
            self.assertEqual(invocations0[0], "5")
            out0 = buf0.getvalue()
            self.assertIn("slow_chunks=1 slow_matched=1/3", out0)
            self.assertIn("verified_ran=5 planned=5 total_pkg=10", out0)

    def test_run_suite_handles_renamed_or_unmatched_entries_gracefully(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            d = pathlib.Path(td)
            exe = self._write_fake_runner(
                d,
                """
                import sys
                assert sys.argv[1] == "-2"
                token = sys.argv[2]
                idxs = sys.argv[3:]
                for _ in idxs:
                    sys.stdout.write(token + "\\n")
                sys.stdout.write(token + "\\n")
                sys.stdout.flush()
                """,
            )
            tests: list[object] = [{"name": f"renamed_{i}"} for i in range(6)]
            bj = self._write_build_json(d, exe, tests)
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                rc = run_sqlite_win_suite.run_suite(
                    bj, rem=0, mod=2, workers=2, chunk_size=2, build_s="1", top_slow=2
                )
            self.assertEqual(rc, 0, buf.getvalue())
            out = buf.getvalue()
            self.assertIn("slow_chunks=0 slow_matched=0/0", out)
            self.assertIn("verified_ran=3 planned=3 total_pkg=6", out)


if __name__ == "__main__":
    unittest.main()
