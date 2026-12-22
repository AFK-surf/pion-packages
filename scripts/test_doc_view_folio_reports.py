#!/usr/bin/env python3
"""Check that the Folio report view refuses altered evidence and counts only exact pages."""

import csv
import gzip
import hashlib
import json
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory
import unittest

sys.dont_write_bytecode = True

import docs
from doc_lib.schema import DocError, json_text
from doc_views import folio_reports as view

GATE = "w4-gate-6057c1ee"
LATER = "w4-gate-5b57c979"


class FolioReportsTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        for path in (view.REPORTS, view.DATA):
            shutil.copytree(docs.ROOT / path, self.root / path)

    def edit(self, run, change):
        path = self.root / view.DATA / f"{run}.json"
        record = json.loads(path.read_text())
        change(record)
        path.write_text(json_text(record))

    def check(self, record, metric, scope="exact", platform="linux-x86_64"):
        found, = (check for check in record["checks"]
                  if (check["metric"], check["scope"], check["platform"]) == (metric, scope, platform))
        return found

    def refuse(self, message):
        with self.assertRaisesRegex(DocError, message):
            view.validate(self.root)

    def test_repository_data_is_valid_and_rendering_is_stable(self):
        view.validate(self.root)
        first = view.render(self.root)
        self.assertEqual(first, view.render(self.root))
        self.assertEqual(set(first), set(view.OUTPUTS))
        readme = (docs.ROOT / view.README).read_bytes()
        self.assertEqual(readme, docs.replace_block(readme, "folio_reports", first[view.README]))

    def test_sources_cover_every_data_file_and_archive(self):
        data = {path.relative_to(self.root).as_posix() for path in (self.root / view.DATA).iterdir()}
        self.assertEqual(data, set(view.SOURCES))
        refs = [ref["path"] for run in view.RUNS for ref in
                json.loads((self.root / view.DATA / f"{run}.json").read_text())["artifact_refs"]]
        self.assertEqual((len(refs), len(set(refs))), (52, 52))

    def test_altered_missing_or_extra_archives_are_refused(self):
        archive = self.root / view.REPORTS / "w4-6057c1ee-linux-native46.tsv"
        original = archive.read_bytes()
        archive.write_bytes(original.replace(b"\t0\t", b"\t1\t", 1))
        self.refuse("SHA-256 mismatch")
        archive.unlink()
        self.refuse("missing artifact")
        archive.write_bytes(original)
        (self.root / view.REPORTS / "unlisted.tsv").write_text("id\n")
        self.refuse("exactly once.*unlisted")

    def test_altered_digest_is_refused(self):
        self.edit(GATE, lambda record: record["artifact_refs"][0].update(sha256="0" * 64))
        self.refuse("SHA-256 mismatch")

    def test_failed_checks_and_pages_cannot_be_dropped(self):
        path = self.root / view.PAGES
        lines = path.read_text().splitlines(keepends=True)
        loss = next(index for index, line in enumerate(lines) if line.endswith(",loss\n"))
        path.write_text("".join(lines[:loss] + lines[loss + 1:]))
        self.refuse("differs from the archives")
        path.write_text("".join(lines))
        self.edit(GATE, lambda record: record["checks"].remove(self.check(record, "steady_geomean")))
        self.refuse("raw checks must match")

    def test_reworded_archive_values_are_refused(self):
        # Rehashing an edited archive is not enough, its values must agree too.
        path = f"{view.REPORTS}/w4-6057c1ee-linux-ccit4.tsv.gz"
        text = gzip.decompress((self.root / path).read_bytes()).decode()
        rows = list(csv.reader(text.splitlines(), delimiter="\t"))
        column = rows[0].index("steady_render_sum_ns")
        rows[1][column] = str(int(rows[1][column]) // 2)
        (self.root / path).write_bytes(gzip.compress("\n".join(map("\t".join, rows)).encode(), mtime=0))
        digest = hashlib.sha256((self.root / path).read_bytes()).hexdigest()

        def rehash(record):
            ref, = (ref for ref in record["artifact_refs"] if ref["path"] == path)
            ref["sha256"] = digest
        self.edit(GATE, rehash)
        self.refuse("ccitt4_steady_ratio.*archives give")

    def test_status_limit_and_scope_cannot_hide_a_failure(self):
        for change, message in (
            ({"status": "pass"}, "status must be fail"),
            ({"limit": 2}, "limit must be 1"),
            ({"scope": "diagnostic"}, "operator must be None"),
            ({"unit": "ms"}, "unit must be ratio"),
        ):
            with self.subTest(change=change):
                path = self.root / view.DATA / f"{GATE}.json"
                original = path.read_text()
                self.edit(GATE, lambda record: self.check(record, "steady_geomean").update(change))
                self.refuse(message)
                path.write_text(original)

    def test_quoted_values_must_be_on_the_cited_lines(self):
        record = json.loads((self.root / view.DATA / f"{LATER}.json").read_text())
        check = self.check(record, "steady_geomean")
        report, = record["reports"]
        data = f"| Exact steady ratio | {check['actual']}x |\n".encode()
        (self.root / report["path"]).write_bytes(data)
        report["blob"] = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        check["source"].update(line_start=1, line_end=1)
        record["checks"] = [check]
        view.validate_record(self.root, record, LATER)

        check["actual"] = 0.7
        with self.assertRaisesRegex(DocError, "not on the cited lines"):
            view.validate_record(self.root, record, LATER)

    def test_retired_reports_stay_archived(self):
        records = view.load(self.root)
        for run, record in records.items():
            if record["kind"] == "method" or run == "native-render-020":
                continue
            for report in record["reports"]:
                path = Path(report["path"])
                if path.parent == Path(view.REPORTS):
                    self.assertFalse((self.root / path).exists(), path)

    def test_mirror_digests_are_frozen(self):
        path = self.root / view.MIRROR
        text = path.read_text()
        digest = text.splitlines()[1].rsplit(",", 1)[1]
        path.write_text(text.replace(digest, "0" * 64, 1))
        self.refuse("mirror artifacts differ from the frozen history")

    def test_a_quoted_failure_cannot_be_dropped(self):
        def drop(record):
            check = self.check(record, "exact_leads")
            self.assertEqual((check["actual"], check["limit"], check["status"]), (46, 54, "fail"))
            record["checks"].remove(check)
        self.edit("native-render-011", drop)
        self.refuse("report-only checks differ from the frozen history")

    def test_quoted_values_are_frozen_after_their_report_moves(self):
        self.edit(LATER, lambda record: self.check(record, "steady_geomean").update(actual=0.7))
        self.refuse("report-only checks differ from the frozen history")

    def test_superseded_report_values_are_frozen_after_their_report_moves(self):
        run = "w4-gate-f6e58b89"
        self.edit(run, lambda record: next(
            check for check in record["checks"] if "reported" in check).update(reported=1.5))
        self.refuse("superseded report values differ from the frozen history")

    def test_report_sources_are_frozen(self):
        self.edit(LATER, lambda record: record["reports"][0].update(commit="0" * 40))
        self.refuse("report sources differ from the frozen history")

    def test_frozen_digests_ignore_file_order(self):
        path = self.root / view.MIRROR
        header, *rows = path.read_text().splitlines(keepends=True)
        path.write_text("".join([header, *reversed(rows)]))
        self.edit(LATER, lambda record: record["checks"].reverse())
        view.validate(self.root)

    def test_only_equal_geometry_and_pixels_can_win(self):
        fast = [100, 101, 102], [200, 201, 202]
        key = "page", 0, 256
        outcomes = {(geometry, rgba): view.page_row("run", "linux-x86_64", key, 5, geometry, rgba, fast)
                    for geometry in ("true", "false", "unknown") for rgba in ("true", "false")}
        for equal, row in outcomes.items():
            self.assertLess(row["ub95"], 1)
            exact = equal == ("true", "true")
            self.assertEqual(row["outcome"], "win" if exact else "excluded")
            self.assertEqual(row["cohort"], "exact" if exact else "diagnostic")

    def test_uncertain_results_are_not_passes(self):
        check = {"scope": "exact", "operator": "<=", "limit": 1, "actual": 0.95}
        self.assertEqual(view.status(check), "pass")
        self.assertEqual(view.status({**check, "interval": [0.87, 1.03]}), "unresolved")
        self.assertEqual(view.status({**check, "quality": "loaded-host"}), "unresolved")
        self.assertEqual(view.status({**check, "scope": "mixed"}), "diagnostic")
        with self.assertRaisesRegex(DocError, "must miss its limit"):
            view.status({**check, "scope": "regression", "status": "open"})

    def test_incomplete_rounds_are_refused(self):
        rows = [{"id": "page", "page": "0", "px": "256", "side": side, "round": round_,
                 "steady_render_sum_ns": "10"} for side, round_ in
                (("folio", "0"), ("folio", "1"), ("rust", "0"))]
        with self.assertRaisesRegex(DocError, "incomplete paired rounds"):
            view.side_totals(rows, ("folio", "rust"))


if __name__ == "__main__":
    unittest.main()
