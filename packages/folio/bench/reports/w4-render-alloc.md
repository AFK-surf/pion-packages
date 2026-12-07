# Folio W4 #2: render pipeline without per-pixel heap allocation

- **Base**: `AFK-surf/pion-packages` `main` @ `4f449c8627c041b30cf8a576857db244821144e2` (`#75` + `#76`), toolchain `AFK-surf/pion` @ `f6e58b89b9b37f135fb1562fc6134193d285dbaa` (the CI `PION_REV`).
- **Host**: `ryzen-8845hs` (AMD Ryzen 7 PRO 8845HS, Linux x86_64, Node `v24.22.1`), shared: load average 13–30 on 16 threads during the runs, every sample pinned to one core (`taskset -c 7`). Timings are medians of 3 interleaved rounds × 4 renders (iteration 0 is the cold render, the steady value is the median of iterations 1–3), engines rotated every round; treat differences under ~20 % as noise on this host.
- **Rust oracle** (built with `rust-oracle/build.sh`, Rust 1.95.0, binaryen `version_125`): `pdf-worker.wasm` SHA-256 `7861f0678305764bb672b3f4488540de33241f7ceaedb4af6604af63f65e4404`, `folio-rust-oracle-o3` SHA-256 `da1b47328f113ef12a417217aa5a2912fd67d3a3e123cfb65fb664089f86c979`.
- **Folio workers**: base `pdf-worker.wasm` `1,996,559 B` → new `2,002,093 B` (`+5,534 B`, `+0.28 %`).
- **Managed / backing**: `--profile=cpu,alloc` (`PION_PROF_SAMPLE_RATE=16`), 3 renders, divided by 3. **Wasm pages**: `memory.buffer.byteLength / 65536` after the last render (`run_wasm.mjs`).
- **Pixels**: every new run's page line (size and RGBA SHA-256) equals the Rust Wasm worker's and the base's; Native equals Wasm32.

| Case (1024 px) | Managed MB/render base → new | Backing MB/render base → new | Wasm pages Rust / base / new | Wasm steady ms Rust / base / new (new ÷ Rust) | Native steady ms Rust `-O3` / base / new (new ÷ Rust) | RGBA (new: = Rust Wasm, Native = Wasm, = base) |
|---|---:|---:|---:|---:|---:|---|
| `fireworks` p0 | 7,707.72 → 30.27 | 805.36 → 44.66 | 304 / 1,167 / **301** | 294.79 / 6,209.26 / 246.36 (**0.84×**) | 125.92 / 4,567.22 / 233.93 (1.86×) | yes, yes, yes |
| `pdftc_900k_0907` p0 | 2,349.27 → 28.02 | 716.99 → 130.88 | 238 / 501 / 501 | 142.52 / 2,708.12 / 724.24 (5.08×) | 54.07 / 1,458.39 / 496.95 (9.19×) | yes, yes, yes |
| `image_jbig2_2` p0 | 590.76 → 0.49 | 43.43 → 20.26 | 184 / 651 / 313 | 72.71 / 1,095.05 / 544.87 (7.49×) | 21.98 / 700.26 / 493.14 (22.44×) | yes, yes, yes |
| `image_jbig2_crash` p0 | 358.44 → 1.36 | 31.97 → 17.93 | 179 / 467 / 254 | 71.66 / 330.52 / 155.11 (2.16×) | 10.18 / 196.63 / 109.79 (10.79×) | yes, yes, yes |
| `pdfjs_cmykjpeg` p0 | 11.27 → 4.19 | 7.05 → 5.72 | 184 / 156 / 155 | 15.86 / 81.76 / 77.17 (4.86×) | 4.72 / 27.08 / 45.20 (9.57×) | yes, yes, yes |
| `font_type3_filled_glyphs` p0 | 41.31 → 6.42 | 7.94 → 4.32 | 84 / 58 / 58 | 98.66 / 228.71 / 63.04 (**0.64×**) | 16.33 / 127.44 / 25.14 (1.54×) | yes, yes, yes |
| `corpus_0004641` p43 | 172.82 → 4.37 | 115.62 → 109.26 | 590 / 658 / 689 | 150.92 / 754.56 / 494.80 (3.28×) | 52.15 / 457.31 / 226.75 (4.35×) | yes, yes, yes |
| `font_type1_10` p0 | 21.61 → 16.93 | 11.38 → 10.05 | 193 / 178 / 178 | 27.97 / 96.75 / 91.51 (3.27×) | 9.74 / 44.03 / 55.24 (5.67×) | yes, yes, yes |
| `pattern_shading_type1_transform` p0 | not profiled → 0.29 | not profiled → 8.79 | 166 / 160 / 160 | 854.03 / 7,887.10 / 1,361.23 (1.59×) | 491.76 / 3,537.38 / 531.02 (1.08×) | yes, yes, yes |

Re-check of the small cases with 7 rounds × 10 renders (`taskset -c 5`, load 8–20), steady medians in ms (Rust `-O3` / Rust Wasm / base Native / base Wasm / new Native / new Wasm): `pdfjs_cmykjpeg` 2.82 / 8.21 / 24.12 / 41.71 / 23.12 / 39.14; `font_type1_10` 6.57 / 14.00 / 33.87 / 58.87 / 33.99 / 57.99; `font_type3_filled_glyphs` 12.90 / 28.35 / 78.49 / 129.51 / **14.71** / 35.74. The `pdfjs_cmykjpeg` and `font_type1_10` native slowdowns in the table above are host noise; neither changes beyond it.

## What changed

| Hot spot (base profile) | Change |
|---|---|
| `run_calculator` + `pion_str_eq` (Type 4 operators compared as strings per token) | Programs compile once to `CalcOp` opcodes with inline `if`/`ifelse` bodies; one 100-slot operand stack (`CalcStack`) is reused. Semantics follow hayro `type4.rs` operator by operator (comparisons give numbers, booleans read as `1`/`0`, `copy`/`index`/`roll` counts as `as u32`, release-mode `bitshift`). |
| `PdfFunction::evaluate`, `ShadingFunction::eval`, `ShadingRamp::value` (an `Array` per call) | `eval_into` writes into caller buffers (`FunctionScratch`); stitching passes its child's input in a one-slot buffer. |
| `shading_rgba`, `vector_to_rgba8`, `shade_texture` (boxed 16-byte tuples, `Option[Array]`, `Result` per pixel) | Colours are packed into one `Int`; `ColorScratch` holds per-nesting-level encode buffers; the shading background is converted once per texture. |
| `ImageColorSpace::to_rgb` (boxed `Result` per pixel), `default_decode` (an `Array` per indexed pixel) | `rgb_packed` with reused buffers; Indexed bases decode in place. |
| `prepare_image_at_resolution` | One-component images of at most 8 bits convert each of the `2^bpc` values once (Separation/Indexed tint functions run 256 times, not once per pixel); luma spaces keep one byte per pixel (hayro `ToLuma`); 8-bit DeviceRGB / gray samples whose conversion is checked to be the identity share the decoded buffer. |
| `eval_mft_sample`, `eval_prepared_mab` (`icc`) | Three- and four-channel CLUT inputs stay in locals. |
| `Renderer::soft_mask_pixels` (`fireworks`: 64 full-page soft masks drawn and kept) | hayro's `soft_mask_cache`: a mask with the same group, resources, CTM, bounds, type, backdrop and nesting (no transfer function) reuses its alpha plane. |

## Correctness boundaries fixed on the way

- **Type 4 unknown operator** (`type4_unknown_operator_Add.pdf`, Fable `#76`): an operator name hayro does not know (`Add`), `if`/`ifelse` without procedures or a missing `}` make hayro's `Function::new` fail; Folio now rejects the same programs. A shading built on such a function is no shading (`sh` paints nothing, a shading pattern paints transparent black as for a rejected tiling pattern) instead of a partial result. Before: wrong pixels and `ok`; now: Rust's pixels and `ok`.
- **ICC-Lab profile + `/Matte`** (`icc_lab_profile_with_matte.pdf`, Fable `#76`): hayro converts `/Matte` with `convert_values`, so an ICC profile whose data colour space is Lab encodes L over 0..100 and a, b over −128..127 before the 8-bit transform; Folio read them as 0..1. Both pages now equal the Rust Wasm worker (the native Rust oracle differs from its own Wasm build on this file: moxcms takes SIMD paths natively).

## Gates on this branch

- Frozen manifest: `201` rows, Native and Wasm32 each `198` `ok` with pixels identical to `goldens/wasm32-simd128.tsv` + `3` `error:open_failed:Decryption`; `0` Native vs Wasm32 differences.
- `custom_review.py` (319 hayro custom PDFs, Folio Wasm32 vs Rust worker, 256 and 1024 px): `308 match / 5 partial / 6 expected_error` at both sizes; Native vs Wasm32 on all `638` runs: `0` differences.
- `pionc fmt --check .`, `pionc check --json .` (`0` diagnostics), `check_folio_deps.py`, `check_folio_red.sh`, folio package tests (`folio` 9, `folio_render` 167, `folio_interpret` 25, `folio_syntax` 50, `folio_text` 16, `folio_font` 229, `sparse_strip` 131, `icc` 22, `jbig2` 199, `jpeg` 18, `jpeg2000` 14, `ccitt` 66: all pass), Wasm32 smoke builds, `test_abi.mjs`.

## Still above Rust

- **Wasm pages** on `pdftc_900k_0907` (501 vs 238), `image_jbig2_2` (313 vs 184), `image_jbig2_crash` (254 vs 179) and `corpus_0004641` (689 vs 590): the remaining peak is the decoded plane, the vertical resampling intermediate and the RGBA image paint alive at once, and the recorder keeping every image paint until the page is rasterized. Closing it needs ownership changes in the image pipeline (release the colour plane before resampling, resample straight into the paint), not per-pixel work.
- **Time**: decoder-bound cases (`read_generic_mq` in JBIG2, `lift`/`store_tile_component` in JPX, `decode_mb_multi_fresh` in DCT) are outside this change's packages.
