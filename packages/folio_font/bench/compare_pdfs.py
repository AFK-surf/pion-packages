#!/usr/bin/env python3
"""Compares the `pdf` output of the oracle and of folio-hint-dump, byte for byte (zero dependencies).

    compare_pdfs.py <jobs> <oracle> <folio-hint-dump> <pdf-dir>

The directory must hold exactly the PDFs of corpus.py. Exits with status 1 when a program fails or takes too long on any
PDF, on any difference that `pdf_expected.txt` does not list, and when a listed PDF gives anything but the two outputs
listed for it.
"""
import concurrent.futures
import hashlib
import os
import subprocess
import sys

import corpus

TIMEOUT = 120


def read_expected(path, names):
    """`{pdf: (oracle output, folio output)}`, as `summary` puts them."""
    expected = {}
    with open(path, encoding="utf-8") as handle:
        for line in handle.read().splitlines():
            if not line or line.startswith("#"):
                continue
            fields = line.split("\t")
            if len(fields) != 4 or not all(fields):
                raise SystemExit("%s: malformed line: %s" % (path, line))
            name, oracle, folio, _ = fields
            if name in expected or name not in names or oracle == folio:
                raise SystemExit("%s: listed twice, not in the corpus, or not a difference: %s" % (path, name))
            expected[name] = (oracle, folio)
    return expected


def summary(output):
    """`nothing`, a single line as it is, anything else as its number of lines and SHA-256."""
    if not output:
        return "nothing"
    lines = output.splitlines()
    if len(lines) == 1 and len(output) < 60 and output.endswith(b"\n"):
        return output[:-1].decode("utf-8", "replace")
    return "%d lines %s" % (len(lines), hashlib.sha256(output).hexdigest())


def run(command, pdf):
    try:
        done = subprocess.run([command, "pdf", pdf], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=TIMEOUT, check=False)
    except subprocess.TimeoutExpired:
        return None, "timeout"
    return (done.stdout, None) if done.returncode == 0 else (None, "exit status %d" % done.returncode)


def compare(oracle, folio, pdf, listed):
    """What is wrong, if anything, and the number of identical glyphs (`None` for a listed difference)."""
    (want, want_error), (got, got_error) = run(oracle, pdf), run(folio, pdf)
    if want_error or got_error:
        return "; ".join("%s: %s" % item for item in (("oracle", want_error), ("folio", got_error)) if item[1]), 0
    if listed:
        outputs = (summary(want), summary(got))
        return None if outputs == listed else "listed as oracle %s, folio %s, but oracle %s, folio %s" % (listed + outputs), None
    if want == got:
        return None, want.count(b"\n")
    a, b = want.splitlines(), got.splitlines()
    at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
    show = lambda rows: rows[at][:100].decode("utf-8", "replace") if at < len(rows) else "(end)"
    return "line %d of %d: %s, oracle %s (oracle %s, folio %s)" % (at + 1, len(a), show(b), show(a), summary(want), summary(got)), 0


def compare_all(jobs, oracle, folio, root, want, expected_path):
    names = corpus.members(root, ".pdf")
    corpus.check(root, names, want, "pdfs")
    expected = read_expected(expected_path, names)
    with concurrent.futures.ThreadPoolExecutor(jobs) as pool:
        results = list(pool.map(lambda name: compare(oracle, folio, os.path.join(root, name), expected.get(name)), names))
    failed = same = glyphs = 0
    for name, (problem, lines) in zip(names, results):
        if problem:
            failed += 1
            print("  %s: %s" % (name, problem))
        elif lines is not None:
            same += 1
            glyphs += lines
    print("pdfs: %d identical of %d (%d glyphs), %d listed as different, %d not as expected" % (
        same, len(names), glyphs, len(expected), failed))
    if not glyphs:
        print("no glyphs compared")
    return 1 if failed or not glyphs else 0


def main():
    jobs, oracle, folio, root = sys.argv[1:]
    here = os.path.dirname(os.path.abspath(__file__))
    return compare_all(int(jobs), oracle, folio, root, corpus.CORPORA["pdfs"], os.path.join(here, "pdf_expected.txt"))


if __name__ == "__main__":
    sys.exit(main())
