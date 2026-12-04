#!/bin/sh
# Same-input AES-GCM seal + open in place. Artifacts stay outside the source tree.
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

"${PIONC:-pionc}" build --release -o "$out/pion_aes" "$bench_dir/pion_bench"
go build -o "$out/go_aes" "$bench_dir/main.go"
go version
for bits in 128 256; do
  for size in 64 1350 16384; do
    python3 "$root/scripts/bench_compare.py" \
      --title "AES-${bits}-GCM, $size-byte records (seal + open)" \
      --impl "pion_software='$out/pion_aes' software $bits $size" \
      --impl "pion_accel='$out/pion_aes' accel $bits $size" \
      --impl "go_stdlib='$out/go_aes' $bits $size" \
      --baseline pion_software --warmup 1 --rounds 5 \
      --bytes "$((16777216 / size * size * 2))" \
      --json-out "$out/aes-$bits-$size.json" --md-out "$out/aes-$bits-$size.md"
  done
done
