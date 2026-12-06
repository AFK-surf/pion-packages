#!/bin/sh
# Builds the Folio W0 Rust oracle into OUT (default: $TMPDIR/folio-rust-oracle),
# never into the repository:
#   OUT/bin/folio-rust-oracle          native CLI, product-equivalent profile (opt-level "z", fat LTO)
#   OUT/bin/folio-rust-oracle-o3       native CLI, native-throughput reference (opt-level 3, fat LTO)
#   OUT/bin/folio-rust-oracle-prof     product-equivalent + symbols, line tables, frame pointers
#   OUT/wasm/pdf-worker.wasm           THE PRODUCT ARTIFACT: built by the pinned product script
#                                      (cargo, fat LTO, +simd128, then `wasm-opt -Oz`)
#   OUT/wasm/pdf-worker.cargo.wasm     the same build before wasm-opt (cargo's output)
#   OUT/wasm/pdf-worker.named.wasm     the cargo build again, not stripped, + linker map (size attribution)
#
#   WASM_OPT=/path/to/wasm-opt build.sh [OUT]
# Needs: the Rust toolchain the product CI pins (1.95.0) with the
# wasm32-unknown-unknown target, and binaryen's wasm-opt (the product pins
# version_125): WASM_OPT names it, otherwise `wasm-opt` on PATH is used. As in
# the product script, a build without wasm-opt fails.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
out=${1:-${TMPDIR:-/tmp}/folio-rust-oracle}
mkdir -p "$out/bin" "$out/wasm"
export CARGO_TARGET_DIR="$out/target"
export CARGO_INCREMENTAL=0

# Native CLI: product-equivalent, native-throughput reference, profiling build.
cargo build --locked --manifest-path "$root/Cargo.toml" --profile oracle
cp -f "$CARGO_TARGET_DIR/oracle/folio-rust-oracle" "$out/bin/folio-rust-oracle"
cargo build --locked --manifest-path "$root/Cargo.toml" --profile oracle-speed
cp -f "$CARGO_TARGET_DIR/oracle-speed/folio-rust-oracle" "$out/bin/folio-rust-oracle-o3"
CARGO_ENCODED_RUSTFLAGS="-Cforce-frame-pointers=yes" \
  cargo build --locked --manifest-path "$root/Cargo.toml" --profile oracle-prof \
  --target-dir "$out/target-prof"
cp -f "$out/target-prof/oracle-prof/folio-rust-oracle" "$out/bin/folio-rust-oracle-prof"

# Product wasm: run the pinned product script itself (its lock, profile, flags and wasm-opt line).
wasm_opt=${WASM_OPT:-}
if [ -z "$wasm_opt" ]; then
  wasm_opt=$(command -v wasm-opt || true)
fi
if [ -z "$wasm_opt" ] || [ ! -x "$wasm_opt" ]; then
  echo "build.sh: wasm-opt is required for the product artifact (set WASM_OPT or put wasm-opt on PATH)" >&2
  exit 1
fi
CARGO_TARGET_DIR="$out/target-wasm" PION_WASM_OPT="$wasm_opt" PION_NO_WASM_OPT=0 \
  sh "$root/monoid-pdf-wasm/build.sh" "$out/wasm"
cp -f "$out/target-wasm/wasm32-unknown-unknown/wasm-release/stillfail_pdf_wasm.wasm" \
  "$out/wasm/pdf-worker.cargo.wasm"

# Named sibling for size attribution: the same profile, with rustc told not to strip (the
# later flag wins) and the linker asked for a map. Its code and data must equal the cargo build's.
sep=$(printf '\037')
CARGO_ENCODED_RUSTFLAGS="-Ctarget-feature=+simd128${sep}-Cstrip=none${sep}-Clink-arg=--Map=$out/wasm/pdf-worker.named.map" \
  cargo build --locked --manifest-path "$root/monoid-pdf-wasm/Cargo.toml" --profile wasm-release \
  --target wasm32-unknown-unknown --target-dir "$out/target-wasm-named"
cp -f "$out/target-wasm-named/wasm32-unknown-unknown/wasm-release/stillfail_pdf_wasm.wasm" \
  "$out/wasm/pdf-worker.named.wasm"
ls -l "$out/bin" "$out/wasm"
