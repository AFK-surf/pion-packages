#!/usr/bin/env python3
"""Verdict for the red-stage gate (zero dependencies, Python 3.8+).

`scripts/check_folio_red.sh` runs `pionc test --json` on every `packages/*/red`
and saves each report as `<out_dir>/<package>.test.json`. This module reads
those reports and the checked-in list of red test IDs and decides:

  * every red package compiled and ran at least one test;
  * every test has `"ok": false` (a missing or non-boolean `ok` is an error,
    `"ok": true` means the test must graduate into its package);
  * the IDs that ran are exactly the IDs in `scripts/folio_red_expected.txt`
    (one `<package> <test name>` per line), so a renamed, removed or added red
    test is caught;
  * with no red package and an empty list there is nothing to check: exit 0.

    python3 scripts/folio_red_verdict.py <out_dir> [expected_list]
"""
import json
import os
import sys

DEFAULT_EXPECTED = os.path.join(os.path.dirname(os.path.abspath(__file__)), "folio_red_expected.txt")


def parse_expected(text):
    """Returns (ids, errors); an ID is a (package, test name) pair."""
    ids, errors = [], []
    for number, raw in enumerate(text.splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 1)
        if len(parts) != 2:
            errors.append("expected list line %d: want `<package> <test name>`" % number)
        elif tuple(parts) in ids:
            errors.append("expected list line %d: duplicate %s %s" % (number, parts[0], parts[1]))
        else:
            ids.append(tuple(parts))
    return ids, errors


def verdict(reports, expected):
    """Judges the reports.

    reports:  {package: parsed `pionc test --json` report, or None when the output was not JSON}
    expected: list of (package, test name)
    Returns (ok, lines); the last line is the summary.
    """
    errors = []
    seen = []
    failed = 0
    for package in sorted(reports):
        report = reports[package]
        if not isinstance(report, dict):
            errors.append("%s: pionc test did not print a JSON report" % package)
            continue
        cases = report.get("tests")
        if not isinstance(cases, list) or not cases:
            errors.append("%s: no tests ran (the red package did not compile or is empty)" % package)
            continue
        if report.get("total") != len(cases):
            errors.append("%s: report total %r does not match its %d tests" % (package, report.get("total"), len(cases)))
        package_failed = 0
        for case in cases:
            name = case.get("name") if isinstance(case, dict) else None
            if not isinstance(name, str) or not name:
                errors.append("%s: a test has no name" % package)
                continue
            if (package, name) in seen:
                errors.append("%s: test ran twice: %s" % (package, name))
                continue
            seen.append((package, name))
            if case.get("pkg") != package + "_red":
                errors.append("%s: test %s belongs to package %r, want %s_red" % (package, name, case.get("pkg"), package))
            ok = case.get("ok")
            if ok is False:
                package_failed += 1
            elif ok is True:
                errors.append("%s: red test passes, move it into the package: %s" % (package, name))
            else:
                errors.append("%s: test has no boolean `ok`: %s" % (package, name))
        if report.get("failed") != package_failed:
            errors.append("%s: report failed %r does not match %d failing tests" % (package, report.get("failed"), package_failed))
        failed += package_failed
    for package, name in expected:
        if (package, name) not in seen:
            errors.append("%s: expected red test did not run (renamed or removed?): %s" % (package, name))
    for package, name in seen:
        if (package, name) not in expected:
            errors.append("%s: red test is not in the expected list (added or renamed?): %s" % (package, name))
    lines = ["FAIL %s" % e for e in errors]
    if not reports and not expected:
        lines.append("red packages=0 tests=0 failed=0: no red packages left, nothing to check")
        return True, lines
    lines.append("red packages=%d tests=%d failed=%d expected=%d" % (len(reports), len(seen), failed, len(expected)))
    return not errors, lines


def load_reports(out_dir):
    reports = {}
    for entry in sorted(os.listdir(out_dir)):
        if not entry.endswith(".test.json"):
            continue
        try:
            with open(os.path.join(out_dir, entry), encoding="utf-8") as handle:
                report = json.load(handle)
        except ValueError:
            report = None
        reports[entry[: -len(".test.json")]] = report
    return reports


def main(argv):
    if len(argv) not in (2, 3):
        print(__doc__)
        return 2
    path = argv[2] if len(argv) == 3 else DEFAULT_EXPECTED
    with open(path, encoding="utf-8") as handle:
        expected, list_errors = parse_expected(handle.read())
    ok, lines = verdict(load_reports(argv[1]), expected)
    for line in ["FAIL %s" % e for e in list_errors] + lines:
        print(line)
    return 0 if ok and not list_errors else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
