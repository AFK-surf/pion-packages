#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion_bench" "$DIR/pion"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ordered_collections: OrderedMap 100k insert + 100k lookup + 25k update + 25k remove + 10k reinsert + iterate" \
  --impl "node_map=node $DIR/bench.mjs" \
  --impl "python_dict=python3 $DIR/bench.py" \
  --impl "pion_ordered_map=$TMP/pion_bench" \
  --baseline node_map \
  --ops 260000 --warmup 1 --rounds 5
