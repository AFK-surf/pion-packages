from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from doc_lib.schema import DocError, json_text
from doc_views import protected_docs

REPOSITORY = Path(__file__).resolve().parents[1]
CHANGELOG_TITLE = b"# Title\n\n"
RELEASE_HISTORY = b"## 1.0.0\n\nInitial release.\n"


class ProtectedDocsTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        manifest = {"schema_version": 1}
        for category, count in protected_docs.COUNTS.items():
            manifest[category] = {}
            for number in range(count):
                path = f"{category}-{number}.md"
                document = b"# Title\n\nDocument body.\n"
                entry = {"title": "Title"}
                if category == "changelog":
                    document = CHANGELOG_TITLE + RELEASE_HISTORY
                    entry.update(bytes=len(document), release_offset=len(CHANGELOG_TITLE))
                entry["sha256"] = sha256(document).hexdigest()
                manifest[category][path] = entry
                (self.root / path).write_bytes(document)
        source = self.root / protected_docs.SOURCES[0]
        source.parent.mkdir(parents=True)
        source.write_text(json_text(manifest), encoding="utf-8")
        self.document = self.root / "package-0.md"

    def test_repository_protected_docs(self):
        protected_docs.validate(REPOSITORY)

    def test_missing_document(self):
        self.document.unlink()
        with self.assertRaisesRegex(DocError, "missing protected document"):
            protected_docs.validate(self.root)

    def test_body_removed(self):
        self.document.write_text("# Title\n", encoding="utf-8")
        with self.assertRaisesRegex(DocError, "missing protected document body"):
            protected_docs.validate(self.root)

    def test_broken_link_anchor(self):
        self.document.write_text("# Title\n\n[Related](package-1.md#missing)\n", encoding="utf-8")
        with self.assertRaisesRegex(DocError, "broken link: package-1.md#missing"):
            protected_docs.validate(self.root)

    def assert_protected_edit_fails(self, relative_path, edit):
        path = REPOSITORY / relative_path
        read_bytes = Path.read_bytes
        original = read_bytes(path)
        updated = edit(original)
        self.assertNotEqual(original, updated)
        with patch.object(Path, "read_bytes", lambda file: updated if file == path else read_bytes(file)):
            with self.assertRaisesRegex(DocError, "protected text changed"):
                protected_docs.validate(REPOSITORY)

    def test_png_license_line_removed(self):
        self.assert_protected_edit_fails("packages/png/tests/SOURCES.md", lambda original: b"".join(
            line for line in original.splitlines(keepends=True) if not line.startswith(b"- **License**:")
        ))

    def test_sqlite_summary_changed(self):
        self.assert_protected_edit_fails("benchmarks/sqlite/README.md", lambda original:
                                        original.replace(b"10 real SQLite kernel hot loops", b"9 hot loops", 1))

    def test_sqlite_measurement_row_added(self):
        def add_row(original):
            marker = b"\n\n## Full Verified Stdout"
            return original.replace(marker, b"\n| 11 | Extra measurement | 1 |" + marker, 1)

        self.assert_protected_edit_fails("benchmarks/sqlite/README.md", add_row)

    def write_release(self, release, history=RELEASE_HISTORY):
        (self.root / "changelog-0.md").write_bytes(CHANGELOG_TITLE + release + history)

    def test_changelog_accepts_new_release(self):
        self.write_release(b"## 1.0.1 - 2026-12-22\n\nRelease notes.\n\n")
        protected_docs.validate(self.root)

    def test_changelog_rejects_historical_edit(self):
        self.write_release(b"", RELEASE_HISTORY.replace(b"Initial", b"Changed"))
        with self.assertRaisesRegex(DocError, "protected changelog history changed"):
            protected_docs.validate(self.root)

    def test_changelog_rejects_journal_heading(self):
        self.write_release(b"## 1.0.1\n\n### Wave 42\n\nRunning notes.\n\n")
        with self.assertRaisesRegex(DocError, "journal heading: Wave 42"):
            protected_docs.validate(self.root)

    def test_changelog_rejects_measurement_table(self):
        self.write_release(b"## 1.0.1\n\n| Input | Latency |\n|---|---:|\n| Example | 1 ms |\n\n")
        with self.assertRaisesRegex(DocError, "table in new release section"):
            protected_docs.validate(self.root)

    def test_changelog_rejects_table_with_units_only_in_rows(self):
        self.write_release(b"## 1.0.1\n\n| Workload | Before | After |\n|---|---:|---:|\n"
                           b"| Parse | 12 ms | 9 ms |\n\n")
        with self.assertRaisesRegex(DocError, "table in new release section"):
            protected_docs.validate(self.root)


if __name__ == "__main__":
    unittest.main()
