#!/usr/bin/env sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-updater-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/updater_bench" "$ROOT/packages/updater/bench/pion_bench"

echo "=== Workload 1: 1,000 Ed25519 Signed Manifest Verifications ==="
python3 "$ROOT/scripts/bench_compare.py" --warmup 1 --rounds 5 --ops 1000 --baseline node \
  --title "updater: 1,000 Ed25519 signed manifest verifications" \
  --impl "pion=$TMP/updater_bench manifest" \
  --impl "node=node $ROOT/packages/updater/bench/node/bench.mjs manifest"

echo "=== Workload 2: 50 SFDELTA1 256 KiB Delta Applies + SHA-256 ==="
python3 "$ROOT/scripts/bench_compare.py" --warmup 1 --rounds 5 --bytes 13107200 --baseline node \
  --title "updater: 50 SFDELTA1 256 KiB delta applies + SHA-256" \
  --impl "pion=$TMP/updater_bench delta" \
  --impl "node=node $ROOT/packages/updater/bench/node/bench.mjs delta"
