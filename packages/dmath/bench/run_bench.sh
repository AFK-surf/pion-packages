#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion_parse" "$DIR/pion_parse"
cc -O2 "$DIR/c_strtod.c" -o "$TMP/c_strtod"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "dmath: parse_double (50,000 ops)" \
  --impl "c_strtod=$TMP/c_strtod" \
  --impl "pion_dmath=$TMP/pion_parse" \
  --baseline c_strtod \
  --ops 50000 --warmup 1 --rounds 5

"$PIONC" build --release -o "$TMP/pion_trans" "$DIR/pion_trans"
cc -O2 "$DIR/c_libm.c" -lm -o "$TMP/c_libm"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "dmath: transcendental sin/cos/exp/ln/pow (5,000,000 ops vs C libm -O2)" \
  --impl "c_libm=$TMP/c_libm" \
  --impl "pion_dmath=$TMP/pion_trans" \
  --baseline c_libm \
  --ops 5000000 --warmup 1 --rounds 5

"$PIONC" build --release -o "$TMP/pion_fmt" "$DIR/pion_fmt"
for kind in int milli bits; do
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "dmath: shortest binary64 formatting, $kind (1,000,000 ops vs Node.js)" \
    --impl "node=node $DIR/node_fmt.mjs $kind" \
    --impl "pion_format=$TMP/pion_fmt $kind" \
    --impl "pion_write=$TMP/pion_fmt write-$kind" \
    --baseline node \
    --ops 1000000 --warmup 1 --rounds 5
done
