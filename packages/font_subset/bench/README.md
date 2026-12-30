# Font subset validation and benchmarking

Build the Pion driver with the compiler revision pinned by the repository CI.
Build the Rust driver with the static-font feature set of `subsetter` 0.2.6.
The Python tools use FontTools 4.69.1.

```sh
pionc build --release packages/font_subset/bench/pion_bench -o "$OUT/font-subset-pion"
CARGO_TARGET_DIR="$OUT/rust-target" cargo build --locked --release \
  --manifest-path packages/font_subset/bench/rust/Cargo.toml
python3 -B packages/font_subset/bench/validate.py "$OUT/font-subset-pion" \
  "$TTF" "$NAME_KEYED_OTF" "$CID_KEYED_OTF"
python3 -B packages/font_subset/bench/run.py --pion "$OUT/font-subset-pion" \
  --rust "$OUT/rust-target/release/font-subset-rust-bench" --out "$OUT/results" \
  "$TTF" "$NAME_KEYED_OTF" "$CID_KEYED_OTF"
```

`validate.py` synthesizes Name-keyed and CID-keyed CFF1 fonts with cubic
outlines and calls through global and local subroutines. It also accepts
standalone real fonts. Both GID modes are checked. FontTools compares exact
decomposed drawing commands, bounds, advances and bearings for every mapped
glyph. The script also checks character mappings and SFNT checksums.
Additional CFF1 fixtures cover `seac` closure and compare all 256 Encoding
slots for sparse and full encodings in both GID modes.

The timing driver passes both implementations the same source bytes and
requested glyph IDs with cmap output disabled. The benchmark runner compares
a canonical report from each output font containing the requested GIDs and
their advances and side bearings. Its SHA-256 gate compares those reports.
Font sizes are measured separately because table and subroutine retention
policies differ. The timed programs load each source once and repeatedly
subset it. Results are reported in the root [BENCHMARKS.md](../../../BENCHMARKS.md#font_subset).

## Variable CFF2

The FontTools validator creates two CFF2 fonts with two axes, multiple Font
DICTs, `vsindex` and `blend`, global and local subroutines, and implicit
and explicit HVAR mappings. It checks exact drawing commands, bounds,
horizontal metrics, and empty omitted glyphs at the default and four other
locations in both GID modes. The Source Serif 4 Variable Roman input is
downloaded into the scratch directory.

```sh
SOURCE_SERIF="$OUT/SourceSerif4Variable-Roman.otf"
curl -fL https://raw.githubusercontent.com/adobe-fonts/source-serif/80d3f8894c09c937bebfa9011247d2e1c79fd6f4/VAR/SourceSerif4Variable-Roman.otf -o "$SOURCE_SERIF"
python3 -B packages/font_subset/bench/validate_cff2.py "$OUT/font-subset-pion" "$SOURCE_SERIF"
python3 -B packages/font_subset/bench/run_cff2.py "$OUT/font-subset-pion" "$SOURCE_SERIF" --out "$OUT"
```
