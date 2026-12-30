#!/usr/bin/env python3
"""Folio W1 vector-bucket head-to-head: Rust (product worker) vs Folio (Pion), wasm32 and native.

Runs on Linux (taskset, wait4) with node, the Rust oracle (`packages/folio/bench/rust-oracle/build.sh`) and
PION_WASM_RT. Environment: FOLIO_OUT (directory with folio-cli and folio-cli.wasm), FOLIO_ORACLE (oracle build
output), FOLIO_CORPUS_DIR (corpus cache of `corpus/fetch.py`), optional FOLIO_TREE, FOLIO_SCRATCH, CPU, ROUNDS,
WARMUP, REPEAT, PXS, ENGINES.

Each sample is one fresh process pinned to one core, running one (entry, page, px) scenario with
`--timing --repeat R`: iteration 0 is the cold render, iterations 1..R-1 steady state. The engine order is
rotated every round. Every run goes through the W0 validation path (`packages/folio/bench/expected.py`
`check_run`: exact page lines, statuses and the exact set of timing keys, no duplicates, exit status 0), and its
page line must equal the engine's golden line field by field (wasm32 golden for the Rust product wasm and both
Folio builds, native golden for the Rust native builds). The wasm runner of Folio must also report its compile /
instantiate / memory statistics for exactly this run. Any problem stops the script with status 1; the summary is
only written for a complete, valid sample set.

Phases: `render` is the worker call that renders and builds the response frame (17-byte header + pixels), `open`
parsing, `copy_in` handing the document to the worker. `copy` differs: for Rust it is the host copying the frame
out of the worker (out of linear memory in JavaScript for wasm), for Folio it is a proxy, a copy of the frame
inside the program (inside wasm for the wasm build), because folio-cli has no worker ABI yet. Folio's cold
end-to-end and frame times are therefore sums of its own phases with that proxy; a real host-side copy of the
first frame waits for the worker ABI slice. Cold end-to-end = compile + instantiate (wasm) + copy_in + open +
render + copy of iteration 0 (process start-up is not counted on either side).
"""
import json
import re
import os
import statistics
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
POSITIVE_INT = re.compile(r"[1-9][0-9]*\Z")
GNU_TIME = os.environ.get("GNU_TIME", "/usr/bin/time")
TREE = os.environ.get("FOLIO_TREE", os.path.normpath(os.path.join(HERE, "../../../..")))
sys.path.insert(0, os.path.join(TREE, "packages/folio/bench"))
import expected  # noqa: E402

SCEN = [("vector_paths", 0), ("path_rendering_16", 0), ("integration_coat_of_arms", 0),
        ("page_rotation_90", 0), ("cropbox_rotate_2page", 1)]


class BenchError(Exception):
    pass


def engines(out, oracle):
    """name -> (argv prefix, timing kind of expected.py, golden kind)."""
    return {
        "rust_wasm": (["node", TREE + "/packages/folio/bench/rust-oracle/run_wasm.mjs",
                       oracle + "/wasm/pdf-worker.wasm"], "wasm", "wasm"),
        "folio_wasm": (["node", HERE + "/folio_run.mjs", out + "/folio-cli.wasm"], "native", "wasm"),
        "rust_native_oz": ([oracle + "/bin/folio-rust-oracle"], "native", "native"),
        "rust_native_o3": ([oracle + "/bin/folio-rust-oracle-o3"], "native", "native"),
        "folio_native": ([out + "/folio-cli"], "native", "wasm"),
    }


def manifest():
    m = json.load(open(TREE + "/packages/folio/bench/corpus/manifest.json"))
    return {e["id"]: e for e in m["entries"]}


def gold(name):
    """(px, id, page) -> the engine line fields of the golden listing (file_sha .. status)."""
    d = {}
    for line in open(TREE + "/packages/folio/bench/goldens/" + name):
        f = line.rstrip("\n").split("\t")
        if not f[3].isdigit():
            continue  # a document-level line (page "-"): no page was rendered
        key = (int(f[0]), f[1], int(f[3]))
        if key in d:
            raise BenchError("duplicate golden line %r" % (key,))
        d[key] = f[2:]
    return d


def page_entry(entry, page):
    """The manifest entry restricted to one page, for expected.py's exact key set."""
    e = dict(entry)
    e["pages"] = {"first": page, "last": page}
    return e


def validate(kind, gkind, entry, page, px, stdout, stderr, returncode, repeat, golds, stats=None, path=None):
    """Problems of one run (an empty list when it is exactly the expected run) and its timings."""
    e = page_entry(entry, page)
    lines, timings, problems = expected.check_run(kind, e, stdout, stderr, returncode, repeat)
    if page in lines:
        want = golds[gkind].get((px, entry["id"], page))
        got = lines[page].split("\t")
        if want is None:
            problems.append("no golden line for %s page %d @%d" % (entry["id"], page, px))
        elif got != want:
            problems.append("page %d @%d differs from the %s golden: %s" % (page, px, gkind, "\t".join(got)))
    if stats is not None:
        f = stats.split()
        names = ["compile_ns", "instantiate_ns", "run_ns", "memory_pages"]
        if len(f) < 9 or [f[i] for i in (0, 2, 4, 6)] != names or f[8] != "args":
            problems.append("malformed wasm statistics line %r" % stats)
        else:
            want = ["--timing", "--repeat", str(repeat), "--px", str(px), "--pages", "%d-%d" % (page, page), path]
            if f[9:] != want:
                problems.append("wasm statistics are for another run: %r" % " ".join(f[9:]))
            for i in (1, 3, 5, 7):
                if not POSITIVE_INT.match(f[i]):
                    problems.append("wasm statistic %s is not a positive integer: %r" % (f[i - 1], f[i]))
    return problems, timings


def run(name, eng, entry, page, px, path, cpu, repeat, golds, scratch):
    cmd, kind, gkind = eng
    # A new, empty statistics file for this call only.
    fd, stats_path = tempfile.mkstemp(prefix="bench-stats-", suffix=".txt", dir=scratch)
    os.close(fd)
    env = dict(os.environ)
    env["FOLIO_WASM_STATS"] = stats_path
    argv = ["taskset", "-c", str(cpu)] + cmd + ["--timing", "--repeat", str(repeat), "--px", str(px),
                                                 "--pages", "%d-%d" % (page, page), path]
    p = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
    out, err = p.communicate()
    stats = None
    if name == "folio_wasm":
        with open(stats_path) as f:
            stats = f.read().strip()
        if "\n" in stats:
            stats = "duplicate statistics lines"
    os.remove(stats_path)
    problems, timings = validate(kind, gkind, entry, page, px, out.decode(), err.decode(), p.returncode, repeat,
                                 golds, stats, path)
    if problems:
        raise BenchError("%s %s p%d @%d: %s" % (name, entry["id"], page, px, "; ".join(problems)))
    rec = {"engine": name, "id": entry["id"], "page": page, "px": px, "timing": {}}
    for (phase, pg, it), v in timings.items():
        rec["timing"].setdefault(phase, {})[str(it)] = v
    if stats is not None:
        f = stats.split()
        rec["wasm_stats"] = {f[i]: int(f[i + 1]) for i in range(0, 8, 2)}
    return rec


def peak_rss(name, eng, entry, page, px, path, cpu, golds):
    """Peak RSS (kB) of one complete, valid run without timing, read by GNU time.

    Not `wait4` from here: the kernel carries the forking process's high-water RSS over `exec`, so every child
    of this Python process would report at least this process's own RSS (about 16 MB)."""
    cmd, kind, gkind = eng
    with tempfile.NamedTemporaryFile("r", suffix=".rss") as f:
        argv = [GNU_TIME, "-f", "%M", "-o", f.name, "taskset", "-c", str(cpu)] + cmd + [
            "--px", str(px), "--pages", "%d-%d" % (page, page), path]
        p = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        lines = f.read().split()
    problems, _ = validate(kind, gkind, entry, page, px, p.stdout.decode(), None, p.returncode, 1, golds)
    if not problems and (not lines or not lines[-1].isdigit()):
        problems = ["no peak RSS from %s" % GNU_TIME]
    if problems:
        raise BenchError("RSS run %s %s p%d @%d: %s" % (name, entry["id"], page, px, "; ".join(problems)))
    return int(lines[-1])


def check_complete(samples, names, pxs, rounds):
    """Exactly one sample per (round, engine, scenario, px)."""
    seen = {}
    for s in samples:
        key = (s["round"], s["engine"], s["id"], s["page"], s["px"])
        if key in seen:
            raise BenchError("duplicate sample %r" % (key,))
        seen[key] = s
    want = {(r, e, i, p, px) for r in range(rounds) for e in names for i, p in SCEN for px in pxs}
    if set(seen) != want:
        raise BenchError("sample set incomplete: missing %d, unexpected %d" % (len(want - set(seen)),
                                                                             len(set(seen) - want)))


def med(v):
    return statistics.median(v)


def cold_e2e(s):
    t = s["timing"]
    total = t["copy_in"]["0"] + t["open"]["0"] + t["render"]["0"] + t["copy"]["0"]
    if "compile" in t:
        total += t["compile"]["0"] + t["instantiate"]["0"]
    elif "wasm_stats" in s:
        total += s["wasm_stats"]["compile_ns"] + s["wasm_stats"]["instantiate_ns"]
    return total


def summarize(samples, rss, names, pxs, warmup, out):
    S = [s for s in samples if s["round"] >= warmup]
    w = out.write
    w("| scenario | px | " + " | ".join(names) + " |\n|---|---|" + "---|" * len(names) + "\n")
    agg = {e: [0.0, 0.0, 0.0] for e in names}
    for eid, page in SCEN:
        for px in pxs:
            row = []
            for e in names:
                xs = [s for s in S if s["engine"] == e and s["id"] == eid and s["px"] == px]
                first = med([s["timing"]["render"]["0"] + s["timing"]["copy"]["0"] for s in xs]) / 1e6
                e2e = med([cold_e2e(s) for s in xs]) / 1e6
                steady = med([med([s["timing"]["render"][k] + s["timing"]["copy"][k]
                                   for k in s["timing"]["render"] if k != "0"]) for s in xs]) / 1e6
                for i, v in enumerate((e2e, first, steady)):
                    agg[e][i] += v
                row.append("%.2f / %.2f / %.2f" % (e2e, first, steady))
            w("| %s p%d | %d | %s |\n" % (eid, page, px, " | ".join(row)))
    w("| **sum** | | " + " | ".join("%.1f / %.1f / %.1f" % tuple(agg[e]) for e in names) + " |\n\n")
    w("Cells: cold end-to-end / first frame (render + copy, iteration 0) / steady frame (median of iterations "
      "1..R-1), ms, medians over rounds. Rust `copy` is the host copying the frame out of the worker; Folio `copy` "
      "is a proxy, a copy inside the program (inside wasm for folio_wasm), until Folio has a worker ABI.\n\n")
    mem = {}
    for e in names:
        for eid, page in SCEN:
            for px in pxs:
                xs = [s for s in S if s["engine"] == e and s["id"] == eid and s["px"] == px]
                if "memory_pages" in xs[0]["timing"]:
                    v = max(max(s["timing"]["memory_pages"].values()) for s in xs)
                elif "wasm_stats" in xs[0]:
                    v = max(s["wasm_stats"]["memory_pages"] for s in xs)
                else:
                    continue
                mem.setdefault("%s p%d @%d" % (eid, page, px), {})[e] = v
    w("wasm memory pages: " + json.dumps(mem) + "\n\npeak RSS kB: " + json.dumps(rss) + "\n")
    return agg


def main():
    out_dir, oracle = os.environ["FOLIO_OUT"], os.environ["FOLIO_ORACLE"]
    corpus = os.path.join(os.environ.get("FOLIO_CORPUS_DIR", os.path.expanduser("~/.cache/folio-corpus")), "sha256")
    scratch = os.environ.get("FOLIO_SCRATCH", "/tmp")
    cpu = int(os.environ.get("CPU", "3"))
    rounds, warmup = int(os.environ.get("ROUNDS", "7")), int(os.environ.get("WARMUP", "1"))
    repeat = int(os.environ.get("REPEAT", "10"))
    pxs = [int(x) for x in os.environ.get("PXS", "256,1024,4096").split(",")]
    all_eng = engines(out_dir, oracle)
    names = os.environ.get("ENGINES", ",".join(all_eng)).split(",")
    golds = {"wasm": gold("wasm32-simd128.tsv"), "native": gold("native-x86_64.tsv")}
    man = manifest()

    def path_of(e):
        if e["source"]["kind"] == "selfmade":
            return TREE + "/packages/folio/bench/corpus/" + e["source"]["path"]
        return os.path.join(corpus, e["sha256"])

    samples = []
    try:
        for rnd in range(warmup + rounds):
            order = names[rnd % len(names):] + names[:rnd % len(names)]
            for eid, page in SCEN:
                for px in pxs:
                    for name in order:
                        r = run(name, all_eng[name], man[eid], page, px, path_of(man[eid]), cpu, repeat, golds, scratch)
                        r["round"] = rnd
                        samples.append(r)
            print("round", rnd, "done", file=sys.stderr, flush=True)
        check_complete(samples, names, pxs, warmup + rounds)
        rss = {}
        for eid, page in SCEN:
            for px in pxs:
                for name in names:
                    rss["%s|%s|%d" % (name, eid, px)] = peak_rss(name, all_eng[name], man[eid], page, px,
                                                                path_of(man[eid]), cpu, golds)
    except BenchError as e:
        print("bench_w1: %s" % e, file=sys.stderr)
        sys.exit(1)
    json.dump({"samples": samples, "rss_kb": rss, "cpu": cpu, "repeat": repeat, "warmup": warmup},
              open(os.path.join(scratch, "bench-w1.json"), "w"))
    summarize(samples, rss, names, pxs, warmup, sys.stdout)


if __name__ == "__main__":
    main()
