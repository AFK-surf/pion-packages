#!/usr/bin/env python3
"""Head-to-head benchmark for packages/iroh_endpoint: Pion (--release) vs Rust (--release, fat LTO).

Workloads (stdout must be byte-identical between the two programs):
  demux     20,000,000 datagrams of a mixed Disco / STUN / QUIC corpus classified and dispatched
  demux_slab the same datagrams in one receive slab (as recvmmsg / UDP GRO fill it), classified
            64 at a time (`classify_batch`) and dispatched in place
  endpoint  connect through the relay (mutual Ed25519 certificates, X25519MLKEM768), move to the
            direct path, then 32 MiB or 64 MiB on one stream each way and 20,000 x 1000 B DATAGRAMs;
            the Pion endpoints negotiate multipath (relay path kept as a validated backup)
  endpoint_single  the same with multipath off on the Pion side (one path at a time, Disco
            migration), the work the Rust program (two single-path noq-proto endpoints) does
  mesh      2,000 rounds of the circuit router on 24 nodes: discovery, traffic, probes, link churn,
            circuit table queries

Builds both programs outside the worktree (or takes them from --prebuilt-dir, named
pion_iroh_endpoint and rust_iroh_endpoint), then runs scripts/bench_compare.py with 1 warmup
and 9 strictly alternating rounds per workload.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

WORKLOADS = [
    ("demux", ["demux", "20000000"], {"ops": 20000000},
     "iroh_endpoint demux: 20M mixed Disco / STUN / QUIC datagrams classified and dispatched"),
    ("demux_slab", ["demux-slab", "20000000"], {"ops": 20000000},
     "iroh_endpoint demux: the same 20M datagrams in one receive slab, classified 64 at a time"),
    ("endpoint_32m", ["endpoint", "33554432", "20000"], {"bytes": 2 * 33554432 + 20000000},
     "iroh_endpoint: relay connect (mutual Ed25519, X25519MLKEM768) -> direct, 32 MiB each way + 20k DATAGRAMs"),
    ("endpoint_64m", ["endpoint", "67108864", "20000"], {"bytes": 2 * 67108864 + 20000000},
     "iroh_endpoint: relay connect (mutual Ed25519, X25519MLKEM768) -> direct, 64 MiB each way + 20k DATAGRAMs"),
    ("endpoint_single_32m", ["endpoint", "33554432", "20000"],
     {"bytes": 2 * 33554432 + 20000000, "pion_argv": ["endpoint-single", "33554432", "20000"]},
     "iroh_endpoint single-path: relay connect -> direct, 32 MiB each way + 20k DATAGRAMs (Pion multipath off)"),
    ("endpoint_single_64m", ["endpoint", "67108864", "20000"],
     {"bytes": 2 * 67108864 + 20000000, "pion_argv": ["endpoint-single", "67108864", "20000"]},
     "iroh_endpoint single-path: relay connect -> direct, 64 MiB each way + 20k DATAGRAMs (Pion multipath off)"),
    ("mesh", ["mesh", "2000"], {"ops": 2000},
     "iroh_endpoint mesh: 2,000 rounds, 24-node circuit router (discovery, traffic, probes, churn, circuit table)"),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--prebuilt-dir", help="directory with pion_iroh_endpoint and rust_iroh_endpoint")
    ap.add_argument("--rounds", type=int, default=9)
    ap.add_argument("--out-dir", help="where to write <workload>.md / <workload>.json")
    ap.add_argument("--only", help="run one workload")
    args = ap.parse_args()
    out = args.out_dir or tempfile.mkdtemp(prefix="iroh_endpoint-bench-")
    os.makedirs(out, exist_ok=True)
    if args.prebuilt_dir:
        pion = os.path.join(args.prebuilt_dir, "pion_iroh_endpoint")
        rust = os.path.join(args.prebuilt_dir, "rust_iroh_endpoint")
    else:
        pion = os.path.join(out, "pion_iroh_endpoint")
        rust = os.path.join(out, "rust_iroh_endpoint")
        pionc = os.environ.get("PIONC", "pionc")
        subprocess.run([pionc, "build", "--release", "-o", pion, os.path.join(HERE, "pion")], check=True)
        target = os.environ.get("CARGO_TARGET_DIR", os.path.join(out, "rust-target"))
        subprocess.run(
            ["cargo", "build", "--release", "--locked", "--manifest-path", os.path.join(HERE, "rust", "Cargo.toml")],
            check=True,
            env=dict(os.environ, CARGO_TARGET_DIR=target),
        )
        shutil.copy(os.path.join(target, "release", "iroh_endpoint_bench_rust"), rust)
    status = 0
    for name, argv, extra, title in WORKLOADS:
        if args.only and args.only != name:
            continue
        cmd = [
            sys.executable, os.path.join(ROOT, "scripts", "bench_compare.py"),
            "--title", title,
            "--impl", "pion=" + " ".join([pion] + extra.get("pion_argv", argv)),
            "--impl", "rust=" + " ".join([rust] + argv),
            "--baseline", "rust",
            "--warmup", "1",
            "--rounds", str(args.rounds),
            "--md-out", os.path.join(out, name + ".md"),
            "--json-out", os.path.join(out, name + ".json"),
        ]
        if "ops" in extra:
            cmd += ["--ops", str(extra["ops"])]
        if "bytes" in extra:
            cmd += ["--bytes", str(extra["bytes"])]
        rc = subprocess.call(cmd)
        status = status or rc
    sys.exit(status)


if __name__ == "__main__":
    main()
