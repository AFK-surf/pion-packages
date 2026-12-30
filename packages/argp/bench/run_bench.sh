#!/bin/sh
# Head-to-head benchmark: argp (Pion Native) vs pico-args 0.5.0 (Rust --release) vs Go flag on the
# same command lines and the same declaration; stdout must be byte-identical (SHA-256 checked by
# bench_compare.py). Builds and inputs go to a fresh temporary directory, never into the worktree.
#   sh packages/argp/bench/run_bench.sh [lines] [iters]
set -eu
BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/argp-bench.XXXXXX")
LINES="${1:-20000}"
ITERS="${2:-20}"
PIONC="${PIONC:-pionc}"
python3 "$BENCH_DIR/gen_data.py" "$OUT_DIR/lines.txt" "$LINES"
"$PIONC" build --release -o "$OUT_DIR/pion_argp" "$BENCH_DIR/pion_argp" >/dev/null
mkdir -p "$OUT_DIR/rust_src" "$OUT_DIR/go_src"
cp -R "$BENCH_DIR/rust_pico/Cargo.toml" "$BENCH_DIR/rust_pico/src" "$OUT_DIR/rust_src/"
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --manifest-path "$OUT_DIR/rust_src/Cargo.toml"
cp "$BENCH_DIR/go_flag/go.mod" "$BENCH_DIR/go_flag/main.go" "$OUT_DIR/go_src/"
(cd "$OUT_DIR/go_src" && GOFLAGS=-mod=mod go build -o "$OUT_DIR/go_flag" .)
OPS=$((LINES * ITERS))
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "argp vs pico-args vs Go flag: parse ${LINES} command lines x ${ITERS}" \
  --impl "pion=$OUT_DIR/pion_argp $OUT_DIR/lines.txt $ITERS" \
  --impl "rust_pico_args=$OUT_DIR/rust-target/release/argp-bench-pico $OUT_DIR/lines.txt $ITERS" \
  --impl "go_flag=$OUT_DIR/go_flag $OUT_DIR/lines.txt $ITERS" \
  --baseline rust_pico_args --warmup 1 --rounds 5 --ops "$OPS" \
  --md-out "$OUT_DIR/bench.md" --json-out "$OUT_DIR/bench.json"
echo "results: $OUT_DIR"
