#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/seep_lan"
PIONC="${PIONC:-pionc}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/seep_lan_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "seep_lan: 200k public beacons + 50k DNS-SD records, encode and decode" \
  --warmup 1 --rounds 7 --ops 250000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/seep_lan_bench"
