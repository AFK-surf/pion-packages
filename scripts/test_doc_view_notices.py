import copy
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from doc_lib.schema import DocError, json_text
from doc_views import notices


class NoticesTests(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        sources = {
            notices.ROOT_NOTICE: "# Notices\n\n### Fixture attribution\n\nLicense: MIT\n",
            notices.FOLIO_NOTICE: "# Package attribution\n",
            notices.ICC_NOTICE: "# Notices\n\n1. **Profile attribution**\n",
        }
        self.entries = []
        digests = {}
        for path, text in sources.items():
            file = self.root / path
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text(text, encoding="utf-8")
            digests[path] = sha256(file.read_bytes()).hexdigest()
            for section in notices.sections(path, text):
                self.entries.append({
                    "component": "Fixture", "upstream": ["Fixture upstream"], "license_id": ["MIT"],
                    "scope": ["test"], "paths": ["fixture.txt"], "notice_ref": {"path": path, "section": section},
                })
        (self.root / "fixture.txt").touch()
        self.index = self.root / notices.SOURCES[0]
        self.index.parent.mkdir(parents=True)
        self.data = {"schema_version": 1, "entries": self.entries, "notice_sha256": digests}

    def validate(self):
        self.index.write_text(json_text(self.data), encoding="utf-8")
        notices.validate(self.root)

    def test_repository_notices(self):
        notices.validate(Path(__file__).resolve().parents[1])

    def test_missing_section(self):
        self.entries.pop()
        with self.assertRaisesRegex(DocError, "unindexed notice sections.*Profile attribution"):
            self.validate()

    def test_unknown_and_duplicate_reference(self):
        extra = copy.deepcopy(self.entries[0])
        self.entries.append(extra)
        with self.assertRaisesRegex(DocError, "duplicate notice index entry"):
            self.validate()
        extra["notice_ref"]["section"] = "Missing heading"
        with self.assertRaisesRegex(DocError, "unknown notice section"):
            self.validate()

    def test_missing_repository_path(self):
        (self.root / "fixture.txt").unlink()
        with self.assertRaisesRegex(DocError, "missing repository path fixture.txt"):
            self.validate()

    def test_license_text_change_requires_review(self):
        path = self.root / notices.ROOT_NOTICE
        path.write_text(path.read_text().replace("MIT", "Apache-2.0"), encoding="utf-8")
        with self.assertRaisesRegex(DocError, "notice text changed"):
            self.validate()

    def test_fenced_heading_is_not_a_notice(self):
        text = "## Overview\n```md\n### Inside fence\n```\n### Notice\n"
        self.assertEqual(list(notices.sections(notices.ROOT_NOTICE, text)), ["Overview", "Notice"])


if __name__ == "__main__":
    unittest.main()
