#!/usr/bin/env sh
set -eu

root="$(cd "$(dirname "$0")/../../.." && pwd)"
bench="$root/packages/seep/bench"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/seep-bench.XXXXXXXX")"
trap 'rm -rf "$scratch"' EXIT

"${PIONC:-pionc}" build --release -o "$scratch/seep-bench" "$bench/pion"
python3 "$root/scripts/bench_compare.py" \
  --title "Seep meet/1 TCP and WebSocket request round trip" \
  --warmup 1 --rounds 5 --ops 100000 --baseline node_ref \
  --impl "node_ref=node $bench/ref.mjs" \
  --impl "pion_native=$scratch/seep-bench"
