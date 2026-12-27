#!/bin/sh
# Reproducible pure-Pion self-benchmark for packages/chisel.
# Measures each workload via scripts/bench_compare.py (--warmup 1 --rounds 5) with mandatory
# stdout SHA-256 verification across every round. No license-incompatible external binary is invoked.
#
#   PIONC=/path/to/pionc PYTHON=python3 sh packages/chisel/bench/run_bench.sh [out_dir]
set -eu
PIONC="${PIONC:-pionc}"
PYTHON="${PYTHON:-python3}"
WARMUP="${CHISEL_WARMUP:-1}"
ROUNDS="${CHISEL_ROUNDS:-5}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
OUT="${1:-}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/chisel_bench" "$DIR/pion"

if [ -n "$OUT" ]; then
  mkdir -p "$OUT"
fi

for mode in flange_glb bracket_audit grid20_csg quad_preview_256; do
  echo "==> $mode"
  if [ -n "$OUT" ]; then
    "$PYTHON" "$ROOT/scripts/bench_compare.py" \
      --impl "pion=$TMP/chisel_bench $mode" \
      --warmup "$WARMUP" --rounds "$ROUNDS" --ops 1 \
      --title "chisel $mode" \
      --json-out "$OUT/$mode.json"
  else
    "$PYTHON" "$ROOT/scripts/bench_compare.py" \
      --impl "pion=$TMP/chisel_bench $mode" \
      --warmup "$WARMUP" --rounds "$ROUNDS" --ops 1 \
      --title "chisel $mode"
  fi
done
