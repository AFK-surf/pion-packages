#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion_utf16" "$DIR/pion"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "utf16: UTF-16 code-unit decode + offset mapping (2,000 rounds x mixed ASCII/CJK/Emoji)" \
  --impl "node_utf16=node $DIR/bench.mjs" \
  --impl "pion_utf16=$TMP/pion_utf16" \
  --baseline node_utf16 \
  --bytes 5824000 --warmup 1 --rounds 5
