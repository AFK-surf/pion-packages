#!/bin/sh
# Head-to-head benchmark: Pion Native (--release) vs Go stdlib (crypto/hmac + sha256)
# Workload: 20,000 RFC 6238 TOTP-SHA256 (8-digit) generations.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-totp-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC_BIN="${PIONC:-pionc}"

mkdir -p "$BIN_DIR" "$OUT_DIR/go-build"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_totp_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Go stdlib benchmark"
cp "$BENCH_DIR/go/go.mod" "$BENCH_DIR/go/main.go" "$OUT_DIR/go-build/"
(cd "$OUT_DIR/go-build" && go build -o "$BIN_DIR/go_totp_bench" .)

python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "totp-sha256 20k ops" \
  --impl "pion=$BIN_DIR/pion_totp_bench" \
  --impl "go_stdlib=$BIN_DIR/go_totp_bench" \
  --baseline go_stdlib \
  --warmup 1 --rounds 5 \
  --md-out "$OUT_DIR/totp.md" --json-out "$OUT_DIR/totp.json"
