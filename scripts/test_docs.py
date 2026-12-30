"""Offline regression tests for the documentation checks."""

from contextlib import redirect_stderr, redirect_stdout
import io
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

sys.dont_write_bytecode = True

import docs
from doc_lib.markdown import BASELINE, check_markdown, inspect_markdown
from doc_lib.schema import (
    DocError, finite_number, json_text, key_order, object_fields, read_csv, read_json,
    repo_path, schema_version, unit, validate_head_to_head,
)


class DocsTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()

    def put(self, path, text):
        file = self.root / path
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_bytes(text.encode("utf-8"))
        return file

    def invoke(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            status = docs.run(self.root, list(args))
        return status, out.getvalue(), err.getvalue()

    def make_view(self, scope, path, body="fresh\n", sources=()):
        self.put(f"scripts/doc_views/{scope}.py",
                 f"OUTPUTS = ({path!r},)\nSOURCES = {sources!r}\n"
                 "def validate(root):\n    pass\n"
                 f"def render(root):\n    return {{{path!r}: {body!r}}}\n")

    def test_empty_scope_discovery(self):
        self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_unowned_json_and_csv(self):
        self.put("docs/data/nested/demo.json", '{"n": NaN}')
        self.put("docs/data/demo.csv", "id,value\none,1\n")
        status, _, errors = self.invoke("--check")
        self.assertEqual(status, 1)
        self.assertIn("docs/data/nested/demo.json: unowned data file", errors)
        self.assertIn("docs/data/demo.csv: unowned data file", errors)

    def test_sources_can_be_shared(self):
        source = "docs/data/example.json"
        self.put(source, '{"schema_version": 1}')
        for scope in ("one", "two"):
            path = f"{scope}.md"
            self.make_view(scope, path, sources=(source,))
            self.put(path, f"<!-- docs:begin:{scope} -->\nfresh\n<!-- docs:end:{scope} -->\n")
        self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_orphan_markers_and_removed_owner(self):
        self.put("example.md", "```html\n<!-- docs:begin:example -->\n"
                 "<!-- docs:end:example -->\n```\n")
        self.assertEqual(self.invoke("--check"), (0, "", ""))
        self.put("demo.md", "<!-- docs:begin:demo -->\nfresh\n<!-- docs:end:demo -->\n")
        status, _, errors = self.invoke("--check")
        self.assertEqual(status, 1)
        self.assertIn("demo.md:1: unowned generation marker docs:begin:demo", errors)
        self.make_view("demo", "demo.md")
        self.assertEqual(self.invoke("--check"), (0, "", ""))
        self.put(".github/undeclared.md", "<!-- docs:end:demo -->\n")
        self.assertIn(".github/undeclared.md:1: unowned generation marker", self.invoke("--check")[2])
        (self.root / ".github/undeclared.md").unlink()
        (self.root / "scripts/doc_views/demo.py").unlink()
        self.assertEqual(self.invoke("--check")[0], 1)
        self.assertIn("docs:end:demo", self.invoke("--check")[2])

    def test_duplicate_output_ownership(self):
        self.make_view("one", "demo.md")
        self.make_view("two", "demo.md")
        with self.assertRaisesRegex(DocError, "duplicate output ownership"):
            self.invoke("--check")
        with self.assertRaisesRegex(DocError, "duplicate output ownership"):
            self.invoke("--write", "--scope", "one")

    def test_drift_and_idempotent_scoped_write(self):
        self.make_view("one", "demo.md", "fresh\r\n")
        source = "# Demo\r\n<!-- docs:begin:one -->\r\nstale\r\n<!-- docs:end:one -->\r\nFooter"
        file = self.put("demo.md", source)
        self.make_view("two", "other.md", "other\n")
        other = self.put("other.md", "<!-- docs:begin:two -->\nold\n<!-- docs:end:two -->\n")
        status, diff, _ = self.invoke("--check")
        self.assertEqual(status, 1)
        self.assertIn("-stale", diff)
        self.assertIn("+fresh", diff)
        self.assertEqual(file.read_bytes(), source.encode())
        self.assertEqual(self.invoke("--write", "--scope", "one"), (0, "", ""))
        expected = b"# Demo\r\n<!-- docs:begin:one -->\nfresh\n<!-- docs:end:one -->\nFooter"
        self.assertEqual(file.read_bytes(), expected)
        self.assertIn(b"\nold\n", other.read_bytes())
        mtime = file.stat().st_mtime_ns
        self.assertEqual(self.invoke("--write", "--scope", "one"), (0, "", ""))
        self.assertEqual(file.read_bytes(), expected)
        self.assertEqual(file.stat().st_mtime_ns, mtime)
        self.invoke("--write", "--scope", "two")
        self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_marker_pair_is_required(self):
        self.make_view("one", "demo.md")
        for invalid in ("no markers", "<!-- docs:begin:one -->\n<!-- docs:end:two -->"):
            with self.subTest(invalid=invalid):
                self.put("demo.md", invalid)
                with self.assertRaisesRegex(DocError, "exactly one ordered"):
                    self.invoke("--write", "--scope", "one")

    def test_limits_and_journal_heading_exceptions(self):
        self.put("README.md", "\n" * 181)
        self.put("big.md", "汉" * 8100)
        self.put("notes.md", "## Wave 2\n\n## W4 Track BN: sample\n\n"
                 "Results (2026-12-22)\n--------------------\n\n"
                 "```md\n## Wave 3\n[example](missing.md)\n```\n"
                 "Mention an opening comment `<!--` as inline code.\n\n"
                 "## Track C\n\n<!--\n## Track D\n-->\n")
        self.put("packages/demo/CHANGELOG.md", "## 2026-12-22\n" + "\n" * 260)
        self.put("packages/y_protocols/README.md", "## Protocol 2026-12-22\n")
        self.put("packages/wasm_vm/tests/spec/SOURCES.md", "## Wave 4\n" + "\n" * 260)
        self.put("packages/demo/LICENSE.md", "## Wave 5\n" + "x" * 24_001)
        errors = check_markdown(self.root)
        self.assertEqual(len(errors), 6, errors)
        for expected in ("181 lines", "24300 bytes", "Wave 2", "Track BN", "2026-12-22", "Track C"):
            self.assertTrue(any(expected in error for error in errors), errors)

    def test_frozen_baseline_and_migrated_target(self):
        old = "## Track A\n" + "\n" * 185 + "[stale](old.md)\n"
        self.put("README.md", old)
        _, allowances = inspect_markdown(self.root, {}, {})
        self.put(BASELINE, json_text({"schema_version": 1, "paths": allowances}))
        self.assertEqual(check_markdown(self.root), [])
        self.assertEqual(len(check_markdown(self.root, {"README.md": "one"})), 2)
        self.put("README.md", old + "## Track A\n[again](old.md)\n")
        errors = check_markdown(self.root)
        self.assertEqual(len(errors), 3, errors)

    def test_repaired_allowances_must_be_removed(self):
        self.put("README.md", "## Track A\n" + "\n" * 185 + "[stale](old.md)\n")
        _, allowances = inspect_markdown(self.root, {}, {})
        self.put(BASELINE, json_text({"schema_version": 1, "paths": allowances}))
        self.put("README.md", "[repaired](old.md)\n")
        self.put("old.md", "# Exists now\n")
        errors = check_markdown(self.root)
        self.assertEqual(len(errors), 3, errors)
        for kind in ("lines", "journal heading", "broken link"):
            self.assertTrue(any(f"tighten {BASELINE}: stale {kind}" in error for error in errors))

    def test_baseline_rejects_unknown_fields(self):
        self.put(BASELINE, json_text({"schema_version": 1, "paths": {"README.md": {"rows": 6}}}))
        with self.assertRaisesRegex(DocError, "unknown fields.*rows"):
            check_markdown(self.root)

    def test_benchmark_sections_and_tables_outside_generated_blocks(self):
        table = "| Implementation | Median (ms) |\n| --- | ---: |\n| Pion | 12 |\n"
        body = "## WireGuard v0.2.4\n\n" + table
        self.make_view("demo", "BENCHMARKS.md", body)
        self.put("BENCHMARKS.md", "<!-- docs:begin:demo -->\n" + body + "<!-- docs:end:demo -->\n")
        self.assertEqual(self.invoke("--check"), (0, "", ""))
        path = "packages/quic/BENCHMARKS.md"
        table = "| Workload | Pion | Ref |\n| --- | ---: | ---: |\n| Parse | 12 | 14 |\n"
        self.put(path, "## quic v0.1.0\n\n" + table)
        errors = self.invoke("--check")[2]
        self.assertIn(f"{path}:1: journal heading: quic v0.1.0", errors)
        self.assertIn(f"{path}:3: benchmark result table", errors)
        _, allowances = inspect_markdown(self.root, {}, {"BENCHMARKS.md": "demo"})
        self.put(BASELINE, json_text({"schema_version": 1, "paths": allowances}))
        self.assertEqual(self.invoke("--check"), (0, "", ""))
        self.put(path, "## quic v0.1.0\n\n" + table + "| Compare | 13 | 15 |\n")
        errors = self.invoke("--check")[2]
        self.assertIn(f"{path}:3: benchmark result table", errors)
        self.assertIn("stale benchmark result table", errors)

    def test_measurement_tables_are_frozen_outside_generated_blocks(self):
        wireguard = (
            "| Metric | Before | After | Change |\n"
            "| --- | ---: | ---: | ---: |\n"
            "| Heap bytes allocated per TransportScratch pair | 0 | 0 | 0 |\n"
            "| Heap bytes allocated per Peer event pair | 5,056 | 4,896 | −160 (−3.16%) |\n"
            "| Release Wasm smoke build | 86,673 B | 85,965 B | −708 B (−0.82%) |\n"
        )
        folio = (
            "| Comparison | Differences |\n"
            "|---|---|\n"
            "| Manifest Linux Native / macOS Native / Wasm vs golden | 0 / 201 each |\n"
            "| Custom Folio Linux vs macOS Native | 0 / 638 |\n"
            "| Custom Folio Wasm vs either Native (supported or expected errors) | 0 / 628 |\n"
            "| Custom Folio Wasm vs locked Rust Wasm (supported or expected errors) | 0 / 628 |\n"
            "| Custom Folio vs Rust Linux Native, supported | 114 / 616 |\n"
            "| Custom Folio vs Rust macOS Native, supported | 115 / 616 |\n"
        )
        cases = (
            ("wireguard", "packages/wireguard/BENCHMARKS.md", wireguard,
             "| Another Wasm build | 82,000 B | 81,000 B | −1,000 B |\n"),
            ("folio", "packages/folio/bench/reports/w4-track-bo-ad4975b3-gate.md", folio,
             "| Another comparison | 0 / 12 |\n"),
            ("gate", "packages/folio_text/bench/GATE.md",
             "| Stage | Size |\n|---|---:|\n| A | 512 B |\n",
             "| B | 768 B |\n"),
            ("root", "BENCHMARKS.md", "| Clock |\n|---:|\n", "1.5 s\n"),
        )
        for _, path, table, _ in cases:
            self.put(path, table)
        _, allowances = inspect_markdown(self.root, {}, {})
        for _, path, _, _ in cases:
            self.assertEqual(sum(allowances[path]["benchmark result table"].values()), 1)
        self.put(BASELINE, json_text({"schema_version": 1, "paths": allowances}))
        self.assertEqual(self.invoke("--check"), (0, "", ""))

        for scope, path, table, row in cases:
            with self.subTest(path=path):
                changed = table + row
                self.put(path, changed)
                status, _, errors = self.invoke("--check")
                self.assertEqual(status, 1)
                self.assertIn(f"{path}:1: benchmark result table", errors)
                self.assertIn("stale benchmark result table", errors)

                self.make_view(scope, path, changed)
                self.put(path, f"<!-- docs:begin:{scope} -->\n{changed}<!-- docs:end:{scope} -->\n")
                del allowances[path]
                self.put(BASELINE, json_text({"schema_version": 1, "paths": allowances}))
                self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_audit_track_usage_is_not_a_journal(self):
        self.put("packages/mp4/audit/REPORT.md",
                 "### P2-4: `traf` for a track the init segment does not declare is accepted silently\n")
        self.put("packages/webvtt/audit/AUDIT_REPORT.md",
                 '#### F14 — active cues are not returned in "text track cue order"\n')
        self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_new_relative_link_and_anchor_failures(self):
        self.put("Target (A).md", "# Hello, 世界!\n## Repeat\n## Repeat\n"
                 '<a id="explicit"></a>\n')
        self.put("index.md", "# Self\n\n"
                 "[start](#self) [other](<Target (A).md#hello-世界>) [reference][target]\n"
                 "[target]: Target%20%28A%29.md#repeat-1\n"
                 "[parentheses](Target%20(A).md#explicit) [outside](https://example.com/bad#anchor)\n"
                 "[wrong anchor](Target%20%28A%29.md#absent) [missing](missing.md)\n"
                 '<a href="other.md" data-href="ignored.md">missing HTML target</a>\n'
                 "`[ignored](no.md)`\n")
        errors = check_markdown(self.root)
        self.assertEqual(len(errors), 3, errors)
        self.assertTrue(any("#absent" in error for error in errors))
        self.assertTrue(any("missing.md" in error for error in errors))
        self.assertTrue(any("other.md" in error for error in errors))

    def test_root_relative_and_changelog_links(self):
        self.put("README.md", "# Home\n")
        self.put("present.md", "# Present\n")
        self.put("packages/demo/CHANGELOG.md",
                 "[home](/) [home heading](/#home) [working](/present.md#present)\n"
                 "[root](/missing.md) [relative](missing.md)\n")
        self.put("THIRD_PARTY_NOTICES.md", "[notice](/missing-notice.md)\n")
        self.put("tests/sqlite_fixtures/README.md", "[example](/fixture.md)\n")
        errors = check_markdown(self.root)
        self.assertEqual(len(errors), 3, errors)
        self.assertIn("packages/demo/CHANGELOG.md:2: broken link: /missing.md", errors)
        self.assertIn("packages/demo/CHANGELOG.md:2: broken link: missing.md", errors)
        self.assertIn("THIRD_PARTY_NOTICES.md:1: broken link: /missing-notice.md", errors)

    def test_import_emits_envelope_without_writing(self):
        report = self.put("report.json", '{"b": 1, "a": 2}')
        metadata = self.put("meta.json", '{"note": "fixture"}')
        status, output, error = self.invoke("import", "--report", str(report),
                                            "--metadata", str(metadata))
        self.assertEqual((status, error), (0, ""))
        self.assertEqual(json.loads(output), {
            "schema_version": 1, "report": {"a": 2, "b": 1}, "metadata": {"note": "fixture"},
        })
        self.assertLess(output.index('"a"'), output.index('"b"'))
        self.assertEqual(sorted(path.name for path in self.root.iterdir()), ["meta.json", "report.json"])

    def test_json_schema_and_primary_key(self):
        for raw in ('{"n": NaN}', '{"n": Infinity}', '{"n": -Infinity}', '{"n": 1e999}'):
            with self.subTest(raw=raw), self.assertRaisesRegex(DocError, "finite number"):
                read_json(self.put("data.json", raw))
        with self.assertRaisesRegex(DocError, "duplicate JSON field"):
            read_json(self.put("data.json", '{"n": 1, "n": 2}'))
        with self.assertRaisesRegex(DocError, "unknown fields"):
            object_fields({"schema_version": 1, "extra": True}, ("schema_version",))
        with self.assertRaisesRegex(DocError, "expected schema_version"):
            schema_version(True, 1)
        with self.assertRaisesRegex(DocError, "duplicate primary key"):
            key_order([{"id": "one"}, {"id": "one"}], "id")

    def test_csv_validation_and_sorting(self):
        columns = {"id": str, "value": float,
                   "unit": lambda value: unit(value, {"ms"}), "path": repo_path}
        path = self.put("observations.csv", "id,value,unit,path\nb,2,ms,docs/a\na,1,ms,docs/b\n")
        self.assertEqual([row["id"] for row in read_csv(path, columns, primary_key=("id",))],
                         ["a", "b"])
        for row, message in (("a,NaN,ms,docs/a", "finite number"),
                             ("a,1,seconds,docs/a", "invalid unit"),
                             ("a,1,ms,/tmp/log", "repository-relative"),
                             ("a,1,ms,docs/../log", "repository-relative"),
                             ("a,1,ms,C:\\local\\log", "repository-relative")):
            with self.subTest(row=row), self.assertRaisesRegex(DocError, message):
                read_csv(self.put("bad.csv", "id,value,unit,path\n" + row), columns,
                         primary_key=("id",))
        for content, message in (("id,value,unit,path,extra\n", "CSV header"),
                                 ("id,value,unit,path\na,1,ms,a\na,2,ms,b\n", "duplicate primary key")):
            with self.subTest(content=content), self.assertRaisesRegex(DocError, message):
                read_csv(self.put("bad.csv", content), columns, primary_key=("id",))

    def test_head_to_head_compliance(self):
        first = {"host": "host-a", "input_sha256": "a" * 64, "raw_stdout_sha256": "b" * 64}
        validate_head_to_head(warmup=1, rounds=5, runs=[first, dict(first)])
        for field, value in (("host", "host-b"), ("input_sha256", "c" * 64),
                             ("raw_stdout_sha256", "c" * 64)):
            with self.subTest(field=field), self.assertRaisesRegex(DocError, "must share"):
                validate_head_to_head(warmup=1, rounds=5, runs=[first, dict(first, **{field: value})])
        for warmup, rounds in ((0, 5), (1, 4)):
            with self.subTest(warmup=warmup, rounds=rounds), self.assertRaisesRegex(DocError, "require warmup"):
                validate_head_to_head(warmup=warmup, rounds=rounds, runs=[first, dict(first)])

    def test_repository_check_exits_zero(self):
        result = subprocess.run([sys.executable, "-B", str(docs.ROOT / "scripts/docs.py"), "--check"],
                                cwd=self.root, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
