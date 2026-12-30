#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/dstate_sync"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-dstate-sync-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/dstate_sync_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "dstate_sync: 5k Causal DotStore merge + live projection" \
  --warmup 1 --rounds 5 --ops 10000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/dstate_sync_bench"
