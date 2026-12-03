#!/bin/sh
# Head-to-head benchmark runner for packages/tls13: Pion Native vs Go crypto/tls.
# Both run client + server in one process (TLS 1.3, X25519, AES-128-GCM-SHA256,
# Ed25519 leaf pinned by SHA-256). Build artifacts go to /tmp (clean worktree).
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-tls13-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC="${PIONC:-pionc}"
HS="${HS:-2000}"
MIB="${MIB:-64}"
mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_tls13_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Go crypto/tls benchmark ($(go version))"
(cd "$BENCH_DIR/go" && GOFLAGS=-trimpath go build -o "$BIN_DIR/go_tls13_bench" .)

echo ""
echo "=== WORKLOAD: $HS full TLS 1.3 handshakes (client + server) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "TLS 1.3: $HS handshakes (X25519, AES-128-GCM, Ed25519 leaf pin)" \
  --impl "pion=$BIN_DIR/pion_tls13_bench hs $HS" \
  --impl "go_crypto_tls=$BIN_DIR/go_tls13_bench hs $HS" \
  --baseline go_crypto_tls \
  --warmup 1 --rounds 5 --ops "$HS" \
  --md-out "$OUT_DIR/hs.md" --json-out "$OUT_DIR/hs.json"

echo ""
echo "=== WORKLOAD: 1 handshake + $MIB MiB application data (seal + open) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "TLS 1.3: $MIB MiB client -> server records (AES-128-GCM, 16 KiB writes)" \
  --impl "pion=$BIN_DIR/pion_tls13_bench bulk $MIB" \
  --impl "go_crypto_tls=$BIN_DIR/go_tls13_bench bulk $MIB" \
  --baseline go_crypto_tls \
  --warmup 1 --rounds 5 --bytes $((MIB * 1048576)) \
  --md-out "$OUT_DIR/bulk.md" --json-out "$OUT_DIR/bulk.json"
