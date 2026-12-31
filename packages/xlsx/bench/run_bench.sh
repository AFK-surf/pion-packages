#!/bin/sh
# Head-to-head benchmark for packages/xlsx: Pion (--release) vs Python openpyxl (MIT).
# Same synthetic multi-sheet XLSX corpus, stdout SHA-256 must match byte-for-byte.
#   PIONC=/path/to/pionc sh packages/xlsx/bench/run_bench.sh
set -eu
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" "$TMP/ledger.xlsx" 500
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"

BYTES=$(wc -c < "$TMP/ledger.xlsx" | tr -d ' ')
ITERS=5

python3 "$ROOT/scripts/bench_compare.py" \
  --title "xlsx parse + date/value digest (4 sheets x 500 rows x 8 cols, ${BYTES} B zip x${ITERS})" \
  --impl "python_openpyxl=python3 $DIR/python/bench_openpyxl.py $TMP/ledger.xlsx $ITERS" \
  --impl "pion=$TMP/pion $TMP/ledger.xlsx $ITERS" \
  --baseline python_openpyxl --warmup 1 --rounds 5 --bytes $((BYTES * ITERS))
