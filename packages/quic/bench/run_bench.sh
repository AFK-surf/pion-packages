#!/bin/sh
# Head-to-head benchmark runner for packages/quic: Pion Native vs quic-go v0.54.1
# (`quicvarint`) and the Go standard library AES-GCM / AES-ECB primitives that
# quic-go's packet sealer uses. Build artifacts go to /tmp (clean worktree).
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-quic-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC="${PIONC:-pionc}"
VARINTS="${VARINTS:-4000000}"
PACKETS="${PACKETS:-200000}"
mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_quic_bench" "$BENCH_DIR/pion"

echo "==> Building Go benchmark ($(go version))"
(cd "$BENCH_DIR/go" && go build -mod=readonly -trimpath -o "$BIN_DIR/go_quic_bench" .)

echo ""
echo "=== WORKLOAD: $VARINTS RFC 9000 varints (encode + decode, 1/2/4/8-byte mix) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "QUIC varint: $VARINTS values encode + decode (1/2/4/8-byte mix)" \
  --impl "pion=$BIN_DIR/pion_quic_bench varint $VARINTS" \
  --impl "quic_go=$BIN_DIR/go_quic_bench varint $VARINTS" \
  --baseline quic_go \
  --warmup 1 --rounds 5 --ops "$VARINTS" \
  --md-out "$OUT_DIR/varint.md" --json-out "$OUT_DIR/varint.json"

echo ""
echo "=== WORKLOAD: $PACKETS 1-RTT packets protect + unprotect (AES-128-GCM, 1,191 B) ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "QUIC packet protection: $PACKETS short-header packets protect + unprotect (AES-128-GCM + AES header protection, 1,191 B)" \
  --impl "pion=$BIN_DIR/pion_quic_bench packets $PACKETS" \
  --impl "quic_go=$BIN_DIR/go_quic_bench packets $PACKETS" \
  --baseline quic_go \
  --warmup 1 --rounds 5 --ops "$PACKETS" --bytes $((PACKETS * 1191)) \
  --md-out "$OUT_DIR/packets.md" --json-out "$OUT_DIR/packets.json"
