"""Regression tests of the validation in bench_w1.py: a run is accepted only when it is exactly the expected run.

    python3 -B -m unittest discover -s packages/folio/cli/bench
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bench_w1  # noqa: E402

SHA = "c" * 64
OTHER = "d" * 64
PIXELS = "a" * 64
ENTRY = {"id": "doc", "sha256": SHA, "pages": {"first": 0, "last": 3}}
GOLDS = {"wasm": {(256, "doc", 1): [SHA, "1", "200", "256", "43960000", "43b40000", PIXELS, "ok"]},
         "native": {}}
PATH = "/corpus/doc.pdf"


def line(sha=SHA, page="1", w="200", h="256", pixels=PIXELS, status="ok"):
    if status != "ok":
        return "\t".join([sha, page, "0", "0", "-", "-", "-", status]) + "\n"
    return "\t".join([sha, page, w, h, "43960000", "43b40000", pixels, status]) + "\n"


def timing(repeat=2, page="1", extra=""):
    out = "timing\t%s\tcopy_in\t-\t0\t5\ntiming\t%s\topen\t-\t0\t7\n" % (SHA, SHA)
    for it in range(repeat):
        out += "timing\t%s\trender\t%s\t%d\t100\ntiming\t%s\tcopy\t%s\t%d\t3\n" % (SHA, page, it, SHA, page, it)
    return out + extra


def stats(px=256, path=PATH, pages="1-1", repeat=2, compile_ns="2000", memory_pages="19"):
    return ("compile_ns %s instantiate_ns 1500 run_ns 90000 memory_pages %s args --timing --repeat %d --px %d "
            "--pages %s %s" % (compile_ns, memory_pages, repeat, px, pages, path))


def check(stdout, stderr, returncode=0, repeat=2, st=None, path=PATH):
    problems, _ = bench_w1.validate("native", "wasm", ENTRY, 1, 256, stdout, stderr, returncode, repeat, GOLDS,
                                    st, path)
    return problems


class Validate(unittest.TestCase):
    def test_expected_run_with_repeats_is_accepted(self):
        self.assertEqual(check(line(), timing()), [])
        self.assertEqual(check(line(), timing(), st=stats()), [])

    def test_other_document_is_rejected(self):
        self.assertTrue(check(line(sha=OTHER), timing()))

    def test_other_page_is_rejected(self):
        self.assertTrue(check(line(page="9"), timing()))

    def test_other_size_is_rejected(self):
        self.assertTrue(check(line(w="1", h="1"), timing()))

    def test_error_status_is_rejected(self):
        self.assertTrue(check(line(status="error:other"), timing(repeat=0)))

    def test_pixel_hash_mismatch_is_rejected(self):
        self.assertTrue(check(line(pixels="b" * 64), timing()))

    def test_duplicate_timing_is_rejected(self):
        extra = "timing\t%s\trender\t1\t0\t100\n" % SHA
        self.assertTrue(check(line(), timing(extra=extra)))

    def test_missing_iteration_is_rejected(self):
        self.assertTrue(check(line(), timing(repeat=1), repeat=2))

    def test_extra_line_is_rejected(self):
        self.assertTrue(check(line() + line(page="2"), timing()))

    def test_failed_process_is_rejected(self):
        self.assertTrue(check(line(), timing(), returncode=1))

    def test_rss_run_without_timing_checks_the_exit_status(self):
        problems, _ = bench_w1.validate("native", "wasm", ENTRY, 1, 256, line(), None, 1, 1, GOLDS)
        self.assertTrue(problems)
        problems, _ = bench_w1.validate("native", "wasm", ENTRY, 1, 256, line(), None, 0, 1, GOLDS)
        self.assertEqual(problems, [])

    def test_wasm_statistics_of_another_run_are_rejected(self):
        self.assertTrue(check(line(), timing(), st=stats(px=1024)))
        self.assertTrue(check(line(), timing(), st=stats(path="/other.pdf")))
        self.assertTrue(check(line(), timing(), st=""))
        self.assertTrue(check(line(), timing(), st="duplicate statistics lines"))

    def test_wasm_statistics_of_another_page_or_repeat_are_rejected(self):
        self.assertTrue(check(line(), timing(), st=stats(pages="2-2")))
        self.assertTrue(check(line(), timing(), st=stats(repeat=3)))

    def test_wasm_statistics_must_be_positive_integers(self):
        self.assertTrue(check(line(), timing(), st=stats(compile_ns="nan")))
        self.assertTrue(check(line(), timing(), st=stats(memory_pages="0.5")))
        self.assertTrue(check(line(), timing(), st=stats(compile_ns="0")))
        self.assertTrue(check(line(), timing(), st=stats(memory_pages="-3")))


class Complete(unittest.TestCase):
    def sample(self, rnd, engine="e"):
        return {"round": rnd, "engine": engine, "id": "vector_paths", "page": 0, "px": 256}

    def test_complete_set_passes_and_gaps_or_duplicates_fail(self):
        saved = bench_w1.SCEN
        bench_w1.SCEN = [("vector_paths", 0)]
        try:
            bench_w1.check_complete([self.sample(0), self.sample(1)], ["e"], [256], 2)
            with self.assertRaises(bench_w1.BenchError):
                bench_w1.check_complete([self.sample(0)], ["e"], [256], 2)
            with self.assertRaises(bench_w1.BenchError):
                bench_w1.check_complete([self.sample(0), self.sample(0), self.sample(1)], ["e"], [256], 2)
        finally:
            bench_w1.SCEN = saved


if __name__ == "__main__":
    unittest.main()
