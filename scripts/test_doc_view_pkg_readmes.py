"""Regression tests for the package README read contracts and Folio links."""

import json
from pathlib import Path
import tempfile
import unittest

from doc_lib.schema import DocError
from doc_views import pkg_readmes

ROOT = Path(__file__).resolve().parent.parent


class PackageReadmeTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        manifest = pkg_readmes.SOURCES[0]
        self.put(manifest, (ROOT / manifest).read_bytes())
        packages = json.loads((self.root / manifest).read_bytes())["packages"]
        for package in packages:
            path = f"packages/{package}/README.md"
            self.put(path, (ROOT / path).read_bytes())

    def put(self, name, data):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        return path

    def test_repository_readmes(self):
        pkg_readmes.validate(ROOT)

    def test_all_reader_contracts_reject_edits(self):
        manifest = json.loads((self.root / pkg_readmes.SOURCES[0]).read_bytes())
        for package, regions in manifest["packages"].items():
            path = f"packages/{package}/README.md"
            for heading in regions:
                with self.subTest(package=package, heading=heading):
                    original = (ROOT / path).read_bytes()
                    start = (heading + "\n").encode()
                    self.assertIn(start, original)
                    self.put(path, original.replace(start, start + b"Changed protected bytes.\n", 1))
                    try:
                        with self.assertRaisesRegex(DocError, "script-read section changed"):
                            pkg_readmes.validate(self.root)
                    finally:
                        self.put(path, original)

    def test_argp_example_must_stay_visible_and_unique(self):
        name = "packages/argp/README.md"
        original = (ROOT / name).read_bytes()
        section = dict(pkg_readmes.sections(original))["## Example"]
        for replacement in (b"<!--\n" + section + b"\n-->", section + b"\n\n" + section):
            with self.subTest(replacement=replacement[:20]):
                self.put(name, original.replace(section, replacement))
                with self.assertRaisesRegex(DocError, "missing, duplicated or reordered"):
                    pkg_readmes.validate(self.root)

    def test_zstd_audit_table_rejects_a_changed_value(self):
        name = "packages/zstd/README.md"
        original = (ROOT / name).read_bytes()
        self.assertIn(b"83,786 B (7.99%)", original)
        self.put(name, original.replace(b"83,786 B (7.99%)", b"83,787 B (7.99%)"))
        with self.assertRaisesRegex(DocError, "script-read section changed: ### Compression Ratios"):
            pkg_readmes.validate(self.root)

    def test_retired_report_link_forms(self):
        path = "packages/folio/README.md"
        for markdown in (
            "[native](bench/reports/native-render-018.md#results)",
            "[last retired native](bench/reports/native-render-019.md)",
            "[gate]: ./bench/reports/w4-pion-rev-6057c1ee-gate.md",
            '<a href="../folio/bench/reports/w4-render-alloc.md">allocation</a>',
            "[encoded](/packages/folio/bench/reports/native-render-012%2Emd)",
            "[main](https://github.com/AFK-surf/pion-packages/blob/main/packages/folio/bench/reports/native-render-013.md)",
        ):
            with self.subTest(markdown=markdown):
                self.put(path, f"# Folio\n\n{markdown}\n".encode())
                with self.assertRaisesRegex(DocError, "link to retired Folio report"):
                    pkg_readmes.validate(self.root)

    def test_legal_prose_and_folio_links(self):
        name = "packages/argp/README.md"
        original = (ROOT / name).read_bytes()
        self.put(name, original.replace(b"## Layout\n", b"## Layout\n\nUpdated layout notes.\n"))
        revision = "d2b2ce33593b9c8884b9c0f1fb563e88930afbf9"
        self.put("packages/folio/README.md", f"""# Folio

[Index](bench/reports/README.md)
[Original](https://github.com/AFK-surf/pion-packages/blob/{revision}/packages/folio/bench/reports/native-render-013.md#sparse-strip)
[Active report](bench/reports/aa-baseline.md)
[Current native report](bench/reports/native-render-020.md)

```md
[Illustration](bench/reports/native-render-018.md)
```
""".encode())
        pkg_readmes.validate(self.root)


if __name__ == "__main__":
    unittest.main()
