#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/seep_mailbox"
PIONC="${PIONC:-pionc}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

"$PIONC" build --release -o "$TMP/seep_mailbox_bench" "$PKG_DIR/bench/pion_bench"
python3 "$ROOT/scripts/bench_compare.py" \
  --title "seep_mailbox: 1,000 signed 4 KiB PUTs verified and stored + listing" \
  --warmup 1 --rounds 7 --ops 1000 \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/seep_mailbox_bench"
