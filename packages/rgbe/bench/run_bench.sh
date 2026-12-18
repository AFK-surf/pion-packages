#!/usr/bin/env sh
# Head-to-head: packages/rgbe vs three.js r187 HDRLoader (Node.js) on the same
# 2048 x 1024 adaptive-RLE .hdr file; stdout (dimensions + FNV-1a of the decoded
# float32 / half-float buffer) must be byte-identical.
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/rgbe"
PIONC="${PIONC:-pionc}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/rgbe_bench" "$PKG_DIR/bench/pion"
"$TMP/rgbe_bench" gen "$TMP/sky.hdr"
mkdir -p "$TMP/node"
cp "$PKG_DIR/bench/node/ref.mjs" "$TMP/node/ref.mjs"
(cd "$TMP/node" && echo '{"type":"module"}' > package.json && npm install --no-audit --no-fund --silent three@0.187.0)
BYTES=$(wc -c < "$TMP/sky.hdr")
ITERS="${ITERS:-10}"
for mode in f16 f32; do
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "rgbe: decode 2048x1024 RLE .hdr to $mode x$ITERS" \
    --warmup 1 --rounds 5 --bytes $((BYTES * ITERS)) --ops "$ITERS" \
    --baseline three_r187 \
    --impl "three_r187=node $TMP/node/ref.mjs $mode $TMP/sky.hdr $ITERS" \
    --impl "pion_native=$TMP/rgbe_bench $mode $TMP/sky.hdr $ITERS"
done
