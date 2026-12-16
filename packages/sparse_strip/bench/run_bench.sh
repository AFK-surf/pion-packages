#!/bin/sh
set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  echo "Usage: $0 BASELINE_WORKTREE [RESULT_DIR]" >&2
  exit 2
fi

bench=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo=$(CDPATH='' cd -- "$bench/../../.." && pwd)
baseline=$(CDPATH='' cd -- "$1" && pwd)
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
results=${2:-$build/results}
case "$results" in
  /*) ;;
  *) results="$PWD/$results" ;;
esac
mkdir -p "$results"

# Compile precisely the same driver against both revisions.
cp -R "$baseline/packages/sparse_strip" "$build/before"
mkdir -p "$build/before/bench/src"
cp "$bench/pion.toml" "$build/before/bench/"
cp "$bench/src/main.pion" "$build/before/bench/src/"
"${PIONC:-pionc}" build --release -o "$build/before-bin" "$build/before/bench"
"${PIONC:-pionc}" build --release -o "$build/after-bin" "$bench"
CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$build/cargo} cargo build --locked --release --manifest-path "$bench/vello/Cargo.toml"
rust_bin="${CARGO_TARGET_DIR:-$build/cargo}/release/sparse-strip-vello-bench"

rounds=${ROUNDS_PER_SAMPLE:-120}
for mode in fill stroke clip raster stroke-curves alias blend cold affine long; do
  ops=$((rounds * 64))
  if [ "$mode" = blend ]; then ops=$((rounds * 128)); fi
  if [ "$mode" = raster ] || [ "$mode" = long ]; then ops=$rounds; fi
  set --
  if [ "$mode" != stroke-curves ]; then
    set -- --impl "vello='$rust_bin' $mode $rounds"
  fi
  python3 -B "$repo/scripts/bench_compare.py" --title "sparse_strip $mode" \
    --impl "before='$build/before-bin' $mode $rounds" \
    --impl "after='$build/after-bin' $mode $rounds" \
    "$@" \
    --warmup 2 --rounds "${SAMPLES:-9}" --ops "$ops" \
    --json-out "$results/$mode.json" --md-out "$results/$mode.md"
done
# Vello Native and the Pion port differ on this curved stroke. Report the
# raw difference alongside the byte-identical Pion before/after comparison.
"$build/before-bin" stroke-curves 1 "$build/before.rgba" >/dev/null
"$rust_bin" stroke-curves 1 "$build/vello.rgba" >/dev/null
python3 - "$build/before.rgba" "$build/vello.rgba" <<'PYDIFF' | tee "$results/stroke-curves-vello-diff.txt"
from collections import Counter
from pathlib import Path
import sys

before, vello = (Path(name).read_bytes() for name in sys.argv[1:])
assert len(before) == len(vello) == 256 * 256 * 4
deltas = [abs(a - b) for a, b in zip(before, vello)]
pixel_delta = Counter(max(deltas[i:i + 4]) for i in range(0, len(deltas), 4))
print(f"different pixels: {65536 - pixel_delta[0]} / 65536")
print(f"maximum channel delta: {max(deltas)} LSB")
print(f"differing-pixel deltas: {dict(sorted((k, v) for k, v in pixel_delta.items() if k))}")
PYDIFF
