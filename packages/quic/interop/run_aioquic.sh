#!/bin/sh
# Real QUIC v1 UDP interoperability with aioquic on Linux (Python 3.10+).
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
PYTHON="${PYTHON:-}"
if [ -z "$PYTHON" ]; then
  python3 -m venv "$OUT_DIR/venv"
  "$OUT_DIR/venv/bin/pip" install -q -r "$DIR/aioquic/requirements.txt"
  PYTHON="$OUT_DIR/venv/bin/python"
fi
"$PIONC" build -o "$OUT_DIR/quic_pion" "$DIR/pion"
"$PYTHON" -I "$DIR/aioquic/interop.py" --pion "$OUT_DIR/quic_pion" "$@"
