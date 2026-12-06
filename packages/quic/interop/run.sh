#!/bin/sh
# Real QUIC v1 UDP interoperability on Linux with Go (the go1.24.4 toolchain is selected automatically).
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
"$PIONC" build -o "$OUT_DIR/quic_pion" "$DIR/pion"
# quic-go v0.54.1 predates the crypto/tls changes in Go 1.26; pin the toolchain it supports.
(cd "$DIR/go" && GOTOOLCHAIN="${GOTOOLCHAIN:-go1.24.4}" go build -mod=readonly -trimpath -o "$OUT_DIR/quic_go" .)
"$OUT_DIR/quic_go" -pion "$OUT_DIR/quic_pion" "$@"
