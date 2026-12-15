#!/bin/sh
# Head-to-head lookup benchmark for packages/tzdb: Pion Native (--release) vs Rust jiff-tzdb 1.0.0
# (--release, LTO). Both embed tzdata 2026f and print identical stdout (checked by SHA-256).
#   sh packages/tzdb/bench/run_bench.sh [rounds]
# Builds, Cargo target / lockfile and reports stay under a mktemp directory.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
ROUNDS="${1:-200}"
OUT_DIR="${TZDB_BENCH_OUT:-$(mktemp -d)}"
BIN_DIR="$OUT_DIR/bin"
PIONC_BIN="${PIONC:-$(command -v pionc)}"
[ -d "${HOME:-}/.cargo/bin" ] && PATH="${HOME}/.cargo/bin:$PATH" && export PATH
mkdir -p "$BIN_DIR" "$OUT_DIR/rust_src"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_tzdb" "$BENCH_DIR/pion_tzdb"

echo "==> Building Rust jiff-tzdb benchmark (--release, build and lockfile in $OUT_DIR)"
cp -R "$BENCH_DIR/rust_tzdb/Cargo.toml" "$BENCH_DIR/rust_tzdb/src" "$OUT_DIR/rust_src/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --quiet --manifest-path "$OUT_DIR/rust_src/Cargo.toml" \
  || CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --quiet --offline --manifest-path "$OUT_DIR/rust_src/Cargo.toml"
cp "$OUT_DIR/rust-target/release/tzdb-bench-rust" "$BIN_DIR/rust_tzdb"

N=598
run() { # mode rounds ops title
  echo ""
  echo "=== $4 ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" --title "$4" \
    --impl "pion=$BIN_DIR/pion_tzdb $1 $2" \
    --impl "rust_jiff_tzdb=$BIN_DIR/rust_tzdb $1 $2" \
    --baseline rust_jiff_tzdb --warmup 1 --rounds 5 --ops "$3" \
    --md-out "$OUT_DIR/$1.md" --json-out "$OUT_DIR/$1.json"
}
run exact "$ROUNDS" $((N * ROUNDS)) "Hot exact lookup: $N names x $ROUNDS rounds"
run upper "$ROUNDS" $((N * ROUNDS)) "Hot ignore-case lookup: $N upper-cased names x $ROUNDS rounds"
run miss "$ROUNDS" $((N * ROUNDS)) "Unknown names (exact + ignore-case): $N x $ROUNDS rounds"
run walk "$ROUNDS" $((N * ROUNDS)) "Full traversal: available() then get each, x $ROUNDS"
run cold 1 1 "Cold: process start + one ignore-case lookup"
echo ""
echo "Reports: $OUT_DIR/*.md"
