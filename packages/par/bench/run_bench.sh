#!/bin/sh
# Head-to-head: packages/par against a Go goroutine pool doing the same work, 4 workers
# each, plus packages/par with 1 worker to show the gain from threads.
#   coarse: 2,000 items of 100,000 xorshift steps (the work dominates)
#   fine:   50,000 items of 100 steps, one item per claim (the scheduling shows)
# Needs python3 and go.
set -eu
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -o "$TMP/go" .)

for mode in map pipe; do
  for load in "coarse 2000 100000" "fine 50000 100"; do
    set -- $load
    python3 "$ROOT/scripts/bench_compare.py" \
      --title "par $mode $1 ($2 items x $3 steps)" \
      --impl "go=$TMP/go $mode 4 $2 $3" \
      --impl "pion=$TMP/pion $mode 4 $2 $3" \
      --impl "pion_1_worker=$TMP/pion $mode 1 $2 $3" \
      --baseline go --warmup 1 --rounds 5 --ops "$2"
  done
done
