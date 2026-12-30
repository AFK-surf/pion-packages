#!/bin/sh
# Head-to-head benchmark: packages/h264 vs standalone Rust (--release),
# 20,000 iterations of Annex-B scan, EPB encode/strip, SEI build/insert/find, AVCC round-trip.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "h264 Annex-B + EPB + SEI + AVCC (20,000 frames)" \
  --impl "rust=$TMP/rust-target/release/h264_rust_bench" \
  --impl "pion=$TMP/pion" \
  --baseline rust --warmup 1 --rounds 5 --ops 20000
