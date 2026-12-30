#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/lww"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-lww-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/lww_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "lww: 10k LwwMap merge + 100k authority merge_bytes checks" \
  --warmup 1 --rounds 5 --ops 110000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/lww_bench"
