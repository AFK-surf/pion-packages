#!/bin/sh
# Head-to-head: packages/tiff against Go golang.org/x/image/tiff, decoding five generated
# 1024 x 768 files to RGBA8. Needs python3 and go.
set -eu
PIONC="${PIONC:-pionc}"
ITERS="${TIFF_ITERS:-20}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -o "$TMP/go" .)
python3 "$DIR/gen_corpus.py" "$TMP/corpus"

for name in rgb8_raw rgb8_packbits rgb8_lzw_predictor rgb8_deflate_predictor gray16_lzw; do
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "TIFF $name 1024 x 768 -> RGBA8 (x$ITERS)" \
    --impl "go=$TMP/go decode $TMP/corpus/$name.tiff $ITERS" \
    --impl "pion=$TMP/pion decode $TMP/corpus/$name.tiff $ITERS" \
    --baseline go --warmup 1 --rounds 5 --bytes $((1024 * 768 * 4 * ITERS))
done
