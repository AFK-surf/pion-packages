#!/bin/sh
# Head-to-head benchmark for packages/mainline_dht: Pion Native (--release) vs
# Rust n0-mainline 0.6.0 (--release). Builds go to a temporary directory.
set -eu
BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=${OUT_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/pion-dht-bench.XXXXXX")}
ROUNDS=${ROUNDS:-9}
mkdir -p "$OUT_DIR/bin"

echo "==> Pion (--release)"
pionc build --release -o "$OUT_DIR/bin/pion_dht_bench" "$BENCH_DIR/pion"

echo "==> Rust (--release)"
rm -rf "$OUT_DIR/rust-proj" && mkdir -p "$OUT_DIR/rust-proj"
cp -R "$BENCH_DIR/rust/Cargo.toml" "$BENCH_DIR/rust/src" "$OUT_DIR/rust-proj/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --manifest-path "$OUT_DIR/rust-proj/Cargo.toml"
cp "$OUT_DIR/rust-target/release/mainline-dht-bench-rust" "$OUT_DIR/bin/rust_dht_bench"

for mode in krpc routing bep44; do
  case "$mode" in
    krpc) ops=100000; title="KRPC bencode encode + decode (100k messages, 10 kinds)" ;;
    routing) ops=10000; title="Kademlia closest-20 lookups (10k targets over 256 nodes)" ;;
    bep44) ops=1000; title="BEP 44 mutable item sign + verify (1k items)" ;;
  esac
  python3 "$ROOT_DIR/scripts/bench_compare.py" --title "$title" \
    --impl "pion=$OUT_DIR/bin/pion_dht_bench $mode" \
    --impl "rust_n0_mainline=$OUT_DIR/bin/rust_dht_bench $mode" \
    --baseline rust_n0_mainline --warmup 1 --rounds "$ROUNDS" --ops "$ops" \
    --md-out "$OUT_DIR/bench_$mode.md" --json-out "$OUT_DIR/bench_$mode.json"
done
