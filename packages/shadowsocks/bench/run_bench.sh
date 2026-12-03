#!/bin/sh
# Head-to-head benchmark runner for packages/shadowsocks: Pion Native vs Go stdlib.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-shadowsocks-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC="${PIONC:-pionc}"
MIB="${MIB:-16}"
OPS="${OPS:-5000}"
mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_ss_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Go stdlib benchmark ($(go version))"
(cd "$BENCH_DIR/go" && GOFLAGS=-trimpath go build -o "$BIN_DIR/go_ss_bench" .)

echo ""
echo "=== W1: SIP004 AES-128-GCM Stream ($MIB MiB write_connect + feed) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Shadowsocks SIP004 AES-128-GCM Stream ($MIB MiB)" \
  --impl "pion=$BIN_DIR/pion_ss_bench stream $MIB" \
  --impl "go_stdlib=$BIN_DIR/go_ss_bench stream $MIB" \
  --baseline go_stdlib \
  --warmup 1 --rounds 5 --bytes $((MIB * 1048576)) \
  --md-out "$OUT_DIR/stream.md" --json-out "$OUT_DIR/stream.json"

echo ""
echo "=== W2: SIP004 AES-256-GCM UDP Datagrams ($OPS seal+open with replay guard) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Shadowsocks SIP004 AES-256-GCM UDP ($OPS roundtrips)" \
  --impl "pion=$BIN_DIR/pion_ss_bench udp $OPS" \
  --impl "go_stdlib=$BIN_DIR/go_ss_bench udp $OPS" \
  --baseline go_stdlib \
  --warmup 1 --rounds 5 --ops "$OPS" \
  --md-out "$OUT_DIR/udp.md" --json-out "$OUT_DIR/udp.json"
