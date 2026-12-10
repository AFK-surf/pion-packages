#!/bin/sh
# Read-only data the Unicode property tables add to real --release binaries.
#   sh scripts/check_unicode_table_sizes.sh
# Builds three programs in parallel: a hello world, packages/unicode_segment/size_probe (graphemes only) and
# packages/unicode_width/size_probe (str_width only), and measures their read-only data (Mach-O __const +
# __cstring, or ELF .rodata*). Fails if
# - the graphemes-only program links the word / sentence tables (`const_w_blob` / `const_s_blob`) or lacks the
#   grapheme table (`const_g_blob`), or adds more than SEG_PROBE_RODATA_MAX bytes over hello;
# - the str_width-only program adds more than WIDTH_PROBE_RODATA_MAX bytes over hello.
# Limits: the larger of the macOS arm64 (+4,818 / +6,930 B) and Linux x86-64 (+4,576 / +6,688 B) measurements
# at pion@4dccb291, plus ~2%.
set -eu
PIONC="${PIONC:-pionc}"
SEG_PROBE_RODATA_MAX=${SEG_PROBE_RODATA_MAX:-4915}
WIDTH_PROBE_RODATA_MAX=${WIDTH_PROBE_RODATA_MAX:-7069}
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

mkdir -p "$T/hello/src" "$T/bin"
printf '[package]\nname = "size_probe_hello"\nversion = "0.1.0"\n' > "$T/hello/pion.toml"
printf 'pub fn main(w : World) -> Int {\n  io_println(w, "hello")\n  0\n}\n' > "$T/hello/src/main.pion"

build() { # name dir
  if "$PIONC" build --release -o "$T/bin/$1" "$2" > "$T/$1.log" 2>&1; then echo 0 > "$T/$1.rc"; else echo 1 > "$T/$1.rc"; fi
}
build hello "$T/hello" &
build seg "$ROOT/packages/unicode_segment/size_probe" &
build width "$ROOT/packages/unicode_width/size_probe" &
wait
for b in hello seg width; do
  [ "$(cat "$T/$b.rc" 2> /dev/null)" = 0 ] || { echo "build of $b failed:"; cat "$T/$b.log"; exit 1; }
done

rodata() {
  if size -m "$1" > "$T/size.txt" 2> /dev/null; then
    awk '/Section __const:|Section __cstring:/ { s += $3 } END { print s + 0 }' "$T/size.txt"
  else
    size -A "$1" | awk '$1 ~ /^\.rodata/ { s += $2 } END { print s + 0 }'
  fi
}

fail=0
[ "$("$T/bin/seg" "e$(printf '\314\201')x")" = "2" ] || { echo "size_probe (unicode_segment) gave a wrong answer"; fail=1; }
[ "$("$T/bin/width" "$(printf '\344\275\240')a")" = "3" ] || { echo "size_probe (unicode_width) gave a wrong answer"; fail=1; }

syms=$(nm "$T/bin/seg" 2> /dev/null || true)
printf '%s\n' "$syms" | grep -q 'const_g_blob' || { echo "graphemes-only program: no const_g_blob symbol; did the table names change?"; fail=1; }
if printf '%s\n' "$syms" | grep -qE 'const_(w|s)_blob'; then
  echo "graphemes-only program links the word / sentence tables:"
  printf '%s\n' "$syms" | grep -E 'const_(w|s)_blob'
  fail=1
fi
hello=$(rodata "$T/bin/hello")
seg=$(rodata "$T/bin/seg")
width=$(rodata "$T/bin/width")
echo "hello: read-only data $hello B"
echo "graphemes-only program: $seg B, +$((seg - hello)) B over hello (limit +$SEG_PROBE_RODATA_MAX B)"
echo "str_width-only program: $width B, +$((width - hello)) B over hello (limit +$WIDTH_PROBE_RODATA_MAX B)"
[ "$hello" -gt 0 ] && [ $((seg - hello)) -le "$SEG_PROBE_RODATA_MAX" ] || { echo "graphemes-only read-only data over budget"; fail=1; }
[ $((width - hello)) -le "$WIDTH_PROBE_RODATA_MAX" ] || { echo "str_width-only read-only data over budget"; fail=1; }
exit $fail
