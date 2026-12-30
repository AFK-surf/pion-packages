#!/bin/sh
# Head-to-head benchmark for packages/maps: Pion (--release) vs Go 1.27 `maps` +
# `slices.Sorted` vs Rust std `HashMap` (--release, LTO). Same LCG inputs,
# stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/maps/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -trimpath -o "$TMP/go" .)
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "$TMP/rust-target/release/maps_rust_bench" "$TMP/rust"

for spec in entries:100000:5 count:1000000:5; do
  work=${spec%%:*}
  rest=${spec#*:}
  n=${rest%%:*}
  iters=${rest#*:}
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "maps $work (n=$n x$iters)" \
    --impl "go=$TMP/go $work $n $iters" \
    --impl "rust=$TMP/rust $work $n $iters" \
    --impl "pion=$TMP/pion $work $n $iters" \
    --baseline go --warmup 1 --rounds 5 --ops $((n * iters))
done
