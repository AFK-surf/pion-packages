"""Tests for the DjVu head-to-head benchmark view."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError, json_text, read_json
from doc_views import djvu as view, root_benchmarks


class DjvuViewTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.data = read_json(docs.ROOT / view.SOURCES[0])
        for item in self.data["inputs"]:
            source = self.root / item["path"]
            source.parent.mkdir(parents=True, exist_ok=True)
            source.write_bytes((docs.ROOT / item["path"]).read_bytes())
        self.save()

    def save(self):
        path = self.root / view.SOURCES[0]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json_text(self.data), encoding="utf-8")

    def set_times(self, row, side, value):
        row[side].update(median_ms=value, min_ms=value, p95_ms=value,
                         samples_ms=[value] * self.data["rounds"])

    def test_slower_and_faster_cases_are_both_reported(self):
        slow, fast = self.data["cases"][:2]
        for row, pion in ((slow, 200.0), (fast, 50.0)):
            self.set_times(row, "ref", 100.0)
            self.set_times(row, "pion", pion)
        self.save()
        body = view.render(self.root)[view.OUTPUTS[0]]
        self.assertIn(f"| `{slow['name']}` | {slow['page']} | Pion | 200.000 | 200.000 | 200.000 |", body)
        self.assertIn("| 0.50x |", body)
        self.assertIn("| 2.00x |", body)
        behind = sum(row["pion"]["median_ms"] > row["ref"]["median_ms"] for row in self.data["cases"])
        self.assertIn(f"Pion is behind in {behind} of {len(self.data['cases'])} cases.", body)
        overview = "\n".join(root_benchmarks.render_djvu(self.root))
        self.assertIn(f"| `{slow['name']}` | 200.000 | 100.000 | 0.50× |", overview)
        self.assertIn(f"| `{fast['name']}` | 50.000 | 100.000 | 2.00× |", overview)
        faster = sum(root_benchmarks.direction(row["ref"]["median_ms"] / row["pion"]["median_ms"]) == "快"
                     for row in self.data["cases"])
        self.assertIn(f"Pion 快 {faster} 项", overview)

    def test_summary_must_follow_samples(self):
        self.data["cases"][0]["pion"]["median_ms"] = 1.0
        self.save()
        with self.assertRaisesRegex(DocError, "does not follow its samples"):
            view.validate(self.root)

    def test_missing_stdout_digest_fails_validation(self):
        self.data["cases"][0]["raw_stdout_sha256"] = ""
        self.save()
        with self.assertRaisesRegex(DocError, "raw stdout SHA-256"):
            view.validate(self.root)

    def test_changed_input_file_fails_validation(self):
        with (self.root / self.data["inputs"][0]["path"]).open("ab") as file:
            file.write(b"\0")
        with self.assertRaisesRegex(DocError, "not the measured input"):
            view.validate(self.root)

    def test_tracked_block_is_current(self):
        views, _ = docs.discover(docs.ROOT)
        self.assertEqual(list(docs.render_view(docs.ROOT, views["djvu"])), [])


if __name__ == "__main__":
    unittest.main()
