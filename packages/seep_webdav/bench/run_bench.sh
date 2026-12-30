#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/seep_webdav"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-seep-webdav-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/seep_webdav_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "seep_webdav: 2k PROPFIND XML parse + atomic PUT->MOVE plan" \
  --warmup 1 --rounds 5 --ops 2000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/seep_webdav_bench"
