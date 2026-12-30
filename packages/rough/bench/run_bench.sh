#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/rough"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-rough-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/rough_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "rough: 3,000 shapes (1k CrossHatch rect + 1k Hachure ellipse + 1k curved arrow)" \
  --warmup 1 --rounds 5 --ops 3000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/rough_bench"
