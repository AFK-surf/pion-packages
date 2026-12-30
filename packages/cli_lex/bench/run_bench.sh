#!/bin/sh
# Head-to-head benchmark: cli_lex (Pion Native) vs lexopt 0.3.2 (Rust --release) on the same
# command lines; stdout must be byte-identical (SHA-256 checked by bench_compare.py). Builds and
# inputs go to a fresh temporary directory, never into the worktree.
#   sh packages/cli_lex/bench/run_bench.sh [lines] [iters]
set -eu
BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/cli-lex-bench.XXXXXX")
LINES="${1:-20000}"
ITERS="${2:-20}"
python3 "$BENCH_DIR/gen_data.py" "$OUT_DIR/lines.txt" "$LINES"
pionc build --release -o "$OUT_DIR/pion_lex" "$BENCH_DIR/pion_lex" >/dev/null
mkdir -p "$OUT_DIR/rust_src"
cp -R "$BENCH_DIR/rust_lexopt/Cargo.toml" "$BENCH_DIR/rust_lexopt/src" "$OUT_DIR/rust_src/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --manifest-path "$OUT_DIR/rust_src/Cargo.toml"
OPS=$((LINES * ITERS))
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "cli_lex vs lexopt: lex ${LINES} command lines x ${ITERS}" \
  --impl "pion=$OUT_DIR/pion_lex $OUT_DIR/lines.txt $ITERS" \
  --impl "rust_lexopt=$OUT_DIR/rust-target/release/lexopt-bench-rust $OUT_DIR/lines.txt $ITERS" \
  --baseline rust_lexopt --warmup 1 --rounds 5 --ops "$OPS" \
  --md-out "$OUT_DIR/bench.md" --json-out "$OUT_DIR/bench.json"
echo "results: $OUT_DIR"
