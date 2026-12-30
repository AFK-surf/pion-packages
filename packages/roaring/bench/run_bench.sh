#!/bin/sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build --locked -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/roaring_rust_bench" "$TMP/rust"

# Compare complete payloads and read them with the opposite implementation.
for kind in sparse dense mixed; do
  "$TMP/rust" write-wire "$kind" "$TMP/rust.bin"
  "$TMP/pion" write-wire "$kind" "$TMP/pion.bin"
  cmp "$TMP/rust.bin" "$TMP/pion.bin"
  "$TMP/rust" roundtrip-wire "$TMP/pion.bin" "$TMP/rust-roundtrip.bin"
  "$TMP/pion" roundtrip-wire "$TMP/rust.bin" "$TMP/pion-roundtrip.bin"
  cmp "$TMP/pion.bin" "$TMP/rust-roundtrip.bin"
  cmp "$TMP/rust.bin" "$TMP/pion-roundtrip.bin"
  printf '%s ' "$kind"
  (cd "$TMP" && sha256sum rust.bin)
done
if [ -n "${ROARING_FIXTURES:-}" ]; then
  for fixture in bitmapwithruns.bin bitmapwithoutruns.bin; do
    "$TMP/rust" roundtrip-wire "$ROARING_FIXTURES/$fixture" "$TMP/rust.bin"
    "$TMP/pion" roundtrip-wire "$ROARING_FIXTURES/$fixture" "$TMP/pion.bin"
    cmp "$ROARING_FIXTURES/$fixture" "$TMP/rust.bin"
    cmp "$TMP/rust.bin" "$TMP/pion.bin"
    printf '%s ' "$fixture"
    (cd "$TMP" && sha256sum rust.bin)
  done
fi

if [ "${1:-}" = "--wire-only" ]; then exit 0; fi

for kind in sparse dense mixed; do
  for spec in union:100 intersection:100 contains:5 serialize:100 deserialize:100; do
    work=${spec%%:*}
    iters=${spec#*:}
    ops=$iters
    if [ "$work" = contains ]; then ops=$((iters * 1000000)); fi
    python3 "$ROOT/scripts/bench_compare.py" \
      --title "roaring $work ($kind, x$iters)" \
      --impl "rust=$TMP/rust $work $kind $iters" \
      --impl "pion=$TMP/pion $work $kind $iters" \
      --baseline rust --warmup 1 --rounds 5 --ops "$ops"
  done
done
