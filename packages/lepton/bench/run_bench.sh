#!/bin/sh
# Head-to-head benchmark runner for packages/lepton:
# Pion Native (--release) vs Rust lepton_jpeg 0.5.8 (--release).
# All build artifacts and generated JPEG corpora are isolated in a unique temp directory.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pion-lepton-bench.XXXXXX")
trap 'rm -rf "$OUT_DIR"' EXIT
BIN_DIR="$OUT_DIR/bin"
DATA_DIR="$OUT_DIR/data"

PIONC_BIN="${PIONC:-}"
if [ -z "$PIONC_BIN" ]; then
  if command -v pionc >/dev/null 2>&1; then
    PIONC_BIN=$(command -v pionc)
  elif [ -x "${HOME:-}/.pion/bin/pionc" ]; then
    PIONC_BIN="${HOME}/.pion/bin/pionc"
  fi
fi

if [ -z "$PIONC_BIN" ] || [ ! -x "$PIONC_BIN" ]; then
  echo "FAIL: pionc not found on PATH or at \$HOME/.pion/bin/pionc" >&2
  exit 1
fi

mkdir -p "$BIN_DIR" "$DATA_DIR"

echo "==> Building Rust lepton_jpeg 0.5.8 reference & JPEG corpus generator (--release)"
rm -rf "$OUT_DIR/rust_src"
cp -R "$BENCH_DIR/rust" "$OUT_DIR/rust_src"
CARGO_TARGET_DIR="$OUT_DIR/cargo-target" cargo build --release --manifest-path "$OUT_DIR/rust_src/Cargo.toml"
cp "$OUT_DIR/cargo-target/release/rust_lepton_bench" "$BIN_DIR/rust_lepton_bench"

echo "==> Generating deterministic 512x512 baseline (SOF0) + progressive (SOF2) JPEGs -> $DATA_DIR"
"$BIN_DIR/rust_lepton_bench" gen "$DATA_DIR"
ls -lh "$DATA_DIR"/*.jpg

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_lepton_bench" "$BENCH_DIR/pion_bench"

BASE_JPG="$DATA_DIR/photo_512_base.jpg"
PROG_JPG="$DATA_DIR/photo_512_prog.jpg"
BASE_SIZE=$(wc -c < "$BASE_JPG" | tr -d ' ')
PROG_SIZE=$(wc -c < "$PROG_JPG" | tr -d ' ')
BASE_SHA=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$BASE_JPG")
PROG_SHA=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$PROG_JPG")

ITERS=10
BASE_BYTES=$((BASE_SIZE * ITERS))
PROG_BYTES=$((PROG_SIZE * ITERS))

echo ""
echo "=== BENCH 1: Baseline 512x512 JPEG (SOF0, $BASE_SIZE B) Roundtrip x$ITERS ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Lepton Baseline 512x512 JPEG (SOF0) Roundtrip (x$ITERS)" \
  --impl "pion_lepton=$BIN_DIR/pion_lepton_bench roundtrip $BASE_JPG $ITERS $DATA_DIR/pion_base.lep" \
  --impl "rust_lepton_jpeg=$BIN_DIR/rust_lepton_bench roundtrip $BASE_JPG $ITERS $DATA_DIR/rust_base.lep" \
  --baseline rust_lepton_jpeg \
  --expect-sha256 "$BASE_SHA" \
  --warmup 1 --rounds 5 --bytes "$BASE_BYTES" \
  --md-out "$OUT_DIR/bench_base_rt.md" --json-out "$OUT_DIR/bench_base_rt.json"

echo ""
echo "=== BENCH 2: Progressive 512x512 JPEG (SOF2, $PROG_SIZE B) Roundtrip x$ITERS ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Lepton Progressive 512x512 JPEG (SOF2) Roundtrip (x$ITERS)" \
  --impl "pion_lepton=$BIN_DIR/pion_lepton_bench roundtrip $PROG_JPG $ITERS $DATA_DIR/pion_prog.lep" \
  --impl "rust_lepton_jpeg=$BIN_DIR/rust_lepton_bench roundtrip $PROG_JPG $ITERS $DATA_DIR/rust_prog.lep" \
  --baseline rust_lepton_jpeg \
  --expect-sha256 "$PROG_SHA" \
  --warmup 1 --rounds 5 --bytes "$PROG_BYTES" \
  --md-out "$OUT_DIR/bench_prog_rt.md" --json-out "$OUT_DIR/bench_prog_rt.json"

echo ""
echo "=== BENCH 3: Baseline 512x512 JPEG (SOF0) Decode-Only x$ITERS ==="
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Lepton Baseline 512x512 JPEG (SOF0) Decode (x$ITERS)" \
  --impl "pion_lepton=$BIN_DIR/pion_lepton_bench decode $DATA_DIR/pion_base.lep $ITERS" \
  --impl "rust_lepton_jpeg=$BIN_DIR/rust_lepton_bench decode $DATA_DIR/rust_base.lep $ITERS" \
  --baseline rust_lepton_jpeg \
  --expect-sha256 "$BASE_SHA" \
  --warmup 1 --rounds 5 --bytes "$BASE_BYTES" \
  --md-out "$OUT_DIR/bench_base_dec.md" --json-out "$OUT_DIR/bench_base_dec.json"

echo ""
echo "=== Cross-Language Wire Interop (Pion <-> Rust lepton_jpeg 0.5.8) ==="
verify_cross() {
  label="$1"
  cmd="$2"
  expect="$3"
  got=$(sh -c "$cmd" | python3 -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())')
  if [ "$got" != "$expect" ]; then
    echo "FAIL: $label SHA-256 mismatch: got=$got expect=$expect" >&2
    exit 1
  fi
  echo "  [PASS] $label sha256=$got"
}
verify_cross "Pion->Rust Baseline 512x512 (SOF0)" "$BIN_DIR/rust_lepton_bench decode $DATA_DIR/pion_base.lep 1" "$BASE_SHA"
verify_cross "Rust->Pion Baseline 512x512 (SOF0)" "$BIN_DIR/pion_lepton_bench decode $DATA_DIR/rust_base.lep 1" "$BASE_SHA"
verify_cross "Pion->Rust Progressive 512x512 (SOF2)" "$BIN_DIR/rust_lepton_bench decode $DATA_DIR/pion_prog.lep 1" "$PROG_SHA"
verify_cross "Rust->Pion Progressive 512x512 (SOF2)" "$BIN_DIR/pion_lepton_bench decode $DATA_DIR/rust_prog.lep 1" "$PROG_SHA"

# Multi-partition (HH >= 2) >125 KB 1024x1024 baseline & 1536x1536 progressive interop
BASE1024_JPG="$DATA_DIR/photo_1024_base.jpg"
PROG1536_JPG="$DATA_DIR/photo_1536_prog.jpg"
BASE1024_SHA=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$BASE1024_JPG")
PROG1536_SHA=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$PROG1536_JPG")
"$BIN_DIR/rust_lepton_bench" roundtrip "$BASE1024_JPG" 1 "$DATA_DIR/rust_1024_base.lep" > /dev/null
"$BIN_DIR/pion_lepton_bench" roundtrip "$BASE1024_JPG" 1 "$DATA_DIR/pion_1024_base.lep" > /dev/null
"$BIN_DIR/rust_lepton_bench" roundtrip "$PROG1536_JPG" 1 "$DATA_DIR/rust_1536_prog.lep" > /dev/null
"$BIN_DIR/pion_lepton_bench" roundtrip "$PROG1536_JPG" 1 "$DATA_DIR/pion_1536_prog.lep" > /dev/null
python3 - "$DATA_DIR/rust_1024_base.lep" "$DATA_DIR/rust_1536_prog.lep" <<'PY'
import struct, sys, zlib

def parse_hh_count(path):
    b = open(path, "rb").read()
    comp_len = struct.unpack_from("<I", b, 24)[0]
    uhdr = zlib.decompress(b[28:28 + comp_len])
    assert uhdr[:3] == b"HDR"
    hdr_len = struct.unpack_from("<I", uhdr, 3)[0]
    pos = 7 + hdr_len
    hh_cnt = 0
    while pos < len(uhdr):
        m = uhdr[pos:pos + 3]
        pos += 3
        if m == b"P0D":
            pos += 1
        elif m[:2] == b"HH":
            hh_cnt = m[2]
            pos += hh_cnt * 16
        elif m == b"CRS":
            cnt = struct.unpack_from("<I", uhdr, pos)[0]
            pos += 4 + cnt * 4
        elif m == b"FRS":
            cnt = struct.unpack_from("<I", uhdr, pos)[0]
            pos += 4 + cnt
        elif m == b"GRB":
            glen = struct.unpack_from("<I", uhdr, pos)[0]
            pos += 4 + glen
        elif m == b"EEE":
            pos += 28
        else:
            raise AssertionError(f"unknown marker {m!r}")
    return len(b), b[4], hh_cnt

for label, p in [("rust_1024_base.lep", sys.argv[1]), ("rust_1536_prog.lep", sys.argv[2])]:
    sz, nt, hh = parse_hh_count(p)
    print(f"  [INFO] {label}: size={sz} B hdr_threads={nt} HH_partitions={hh}")
    assert hh >= 2, f"expected multi-partition HH >= 2 for {label}, got {hh}"
PY
verify_cross "Pion->Rust Baseline 1024x1024 (SOF0)" "$BIN_DIR/rust_lepton_bench decode $DATA_DIR/pion_1024_base.lep 1" "$BASE1024_SHA"
verify_cross "Rust->Pion Baseline 1024x1024 (SOF0, multi-thread)" "$BIN_DIR/pion_lepton_bench decode $DATA_DIR/rust_1024_base.lep 1" "$BASE1024_SHA"
verify_cross "Pion->Rust Progressive 1536x1536 (SOF2)" "$BIN_DIR/rust_lepton_bench decode $DATA_DIR/pion_1536_prog.lep 1" "$PROG1536_SHA"
verify_cross "Rust->Pion Progressive 1536x1536 (SOF2, multi-thread)" "$BIN_DIR/pion_lepton_bench decode $DATA_DIR/rust_1536_prog.lep 1" "$PROG1536_SHA"

echo ""
echo "=== Compressed Sizes Summary ==="
PION_BASE_LEN=$(wc -c < "$DATA_DIR/pion_base.lep" | tr -d ' ')
RUST_BASE_LEN=$(wc -c < "$DATA_DIR/rust_base.lep" | tr -d ' ')
PION_PROG_LEN=$(wc -c < "$DATA_DIR/pion_prog.lep" | tr -d ' ')
RUST_PROG_LEN=$(wc -c < "$DATA_DIR/rust_prog.lep" | tr -d ' ')
python3 - "$BASE_SIZE" "$PION_BASE_LEN" "$RUST_BASE_LEN" "$PROG_SIZE" "$PION_PROG_LEN" "$RUST_PROG_LEN" <<'PY'
import sys
b_orig, b_pion, b_rust, p_orig, p_pion, p_rust = map(int, sys.argv[1:7])
def pct(orig, comp):
    return (1.0 - comp / orig) * 100.0
print(f"Baseline 512x512 (SOF0): orig={b_orig} B | pion={b_pion} B (-{pct(b_orig, b_pion):.2f}%) | rust={b_rust} B (-{pct(b_orig, b_rust):.2f}%)")
print(f"Progressive 512x512 (SOF2): orig={p_orig} B | pion={p_pion} B (-{pct(p_orig, p_pion):.2f}%) | rust={p_rust} B (-{pct(p_orig, p_rust):.2f}%)")
PY
