#!/bin/sh
# Head-to-head benchmark: packages/audio_dsp vs standalone Rust (--release),
# running 300 frames (6 s at 48 kHz) of NLMS AEC + adaptive RTP jitter buffering.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "audio_dsp NLMS AEC + jitter buffer (300 frames @ 48 kHz)" \
  --impl "rust=$TMP/rust-target/release/audio_dsp_rust_bench" \
  --impl "pion=$TMP/pion" \
  --baseline rust --warmup 1 --rounds 5 --ops 300
