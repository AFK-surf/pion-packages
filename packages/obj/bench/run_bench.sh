#!/bin/sh
# Head-to-head: packages/obj against the Rust `tobj` crate 4.0.3 (--release, `use_f64`
# so both round each value once from the correctly rounded double): parse a generated
# 512 x 512 grid OBJ (v / vt / vn, `f v/vt/vn` quads and negative-index triangles,
# groups, materials, smoothing groups) with fan triangulation and hash every corner.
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
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/obj_rust_bench" "$TMP/rust"
python3 "$DIR/gen_obj.py" "$TMP/grid.obj" 512

python3 "$ROOT/scripts/bench_compare.py" \
  --title "obj parse (512 x 512 grid OBJ, $(wc -c < "$TMP/grid.obj") bytes x 5)" \
  --impl "rust=$TMP/rust $TMP/grid.obj 5" \
  --impl "pion=$TMP/pion $TMP/grid.obj 5" \
  --baseline rust --warmup 1 --rounds 5 --ops 5
