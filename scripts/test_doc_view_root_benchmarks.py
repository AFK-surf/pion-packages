"""Regression tests for the root benchmark archive and report links."""

import csv
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from doc_lib.markdown import markdown_content
from doc_lib.schema import DocError, json_text, read_json
from doc_views import folio_reports, root_benchmarks as view
from doc_views.pkg_readmes import retired_folio_link

ROOT = Path(__file__).resolve().parent.parent


class RootBenchmarksTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        for source in (view.RANGES, view.RETEST):
            path = self.root / source
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes((ROOT / source).read_bytes())

    def edit_range(self, index, **changes):
        path = self.root / view.RANGES
        with path.open(encoding="utf-8", newline="") as file:
            reader = csv.DictReader(file)
            rows = list(reader)
        rows[index].update(changes)
        with path.open("w", encoding="utf-8", newline="") as file:
            writer = csv.DictWriter(file, reader.fieldnames)
            writer.writeheader()
            writer.writerows(rows)

    def test_snapshot_covers_every_line(self):
        ranges, _ = view.load_history(self.root)
        covered = [line for row in ranges for line in range(row["line_start"], row["line_end"] + 1)]
        self.assertEqual(covered, list(range(1, 11895)))
        _, _, anchors = markdown_content((ROOT / view.OUTPUTS[0]).read_text(encoding="utf-8"))
        self.assertLessEqual({anchor for row in ranges for anchor in row["anchors"].split()}, anchors)

    def test_missing_source_line_fails_validation(self):
        self.edit_range(0, line_end=5)
        with self.assertRaisesRegex(DocError, "continuous source range"):
            view.validate(self.root)

    def test_altered_source_blob_fails_validation(self):
        self.edit_range(0, source_blob="0" * 40)
        with self.assertRaisesRegex(DocError, "source blob mismatch"):
            view.validate(self.root)

    def test_removed_slow_observation_fails_validation(self):
        path = self.root / view.RETEST
        data = read_json(path)
        rows = data["observations"]
        slow = next(row for row in rows if row["quality"] == "matched"
                    and row["pion_ms"] > row["reference_ms"])
        rows.remove(slow)
        path.write_text(json_text(data), encoding="utf-8")
        with self.assertRaisesRegex(DocError, "snapshot digest mismatch"):
            view.validate(self.root)

    def test_folio_text_source_is_mapped_to_pdf_measurements(self):
        ranges, _ = view.load_history(self.root)
        mapped = [(row["line_start"], row["line_end"], row["data_sources"])
                  for row in ranges if "folio_text" in row["data_sources"].split()]
        self.assertEqual(mapped, [(9856, 9906, "folio folio_text")])

    def test_old_folio_paths_are_safe_after_report_retirement(self):
        source = view.OUTPUTS[0]
        runs = set(folio_reports.RUNS) - {"native-render-020", "w0-cross-target-diffs"}
        retired_paths = {
            report["path"]
            for run in runs
            for report in read_json(ROOT / folio_reports.DATA / f"{run}.json")["reports"]
            if report["path"].startswith(f"{folio_reports.REPORTS}/")
        }
        self.assertEqual(len(retired_paths), 23)
        for destination in sorted(retired_paths):
            with self.subTest(destination=destination):
                self.assertTrue(retired_folio_link(source, destination))
        current = f"{folio_reports.REPORTS}/native-render-020.md"
        self.assertFalse(retired_folio_link(source, current))

        document = (ROOT / source).read_text(encoding="utf-8")
        _, links, _ = markdown_content(document)
        self.assertIn(folio_reports.README, {url for _, url in links})
        self.assertEqual([(line, url) for line, url in links if retired_folio_link(source, url)], [])

    def test_prop_rejects_single_side_evidence_tampering(self):
        prop_path = self.root / view.PROP
        prop_path.parent.mkdir(parents=True, exist_ok=True)
        prop_path.write_bytes((ROOT / view.PROP).read_bytes())
        # Baseline valid prop benchmark renders cleanly.
        self.assertTrue(view.render_prop(self.root))

        base = read_json(prop_path)
        for idx in (0, 1):
            for field, bad_value, message in (
                ("raw_stdout_sha256", "0" * 64, "must share one machine, input and raw stdout SHA-256"),
                ("input_sha256", "1" * 64, "must share one machine, input and raw stdout SHA-256"),
                ("host", "other-host", "must share one machine, input and raw stdout SHA-256"),
            ):
                with self.subTest(idx=idx, field=field):
                    tampered = read_json(ROOT / view.PROP)
                    tampered["results"][idx][field] = bad_value
                    prop_path.write_text(json_text(tampered), encoding="utf-8")
                    with self.assertRaisesRegex(DocError, message):
                        view.render_prop(self.root)

        # Spoofing both input_sha256 values with raw_stdout_sha256 must also fail.
        spoofed = read_json(ROOT / view.PROP)
        for row in spoofed["results"]:
            row["input_sha256"] = row["raw_stdout_sha256"]
        prop_path.write_text(json_text(spoofed), encoding="utf-8")
        with self.assertRaisesRegex(DocError, "input_sha256"):
            view.render_prop(self.root)

        # Restore baseline top-level host mismatch check.
        host_drift = dict(base, host="different-top-level-host")
        prop_path.write_text(json_text(host_drift), encoding="utf-8")
        with self.assertRaisesRegex(DocError, "does not match top-level host"):
            view.render_prop(self.root)


if __name__ == "__main__":
    unittest.main()
