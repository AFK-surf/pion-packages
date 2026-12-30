#!/bin/sh
# Head-to-head benchmark for packages/docx: Pion (--release) vs Rust docx-rs (--release, LTO).
# Same DOCX corpus, stdout SHA-256 must match byte-for-byte.
#   PIONC=/path/to/pionc sh packages/docx/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_corpus.py" "$TMP/report.docx" 80
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$TMP/rust-target}" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "${CARGO_TARGET_DIR:-$TMP/rust-target}/release/docx_rust_bench" "$TMP/rust"

BYTES=$(wc -c < "$TMP/report.docx" | tr -d ' ')
ITERS=20

python3 "$ROOT/scripts/bench_compare.py" \
  --title "docx parse + plain-text extraction (80 sections, 40 tables, ${BYTES} B zip x${ITERS})" \
  --impl "rust_docx_rs=$TMP/rust $TMP/report.docx $ITERS" \
  --impl "pion=$TMP/pion $TMP/report.docx $ITERS" \
  --baseline rust_docx_rs --warmup 1 --rounds 5 --bytes $((BYTES * ITERS))
