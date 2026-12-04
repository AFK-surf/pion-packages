#!/bin/sh
# Interoperability check against a real Go (1.24+) crypto/tls TLS 1.3 server:
# X25519MLKEM768 (0x11EC) by default, HelloRetryRequest fallback to X25519
# (0x001D) and the classic-only configuration, with application data both
# ways. Build artifacts go to $OUT_DIR (default /tmp); the worktree stays clean.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT_DIR="${OUT_DIR:-/tmp/pion-tls13-interop}"
PIONC="${PIONC:-pionc}"
mkdir -p "$OUT_DIR"
"$PIONC" build -o "$OUT_DIR/tls13_interop" "$DIR/pion"
(cd "$DIR/go" && GOFLAGS=-trimpath go build -o "$OUT_DIR/tls13_interop_go" .)
"$OUT_DIR/tls13_interop_go" -pion "$OUT_DIR/tls13_interop" "$@"
