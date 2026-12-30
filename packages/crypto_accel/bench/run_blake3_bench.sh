#!/bin/sh
# Head-to-head BLAKE3 benchmark (256 MiB total across 4 KiB, 256 KiB, 4 MiB, 64 MiB inputs):
# `crypto_accel` (SIMD NEON / AVX2 / SSE4.1) vs `crypto` (pure Pion), plus optional upstream
# Rust `blake3` binary if RUST_BLAKE3_BENCH is set. Enforces byte-identical stdout SHA-256.
set -eu

bench_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$bench_dir/../../.." && pwd)
out=${1:?pass an absolute output directory outside the worktree}
case "$out" in
  "$root"|"$root"/*) echo "output directory must be outside the worktree" >&2; exit 2 ;;
  /*) ;;
  *) echo "output directory must be absolute" >&2; exit 2 ;;
esac
mkdir -p "$out"
pin=${BENCH_PIN:-}

"${PIONC:-pionc}" build --release -o "$out/pion_blake3" "$bench_dir/blake3_bench"

for size in 4096 262144 4194304 67108864; do
  set -- \
    --impl "pion_crypto=$pin '$out/pion_blake3' crypto oneshot $size" \
    --impl "pion_accel=$pin '$out/pion_blake3' accel oneshot $size"
  if [ -n "${RUST_BLAKE3_BENCH:-}" ]; then
    set -- "$@" --impl "rust_blake3=$pin '$RUST_BLAKE3_BENCH' oneshot $size"
  fi
  python3 "$root/scripts/bench_compare.py" \
    --title "BLAKE3 one-shot, 256 MiB in $size-byte inputs" "$@" \
    --baseline pion_crypto --warmup 1 --rounds 5 --bytes 268435456 \
    --json-out "$out/blake3-oneshot-$size.json" --md-out "$out/blake3-oneshot-$size.md"
done

set -- \
  --impl "pion_crypto=$pin '$out/pion_blake3' crypto stream 262144" \
  --impl "pion_accel=$pin '$out/pion_blake3' accel stream 262144"
if [ -n "${RUST_BLAKE3_BENCH:-}" ]; then
  set -- "$@" --impl "rust_blake3=$pin '$RUST_BLAKE3_BENCH' stream 262144"
fi
python3 "$root/scripts/bench_compare.py" \
  --title "BLAKE3 streaming, 256 MiB in 256 KiB updates" "$@" \
  --baseline pion_crypto --warmup 1 --rounds 5 --bytes 268435456 \
  --json-out "$out/blake3-stream-262144.json" --md-out "$out/blake3-stream-262144.md"
