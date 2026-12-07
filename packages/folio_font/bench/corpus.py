#!/usr/bin/env python3
"""The fixed inputs of run_hint_parity.sh: how many files, and which (zero dependencies).

    corpus.py fonts|pdfs <dir>

Exits with status 1 unless the directory holds exactly these files. The hash is the SHA-256 of one line per file, in the
order of the paths: `<SHA-256 of the contents>  <path inside the directory>`.
"""
import hashlib
import os
import sys

CORPORA = {
    # The standard fonts of hayro-font 0.5.0, the fonts of font-test-data 0.10.1 and those embedded in the PDFs below.
    "fonts": (384, "e9cccc93aa82146e54e94c680012b69f159c076a71a5355a73297f064e1d0c62"),
    # tests/pdfs of hayro 3f3825c3e50bb41ed6ec6c3f4b6007978bd13def.
    "pdfs": (421, "839acdc49397b98d2b4b5c9ca3282998f2a5fd36cbb0ebd5b3ebad16845ab792"),
}


def members(root, suffix=""):
    """The paths of all files with the suffix, relative to `root`, sorted."""
    found = []
    for directory, _, names in os.walk(root):
        found += [os.path.relpath(os.path.join(directory, name), root).replace(os.sep, "/")
                  for name in names if name.endswith(suffix)]
    return sorted(found)


def identity(root, names):
    total = hashlib.sha256()
    for name in names:
        with open(os.path.join(root, name), "rb") as handle:
            total.update(("%s  %s\n" % (hashlib.sha256(handle.read()).hexdigest(), name)).encode())
    return len(names), total.hexdigest()


def check(root, names, want, what):
    got = identity(root, names)
    if not names or got != want:
        raise SystemExit("%s: not the fixed corpus of %s: %d files, %s; expected %d, %s" % ((root, what) + got + want))


def main():
    what, root = sys.argv[1:]
    check(root, members(root, ".pdf" if what == "pdfs" else ""), CORPORA[what], what)
    return 0


if __name__ == "__main__":
    sys.exit(main())
