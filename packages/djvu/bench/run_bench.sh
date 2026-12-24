#!/bin/sh
# Benchmark runner for packages/djvu (pure-Pion --release decode throughput and SHA-256).
# Optionally set DJVU_REF_CMD to a black-box external reference command accepting `<file> <iters>`,
# decoding `<iters>` iterations, and writing only the final frame as P6 PPM (RGB24) to stdout.
set -eu
PIONC="${PIONC:-pionc}"
ITERS="${DJVU_ITERS:-200}"
REF_CMD="${DJVU_REF_CMD:-}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
FIX="$DIR/../fixtures"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"

run_case() {
  name="$1"
  rel="$2"
  pixels="$3"
  if [ -n "$REF_CMD" ]; then
    python3 "$ROOT/scripts/bench_compare.py" \
      --title "DjVu $name -> PPM RGB24 (x$ITERS)" \
      --impl "ref=$REF_CMD $FIX/$rel $ITERS" \
      --impl "pion=$TMP/pion decode_ppm $FIX/$rel $ITERS" \
      --baseline ref --warmup 1 --rounds 5 --bytes $((pixels * 3 * ITERS))
  else
    python3 "$ROOT/scripts/bench_compare.py" \
      --title "DjVu $name -> RGBA8 (x$ITERS)" \
      --impl "pion=$TMP/pion decode $FIX/$rel $ITERS" \
      --baseline pion --warmup 1 --rounds 5 --bytes $((pixels * 4 * ITERS))
  fi
}

run_case "m1/single_text (200x110 bilevel)" "m1/single_text.djvu" $((200 * 110))
run_case "m2/photo_progressive (70x45 4-chunk IW44)" "m2/photo_progressive.djvu" $((70 * 45))
run_case "m2/photo_wide_147x40 (147x40 IW44)" "m2/photo_wide_147x40.djvu" $((147 * 40))
run_case "m2/compound_fg44 (96x60 3-layer FG44)" "m2/compound_fg44.djvu" $((96 * 60))
run_case "m2/compound_palette (96x60 3-layer FGbz)" "m2/compound_palette.djvu" $((96 * 60))
run_case "m2/iw_gray_200slices (33x9 200-slice IW44)" "m2/iw_gray_200slices.djvu" $((33 * 9))
