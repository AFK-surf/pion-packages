#!/bin/sh
# Read-only data the Unicode property tables add to real --release binaries.
#   sh scripts/check_unicode_table_sizes.sh
# Builds a hello world and four Unicode probes and measures their read-only data
# (Mach-O __const + __cstring, or ELF .rodata*). Fails if
# - the graphemes-only program links the word / sentence tables (`const_w_blob` / `const_s_blob`) or lacks the
#   grapheme table (`const_g_blob`), or adds more than SEG_PROBE_RODATA_MAX bytes over hello;
# - the str_width-only program adds more than WIDTH_PROBE_RODATA_MAX bytes over hello;
# - the NFC-only program links compatibility data or exceeds NORM_PROBE_RODATA_MAX bytes over hello;
# - the category-only program links Script data or exceeds PROPS_PROBE_RODATA_MAX bytes over hello.
# Limits: the larger of macOS arm64 and Linux x86-64 measurements at pion@d865d86f
# (Linux x86-64: +4,928 / +7,008 / +41,472 / +36,000 B), plus ~2%.
# Under pion@e1980599, ELF pools <=128 B string literals into per-size SHF_MERGE sections
# (.rodata.pion_str); GNU ld collects whole sections, so category-only carries the 248
# unused <=7 B Script name literals in the 40 B pool (+9,920 B) on Linux x86-64 while
# Script/Extensions data tables remain excluded (verified by payload below).
set -eu
PIONC="${PIONC:-pionc}"
SEG_PROBE_RODATA_MAX=${SEG_PROBE_RODATA_MAX:-5027}
WIDTH_PROBE_RODATA_MAX=${WIDTH_PROBE_RODATA_MAX:-7181}
NORM_PROBE_RODATA_MAX=${NORM_PROBE_RODATA_MAX:-44000}
PROPS_PROBE_RODATA_MAX=${PROPS_PROBE_RODATA_MAX:-36720}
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
build norm "$ROOT/packages/unicode_norm/size_probe" &
build props "$ROOT/packages/unicode_props/size_probe" &
wait
for b in hello seg width norm props; do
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
[ "$("$T/bin/norm" "e$(printf '\314\201')")" = "$(printf '\303\251')" ] || { echo "size_probe (unicode_norm) gave a wrong answer"; fail=1; }
[ "$("$T/bin/props" 131072)" = "Lo" ] || { echo "size_probe (unicode_props) gave a wrong answer"; fail=1; }

# Direct table reads can discard const_* wrappers. Match complete generated
# payloads, including the forbidden ones, independently of symbol retention.
python3 - "$ROOT/packages" "$T/bin" <<'PY' || fail=1
from pathlib import Path
import re
import struct
import subprocess
import sys

packages, binaries = map(Path, sys.argv[1:])
errors = []

def check(probe, package, required, forbidden, legacy):
    source = packages / ("unicode_" + package) / "src"
    text = "\n".join(p.read_text() for p in source.glob("*tables.pion"))
    binary = (binaries / probe).read_bytes()
    for name in [required, *forbidden]:
        match = re.search(rf"^let {name} : String = \"((?:\\x[0-9A-Fa-f]{{2}})+)\"$", text, re.M)
        if match:
            payload = bytes.fromhex(match[1].replace("\\x", ""))
        else:
            array = re.search(rf"^let {name} : ImmArray\[(Int|Script)\] = \[([^]]+)\]", text, re.M)
            if not array:
                sys.exit(f"{probe}: cannot read generated table {name}")
            items = array[2].strip().rstrip(",").split(",")
            if array[1] == "Int":
                payload = struct.pack(f"<{len(items)}i", *map(int, items))
            else:
                # Native Script values are one-based, pointer-sized enum tags.
                variants = re.search(r"pub enum Script \{([^}]+)\}", text)[1].split()
                tags = {"Script::" + v: i for i, v in enumerate(variants, 1)}
                payload = struct.pack(f"<{len(items)}Q", *(tags[x.strip()] for x in items))
        if (payload in binary) != (name == required):
            reason = "required table missing" if name == required else "unused table linked"
            errors.append(f"{probe}: {reason}: {name}")
    # Retain the original negative checks for any surviving wrappers.
    if re.search(legacy, subprocess.check_output(["nm", binaries / probe], text=True)):
        errors.append(f"{probe}: unused table symbol linked")

check("seg", "segment", "g_blob", ["w_blob", "s_blob"], r"const_(w|s)_blob")
check("norm", "norm", "canonical_decomp_index_blob",
      ["compatibility_decomp_index_blob", "compatibility_decomp_pool_blob",
       "compatibility_info_blob", "compatibility_info_table"], r"const_compatibility_")
check("props", "props", "category_id_blob",
      ["script_id_blob", "scripts_by_id", "extensions_offset_blob",
       "extensions_offset_table", "extensions_pool_blob"], r"const_(script_id|scripts?_by_id|extensions_)")
if errors:
    sys.exit("\n".join(errors))
PY
hello=$(rodata "$T/bin/hello")
seg=$(rodata "$T/bin/seg")
width=$(rodata "$T/bin/width")
norm=$(rodata "$T/bin/norm")
props=$(rodata "$T/bin/props")
echo "hello: read-only data $hello B"
echo "graphemes-only program: $seg B, +$((seg - hello)) B over hello (limit +$SEG_PROBE_RODATA_MAX B)"
echo "str_width-only program: $width B, +$((width - hello)) B over hello (limit +$WIDTH_PROBE_RODATA_MAX B)"
echo "NFC-only program: $norm B, +$((norm - hello)) B over hello (limit +$NORM_PROBE_RODATA_MAX B)"
echo "category-only program: $props B, +$((props - hello)) B over hello (limit +$PROPS_PROBE_RODATA_MAX B)"
[ "$hello" -gt 0 ] && [ $((seg - hello)) -le "$SEG_PROBE_RODATA_MAX" ] || { echo "graphemes-only read-only data over budget"; fail=1; }
[ $((width - hello)) -le "$WIDTH_PROBE_RODATA_MAX" ] || { echo "str_width-only read-only data over budget"; fail=1; }
[ $((norm - hello)) -le "$NORM_PROBE_RODATA_MAX" ] || { echo "NFC-only read-only data over budget"; fail=1; }
[ $((props - hello)) -le "$PROPS_PROBE_RODATA_MAX" ] || { echo "category-only read-only data over budget"; fail=1; }
exit $fail
