"""Regression tests: A/B timing must only pair runs that are exactly the planned measurement."""
import gzip
import json
import os
import shutil
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

sys.path.insert(0, support.BENCH)
import aa_stats  # noqa: E402
import aa_timing  # noqa: E402
import expected  # noqa: E402

TWO = [("two", "cropbox_rotate_2page.pdf", 0, 1, None)]
ENTRY = {"id": "doc1", "bucket": "vector", "sha256": "0" * 64, "pages": {"first": 0, "last": 1}}


def plan(repeat=2, rounds=4, entries=(ENTRY,), sizes=(256,), mode="timing", kinds=None):
    return expected.sample_plan({"entries": list(entries)}, kinds or {"A": "native", "B": "native"},
                                list(sizes), 0, rounds, repeat, mode)


def rows(the_plan, value=lambda key: 1000000 + key[0] * 1000):
    """All expected rows of a plan as {key: line}, in a stable order."""
    out = {}
    for key, (phase, bucket, status) in sorted(expected.expected_rows(the_plan).items(), key=str):
        rnd, px, ident, side, kind, page, iteration = key
        out[key] = f"{rnd}\t{phase}\t{px}\t{ident}\t{bucket}\t{side}\t0\t{kind}\t{page}\t{iteration}\t{value(key)}\t{status}\n"
    return out


def write(path, the_plan, lines):
    with open(path, "w", encoding="utf-8") as out:
        out.write("#plan " + json.dumps(the_plan) + "\n" + "\t".join(expected.SAMPLE_COLUMNS) + "\n")
        out.writelines(lines)


def find(table, **want):
    names = ("round", "px", "id", "side", "kind", "page", "iter")
    return next(key for key in table if all(key[names.index(name)] == value for name, value in want.items()))


class AaStats(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.path = os.path.join(self.tmp, "samples.tsv")
        self.plan = plan()
        self.rows = rows(self.plan)

    def stats(self, lines=None, the_plan=None):
        write(self.path, the_plan or self.plan, list(self.rows.values()) if lines is None else lines)
        code, out, err = support.run("aa_stats.py", self.path)
        first = next((line for line in err.splitlines() if line.startswith("aa_stats")), "ok")
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {code}: {first}\n")
        return code, out, err

    def rejected(self, lines, text, the_plan=None):
        code, out, err = self.stats(lines, the_plan)
        self.assertEqual(code, 1)
        self.assertNotIn("ratio", out)
        self.assertNotIn("0000", out)
        self.assertIn(text, err)

    def edited(self, key, column, new):
        fields = self.rows[key].rstrip("\n").split("\t")
        fields[expected.SAMPLE_COLUMNS.index(column)] = str(new)
        return [("\t".join(fields) + "\n") if other == key else line for other, line in self.rows.items()]

    def test_planned_measurement_gives_ratios_cold_and_steady(self):
        code, out, _ = self.stats()
        self.assertEqual(code, 0)
        self.assertIn("Render, cold", out)
        self.assertIn("Render, steady state", out)
        self.assertIn("| vector | 256 | 4 |", out)
        self.assertIn("| 1.0000 |", out)

    def test_duplicate_render_rows_on_one_side_are_rejected(self):  # Astra P0-2, offline
        extra = [line for key, line in self.rows.items() if key[3] == "B" and key[4] == "render"]
        self.rejected(list(self.rows.values()) + extra, "duplicate row")

    def test_duplicate_non_render_row_is_rejected(self):
        key = find(self.rows, side="A", kind="open", round=1)
        self.rejected(list(self.rows.values()) + [self.rows[key]], "duplicate row 1 256 doc1 A open")

    def test_missing_row_is_rejected(self):
        key = find(self.rows, side="B", kind="render", page=1, iter=1, round=3)
        self.rejected([line for other, line in self.rows.items() if other != key], "missing row 3 256 doc1 B render 1 1")

    def test_missing_non_render_row_is_rejected(self):
        key = find(self.rows, side="A", kind="copy_in", round=0)
        self.rejected([line for other, line in self.rows.items() if other != key], "missing row 0 256 doc1 A copy_in")

    def test_rows_missing_on_both_sides_are_rejected(self):
        lines = [line for key, line in self.rows.items() if not (key[4] == "render" and key[6] == 1)]
        self.rejected(lines, "missing row")

    def test_other_document_is_rejected(self):
        key = find(self.rows, side="B", kind="render", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "id", "doc2"), "unexpected row 0 256 doc2 B render")

    def test_other_size_is_rejected(self):
        key = find(self.rows, side="B", kind="render", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "px", 1024), "unexpected row 0 1024 doc1 B render")

    def test_other_round_is_rejected(self):
        key = find(self.rows, side="A", kind="render", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "round", 9), "unexpected row 9 256 doc1 A render")

    def test_extra_iteration_is_rejected(self):
        key = find(self.rows, side="A", kind="render", page=0, iter=1, round=0)
        self.rejected(self.edited(key, "iter", 2), "unexpected row 0 256 doc1 A render 0 2")

    def test_row_for_a_page_outside_the_range_is_rejected(self):
        key = find(self.rows, side="A", kind="render", page=1, iter=0, round=0)
        self.rejected(self.edited(key, "page", 7), "unexpected row 0 256 doc1 A render 7 0")

    def test_other_status_is_rejected(self):
        key = find(self.rows, side="B", kind="render", page=1, iter=0, round=2)
        self.rejected(self.edited(key, "status", "error:other"), "expected ('measure', 'vector', 'ok')")

    def test_warmup_round_marked_as_measured_is_rejected(self):
        the_plan = plan(rounds=3)
        the_plan["warmup"] = 1
        self.rows = rows(the_plan)
        key = find(self.rows, side="A", kind="render", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "phase", "measure"), "expected ('warmup', 'vector', 'ok')", the_plan)

    def test_zero_negative_and_non_numeric_values_are_rejected(self):
        key = find(self.rows, side="A", kind="render", page=0, iter=0, round=0)
        for value in ("0", "-5", "NaN", "1e6", ""):
            self.rejected(self.edited(key, "value", value), "invalid value")

    def test_unknown_phase_is_rejected(self):
        key = find(self.rows, side="A", kind="copy", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "kind", "decode"), "unexpected row 0 256 doc1 A decode")

    def test_wasm_only_phase_in_a_native_plan_is_rejected(self):
        key = find(self.rows, side="A", kind="copy", page=0, iter=0, round=0)
        self.rejected(self.edited(key, "kind", "memory_pages"), "unexpected row")

    def test_side_without_wasm_phases_in_a_wasm_plan_is_rejected(self):
        the_plan = plan(kinds={"A": "wasm", "B": "wasm"})
        lines = [line for key, line in rows(the_plan).items() if not (key[3] == "B" and key[4] == "compile")]
        self.rejected(lines, "missing row 0 256 doc1 B compile", the_plan)

    def test_document_error_entry_has_document_phases_only(self):
        locked = dict(ENTRY, id="locked", expected_status="error:open_failed:Decryption")
        the_plan = plan(entries=(ENTRY, locked))
        table = rows(the_plan)
        self.assertFalse([key for key in table if key[2] == "locked" and key[4] == "render"])
        self.assertEqual(self.stats(list(table.values()), the_plan)[0], 0)
        ghost = self.rows[find(self.rows, side="A", kind="render", page=0, iter=0, round=0)].replace("doc1", "locked")
        self.rejected(list(table.values()) + [ghost], "unexpected row 0 256 locked A render", the_plan)

    def test_truncated_file_is_rejected(self):
        self.rejected(list(self.rows.values())[: len(self.rows) // 2], "missing row")

    def test_file_without_plan_is_rejected(self):
        with open(self.path, "w", encoding="utf-8") as out:
            out.write("\t".join(expected.SAMPLE_COLUMNS) + "\n")
            out.writelines(self.rows.values())
        code, out, _ = support.run("aa_stats.py", self.path)
        self.assertEqual(code, 1)
        self.assertNotIn("ratio", out)

    def test_zero_cpu_total_is_reported_not_dropped(self):
        lines = [line for line in rows(self.plan, lambda key: 0 if key[4] == "cpu" else 1000000).values()]
        code, out, _ = self.stats(lines)
        self.assertEqual(code, 0)
        self.assertIn("no ratio: the total is zero in 4 round(s)", out)

    def test_rss_plan_needs_both_sides(self):
        the_plan = plan(mode="rss")
        table = rows(the_plan, lambda key: 20000)
        self.assertEqual(self.stats(list(table.values()), the_plan)[0], 0)
        self.rejected([line for key, line in table.items() if key[3] == "A"], "missing row 0 256 doc1 B rss_kb", the_plan)

    def test_wasm_repeat_8_discards_first_two_renders_for_steady(self):
        the_plan = plan(repeat=8, rounds=3, kinds={"A": "wasm", "B": "wasm"})
        self.assertEqual(aa_stats.steady_start_iter(the_plan), 2)
        self.assertEqual(aa_stats.steady_start_iter(plan(repeat=3, rounds=3, kinds={"A": "wasm", "B": "wasm"})), 1)
        self.assertEqual(aa_stats.steady_start_iter(plan(repeat=8, rounds=3, kinds={"A": "native", "B": "native"})), 1)

        def value(key):
            _, _, _, side, kind, _, iteration = key
            if kind == "render" and iteration == 1:
                return 900_000_000 if side == "A" else 1_000_000  # huge iter-1 tier-up spike must be ignored
            return 2_000_000

        table = rows(the_plan, value)
        pages_path = os.path.join(self.tmp, "pages-wasm.tsv")
        write(self.path, the_plan, list(table.values()))
        code, out, _ = support.run("aa_stats.py", self.path, "--pages", pages_path)
        self.assertEqual(code, 0)
        self.assertIn("iterations 2..", out)
        # 2 pages x 6 steady iterations (2..7) x 2ms = 24.000 ms, ratio 1.0000 (iter 1 ignored)
        self.assertIn("| vector | 256 | 3 | 24.000 | 24.000 | 0.00 | 1.0000 |", out)
        with open(pages_path, encoding="utf-8") as handle:
            steady_rows = [line.split("\t") for line in handle if "\tsteady\t" in line]
        self.assertEqual({row[4] for row in steady_rows}, {"18"})  # 3 rounds x 6 iters = 18

        code, out_override, _ = support.run("aa_stats.py", self.path, "--steady-start", "1")
        self.assertEqual(code, 0)
        self.assertIn("iterations 1..", out_override)
        self.assertIn("| vector | 256 | 3 | 1824.000 | 1824.000 | 0.00 | 70.1538 |", out_override)

    def test_gzipped_samples_are_read_directly(self):
        gz_path = os.path.join(self.tmp, "samples.tsv.gz")
        with gzip.open(gz_path, "wt", encoding="utf-8") as out:
            out.write("#plan " + json.dumps(self.plan) + "\n" + "\t".join(expected.SAMPLE_COLUMNS) + "\n")
            out.writelines(self.rows.values())
        code, out, _ = support.run("aa_stats.py", gz_path)
        self.assertEqual(code, 0)
        self.assertIn("Render, cold", out)
        self.assertIn("Render, steady state", out)
        self.assertIn("| vector | 256 | 4 |", out)
        self.assertIn("| 1.0000 |", out)


class AaTiming(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.manifest = support.make_manifest(self.tmp, TWO)
        self.out = os.path.join(self.tmp, "samples.tsv")

    def timing(self, mode_a, mode_b, *extra):
        code, _, err = support.run("aa_timing.py", "--a", support.fake_engine(self.tmp, mode_a),
                                   "--b", support.fake_engine(self.tmp, mode_b), "--cpu", "-1",
                                   "--manifest", self.manifest, "--px", "64", "--warmup", "0", "--rounds", "3",
                                   "--out", self.out, *extra)
        last = [line for line in err.strip().splitlines() if line.startswith("aa_timing")]
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {code}: {last[-1][:150] if last else 'ok'}\n")
        return code, err

    def stopped(self, mode_a, mode_b, text, *extra):
        code, err = self.timing(mode_a, mode_b, *(extra or ("--repeat", "3")))
        self.assertEqual(code, 1)
        self.assertIn(text, err)
        code, out, _ = support.run("aa_stats.py", self.out)  # what was written must not be usable either
        self.assertEqual(code, 1)
        self.assertNotIn("ratio", out)

    def test_valid_run_with_repeat_separates_cold_and_steady(self):
        code, _ = self.timing("ok", "ok", "--repeat", "3")
        self.assertEqual(code, 0)
        with open(self.out, encoding="utf-8") as handle:
            renders = [line.split("\t") for line in handle if "\trender\t" in line]
        self.assertEqual({row[9] for row in renders}, {"0", "1", "2"})
        self.assertEqual(len(renders), 3 * 2 * 2 * 3)  # rounds x sides x pages x iterations
        code, out, _ = support.run("aa_stats.py", self.out, "--pages", os.path.join(self.tmp, "pages.tsv"))
        self.assertEqual(code, 0)
        self.assertIn("Render, cold", out)
        self.assertIn("Render, steady state", out)
        self.assertIn("Copy of the frames", out)

    def test_duplicate_render_timings_on_one_side_stop_the_run(self):  # Astra P0-2, collection
        self.stopped("ok", "dup_timing", "side B: duplicate timing render 0 0")

    def test_duplicate_timings_on_both_sides_stop_the_run(self):
        self.stopped("dup_timing", "dup_timing", "side A: duplicate timing render 0 0")

    def test_missing_steady_iterations_on_both_sides_stop_the_run(self):  # Astra P1-4, collection
        self.stopped("no_steady", "no_steady", "side A: missing timing copy 0 1")

    def test_different_iteration_counts_stop_the_run(self):
        self.stopped("ok", "no_steady", "side B: missing timing")

    def test_duplicate_and_missing_document_phases_stop_the_run(self):
        self.stopped("dup_open", "dup_open", "duplicate timing open - 0")
        self.stopped("no_open", "no_open", "missing timing open - 0")

    def test_zero_negative_and_nan_durations_stop_the_run(self):
        self.stopped("zero_time", "zero_time", "is not greater than zero")
        self.stopped("neg_time", "neg_time", "malformed timing line")
        self.stopped("nan_time", "nan_time", "malformed timing line")

    def test_timing_for_a_page_that_was_not_asked_for_stops_the_run(self):
        self.stopped("ghost_timing", "ghost_timing", "unexpected timing render 4 0")

    def test_timing_for_a_page_without_an_ok_line_stops_the_run(self):
        self.stopped("error_timing", "error_timing", "page 1: status error:other, expected ok")

    def test_side_that_loses_a_page_stops_the_run(self):
        self.stopped("ok", "missing_last", "missing page 1")

    def test_document_line_instead_of_pages_stops_the_run(self):
        self.stopped("doc_ok", "doc_ok", "missing page 0")

    def test_sides_with_different_output_stop_the_run(self):
        self.stopped("ok", "wrong_hash", "input hash mismatch")

    def test_non_zero_exit_stops_the_run(self):
        self.stopped("exit3", "exit3", "engine exited with status 3")

    def test_a_size_named_twice_is_refused(self):
        code, err = self.timing("ok", "ok", "--px", "64,64")
        self.assertEqual(code, 2)
        self.assertIn("sizes must be distinct", err)

    def test_rss_measures_both_sides(self):
        code, _ = self.timing("ok", "ok", "--rss-only")
        self.assertEqual(code, 0)
        with open(self.out, encoding="utf-8") as handle:
            rows_ = [line.rstrip("\n").split("\t") for line in handle][2:]
        self.assertEqual([(row[5], row[7]) for row in rows_], [("A", "rss_kb"), ("B", "rss_kb")])
        self.assertTrue(all(int(row[10]) > 0 for row in rows_))
        self.assertEqual(support.run("aa_stats.py", self.out)[0], 0)

    def test_rss_checks_exit_status_and_workload(self):
        self.stopped("ok", "exit3", "side B: engine exited with status 3", "--rss-only")
        self.stopped("ok", "missing_last", "missing page 1", "--rss-only")
        self.stopped("doc_ok", "doc_ok", "missing page 0", "--rss-only")
        self.stopped("ok", "engine_missing_page", "status error:missing_page, expected ok", "--rss-only")

    def test_wasm_tier_flags(self):
        self.assertEqual(aa_timing.side_command("native:/tmp/folio", "steady"), ["/tmp/folio"])
        self.assertEqual(aa_timing.side_command("cmd:/tmp/folio", "liftoff"), ["/tmp/folio"])
        wasm_default = aa_timing.side_command("wasm:/tmp/worker.wasm", "default")
        wasm_steady = aa_timing.side_command("wasm:/tmp/worker.wasm", "steady")
        wasm_liftoff = aa_timing.side_command("wasm:/tmp/worker.wasm", "liftoff")
        self.assertEqual(wasm_default[1:], [os.path.join(support.BENCH, "rust-oracle", "run_wasm.mjs"), "/tmp/worker.wasm"])
        self.assertEqual(wasm_steady[1], "--no-liftoff")
        self.assertEqual(wasm_steady[2:], wasm_default[1:])
        self.assertEqual(wasm_liftoff[1], "--liftoff-only")
        self.assertEqual(wasm_liftoff[2:], wasm_default[1:])


class ExpectedKeys(unittest.TestCase):
    """The shared schema itself."""

    def test_timing_keys_follow_kind_repeat_and_status(self):
        native = expected.expected_timing("native", ENTRY, 2)
        self.assertEqual(len(native), 2 + 2 * 2 * 2)
        wasm = expected.expected_timing("wasm", ENTRY, 3)
        self.assertEqual(len(wasm), 4 + 2 * 3 * 3)
        locked = dict(ENTRY, expected_status="error:open_failed:Decryption")
        self.assertEqual(expected.expected_timing("wasm", locked, 3),
                         {(phase, "-", 0) for phase in ("compile", "instantiate", "copy_in", "open")})

    def test_insert_rejects_a_second_value_for_a_key(self):
        table, problems = {}, []
        self.assertTrue(expected.insert(table, ("render", 0, 0), 5, problems, "timing"))
        self.assertFalse(expected.insert(table, ("render", 0, 0), 5, problems, "timing"))
        self.assertEqual((table, problems), ({("render", 0, 0): 5}, ["duplicate timing render 0 0"]))

    def test_unknown_engine_kind_is_an_error(self):
        with self.assertRaises(ValueError):
            expected.engine_kind("python:/x")


if __name__ == "__main__":
    unittest.main()
