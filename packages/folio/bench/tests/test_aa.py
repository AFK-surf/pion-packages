"""Regression tests: A/B timing must refuse to pair runs that did not do the same work."""
import os
import shutil
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

HEADER = "round\tphase\tpx\tid\tbucket\tside\tposition\tkind\tpage\titer\tvalue\tstatus\n"
TWO = [("two", "cropbox_rotate_2page.pdf", 0, 1, None)]


def samples(path, docs, rounds=6, status_b=None):
    """docs: {'A': id, 'B': id}; one render row per page 0..1 and side in each round."""
    with open(path, "w", encoding="utf-8") as out:
        out.write(HEADER)
        for rnd in range(rounds):
            for side in "AB":
                for page in (0, 1):
                    status = status_b if (status_b and side == "B" and page == 1) else "ok"
                    out.write(f"{rnd}\tmeasure\t256\t{docs[side]}\tvector\t{side}\t0\trender\t{page}\t0\t"
                              f"{1000000 + rnd * 1000 + page}\t{status}\n")


class AaStats(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.path = os.path.join(self.tmp, "samples.tsv")

    def stats(self):
        code, out, err = support.run("aa_stats.py", self.path)
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {code}: {err.strip().splitlines()[-1] if err.strip() else 'ok'}\n")
        return code, out, err

    def test_same_work_gives_a_ratio(self):
        samples(self.path, {"A": "doc1", "B": "doc1"})
        code, out, _ = self.stats()
        self.assertEqual(code, 0)
        self.assertIn("| vector | 256 | 6 |", out)
        self.assertIn("| 1.0000 |", out)

    def test_different_documents_are_an_error_not_a_ratio(self):
        samples(self.path, {"A": "doc1", "B": "doc2"})
        code, out, err = self.stats()
        self.assertEqual(code, 1)
        self.assertNotIn("1.0000", out)
        self.assertNotIn("ratio", out)
        self.assertIn("did not measure the same work", err)

    def test_different_status_is_an_error(self):
        samples(self.path, {"A": "doc1", "B": "doc1"}, status_b="error:other")
        code, out, _ = self.stats()
        self.assertEqual(code, 1)
        self.assertNotIn("ratio", out)

    def test_a_page_lost_on_one_side_is_an_error(self):
        samples(self.path, {"A": "doc1", "B": "doc1"})
        with open(self.path, encoding="utf-8") as handle:
            lines = handle.readlines()
        with open(self.path, "w", encoding="utf-8") as handle:
            handle.writelines(lines[:-1])  # drops B's page 1 of the last round
        self.assertEqual(self.stats()[0], 1)

    def test_old_file_format_is_rejected(self):
        with open(self.path, "w", encoding="utf-8") as out:
            out.write("round\tphase\tpx\tid\tbucket\tside\tposition\tkind\tpage\tns\tmaxrss_kb\n")
        self.assertEqual(self.stats()[0], 1)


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
        sys.stderr.write(f"\n    [{self._testMethodName}] exit {code}: {last[-1] if last else 'ok'}\n")
        return code, err

    def rows(self):
        with open(self.out, encoding="utf-8") as handle:
            return [line.rstrip("\n").split("\t") for line in handle][1:]

    def test_valid_run_with_repeat_separates_cold_and_steady(self):
        code, _ = self.timing("ok", "ok", "--repeat", "3")
        self.assertEqual(code, 0)
        renders = [row for row in self.rows() if row[7] == "render"]
        self.assertEqual({row[9] for row in renders}, {"0", "1", "2"})
        self.assertEqual(len(renders), 3 * 2 * 2 * 3)  # rounds x sides x pages x iterations
        code, out, _ = support.run("aa_stats.py", self.out, "--pages", os.path.join(self.tmp, "pages.tsv"))
        self.assertEqual(code, 0)
        self.assertIn("Render, cold", out)
        self.assertIn("Render, steady state", out)

    def test_side_that_loses_a_page_stops_the_run(self):
        code, err = self.timing("ok", "missing_last")
        self.assertEqual(code, 1)
        self.assertIn("missing page 1", err)

    def test_sides_with_different_output_stop_the_run(self):
        code, err = self.timing("ok", "wrong_hash")
        self.assertEqual(code, 1)

    def test_non_zero_exit_stops_the_run(self):
        code, err = self.timing("exit3", "exit3")
        self.assertEqual(code, 1)
        self.assertIn("exited with status 3", err)

    def test_rss_measures_both_sides(self):
        code, _ = self.timing("ok", "ok", "--rss-only")
        self.assertEqual(code, 0)
        rows = self.rows()
        self.assertEqual([(row[5], row[7]) for row in rows], [("A", "rss_kb"), ("B", "rss_kb")])
        self.assertTrue(all(int(row[10]) > 0 for row in rows))

    def test_rss_checks_the_exit_status(self):
        code, err = self.timing("ok", "exit3", "--rss-only")
        self.assertEqual(code, 1)
        self.assertIn("side B: engine exited with status 3", err)

    def test_rss_checks_the_workload(self):
        code, err = self.timing("ok", "missing_last", "--rss-only")
        self.assertEqual(code, 1)
        self.assertIn("missing page 1", err)


if __name__ == "__main__":
    unittest.main()
