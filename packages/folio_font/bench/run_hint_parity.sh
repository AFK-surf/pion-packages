#!/bin/sh
# Compares every glyph outline of folio_font, hinted at 17 sizes and unhinted, bit for bit with hayro 0.9.0's font
# stack (skrifa 0.49.0) built for wasm32 +simd128.
#
#   PIONC=... sh run_hint_parity.sh <out-dir> [font|pdf...]
#
# <out-dir> must be new or empty. Of a font collection (.ttc) only the first font, index 0, is compared.
# Fonts: the 14 standard font programs of hayro-font 0.5.0, the test fonts of skrifa (font-test-data 0.10.1), every
# font embedded in hayro's own test PDFs (pinned commit) and whatever fonts and PDFs are given. With PION_WASM_RT
# (pion's runtime/pion_wasm_rt.mjs) the wasm32 build of folio_font is compared as well. HINT_MAX_GLYPHS limits the
# glyphs per font, spread evenly (default 1500, 0: all). HINT_MUTATIONS=N also compares N damaged copies of the fonts
# of at most 64 KiB (mutate_fonts.py). Nothing is written into the repository.
# Exits non-zero on any difference, and prints the counts of compare_hints.py.
set -eu
OUT=$1; shift
HERE=$(cd "$(dirname "$0")" && pwd)
MAX=${HINT_MAX_GLYPHS:-1500}
JOBS=${HINT_JOBS:-$(getconf _NPROCESSORS_ONLN)}
# Nothing of the caller's is ever deleted or mixed with the results: only a new or empty directory will do.
if [ -e "$OUT" ] || [ -L "$OUT" ]; then
  [ -d "$OUT" ] || { echo "$0: not a directory: $OUT" >&2; exit 2; }
  entries=$(ls -A "$OUT")
  [ -z "$entries" ] || { echo "$0: not empty: $OUT" >&2; exit 2; }
fi
mkdir -p "$OUT/fonts"
OUT=$(cd "$OUT" && pwd)
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$OUT/target}"

cargo build --locked --release --manifest-path "$HERE/hint-oracle/Cargo.toml"
RUSTFLAGS="-Ctarget-feature=+simd128" cargo build --locked --release --lib --target wasm32-unknown-unknown \
  --manifest-path "$HERE/hint-oracle/Cargo.toml"
ORACLE=$CARGO_TARGET_DIR/release/folio-hint-oracle
ORACLE_WASM=$CARGO_TARGET_DIR/wasm32-unknown-unknown/release/folio_hint_oracle.wasm
"$PIONC" build --release -o "$OUT/folio-hint-dump" "$HERE/hint_dump"

# Fonts.
STD14=$(cargo metadata --locked --format-version 1 --manifest-path "$HERE/hint-oracle/Cargo.toml" |
  python3 -c 'import json,os,sys; print(os.path.dirname(next(p["manifest_path"] for p in json.load(sys.stdin)["packages"] if p["name"] == "hayro-font")))')
cp "$STD14"/assets/*.pfb "$OUT/fonts/"
curl -fsSL https://static.crates.io/crates/font-test-data/font-test-data-0.10.1.crate -o "$OUT/ftd.crate"
echo "d7d5eef7b0018a69fbb83b4f1e723631176fcb91759942a0c4654b4b3a40f4af  $OUT/ftd.crate" | sha256sum -c - >/dev/null
tar xzf "$OUT/ftd.crate" -C "$OUT"
for f in "$OUT"/font-test-data-0.10.1/test_data/ttf/* "$OUT"/font-test-data-0.10.1/test_data/ttc/* "$OUT"/font-test-data-0.10.1/test_data/type1/*; do
  cp "$f" "$OUT/fonts/ftd-$(basename "$f")"
done
git clone -q --filter=blob:none --no-checkout https://github.com/LaurenzV/hayro "$OUT/hayro"
git -C "$OUT/hayro" checkout -q 3f3825c3e50bb41ed6ec6c3f4b6007978bd13def
python3 "$HERE/corpus.py" pdfs "$OUT/hayro/tests/pdfs"
find "$OUT/hayro/tests/pdfs" -name '*.pdf' -print0 | xargs -0 -n 20 -P "$JOBS" "$ORACLE" extract "$OUT/fonts"
python3 "$HERE/corpus.py" fonts "$OUT/fonts"
for f in "$@"; do
  case $f in
    *.pdf) "$ORACLE" extract "$OUT/fonts" "$f" ;;
    *)
      name=$(basename "$f")
      [ ! -e "$OUT/fonts/$name" ] || { echo "$0: two fonts named $name" >&2; exit 2; }
      cp "$f" "$OUT/fonts/$name"
      ;;
  esac
done
if [ "${HINT_MUTATIONS:-0}" -gt 0 ]; then
  find "$OUT/fonts" -type f -size -64k ! -name 'mut*' -print0 | sort -z |
    xargs -0 python3 "$HERE/mutate_fonts.py" "$OUT/fonts" "$HINT_MUTATIONS"
fi

# Dumps, the reference first.
mkdir -p "$OUT/rust-wasm32" "$OUT/rust-native" "$OUT/folio-native"
each() { find "$OUT/fonts" -type f -print0 | sort -z | xargs -0 -n 4 -P "$JOBS" "$@"; }
each node "$HERE/run_oracle.mjs" "$ORACLE_WASM" "$OUT/rust-wasm32" "$MAX"
# A damaged font can make the native oracle abort, so each font has its own process.
find "$OUT/fonts" -type f -print0 | xargs -0 -n 1 -P "$JOBS" sh -c '"$0" dump "$1" "$2" "$3" 2>/dev/null || echo "trap native" > "$1/$(basename "$3").txt"' \
  "$ORACLE" "$OUT/rust-native" "$MAX"
each "$OUT/folio-hint-dump" dump "$OUT/folio-native" "$MAX"
set -- rust-native folio-native
if [ -n "${PION_WASM_RT:-}" ]; then
  mkdir -p "$OUT/folio-wasm32"
  "$PIONC" build --release --target wasm32 -o "$OUT/folio-hint-dump.wasm" "$HERE/hint_dump"
  each node "$PION_WASM_RT" "$OUT/folio-hint-dump.wasm" dump "$OUT/folio-wasm32" "$MAX"
  set -- "$@" folio-wasm32
fi
rc=0
python3 "$HERE/compare_hints.py" --max "$MAX" "$OUT" rust-wasm32 "$@" || rc=1

# The same through PDFs and hayro's public API: which glyph of which program a character code draws, and how.
python3 "$HERE/compare_pdfs.py" "$JOBS" "$ORACLE" "$OUT/folio-hint-dump" "$OUT/hayro/tests/pdfs" || rc=1
exit $rc
