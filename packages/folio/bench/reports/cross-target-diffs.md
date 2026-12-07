# Cross-Target Diff Quantification & Divergence Audit (`native-x86_64` vs `wasm32-simd128`)

Golden comparison across the 201 manifest lines (56 documents / 66 rendered pages + 1 password-protected document error line x 3 sizes) produces **0/201** differences within each target (`native -Oz` == `native -O3`; `ci-pdf-worker.wasm` == local `wasm-opt -Oz`), and **57/201** differences between `native-x86_64` (AMD Ryzen 7 PRO 8845HS AVX2+FMA) and `wasm32-simd128` (Node v24.22.1, `+simd128`):
- Original batch (156 lines): **28/156** differ (`4` at 256 px, `11` at 1024 px, `13` at 4096 px).
- Pure-vector expansion (`vector` expanded 3 -> 18 pages): **29/45** additional lines differ (`7` at 256 px, `10` at 1024 px, `12` at 4096 px).
- Combined: **57/201** differ (`11` at 256 px, `21` at 1024 px, `25` at 4096 px; dimensions never differ).

Full per-page measurements and FNV-1a stage probe snapshots are recorded in [`diff-stages-57.tsv`](./diff-stages-57.tsv).

## 1. First Diverging Pipeline Stage (All 57 Differing Pages, 0 Probe Perturbation)

| First Diverging Stage | Count | Buckets | Mechanism | Max Channel Diff |
|---|---:|---|---|---:|
| `image_input` | 13 / 57 | `image-dct` (6), `long-document` (5), `image-jpx` (2) | Decoded/color-converted/scaled `ImageSource::Pixmap` diverges before `vello_cpu` (`moxcms` FMA, `pic-scale` AVX2/FMA) | 1 (7 rows), 2 (`image_cmyk_icc_jpg` x3), 3 (`pdfjs_cmykjpeg` @ 1024, 4096) |
| `outline` | 0 / 57 | — | All input `PathEl` iterators, transforms, and fill/stroke rules match identically | — |
| `line` | 38 / 57 | `vector` (29), `gradient-pattern` (3), `encrypted` (2), `text-type3` (2), `text-type1` (1), `page-geometry` (1) | `vello_common::flatten_simd` `mul_add` (AVX2 hardware FMA vs Wasm32 `a*b+c`) shifts flattened line coords by ~1 ULP | 1 (37 rows), 2 (`integration_coat_of_arms` @ 4096: 564/13,869,056 px = 0.0041%, mean 1.009) |
| `strip_alpha` | 6 / 57 | `vector` (4: `clip_path_evenodd` x3, `xobject_1` @ 4096), `cjk-vertical-rtl` (2: `font_vertical` @ 1024, 4096) | Lines match 100%; `vello_common::strip::render` `mul_add` shifts strip coverage by ±1 alpha LSB (4–85 px) | 1 (all 6 rows) |
| `rgba_fine_blend` | 0 / 57 | — | No page passes all 5 upstream probes cleanly and diverges only in fine compositing | — |

### Raw RGBA Diff Magnitudes

- **Max channel delta across all 57 differing pages**: `1` (50 rows), `2` (5 rows), `3` (2 rows: `pdfjs_cmykjpeg` at 1024 px with 15 ch >= 3, and 4096 px with 205 ch >= 3; max 3).
- **Geometry/vector/text buckets** (`38` `line` + `6` `strip_alpha` = `44` rows): tiny edge anti-aliasing shifts affecting `0.00003%`–`0.0244%` of pixels (1–564 pixels per frame; `mean_abs_ch_nonzero` = `1.000`–`1.009`).
- **Color-managed / downscaled image buckets** (`13` `image_input` rows):
  - `image_cmyk_icc_jpg`: ~`49.4%`–`49.5%` of pixels (`max_ch_diff=2`, `mean=1.015–1.019`) from `moxcms` LUT + `pxfm` FMA.
  - `pdfjs_cmykjpeg`: `3.25%`–`5.05%` of pixels (`max_ch_diff=2–3`, `mean=1.001–1.035`).
  - `pdfjs_freeculture`: `0.22%`–`0.53%` of pixels (`max_ch_diff=1`, `mean=1.000`).
  - `corpus_0004641`, `stream_jpx_5`: `<= 0.00075%` (`4–97` px, `max_ch_diff=1`).

---

## 2. Source Audit of Remaining Semantic Divergence Points (for W1-Core / W1-Vector)

Besides the primary `mul_add` divergence (`fearless_simd` single-rounding FMA on AVX2/NEON vs two-rounding `a*b+c` on `wasm32 +simd128` and SSE), inspecting `vello_common 0.3.0`, `vello_cpu 0.3.0`, `fearless_simd 0.7.0`, `kurbo 0.13.1`, `moxcms 0.8.1`, and `pic-scale 0.7.14` surfaces the following non-FMA cross-target traps:

| Surface / Function | Location | `wasm32 +simd128` | `x86_64` (SSE2 / AVX2 / AVX-512) | `aarch64` NEON / `fallback` | W1 Actionable Rule |
|---|---|---|---|---|---|
| **`mul_add` (FMA vs unfused)** | `vello_common/src/{flatten_simd.rs,strip.rs}`, `vello_cpu/src/fine/**`, `moxcms/src/mlaf.rs`, `pic-scale/src/factory/` | Always `a * b + c` (2 roundings; 0 `relaxed-simd` instructions) | AVX2+FMA: single-rounding `vfmadd`; SSE2: `a * b + c`; runtime-dispatched via CPUID | NEON: single-rounding `vfma`; `fallback`: `a * b + c` | Target-locked oracle goldens are valid; in Folio (`f64`/`f32`), explicitly pick FMA vs `a * b + c` per primitive if cross-target exact equality is desired |
| **`f32_to_u8`** | `vello_common-0.3.0/src/util.rs:24-49` -> `val.to_int::<u32x16<S>>().to_bytes()` | `u32x4_trunc_sat_f32x4`: `< 0` and `NaN` saturate to `0`; `>= 2^32` saturates to `0xFFFFFFFF` (low byte `255`) | AVX2 (`avx2.rs:549-565`): signed `_mm256_cvttps_epi32` -> negative floats `<= -1.0` yield signed `-1` (low byte **`255`**, not `0`!); `NaN` -> `0x80000000` (low byte `0`). AVX-512 (`avx512.rs:5451-5459`): `<0`/`NaN` -> `0x80000000`/`0xFFFFFFFF`. SSE2/4.2: saturating `as u32` (`0`) | NEON: `FCVTZU` saturates `<0`/`NaN` -> `0`; `fallback`: saturating `as u32` -> `0` | **Never rely on un-clamped `to_int().to_bytes()`!** Always clamp `[0.0, 255.0]` (and canonicalize NaN) before float->`u8` conversion |
| **Float -> int (`to_int` vs `to_int_precise`)** | `vello_cpu/src/fine/lowp/gradient.rs:49`, `vello_cpu/src/fine/common/gradient/mod.rs:84`, `vello_cpu/src/fine/common/image.rs:407`, `vello_common/src/util.rs:26` | Uses `u32x4_trunc_sat_f32x4` everywhere | `to_int` skips saturation clamping on AVX2/AVX-512 (unlike `to_int_precise`); scalar `as u32` in `tile.rs`/`lowp/mod.rs` saturates | Saturates `<0`/`NaN` -> `0` via `FCVTZU` / Rust `as` | Always saturate/clamp indices and colors explicitly before integer truncation or indexing |
| **`max_precise` / `min_precise` (`max_if_first_nan_take_second`)** | `vello_common-0.3.0/src/strip.rs:667-696`, `fearless_simd-0.7.0/src/generated/wasm.rs:187-191` | Non-x86 path calls `self.max_precise(rhs)`: `f32x4_pmax(b, a)` + `bitselect`; if `a` is `NaN` returns `b`; if `b` is `NaN` returns `a`; `(-0, +0)` -> `+0`, `(+0, -0)` -> `-0` | x86 path calls `self.max(rhs)` (`_mm_max_ps(a, b)`): always returns `b` when `a` is `NaN` or both are `±0` | Non-x86 NEON uses `max_precise`; `fallback` uses `max_precise` | Preserve exact `a.is_nan() ? b : ...` semantics explicitly when clipping strip bounds (`y_edge >= 0` vs `NaN` propagation) |
| **Plain `min` / `max` NaN & `-0.0`** | `vello_common-0.3.0/src/strip.rs:466,482` (`mulled.min(255.0)`), `vello_cpu/src/fine/common/image.rs:432` | Non-relaxed `f32x4_min`/`f32x4_max`: **propagates NaN**, strictly orders `-0.0 < +0.0` (matches IEEE 754-2008 `minimum`/`maximum`) | `_mm_min_ps` / `_mm_max_ps`: **returns second operand** on any NaN or `±0` (so `NaN.min(255.0)` yields **`255.0`** on x86 vs **`NaN` -> `0`** on Wasm!) | NEON `vminq`/`vmaxq`: propagates NaN; `fallback` (`f32::min`/`max`): `minNum`/`maxNum` (returns non-NaN operand) | Guard against NaN before clamping coverage/alphas (`clamp` cannot cure differing NaN behavior if NaN reaches x86 `_mm_min_ps`) |
| **`kurbo 0.13.1` std math** | `kurbo` built with `std` (not `libm`) in `Cargo.lock` | `std::f64::mul_add` calls software IEEE FMA; `sqrt`/`cbrt`/`sin_cos`/`atan2`/`powf` use `std`/musl | Uses libm / hardware `vfmadd`/`sqrtsd` | Uses system `libm` / `fmadd` | Implement `Double` / transcendentals deterministically in Pion (`Double::from_bits`) per `AGENTS.md` §1.7 |
