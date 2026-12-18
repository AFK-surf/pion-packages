# `glsl` (`v0.1.0`)

Pure Pion implementation of a **GLSL ES 1.00 (WebGL 1.0)** and **GLSL ES 3.00 (WebGL 2.0)** lexer, validator, reflector, and **OpenGL 4.10 Core** translator, with zero `extern "C"` and no `World` requirement.

Designed for real-world WebGL shaders (Three.js, Shadertoy, Framer, Figma, Spline) targeting macOS OpenGL 4.1 Core Profile and Linux OpenGL/Mesa.

It also ships a full program compiler, `compile_program`, that turns a GLSL ES 1.00 / 3.00 vertex + fragment pair into **GLSL ES 3.00** (`#version 300 es`, every non-sampler uniform packed into one `layout(std140)` block) and **Metal MSL 2.x**, plus a byte-exact std140 reflection table shared by both targets (see [Program compiler](#program-compiler-compile_program)).

## Features

- **Version-Aware Lexer & Safe Preprocessor**:
  - Handles `//` and `/* ... */` comment stripping, ES 3.00 physical `\` line-continuation splicing (across numbers, operators, and identifiers) while preserving ES 1.00 `//` comment-end semantics, and rejects null bytes and non-ASCII characters (including UTF-8 BOM) outside comments.
  - Validates `#version` placement (must be the first non-whitespace/non-comment token; defaults to `Es100` when absent; supports `#version 100` and `#version 300 es`; rejects unsupported versions).
  - Parses and records `#extension <name> : enable|require|warn|disable` directives, stripping ES/WebGL-only extensions (`GL_OES_*`, `GL_EXT_*`, `GL_WEBGL_*`, `GL_ANGLE_*`, `GL_NV_shadow_samplers_*`) in GLSL 410 Core output.
  - Preserves conditional compilation structure (`#define` / `#undef` / `#ifdef` / `#ifndef` / `#if` / `#elif` / `#else` / `#endif`), tracks per-branch bracket balance across `#if`/`#else`/`#elif`/`#endif`, uses O(1) `Map` macro tables, and supports Three.js WebGL2 compatibility preludes (`#define attribute in`, `#define varying out|in`, `#define gl_FragColor pc_fragColor`, `#define texture2D texture`).
  - Emits `#line <n>` directives so OpenGL 4.10 Core driver diagnostics map back to the original ES source lines.
- **GLSL ES 1.00 → OpenGL 4.10 Core Translation**:
  - Emits `#version 410 core`.
  - Strips `precision lowp|mediump|highp <type>;` statements and `lowp`/`mediump`/`highp` qualifiers across declarations, parameters, locals, structs, and `#define` bodies.
  - Flat token-level ES 1.00 rewrite pass (decoupled from declaration parsing so macro-qualified function signatures and macro-generated functions are always rewritten):
    - Rewrites top-level & macro-body `attribute` → `in` and `varying` → `out|in` by stage.
    - Detects `gl_FragColor` and `gl_FragData` in both code and `#define` bodies, injecting `out vec4 _fv_gl_FragColor;` and/or `out vec4 _fv_gl_FragData[N];` (`N = 8` for dynamic/expression/out-of-range indices, `max_idx + 1` for small literals), without touching struct member accesses (`.gl_FragColor`, `.texture2D`).
    - Rewrites all ES 1.00 built-in texture & depth symbols: `texture2D`/`textureCube`/`texture3D`/`shadow2D`/`shadow2DEXT` → `texture`, `texture2DProj`/`texture3DProj`/`shadow2DProj`/`shadow2DProjEXT` → `textureProj`, `texture2DLod`/`texture2DLodEXT`/`textureCubeLod`/`textureCubeLodEXT`/`texture3DLod` → `textureLod`, `texture2DGradEXT`/`textureCubeGradEXT` → `textureGrad`, `texture2DProjLod`/`texture2DProjLodEXT`/`texture3DProjLod` → `textureProjLod`, `texture2DProjGradEXT` → `textureProjGrad`, `gl_FragDepthEXT` → `gl_FragDepth`.
    - Safely renames ES 1.00 identifiers that are GLSL 4.10 keywords/reserved words (`sample`, `smooth`, `layout`, `uint`, `case`, `precise`, `common`, `partition`, `active`, `filter`, etc.), user identifiers shadowing rewritten 4.10 builtins (`texture`, `textureLod`, `textureProj`, `textureGrad`, `textureProjLod`, `textureProjGrad`), and user `_fv_*` identifiers to `_fv_u_<orig>` consistently across stages.
- **GLSL ES 3.00 (`#version 300 es`) → OpenGL 4.10 Core Translation**:
  - Upgrades `#version 300 es` → `#version 410 core` and strips precision statements/qualifiers.
  - Preserves `layout(location = N) in/out`, `layout(std140) uniform Block { ... }`, `flat`/`smooth`/`centroid`/`invariant`, `uint` literals, `texelFetch`, `textureLod`, `sampler2DArray`, `sampler3D`, `isampler2D`, `usampler2D`, etc.
  - Rejects removed ES 1.00 built-ins (`gl_FragColor`, `gl_FragData`, `texture2D`, etc.) unless redefined via `#define`.
  - Automatically injects pure GLSL 4.10 Core polyfills when `packHalf2x16`, `unpackHalf2x16`, `packSnorm2x16`, or `unpackSnorm2x16` are referenced (macOS OpenGL 4.1 Core lacks `GL_ARB_shading_language_packing`).
  - Safely renames GLSL 4.10-only keywords (`precise`, `sample`, `noperspective`, `patch`, `subroutine`, etc.) and user `_fv_*` identifiers to `_fv_u_<orig>`.
- **Stage, Overflow & DoS Safety (`ParseLimits`)**:
  - Overflow-safe `Int64` integer parsing for array sizes, `layout(location = N)`, and `gl_FragData` indices (returns `-1` instead of wrapping 32-bit `Int`).
  - Rejects unconditional stage mismatches while permitting `#ifdef VERTEX ... #else ... #endif` single-source uber shaders.
  - Enforces `max_source_bytes` (default 4 MiB), `max_tokens` (500,000), `max_nesting_depth` (128), `max_preprocessor_depth` (64), and `max_defines` (4,096). Values `<= 0` mean unlimited.
- **Known Reflection Limitations (Non-Preprocessing Frontend)**:
  - Because conditional `#if`/`#ifdef` blocks are preserved verbatim for the downstream GLSL 4.10 Core preprocessor, static reflection visits both arms of `#ifdef A uniform vec3 c; #else uniform vec4 c; #endif` and reports macro-typed declarations (`uniform TYPE x;`) using the unexpanded macro token (`"TYPE"`).

## Program compiler (`compile_program`)

`compile_program` runs a real front end (full macro-expanding preprocessor, recursive-descent parser and type checker over a typed IR) and two back ends. Both stages share one uniform block, one sampler slot table and one attribute table.

- **Preprocessor**: object- and function-like `#define` (with `CompileOptions.defines`), `#undef`, `#if` / `#ifdef` / `#ifndef` / `#elif` / `#else` / `#endif` with full integer expressions and `defined X` / `defined(X)` (`#if defined(A) || defined(B)`, `#if defined(A) && !defined(B)`, `#elif defined B`), `#version`, `#extension`, `#pragma`, `#line`, `#error`; `precision` statements and qualifiers are absorbed (the output declares `highp` defaults).
- **Language**: `void bool int uint float vecN ivecN uvecN bvecN matN matCxR sampler2D samplerCube`, fixed-size arrays, structs, `attribute` / `varying` / `in` / `out` / `uniform` / `const` / mutable globals, ES 3.00 uniform blocks (named or anonymous, flattened into the shared block), user functions with `in` / `out` / `inout` parameters, overloading and prototypes (recursion is rejected), `sampler2D` / `samplerCube` function parameters, all control flow (`if`, `for`, `while`, `do`, `switch`, `break`, `continue`, `return`, `discard`), `?:`, compound assignment, `++` / `--`, constructors (scalar splat, concatenation, truncation, `mat3(mat4)`, `mat4(mat3)`, diagonal matrices), swizzle reads and writes, literals such as `.8`, `1.`, `1e-3`, `0x1F`, `3u`.
- **GLSL ES 3.00 output**: `attribute` → `layout(location = N) in`, `varying` → `out` / `in` (integer varyings `flat`), `gl_FragColor` → `layout(location = 0) out vec4 _pion_frag_color`, `gl_FragData[i]` → `_pion_frag_data[N]`, ES 1.00 / EXT texture functions → `texture` / `textureLod` / `textureProj*` / `textureGrad`, `layout(std140) uniform Uniforms { ... } _pion_u;` with every member `highp`. ES 3.00 has no `layout(binding)`: bind the block by name (`glUniformBlockBinding(prog, glGetUniformBlockIndex(prog, "Uniforms"), uniform_binding)`) and samplers with `glUniform1i(location(gl_name), slot)`.
- **Metal MSL 2.x output**: `struct _pion_Uniforms` laid out at exactly the std140 offsets (`packed_float3`, explicit `char` padding, scalar / `vec2` array elements widened to 16-byte vectors, `mat2` columns stored as `float4`, std140 twin structs with loader functions) bound at `[[buffer(uniform_binding)]]`; `_pion_VertexIn` with `[[attribute(N)]]` (a `mat4` attribute is four consecutive `float4` attributes reassembled into `float4x4`); `[[position]]`, `[[point_size]]`, `[[front_facing]]`, `[[point_coord]]`, `[[color(N)]]`, `[[depth(any)]]`; each sampler becomes `texture2d<float> t [[texture(i)]]` + `sampler t_s [[sampler(i)]]` and `t.sample(t_s, uv)` (vertex-stage fetches use `metal::level(0)`, three-argument `texture2D` uses `metal::bias`). Globals, stage variables and resources are threaded into user functions as parameters (`thread T&`, `constant _pion_Uniforms&`, texture + sampler pairs), so Metal never sees a writable program-scope variable; constant-expression `const` globals become program-scope `constant`.
- **Exact builtin semantics in Metal**: `mod(x, y)` → `x - y * floor(x / y)` (never `fmod`), `atan(y, x)` → `atan2`, `inversesqrt` → `rsqrt`, `dFdx` / `dFdy` → `dfdx` / `dfdy`, `mix` / `clamp` / `min` / `max` / `step` / `smoothstep` with scalar arguments widened to the vector type, `mix(x, y, bvec)` → `select`, vector `==` / `!=` → `all` / `any`, `lessThan` & co. → component-wise comparisons, `inverse` / `outerProduct` / `matrixCompMult` / matrix casts via generated helpers, bit casts via `as_type`, `pack/unpack*2x16`.
- **Identifier safety**: identifiers reserved in either target (`half`, `texture`, `sampler`, `device`, `constant`, `thread`, `metal`, `vertex`, `fragment`, `kernel`, `float2`, `saturate`, `input`, `output`, `near`, `far`, ...) or using the generator's `_pion` prefix or `__` are renamed `_u_<name>` identically in both outputs; reflection keeps the original names.
- **Active samplers**: like WebGL2 `getActiveUniform`, only samplers statically used by code reachable from either stage's `main` (along overload-resolved calls; a parameter shadowing a global sampler is not a use) are active: `samplers` lists them densely from slot `0` in declaration order (vertex stage first), the 31-sampler limit counts them alone, and `dynamic_v_flip` adds `_pion_v_flip_mask` only when one of them is 2D. Unused samplers and functions `main` never reaches are left out of both outputs. Every declared uniform and sampler is still type-checked across stages; non-sampler uniforms are never pruned, so the std140 block layout does not depend on use.
- **Options**: `defines`, `attribute_locations` (fixed table; then explicit `layout(location)`, then first fit), `uniform_binding`, `msl_remap_clip_z` (default `true`: Metal clip-space z mapped from `[-1, 1]` to `[0, 1]`), `preserve_point_coord_top_left`, `webgl_frag_coord` (WebGL bottom-left semantics for `gl_FragCoord` and `dFdy` on both targets: Metal always negates `dfdy` and, when `gl_FragCoord` is read, rewrites its y as `_pion_viewport_h - y` from an appended `float _pion_viewport_h`; GLES output stays untouched unless `gles_top_left_origin` says the host renders with a negated `gl_Position.y`, in which case it negates `dFdy` and flips `gl_FragCoord.y` the same way; the block layout is identical either way) and `dynamic_v_flip` (appends `int _pion_v_flip_mask`; bit `i` flips `v` for sampler slot `i` at every 2D sample, including through `sampler2D` parameters, which gain a `bool <name>_flip` companion). Compiler-added members are reflected with `internal: true`, so a user uniform spelled `_pion_viewport_h` (emitted as `_u_pion_viewport_h`) never shadows them.
- **Bounded work**: binary, comma and postfix chains count against `max_nesting_depth`; the uniform block is capped at 64 MiB and 4,096 reflection entries (checked in 64-bit arithmetic, structs laid out once each), and fixed attribute locations are range-checked before any addition. Metal loads whose storage path may carry side effects (`m[i++]` on a `mat2` array, whole-array loads, `textureSize(t, i++)`) go through helpers so the path is evaluated exactly once; `_pion_VertexIn` fields are named by location (`_pion_a<N>`) and matrix varying columns `_pion_c<i>_<name>`, outside the user namespace.
- **Not supported** (reported as errors): sampler arrays, array / struct varyings and fragment-output arrays in Metal, `==` on matrices / structs / arrays in Metal, swizzled `out` arguments in Metal, `sampler3D`, shadow and integer samplers.

```pion
let p = compile_program(vertex_src, fragment_src)?
// p.vertex_glsl / p.fragment_glsl : GLSL ES 3.00
// p.vertex_msl / p.fragment_msl   : Metal (entry points `vertex_main` / `fragment_main`)
for u in p.uniforms {
  // write u.ty at byte u.offset (arrays: u.array_size elements, u.array_stride apart;
  // matrices: columns u.matrix_stride apart) into a p.uniform_block_size-byte buffer
}
```

## Public API

```pion
pub enum ShaderStage {
  Vertex
  Fragment
}

pub enum GlslVersion {
  Es100
  Es300
}

pub val struct ParseLimits {
  pub max_source_bytes : Int
  pub max_tokens : Int
  pub max_nesting_depth : Int
  pub max_preprocessor_depth : Int
  pub max_defines : Int
}

pub struct VarInfo {
  pub name : String
  pub glsl_type : String
  pub array_size : Int
  pub location : Int
  pub precision : String
}

pub struct Reflection {
  pub version : GlslVersion
  pub stage : ShaderStage
  pub attributes : Array[VarInfo]
  pub uniforms : Array[VarInfo]
  pub varyings : Array[VarInfo]
  pub outputs : Array[VarInfo]
  pub extensions : Array[String]
  pub uses_frag_color : Bool
  pub uses_frag_data : Bool
  pub max_frag_data_index : Int
}

pub struct TranslatedShader {
  pub glsl410 : String
  pub reflection : Reflection
}

pub enum GlslError {
  EmptySource
  LimitExceeded(String)
  LexError(Int, String)
  PreprocessorError(Int, String)
  ParseError(Int, String)
  UnsupportedVersion(String)
  StageMismatch(String)
}

pub fn parse_and_reflect(source : String, stage : ShaderStage) -> Result[Reflection, GlslError]
pub fn parse_and_reflect_with_limits(source : String, stage : ShaderStage, limits : ParseLimits) -> Result[Reflection, GlslError]
pub fn translate_to_glsl410(source : String, stage : ShaderStage) -> Result[TranslatedShader, GlslError]
pub fn translate_to_glsl410_with_limits(source : String, stage : ShaderStage, limits : ParseLimits) -> Result[TranslatedShader, GlslError]
pub fn glsl_error_message(e : GlslError) -> String

pub enum SamplerKind {
  Sampler2D
  SamplerCube
}

pub struct UniformField {
  pub name : String          // `u`, `s.field`, `arr[1].field`
  pub ty : String            // element type for arrays
  pub array_size : Int       // 0 for non-arrays
  pub offset : Int           // std140 byte offset in the block
  pub size : Int             // bytes occupied (arrays: array_size * array_stride)
  pub array_stride : Int
  pub matrix_stride : Int
  pub internal : Bool        // compiler-added (`_pion_viewport_h`, `_pion_v_flip_mask`)
}

pub struct SamplerBinding {
  pub name : String
  pub gl_name : String       // identifier in the emitted GLSL / MSL
  pub slot : Int             // GL texture unit, Metal [[texture(slot)]] / [[sampler(slot)]]
  pub kind : SamplerKind
}

pub struct AttributeBinding {
  pub name : String
  pub ty : String
  pub location : Int         // first GL location / Metal [[attribute(N)]]
  pub slot_count : Int       // 4 for mat4
}

pub struct CompileOptions {
  pub limits : ParseLimits
  pub defines : Array[(String, String)]
  pub attribute_locations : Array[(String, Int)]
  pub uniform_binding : Int
  pub preserve_point_coord_top_left : Bool
  pub msl_remap_clip_z : Bool
  pub webgl_frag_coord : Bool
  pub gles_top_left_origin : Bool
  pub dynamic_v_flip : Bool
}

pub struct CompiledProgram {
  pub vertex_glsl : String
  pub fragment_glsl : String
  pub vertex_msl : String
  pub fragment_msl : String
  pub uniform_block_size : Int
  pub uniform_binding : Int
  pub uniforms : Array[UniformField]
  pub samplers : Array[SamplerBinding]
  pub attributes : Array[AttributeBinding]
  pub uses_point_size : Bool
  pub uses_point_coord : Bool
  pub uses_front_facing : Bool
  pub uses_frag_coord : Bool
}

pub fn CompileOptions::default() -> CompileOptions
pub fn compile_program(vertex_source : String, fragment_source : String) -> Result[CompiledProgram, GlslError]
pub fn compile_program_with_options(vertex_source : String, fragment_source : String, opts : CompileOptions) -> Result[CompiledProgram, GlslError]
```

## Verification

```sh
sh scripts/verify.sh packages/glsl
sh packages/glsl/audit/run_audit.sh all
```

### 4-Mode `wasm_smoke` Verification

All four build/run modes (`native debug`, `native --release`, `wasm32 debug`, `wasm32 --release`) exit `0` with identical stdout SHA-256 (`503f7f514b70bcfb1b2a297b96bacb472d740711f2a8693cdffcb971ceeb4e0a`):

```sh
pionc run packages/glsl/wasm_smoke
pionc run --release packages/glsl/wasm_smoke
pionc run --target wasm32 packages/glsl/wasm_smoke
pionc run --target wasm32 --release packages/glsl/wasm_smoke
```

### `compile_program` on real GLES 3 and Metal compilers

The 21 shader pairs in `program_corpus_test.pion` (PBR with struct-array lights, instancing with `mat4` attributes, point sprites, separable blur with `sampler2D` parameters, glass refraction with derivatives, vertex texture fetch, Shadertoy-style noise, keyword collisions, MRT in ES 1.00 and 3.00, skinning, a std140 stress block, matrix helpers, bit casts, dynamic v-flip, LOD / grad / fetch, `EXT_shader_texture_lod`, top-left GLES origin, side-effecting uniform indices, generated-name collisions):

- **GLSL ES 3.00**: 21 / 21 programs compile and link with `glCompileShader` + `glLinkProgram` on Mesa 25.0.7 (llvmpipe, OpenGL ES 3.2 context). For every program, each block member's `GL_UNIFORM_OFFSET`, `GL_UNIFORM_ARRAY_STRIDE`, `GL_UNIFORM_MATRIX_STRIDE` and `GL_UNIFORM_BLOCK_DATA_SIZE` equals `CompiledProgram.uniforms` / `uniform_block_size`.
- **Metal**: 42 / 42 vertex and fragment functions compile with `xcrun metal -std=macos-metal2.1` and `-std=metal3.0`, each with `static_assert(__builtin_offsetof(...))` on every `_pion_Uniforms` / std140 twin member and `sizeof(_pion_Uniforms) == uniform_block_size` (a deliberately wrong assertion fails, as a control).

### Real macOS OpenGL 4.1 Core Compilation & Linkage Verification

- **Red-team OpenGL 4.1 Core ground-truth judge (`sh packages/glsl/audit/run_audit.sh judge`)**: **75 / 75 PASS** (74/74 valid WebGL1/WebGL2 shader pairs compile & link on `4.1 Metal - 91.7 | GLSL: 4.10`, plus 1/1 invalid UTF-8 BOM control rejected).
- **Benchmark corpus (`packages/glsl/bench/verify_gl41.c`)**: **5 / 5 PASS** on `4.1 Metal - 91.7 | GLSL: 4.10`, with deterministic GLSL 410 Core output SHA-256:
  - `threejs_pbr_es100.vert` → `3b364e64dd417387...` (`glCompileShader` PASS)
  - `threejs_pbr_es100.frag` → `c7665e0292231374...` (`glCompileShader` PASS)
  - `shadertoy_es300.vert` → `4919d75f41c7810c...` (`glCompileShader` PASS)
  - `shadertoy_es300.frag` → `352746bb46231aa2...` (`glCompileShader` PASS)
  - `postprocess_2d_es100.frag` → `759174813b31928f...` (`glCompileShader` PASS)

## Head-to-Head Parse + Reflect Benchmarks (`Darwin arm64`, `warmup=1`, `rounds=5`)

Run via `sh packages/glsl/bench/run_bench.sh` against Rust **`glsl 7.0.0` (`--release`, LTO)** on real Three.js PBR (ES 1.00), WebGL2 Shadertoy raymarching (ES 3.00), and 2D post-process (ES 1.00) fragment shaders. Both implementations emit canonical reflection summaries (stage, version, attributes, uniforms, varyings, outputs, samplers, extensions, `gl_FragColor`/`gl_FragData`) verified **100% byte-for-byte identical via SHA-256**.

> **Scope & methodology**: This benchmark compares **parse + reflect** throughput (plus Pion's ES→410 token translation, validated separately via `glCompileShader`). Rust `glsl 7.0.0` constructs a full recursive-descent expression AST via `nom` and pretty-prints the original ES dialect without performing ES→410 translation; `packages/glsl` uses a single-pass lexer + top-level declaration parser + flat token-level GLSL 410 Core translator (and additionally supports `#ifdef`/`#if` inside function bodies, which `glsl 7.0.0` does not).

| Workload | `pion` Median (Throughput) | `rust_glsl` Median (Throughput) | `pion` Peak RSS | `rust_glsl` Peak RSS | `pion` vs `rust_glsl` | Reflection SHA-256 (identical) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Three.js PBR ES 1.00 Frag (`4.77 KB × 500`) | 63.358 ms (37.61 MB/s) | 1505.716 ms (1.58 MB/s) | 2.25 MiB | 2.75 MiB | **23.77x** | `a1a0175c13201ce9...` |
| WebGL2 Shadertoy ES 3.00 Frag (`2.88 KB × 500`) | 38.506 ms (37.33 MB/s) | 1502.805 ms (0.96 MB/s) | 2.12 MiB | 2.67 MiB | **39.03x** | `f848fbeb2be7e14d...` |
| 2D Post-Process ES 1.00 Frag (`1.44 KB × 500`) | 35.911 ms (20.08 MB/s) | 910.515 ms (0.79 MB/s) | 2.05 MiB | 2.56 MiB | **25.35x** | `6afda6cb4886d4b6...` |
