"""Tests for the SCTP benchmark data, its package table and its section in the root overview."""

from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import docs
from doc_lib.schema import DocError, json_text, read_json
from doc_views import root_benchmarks, sctp as view


class SctpViewTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.data = read_json(docs.ROOT / view.SOURCES[0])

    def save(self):
        path = self.root / view.SOURCES[0]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json_text(self.data), encoding="utf-8")

    def verdict(self, speedup, interval):
        self.data["workloads"]["bulk"]["runs"][1].update(pion_speedup=speedup, pion_speedup_ci95=interval)
        self.save()
        return next(line for line in root_benchmarks.render_sctp(self.root) if line.startswith("| `bulk`"))

    def test_losses_and_ties_are_reported(self):
        self.assertTrue(self.verdict(0.5, [0.4, 0.6]).endswith("| 0.50× | 0.40–0.60 | 慢 |"))
        self.assertTrue(self.verdict(1.02, [0.98, 1.05]).endswith("| 0.98–1.05 | 持平 |"))

    def test_dropping_the_opponent_fails_validation(self):
        self.data["workloads"]["small"]["runs"].pop()
        self.save()
        with self.assertRaisesRegex(DocError, "small: expected runs"):
            view.validate(self.root)

    def test_missing_digest_fails_validation(self):
        self.data["workloads"]["crc"]["stdout_sha256"] = ""
        self.save()
        with self.assertRaises(DocError):
            view.validate(self.root)

    def test_documents_are_current(self):
        views, _ = docs.discover(docs.ROOT)
        for name in ("sctp", "root_benchmarks"):
            self.assertEqual(list(docs.render_view(docs.ROOT, views[name])), [])


if __name__ == "__main__":
    unittest.main()
