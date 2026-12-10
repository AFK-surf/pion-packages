#!/bin/sh
# Read-only data budget of the Unicode property tables, measured on real --release binaries.
#   sh scripts/check_unicode_table_sizes.sh
# - packages/unicode_segment/size_probe (graphemes only) links `g_blob` and never `ws_blob`, and its read-only data
#   (Mach-O __const + __cstring, or ELF .rodata*) stays <= SEG_PROBE_RODATA_MAX bytes;
# - packages/unicode_width/size_probe (str_width only) stays <= WIDTH_PROBE_RODATA_MAX bytes.
# A hello-world program has about 0.7 KB of read-only data of its own on both formats.
set -eu
PIONC="${PIONC:-pionc}"
SEG_PROBE_RODATA_MAX=${SEG_PROBE_RODATA_MAX:-10240}
WIDTH_PROBE_RODATA_MAX=${WIDTH_PROBE_RODATA_MAX:-8192}
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

rodata() {
  if size -m "$1" > "$T/size.txt" 2> /dev/null; then
    awk '/Section __const:|Section __cstring:/ { s += $3 } END { print s + 0 }' "$T/size.txt"
  else
    size -A "$1" | awk '$1 ~ /^\.rodata/ { s += $2 } END { print s + 0 }'
  fi
}

fail=0
"$PIONC" build --release -o "$T/seg" "$ROOT/packages/unicode_segment/size_probe" > "$T/build.log" 2>&1 || { cat "$T/build.log"; exit 1; }
"$PIONC" build --release -o "$T/width" "$ROOT/packages/unicode_width/size_probe" > "$T/build.log" 2>&1 || { cat "$T/build.log"; exit 1; }
[ "$("$T/seg" "e$(printf '\314\201')x")" = "2" ] || { echo "size_probe (unicode_segment) gave a wrong answer"; fail=1; }
[ "$("$T/width" "$(printf '\344\275\240')a")" = "3" ] || { echo "size_probe (unicode_width) gave a wrong answer"; fail=1; }

syms=$(nm "$T/seg" 2> /dev/null || true)
if ! printf '%s\n' "$syms" | grep -q 'const_g_blob'; then
  echo "graphemes-only program: grapheme table symbol (const_g_blob) not found; did the table names change?"
  fail=1
fi
if printf '%s\n' "$syms" | grep -q 'const_ws_blob'; then
  echo "graphemes-only program links the word / sentence table (const_ws_blob)"
  fail=1
fi
seg=$(rodata "$T/seg")
width=$(rodata "$T/width")
echo "graphemes-only program: read-only data $seg B (limit $SEG_PROBE_RODATA_MAX B)"
echo "str_width-only program: read-only data $width B (limit $WIDTH_PROBE_RODATA_MAX B)"
[ "$seg" -gt 0 ] && [ "$seg" -le "$SEG_PROBE_RODATA_MAX" ] || { echo "graphemes-only read-only data over budget"; fail=1; }
[ "$width" -gt 0 ] && [ "$width" -le "$WIDTH_PROBE_RODATA_MAX" ] || { echo "str_width-only read-only data over budget"; fail=1; }
exit $fail
