#!/bin/sh
# Real QUIC v1 UDP interoperability with Rust noq 1.7 (both directions, plus Retry).
# Needs pionc and cargo on PATH. Pass `--scenario pion-client|pion-server|retry` for one run.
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
"$PIONC" build --release -o "$OUT_DIR/quic_noq_peer" "$DIR/pion"
CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$OUT_DIR/target}" cargo build --release --locked --manifest-path "$DIR/rust/Cargo.toml"
"${CARGO_TARGET_DIR:-$OUT_DIR/target}/release/noq_interop" --pion "$OUT_DIR/quic_noq_peer" "$@"
