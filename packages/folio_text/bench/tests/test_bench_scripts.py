"""Counterexamples for `compare_text.py` (hayro parity) and `gate/run_gate.py` (pdftext gate): each case builds the
outputs of the two sides with a fake dump and checks the exit status.

    python3 -B -m unittest discover -s packages/folio_text/bench/tests
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

BENCH = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FAKE = r'''
import json, sys
side = sys.argv[1]
spec = json.load(open(sys.argv[2]))[side]
sys.stdout.write(spec.get("out", ""))
sys.stderr.write(spec.get("err", ""))
sys.exit(spec.get("code", 0))
'''
T = "3ff0000000000000 0000000000000000 0000000000000000 3ff0000000000000 0000000000000000 0000000000000000"
GLYPH = "0\t0\tfill\t72\t48\t" + T + "\t" + T + "\n"
DUMP = "open\tok\n" + GLYPH + "page\t0\tok\n"


class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp(prefix="folio-bench-test-")
        self.addCleanup(shutil.rmtree, self.dir)
        self.fake = os.path.join(self.dir, "fake.py")
        with open(self.fake, "w") as h:
            h.write(FAKE)

    def pdf(self, name, spec):
        path = os.path.join(self.dir, name)
        with open(path, "w") as h:
            json.dump(spec, h)
        return path

    def sha16(self, path):
        return hashlib.sha256(open(path, "rb").read()).hexdigest()[:16]

    def expected(self, lines):
        path = os.path.join(self.dir, "expected.txt")
        with open(path, "w") as h:
            h.write("# test\n" + "".join(l + "\n" for l in lines))
        return path

    def cmd(self, side):
        return "%s %s %s" % (sys.executable, self.fake, side)


class CompareText(Base):
    def test_joint_open_failure_fails_unless_listed(self):
        p = self.pdf("a.pdf", {"oracle": {"out": "open_failed\n"}, "folio": {"out": "open_failed\n"}})
        self.assertEqual(self.run_compare([p]), 1)
        self.assertEqual(self.run_compare([p], [self.sha16(p) + " both_open_failed a.pdf"]), 0)

    def test_jointly_empty_dumps_fail(self):
        p = self.pdf("a.pdf", {"oracle": {"out": ""}, "folio": {"out": ""}})
        self.assertEqual(self.run_compare([p]), 1)

    def test_page_that_did_not_complete_fails(self):
        cut = "open\tok\n" + GLYPH + "page\t0\terror:limit\n"
        p = self.pdf("a.pdf", {"oracle": {"out": cut}, "folio": {"out": cut}})
        self.assertEqual(self.run_compare([p]), 1)

    def test_missing_page_status_fails(self):
        p = self.pdf("a.pdf", {"oracle": {"out": "open\tok\n" + GLYPH}, "folio": {"out": "open\tok\n" + GLYPH}})
        self.assertEqual(self.run_compare([p]), 1)

    def run_compare(self, pdfs, expected_lines=()):
        args = [sys.executable, os.path.join(BENCH, "compare_text.py"), "--oracle", self.cmd("oracle"), "--folio",
                self.cmd("folio"), "--expected", self.expected(expected_lines)] + pdfs
        return subprocess.run(args, capture_output=True, text=True).returncode

    def test_identical_passes(self):
        p = self.pdf("a.pdf", {"oracle": {"out": DUMP}, "folio": {"out": DUMP}})
        self.assertEqual(self.run_compare([p]), 0)

    def test_unlisted_difference_fails(self):
        p = self.pdf("a.pdf", {"oracle": {"out": DUMP}, "folio": {"out": DUMP.replace("\t48\t", "\t-\t")}})
        self.assertEqual(self.run_compare([p]), 1)

    def test_listed_encryption_rejection_passes(self):
        p = self.pdf("enc.pdf", {"oracle": {"out": DUMP}, "folio": {"out": "open_failed\n"}})
        self.assertEqual(self.run_compare([p], [self.sha16(p) + " folio_open_failed enc.pdf"]), 0)

    def test_listed_file_with_another_difference_fails(self):
        p = self.pdf("enc.pdf", {"oracle": {"out": DUMP}, "folio": {"out": DUMP.replace("fill", "stroke")}})
        self.assertEqual(self.run_compare([p], [self.sha16(p) + " folio_open_failed enc.pdf"]), 1)

    def test_stale_entry_fails(self):
        p = self.pdf("a.pdf", {"oracle": {"out": DUMP}, "folio": {"out": DUMP}})
        self.assertEqual(self.run_compare([p], [self.sha16(p) + " folio_open_failed a.pdf"]), 1)

    def test_malformed_line_fails(self):
        bad = "open\tok\n0\t0\tfill\npage\t0\tok\n"
        p = self.pdf("a.pdf", {"oracle": {"out": bad}, "folio": {"out": bad}})
        self.assertEqual(self.run_compare([p]), 1)

    def test_crash_fails(self):
        p = self.pdf("a.pdf", {"oracle": {"out": DUMP}, "folio": {"out": "", "code": 3}})
        self.assertEqual(self.run_compare([p]), 1)


def gate_out(rounds=1, drop_press=False, dup_timing=False, word="Hi", reverse=False, glyphs=2):
    grid = []
    for gy in range(4):
        for gx in range(4):
            u, v = (gx + 0.5) / 4.0, (gy + 0.5) / 4.0
            grid.append("0\t%r\t%r\t1\t%s%d\t100,100,200,200\n" % (u, v, word, 4 * gy + gx))
    if reverse:
        # The same press lines with their words moved to other coordinates.
        words = [l.split("\t", 3)[3] for l in grid][::-1]
        grid = ["\t".join(l.split("\t", 3)[:3]) + "\t" + w for l, w in zip(grid, words)]
    if drop_press:
        grid = grid[1:]
    out = "pages\t1\n" + "".join(grid) + "glyphs\t0\t%d\n" % glyphs
    err = ""
    for r in range(rounds):
        err += "time\topen\t-\t%d\t1000\ntime\tpage\t0\t%d\t2000\ntime\tfirst_word\t0\t%d\t300\n" % (r, r, r)
        if dup_timing and r == 0:
            err += "time\tpage\t0\t0\t2000\n"
    return {"out": out, "err": err}


def gate_open_failed(rounds=1):
    return {"out": "open_failed\n", "err": "".join("time\topen\t-\t%d\t1000\n" % r for r in range(rounds))}


class RunGate(Base):
    def test_presses_paired_by_coordinates(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2, reverse=True), "pdftext": gate_out(2)})
        args = [sys.executable, os.path.join(BENCH, "gate", "run_gate.py"), "--folio", self.cmd("folio"), "--pdftext",
                self.cmd("pdftext"), "--rounds", "2", "--expected", self.expected([self.sha16(p) + " same_glyphs a.pdf"]),
                "--json", os.path.join(self.dir, "g.json"), p]
        self.assertEqual(subprocess.run(args, capture_output=True).returncode, 0)
        rec = json.load(open(os.path.join(self.dir, "g.json")))["files"][0]
        self.assertEqual((rec["presses"], rec["same_word_and_rects"]), (16, 0))

    def test_listed_file_that_stops_opening_fails(self):
        p = self.pdf("a.pdf", {"folio": gate_open_failed(2), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " same_glyphs a.pdf"]), 1)
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " folio_open_failed a.pdf"]), 0)

    def test_joint_open_failure_fails_unless_listed(self):
        p = self.pdf("a.pdf", {"folio": gate_open_failed(2), "pdftext": gate_open_failed(2)})
        self.assertEqual(self.run_gate([p]), 1)
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " both_open_failed a.pdf"]), 0)

    def test_listed_kind_must_match(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2, glyphs=3), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " same_glyphs a.pdf"]), 1)
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " more_glyphs a.pdf"]), 0)

    def run_gate(self, pdfs, expected_lines=(), rounds=2):
        args = [sys.executable, os.path.join(BENCH, "gate", "run_gate.py"), "--folio", self.cmd("folio"), "--pdftext",
                self.cmd("pdftext"), "--rounds", str(rounds), "--expected", self.expected(expected_lines)] + pdfs
        return subprocess.run(args, capture_output=True, text=True).returncode

    def test_identical_complete_outputs_pass(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p]), 0)

    def test_missing_press_fails(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2, drop_press=True), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p]), 1)

    def test_duplicate_or_missing_timing_fails(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2, dup_timing=True), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p]), 1)
        q = self.pdf("b.pdf", {"folio": gate_out(1), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([q]), 1)

    def test_unlisted_difference_fails_and_listed_passes(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2, word="Hi"), "pdftext": gate_out(2, word="H")})
        self.assertEqual(self.run_gate([p]), 1)
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " same_glyphs a.pdf"]), 0)

    def test_stale_listing_fails(self):
        p = self.pdf("a.pdf", {"folio": gate_out(2), "pdftext": gate_out(2)})
        self.assertEqual(self.run_gate([p], [self.sha16(p) + " same_glyphs a.pdf"]), 1)


if __name__ == "__main__":
    unittest.main()
