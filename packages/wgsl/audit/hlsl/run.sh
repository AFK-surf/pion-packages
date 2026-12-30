#!/bin/sh
# Real Direct3D 11 compiler gate for `compile_to_hlsl` (see README.md).
#   sh packages/wgsl/audit/hlsl/run.sh
# 1. `dump/` (compile_to_hlsl) translates `corpus/*.wgsl` (ThreeP programs, PMREM, the constant-folded
#    semantic suite and the uniform layout probe) and every WGSL block of `wgsl_hlsl_test.pion`.
# 2. Microsoft's `d3dcompiler_47.dll` under Wine compiles every entry point with the pion-native `gpu`
#    D3D11 flags (`vs_4_0` / `ps_4_0`, `D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | ENABLE_STRICTNESS |
#    OPTIMIZATION_LEVEL1`; compute entries as `cs_5_0`), prints D3DReflect and the disassembly.
# 3. `judge.py check` requires zero errors and zero warnings, the constant-folded results of
#    `semantic_const_fold.wgsl` to equal the Python-computed values and the reflected cbuffer
#    offsets / sizes of `uniform_layout.wgsl` to equal the WGSL uniform layout.
# Wine runs in a Debian container (podman or docker; `Containerfile`), or directly when
# D3DCOMPILER_47=/path/to/d3dcompiler_47.dll and wine + x86_64-w64-mingw32-gcc are installed.
# Requires pionc and python3. Nothing is written inside the repository.
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PKG=$(CDPATH= cd -- "$HERE/../.." && pwd)
OUT=${HLSL_AUDIT_OUT:-${TMPDIR:-/tmp}/pion-wgsl-hlsl-audit}
rm -rf "$OUT" && mkdir -p "$OUT/wgsl" "$OUT/hlsl"
cp "$HERE"/corpus/*.wgsl "$OUT/wgsl/"
python3 -I "$HERE/judge.py" extract "$PKG/wgsl_hlsl_test.pion" "$OUT/wgsl"
${PIONC:-pionc} build -o "$OUT/wgsl_hlsl_dump" "$HERE/dump" > "$OUT/build.log" 2>&1 || { cat "$OUT/build.log"; exit 1; }
"$OUT/wgsl_hlsl_dump" "$OUT/hlsl" "$OUT"/wgsl/*.wgsl || true
cp "$HERE/hlslc.c" "$OUT/"
if [ -n "${D3DCOMPILER_47:-}" ]; then
  python3 -I "$HERE/judge.py" jobs "$OUT" "$OUT"
  x86_64-w64-mingw32-gcc -O1 -o "$OUT/hlslc.exe" "$OUT/hlslc.c"
  cp "$D3DCOMPILER_47" "$OUT/d3dcompiler_47.dll"
  (cd "$OUT" && WINEPREFIX="$OUT/wineprefix" WINEDEBUG=-all WINEDLLOVERRIDES=d3dcompiler_47=n HLSLC_DISASM=1 \
    wine hlslc.exe -l "Z:$OUT/jobs.txt" > "$OUT/fxc.log" 2>&1) || true
else
  CTR=${CONTAINER:-$(command -v podman || command -v docker)}
  IMG=${HLSLC_IMAGE:-pion-glsl-hlslc-wine:1}
  python3 -I "$HERE/judge.py" jobs "$OUT" /w
  "$CTR" image inspect "$IMG" > /dev/null 2>&1 || "$CTR" build -q -t "$IMG" -f "$HERE/Containerfile" "$HERE"
  "$CTR" run --rm -e HLSLC_DISASM=1 -v "$OUT":/w -w /w "$IMG" sh -c '
    x86_64-w64-mingw32-gcc -O1 -o /tmp/hlslc.exe /w/hlslc.c &&
    cp /opt/t/d3dcompiler_47.dll /tmp/ && cd /tmp && wine hlslc.exe -l Z:/w/jobs.txt' > "$OUT/fxc.log" 2>&1 || true
fi
python3 -I "$HERE/judge.py" check "$OUT"
