#!/bin/sh
# Head-to-head benchmark runner for packages/thumbhash:
# Pion Native (--release) vs Node.js evanw/thumbhash reference.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
OUT_DIR="/tmp/pion-thumbhash-bench"
BIN_DIR="$OUT_DIR/bin"

mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_thumbhash_bench" "$BENCH_DIR/pion_bench"

echo ""
echo "=== BENCH 1: ThumbHash Encode 32x24 RGBA (x500) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "ThumbHash Encode 32x24 RGBA (x500)" \
  --impl "pion=$BIN_DIR/pion_thumbhash_bench encode 500" \
  --impl "node_thumbhash=node $BENCH_DIR/node/bench.mjs encode 500" \
  --baseline node_thumbhash \
  --warmup 1 --rounds 5 --ops 500

echo ""
echo "=== BENCH 2: ThumbHash Decode -> 32x24 RGBA (x1000) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "ThumbHash Decode -> 32x24 RGBA (x1000)" \
  --impl "pion=$BIN_DIR/pion_thumbhash_bench decode 1000" \
  --impl "node_thumbhash=node $BENCH_DIR/node/bench.mjs decode 1000" \
  --baseline node_thumbhash \
  --warmup 1 --rounds 5 --ops 1000
