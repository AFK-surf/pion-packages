#!/bin/sh
# Head-to-head benchmark for packages/table: Pion (--release) vs Rust
# comfy-table (rev e8e1b89, --release, LTO) for `render` (UTF8_FULL, fitted
# to 100 columns) and vs Go 1.27 text/tabwriter for `align`. Same 2,000-row
# input; stdout SHA-256 must match.
#   PIONC=/path/to/pionc sh packages/table/bench/run_bench.sh
set -eu
export PATH="$HOME/.cargo/bin:$PATH"
PIONC="${PIONC:-pionc}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 "$DIR/gen_rows.py" "$TMP/rows.tsv"
"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"
(cd "$DIR/go" && go build -trimpath -o "$TMP/go" .)
CARGO_TARGET_DIR="$TMP/rust-target" cargo build -q --release --manifest-path "$DIR/rust/Cargo.toml"
cp "$TMP/rust-target/release/table_rust_bench" "$TMP/rust"
BYTES=$(wc -c < "$TMP/rows.tsv" | tr -d ' ')

python3 "$ROOT/scripts/bench_compare.py" \
  --title "table render (2,000 x 6 cells, UTF8_FULL, fit to 100 columns, x20)" \
  --impl "rust=$TMP/rust render $TMP/rows.tsv 20" \
  --impl "pion=$TMP/pion render $TMP/rows.tsv 20" \
  --baseline rust --warmup 1 --rounds 5 --bytes $((BYTES * 20))
python3 "$ROOT/scripts/bench_compare.py" \
  --title "table align_columns vs text/tabwriter (2,000 x 6 cells, x50)" \
  --impl "go=$TMP/go align $TMP/rows.tsv 50" \
  --impl "pion=$TMP/pion align $TMP/rows.tsv 50" \
  --baseline go --warmup 1 --rounds 5 --bytes $((BYTES * 50))
