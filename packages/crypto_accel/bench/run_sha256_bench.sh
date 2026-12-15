#!/bin/sh
# Streaming SHA-256 (256 MiB in 16 KiB / 4 KiB / 1,350 B / 64 B pieces): `Sha256Accel`, the
# portable `crypto::Sha256` and OpenSSL's EVP SHA-256 (`openssl_stream.c`, needs libcrypto headers),
# byte-identical stdout. Set PION_STREAM_BASE to a stream_bench binary built from an earlier
# crypto_accel to measure it in the same rounds. Artifacts stay outside the source tree.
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
"${CC:-cc}" -O2 -o "$out/openssl_stream" "$bench_dir/openssl_stream.c" -lcrypto

for chunk in 16384 4096 1350 64; do
  set -- --impl "pion_accel=$pin '$out/pion_stream' sha accel $chunk"
  if [ -n "${PION_STREAM_BASE:-}" ]; then
    set -- --impl "pion_accel_base=$pin '$PION_STREAM_BASE' sha accel $chunk" "$@"
  fi
  python3 "$root/scripts/bench_compare.py" \
    --title "Streaming SHA-256, 256 MiB in $chunk-byte updates" "$@" \
    --impl "pion_crypto=$pin '$out/pion_stream' sha crypto $chunk" \
    --impl "openssl=$pin '$out/openssl_stream' $chunk" \
    --baseline openssl --warmup 1 --rounds 7 --bytes 268435456 \
    --json-out "$out/sha-$chunk.json" --md-out "$out/sha-$chunk.md"
done
