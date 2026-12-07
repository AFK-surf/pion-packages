"""custom_review.py pins its input set and fails on every broken run, not only on silent mismatches."""
import contextlib
import hashlib
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import support

sys.path.insert(0, support.BENCH)
import custom_review

PIXELS = "a" * 64


def engine(text, code=0):
    """A command that prints `text` whatever it is asked and exits with `code`."""
    return [sys.executable, "-c", f"import sys; sys.stdout.write({text!r}); raise SystemExit({code})"]


class CustomReview(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.pdfs = self.root / "hayro" / "tests" / "pdfs" / "custom"
        self.pdfs.mkdir(parents=True)
        self.runtime = self.root / "pion_wasm_rt.mjs"
        self.runtime.touch()
        self.table = self.root / "custom_expected.tsv"

    def pdf(self, name, data, status="ok"):
        (self.pdfs / name).write_bytes(data)
        sha = hashlib.sha256(data).hexdigest()
        with self.table.open("a", encoding="utf-8") as out:
            out.write(f"{name}\t{sha}\t{status}\n")
        return sha

    def line(self, sha, page="0", lw="41400000", pixels=PIXELS, status="ok"):
        if status.startswith("error:"):
            return "\t".join([sha, "-", "0", "0", "-", "-", "-", status]) + "\n"
        return "\t".join([sha, page, "12", "12", lw, "41400000", pixels, status]) + "\n"

    def review(self, oracle, folio):
        argv = ["custom_review.py", "--out", str(self.root / "out"), "--hayro", str(self.root / "hayro"),
                "--sizes", "256", "--pion-wasm-rt", str(self.runtime)]
        out, err = io.StringIO(), io.StringIO()
        with patch.object(custom_review, "EXPECTED", self.table), \
                patch.object(custom_review, "build", return_value=(folio, oracle)), \
                patch.object(sys, "argv", argv), contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                custom_review.main()
                code = 0
            except SystemExit as exit:
                code = exit.code
        return code, out.getvalue(), err.getvalue()

    def verdicts(self):
        rows = (self.root / "out" / "custom.tsv").read_text(encoding="utf-8").splitlines()[1:]
        return [row.split("\t")[-1] for row in rows]

    def test_identical_page_lines_match(self):
        sha = self.pdf("a.pdf", b"a")
        code, out, _ = self.review(engine(self.line(sha)), engine(self.line(sha)))
        self.assertEqual(code, 0)
        self.assertIn("256 match=1", out)

    def test_pinned_partial_and_password_rows_pass(self):
        part = self.pdf("p.pdf", b"p", "partial:unsupported")
        self.pdf("x.pdf", b"x", "error:open_failed:Decryption")
        lines = {"p": self.line(part, pixels="b" * 64, status="partial:unsupported")}
        folio = [sys.executable, "-c", "import sys, hashlib\n"
                 "data = open(sys.argv[-1], 'rb').read(); sha = hashlib.sha256(data).hexdigest()\n"
                 f"print({lines['p']!r}.rstrip() if data == b'p' else "
                 "'\\t'.join([sha, '-', '0', '0', '-', '-', '-', 'error:open_failed:Decryption']))"]
        oracle = [sys.executable, "-c", "import sys, hashlib\n"
                  "data = open(sys.argv[-1], 'rb').read(); sha = hashlib.sha256(data).hexdigest()\n"
                  f"print('\\t'.join([sha, '0', '12', '12', '41400000', '41400000', {PIXELS!r}, 'ok']) if data == b'p' "
                  "else '\\t'.join([sha, '-', '0', '0', '-', '-', '-', 'error:open_failed:Decryption']))"]
        code, out, err = self.review(oracle, folio)
        self.assertEqual(code, 0, err)
        self.assertEqual(sorted(self.verdicts()), ["expected_error", "partial"])

    def test_expected_error_must_be_a_document_line(self):
        sha = self.pdf("x.pdf", b"x", "error:open_failed:Decryption")
        page_error = "\t".join([sha, "0", "0", "0", "-", "-", "-", "error:open_failed:Decryption"]) + "\n"
        code, _, err = self.review(engine(page_error), engine(page_error))
        self.assertEqual((code, self.verdicts()), (1, ["RUN_FAILED"]))
        self.assertIn("expected a document line", err)
        code, _, _ = self.review(engine(self.line(sha, status="error:open_failed:Decryption")), engine(page_error))
        self.assertEqual((code, self.verdicts()), (1, ["RUN_FAILED"]))

    def test_input_set_is_pinned(self):
        self.pdf("a.pdf", b"a")
        self.pdf("b.pdf", b"b")
        (self.pdfs / "b.pdf").unlink()
        (self.pdfs / "c.pdf").write_bytes(b"c")
        code, _, err = self.review(engine(""), engine(""))
        self.assertEqual(code, 1)
        self.assertIn("missing b.pdf", err)
        self.assertIn("unexpected c.pdf", err)
        (self.pdfs / "b.pdf").write_bytes(b"changed")
        (self.pdfs / "c.pdf").unlink()
        code, _, err = self.review(engine(""), engine(""))
        self.assertEqual(code, 1)
        self.assertIn("b.pdf: SHA-256 differs", err)

    def test_broken_runs_fail(self):
        sha = self.pdf("a.pdf", b"a")
        good = self.line(sha)
        cases = {
            "candidate exits 1 without output": (engine("", 1), "RUN_FAILED"),
            "ok line, then exit 1": (engine(good, 1), "RUN_FAILED"),
            "wrong page": (engine(self.line(sha, page="1")), "RUN_FAILED"),
            "wrong input hash": (engine(self.line("b" * 64)), "RUN_FAILED"),
            "two lines": (engine(good + good), "RUN_FAILED"),
            "logical size differs": (engine(self.line(sha, lw="40000000")), "OK_DIFFERS"),
            "pixels differ": (engine(self.line(sha, pixels="c" * 64)), "OK_DIFFERS"),
            "unexpected partial": (engine(self.line(sha, status="partial:unsupported")), "STATUS_CHANGED"),
        }
        for name, (folio, want) in cases.items():
            with self.subTest(name):
                code, _, err = self.review(engine(good), folio)
                self.assertEqual(code, 1, name)
                self.assertEqual(self.verdicts(), [want])
                self.assertIn("a.pdf at 256", err)
        code, _, _ = self.review(engine(good, 1), engine(good))
        self.assertEqual((code, self.verdicts()), (1, ["RUN_FAILED"]))


if __name__ == "__main__":
    unittest.main()
