#!/usr/bin/env python3
"""Folio W1 vector-bucket head-to-head (run on Linux; needs taskset, node, the Rust oracle and PION_WASM_RT): Rust (product worker) vs Folio (Pion), wasm32 and native.

Each sample is one fresh process pinned to one core, running one (entry, page, px) scenario with
`--timing --repeat R`: iteration 0 is the cold render, iterations 1..R-1 steady state. The order of the
engines is rotated every round. Every run's page line is checked against the engine's own expected hash
(wasm32 golden for Rust wasm and both Folio builds, native golden for Rust native).
Output: JSON with every sample, plus a markdown summary on stdout.
"""
import json, os, statistics, subprocess, sys, time, resource

HERE = os.path.dirname(os.path.abspath(__file__))
# The repository root, the directory holding folio-cli / folio-cli.wasm, the Rust oracle build output
# (packages/folio/bench/rust-oracle/build.sh) and the corpus cache (packages/folio/bench/corpus/fetch.py).
TREE = os.environ.get("FOLIO_TREE", os.path.normpath(os.path.join(HERE, "../../../..")))
O = os.environ["FOLIO_OUT"]
ORA = os.environ["FOLIO_ORACLE"]
CORPUS = os.path.join(os.environ.get("FOLIO_CORPUS_DIR", os.path.expanduser("~/.cache/folio-corpus")), "sha256")
W = os.environ.get("FOLIO_SCRATCH", "/tmp")
CPU = int(os.environ.get("CPU", "3"))
ROUNDS = int(os.environ.get("ROUNDS", "7"))
WARMUP = int(os.environ.get("WARMUP", "1"))
REPEAT = int(os.environ.get("REPEAT", "10"))
RT = os.environ["PION_WASM_RT"]

SCEN = [("vector_paths", 0), ("path_rendering_16", 0), ("integration_coat_of_arms", 0),
        ("page_rotation_90", 0), ("cropbox_rotate_2page", 1)]
PXS = [int(x) for x in os.environ.get("PXS", "256,1024,4096").split(",")]

ENGINES = {
    "rust_wasm": (["node", TREE + "/packages/folio/bench/rust-oracle/run_wasm.mjs", ORA + "/wasm/pdf-worker.wasm"], "wasm"),
    "folio_wasm": (["node", HERE + "/folio_run.mjs", O + "/folio-cli.wasm"], "wasm"),
    "rust_native_oz": ([ORA + "/bin/folio-rust-oracle"], "native"),
    "rust_native_o3": ([ORA + "/bin/folio-rust-oracle-o3"], "native"),
    "folio_native": ([O + "/folio-cli"], "wasm"),
}


def manifest():
    m = json.load(open(TREE + "/packages/folio/bench/corpus/manifest.json"))
    return {e["id"]: e for e in m["entries"]}


def gold(name):
    d = {}
    for l in open(TREE + "/packages/folio/bench/goldens/" + name):
        f = l.rstrip("\n").split("\t")
        d[(int(f[0]), f[1], f[3])] = f[8]
    return d


GOLD = {"wasm": gold("wasm32-simd128.tsv"), "native": gold("native-x86_64.tsv")}


def path_of(e):
    if e["source"]["kind"] == "selfmade":
        return TREE + "/packages/folio/bench/corpus/" + e["source"]["path"]
    return CORPUS + "/" + e["sha256"]


def run(engine, eid, page, px, path):
    cmd, gkind = ENGINES[engine]
    stats = W + "/bench-stats.txt"
    env = dict(os.environ)
    env["FOLIO_WASM_STATS"] = stats
    if os.path.exists(stats):
        os.remove(stats)
    argv = ["taskset", "-c", str(CPU)] + cmd + ["--timing", "--repeat", str(REPEAT), "--px", str(px),
                                                 "--pages", "%d-%d" % (page, page), path]
    t0 = time.perf_counter()
    p = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
    out, err = p.communicate()
    wall = time.perf_counter() - t0
    if p.returncode != 0:
        raise SystemExit("%s %s failed: %s" % (engine, eid, err.decode()[-500:]))
    line = out.decode().strip().split("\n")[0].split("\t")
    want = GOLD[gkind].get((px, eid, str(page)))
    ok = line[6] == want
    t = {}
    for l in err.decode().split("\n"):
        f = l.split("\t")
        if len(f) == 6 and f[0] == "timing":
            t.setdefault(f[2], []).append(int(f[5]))
    rec = {"engine": engine, "id": eid, "page": page, "px": px, "w": int(line[2]), "h": int(line[3]),
           "hash_ok": ok, "wall_s": wall, "timing": t}
    if os.path.exists(stats):
        s = open(stats).read().split()
        rec["wasm_stats"] = {s[i]: s[i + 1] for i in range(0, 8, 2)}
    return rec


def peak_rss(engine, eid, page, px, path):
    cmd, _ = ENGINES[engine]
    argv = ["taskset", "-c", str(CPU)] + cmd + ["--px", str(px), "--pages", "%d-%d" % (page, page), path]
    p = subprocess.Popen(argv, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    _, status, ru = os.wait4(p.pid, 0)
    return ru.ru_maxrss


def main():
    man = manifest()
    engines = os.environ.get("ENGINES", ",".join(ENGINES)).split(",")
    samples = []
    for rnd in range(WARMUP + ROUNDS):
        order = engines[rnd % len(engines):] + engines[:rnd % len(engines)]
        for eid, page in SCEN:
            path = path_of(man[eid])
            for px in PXS:
                for eng in order:
                    r = run(eng, eid, page, px, path)
                    r["round"] = rnd
                    r["warmup"] = rnd < WARMUP
                    samples.append(r)
        print("round", rnd, "done", file=sys.stderr, flush=True)
    rss = {}
    for eid, page in SCEN:
        for px in PXS:
            for eng in engines:
                rss["%s|%s|%d" % (eng, eid, px)] = peak_rss(eng, eid, page, px, path_of(man[eid]))
    json.dump({"samples": samples, "rss_kb": rss, "cpu": CPU, "repeat": REPEAT}, open(W + "/bench-w1.json", "w"))
    summarize(samples, rss, engines)


def med(v):
    return statistics.median(v) if v else float("nan")


def summarize(samples, rss, engines):
    S = [s for s in samples if not s["warmup"]]
    bad = [s for s in S if not s["hash_ok"]]
    print("hash mismatches:", len(bad), [(b["engine"], b["id"], b["px"]) for b in bad[:10]])
    print()
    print("| scenario | px | " + " | ".join(engines) + " |")
    print("|---|---|" + "---|" * len(engines))
    agg = {e: {"cold": 0.0, "steady": 0.0} for e in engines}
    for eid, page in SCEN:
        for px in PXS:
            row = []
            for e in engines:
                xs = [s for s in S if s["engine"] == e and s["id"] == eid and s["px"] == px]
                cold = med([s["timing"]["render"][0] for s in xs]) / 1e6
                steady = med([med(s["timing"]["render"][1:]) for s in xs]) / 1e6
                agg[e]["cold"] += cold
                agg[e]["steady"] += steady
                row.append("%.2f / %.2f" % (cold, steady))
            print("| %s p%d | %d | %s |" % (eid, page, px, " | ".join(row)))
    print("| **sum** | | " + " | ".join("%.1f / %.1f" % (agg[e]["cold"], agg[e]["steady"]) for e in engines) + " |")
    print()
    print("open ms (median over all samples):", {e: round(med([s["timing"]["open"][0] for s in S if s["engine"] == e]) / 1e6, 3) for e in engines})
    comp = {}
    for e in engines:
        xs = [s for s in S if s["engine"] == e]
        if e == "rust_wasm":
            comp[e] = {"compile_ms": med([s["timing"]["compile"][0] for s in xs]) / 1e6,
                       "instantiate_ms": med([s["timing"]["instantiate"][0] for s in xs]) / 1e6,
                       "max_memory_pages": max(max(s["timing"].get("memory_pages", [0])) for s in xs)}
        elif "wasm_stats" in (xs[0] if xs else {}):
            comp[e] = {"compile_ms": med([int(s["wasm_stats"]["compile_ns"]) for s in xs]) / 1e6,
                       "instantiate_ms": med([int(s["wasm_stats"]["instantiate_ns"]) for s in xs]) / 1e6,
                       "max_memory_pages": max(float(s["wasm_stats"]["memory_pages"]) for s in xs)}
    print("wasm startup:", json.dumps(comp))
    mem = {}
    for e in comp:
        for eid, page in SCEN:
            for px in PXS:
                xs = [s for s in S if s["engine"] == e and s["id"] == eid and s["px"] == px]
                if e == "rust_wasm":
                    v = max(max(s["timing"].get("memory_pages", [0])) for s in xs)
                else:
                    v = max(float(s["wasm_stats"]["memory_pages"]) for s in xs)
                mem.setdefault("%s p%d @%d" % (eid, page, px), {})[e] = v
    print("wasm memory pages per scenario:", json.dumps(mem))
    print("peak RSS kB:", json.dumps(rss))


if __name__ == "__main__":
    main()
