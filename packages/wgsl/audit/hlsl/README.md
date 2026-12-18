# `compile_to_hlsl` real-compiler gate

```sh
sh packages/wgsl/audit/hlsl/run.sh          # Wine in a Debian container (podman or docker)
D3DCOMPILER_47=/path/to/d3dcompiler_47.dll \
  sh packages/wgsl/audit/hlsl/run.sh        # local wine + x86_64-w64-mingw32-gcc
```

1. `dump/` translates `corpus/*.wgsl` and every WGSL block of `../../wgsl_hlsl_test.pion` with
   `compile_to_hlsl`.
2. `hlslc.c` (built with MinGW, run under Wine) loads Microsoft's `d3dcompiler_47.dll` (the one
   shipped with Electron 33.2.1, see `Containerfile`) and compiles every `@vertex` entry as
   `vs_4_0`, every `@fragment` entry as `ps_4_0` (and `@compute` as `cs_5_0`) with the pion-native
   `gpu` v0.4 flags `D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | D3DCOMPILE_ENABLE_STRICTNESS |
   D3DCOMPILE_OPTIMIZATION_LEVEL1`, then prints `D3DReflect` (bound `b` / `t` / `s` registers,
   cbuffer sizes and member offsets, input / output signatures) and `D3DDisassemble`.
3. `judge.py check` fails on any compiler error or warning, on any `compile_to_hlsl` error except the
   intended refusal (`register(b17)`), on any constant-folded `mov o0.xyzw, l(...)` of
   `corpus/semantic_const_fold.wgsl` that differs from `semantic_const_fold.expected.json`
   (computed independently in Python: matrix products in both orders, column indexing, transpose,
   `mat2x3`, `*=`, integer `/` and `%` by 0 and `INT_MIN / -1`, ties-to-even `round`, bit builtins,
   norm packing, `modf` / `frexp`, `loop` / `continuing` / `break if` reading body declarations,
   `vec4i` division and remainder, `switch`, pointers, arrays), and on any
   cbuffer member offset or size of `corpus/uniform_layout.wgsl` that differs from the WGSL uniform
   layout (`uniform_layout.expected.json`).

`corpus/threep_*.wgsl` are programs of the ThreeP shader generator (`packages/shaders`
`generate_wgsl`): Basic / Lambert / Phong (256 light slots) / Standard / Physical with maps, IBL
(PMREM), clearcoat, sheen, normal maps, tangents, basic and PCF shadows, skinning, instancing,
sprites and depth-only passes, plus the four PMREM programs. `runtime_bit_builtins_fma_int_vectors.wgsl`
feeds `fma`, the six bit builtins (scalar and vector, `u32` and `i32`) and `vec2i` / `vec4i` `/` `%` from a
uniform so nothing is constant-folded (FXC lowers `countbits` / `reversebits` / `firstbithigh` /
`firstbitlow` to Shader Model 4.0 instruction sequences); `loop_continuing_body_scope.wgsl` reads loop-body
declarations from `continuing` / `break if`, with `continue` and an inner `switch`.

Result at v0.2.0 (Linux x86_64, Wine 10.0, d3dcompiler_47 from Electron 33.2.1):

```
compile_to_hlsl: 38 WGSL modules, 1 refused (expected 1)
d3dcompiler_47: 86 entry points ok, 0 failed, 0 warnings
semantic (constant-folded results): 24 / 24
uniform layout (D3DReflect): 22 / 22
HLSL AUDIT PASS
```

The generated sources start with `#pragma warning(disable : 3571 3556 3579 4000)`: FXC warnings
that WGSL semantics make moot (`pow` of a possibly negative base, which WGSL also leaves undefined;
integer division speed; `groupshared` seen while compiling a vertex / pixel entry of a module that
also has compute entries; FXC's early-return "potentially uninitialized" false positive, where the
validator proves every WGSL path returns and every emitted local is initialized).
