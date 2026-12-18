#!/bin/sh
# Head-to-head: packages/mp3 against Symphonia 0.5.5 (Rust, --release), decoding a 51 s
# 48 kHz stereo 224 kbit/s MP3 with gapless trimming. Needs ffmpeg (libmp3lame) and cargo.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/mp3_rust_bench" "$TMP/rust"

ffmpeg -v error -y -f lavfi \
  -i "aevalsrc=0.3*sin(2*PI*440*t)+0.2*sin(2*PI*(100+300*t)*t)+0.2*lt(mod(t\,0.25)\,0.002)|0.3*sin(2*PI*554*t)+0.15*sin(2*PI*7000*t)+0.1*random(0)-0.05:s=48000:d=51" \
  -c:a libmp3lame -b:a 224k "$TMP/long48.mp3"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "mp3 decode (51 s, 48 kHz stereo, 224 kbit/s, 1.4 MB x 5)" \
  --impl "rust=$TMP/rust decode $TMP/long48.mp3 5" \
  --impl "pion=$TMP/pion decode $TMP/long48.mp3 5" \
  --baseline rust --warmup 1 --rounds 5 --ops 5
