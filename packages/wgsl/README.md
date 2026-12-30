# `wgsl` (v0.2.1)

100% pure Pion W3C WGSL frontend (lexer, recursive-descent parser, AST, static semantic validator, module reflection) and deterministic three-backend transpiler (**WGSL → Metal Shading Language 2.x**, **WGSL → GLSL ES 3.00 / GLSL 450 Compute** & **WGSL → Direct3D 11 HLSL `vs_4_0` / `ps_4_0`**).

- **Zero `extern "C"`**, **zero `World`**, **zero external dependencies**, **zero module-level mutable globals** in `src/`.
- **DoS-hardened** via `ParseLimits` (`max_source_bytes`, `max_tokens`, `max_nesting_depth`) with structured `WgslError` diagnostics carrying 1-based `(line, col)`.
- **Zero-string-allocation flat token stream** (`val struct WgslToken`) and direct `StringBuilder` codegen for high throughput and minimal RSS.

## GLSL depth textures

For a global `texture_depth_2d`, the GLSL backend emits a regular `sampler2D` and extracts the scalar depth with `.x` for `textureSample`, `textureSampleLevel` and `textureLoad`. Comparison sampling keeps `sampler2DShadow`. Using both modes for the same binding in one entry point (including reachable helpers) returns a code generation error because GLSL combines texture and sampler types. Reference depth resources directly from helpers. Passing a depth texture as a helper parameter returns an explicit error.

## Public API

```pion
import "wgsl"

// Parse only -> Result[WgslModule, WgslError]
wgsl::parse(source, wgsl::ParseLimits::default())

// Parse + static validation + reflection -> Result[ModuleReflection, WgslError]
wgsl::validate(source, wgsl::ParseLimits::default())
wgsl::reflect(source)

// Transpile to Metal Shading Language (MSL 2.x) -> Result[CompiledModule, WgslError]
wgsl::compile_to_msl(source, wgsl::CompileOptions::default())

// Transpile to GLSL ES 3.00 (vertex/fragment) or GLSL 450 (compute)
wgsl::compile_to_glsl(source, wgsl::CompileOptions::with_entry_point("vs_main"))

// Transpile to Direct3D 11 HLSL (Shader Model 4.0): every entry point under its WGSL name,
// for `gpu::HlslShader { source, vertex_entry: "vs_main", fragment_entry: "fs_main" }`
wgsl::compile_to_hlsl(source, wgsl::CompileOptions::default())

// Entry point lookup
wgsl::find_entry_point(compiled.reflection, "vs_main")
```

## Direct3D 11 HLSL backend (`compile_to_hlsl`, v0.2.0)

The output is one source holding every `@vertex` / `@fragment` (and `@compute`) entry point under its WGSL name, compiled by the pion-native `gpu` v0.4 Direct3D 11 backend as `vs_4_0` / `ps_4_0` with `D3DCOMPILE_PACK_MATRIX_COLUMN_MAJOR | D3DCOMPILE_ENABLE_STRICTNESS`:

| WGSL | HLSL |
| --- | --- |
| `var<uniform> u : T` | `cbuffer _cb_u : register(b<msl_slot>) { T u; };` (`b0..b13`; a slot above 13 is a `CodegenError`) |
| `texture_2d<f32>` / `texture_cube<f32>` / `texture_2d_array<f32>` / `texture_3d<f32>` / `texture_depth_2d` | `Texture2D<float4>` / `TextureCube<float4>` / `Texture2DArray<float4>` / `Texture3D<float4>` / `Texture2D<float>` `: register(t<msl_slot>)` |
| `sampler` / `sampler_comparison` | `SamplerState` / `SamplerComparisonState` `: register(s<msl_slot>)` |
| vertex `@location(N)` input | `: ATTR<N>` (`SemanticName = "ATTR"`, `SemanticIndex = N`) |
| `@builtin(vertex_index)` / `instance_index` | `uint : SV_VertexID` / `SV_InstanceID` |
| vertex output / fragment input `@location(N)` | `: TEXCOORD<N>`: one signature per module (every location any vertex entry writes or fragment entry reads, ascending, then `SV_Position`), so all vertex outputs and fragment inputs share one register layout; `@interpolate(flat)` / integers are `nointerpolation`, `linear` is `noperspective`, `centroid` is `centroid` |
| `@builtin(position)` / `front_facing` | `float4 : SV_Position` / `bool : SV_IsFrontFace` |
| fragment `@location(N)` / `@builtin(frag_depth)` output | `: SV_Target<N>` / `float : SV_Depth` (no output: `void`, for depth-only pipelines) |

- **Matrices.** WGSL `matCxR` is HLSL `floatCxR` whose rows are the WGSL columns (`row_major` in structs and constant buffers, so every WGSL column is one 16-byte register as in the WGSL uniform layout). Constructors keep their argument order, `m[i]` is column `i`, `M * v` is `mul(v, M)`, `v * M` is `mul(M, v)`, `A * B` is `mul(B, A)` and `*=` follows.
- **Uniform layout.** Structs reachable from `var<uniform>` are padded with `uint _padN` members so every member sits at its WGSL offset (`@size`, `@align`, `vec3` + scalar, `mat3x3f`, nested structs, `array<mat3x3f, N>`); a member HLSL packing cannot place there (`matCx2`, `f16`, an array stride that is not a multiple of 16) or a member that breaks the WGSL uniform rules (inside the 16-byte rounded size of a preceding struct or array member) is a `CodegenError`, never a silent mismatch.
- **Expressions.** Single-argument vector / matrix constructors are casts (`vec3f(x)` is `((float3)(x))`, evaluated once), zero-argument ones `(T)0`, struct constructors `_wgsl_ctor_<S>(...)`; `select` is `?:`, `mix` `lerp`, `fract` `frac`, `inverseSqrt` `rsqrt`, `dpdx` / `dpdy` `ddx` / `ddy`, `bitcast` `asfloat` / `asint` / `asuint`, float `%` `fmod`; WGSL integer `/` and `%` semantics (`x / 0 == x`, `INT_MIN / -1`), ties-to-even `round`, `sign` keeping the argument type, `modf` / `frexp` / `countLeadingZeros` / `extractBits` / `insertBits` / 4x8 and 2x16 norm packing are small helpers emitted only when used. `loop` / `continuing` / `break if` (the body's top-level declarations, which `continuing` may read, are hoisted under fresh names), `switch`, `for`, pointer parameters (`inout`) and `let p = &x` aliases are supported; HLSL keywords and intrinsic names are escaped as `_h_<name>`.
- **Not in Shader Model 4.0** (refused with a `CodegenError` and `line:col`): storage buffers, storage textures, atomics, `arrayLength`, multisampled and cube-array textures, `textureGather*`, `@builtin(sample_index)` / `sample_mask`, `sample` interpolation, `pack2x16float` / `unpack2x16float` / `quantizeToF16`, array constructors outside a variable or constant initializer.

Verification (`sh audit/hlsl/run.sh`, see [`audit/hlsl/README.md`](audit/hlsl/README.md)): Microsoft `d3dcompiler_47.dll` compiles all 86 entry points of the 38 modules (21 ThreeP programs incl. PBR + IBL + clearcoat + sheen + normal map + tangents + PCF shadows + skinning + instancing + sprites + depth-only and PMREM, plus every unit-test shader) with 0 errors and 0 warnings; the 24 constant-folded results of `semantic_const_fold.wgsl` (matrix products, column indexing, transpose, `mat2x3`, `*=`, scalar and `vec4i` integer division by 0 / `INT_MIN / -1`, rounding, bit builtins, packing, `modf` / `frexp`, `loop` / `continuing` / `break if` reading body declarations, `switch`, pointers, arrays) equal the values computed independently in Python; and `D3DReflect` of `uniform_layout.wgsl` gives the WGSL offset for all 18 members and the expected size for all 4 cbuffers. All 796 ThreeP programs of the generator's variant sweep (1,592 entry points) also compile with 0 errors and 0 warnings under d3dcompiler_47 and under DXC (`-T vs_6_0` / `ps_6_0 -Zpc -Ges -HV 2018 -WX`).

## Verification

Measured at release (Wave 21, Apple M5 Max (Darwin arm64), `pionc 0.1.0` self-hosted, warm `PION_CACHE_DIR`):

- **Unit & compliance tests**: `sh scripts/verify.sh packages/wgsl` (includes non-comparison depth reads and mixed-mode diagnostics).
- **4-mode Wasm32 + Native determinism** (`packages/wgsl/wasm_smoke`): `native_dbg`, `native_rel`, `wasm_dbg` and `wasm_rel` each print `7,836 B` of byte-identical stdout (`sha256: 9056089c4d1f1fd0b8e825dae951880ed544fd7d8926733dd6ea7206acf8e187`, v0.2.0, now including the HLSL output).
- **Red-team audit** (`sh packages/wgsl/audit/run_audit.sh`, `audit/` unchanged since the independent Opus audit): **exit 0, `AUDIT RESULT: PASS`**. All 4 P0 + 7 P1 + 5 P2 findings in [`audit/AUDIT_REPORT.md`](audit/AUDIT_REPORT.md) are fixed:
  - `build` / `portability`: 0 `extern "C"`, 0 `World`, 0 module-level mutable state in `src/`;
  - `selftest`: 56 cases (7 controls + 49 red-team) × 4 modes; `unit`: package 20/20, audit `control_*` 7/7 and `redteam_*` 49/49;
  - `judge`: **47/47** valid corpus shaders (naga `=24.0.0` accepts) return `Ok` and the emitted MSL compiles with `xcrun -sdk macosx metal -std=macos-metal2.4` and the emitted GLSL passes `glslangValidator` 16.6.0 (including the three bench shaders); **49/49** invalid shaders (naga rejects) are rejected with `line:col`;
  - `gpu`: **10/10** compute kernels run on the local Apple Silicon Metal GPU match the WGSL-specified result (`- -x`, `arrayLength`, `continue` → `continuing`, `vec3` / `@size` struct layout, `round` half-to-even, zero-initialised function / private / workgroup memory, plus 3 controls);
  - `dos`: **104/104** hostile inputs (26 inputs × 4 modes, up to 2 MB: nesting / chain / token / identifier bombs, including limits set to 0 or negative) end in ≤ 0.23 s with a structured error or bounded output, 0 crashes;
  - `fuzz`: **5,000 mutants × 4 modes** (seed `20261124`), 0 crash / 0 hang, byte-identical verdicts across all 4 modes. Agreement with naga (information only): both accept 62, both reject 4,741, pion accepts / naga rejects 13, pion rejects / naga accepts 184 (174 of them are mutants truncated to comments or whitespace, which naga accepts as an empty module and `wgsl` rejects with `EmptySource`; 10 are parse rejections).

## Head-to-Head Benchmark vs Rust `naga` (`=24.0.0`, `--release`)

> **Independent re-measure (2026-12-10)**: **1.15×** against `naga` (878.70 ms vs 1,007.90 ms for 2,800 compiles). The two pipelines are not equal work (naga lowers to an IR and runs its full validator), so neither this figure nor the 1.36× below is a like-for-like speedup. Method: the packages' own `bench/` programs run from `AFK-surf/pion` `scripts/bench-packages.sh` on an idle Linux x86_64 host, 9 interleaved rounds, runs scaled to at least 100 ms; see the root [`BENCHMARKS.md`](../../BENCHMARKS.md), 「独立复测」.

Run via `sh packages/wgsl/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, mandatory SHA-256 stdout match):

Workload: 200 iterations × 3 realistic shaders (PBR Render + Compute Reduction + Particle Simulation = `1,014,000 B` input, `1,400` full parse + validate + MSL/GLSL emit passes).

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | ns/op | Peak RSS | Speedup (vs `rust_naga`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_wgsl` | **121.677** | 118.496 | 125.682 | 8.33 | 86911.79 | **3.19 MiB** | **1.36x** |
| `rust_naga` | 165.073 | 154.963 | 218.984 | 6.14 | 117909.02 | 4.47 MiB | 1.00x (baseline) |

Both sides print the same `74 B` stdout (`sha256: 6e66de24898b48469f8f2344442668fc1e35ede7ba40009fe3d884c55b0d03f1`). The bench section of `audit/run_audit.sh`, run on the same machine minutes earlier, measured 119.795 ms vs 160.174 ms (**1.34x**, 3.19 vs 4.47 MiB). The pre-fix headline (`93.374 ms`, `1.88x`) no longer applies: the red-team fixes added name resolution, typing and control-flow checks to the validator and made the emitted MSL / GLSL compile.

**What the two pipelines do (red-team P2-5).** The numbers compare different amounts of work and should be read that way:

- `pion_wgsl` lexes and parses to an AST, runs its static validator (name resolution, type checking, attribute / layout / entry-point and control-flow rules that the judge and red-team gates exercise) and emits MSL and GLSL directly from the AST.
- `rust_naga` parses and lowers to naga IR (name resolution, full type inference) and runs `naga::valid::Validator` with `ValidationFlags::all()` (including uniformity and control-flow analysis) before the MSL and GLSL backends.
- Stage split on the same corpus (200 × 3 shaders, one pass each, `run_audit.sh bench`): `pion_wgsl` parse 26 ms, parse + validate 41 ms; `naga` parse (includes lowering) 45.6 ms, parse + validate 49.7 ms. Most of the end-to-end gap is therefore parsing and emission, not validation.
- The bench stdout is six counters (entries, bindings, workgroup size sum, MSL / GLSL ok counts), so the SHA-256 gate proves both sides processed the same corpus, not that the generated code is equal; and `glsl_ok` only checks the `#version ` prefix. Whether that code actually compiles is checked separately by the audit `judge` gate (Metal + glslang accept `wgsl`'s output for all three bench shaders).
