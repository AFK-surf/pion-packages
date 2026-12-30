#!/bin/sh
# Head-to-head benchmark: Pion Native (--release, single-threaded) vs Go `golang.org/x/crypto/argon2` (amd64 ASM + goroutines)
# Workloads: 4x Argon2id (m=16384 KiB, t=2, out=32B) at BOTH p=1 and default p=4.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-argon2-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC_BIN="${PIONC:-pionc}"

mkdir -p "$BIN_DIR" "$OUT_DIR/go-build"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_argon2_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Go x/crypto/argon2 benchmark"
cp "$BENCH_DIR/go/go.mod" "$BENCH_DIR/go/main.go" "$OUT_DIR/go-build/"
(cd "$OUT_DIR/go-build" && go build -mod=mod -o "$BIN_DIR/go_argon2_bench" .)

for MODE in p1 p4; do
  echo ""
  echo "=== Argon2id $MODE ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "argon2id 4x (m=16MiB, t=2, $MODE)" \
    --impl "pion=$BIN_DIR/pion_argon2_bench $MODE" \
    --impl "go_xcrypto=$BIN_DIR/go_argon2_bench $MODE" \
    --baseline go_xcrypto \
    --warmup 1 --rounds 5 \
    --md-out "$OUT_DIR/argon2_$MODE.md" --json-out "$OUT_DIR/argon2_$MODE.json"
done
