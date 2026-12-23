#!/usr/bin/env sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PKG_DIR="$ROOT/packages/prop"
PIONC="${PIONC:-pionc}"
TMP="${TMPDIR:-/tmp}/pion-prop-bench-$$"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP"

"$PIONC" build --release -o "$TMP/prop_bench" "$PKG_DIR/bench/pion_bench"
WORKLOAD_SPEC="seed=2026;draws=100000;draw_bound=1000;ddmin_steps=256;ddmin_hot=41:60,199:60;ddmin_target=100;ddmin_budget=400;bfs_init=0;bfs_limit=500;bfs_deltas=1,2,3"
INPUT_SHA256="$(printf '%s' "$WORKLOAD_SPEC" | python3 -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())')"
NODE_SHA256="$(node "$PKG_DIR/bench/ref.mjs" | python3 -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())')"
PION_SHA256="$("$TMP/prop_bench" | python3 -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())')"
echo "workload_spec: $WORKLOAD_SPEC"
echo "input_sha256: $INPUT_SHA256"
echo "node_ref raw_stdout_sha256: $NODE_SHA256"
echo "pion_native raw_stdout_sha256: $PION_SHA256"
if [ "$NODE_SHA256" != "$PION_SHA256" ]; then
  echo "FAIL: raw stdout SHA-256 mismatch between node_ref and pion_native" >&2
  exit 2
fi
python3 "$ROOT/scripts/bench_compare.py" \
  --title "prop: 100k tape draws + 256-step ddmin shrink + 501-state BFS" \
  --warmup 1 --rounds 5 --ops 100501 \
  --expect-sha256 "$NODE_SHA256" \
  --baseline node_ref \
  --impl "node_ref=node $PKG_DIR/bench/ref.mjs" \
  --impl "pion_native=$TMP/prop_bench"
