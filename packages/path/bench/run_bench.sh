#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion_path" "$DIR/pion"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "path: POSIX + Windows path ops (960,000 ops)" \
  --impl "node_path=node $DIR/bench.mjs" \
  --impl "pion_path=$TMP/pion_path" \
  --baseline node_path \
  --ops 960000 --warmup 1 --rounds 5
