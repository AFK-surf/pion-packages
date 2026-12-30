#!/bin/sh
# Bidirectional interoperability check against rustls 0.23 (aws-lc-rs): TLS 1.3 and QUIC
# handshakes with Pion as client and as server. Build artifacts go to $OUT_DIR (default
# /tmp); the worktree stays clean.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-tls13-rustls-interop}"
PIONC="${PIONC:-pionc}"
mkdir -p "$OUT_DIR"
"$PIONC" build -o "$OUT_DIR/tls13_rustls_peer" "$DIR/peer"
(cd "$DIR/harness" && CARGO_TARGET_DIR="$OUT_DIR/target" cargo build --release --locked -q)
"$OUT_DIR/target/release/rustls_interop" -pion "$OUT_DIR/tls13_rustls_peer"
