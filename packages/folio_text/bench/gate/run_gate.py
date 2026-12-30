#!/usr/bin/env python3
"""The `pdftext` replacement gate on real PDFs (zero dependencies).

    python3 run_gate.py --folio <cmd> --pdftext <cmd> [--rounds N] [--expected FILE] [--json out] PDF...

Both commands run `bench/gate/native` built against `folio_text` and against `pdftext` (only the import differs); a
command may carry arguments, e.g. `node pion_wasm_rt.mjs gate.wasm` for the wasm32 builds. For every file each side
runs once in a fresh process with N rounds: round 0 is the cold first press of the process (open, first page, first
word), later rounds are warm. Latency is `open + page(0) + first_word(0)`.

Every output is checked before it is compared: stdout has `pages\\tN` (or `open_failed`), then for each of the first
min(N, 8) pages exactly the 16 grid presses (unique `page, u, v`) and one `glyphs` line; stderr has exactly one `open`
timing per round and one `page` and `first_word` timing per page and round. A missing, duplicate or malformed line,
a crash or a timeout is a failure. The two sides' outputs are then compared; a file whose outputs differ must be listed
in `--expected` (default `expected_differences.txt`, by the first 16 hex digits of its SHA-256) with the kind of
difference it shows (one or both sides cannot open it, or folio_text shows more, fewer or as many glyphs); a listed file
with another kind, or that no longer differs, fails. A file neither side opens is never a match. Presses are compared by
`(page, u, v)`. Exit status 1 on any failure, 0 otherwise; the numbers are printed either way.
"""
import argparse
import collections
import hashlib
import json
import os
import shlex
import statistics
import subprocess
import sys

GRID = [((gx + 0.5) / 4.0, (gy + 0.5) / 4.0) for gy in range(4) for gx in range(4)]
MAX_PAGES = 8


def pyfloat(s):
    return float(s)


def run(cmd, path, rounds, timeout):
    try:
        p = subprocess.run(shlex.split(cmd) + [path, str(rounds)], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                           timeout=timeout)
    except subprocess.TimeoutExpired:
        return None, None, "timeout"
    if p.returncode != 0:
        return None, None, "exit%d" % p.returncode
    return p.stdout.decode("utf-8", "replace").splitlines(), p.stderr.decode("utf-8", "replace").splitlines(), "ok"


def validate(out, err, rounds):
    """Checks one side's output. Returns (problems, timings {(stage, page, round): ns})."""
    problems = []
    if not out:
        return ["empty stdout"], {}
    pages = None
    if out[0] == "open_failed":
        pages = 0
        rest = out[1:]
    elif out[0].startswith("pages\t") and out[0][6:].isdigit():
        pages = int(out[0][6:])
        rest = out[1:]
    else:
        return ["first line is neither pages nor open_failed: %r" % out[0]], {}
    shown = min(pages, MAX_PAGES)
    grid = collections.Counter()
    glyph_lines = collections.Counter()
    for line in rest:
        f = line.split("\t")
        if f[0] == "glyphs" and len(f) == 3 and f[1].isdigit() and f[2].isdigit():
            glyph_lines[int(f[1])] += 1
        elif len(f) == 6 and f[0].isdigit():
            try:
                key = (int(f[0]), pyfloat(f[1]), pyfloat(f[2]))
            except ValueError:
                problems.append("malformed press %r" % line)
                continue
            grid[key] += 1
        else:
            problems.append("malformed line %r" % line)
    want = {(p, u, v) for p in range(shown) for (u, v) in GRID}
    for key in sorted(want - set(grid)):
        problems.append("missing press %s" % (key,))
    for key, n in sorted(grid.items()):
        if key not in want:
            problems.append("unexpected press %s" % (key,))
        elif n > 1:
            problems.append("press %s printed %d times" % (key, n))
    for p in range(shown):
        if glyph_lines[p] != 1:
            problems.append("page %d has %d glyphs lines" % (p, glyph_lines[p]))
    for p in glyph_lines:
        if p >= shown:
            problems.append("glyphs line for page %d beyond the %d shown" % (p, shown))
    times = collections.Counter()
    values = {}
    for line in err:
        f = line.split("\t")
        if len(f) == 5 and f[0] == "time" and f[3].isdigit() and f[4].isdigit():
            key = (f[1], f[2], int(f[3]))
            times[key] += 1
            values[key] = int(f[4])
    want_t = {("open", "-", r) for r in range(rounds)}
    want_t |= {(stage, str(p), r) for r in range(rounds) for p in range(shown) for stage in ("page", "first_word")}
    for key in sorted(want_t - set(times)):
        problems.append("missing timing %s" % (key,))
    for key, n in sorted(times.items()):
        if key not in want_t:
            problems.append("unexpected timing %s" % (key,))
        elif n > 1:
            problems.append("timing %s printed %d times" % (key, n))
    return problems, values


def first_press(values, rnd):
    if ("page", "0", rnd) not in values:
        return None
    return values[("open", "-", rnd)] + values[("page", "0", rnd)] + values[("first_word", "0", rnd)]


def pct(a, q):
    a = sorted(a)
    return a[min(len(a) - 1, int(q * len(a)))] if a else None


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


def presses(out):
    """{(page, u, v): (word, rects)} of a validated output."""
    got = {}
    for line in out:
        f = line.split("\t")
        if len(f) == 6 and f[0].isdigit():
            got[(int(f[0]), float(f[1]), float(f[2]))] = (f[4], f[5])
    return got


def kind_of(f, p, glyphs_f, glyphs_p):
    """The observed kind of a difference: one side could not open the file, or folio_text shows more, fewer or the
    same number of glyphs as pdftext."""
    if f[0] == "open_failed" and p[0] == "open_failed":
        return "both_open_failed"
    if f[0] == "open_failed" and p[0] != "open_failed":
        return "folio_open_failed"
    if p[0] == "open_failed" and f[0] != "open_failed":
        return "pdftext_open_failed"
    if glyphs_f > glyphs_p:
        return "more_glyphs"
    if glyphs_f < glyphs_p:
        return "fewer_glyphs"
    return "same_glyphs"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--folio", required=True)
    ap.add_argument("--pdftext", required=True)
    ap.add_argument("--rounds", type=int, default=5)
    ap.add_argument("--timeout", type=float, default=120)
    ap.add_argument("--expected", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "expected_differences.txt"))
    ap.add_argument("--json")
    ap.add_argument("pdfs", nargs="+")
    a = ap.parse_args()
    expected = load_expected(a.expected)
    files = []
    problems = []
    agg = collections.Counter()
    cold = {"folio": [], "pdftext": []}
    warm = {"folio": [], "pdftext": []}
    for path in a.pdfs:
        sha = hashlib.sha256(open(path, "rb").read()).hexdigest()[:16]
        rec = {"file": os.path.basename(path), "sha256_16": sha}
        outs = {}
        ok = True
        for side, cmd in (("folio", a.folio), ("pdftext", a.pdftext)):
            out, err, status = run(cmd, path, a.rounds, a.timeout)
            rec[side] = status
            if status != "ok":
                problems.append("%s: %s %s" % (rec["file"], side, status))
                ok = False
                continue
            bad, values = validate(out, err, a.rounds)
            if bad:
                problems.extend("%s: %s: %s" % (rec["file"], side, b) for b in bad)
                ok = False
                continue
            outs[side] = out
            c = first_press(values, 0)
            w = [x for x in (first_press(values, r) for r in range(1, a.rounds)) if x is not None]
            rec[side + "_cold_ns"] = c
            rec[side + "_warm_ns"] = statistics.median(w) if w else None
        if ok:
            f, p = outs["folio"], outs["pdftext"]
            pf, pp = presses(f), presses(p)
            keys = sorted(set(pf) | set(pp))
            # Paired by (page, u, v): a press only one side made counts as a miss.
            rec["presses"] = len(keys)
            rec["same_word_and_rects"] = sum(1 for k in keys if k in pf and k in pp and pf[k] == pp[k])
            rec["same_word"] = sum(1 for k in keys if k in pf and k in pp and pf[k][0] == pp[k][0])
            rec["identical"] = f == p
            rec["glyphs_folio"] = sum(int(l.split("\t")[2]) for l in f if l.startswith("glyphs\t"))
            rec["glyphs_pdftext"] = sum(int(l.split("\t")[2]) for l in p if l.startswith("glyphs\t"))
            if f == ["open_failed"] and p == ["open_failed"]:
                # Not a match: neither side read anything. Allowed only for a listed file (encryption).
                rec["identical"] = False
            if not rec["identical"]:
                rec["kind"] = kind_of(f, p, rec["glyphs_folio"], rec["glyphs_pdftext"])
                if sha not in expected:
                    problems.append("%s (%s): unexpected selection difference (%s)" % (rec["file"], sha, rec["kind"]))
                elif expected[sha] != rec["kind"]:
                    problems.append("%s (%s): listed as %s but now %s" % (rec["file"], sha, expected[sha], rec["kind"]))
            elif sha in expected:
                problems.append("%s (%s): listed in %s but identical (stale)" % (rec["file"], sha, a.expected))
            agg["files_compared"] += 1
            agg["identical"] += rec["identical"]
            for k in ("presses", "same_word_and_rects", "same_word"):
                agg[k] += rec[k]
            for side in ("folio", "pdftext"):
                if rec.get(side + "_cold_ns") is not None:
                    cold[side].append(rec[side + "_cold_ns"])
                if rec.get(side + "_warm_ns") is not None:
                    warm[side].append(rec[side + "_warm_ns"])
        files.append(rec)
        print(rec["file"], rec.get("identical"), rec.get("folio_cold_ns"), rec.get("pdftext_cold_ns"), flush=True)
    summary = {"files": len(files), **agg, "problems": problems}
    for kind, d in (("cold", cold), ("warm", warm)):
        for side in d:
            summary["%s_%s_p50_ns" % (kind, side)] = pct(d[side], 0.5)
            summary["%s_%s_p95_ns" % (kind, side)] = pct(d[side], 0.95)
            summary["%s_%s_sum_ns" % (kind, side)] = sum(d[side])
    print(json.dumps(summary, indent=1))
    if a.json:
        json.dump({"summary": summary, "files": files}, open(a.json, "w"), indent=1)
    if problems:
        for p in problems:
            print("FAIL " + p, file=sys.stderr)
        sys.exit(1)


main()
