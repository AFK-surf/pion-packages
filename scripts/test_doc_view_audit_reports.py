"""Tests for the historical audit documentation view."""

from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from doc_lib.schema import DocError
from doc_views import audit_reports


ROOT = Path(__file__).resolve().parent.parent


class AuditReportsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.reports = audit_reports.load_reports(ROOT)
        cls.open_report = next(report for report in cls.reports if report["open_count"])

    def test_snapshot_validates_and_renders_every_report(self):
        self.assertEqual(len(self.reports), 100)
        rendered = audit_reports.render(ROOT)
        self.assertEqual(rendered.keys(), set(audit_reports.OUTPUTS))
        report = self.open_report
        self.assertIn(audit_reports.SOURCE_COMMIT, rendered[report["path"]])
        self.assertIn(f"Open ({report['open_count']})", rendered[report["path"]])
        for item in report["findings"]:
            if item["status"] == "open":
                self.assertIn(f"`{item['id']}`", rendered[report["path"]])

    def test_deleted_open_finding_fails_even_with_adjusted_count(self):
        report = deepcopy(self.open_report)
        index = next(i for i, item in enumerate(report["findings"]) if item["status"] == "open")
        removed = report["findings"].pop(index)["id"]
        report["open_count"] -= 1
        for review in report["reviews"]:
            if review["open_ids"] and removed in review["open_ids"]:
                review["open_ids"].remove(removed)
        with self.assertRaisesRegex(DocError, "pinned snapshot"):
            audit_reports.validate_report(report, report["package"])

    def test_changed_source_blob_fails(self):
        report = deepcopy(self.open_report)
        report["source_blob"] = "0" * 40
        with self.assertRaisesRegex(DocError, "source_blob.*pinned snapshot"):
            audit_reports.validate_report(report, report["package"])

    def test_inconsistent_open_count_fails(self):
        report = deepcopy(self.open_report)
        report["open_count"] += 1
        with self.assertRaisesRegex(DocError, "open_count differs"):
            audit_reports.validate_report(report, report["package"])

    def test_finding_missing_from_body_fails_even_if_in_generated_block(self):
        report = self.open_report
        with TemporaryDirectory() as temporary, patch.object(audit_reports, "load_reports", return_value=[report]):
            root = Path(temporary)
            path = root / report["path"]
            path.parent.mkdir(parents=True)
            original = (ROOT / report["path"]).read_text(encoding="utf-8")
            path.write_text(original, encoding="utf-8")
            audit_reports.validate(root)

            summary, body = original.split("<!-- docs:end:audit_reports -->", 1)
            finding_id = next(item["id"] for item in report["findings"] if item["status"] == "open")
            self.assertIn(f"`{finding_id}`", summary)
            body = body.replace(finding_id, f"{finding_id}0")
            path.write_text(f"{summary}<!-- docs:end:audit_reports -->{body}", encoding="utf-8")
            with self.assertRaisesRegex(DocError, f"finding IDs missing from report body: {finding_id}"):
                audit_reports.validate(root)

    def test_zero_open_with_unspecified_findings_is_qualified(self):
        report = next(row for row in self.reports
                      if row["open_count"] == 0 and any(f["status"] == "unspecified" for f in row["findings"]))
        rendered = audit_reports.render_report(report)
        self.assertRegex(rendered, r"no later disposition recorded for \d+ findings")
        self.assertNotIn("Open: 0", rendered)

    def test_changed_severity_fails(self):
        report = deepcopy(self.open_report)
        item = report["findings"][0]
        item["severity"] = "p4" if item["severity"] != "p4" else "p0"
        with self.assertRaisesRegex(DocError, "pinned snapshot"):
            audit_reports.validate_report(report, report["package"])


if __name__ == "__main__":
    unittest.main()
