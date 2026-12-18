#!/bin/sh
# Head-to-head: packages/gltf against the Rust `gltf` crate 1.4.1 (--release): parse a
# generated 512 x 512 grid GLB (interleaved POSITION/NORMAL, TEXCOORD_0, u32 and u16
# indices) and decode every attribute and index buffer. Needs python3 and cargo.
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/gltf_rust_bench" "$TMP/rust"
python3 "$DIR/gen_mesh.py" "$TMP/grid.glb" 512

python3 "$ROOT/scripts/bench_compare.py" \
  --title "gltf parse + decode (512 x 512 grid GLB, $(wc -c < "$TMP/grid.glb") bytes x 10)" \
  --impl "rust=$TMP/rust $TMP/grid.glb 10" \
  --impl "pion=$TMP/pion $TMP/grid.glb 10" \
  --baseline rust --warmup 1 --rounds 5 --ops 10
