#!/bin/sh
# Head-to-head benchmark for packages/mdns: Pion Native (--release) vs Rust
# (swarm-discovery 0.6.3 receiver + updater on hickory-proto 0.26.4, --release).
# Builds go to a temporary directory outside the repository.
set -eu
BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=${OUT_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/pion-mdns-bench.XXXXXX")}
ROUNDS=${ROUNDS:-9}
mkdir -p "$OUT_DIR/bin"

echo "==> corpus (100,000 datagrams)"
python3 "$BENCH_DIR/gen_packets.py" "$OUT_DIR/corpus.bin" 100000

echo "==> Pion (--release)"
pionc build --release -o "$OUT_DIR/bin/pion_mdns_bench" "$BENCH_DIR/pion"

echo "==> Rust (--release)"
rm -rf "$OUT_DIR/rust-proj" && mkdir -p "$OUT_DIR/rust-proj"
cp -R "$BENCH_DIR/rust/Cargo.toml" "$BENCH_DIR/rust/src" "$OUT_DIR/rust-proj/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --manifest-path "$OUT_DIR/rust-proj/Cargo.toml"
cp "$OUT_DIR/rust-target/release/mdns-bench-rust" "$OUT_DIR/bin/rust_mdns_bench"

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "mDNS announcement parse + discovery state machine (100k datagrams)" \
  --impl "pion=$OUT_DIR/bin/pion_mdns_bench $OUT_DIR/corpus.bin" \
  --impl "rust_swarm_discovery=$OUT_DIR/bin/rust_mdns_bench $OUT_DIR/corpus.bin" \
  --baseline rust_swarm_discovery --warmup 1 --rounds "$ROUNDS" --ops 100000 \
  --bytes "$(wc -c < "$OUT_DIR/corpus.bin")" \
  --md-out "$OUT_DIR/bench.md" --json-out "$OUT_DIR/bench.json"
