#!/usr/bin/env python3
"""Fixture size budget for `packages/<name>/` (zero dependencies, Python 3.8+).

A fixture is any tracked file under `packages/<name>/` that is not program or
prose text (see SOURCE_SUFFIXES): PDFs, fonts, images, archives, vector files,
JSON/TSV/TXT test data and so on. Two limits apply to every package:

  * per file:    FILE_CAP bytes
  * per package: PACKAGE_CAP bytes, summed over its fixtures

`OVERRIDES` tightens the limits for a package prefix. Files and packages that
were already over a limit when the budget was introduced are listed in
`GRANDFATHERED_*` with their size at that time: they may shrink but not grow,
and nothing may be added to those lists without review.

    python3 scripts/check_fixture_budget.py            # check, exit 1 on a violation
    python3 scripts/check_fixture_budget.py --report   # also print per-package totals

Large corpora do not belong in git: see packages/folio/bench/corpus/README.md.
"""
import collections
import os
import subprocess
import sys

KIB = 1024
FILE_CAP = 256 * KIB
PACKAGE_CAP = 1024 * KIB

# (package name prefix, per-file cap, per-package cap); the first match wins.
OVERRIDES = [
    ("folio", 64 * KIB, 1024 * KIB),
]

SOURCE_SUFFIXES = {
    ".pion", ".toml", ".md", ".py", ".sh", ".rs", ".go", ".mjs", ".js", ".ts", ".c", ".h",
    ".lean", ".lock", ".sum", ".mod", ".yml", ".yaml", ".rb", ".java", ".zig", ".swift",
}
SOURCE_NAMES = {"LICENSE", "NOTICE", "Makefile", ".gitignore", ".gitattributes"}

# Sizes in bytes when the budget was introduced (origin/main bce4481).
GRANDFATHERED_FILES = {
    "packages/css_color/audit/diff/wpt/vectors.tsv": 1318194,
    "packages/url/audit/data/IdnaTestV2.txt": 775810,
    "packages/cookie/audit/psl/public_suffix_list.dat": 342921,
    "packages/unicode_segment/audit/ucd/17.0.0/UnicodeData.txt.gz": 304629,
    "packages/unicode_segment/audit/ucd/16.0.0/UnicodeData.txt.gz": 301475,
    "packages/unicode_linebreak/audit/ucd/UnicodeData.txt.gz": 301475,
    "packages/idna/audit/ucd/UnicodeData.txt.gz": 301475,
    "packages/css_color/audit/diff/chrome/wpt.txt": 281690,
}
GRANDFATHERED_PACKAGES = {
    "css_color": 2020112,
    "unicode_segment": 1265518,
    "url": 1078417,
    "idna": 1135230,
}


def tracked_files(root):
    listing = subprocess.run(["git", "-C", root, "ls-files", "-z", "--", "packages"],
                             check=True, stdout=subprocess.PIPE).stdout
    return [name for name in listing.decode("utf-8", "surrogateescape").split("\0") if name]


def is_fixture(path):
    base = os.path.basename(path)
    return base not in SOURCE_NAMES and os.path.splitext(base)[1].lower() not in SOURCE_SUFFIXES


def limits(package):
    for prefix, file_cap, package_cap in OVERRIDES:
        if package == prefix or package.startswith(prefix + "_"):
            return file_cap, package_cap
    return FILE_CAP, PACKAGE_CAP


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    report = "--report" in sys.argv[1:]
    totals = collections.Counter()
    counts = collections.Counter()
    problems = []
    for path in tracked_files(root):
        parts = path.split("/")
        if len(parts) < 3 or not is_fixture(path):
            continue
        full = os.path.join(root, path)
        if not os.path.isfile(full) or os.path.islink(full):
            continue
        size = os.path.getsize(full)
        package = parts[1]
        totals[package] += size
        counts[package] += 1
        file_cap = GRANDFATHERED_FILES.get(path, limits(package)[0])
        if size > file_cap:
            problems.append(f"{path}: {size} bytes > per-file cap {file_cap}")
    for package, total in sorted(totals.items()):
        package_cap = GRANDFATHERED_PACKAGES.get(package, limits(package)[1])
        if total > package_cap:
            problems.append(f"packages/{package}: {total} bytes of fixtures > per-package cap {package_cap}")
    if report:
        for package, total in sorted(totals.items(), key=lambda item: -item[1]):
            print(f"{total:>9}  {counts[package]:>4} files  packages/{package}")
    for problem in problems:
        print(f"fixture budget: {problem}", file=sys.stderr)
    print(f"fixture budget: {sum(counts.values())} fixtures, {sum(totals.values())} bytes in "
          f"{len(totals)} packages, {len(problems)} violation(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
