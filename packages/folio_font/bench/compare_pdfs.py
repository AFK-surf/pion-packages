#!/usr/bin/env python3
"""Compares the `pdf` output of the oracle and of folio-hint-dump, byte for byte (zero dependencies).

    compare_pdfs.py <jobs> <oracle> <folio-hint-dump> <pdf>...

Exits with status 1 on any difference that `pdf_expected.txt` does not list, and on a listed one that is gone.
"""
import concurrent.futures
import os
import subprocess
import sys

TIMEOUT = 120


def run(command, pdf):
    try:
        done = subprocess.run([command, "pdf", pdf], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=TIMEOUT, check=False)
    except subprocess.TimeoutExpired:
        return None, "timeout"
    return (done.stdout, None) if done.returncode == 0 else (done.stdout, "exit status %d" % done.returncode)


def compare(oracle, folio, pdf):
    (want, want_error), (got, got_error) = run(oracle, pdf), run(folio, pdf)
    if want_error:
        return "oracle: " + want_error, 0
    if got_error:
        return "folio: " + got_error, 0
    lines = want.count(b"\n")
    if want == got:
        return None, lines
    a, b = want.splitlines(), got.splitlines()
    at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
    show = lambda rows: rows[at][:100].decode("utf-8", "replace") if at < len(rows) else "(end)"
    return "line %d of %d: %s, oracle %s" % (at + 1, len(a), show(b), show(a)), lines


def main():
    jobs, oracle, folio, pdfs = int(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4:]
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "pdf_expected.txt"), encoding="utf-8") as handle:
        expected = {line.split("\t")[0] for line in handle.read().splitlines() if line and not line.startswith("#")}
    with concurrent.futures.ThreadPoolExecutor(jobs) as pool:
        results = list(pool.map(lambda pdf: compare(oracle, folio, pdf), pdfs))
    failed = same = glyphs = 0
    for pdf, (difference, lines) in zip(pdfs, results):
        name = os.path.basename(pdf)
        if difference is None:
            same += 1
            glyphs += lines
        if (difference is None) == (name in expected):
            failed += 1
            print("  %s: %s" % (name, difference or "listed in pdf_expected.txt, but identical"))
    print("pdfs: %d identical of %d (%d glyphs), %d listed as different, %d not as expected" % (
        same, len(pdfs), glyphs, len(expected), failed))
    return 1 if failed else 0


sys.exit(main())
