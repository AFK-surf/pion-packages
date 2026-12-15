#!/bin/sh
# Compare the structured byte sniffer with Rust infer on the upstream sample files.
set -eu

BENCH_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT_DIR=$(CDPATH= cd -- "$BENCH_DIR/../../.." && pwd)
OUT_DIR=${1:?usage: run_sniff_type.sh OUTPUT_DIRECTORY}
mkdir -p "$OUT_DIR"
OUT_DIR=$(CDPATH= cd -- "$OUT_DIR" && pwd)
INFER_REV=cb05400c5f43e07200fbc1c5753e15946e9b1de8 # v0.22.0

curl -fsSL --retry 2 "https://codeload.github.com/bojand/infer/tar.gz/$INFER_REV" -o "$OUT_DIR/infer.tar.gz"
tar -xzf "$OUT_DIR/infer.tar.gz" -C "$OUT_DIR" "infer-$INFER_REV/testdata"
"${PIONC:-pionc}" build --release -o "$OUT_DIR/pion_mime_bench" "$BENCH_DIR/pion_bench"
CARGO_TARGET_DIR="$OUT_DIR/target" cargo build --release --locked --manifest-path "$BENCH_DIR/rust/Cargo.toml"

python3 - "$ROOT_DIR" "$OUT_DIR" "$OUT_DIR/infer-$INFER_REV/testdata" <<'PY'
from pathlib import Path
from shlex import join
import struct
import subprocess
import sys

root, out, samples = map(Path, sys.argv[1:])
corpora = {
    "media-binary": (
        "sample.jpg sample.png sample.gif sample.tif sample2.tif sample3.tif sample4.tif sample5.tif "
        "sample.bmp sample.psd sample.ico sample.heic sample2.heic sample.avif spline_on_first_frame.jxl "
        "sample.mp3 sample_48kbps.opus sample_elf sample.exe sample_mach_x86 sample_mach_x64 "
        "sample_mach_ppc sample_mach_fat sample.class sample.wasm sample.db sample.tar.zst sample.tar.lz4 "
        "sample.cpio sample.skippable.zst sample.ttf sample.mp4 sample.mkv sample.webm sample.mov "
        "sample2.mov sample.avi sample.flv sample.pdf"
    ).split(),
    "documents": (
        "sample.doc sample.xls sample.ppt sample.docx sample.xlsx sample.pptx "
        "sample.epub sample.odt sample.ods sample.odp"
    ).split(),
}

for name, paths in corpora.items():
    corpus = out / f"{name}.bin"
    with corpus.open("wb") as output:
        for path in paths:
            sample = (samples / path).read_bytes()
            output.write(struct.pack("<I", len(sample)))
            output.write(sample)
    pion = join([str(out / "pion_mime_bench"), "sniff_type", str(corpus)])
    rust = join([str(out / "target/release/mime-bench-rust"), "sniff_type", str(corpus)])
    subprocess.run(
        [
            sys.executable, str(root / "scripts/bench_compare.py"),
            "--title", f"Structured file sniffing ({name}, {len(paths)} files)",
            "--impl", f"pion={pion}", "--impl", f"rust_infer={rust}", "--baseline", "rust_infer",
            "--warmup", "1", "--rounds", "5", "--ops", str(len(paths) * 4096),
            "--md-out", str(out / f"{name}.md"), "--json-out", str(out / f"{name}.json"),
        ],
        check=True,
    )
PY
