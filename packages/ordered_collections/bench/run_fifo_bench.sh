#!/bin/sh
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
"${PIONC:-pionc}" build --release -o "$TMP/pion" "$DIR/fifo_pion"
CARGO_TARGET_DIR="$TMP/target" cargo build --offline --locked --release --manifest-path "$DIR/fifo_rust/Cargo.toml"
for mode in fifo deque map; do
  ops=2000000
  set --
  if [ "$mode" = fifo ]; then
    set -- --impl "compact=$TMP/pion compact"
  elif [ "$mode" = map ]; then
    ops=1000000
  fi
  python3 "$ROOT/scripts/bench_compare.py" --title "ordered_collections $mode" \
    --impl "rust=$TMP/target/release/fifo_bench $mode" --impl "pion=$TMP/pion $mode" "$@" \
    --baseline rust --ops "$ops" --warmup 1 --rounds 5
done
