#!/bin/sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/ogg_rust_bench" "$TMP/rust"

echo "=== Cross-implementation wire interoperability check ==="
"$TMP/rust" write-wire "$TMP/rust.ogg"
"$TMP/pion" write-wire "$TMP/pion.ogg"
"$TMP/pion" verify-wire "$TMP/rust.ogg" > "$TMP/pion_reads_rust.txt"
"$TMP/rust" verify-wire "$TMP/pion.ogg" > "$TMP/rust_reads_pion.txt"
"$TMP/pion" verify-wire "$TMP/pion.ogg" > "$TMP/pion_reads_pion.txt"
"$TMP/rust" verify-wire "$TMP/rust.ogg" > "$TMP/rust_reads_rust.txt"
cmp "$TMP/pion_reads_rust.txt" "$TMP/rust_reads_pion.txt"
cmp "$TMP/pion_reads_rust.txt" "$TMP/pion_reads_pion.txt"
cmp "$TMP/pion_reads_rust.txt" "$TMP/rust_reads_rust.txt"
cat "$TMP/pion_reads_rust.txt"

if [ "${1:-}" = "--wire-only" ]; then exit 0; fi

# Run head-to-head benchmarks (1 warmup, 5 alternating rounds, stdout SHA-256 verified)
python3 "$ROOT/scripts/bench_compare.py" \
  --title "ogg write (2000 pkts, ~2.7 MB x 10 = 27 MB)" \
  --impl "rust=$TMP/rust write 10" \
  --impl "pion=$TMP/pion write 10" \
  --baseline rust --warmup 1 --rounds 5 --ops 20000

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ogg read (2000 pkts, 2 streams, 3.8 MB x 10 = 38 MB)" \
  --impl "rust=$TMP/rust read $TMP/rust.ogg 10" \
  --impl "pion=$TMP/pion read $TMP/rust.ogg 10" \
  --baseline rust --warmup 1 --rounds 5 --ops 20000

python3 "$ROOT/scripts/bench_compare.py" \
  --title "ogg roundtrip (2000 pkts, 2 streams, 3.8 MB x 5 = 19 MB)" \
  --impl "rust=$TMP/rust roundtrip 5" \
  --impl "pion=$TMP/pion roundtrip 5" \
  --baseline rust --warmup 1 --rounds 5 --ops 10000
