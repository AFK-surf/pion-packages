"""Tests for the SHA-1 benchmark data and its section in the root overview."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError, json_text, read_json
from doc_views import crypto_sha1 as view, root_benchmarks


class CryptoSha1ViewTest(unittest.TestCase):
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

    def test_loss_to_go_and_gain_over_old_kernel_are_reported(self):
        medians = {"go": 10, "0.8.7": 80, "0.8.8": 40}
        for run in self.data["runs"]:
            run["median_ms"] = medians[run["impl"]]
        self.save()
        body = "\n".join(root_benchmarks.render_sha1(self.root))
        self.assertIn("| native | Go | 40.000 | 10.000 | 0.25× | 慢 |", body)
        self.assertIn("| native | 0.8.7 | 40.000 | 80.000 | 2.00× | 快 |", body)
        self.assertIn("| wasm32 | 0.8.7 | 40.000 | 80.000 | 2.00× | 快 |", body)

    def test_every_recorded_workload_is_rendered(self):
        body = "\n".join(root_benchmarks.render_sha1(self.root))
        for row in self.data["pr_record"]["workloads"]:
            self.assertIn(f"| {row['name']} |", body)

    def test_dropping_the_go_run_fails_validation(self):
        self.data["runs"] = [run for run in self.data["runs"] if run["impl"] != "go"]
        self.save()
        with self.assertRaisesRegex(DocError, "expected the runs"):
            view.validate(self.root)

    def test_missing_input_digest_fails_validation(self):
        self.data["input_sha256"] = ""
        self.save()
        with self.assertRaisesRegex(DocError, "input and raw stdout SHA-256"):
            view.validate(self.root)

    def test_root_overview_is_current(self):
        views, _ = docs.discover(docs.ROOT)
        self.assertEqual(list(docs.render_view(docs.ROOT, views["root_benchmarks"])), [])


if __name__ == "__main__":
    unittest.main()
