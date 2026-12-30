#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/frac_index"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-frac-index-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

if [ -z "${NODE_PATH:-}" ]; then
  mkdir -p "$TMP/npm"
  (cd "$TMP/npm" && npm init -y >/dev/null 2>&1 && npm install --no-audit --no-fund fractional-indexing@4.0.0 >/dev/null 2>&1)
  export NODE_PATH="$TMP/npm/node_modules"
fi

"$PIONC" build --release -o "$TMP/frac_index_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "frac_index: 50,000 keys (after/before/bisection) vs npm fractional-indexing" \
  --warmup 1 --rounds 5 --ops 50000 \
  --baseline npm_fractional_indexing \
  --impl "npm_fractional_indexing=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/frac_index_bench"
