#!/bin/sh
# Head-to-head benchmark runner for packages/adb_proto:
# Pion Native (--release) vs Rust (--release) on libadb 0.7.0 (Packet::decode, Checksum,
# shell v2 FrameDecoder) and the reference multiplexer's HashMap routing.
# All build artifacts and the Cargo lockfile stay in $OUT_DIR, outside the worktree.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-adb-proto-bench}"
BIN_DIR="$OUT_DIR/bin"
ROUNDS="${ROUNDS:-9}"

mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
pionc build --release -o "$BIN_DIR/pion_adb_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Rust libadb 0.7.0 benchmark (--release, project & lockfile in $OUT_DIR)"
rm -rf "$OUT_DIR/rust-proj"
mkdir -p "$OUT_DIR/rust-proj"
cp -R "$BENCH_DIR/rust/Cargo.toml" "$BENCH_DIR/rust/src" "$OUT_DIR/rust-proj/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release \
  --manifest-path "$OUT_DIR/rust-proj/Cargo.toml"
cp "$OUT_DIR/rust-target/release/adb-proto-bench-rust" "$BIN_DIR/rust_adb_bench"

# Each run does the workload several times from scratch (frames x3, mux / mux_shared x20, shell x3) so
# that every run takes well over 100 ms.
run() {
  name=$1 ops=$2 bytes=$3 title=$4
  extra=""
  [ "$bytes" != 0 ] && extra="--bytes $bytes"
  echo ""
  echo "=== $title ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "$title" \
    --impl "pion=$BIN_DIR/pion_adb_bench $name" \
    --impl "rust_libadb=$BIN_DIR/rust_adb_bench $name" \
    --baseline rust_libadb \
    --warmup 1 --rounds "$ROUNDS" --ops "$ops" $extra \
    --md-out "$OUT_DIR/bench_$name.md" --json-out "$OUT_DIR/bench_$name.json"
}

run frames 300000 328800000 "ADB packets: 100,000 x (64 B / 4 KiB) encode + stream decode, x3"
run mux 2000000 0 "StreamMux: 100,000 routed frames (8 sessions x 64 streams, fresh 64 B payload per frame), x20"
run mux_shared 2000000 0 "StreamMux: 100,000 routed frames (8 sessions x 64 streams, shared refcounted payload), x20"
run shell 150000 311296395 "Shell v2: 50,000 frames (16 B - 4 KiB) encode + decode, x3"
