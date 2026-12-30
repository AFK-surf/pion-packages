#!/bin/sh
# Head-to-head: packages/stl against the Rust `stl_io` crate (--release):
# 1. Binary STL: 512 x 512 grid (524,288 triangles, ~26.2 MB, with "solid " header)
# 2. ASCII STL: 128 x 128 grid (32,768 triangles, ~7.6 MB)
# Both hash every triangle's normal + 3 vertices (12 f32 bits) in file order.
# Needs python3 and cargo.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/stl_rust_bench" "$TMP/rust"
python3 "$DIR/gen_stl.py" binary "$TMP/grid_bin.stl" 512
python3 "$DIR/gen_stl.py" ascii "$TMP/grid_asc.stl" 128

BIN_BYTES=$(wc -c < "$TMP/grid_bin.stl" | tr -d ' ')
ASC_BYTES=$(wc -c < "$TMP/grid_asc.stl" | tr -d ' ')

python3 "$ROOT/scripts/bench_compare.py" \
  --title "stl binary parse (512 x 512 grid, $BIN_BYTES bytes x 10)" \
  --impl "rust=$TMP/rust $TMP/grid_bin.stl 10" \
  --impl "pion=$TMP/pion $TMP/grid_bin.stl 10" \
  --baseline rust --warmup 1 --rounds 5 --ops 10 --bytes $((BIN_BYTES * 10))

python3 "$ROOT/scripts/bench_compare.py" \
  --title "stl ascii parse (128 x 128 grid, $ASC_BYTES bytes x 5)" \
  --impl "rust=$TMP/rust $TMP/grid_asc.stl 5" \
  --impl "pion=$TMP/pion $TMP/grid_asc.stl 5" \
  --baseline rust --warmup 1 --rounds 5 --ops 5 --bytes $((ASC_BYTES * 5))
