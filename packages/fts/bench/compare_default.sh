#!/bin/sh
# Compare the default index path with a checkout of an earlier version.
# Usage: PIONC=pionc sh packages/fts/bench/compare_default.sh <baseline-checkout> [num_docs]
set -eu
BASELINE=$(CDPATH= cd -- "$1" && pwd)
BENCH=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$BENCH/../../.." && pwd)
PIONC=${PIONC:-pionc}
DOCS=${2:-150000}
if [ -z "${OUT_DIR:-}" ]; then
  OUT_DIR=$(mktemp -d)
  trap 'rm -rf "$OUT_DIR"' EXIT
fi
mkdir -p "$OUT_DIR"

"$PIONC" build --release -o "$OUT_DIR/baseline" "$BASELINE/packages/fts/bench/pion_bench"
"$PIONC" build --release -o "$OUT_DIR/current" "$BENCH/pion_bench"
RAW="$OUT_DIR/raw.tsv"
QUERIES="$OUT_DIR/queries"
"$OUT_DIR/baseline" prepare "$DOCS" "$RAW" "$OUT_DIR/fts5.tsv" "$QUERIES" "$OUT_DIR/queries-fts5"
BYTES=$(wc -c < "$RAW")
for reps in 1 20; do
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "FTS default: $DOCS docs + $((reps * 30)) queries" \
    --impl "baseline='$OUT_DIR/baseline' run '$RAW' '$QUERIES' $reps" \
    --impl "current='$OUT_DIR/current' run '$RAW' '$QUERIES' $reps" \
    --baseline baseline --warmup 1 --rounds 5 --bytes "$BYTES" \
    --json-out "$OUT_DIR/$reps.json" --md-out "$OUT_DIR/$reps.md"
done
