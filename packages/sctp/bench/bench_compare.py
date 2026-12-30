#!/usr/bin/env python3
"""Head-to-head benchmark of packages/sctp: Pion against sctp-proto, the Sans-IO descendant of webrtc-rs/sctp.

    python3 -B packages/sctp/bench/bench_compare.py --out-dir <dir> [--prebuilt-dir <dir>] [--cpu <n>]

Builds the programs outside the worktree, then runs the repository's scripts/bench_compare.py on every workload:
interleaved rounds, and the SHA-256 of stdout must be the same for all programs and rounds. Writes one report per
workload and `summary.json` with medians and 95% confidence intervals (bootstrap), the input of docs/data/sctp_bench.json.
"""
import argparse
import json
import os
from pathlib import Path
import random
import shutil
import statistics
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
WORKLOADS = {  # bytes of message data (packet data for crc), messages
    "crc": (2_400_000_000, 2_000_000),
    "bulk": (16_000 * 65_536, 16_000),
    "small": (300_000_000, 3_000_000),
    "lossy": (4_000 * 65_536, 4_000),
}


def build(out):
    subprocess.run([os.environ.get("PIONC", "pionc"), "build", "--release", "-o", out / "pion", HERE / "pion"], check=True)
    target = out / "target"
    subprocess.run(["cargo", "build", "--release", "--locked", "--manifest-path", HERE / "rust" / "Cargo.toml"],
                   check=True, env=dict(os.environ, CARGO_TARGET_DIR=str(target)))
    shutil.copy(target / "release" / "sctp-bench-rust", out / "sctp_proto")


def interval(estimate, rounds, resamples=10_000):
    """95% percentile bootstrap over whole rounds."""
    rng = random.Random(1)
    values = sorted(estimate([rng.randrange(rounds) for _ in range(rounds)]) for _ in range(resamples))
    return [round(values[int(resamples * q)], 3) for q in (0.025, 0.975)]


def summarize(report):
    samples = {r["name"]: r["samples_ms"] for r in report["results"]}
    rounds = report["rounds"]
    out = {"stdout_sha256": report["sha256"], "bytes": report["input_bytes"], "messages": report["ops"], "runs": []}
    for r in report["results"]:
        own, pion = samples[r["name"]], samples["pion"]
        out["runs"].append({
            "impl": r["name"],
            "median_ms": round(r["median_ms"], 3),
            "ci95_ms": interval(lambda pick: statistics.median(own[i] for i in pick), rounds),
            "min_ms": round(r["min_ms"], 3),
            "p95_ms": round(r["p95_ms"], 3),
            "peak_rss_mib": round(r["peak_rss_bytes"] / 2**20, 2),
            "pion_speedup": round(r["median_ms"] / statistics.median(pion), 3),
            "pion_speedup_ci95": interval(lambda pick: statistics.median(own[i] for i in pick)
                                          / statistics.median(pion[i] for i in pick), rounds),
        })
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", type=Path)
    ap.add_argument("--prebuilt-dir", type=Path, help="directory with pion and sctp_proto")
    ap.add_argument("--rounds", type=int, default=11)
    ap.add_argument("--cpu", type=int, help="pin to this logical CPU (Linux)")
    args = ap.parse_args()
    out = (args.out_dir or Path(tempfile.mkdtemp(prefix="sctp-bench-"))).resolve()
    out.mkdir(parents=True, exist_ok=True)
    programs = args.prebuilt_dir.resolve() if args.prebuilt_dir else out
    if not args.prebuilt_dir:
        build(out)
    pin = f"taskset -c {args.cpu} " if args.cpu is not None else ""
    summary = {}
    for mode, (size, messages) in WORKLOADS.items():
        report = out / f"{mode}.json"
        cmd = [sys.executable, "-B", ROOT / "scripts" / "bench_compare.py", "--title", f"sctp {mode}",
               "--impl", f"pion={pin}{programs / 'pion'} {mode}",
               "--impl", f"sctp-proto={pin}{programs / 'sctp_proto'} {mode}", "--baseline", "sctp-proto",
               "--warmup", "1", "--rounds", str(args.rounds), "--bytes", str(size), "--ops", str(messages),
               "--md-out", out / f"{mode}.md", "--json-out", report]
        subprocess.run(cmd, check=True)
        summary[mode] = summarize(json.loads(report.read_text()))
    (out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")


if __name__ == "__main__":
    main()
