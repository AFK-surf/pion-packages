#!/bin/sh
# Head-to-head benchmark for packages/cjk_typeset: Pion (--release) vs the Python
# reference implementation (same algorithm, same integer arithmetic). Same corpus,
# stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/cjk_typeset/bench/run_bench.sh
set -eu
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" "$TMP/corpus.txt" 400
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
BYTES=$(wc -c < "$TMP/corpus.txt" | tr -d ' ')
ITERS="${ITERS:-1}"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "cjk_typeset M0 layout (400 paragraphs x 6 grid widths, x$ITERS)" \
  --impl "python=python3 -I $DIR/ref/cjk_typeset_ref.py $TMP/corpus.txt $ITERS" \
  --impl "pion=$TMP/pion $TMP/corpus.txt $ITERS" \
  --baseline python --warmup 1 --rounds 5 --bytes $((BYTES * 6 * ITERS)) --ops $((2400 * ITERS)) ${MD_OUT:+--md-out "$MD_OUT"}
