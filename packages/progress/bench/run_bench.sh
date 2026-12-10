#!/bin/sh
# Head-to-head benchmark for packages/progress: Pion (--release) vs Rust
# indicatif (rev e946637, --release, LTO) formatting the same 200,000
# pseudo-random values with all seven human formatters; stdout SHA-256 must
# match. Bar rendering itself has no clock-free public API in indicatif, so
# it is compared by the 400 rendered states in src/vectors_indicatif_test.pion
# instead of timed here.
#   PIONC=/path/to/pionc sh packages/progress/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "$TMP/rust-target/release/progress_rust_bench" "$TMP/rust"

python3 "$ROOT/scripts/bench_compare.py" \
  --title "progress formatters (200,000 values x 7 formats)" \
  --impl "rust=$TMP/rust 200000" \
  --impl "pion=$TMP/pion 200000" \
  --baseline rust --warmup 1 --rounds 5 --ops 1400000
