#!/bin/sh
# Builds the Folio W0 Rust oracle into OUT (default: $TMPDIR/folio-rust-oracle),
# never into the repository:
#   OUT/bin/folio-rust-oracle        native CLI, product profile knobs
#   OUT/bin/folio-rust-oracle-prof   same code generation + symbols, line tables, frame pointers
#   OUT/wasm/pdf-worker.raw.wasm     product crate, product profile, +simd128, before wasm-opt
#   OUT/wasm/pdf-worker.named.wasm   same build, not stripped (name section kept) + linker map
#   OUT/wasm/pdf-worker.opt.wasm     raw + the product's `wasm-opt -Oz` line (only if WASM_OPT is set)
#
#   build.sh [OUT]
# Needs: the Rust toolchain the product CI pins (1.95.0) with the
# wasm32-unknown-unknown target. Set WASM_OPT to a binaryen `wasm-opt` to also
# produce the optimized artifact.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
out=${1:-${TMPDIR:-/tmp}/folio-rust-oracle}
mkdir -p "$out/bin" "$out/wasm"
export CARGO_TARGET_DIR="$out/target"
export CARGO_INCREMENTAL=0

# Native CLI.
cargo build --locked --manifest-path "$root/Cargo.toml" --profile oracle
cp -f "$CARGO_TARGET_DIR/oracle/folio-rust-oracle" "$out/bin/folio-rust-oracle"
CARGO_ENCODED_RUSTFLAGS="-Cforce-frame-pointers=yes" \
  cargo build --locked --manifest-path "$root/Cargo.toml" --profile oracle-prof \
  --target-dir "$out/target-prof"
cp -f "$out/target-prof/oracle-prof/folio-rust-oracle" "$out/bin/folio-rust-oracle-prof"

# Product wasm: the pinned crate, its own lock and profile, the flags of its build.sh.
wasm_manifest="$root/monoid-pdf-wasm/Cargo.toml"
CARGO_ENCODED_RUSTFLAGS="-Ctarget-feature=+simd128" \
  cargo build --locked --manifest-path "$wasm_manifest" --profile wasm-release \
  --target wasm32-unknown-unknown --target-dir "$out/target-wasm"
cp -f "$out/target-wasm/wasm32-unknown-unknown/wasm-release/stillfail_pdf_wasm.wasm" \
  "$out/wasm/pdf-worker.raw.wasm"

# Named sibling for size attribution: the same profile, with rustc told not to strip (the
# later flag wins) and the linker asked for a map. Its code and data must equal the raw build's.
sep=$(printf '\037')
CARGO_ENCODED_RUSTFLAGS="-Ctarget-feature=+simd128${sep}-Cstrip=none${sep}-Clink-arg=--Map=$out/wasm/pdf-worker.named.map" \
  cargo build --locked --manifest-path "$wasm_manifest" --profile wasm-release \
  --target wasm32-unknown-unknown --target-dir "$out/target-wasm-named"
cp -f "$out/target-wasm-named/wasm32-unknown-unknown/wasm-release/stillfail_pdf_wasm.wasm" \
  "$out/wasm/pdf-worker.named.wasm"

if [ -n "${WASM_OPT:-}" ]; then
  "$WASM_OPT" -Oz --strip-debug --strip-producers \
    --enable-bulk-memory --enable-nontrapping-float-to-int \
    --enable-sign-ext --enable-mutable-globals --enable-simd \
    "$out/wasm/pdf-worker.raw.wasm" -o "$out/wasm/pdf-worker.opt.wasm"
fi
ls -l "$out/bin" "$out/wasm"
