#!/usr/bin/env python3
"""Head-to-head benchmark for packages/iroh_relay: Pion (--release) vs Rust (--release).

Builds both programs outside the worktree (or takes them from --prebuilt-dir,
named pion_iroh_relay and rust_iroh_relay), then runs the repository's
scripts/bench_compare.py with 1 warmup and 9 strictly alternating rounds;
stdout SHA-256 must be identical across implementations and rounds.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--prebuilt-dir", help="directory with pion_iroh_relay and rust_iroh_relay")
    ap.add_argument("--rounds", type=int, default=9)
    ap.add_argument("--out-dir", help="where to write iroh_relay.md / iroh_relay.json")
    args = ap.parse_args()
    out = args.out_dir or tempfile.mkdtemp(prefix="iroh_relay-bench-")
    if args.prebuilt_dir:
        pion = os.path.join(args.prebuilt_dir, "pion_iroh_relay")
        rust = os.path.join(args.prebuilt_dir, "rust_iroh_relay")
    else:
        pion = os.path.join(out, "pion_iroh_relay")
        rust = os.path.join(out, "rust_iroh_relay")
        pionc = os.environ.get("PIONC", "pionc")
        subprocess.run([pionc, "build", "--release", "-o", pion, os.path.join(HERE, "pion")], check=True)
        target = os.path.join(out, "rust-target")
        subprocess.run(
            ["cargo", "build", "--release", "--manifest-path", os.path.join(HERE, "rust", "Cargo.toml")],
            check=True,
            env=dict(os.environ, CARGO_TARGET_DIR=target),
        )
        shutil.copy(os.path.join(target, "release", "iroh-relay-bench-rust"), rust)
    cmd = [
        sys.executable,
        os.path.join(ROOT, "scripts", "bench_compare.py"),
        "--title", "iroh_relay: 100k relayed 1,200 B datagrams + Ping/Pong + UDP relay (client -> server -> client state machines)",
        "--impl", "pion=" + pion,
        "--impl", "rust=" + rust,
        "--baseline", "rust",
        "--warmup", "1",
        "--rounds", str(args.rounds),
        "--ops", "100000",
        "--md-out", os.path.join(out, "iroh_relay.md"),
        "--json-out", os.path.join(out, "iroh_relay.json"),
    ]
    if 120000000 > 0:
        cmd += ["--bytes", "120000000"]
    sys.exit(subprocess.call(cmd))


if __name__ == "__main__":
    main()
