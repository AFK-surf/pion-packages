"""The W2 review gate checks every manifest bucket and fails on an incorrect ok row."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import support

sys.path.insert(0, support.BENCH)
import w2_review


class W2Review(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.pdf = self.root / "fixture.pdf"
        self.pdf.write_bytes(b"fixture")
        self.sha = hashlib.sha256(b"fixture").hexdigest()
        self.entry = {
            "id": "document", "bucket": "long-document", "sha256": self.sha,
            "pages": {"first": 0, "last": 0},
            "source": {"kind": "selfmade", "path": self.pdf.name},
        }
        self.manifest = self.root / "manifest.json"
        self.manifest.write_text(json.dumps({"entries": [self.entry]}), encoding="utf-8")
        self.runtime = self.root / "pion_wasm_rt.mjs"
        self.runtime.touch()
        (self.root / "goldens").mkdir()
        (self.root / "goldens" / "wasm32-simd128.tsv").write_text(
            "256\tdocument\t" + self.frame("a") + "\n", encoding="utf-8",
        )

    def frame(self, pixel, status="ok"):
        return f"{self.sha}\t0\t1\t1\t3f800000\t3f800000\t{pixel * 64}\t{status}"

    def run_review(self, output):
        args = ["w2_review.py", "--out", str(self.root / "out"), "--pion-wasm-rt", str(self.runtime)]
        with patch.object(sys, "argv", args), patch.object(w2_review, "HERE", self.root), \
                patch.object(w2_review, "MANIFEST", self.manifest), patch.object(w2_review, "SIZES", (256,)), \
                patch.object(w2_review, "build", return_value=([], [], [])), \
                patch.object(w2_review, "capture", return_value=(output, "")), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()) as stderr:
            status = 0
            try:
                w2_review.main()
            except SystemExit as error:
                status = error.code
        corpus = (self.root / "out" / "corpus.tsv").read_text(encoding="utf-8")
        self.assertTrue((self.root / "out" / "folio-stage.tsv").is_file())
        return status, corpus, stderr.getvalue()

    def test_checks_long_document_and_fails_if_ok_pixels_disagree(self):
        status, corpus, stderr = self.run_review(self.frame("b"))
        self.assertEqual(status, 1)
        self.assertIn("document at 256, page 0: ok differs from golden", stderr)
        self.assertIn("long-document\tdocument\t256\t0\tok", corpus)

    def test_partial_pixels_do_not_count_as_a_full_match(self):
        status, corpus, _ = self.run_review(self.frame("a", "partial:unsupported"))
        self.assertEqual(status, 0)
        self.assertIn('"partial:unsupported": 1', corpus)
        self.assertIn('"full_matches": 0', corpus)

    def test_preserves_document_open_error_in_the_corpus_report(self):
        status, corpus, _ = self.run_review(f"{self.sha}\t-\t0\t0\t-\t-\t-\terror:open_failed:Decryption")
        self.assertEqual(status, 0)
        self.assertIn("long-document\tdocument\t256\t0\terror:open_failed:Decryption", corpus)
