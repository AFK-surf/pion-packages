"""Tests for the PNG row writer benchmark view."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError, json_text, read_json
from doc_views import png as view, root_benchmarks


class PngViewTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.data = read_json(docs.ROOT / view.SOURCES[0])
        self.save()

    def save(self):
        path = self.root / view.SOURCES[0]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json_text(self.data), encoding="utf-8")

    def test_slower_speed_and_larger_file_are_reported(self):
        self.data["encode_rgba"].update(median_ms=80, encoded_bytes=1000)
        self.data["row_writer"].update(median_ms=100, encoded_bytes=1100)
        self.save()
        body = view.render(self.root)[view.OUTPUTS[0]]
        self.assertIn("| 1,100 | 0.80× |", body)
        self.assertIn("10.0% larger", body)
        overview = "\n".join(root_benchmarks.render_png(self.root))
        self.assertIn("| 0.80×，慢 |", overview)
        self.assertIn("| +10.0% |", overview)

    def test_missing_stdout_digest_fails_validation(self):
        self.data["raw_stdout_sha256"] = ""
        self.save()
        with self.assertRaisesRegex(DocError, "raw stdout SHA-256"):
            view.validate(self.root)

    def test_missing_file_size_fails_validation(self):
        del self.data["row_writer"]["encoded_bytes"]
        self.save()
        with self.assertRaisesRegex(DocError, "encoded_bytes"):
            view.validate(self.root)

    def test_picture_size_must_match_input_bytes(self):
        self.data["height"] += 1
        self.save()
        with self.assertRaisesRegex(DocError, "picture size"):
            view.validate(self.root)

    def test_tracked_block_is_current(self):
        views, _ = docs.discover(docs.ROOT)
        self.assertEqual(list(docs.render_view(docs.ROOT, views["png"])), [])


if __name__ == "__main__":
    unittest.main()
