#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/seep_s3"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-seep-s3-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/seep_s3_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "seep_s3: 2k SigV4 PutObject sign + ListObjectsV2 XML parse" \
  --warmup 1 --rounds 5 --ops 2000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/seep_s3_bench"
