#!/bin/sh
# Head-to-head benchmark for packages/cellbuf:
# Pion Native (`packages/cellbuf`, --release) vs Rust (--release) 120x40 double-buffered ANSI diff.
set -eu

export PATH="$HOME/.pion/bin:$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="/tmp/pion-cellbuf-bench"
BIN_DIR="$OUT_DIR/bin"
FRAMES="${CELLBUF_BENCH_FRAMES:-500}"

mkdir -p "$BIN_DIR"

"$PIONC" build --release -o "$BIN_DIR/pion_cellbuf" "$BENCH_DIR/pion_bench"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --offline \
  --manifest-path "$BENCH_DIR/rust_bench/Cargo.toml" 2>/dev/null || \
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release \
  --manifest-path "$BENCH_DIR/rust_bench/Cargo.toml"
cp "$OUT_DIR/rust-target/release/cellbuf_rust_bench" "$BIN_DIR/rust_cellbuf"

CELLS=$((120 * 40 * (FRAMES + 1)))

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "CellBuf 120x40 Double-Buffered ANSI Diff (${FRAMES} incremental frames)" \
  --impl "pion_cellbuf=$BIN_DIR/pion_cellbuf $FRAMES" \
  --impl "rust_cellbuf=$BIN_DIR/rust_cellbuf $FRAMES" \
  --baseline rust_cellbuf \
  --warmup 1 --rounds 5 --bytes "$CELLS"
