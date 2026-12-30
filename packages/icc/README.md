# `icc` (v0.1.0)

Pure Pion ICC.1:2022 (v2 / v4) color profile parser, JPEG/WebP ICC container extractor, and high-speed ICC → sRGB color transform engine — with zero external dependencies, zero `extern "C"`, zero `World` dependency, and zero mutable module globals.

## Features

- **ICC.1:2022 (v2 / v4) Profile Parser (`parse`, `parse_with_options`, `parse_moxcms`)**:
  - Strict default `parse` (`ParseOptions::strict()`) with full 128-byte header validation, strict major version (`2` or `4`), duplicate tag rejection, and overflow-safe bounds checks.
  - Lenient `parse_moxcms` / `ParseOptions::moxcms()` matching `moxcms 0.8.1` `ColorProfile::new_from_slice` semantics (accepts v2/v3/v4, ignores `header.size`, maps unknown rendering intents to `Perceptual`, allows duplicate tags last-wins with O(1) slice memoization, ignores unknown tags, validates `device_class`/`color_space`/`pcs` and metadata tags matching moxcms).
  - Overflow-safe defensive tag table parser: rejects `tag_count > 4096`, rejects duplicate tag signatures in O(1) (`IccError::InvalidTagTable`, eliminating O(tag_count × tag_size) DoS and last-wins ambiguity), verifies `132 + tag_count * 12 <= profile_size`, validates every tag with 64-bit overflow-safe bounds (`offset >= 128`, `size > 0`, `offset <= profile_size`, `size <= profile_size - offset`), and reuses shared tag offsets (e.g., `rTRC`/`gTRC`/`bTRC` aliasing the same curve without redundant decoding).
  - Profile descriptions: ICC v2 `desc` (`textDescriptionType` ASCII) and ICC v4 `mluc` (`multiLocalizedUnicodeType` UTF-16BE with full BMP + surrogate pair UTF-8 decoding and `enUS` locale preference).
  - Core color tags: `XYZ ` (`rXYZ`/`gXYZ`/`bXYZ`/`wtpt`/`bkpt`, exact signed two's-complement `s15Fixed16Number`), `sf32` (`chad` 3×3 chromatic adaptation matrix), `curv` (`count == 0` identity, `count == 1` `u8Fixed8` gamma, `count >= 2` 16-bit table with piecewise linear interpolation), `para` (all 5 ICC v4 Table 65 parametric curve function types `0..4`), and `A2B0`/`A2B1`/`A2B2` CLUT tags (`mft1` 8-bit LUT, `mft2` 16-bit LUT, and `mAB ` multidimensional A/CLUT/M+Matrix/B pipeline).
  - Read-only inspection helpers: `is_srgb_like` (strictly checks all 256 encoded levels within ≤ 1 LSB and rejects `A2B0`/`A2B1`/`A2B2` LUT profiles), `has_clut`, `a2b0`/`a2b1`/`a2b2`, `device_to_pcs`, `ColorSpace::channels`, `description`, `color_space`, `pcs`, `device_class`, `version`, `rendering_intent`, `pcs_illuminant`, `white_point`, `black_point`, `chad`, `matrix`, `red_trc`/`green_trc`/`blue_trc`/`gray_trc`, `tags`, `has_tag`, `profile_id`.
- **Zero-Dependency Container ICC Extraction**:
  - `extract_jpeg_icc`: scans JPEG markers from `SOI (0xFFD8)` until `SOS (0xFFDA)` / `EOI (0xFFD9)`, handles `0xFF` fill bytes and standalone markers, extracts `APP2 (0xFFE2)` `ICC_PROFILE\0` segments with single-segment zero-copy `Bytes::slice` and out-of-order multi-segment reassembly, rejecting `seq_no == 0`, `seq_no > total`, mismatched totals, duplicate chunks, and missing chunks.
  - `extract_webp_icc`: validates `RIFF`/`WEBP` header, requires an extended-format `VP8X` first chunk with the `ICCP` feature flag (`0x20`) set (matching WebP spec and `libwebp`), and walks even-padded chunks to return the first `ICCP` chunk via zero-copy `Bytes::slice`.
- **High-Speed ICC → sRGB Transform Engine (`Transform::to_srgb`, `Transform::to_srgb_with_intent`, `Transform::to_srgb_with_options`)**:
  - Supports Matrix-TRC `RGB ` and `GRAY` (`kTRC`) XYZ PCS profiles, `Lab ` (v2 `65535/65280` & v4) and `XYZ ` PCS `mft1`/`mft2`/`mAB ` CLUT profiles (`A2B0`/`A2B1`/`A2B2`), `CMYK` (`CGATS001Compat-v2-micro.icc`), `Lab ` (`LAB.icc`), 3-channel CLUT, and arbitrary `2CLR`..`FCLR` (`2..15` channels) multi-channel ICC profiles with selectable `InterpolationMethod::{Linear, Tetrahedral}` (`moxcms 0.8.1` Wasm32 canonical non-FMA `f32` parity).
  - Exact ICC.1:2022 PCS D50 → sRGB D65 colorimetry (without double-applying `chad`).
  - Zero mutable module globals: precomputed sRGB EOTF/OETF tables stored as immutable 7-bit ASCII `String` constants; IEEE-754 bit-level `f64_pow_unit_fast` + stride-4 cubic LUT interpolation for smooth `Gamma`/`Parametric(3)` curves; O(1) shared TRC alias detection; bulk RGB/RGBA loops use 3-lane packed `Int64` SWAR pre-multiplied LUTs + padded zero-clamp 8193-entry sRGB OETF; baked `17⁴` (4-ch CMYK) and `33³` (3-ch Lab/RGB CLUT) barycentric tables + direct N-channel evaluation; tight O(1) identity fast path.
  - Pixel & buffer APIs: `input_channels`, `transform_rgb_pixel`, `transform_gray_pixel`, `transform_cmyk_pixel`, `transform_pixel`, `transform_rgb_in_place` (validates length % 3 == 0), `transform_rgba_in_place` (validates length % 4 == 0, strictly preserves Alpha bytes), `transform_cmyk_to_rgb`, `transform_cmyk_to_rgba`, `transform_cmyk_batch` (packed CMYK `Bytes` with byte offsets to RGB or RGBA, in place when `dst` is `src` at the same offset; the same bytes as `transform_cmyk_pixel`), `transform_to_rgb`, and `transform_to_rgba`.

## Usage

```pion
import "icc"

match icc::extract_jpeg_icc(jpeg_bytes) {
  Ok(Some(raw_icc)) => {
    match icc::parse(raw_icc) {
      Ok(profile) => {
        if !profile.is_srgb_like() {
          match icc::Transform::to_srgb(profile) {
            Ok(tf) => {
              let _ = tf.transform_rgba_in_place(rgba_pixels)
            }
            Err(_) => ()
          }
        }
      }
      Err(_) => ()
    }
  }
  _ => ()
}
```

## Verification

```sh
sh scripts/verify.sh packages/icc
sh packages/icc/bench/run_bench.sh
```

### 4-Mode Verification (`wasm_smoke`)

`packages/icc/wasm_smoke` builds cleanly and produces identical output across `native debug`, `native --release`, `wasm32 debug`, and `wasm32 --release`:

- Output: `icc_wasm_smoke: OK pixels=216 fnv64=10137988538645260462`

### `moxcms 0.8.1` (`create_transform_8bit` Wasm32 Canonical) Byte-Exact Parity
- Verified `0` byte differences (`max_err = 0`) against Rust `moxcms 0.8.1` `create_transform_8bit` (`wasm32-unknown-unknown`, see in-repo oracle `packages/icc/audit/moxcms08_oracle/`) on:
  - `srgb_gamma_4096`: 4,096 / 4,096 entries (`fnv64 = 0xa302a1efea740887`)
  - `CGATS001Compat-v2-micro.icc` (`CMYK`, `mft2`, `Lab ` v2.1): full `9⁴` (6,561 px, `fnv64 = 0xc44584ef938c7de5`) and `17⁴` (83,521 px / 250,563 bytes, `fnv64 = 0x80c14aa2d387d868`) grids + corners/gray ramp + 16,384 random samples under both `Linear` (`Transform::to_srgb` / `TransformOptions::moxcms()`) and `Tetrahedral` (`InterpolationMethod::Tetrahedral`)
  - `LAB.icc` (`Lab `, `mAB `, `Lab ` v4.4): full `17³` (4,913 px / 14,739 bytes, `fnv64 = 0xaf18954a4998ef2b`) grid + edges/neutral axis + 16,384 random samples under both `Linear` and `Tetrahedral`
  - `CMYK-to-XYZ.icc` (`CMYK`, `XYZ ` PCS, `5⁴` = 625 px): `0 / 1,875` diffs (`Transform::to_srgb`)
  - `TransformOptions::moxcms()` for Matrix-Shaper RGB/Gray profiles (`Q2.13` + 4096-entry sRGB gamma LUT + exact `moxcms` D50→sRGB inverse matrix): `0 / 2,187` byte diffs on `Display P3` (`0x3bf83b00bbfc1221`), `AdobeRGB` (`0x99e6e1d9644d1def`), `Hetero RGB` (`0x9965a1f4f645b601`), `ProPhoto-v2-micro.icc`, `sRGB-v4.icc`, and `0 / 256` diffs on `sGrey-v4.icc` & Gray gamma 1.8 (`0x4941cdabf91adc8e`, while `TransformOptions::default()` retains the fast `Q14` SWAR matrix-shaper).
  - `TransformOptions::moxcms_in_place()` & `Transform::to_srgb_in_place_moxcms()`: `0` byte differences against `moxcms 0.8.1` (`wasm32 +simd128` scalar `TransformMatrixShaperOptScalar`/`Scalar` path, plus `hayro 0.9.0` fallback to `create_transform_8bit`, including H.273 `cicp` transfer characteristics override priority and UTF-8 `text` description trimming). Reproducible via `python3 -u packages/icc/audit/moxcms08_oracle/verify_w3_parity.py` (55 pinned base profiles across `convert`, `inplace`, and `hayro`, 8×1,000,000 random RGB triplets, and 1,200+ mutants with strict `parse`/`transform`/`run` stage pairing and `PION_WASM_RT` env support); real PDF/asset ICC verification supports `--require-real-pdf-iccs` (`pdfjs_freeculture` `b56c21ee` + `issue_missing_jpeg_image` `eddaf344`) and `--require-extended-iccs` (also `color_space_icc_same_dict` `624fa921` + `ProPhoto-v2-micro.icc` `00b0ac58`) via `--from-folio-corpus`, `--extra-pdf`, `--extra-icc-file`, or `--extra-icc-dir DIR`. Fail-closed gate and stage-pairing unit tests live in `packages/icc/audit/moxcms08_oracle/test_verify_w3_parity.py`.

### Differential Accuracy vs Exact ICC Reference, Rust `qcms 0.3.0` & `moxcms 0.9.2`

Verified via `packages/icc/audit/diff/compare.py grid` on 40,033 RGB pixels (4×256 ramps + 33³ grid + 4,096 random pixels) across 37 synthetic profiles and 11 macOS ColorSync system ICC profiles (read in place out-of-tree; zero proprietary `.icc` files committed). Every well-formed profile is **≤ 1 LSB** vs the exact ICC.1:2022 float reference:

| Profile | vs Exact ICC Ref | vs Rust `qcms 0.3.0` | vs Rust `moxcms 0.9.2` |
| --- | --- | --- | --- |
| Display P3 (v4 `para` + `mluc`) | max 1 LSB, 98.27% exact, 100.00% ≤ 1 LSB | max 1 LSB, 97.88% exact, 100.00% ≤ 1 LSB | max 1 LSB, 96.80% exact, 100.00% ≤ 1 LSB |
| sRGB IEC61966-2.1 (v2 `curv[1024]`) | max 1 LSB, 99.97% exact, 100.00% ≤ 1 LSB | max 1 LSB, 99.73% exact, 100.00% ≤ 1 LSB | max 1 LSB, 99.21% exact, 100.00% ≤ 1 LSB |
| AdobeRGB 1998 (v2 `curv` gamma) | max 1 LSB, 97.72% exact, 100.00% ≤ 1 LSB | max 1 LSB, 98.04% exact, 100.00% ≤ 1 LSB | max 1 LSB, 95.42% exact, 100.00% ≤ 1 LSB |
| Generic Gray Gamma 2.2 (`kTRC`) | **max 0 LSB, 100.00% exact** | **max 0 LSB, 100.00% exact** | **max 0 LSB, 100.00% exact** |
| Rec. ITU-R BT.2020-1 (v4 `para`) | max 1 LSB, 98.51% exact, 100.00% ≤ 1 LSB | max 1 LSB, 98.16% exact, 100.00% ≤ 1 LSB | max 2 LSB, 96.51% exact, 100.00% ≤ 1 LSB |
| ROMM RGB / ProPhoto (v4 `para`) | max 1 LSB, 98.68% exact, 100.00% ≤ 1 LSB | max 1 LSB, 98.38% exact, 100.00% ≤ 1 LSB | max 2 LSB, 97.28% exact, >99.99% ≤ 1 LSB |

### Fair Head-to-Head Benchmarks vs Precached Rust `qcms 0.3.0` & `moxcms 0.9.2`

Measured on `Linux x86_64` (`sh packages/icc/bench/run_bench.sh`, `scripts/bench_compare.py`, `warmup=1`, `rounds=5`, strictly interleaved, byte-identical stdout SHA-256 verified using saturated non-neutral probes and whole-frame RGB digests). `rust_qcms_pre` enables `precache_output_transform()` (Firefox production configuration; uses SSE2 SIMD on `x86_64`):

#### Scenario A: Parse + `Transform::to_srgb` + Saturated Probe `(200, 70, 40)` (20,000 iterations each)

| Profile | `pion_icc` (ns/op) | `rust_qcms_pre` (ns/op) | `rust_moxcms` (ns/op) | Pion vs `rust_qcms_pre` | Pion vs `rust_moxcms` |
| --- | ---: | ---: | ---: | ---: | ---: |
| Display-P3 v4 (`para3`) | **1,634.34** | 5,487.50 | 340,806.11 | **3.36x** | **208.53x** |
| sRGB v2 (`curv[1024]`) | **3,140.68** | 7,518.82 | 350,292.43 | **2.39x** | **111.53x** |
| AdobeRGB v2 (`curv` gamma) | **2,810.38** | 7,861.68 | 341,268.15 | **2.80x** | **121.43x** |
| Rec.2020 v4 (`para3` 709 TRC) | **3,111.57** | 4,549.18 | 326,929.16 | **1.46x** | **105.07x** |

#### Scenario B: 1920×1080 RGBA8 Display-P3 → sRGB (20 frames = 41.47M pixels, 165.89 MB)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | MP/s | ns/px | Peak RSS | Speedup (vs `rust_qcms_pre`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_moxcms` (`0.9.2 --release`, SIMD) | 63.310 | 62.814 | 84.110 | 2620.26 | 655.1 | 1.53 | 18.69 MiB | 1.06x |
| `rust_qcms_pre` (`0.3.0 --release`, SSE2) | 66.986 | 61.059 | 88.295 | 2476.47 | 619.1 | 1.62 | 10.66 MiB | 1.00x (baseline) |
| `pion_icc` (`--release`, pure scalar SWAR) | 140.715 | 118.857 | 160.945 | 1178.89 | 294.7 | 3.39 | 17.89 MiB | 0.48x |

Notes:
- On Scenario A, `pion_icc` leads precached `rust_qcms_pre` across all 4 profiles (**1.46–3.36×**) and leads `rust_moxcms` by **105–209×**.
- On Scenario B, pure-scalar SWAR `pion_icc` achieves **294.7 MP/s** median (**348.9 MP/s** peak, **2.66×** faster than baseline scalar `pion_icc`), while `rust_qcms_pre` (SSE2) and `rust_moxcms` (SIMD) use x86_64 vector intrinsics. 1-frame 1080p accuracy gate verifies `max_err <= 2 LSB` (**max 1 LSB, 100.0000% ≤ 1 LSB** vs `rust_qcms_pre`; **max 2 LSB, 99.9967% ≤ 1 LSB** vs `rust_moxcms`, alpha 100% preserved).
