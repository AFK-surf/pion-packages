#!/bin/sh
# Head-to-head benchmark runner for packages/quic:
#   - Pion Native vs Rust noq-proto 1.7 (--release, LTO): in-memory client/server bulk stream,
#     DATAGRAM echo and full handshakes on a virtual clock (needs cargo);
#   - Pion Native vs quic-go v0.54.1 (`quicvarint`) and the Go standard library AES-GCM /
#     AES-ECB primitives that quic-go's packet sealer uses.
# Build artifacts go to $OUT_DIR (default /tmp/pion-quic-bench, outside the worktree).
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-quic-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC="${PIONC:-pionc}"
VARINTS="${VARINTS:-4000000}"
PACKETS="${PACKETS:-200000}"
BULK="${BULK:-67108864}"
DATAGRAMS="${DATAGRAMS:-50000}"
HANDSHAKES="${HANDSHAKES:-1000}"
ROUNDS="${ROUNDS:-5}"
mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_quic_bench" "$BENCH_DIR/pion"

echo "==> Building Rust noq-proto benchmark ($(cargo --version))"
CARGO_TARGET_DIR="$OUT_DIR/target" cargo build --release --locked --manifest-path "$BENCH_DIR/noq/Cargo.toml"
cp "$OUT_DIR/target/release/noq_quic_bench" "$BIN_DIR/noq_quic_bench"

for MTU in 1200 1452; do
  echo ""
  echo "=== WORKLOAD: $BULK-byte stream, client -> server, $MTU-byte UDP payloads (AES-128-GCM) ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "QUIC 1-RTT bulk stream: $BULK bytes at $MTU-byte UDP payloads, in-memory client/server" \
    --impl "pion=$BIN_DIR/pion_quic_bench bulk $BULK $MTU" \
    --impl "noq_proto=$BIN_DIR/noq_quic_bench bulk $BULK $MTU" \
    --baseline noq_proto \
    --warmup 1 --rounds "$ROUNDS" --bytes "$BULK" \
    --md-out "$OUT_DIR/bulk_$MTU.md" --json-out "$OUT_DIR/bulk_$MTU.json"
done

echo ""
echo "=== WORKLOAD: $DATAGRAMS 1000-byte DATAGRAM echoes ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "QUIC DATAGRAM echo: $DATAGRAMS x 1000 bytes, in-memory client/server" \
  --impl "pion=$BIN_DIR/pion_quic_bench datagram $DATAGRAMS 1000" \
  --impl "noq_proto=$BIN_DIR/noq_quic_bench datagram $DATAGRAMS 1000" \
  --baseline noq_proto \
  --warmup 1 --rounds "$ROUNDS" --ops "$DATAGRAMS" --bytes $((DATAGRAMS * 2000)) \
  --md-out "$OUT_DIR/datagram.md" --json-out "$OUT_DIR/datagram.json"

echo ""
echo "=== WORKLOAD: $HANDSHAKES full handshakes (X25519, Ed25519 chain, AES-128-GCM) + close ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "QUIC v1 full handshake + close: $HANDSHAKES connections, in-memory client/server" \
  --impl "pion=$BIN_DIR/pion_quic_bench handshake $HANDSHAKES" \
  --impl "noq_proto=$BIN_DIR/noq_quic_bench handshake $HANDSHAKES" \
  --baseline noq_proto \
  --warmup 1 --rounds "$ROUNDS" --ops "$HANDSHAKES" \
  --md-out "$OUT_DIR/handshake.md" --json-out "$OUT_DIR/handshake.json"

echo ""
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
