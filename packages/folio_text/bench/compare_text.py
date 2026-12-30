#!/usr/bin/env python3
"""Text-event parity of folio_text with hayro 0.9.0 (zero dependencies).

    python3 compare_text.py --oracle <hayro-text-oracle> --folio <folio-text-dump> [--json out.json] PDF...

Runs both dumps on every file (one line per glyph of every `draw_glyph_run` call: page, run, draw mode, code,
Unicode scalars, glyph transform and CTM as f64 bits) and compares them line by line. A file is `identical` only
when both outputs match byte for byte. For the others the first differing glyph and per-column mismatch counts
(over glyphs paired by position) are reported; nothing is skipped or filtered.

Every output line must be well formed (7 tab-separated fields with the run's page and run numbers in order, or the
single line `open_failed`). Exit status 1 when a line is malformed, a dump crashes or times out, or a file differs
without being listed in `--expected` (default `parity_expected.txt`) with the kind of difference it shows; also when
a listed file no longer differs (the list is stale). 0 otherwise.
"""
import argparse
import collections
import hashlib
import json
import os
import shlex
import subprocess
import sys

COLS = ("page", "run", "mode", "code", "unicode", "transform", "ctm")


def run(cmd, timeout):
    try:
        p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)
    except subprocess.TimeoutExpired:
        return None, "timeout"
    if p.returncode < 0:
        return None, "signal%d" % -p.returncode
    if p.returncode != 0:
        return None, "exit%d" % p.returncode
    return p.stdout.decode("utf-8", "replace"), "ok"


def load_expected(path):
    out = {}
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            sha, kind = line.split()[:2]
            if sha in out:
                raise SystemExit("duplicate expected entry " + sha)
            out[sha] = kind
    return out


def is_glyph(line):
    return line.count("\t") == 6


def malformed(lines):
    """The first problem with the structure of a dump, or None. A dump is the single line `open_failed`, or `open\tok`
    followed, for pages 0, 1, ... in order, by the page's glyph lines (7 fields, the page number, run numbers
    non-decreasing) and `page\tN\t<status>`. The status must be `ok`: a page that stopped early is a failure."""
    if lines == ["open_failed"]:
        return None
    if not lines or lines[0] != "open\tok":
        return "missing open status: %r" % (lines[0] if lines else "<empty>")
    page = 0
    last_run = -1
    for line in lines[1:]:
        f = line.split("\t")
        if len(f) == 3 and f[0] == "page":
            if f[1] != str(page):
                return "page status out of order: %r" % line
            if f[2] != "ok":
                return "page %d did not complete: %s" % (page, f[2])
            page += 1
            last_run = -1
            continue
        if len(f) != 7 or f[0] != str(page) or not f[1].isdigit() or f[2] not in ("fill", "stroke", "invisible", "fill_and_stroke"):
            return "malformed or out-of-page glyph line: %r" % line
        if int(f[1]) < last_run:
            return "run numbers go back: %r" % line
        last_run = int(f[1])
    if lines[-1].split("\t")[0] != "page":
        return "glyphs after the last page status"
    return None


def kind_of(rec, ref_lines, got_lines):
    if got_lines == ["open_failed"] and ref_lines != ["open_failed"]:
        return "folio_open_failed"
    return "different"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--oracle", required=True)
    ap.add_argument("--folio", required=True)
    ap.add_argument("--timeout", type=float, default=60)
    ap.add_argument("--json")
    ap.add_argument("--expected", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "parity_expected.txt"))
    ap.add_argument("pdfs", nargs="+")
    a = ap.parse_args()
    totals = collections.Counter()
    col_counts = collections.Counter()
    glyphs = collections.Counter()
    files = []
    for path in a.pdfs:
        sha = hashlib.sha256(open(path, "rb").read()).hexdigest()[:16]
        ref, rs = run(shlex.split(a.oracle) + [path], a.timeout)
        got, fs = run(shlex.split(a.folio) + [path], a.timeout)
        rec = {"file": os.path.basename(path), "sha256_16": sha, "oracle": rs, "folio": fs}
        if rs != "ok" or fs != "ok":
            rec["verdict"] = "oracle_" + rs if rs != "ok" else "folio_" + fs
        else:
            rl = ref.splitlines()
            gl = got.splitlines()
            for side, lines in (("oracle", rl), ("folio", gl)):
                bad = malformed(lines)
                if bad is not None:
                    rec["malformed_" + side] = bad
            glyphs["oracle"] += sum(1 for l in rl if is_glyph(l))
            glyphs["folio"] += sum(1 for l in gl if is_glyph(l))
            if rl == ["open_failed"] and gl == ["open_failed"]:
                rec["verdict"] = "both_open_failed"
            elif rl == gl:
                rec["verdict"] = "identical"
                glyphs["identical"] += sum(1 for l in rl if is_glyph(l))
            else:
                rec["verdict"] = "different"
                rec["oracle_glyphs"] = len(rl)
                rec["folio_glyphs"] = len(gl)
                cc = collections.Counter()
                first = None
                for i in range(min(len(rl), len(gl))):
                    r = rl[i].split("\t")
                    g = gl[i].split("\t")
                    if r != g:
                        for c, (x, y) in enumerate(zip(r, g)):
                            if x != y:
                                cc[COLS[c] if c < len(COLS) else str(c)] += 1
                        if first is None:
                            first = {"line": i, "oracle": rl[i], "folio": gl[i]}
                    elif is_glyph(rl[i]):
                        glyphs["identical"] += 1
                if first is None:
                    first = {"line": min(len(rl), len(gl)), "oracle": rl[len(gl)] if len(rl) > len(gl) else None,
                             "folio": gl[len(rl)] if len(gl) > len(rl) else None}
                rec["first_difference"] = first
                rec["column_mismatches"] = dict(cc)
                rec["kind"] = kind_of(rec, rl, gl)
                col_counts.update(cc)
        totals[rec["verdict"]] += 1
        files.append(rec)
        print("%-12s %s" % (rec["verdict"], path), flush=True)
    expected = load_expected(a.expected)
    problems = []
    seen = set()
    for rec in files:
        sha = rec["sha256_16"]
        seen.add(sha)
        for side in ("oracle", "folio"):
            if "malformed_" + side in rec:
                problems.append("%s: malformed %s line: %r" % (rec["file"], side, rec["malformed_" + side]))
        if rec["verdict"] == "identical":
            if sha in expected:
                problems.append("%s: listed as %s but now identical (stale entry %s)" % (rec["file"], expected[sha], sha))
        elif rec["verdict"] == "both_open_failed":
            # Not a match: neither side read anything. Allowed only for a listed file (passwords).
            if expected.get(sha) != "both_open_failed":
                problems.append("%s (%s): both_open_failed" % (rec["file"], sha))
        elif rec["verdict"] != "different":
            problems.append("%s: %s" % (rec["file"], rec["verdict"]))
        elif expected.get(sha) != rec.get("kind"):
            problems.append("%s (%s): unexpected difference of kind %s" % (rec["file"], sha, rec.get("kind")))
    summary = {"files": len(files), "verdicts": dict(totals), "glyphs": dict(glyphs), "column_mismatches": dict(col_counts),
               "expected_different": sorted(sha for sha in expected if sha in seen), "problems": problems}
    print(json.dumps(summary, indent=1))
    if a.json:
        json.dump({"summary": summary, "files": files}, open(a.json, "w"), indent=1)
    if problems:
        for p in problems:
            print("FAIL " + p, file=sys.stderr)
        sys.exit(1)


main()
