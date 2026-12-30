#!/bin/sh
# Head-to-head benchmark runner for packages/tls13: Pion Native (TlsClient <-> TlsServer,
# QuicTlsClient <-> QuicTlsServer) vs Rust rustls 0.23 (aws-lc-rs) and Go crypto/tls, all
# `--release`, client and server in one process over in-memory buffers, Ed25519 leaf pinned
# by SHA-256. Build artifacts go to $OUT_DIR (default /tmp); the worktree stays clean.
#   CPU=3 sh packages/tls13/bench/run_bench.sh      pin every run to one logical CPU
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-tls13-bench}"
BIN_DIR="$OUT_DIR/bin"
PIONC="${PIONC:-pionc}"
HS="${HS:-2000}"
MIB="${MIB:-256}"
ROUNDS="${ROUNDS:-5}"
PIN=""
if [ -n "${CPU:-}" ]; then
  PIN="taskset -c $CPU "
fi
mkdir -p "$BIN_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$BIN_DIR/pion_tls13_bench" "$BENCH_DIR/pion_bench"

echo "==> Building rustls benchmark ($(rustc --version))"
(cd "$BENCH_DIR/rust" && CARGO_TARGET_DIR="$OUT_DIR/target" cargo build --release --locked -q)
cp "$OUT_DIR/target/release/rustls_tls13_bench" "$BIN_DIR/"

echo "==> Building Go crypto/tls benchmark ($(go version))"
(cd "$BENCH_DIR/go" && GOFLAGS=-trimpath go build -o "$BIN_DIR/go_tls13_bench" .)

run() {
  title=$1 mode=$2 n=$3 go=$4 unit=$5 amount=$6
  set -- --impl "pion=${PIN}$BIN_DIR/pion_tls13_bench $mode $n" \
    --impl "rustls=${PIN}$BIN_DIR/rustls_tls13_bench $mode $n"
  if [ "$go" = 1 ]; then
    set -- "$@" --impl "go_crypto_tls=${PIN}$BIN_DIR/go_tls13_bench $mode $n"
  fi
  echo ""
  echo "=== WORKLOAD: $title ==="
  python3 "$ROOT_DIR/scripts/bench_compare.py" --title "$title" "$@" \
    --baseline rustls --warmup 1 --rounds "$ROUNDS" "$unit" "$amount" \
    --md-out "$OUT_DIR/$mode.md" --json-out "$OUT_DIR/$mode.json"
}

run "TLS 1.3: $HS handshakes + 4-byte ping (X25519, AES-128-GCM, Ed25519)" hs "$HS" 1 --ops "$HS"
run "TLS 1.3: $HS handshakes + 4-byte ping (X25519MLKEM768, AES-128-GCM, Ed25519)" hs-hybrid "$HS" 0 --ops "$HS"
run "QUIC v1 TLS: $HS handshakes (X25519, Ed25519, ALPN h3)" quic-hs "$HS" 0 --ops "$HS"
run "TLS 1.3: 1 handshake + $MIB MiB client -> server as 16 KiB records (AES-128-GCM)" bulk "$MIB" 1 --bytes $((MIB * 1048576))
run "TLS 1.3: 1 handshake + $MIB MiB client -> server as 16 KiB records (ChaCha20-Poly1305)" bulk-chacha "$MIB" 0 --bytes $((MIB * 1048576))
