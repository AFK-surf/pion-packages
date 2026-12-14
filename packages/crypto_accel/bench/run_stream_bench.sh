#!/bin/sh
# Streaming SHA-256 (256 MiB in 16 KiB / 4 KiB / 1,350 B / 64 B pieces) and 20,000 Ed25519
# signatures against Rust sha2 0.10.9 and ed25519-dalek 2.2.0 (release, LTO). Same inputs and
# byte-identical stdout. Artifacts stay outside the source tree.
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

"${PIONC:-pionc}" build --release -o "$out/pion_stream" "$bench_dir/stream_bench"
CARGO_TARGET_DIR="$out/cargo" cargo build --release --locked --manifest-path "$bench_dir/rust/Cargo.toml"
rust="$out/cargo/release/crypto-accel-bench-rust"
rustc --version

for chunk in 16384 4096 1350 64; do
  python3 "$root/scripts/bench_compare.py" \
    --title "Streaming SHA-256, 256 MiB in $chunk-byte updates" \
    --impl "pion_crypto=$pin '$out/pion_stream' sha crypto $chunk" \
    --impl "pion_accel=$pin '$out/pion_stream' sha accel $chunk" \
    --impl "rust_sha2=$pin '$rust' sha $chunk" \
    --baseline rust_sha2 --warmup 1 --rounds 5 --bytes 268435456 \
    --json-out "$out/sha-$chunk.json" --md-out "$out/sha-$chunk.md"
done
python3 "$root/scripts/bench_compare.py" \
  --title "Ed25519, 20,000 signatures of 130-byte messages with one key" \
  --impl "pion_crypto_keypair=$pin '$out/pion_stream' sign crypto" \
  --impl "pion_accel_oneshot=$pin '$out/pion_stream' sign oneshot" \
  --impl "pion_accel_keypair=$pin '$out/pion_stream' sign keypair" \
  --impl "rust_dalek=$pin '$rust' sign" \
  --baseline rust_dalek --warmup 1 --rounds 5 --ops 20000 \
  --json-out "$out/sign.json" --md-out "$out/sign.md"
