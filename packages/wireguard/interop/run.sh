#!/bin/sh
# Interoperability check against the real wireguard-go engine pinned by
# tailscale.com v1.106.3 (github.com/tailscale/wireguard-go@a8c4fbf26d6c):
# classic and hybrid (IKhfs+psk2, X25519 + ML-KEM-768) handshakes in both
# directions, transport data both ways, tampering and mismatched settings.
# Build artifacts go to $OUT_DIR (default /tmp); the worktree stays clean.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-wireguard-interop}"
PIONC="${PIONC:-pionc}"
mkdir -p "$OUT_DIR"
"$PIONC" build -o "$OUT_DIR/wireguard_interop" "$DIR/pion"
(cd "$DIR/go" && GOFLAGS=-trimpath go build -o "$OUT_DIR/wireguard_interop_go" .)
"$OUT_DIR/wireguard_interop_go" -pion "$OUT_DIR/wireguard_interop" "$@"
