#!/bin/sh
# Head-to-head: packages/image_probe against the Rust `imagesize` crate 0.14.0
# (--release): the size of 8 in-memory files, IMAGE_PROBE_ITERS times, for generated
# headers (gen_corpus.py) and really encoded images (gen_real_corpus.py). Needs python3,
# cargo, ffmpeg with libwebp and an AV1 decoder, and network access.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
ITERS="${IMAGE_PROBE_ITERS:-200000}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --locked --manifest-path "$DIR/rust/Cargo.toml"
python3 "$DIR/gen_corpus.py" "$TMP/synthetic"
python3 "$DIR/gen_real_corpus.py" "$TMP/real"

for corpus in synthetic real; do
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "image header probe ($corpus corpus, 8 files x $ITERS)" \
    --impl "rust=$TMP/rust-target/release/image_probe_rust_bench $TMP/$corpus $ITERS" \
    --impl "pion=$TMP/pion $TMP/$corpus $ITERS" \
    --baseline rust --warmup 1 --rounds 5 --ops $((8 * ITERS))
done
