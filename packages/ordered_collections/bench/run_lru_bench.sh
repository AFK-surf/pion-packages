#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion_lru_bench" "$DIR/lru_pion"
CARGO_TARGET_DIR="$TMP/rust_target" cargo build --release --offline --manifest-path "$DIR/lru_rust/Cargo.toml" >/dev/null 2>&1 \
  || CARGO_TARGET_DIR="$TMP/rust_target" cargo build --release --manifest-path "$DIR/lru_rust/Cargo.toml"
RUST_BIN="$TMP/rust_target/release/lru_bench"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ordered_collections::LruCache — Hot hit (cap=4096, 2M gets)" \
  --impl "rust_lru=$RUST_BIN hot_hit" \
  --impl "pion_lru=$TMP/pion_lru_bench hot_hit" \
  --baseline rust_lru \
  --ops 2000000 --warmup 1 --rounds 5

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ordered_collections::LruCache — Zipf churn (cap=4096, 1M get/put)" \
  --impl "rust_lru=$RUST_BIN zipf_churn" \
  --impl "pion_lru=$TMP/pion_lru_bench zipf_churn" \
  --baseline rust_lru \
  --ops 1000000 --warmup 1 --rounds 5

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ordered_collections::LruCache — put+evict (cap=4096, 1M puts)" \
  --impl "rust_lru=$RUST_BIN put_evict" \
  --impl "pion_lru=$TMP/pion_lru_bench put_evict" \
  --baseline rust_lru \
  --ops 1000000 --warmup 1 --rounds 5
