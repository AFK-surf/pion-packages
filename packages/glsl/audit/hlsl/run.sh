#!/bin/sh
# Real Direct3D 11 compiler gate for `compile_program`'s HLSL output.
#   sh packages/glsl/audit/hlsl/run.sh
# 1. `pionc test` writes the HLSL (and the std140 leaf offsets) of every program the HLSL
#    tests cover (`hlsl_dump_for_fxc`, PION_GLSL_HLSL_DUMP).
# 2. A Debian container runs Microsoft's `d3dcompiler_47.dll` under Wine: `D3DCompile` with
#    `vs_4_0` / `ps_4_0` and `D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | D3DCOMPILE_ENABLE_STRICTNESS`
#    (the pion-native `gpu` D3D11 flags), then `D3DReflect` of every cbuffer leaf.
# 3. `check_layout.py` compares each reflected leaf offset with the std140 reflection and the
#    reflected cbuffer size with `uniform_block_size`.
# Requires pionc, python3 and podman (or docker). Nothing is written inside the repository.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PKG=$(CDPATH= cd -- "$HERE/../.." && pwd)
OUT=${HLSL_AUDIT_OUT:-${TMPDIR:-/tmp}/pion-glsl-hlsl-audit}
CTR=${CONTAINER:-$(command -v podman || command -v docker)}
IMG=${HLSLC_IMAGE:-pion-glsl-hlslc-wine:1}
rm -rf "$OUT" && mkdir -p "$OUT/hlsl"
cp "$HERE/hlslc.c" "$OUT/"
PION_GLSL_HLSL_DUMP="$OUT/hlsl" ${PIONC:-pionc} test "$PKG" --filter hlsl_dump_for_fxc > "$OUT/dump.log" 2>&1 || { cat "$OUT/dump.log"; exit 1; }
"$CTR" image inspect "$IMG" > /dev/null 2>&1 || "$CTR" build -q -t "$IMG" -f "$HERE/Containerfile" "$HERE"
"$CTR" run --rm -v "$OUT":/w -w /w "$IMG" sh -c '
  x86_64-w64-mingw32-gcc -O1 -o /tmp/hlslc.exe /w/hlslc.c -lole32 &&
  cp /opt/t/d3dcompiler_47.dll /tmp/ && cd /tmp && wine hlslc.exe $(ls /w/hlsl/*.hlsl | sed "s#^/w#Z:/w#")' > "$OUT/report.txt" 2>&1 || true
tr -d '\r' < "$OUT/report.txt" | grep -E "^RESULT FAIL|error X" || true
tr -d '\r' < "$OUT/report.txt" | tail -1
tr -d '\r' < "$OUT/report.txt" | tail -1 | grep -q "TOTAL bad=0 " || exit 1
status=0
python3 -I "$HERE/check_layout.py" "$OUT/report.txt" "$OUT/hlsl" > "$OUT/layout.txt" || status=$?
tail -1 "$OUT/layout.txt"
exit $status
