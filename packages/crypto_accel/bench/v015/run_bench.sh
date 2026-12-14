#!/bin/sh
# Head-to-head benchmark for crypto_accel 0.1.5: Pion (--release, native kernels and the portable
# Pion code) against Rust (aws-lc-rs, ed25519-dalek, RustCrypto `rsa`; --release, fat LTO, one
# codegen unit). Builds go to $OUT_DIR (default: a new temporary directory); the worktree stays
# clean. CPU=<n> pins every run to one logical CPU (Linux `taskset`).
set -eu
BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../../.." && pwd)
OUT_DIR=${OUT_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/crypto-accel-v015.XXXXXX")}
ROUNDS=${ROUNDS:-9}
PIONC=${PIONC:-pionc}
PIN=""
if [ -n "${CPU:-}" ]; then
  PIN="taskset -c $CPU "
fi
mkdir -p "$OUT_DIR/bin"
"$PIONC" build --release -o "$OUT_DIR/bin/pion" "$BENCH_DIR/pion"
(cd "$BENCH_DIR/rust" && CARGO_TARGET_DIR="$OUT_DIR/target" CARGO_PROFILE_RELEASE_LTO=fat cargo build --release --locked -q)
cp "$OUT_DIR/target/release/crypto-accel-v015-bench-rust" "$OUT_DIR/bin/rust"
P="$OUT_DIR/bin/pion"
R="$OUT_DIR/bin/rust"

run() {
  id=$1 title=$2 base=$3 unit=$4 amount=$5
  shift 5
  python3 "$ROOT_DIR/scripts/bench_compare.py" --title "$title" "$@" --baseline "$base" \
    --warmup 1 --rounds "$ROUNDS" "$unit" "$amount" \
    --md-out "$OUT_DIR/$id.md" --json-out "$OUT_DIR/$id.json"
}

run mlkem768 "ML-KEM-768: 20,000 x (keygen + encaps + decaps)" rust_aws_lc --ops 20000 \
  --impl "pion=${PIN}$P mlkem768 20000" --impl "pion_portable=${PIN}$P mlkem768 20000 portable" \
  --impl "rust_aws_lc=${PIN}$R mlkem768 20000"
run chacha "ChaCha20-Poly1305: 256 MiB of 16 KiB records sealed + opened" rust_aws_lc --bytes 268435456 \
  --impl "pion=${PIN}$P chacha 256" --impl "pion_portable=${PIN}$P chacha 256 portable" \
  --impl "rust_aws_lc=${PIN}$R chacha 256"
run ed25519_verify "Ed25519 strict verification, key decoded per call (20,000)" rust_dalek --ops 20000 \
  --impl "pion=${PIN}$P ed25519-verify 20000" --impl "rust_dalek=${PIN}$R ed25519-verify 20000"
run ed25519_vk "Ed25519 strict verification, prepared key (20,000)" rust_dalek --ops 20000 \
  --impl "pion=${PIN}$P ed25519-vk 20000" --impl "rust_dalek=${PIN}$R ed25519-vk 20000"
run ed25519_sign "Ed25519 signatures of 130 bytes, one key (20,000)" rust_dalek --ops 20000 \
  --impl "pion=${PIN}$P ed25519-sign 20000" --impl "rust_dalek=${PIN}$R ed25519-sign 20000"
run rsa2048 "RSA-2048 key generation (30 keys)" rust_aws_lc --ops 30 \
  --impl "pion=${PIN}$P rsa2048 30" --impl "pion_portable=${PIN}$P rsa2048 30 portable" \
  --impl "rust_aws_lc=${PIN}$R rsa2048 30" --impl "rust_rustcrypto=${PIN}$R rsa2048 30 rustcrypto"
echo "results: $OUT_DIR"
