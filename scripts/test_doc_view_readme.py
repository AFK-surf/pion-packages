"""Offline tests for the home page package directory."""

from contextlib import redirect_stderr, redirect_stdout
import io
import json
from pathlib import Path
import re
import shutil
import sys
from tempfile import TemporaryDirectory
import unittest

sys.dont_write_bytecode = True

import docs
from doc_lib.schema import DocError

VIEW = "scripts/doc_views/readme.py"
PAGE = "# Home\n\n<!-- docs:begin:readme -->\n<!-- docs:end:readme -->\n\nFooter\n"
LINK = re.compile(r"\[`([^`]+)`\]\((packages/[^)]+)\)")


def generated(text):
    return text.split("<!-- docs:begin:readme -->\n")[1].split("<!-- docs:end:readme -->")[0]


class ReadmeViewTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name).resolve()
        (self.root / VIEW).parent.mkdir(parents=True)
        shutil.copyfile(docs.ROOT / VIEW, self.root / VIEW)
        self.readme = self.root / "README.md"
        self.readme.write_text(PAGE, encoding="utf-8")
        self.packages = [self.package("zip", "compression-archive"),
                         self.package("json", "data-formats"),
                         self.package("csv", "data-formats")]
        self.save()

    def package(self, name, category):
        manifest = self.root / f"packages/{name}/pion.toml"
        manifest.parent.mkdir(parents=True)
        manifest.touch()
        return {"name": name, "version": "9.8.7", "subdir": f"packages/{name}", "category": category}

    def save(self, count=None):
        (self.root / "catalog.json").write_text(json.dumps({
            "schema_version": 1, "package_count": len(self.packages) if count is None else count,
            "packages": self.packages}), encoding="utf-8")

    def invoke(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            status = docs.run(self.root, list(args))
        return status, out.getvalue(), err.getvalue()

    def write(self):
        self.assertEqual(self.invoke("--write", "--scope", "readme"), (0, "", ""))
        return self.readme.read_text(encoding="utf-8")

    def test_grouped_output_is_sorted_and_idempotent(self):
        first = self.write()
        self.assertEqual(LINK.findall(first), [
            ("csv", "packages/csv"), ("json", "packages/json"), ("zip", "packages/zip")])
        self.assertIn("### 结构化数据与序列化（2）", first)
        self.assertNotIn("9.8.7", first)
        self.assertNotIn("未注册", first)
        self.assertTrue(first.endswith("\n\nFooter\n"))
        self.packages.reverse()
        self.save()
        self.assertEqual(self.write(), first)
        self.assertEqual(self.invoke("--check"), (0, "", ""))

    def test_drift_is_reported(self):
        fresh = self.write()
        self.readme.write_text(fresh.replace("[`csv`](packages/csv) · ", ""), encoding="utf-8")
        status, diff, _ = self.invoke("--check")
        self.assertEqual(status, 1)
        self.assertIn("+[`csv`](packages/csv)", diff)
        self.write()
        self.packages.append(self.package("yaml", "data-formats"))
        self.save()
        status, diff, _ = self.invoke("--check")
        self.assertEqual(status, 1)
        self.assertIn("[`yaml`](packages/yaml)", diff)

    def test_unregistered_packages_are_listed_apart(self):
        self.package("draft", "data-formats")
        registered, pending = self.write().split("### 未注册（1）")
        self.assertNotIn("draft", registered)
        self.assertIn("不能用 `pionc add` 安装", pending)
        self.assertIn("[`draft`](packages/draft)", pending)

    def test_invalid_catalog(self):
        self.save(count=4)
        with self.assertRaisesRegex(DocError, "package_count"):
            self.invoke("--check")
        self.packages[0]["category"] = "misc"
        self.save()
        with self.assertRaisesRegex(DocError, "zip: unknown category"):
            self.invoke("--check")
        self.packages[0].update(category="compression-archive", subdir="packages/gone")
        self.save()
        with self.assertRaisesRegex(DocError, "zip: missing packages/gone/pion.toml"):
            self.invoke("--check")

    def test_repository_covers_every_registry_entry(self):
        text = (docs.ROOT / "README.md").read_text(encoding="utf-8")
        linked = [name for name, _ in LINK.findall(generated(text).split("### 未注册")[0])]
        self.assertEqual(sorted(linked), sorted(path.stem for path in docs.ROOT.glob("index/*.toml")))
        self.assertEqual(text.count("pionc add <package-name> --registry"), 1)


if __name__ == "__main__":
    unittest.main()
