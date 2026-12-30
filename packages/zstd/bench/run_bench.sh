#!/bin/sh
# Bidirectional parity & head-to-head benchmark runner for packages/zstd:
# Pion Native (--release) vs pure safe Rust `ruzstd` (--release) and C libzstd through the Rust
# `zstd` crate (--release), one-shot and streaming.
#   sh packages/zstd/bench/run_bench.sh            # parity suite + all benchmarks
#   ROUNDS=9 sh packages/zstd/bench/run_bench.sh   # more measured rounds
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pion-zstd-bench.XXXXXX")
trap 'rm -rf "$OUT_DIR"' EXIT
BIN_DIR="$OUT_DIR/bin"
CORPUS_DIR="$OUT_DIR/corpus"
mkdir -p "$BIN_DIR" "$CORPUS_DIR"
ROUNDS=${ROUNDS:-5}

PIONC_BIN="${PIONC:-}"
if [ -z "$PIONC_BIN" ]; then
  if command -v pionc >/dev/null 2>&1; then
    PIONC_BIN=$(command -v pionc)
  elif [ -x "${HOME:-}/.pion/bin/pionc" ]; then
    PIONC_BIN="${HOME}/.pion/bin/pionc"
  fi
fi
if [ -z "$PIONC_BIN" ] || [ ! -x "$PIONC_BIN" ]; then
  echo "FAIL: pionc not found" >&2
  exit 1
fi

echo "==> Generating deterministic corpora -> $CORPUS_DIR"
python3 "$BENCH_DIR/gen_corpus.py" "$CORPUS_DIR"

echo "==> Building Pion Native benchmark (--release)"
"$PIONC_BIN" build --release -o "$BIN_DIR/pion_zstd_bench" "$BENCH_DIR/pion_bench"

echo "==> Building Rust ruzstd + zstd benchmark (--release, isolated in $OUT_DIR)"
mkdir -p "$OUT_DIR/rust-proj"
cp -R "$BENCH_DIR/rust/Cargo.toml" "$BENCH_DIR/rust/src" "$OUT_DIR/rust-proj/"
if [ -f "$BENCH_DIR/rust/Cargo.lock" ]; then
  cp "$BENCH_DIR/rust/Cargo.lock" "$OUT_DIR/rust-proj/"
fi
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release --locked \
  --manifest-path "$OUT_DIR/rust-proj/Cargo.toml" 2>/dev/null || \
CARGO_TARGET_DIR="$OUT_DIR/rust-target" cargo build --release \
  --manifest-path "$OUT_DIR/rust-proj/Cargo.toml"
cp "$OUT_DIR/rust-target/release/zstd-bench-rust" "$BIN_DIR/rust_zstd_bench"

echo "==> Running bidirectional byte-exact parity suite (one-shot and streaming)"
python3 - "$BIN_DIR" "$CORPUS_DIR" "$OUT_DIR" <<'PYEOF'
import hashlib, os, struct, subprocess, sys

bin_dir, corpus_dir, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]
pion_bin = os.path.join(bin_dir, "pion_zstd_bench")
rust_bin = os.path.join(bin_dir, "rust_zstd_bench")

def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()

def run(argv):
    subprocess.run(argv, check=True, stdout=subprocess.DEVNULL)

corpora = sorted(os.listdir(corpus_dir))
counts = {"official->pion": 0, "official->pion stream": 0, "pion->zstd/ruzstd": 0, "pion stream->zstd/ruzstd": 0, "multi-frame": 0}

# Direction 1: official zstd (-1, -3, -9, -19, with & without --check) -> Pion one-shot and
# streaming decoders (input fed and output pulled 7, 4096 and 65536 bytes at a time; 1 byte
# at a time for corpora up to 64 KiB).
for cname in corpora:
    raw_path = os.path.join(corpus_dir, cname)
    raw_sha = sha(raw_path)
    size = os.path.getsize(raw_path)
    for lvl in [1, 3, 9, 19]:
        for checked, flag in enumerate(["--no-check", "--check"]):
            zst_path = os.path.join(out_dir, f"ref_{cname}_l{lvl}_{checked}.zst")
            dec_path = os.path.join(out_dir, f"pion_dec_{cname}.bin")
            subprocess.run(["zstd", "-q", "-f", f"-{lvl}", flag, raw_path, "-o", zst_path], check=True)
            with open(zst_path, "rb") as stream:
                assert bool(stream.read(5)[4] & 4) == bool(checked), flag
            run([pion_bin, "decompress", zst_path, "1", dec_path])
            assert sha(dec_path) == raw_sha, f"FAIL zstd -{lvl} {flag} -> pion on {cname}"
            counts["official->pion"] += 1
            chunks = [7, 4096, 65536] + ([1] if size <= 65536 else [])
            for chunk in chunks:
                run([pion_bin, "stream_decompress", zst_path, "1", str(chunk), dec_path])
                assert sha(dec_path) == raw_sha, f"FAIL zstd -{lvl} {flag} -> pion stream/{chunk} on {cname}"
                counts["official->pion stream"] += 1
    # Streaming-produced frames (no Frame_Content_Size, Window_Descriptor) from stdin.
    zst_path = os.path.join(out_dir, f"ref_{cname}_stdin.zst")
    with open(raw_path, "rb") as src, open(zst_path, "wb") as dst:
        subprocess.run(["zstd", "-q", "-3", "-c"], stdin=src, stdout=dst, check=True)
    dec_path = os.path.join(out_dir, f"pion_dec_{cname}.bin")
    run([pion_bin, "decompress", zst_path, "1", dec_path])
    assert sha(dec_path) == raw_sha
    run([pion_bin, "stream_decompress", zst_path, "1", "4096", dec_path])
    assert sha(dec_path) == raw_sha
    counts["official->pion"] += 1
    counts["official->pion stream"] += 1

# Multi-frame concatenation + Skippable Frame -> Pion one-shot and streaming.
f1 = os.path.join(out_dir, "ref_cjk_utf8.bin_l3_1.zst")
f2 = os.path.join(out_dir, "ref_rle_64k.bin_l9_0.zst")
f3 = os.path.join(out_dir, "ref_one_byte.bin_l19_1.zst")
skip_frame = struct.pack("<II", 0x184D2A57, 12) + b"SKIP_PAYLOAD"
mf_path = os.path.join(out_dir, "multi_skip.zst")
with open(mf_path, "wb") as out_f:
    out_f.write(open(f1, "rb").read())
    out_f.write(skip_frame)
    out_f.write(open(f2, "rb").read())
    out_f.write(open(f3, "rb").read())
mf_expected = hashlib.sha256(
    open(os.path.join(corpus_dir, "cjk_utf8.bin"), "rb").read()
    + open(os.path.join(corpus_dir, "rle_64k.bin"), "rb").read()
    + open(os.path.join(corpus_dir, "one_byte.bin"), "rb").read()
).hexdigest()
mf_dec = os.path.join(out_dir, "pion_mf_dec.bin")
run([pion_bin, "decompress", mf_path, "1", mf_dec])
assert sha(mf_dec) == mf_expected
counts["multi-frame"] += 1
for chunk in [1, 13, 65536]:
    run([pion_bin, "stream_decompress", mf_path, "1", str(chunk), mf_dec])
    assert sha(mf_dec) == mf_expected
    counts["multi-frame"] += 1

# Direction 2: Pion one-shot (levels 0..19) and streaming (levels 0..19, 64 KiB and 1000-byte
# writes) compressors, with & without checksum -> official `zstd -d` and Rust `ruzstd`.
for cname in corpora:
    raw_path = os.path.join(corpus_dir, cname)
    raw_sha = sha(raw_path)
    for lvl in range(20):
        variants = [("compress", []), ("compress_chk", []),
                    ("stream_compress", ["65536"]), ("stream_compress_chk", ["65536"]),
                    ("stream_compress", ["1000"])]
        for mode, extra in variants:
            pzst = os.path.join(out_dir, f"pion_{cname}_{mode}_{'_'.join(extra)}_l{lvl}.zst")
            zdec = os.path.join(out_dir, f"zstd_dec_{cname}.bin")
            rdec = os.path.join(out_dir, f"ruzstd_dec_{cname}.bin")
            run([pion_bin, mode, str(lvl), raw_path, "1", *extra, pzst])
            subprocess.run(["zstd", "-q", "-d", "-f", pzst, "-o", zdec], check=True)
            assert sha(zdec) == raw_sha, f"FAIL pion {mode} L{lvl} -> zstd -d on {cname}"
            run([rust_bin, "ruzstd_dec", pzst, "1", rdec])
            assert sha(rdec) == raw_sha, f"FAIL pion {mode} L{lvl} -> ruzstd on {cname}"
            key = "pion stream->zstd/ruzstd" if mode.startswith("stream") else "pion->zstd/ruzstd"
            counts[key] += 2

total = sum(counts.values())
print(f"PASS: bidirectional parity verified ({total} byte-exact cross-checks, 0 mismatches)")
for k, v in counts.items():
    print(f"  {k}: {v}")

# Compression ratios on the dual corpora.
print("")
print("| Corpus | Raw | zstd -1 | zstd -3 | zstd -9 | Pion L1 | Pion L3 | Pion L3 stream | Pion L6 | Pion L9 |")
print("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
for cname in ["web_1m.bin", "binlog_1m.bin"]:
    raw_path = os.path.join(corpus_dir, cname)
    raw_sz = os.path.getsize(raw_path)
    cells = []
    for lvl in [1, 3, 9]:
        zst_path = os.path.join(out_dir, f"ref_{cname}_l{lvl}_0.zst")
        cells.append(os.path.getsize(zst_path))
    for name in [f"pion_{cname}_compress__l1.zst", f"pion_{cname}_compress__l3.zst",
                 f"pion_{cname}_stream_compress_65536_l3.zst",
                 f"pion_{cname}_compress__l6.zst", f"pion_{cname}_compress__l9.zst"]:
        cells.append(os.path.getsize(os.path.join(out_dir, name)))
    row = " | ".join(f"{c:,} B ({c * 100 / raw_sz:.2f}%)" for c in cells)
    print(f"| {cname} | {raw_sz:,} B | {row} |")
for cname in ["web_1m.bin", "binlog_1m.bin"]:
    raw_sz = os.path.getsize(os.path.join(corpus_dir, cname))
    ref_l3 = os.path.getsize(os.path.join(out_dir, f"ref_{cname}_l3_0.zst"))
    pion_l3 = os.path.getsize(os.path.join(out_dir, f"pion_{cname}_compress__l3.zst"))
    pion_l6 = os.path.getsize(os.path.join(out_dir, f"pion_{cname}_compress__l6.zst"))
    print(f"  Ratio {cname} ({raw_sz} B): zstd-L3={ref_l3} B ({ref_l3*100/raw_sz:.2f}%), pion-L3={pion_l3} B ({pion_l3*100/raw_sz:.2f}%), pion-L6={pion_l6} B ({pion_l6*100/raw_sz:.2f}%)")
PYEOF

# Benchmark inputs: official zstd -3 frames of the dual corpora.
WEB_RAW="$CORPUS_DIR/web_1m.bin"
WEB_ZST="$OUT_DIR/web_1m_l3.zst"
BIN_RAW="$CORPUS_DIR/binlog_1m.bin"
BIN_ZST="$OUT_DIR/binlog_1m_l3.zst"
zstd -q -f -3 "$WEB_RAW" -o "$WEB_ZST"
zstd -q -f -3 "$BIN_RAW" -o "$BIN_ZST"
WEB_SIZE=$(wc -c < "$WEB_RAW" | tr -d ' ')
BIN_SIZE=$(wc -c < "$BIN_RAW" | tr -d ' ')
P="$BIN_DIR/pion_zstd_bench"
R="$BIN_DIR/rust_zstd_bench"
BC="python3 $ROOT_DIR/scripts/bench_compare.py --warmup 1 --rounds $ROUNDS"
DEC_N=200
COMP_N=50
CHUNK=65536

bench() {
  # bench <slug> <title> <bytes> <baseline> <impl>...
  slug=$1; title=$2; bytes=$3; base=$4; shift 4
  echo ""
  echo "=== $title ==="
  set -- "$@"
  args=""
  for impl in "$@"; do
    args="$args --impl \"$impl\""
  done
  eval "$BC --title \"$title\" --bytes $bytes --baseline $base $args \
    --md-out \"$OUT_DIR/bench_$slug.md\" --json-out \"$OUT_DIR/bench_$slug.json\""
}

for corpus in web binlog; do
  if [ "$corpus" = web ]; then RAW=$WEB_RAW; ZST=$WEB_ZST; SIZE=$WEB_SIZE; NAME="Web HTML/CSS/JS/JSON";
  else RAW=$BIN_RAW; ZST=$BIN_ZST; SIZE=$BIN_SIZE; NAME="Structured Binary Log"; fi
  bench "${corpus}_dec" "zstd Decompress: $NAME (1 MiB x $DEC_N, official zstd -3)" \
    "$((SIZE * DEC_N))" rust_ruzstd \
    "pion_zstd=$P decompress $ZST $DEC_N" \
    "rust_ruzstd=$R ruzstd_dec $ZST $DEC_N" \
    "rust_zstd=$R zstd_dec $ZST $DEC_N"
  bench "${corpus}_stream_dec" "zstd Streaming Decompress: $NAME (64 KiB in/out pieces, 1 MiB x $DEC_N)" \
    "$((SIZE * DEC_N))" rust_ruzstd \
    "pion_zstd=$P stream_decompress $ZST $DEC_N $CHUNK" \
    "rust_ruzstd=$R ruzstd_stream_dec $ZST $DEC_N $CHUNK" \
    "rust_zstd=$R zstd_stream_dec $ZST $DEC_N $CHUNK"
  bench "${corpus}_comp3" "zstd Compress L3: $NAME (1 MiB x $COMP_N)" \
    "$((SIZE * COMP_N))" rust_zstd \
    "pion_zstd=$P compress 3 $RAW $COMP_N" \
    "rust_zstd=$R zstd_comp 3 $RAW $COMP_N"
  bench "${corpus}_stream_comp3" "zstd Streaming Compress L3: $NAME (64 KiB writes, 1 MiB x $COMP_N)" \
    "$((SIZE * COMP_N))" rust_zstd \
    "pion_zstd=$P stream_compress 3 $RAW $COMP_N $CHUNK" \
    "rust_zstd=$R zstd_stream_comp 3 $RAW $COMP_N $CHUNK"
  bench "${corpus}_comp1" "zstd Compress fastest: $NAME (Pion L1 vs ruzstd Fastest vs libzstd L1, 1 MiB x $COMP_N)" \
    "$((SIZE * COMP_N))" rust_ruzstd \
    "pion_zstd=$P compress 1 $RAW $COMP_N" \
    "rust_ruzstd=$R ruzstd_comp $RAW $COMP_N" \
    "rust_zstd=$R zstd_comp 1 $RAW $COMP_N"
done
