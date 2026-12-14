#!/bin/sh
# Real-network interop of packages/iroh_endpoint: Pion <-> Pion over loopback UDP and a real
# iroh-relay 1.5.0 server, Pion <-> Rust noq 1.7 (Ed25519 certificates, X25519MLKEM768) and
# Pion <-> unmodified Rust iroh 1.0.3 (RFC 7250 raw public keys, X25519MLKEM768 and X25519), and
# multipath Pion <-> iroh 1.0.3 through the real iroh-relay 1.5.0 server: relay only, NAT traversal
# to a direct path, and the fallback to the relay when UDP dies mid-transfer, in both directions.
# Needs pionc and cargo on PATH. Pass `--scenario pion-pion|pion-noq|noq-pion|pion-iroh|iroh-pion|
# pion-iroh-relay|iroh-pion-relay` for one run.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -n "${OUT_DIR:-}" ]; then
  mkdir -p "$OUT_DIR"
  OUT_DIR=$(CDPATH= cd -- "$OUT_DIR" && pwd)
else
  OUT_DIR=$(mktemp -d)
  trap 'rm -rf "$OUT_DIR"' EXIT HUP INT TERM
fi
PIONC="${PIONC:-pionc}"
"$PIONC" build --release -o "$OUT_DIR/iroh_endpoint_node" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$OUT_DIR/target}" cargo build --release --locked --manifest-path "$DIR/rust/Cargo.toml"
"${CARGO_TARGET_DIR:-$OUT_DIR/target}/release/iroh_endpoint_interop" --pion "$OUT_DIR/iroh_endpoint_node" "$@"
