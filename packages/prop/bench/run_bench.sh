#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/prop"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-prop-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/prop_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "prop: 100k tape draws + 256-step ddmin shrink + 501-state BFS" \
  --warmup 1 --rounds 5 --ops 100501 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/prop_bench"
