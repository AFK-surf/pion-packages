#!/usr/bin/env python3
"""Regression tests for scripts/folio_red_verdict.py and scripts/check_folio_deps.py.

    python3 scripts/test_folio_checks.py
"""
import os
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True  # keep the worktree clean
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import check_folio_deps  # noqa: E402
import folio_red_verdict  # noqa: E402


def report(package, cases):
    tests = [dict({"pkg": package + "_red", "name": name}, **({} if ok is None else {"ok": ok})) for name, ok in cases]
    failed = sum(1 for _, ok in cases if ok is False)
    return {"ok": False, "total": len(tests), "passed": len(tests) - failed, "failed": failed, "tests": tests}


class RedVerdict(unittest.TestCase):
    def judge(self, reports, expected):
        ok, lines = folio_red_verdict.verdict(reports, expected)
        return ok, "\n".join(lines)

    def test_all_red_tests_fail(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("a", False), ("b", False)])}, [("ccitt", "a"), ("ccitt", "b")])
        self.assertTrue(ok)
        self.assertEqual(text, "red packages=1 tests=2 failed=2 expected=2")

    def test_passing_red_test_is_rejected(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("a", True)])}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("red test passes", text)

    def test_missing_ok_is_an_error_not_a_failure(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("a", None)])}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("no boolean `ok`", text)
        self.assertIn("failed=0", text)

    def test_non_boolean_ok_is_an_error(self):
        broken = report("ccitt", [("a", False)])
        broken["tests"][0]["ok"] = "false"
        broken["failed"] = 0
        ok, text = self.judge({"ccitt": broken}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("no boolean `ok`", text)

    def test_renamed_test_is_id_drift(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("renamed", False)])}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("expected red test did not run", text)
        self.assertIn("not in the expected list", text)

    def test_removed_test_is_id_drift(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("a", False)])}, [("ccitt", "a"), ("ccitt", "b")])
        self.assertFalse(ok)
        self.assertIn("expected red test did not run (renamed or removed?): b", text)

    def test_added_test_is_id_drift(self):
        ok, text = self.judge({"ccitt": report("ccitt", [("a", False), ("b", False)])}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("not in the expected list (added or renamed?): b", text)

    def test_removed_package_with_listed_tests_is_id_drift(self):
        ok, text = self.judge({}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("expected red test did not run", text)

    def test_zero_packages_and_empty_list_pass(self):
        ok, text = self.judge({}, [])
        self.assertTrue(ok)
        self.assertIn("no red packages left", text)

    def test_package_that_did_not_compile(self):
        ok, text = self.judge({"ccitt": {"ok": False, "diagnostics": [{"code": "E_TYPE_MISMATCH"}]}}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("no tests ran", text)

    def test_output_that_is_not_json(self):
        ok, text = self.judge({"ccitt": None}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("did not print a JSON report", text)

    def test_wrong_package_and_count_mismatch(self):
        wrong = report("ccitt", [("a", False)])
        wrong["tests"][0]["pkg"] = "ccitt"
        wrong["total"] = 2
        ok, text = self.judge({"ccitt": wrong}, [("ccitt", "a")])
        self.assertFalse(ok)
        self.assertIn("want ccitt_red", text)
        self.assertIn("does not match its 1 tests", text)

    def test_expected_list_parsing(self):
        ids, errors = folio_red_verdict.parse_expected("# comment\n\nccitt g4 row\nccitt g4 row\nbroken\n")
        self.assertEqual(ids, [("ccitt", "g4 row")])
        self.assertEqual(len(errors), 2)

    def test_checked_in_list_is_well_formed(self):
        with open(folio_red_verdict.DEFAULT_EXPECTED, encoding="utf-8") as handle:
            ids, errors = folio_red_verdict.parse_expected(handle.read())
        self.assertEqual(errors, [])
        self.assertEqual(len(ids), len(set(ids)))


FAKE_PIONC = """#!/usr/bin/env python3
# Stands in for `pionc test --json <packages/NAME/red>`: every listed red test fails, except in the package named
# by FAKE_PIONC_BROKEN, which prints compile diagnostics and no tests, as pionc does for a red package that does
# not compile.
import json, os, sys
name = os.path.basename(os.path.dirname(sys.argv[-1]))
if name == os.environ.get("FAKE_PIONC_BROKEN"):
    print(json.dumps({"ok": False, "diagnostics": [{"code": "E_TYPE_MISMATCH"}]}))
    sys.exit(1)
tests = []
for line in open(os.environ["FAKE_PIONC_LIST"], encoding="utf-8"):
    parts = line.strip().split(None, 1)
    if len(parts) == 2 and parts[0] == name:
        tests.append({"pkg": name + "_red", "name": parts[1], "ok": False})
print(json.dumps({"ok": False, "total": len(tests), "passed": 0, "failed": len(tests), "tests": tests}))
sys.exit(1)
"""


class RedScript(unittest.TestCase):
    """Runs scripts/check_folio_red.sh itself with a stand-in pionc and checks its exit status."""

    def run_script(self, broken=""):
        import subprocess

        scripts = os.path.dirname(os.path.abspath(__file__))
        tmp = tempfile.mkdtemp(prefix="folio-red-script-")
        self.addCleanup(lambda: __import__("shutil").rmtree(tmp))
        fake = os.path.join(tmp, "pionc")
        with open(fake, "w", encoding="utf-8") as handle:
            handle.write(FAKE_PIONC)
        os.chmod(fake, 0o755)
        env = dict(
            os.environ,
            PIONC=fake,
            FAKE_PIONC_BROKEN=broken,
            FAKE_PIONC_LIST=folio_red_verdict.DEFAULT_EXPECTED,
            TMPDIR=tmp,
            PYTHONDONTWRITEBYTECODE="1",
        )
        done = subprocess.run(
            ["sh", os.path.join(scripts, "check_folio_red.sh")], env=env, capture_output=True, text=True, check=False
        )
        return done.returncode, done.stdout

    def has_red_packages(self):
        packages = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "packages")
        return any(os.path.isfile(os.path.join(packages, n, "red", "pion.toml")) for n in os.listdir(packages))

    def test_script_exits_0_when_every_listed_test_fails(self):
        code, out = self.run_script()
        self.assertEqual(code, 0, out)
        self.assertNotIn("FAIL", out)

    def test_script_exits_1_when_a_red_package_does_not_compile(self):
        if not self.has_red_packages():
            self.skipTest("no red packages left")
        with open(folio_red_verdict.DEFAULT_EXPECTED, encoding="utf-8") as handle:
            ids, _ = folio_red_verdict.parse_expected(handle.read())
        broken = ids[0][0]
        code, out = self.run_script(broken=broken)
        self.assertEqual(code, 1, out)
        self.assertIn("FAIL %s: no tests ran" % broken, out)


def manifest(name, deps=None, dev=None):
    text = '[package]\nname = "%s"\nversion = "0.0.0"\n\n[dependencies]\n' % name
    text += "".join("%s = %s\n" % item for item in (deps or {}).items())
    if dev:
        text += "\n[dev-dependencies]\n" + "".join("%s = %s\n" % item for item in dev.items())
    return text


def path(name, prefix=".."):
    return '{ path = "%s/%s" }' % (prefix, name)


class DepsCheck(unittest.TestCase):
    def tree(self, overrides=None, extra=None):
        """Builds a repository with the allowed graph, then applies overrides {relative manifest path: text}."""
        root = tempfile.mkdtemp(prefix="folio-deps-")
        self.addCleanup(lambda: __import__("shutil").rmtree(root))
        files = {}
        for name in ("flate", "crypto", "opentype", "icc", "base64", "brotli"):
            files["packages/%s/pion.toml" % name] = manifest(name)
        for name, deps in check_folio_deps.ALLOWED.items():
            files["packages/%s/pion.toml" % name] = manifest(name, {d: path(d) for d in sorted(deps)})
            files["packages/%s/red/pion.toml" % name] = manifest(name + "_red", {name: '{ path = ".." }'})
        files.update(overrides or {})
        files.update(extra or {})
        for rel, text in files.items():
            full = os.path.join(root, rel)
            os.makedirs(os.path.dirname(full), exist_ok=True)
            with open(full, "w", encoding="utf-8") as handle:
                handle.write(text)
        return root

    def errors(self, **kwargs):
        return "\n".join(check_folio_deps.check(self.tree(**kwargs))[2])

    def test_allowed_graph_passes(self):
        scope, closures, errors = check_folio_deps.check(self.tree())
        self.assertEqual(errors, [])
        self.assertEqual(len(scope), 13)
        self.assertEqual(closures["folio_syntax"], ["crypto", "flate"])
        self.assertEqual(
            closures["folio_text"], ["crypto", "flate", "folio_font", "folio_interpret", "folio_syntax", "opentype"]
        )

    def test_git_dependency_on_invar_is_rejected(self):
        dep = '{ git = "https://github.com/AFK-surf/invar.git", subdir = "packages/pixels" }'
        text = self.errors(overrides={"packages/jpeg/pion.toml": manifest("jpeg", {"pixels": dep})})
        self.assertIn("packages/jpeg/pion.toml: [dependencies] pixels: depends on invar", text)

    def test_path_dependency_on_invar_in_red_is_rejected(self):
        deps = {"folio_text": '{ path = ".." }', "skia": '{ path = "../../../../invar/packages/skia" }'}
        text = self.errors(overrides={"packages/folio_text/red/pion.toml": manifest("folio_text_red", deps)})
        self.assertIn("packages/folio_text/red/pion.toml: [dependencies] skia: depends on invar", text)

    def test_git_dependency_from_another_repository_is_rejected(self):
        dep = '{ git = "https://example.com/other.git", tag = "v1" }'
        text = self.errors(extra={"packages/ccitt/wasm_smoke/pion.toml": manifest("ccitt_wasm_smoke", {"other": dep})})
        self.assertIn("must be a plain path dependency inside this repository", text)

    def test_path_outside_the_repository_is_rejected(self):
        text = self.errors(overrides={"packages/ccitt/pion.toml": manifest("ccitt", {"other": path("other", "../../..")})})
        self.assertIn("leaves this repository's packages/", text)

    def test_folio_syntax_must_not_depend_on_a_codec(self):
        deps = {"flate": path("flate"), "crypto": path("crypto"), "jpeg": path("jpeg")}
        text = self.errors(overrides={"packages/folio_syntax/pion.toml": manifest("folio_syntax", deps)})
        self.assertIn("packages/folio_syntax/pion.toml: [dependencies] jpeg is not allowed", text)
        self.assertIn("packages/folio_syntax: dependency closure contains jpeg", text)
        self.assertIn("packages/folio_text: dependency closure contains jpeg", text)

    def test_dev_dependency_outside_the_allow_list_is_rejected(self):
        deps = {"folio_syntax": path("folio_syntax"), "folio_interpret": path("folio_interpret")}
        text = self.errors(
            overrides={"packages/folio_text/pion.toml": manifest("folio_text", deps, {"sparse_strip": path("sparse_strip")})}
        )
        self.assertIn("packages/folio_text/pion.toml: [dev-dependencies] sparse_strip is not allowed", text)

    def test_codec_reached_through_a_generic_package_breaks_the_text_closure(self):
        text = self.errors(overrides={"packages/opentype/pion.toml": manifest("opentype", {"icc": path("icc")})})
        self.assertIn("packages/folio_text: dependency closure contains icc", text)
        self.assertIn("packages/folio_font: dependency closure contains icc", text)

    def test_invar_below_a_reached_generic_package_is_rejected(self):
        dep = '{ git = "https://github.com/AFK-surf/invar.git" }'
        text = self.errors(overrides={"packages/flate/pion.toml": manifest("flate", {"invar_math": dep})})
        self.assertIn("packages/flate/pion.toml: [dependencies] invar_math: depends on invar", text)

    def test_unlisted_folio_package_is_rejected(self):
        text = self.errors(extra={"packages/folio_wasm/pion.toml": manifest("folio_wasm")})
        self.assertIn("packages/folio_wasm: add the package to ALLOWED", text)

    def test_this_repository_passes(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        self.assertEqual(check_folio_deps.check(root)[2], [])


if __name__ == "__main__":
    unittest.main()
