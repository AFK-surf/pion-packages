#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/rtree"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-rtree-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

if [ -z "${NODE_PATH:-}" ]; then
  mkdir -p "$TMP/npm"
  (cd "$TMP/npm" && npm init -y >/dev/null 2>&1 && npm install --no-audit --no-fund rbush@4.0.1 >/dev/null 2>&1)
  export NODE_PATH="$TMP/npm/node_modules"
fi

"$PIONC" build --release -o "$TMP/rtree_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "rtree: STR bulk_load(10k) + 2,000 sorted query_rect vs npm rbush" \
  --warmup 1 --rounds 5 --ops 12000 \
  --baseline npm_rbush \
  --impl "npm_rbush=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/rtree_bench"
