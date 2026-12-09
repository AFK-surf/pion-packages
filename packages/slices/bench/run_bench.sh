#!/bin/sh
# Head-to-head benchmark for packages/slices: Pion (--release) vs Go 1.27
# `slices` vs Rust std slices/iterators (--release, LTO). Inputs come from the
# same LCG; stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/slices/bench/run_bench.sh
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
cp "$TMP/rust-target/release/slices_rust_bench" "$TMP/rust"

for spec in sort_by:200000:5 map_filter:1000000:10 dedup:1000000:10 binary_search:250000:10; do
  work=${spec%%:*}
  rest=${spec#*:}
  n=${rest%%:*}
  iters=${rest#*:}
  ops=$((n * iters))
  [ "$work" = binary_search ] && ops=$((4 * n * iters))
  python3 "$ROOT/scripts/bench_compare.py" \
    --title "slices $work (n=$n x$iters)" \
    --impl "go=$TMP/go $work $n $iters" \
    --impl "rust=$TMP/rust $work $n $iters" \
    --impl "pion=$TMP/pion $work $n $iters" \
    --baseline go --warmup 1 --rounds 5 --ops "$ops"
done
