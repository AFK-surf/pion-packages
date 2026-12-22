#!/bin/sh
# DTLS 1.2 interoperability with OpenSSL's s_server and s_client over loopback UDP. Build
# artifacts and test keys go to $OUT_DIR, or to a private directory that is removed at the end. Set
# OUT_DIR to keep them for chrome.py. The worktree stays clean.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -n "${OUT_DIR:-}" ]; then
  mkdir -p "$OUT_DIR"
else
  OUT_DIR=$(mktemp -d)
  trap 'rm -rf "$OUT_DIR"' EXIT
fi
"${PIONC:-pionc}" build --release -o "$OUT_DIR/dtls_interop" "$DIR/pion"
python3 -B "$DIR/run.py" "$OUT_DIR/dtls_interop" "$OUT_DIR"
