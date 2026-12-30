#!/usr/bin/env python3
"""packages/dtls against OpenSSL (C) and webrtc-rs `dtls` (Rust), client and server in one process.

  python3 -B packages/dtls/bench/bench_compare.py [--rounds 15] [--cpu 3] [--json FILE]

Builds the three programs into a temporary directory, runs scripts/bench_compare.py (interleaved
rounds, byte-identical stdout required) and adds a 95% confidence interval of each mean (Student t)
and of the time ratio to OpenSSL (Student t on the per-round log ratios). Needs OpenSSL 3.2+ headers,
a C compiler and cargo.
"""
import argparse
import json
import math
import os
import statistics
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
NAMES = ("openssl", "webrtc_rs", "pion")
T95 = {4: 2.776, 9: 2.262, 14: 2.145, 19: 2.093, 24: 2.064, 29: 2.045}


def run(*argv, **kw):
    subprocess.run(argv, check=True, **kw)


def interval(xs):
    mean = statistics.mean(xs)
    half = T95[len(xs) - 1] * statistics.stdev(xs) / math.sqrt(len(xs))
    return mean - half, mean + half


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--rounds", type=int, default=15, choices=[n + 1 for n in T95])
    p.add_argument("--handshakes", type=int, default=400)
    p.add_argument("--records", type=int, default=250000)
    p.add_argument("--only", choices=("hs", "bulk"), help="one workload instead of both")
    p.add_argument("--cpu", help="pin every run to this logical CPU (Linux)")
    p.add_argument("--json", help="write the results here")
    a = p.parse_args()
    with tempfile.TemporaryDirectory(prefix="pion-dtls-bench-") as tmp:
        exe = {n: os.path.join(tmp, n) for n in NAMES}
        run(os.environ.get("PIONC", "pionc"), "build", "--release", "-o", exe["pion"], os.path.join(HERE, "pion"), stdout=sys.stderr)
        run(os.environ.get("CC", "cc"), "-O3", "-o", exe["openssl"], os.path.join(HERE, "c", "bench.c"), "-lssl", "-lcrypto")
        target = os.path.join(tmp, "target")
        run("cargo", "build", "--release", "--locked", "-q", cwd=os.path.join(HERE, "rust"), env={**os.environ, "CARGO_TARGET_DIR": target})
        os.replace(os.path.join(target, "release", "webrtc_rs_dtls_bench"), exe["webrtc_rs"])
        pin = "taskset -c %s " % a.cpu if a.cpu else ""
        out = []
        for mode, n, title in (("hs", a.handshakes, "mutually authenticated handshakes"), ("bulk", a.records, "1,163-byte records")):
            if a.only not in (None, mode):
                continue
            report = os.path.join(tmp, mode + ".json")
            cmd = [sys.executable, "-B", os.path.join(ROOT, "scripts", "bench_compare.py"), "--title", "%d %s" % (n, title),
                   "--baseline", "openssl", "--warmup", "1", "--rounds", str(a.rounds), "--json-out", report]
            for name in NAMES:
                cmd += ["--impl", "%s=%s%s %s %d" % (name, pin, exe[name], mode, n)]
            cmd += ["--ops", str(n)] if mode == "hs" else ["--bytes", str(1163 * n)]
            run(*cmd)
            with open(report) as f:
                data = json.load(f)
            rows = {r["name"]: r for r in data["results"]}
            base = rows["openssl"]["samples_ms"]
            print("\n| | Mean (ms) | 95% CI | Time vs OpenSSL | 95% CI |\n| --- | ---: | ---: | ---: | ---: |")
            entry = {"mode": mode, "count": n, "stdout_sha256": data["sha256"], "results": {}}
            for name in NAMES:
                xs = rows[name]["samples_ms"]
                lo, hi = interval(xs)
                logs = [math.log(x / y) for x, y in zip(xs, base)]
                rlo, rhi = (math.exp(v) for v in interval(logs))
                ratio = math.exp(statistics.mean(logs))
                print("| %s | %.2f | %.2f to %.2f | %.3fx | %.3f to %.3f |" % (name, statistics.mean(xs), lo, hi, ratio, rlo, rhi))
                entry["results"][name] = {"median_ms": round(statistics.median(xs), 3), "min_ms": round(min(xs), 3),
                                          "p95_ms": round(rows[name]["p95_ms"], 3), "mean_ms": round(statistics.mean(xs), 3),
                                          "mean_ci95_ms": [round(lo, 3), round(hi, 3)], "time_vs_openssl": round(ratio, 4),
                                          "time_vs_openssl_ci95": [round(rlo, 4), round(rhi, 4)],
                                          "peak_rss_mib": round(max(rows[name]["rss_samples_bytes"]) / 1048576, 2),
                                          "samples_ms": [round(x, 3) for x in xs]}
            print(flush=True)
            out.append(entry)
        if a.json:
            with open(a.json, "w") as f:
                json.dump({"rounds": a.rounds, "warmup": 1, "workloads": out}, f, indent=2)
                f.write("\n")


if __name__ == "__main__":
    main()
