#!/bin/sh
# Head-to-head benchmark: Pion Native (--release) vs Go `golang.org/x/net/publicsuffix`
# Workload: 20,000 registrable_domain (eTLD+1) lookups across ICANN, Private, wildcard & exception rules.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-psl-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC_BIN="${PIONC:-pionc}"

mkdir -p "$BIN_DIR" "$OUT_DIR/go-build"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_psl_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Go x/net/publicsuffix benchmark"
cp "$BENCH_DIR/go/go.mod" "$BENCH_DIR/go/main.go" "$OUT_DIR/go-build/"
(cd "$OUT_DIR/go-build" && go build -mod=mod -o "$BIN_DIR/go_psl_bench" .)

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "psl registrable_domain 20k lookups" \
  --impl "pion=$BIN_DIR/pion_psl_bench" \
  --impl "go_xnet=$BIN_DIR/go_psl_bench" \
  --baseline go_xnet \
  --warmup 1 --rounds 5 \
  --md-out "$OUT_DIR/psl.md" --json-out "$OUT_DIR/psl.json"
