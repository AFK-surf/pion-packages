# Folio Wave 4 Track B Gate Report (`pion@5222e4f0` + `#75/#76/#77/#78`)

Toolchain upgrade (`AFK-surf/pion@5222e4f0d37bb08a10cec1530e5efcd9962065ac`), dual-architecture paired gate benchmarks against Rust `hayro` (`a18b468`), `wasm32` size/memory/latency verification, macOS arm64 (`apple-m5-max`) `--profile=cpu,alloc` + `--profile=rc` hotspot attribution, and hygiene hardening.

## 1. Toolchain Baseline & CI Hardening

- **`AFK-surf/pion` revision**: `f6e58b89b9b37f135fb1562fc6134193d285dbaa` -> `5222e4f0d37bb08a10cec1530e5efcd9962065ac` (`#456` Step 3 W1 block-borrow read RC elimination, `#457` `-ffp-contract=off` + 0-FMA SIMD across targets, `#458` `PION_WASM_RT_ABI v3 -> v4`, `#459` seed refresh, `#460` scalar const match folding & dense 256-entry jump table).
- **`PION_WASM_RT_ABI v3 -> v4` impact**: `packages/folio/worker/src/worker.pion` builds with `--wasm-plugin` and zero host imports (`test_abi.mjs` PASS under both `wasm-opt -Oz` and `--no-opt`); `packages/folio/cli/bench/folio_run.mjs` resolves `$PION_WASM_RT` dynamically, requiring zero changes to `worker/` or `cli/bench/`.
- **CI linkage & 0-FMA enforcement (`.github/workflows/ci.yml`)**: explicitly exports `PION_RT_SIMD_LIB=$PION_OUT/libpionrt_simd.a` and adds a hard gate (`Folio native SIMD linkage & 0-FMA gate`) asserting all 5 `pion_simd_*_rgba8` symbols are linked in `folio-cli`, SIMD vector instructions are emitted, and `0` FMA instructions exist across `libpionrt.a` + `libpionrt_simd.a` + `folio-cli`:
  - Linux `x86_64` (`ryzen-8845hs`): `libpionrt.a` `61,556 B`, all 5 `pion_simd_*_rgba8` linked, `110` `%ymm` vector instructions, `0` FMA (`vfmadd*`/`vfmsub*`/`vfnm*`).
  - macOS `arm64` (`apple-m5-max`): `libpionrt.a` `63,448 B`, all 5 `_pion_simd_*_rgba8` linked, `450` NEON vector instructions, `0` FMA (`fmadd`/`fmsub`/`fnmadd`/`fnmsub`/`fmla`/`fmls`).
- **Full-repo verification & hygiene checks**:
  - Python gates: `check_native_sources.py` PASS, `gen_catalog.py --check` PASS, `check_fixture_budget.py` PASS, `check_folio_deps.py` PASS, `test_folio_checks.py` (`27` tests OK).
  - `pionc fmt --check .` PASS, `pionc check --json .` (`ok=true`, `0` diagnostics), `extract-lean` (`57/57` packages, `fail=0`), `pionc test --only-pkg --jobs 4` (`132` packages, `7,534/7,534` passed including new `predictor_huge_columns_does_not_oom` in `packages/folio_syntax/folio_syntax_test.pion`), `wasm32` smoke builds (`131`), `ct_ssa_check.py` PASS, `check_folio_red.sh` PASS (`red packages=0`).

## 2. Pixel Parity & Regression Gates

| Check | Scope | Result |
|---|---|---|
| `201` manifest (`f6e58b89` vs `5222e4f0`, Native == Wasm32 == `pdf-worker` vs golden) | `ryzen-8845hs` (`x86_64` + `wasm32`) | **201 / 201** (`0` pixel diffs) |
| `201` manifest (`5222e4f0` Native == `wasm32-simd128.tsv` golden) | `apple-m5-max` (`arm64`) | **201 / 201** (`0` pixel diffs) |
| `319` custom PDFs x `{256, 1024}` (`638` runs, Native == Wasm32 == Worker) | `ryzen-8845hs` | **638 / 638** `0-diff` (`match=616`, `partial=10`, `expected_error=12`) |
| `46` Native scenarios vs Rust `-O3` (`hayro`) | `ryzen-8845hs` & `apple-m5-max` | **34 / 46** bit-exact (`same_output`); **12 / 46** `diag-fma` (Rust FMA contraction difference) |

## 3. Wasm32 Binary Size, Memory Pages & Paired W1 Latency

### 3.1 `pdf-worker.wasm` Artifact Size (`wasm-opt -Oz --enable-simd`)

| Variant | Raw (B) | Code / Functions | Data (B) | `gzip -9n` (B) | `brotli -11` (B) |
|---|---:|---|---:|---:|---:|
| Frozen Rust CI (`wasm32-f180a8c5...`, `sha256: 2a1daba9`) | 3,101,793 | - | - | 1,489,246 | 1,243,890 |
| Pion `f6e58b89` baseline (prior report) | 1,977,996 (`-36.23%`) | - | - | - | - |
| **Pion `5222e4f0` (`#75..#78` + ABI v4 + `#460` jtbl)** | **2,000,179** (`-35.52%`) | 907,635 B / 1,325 fns | 1,088,841 | **1,023,573** (`-31.27%`) | **903,924** (`-27.33%`) |

### 3.2 `313` Custom PDFs Linear Memory (`max_pages`, 64 KiB/page) vs Rust

| Dataset / Resolution | `n` | `folio < rust` | `eq` | `folio > rust` (`1..58p` / `>58p`) | Total Rust Pages | Total Folio Pages | Delta |
|---|---:|---:|---:|---|---:|---:|---:|
| `f6e58b89` (prior) `@ 256px` | 313 | 5 | 0 | 308 (291 / 17) | 18,527 | 26,928 | +8,401 (+45.34%) |
| `f6e58b89` (prior) `@ 1024px` | 313 | 259 | 1 | 53 (42 / 11) | 55,915 | 43,661 | -12,254 (-21.92%) |
| **`5222e4f0`** `@ 256px` | 313 | 198 | 4 | 111 (103 / 8) | 18,527 | 18,741 | +214 (+1.16%) |
| **`5222e4f0`** `@ 1024px` | 313 | 294 | 0 | 19 (11 / 8) | 55,915 | 35,834 | -20,081 (-35.91%) |

Top remaining `folio > rust` outliers (`5222e4f0 @ 1024px`): `pdftc_900k_0907.pdf` (238 -> 481p, +243p), `image_ccit_4.pdf` (154 -> 289p, +135p), `stream_flate_bpc_1.pdf` (196 -> 298p, +102p), `filter_flate_1bit.pdf` (205 -> 300p, +95p), `stream_jpx_6.pdf` (239 -> 331p, +92p).
Top `folio < rust` wins (`5222e4f0 @ 1024px`): `pattern_shading_type6_2.pdf` (6591 -> 242p, -6349p), `pattern_shading_type4_2.pdf` (845 -> 125p, -720p), `shading_mesh_same_dict.pdf` (342 -> 224p, -118p), `devicen_none.pdf` (203 -> 113p, -90p).

### 3.3 W1 `15` Cells Wasm32 Paired Latency (`ryzen-8845hs`, pinned `cpu=8`, `1 warmup + 5 rounds x 3 repeats`)

- **Linear memory total across W1 15 cells**: Folio **3,559p** (down from `3,915p` on `f6e58b89`) vs Rust **6,213p** (**-42.72%**, `14/15` cells strictly lower than Rust).
- **Geomean vs Rust (`15` cells)**: cold **0.839x** (per-cell `aa_stats` geo `0.874x`, `11/15 <= 1.00x`); steady **0.803x** (per-cell `aa_stats` geo `0.811x`, `8/15 <= 1.00x`).
- **Delta vs `w4-f6e58b89-samples.tsv.gz`** (ratio-of-ratios `ratio_5222 / ratio_f6e5`): steady **0.234x** (`4.27x` faster relative to Rust), cold **0.522x**.

| Scenario | Pages (F/R) | Cold p50 ms (F/R) | Cold Ratio | Cold `UB95` | Steady p50 ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] |
|---|---|---:|---:|---:|---:|---:|---|
| `cropbox_rotate_2page` p1@1024 | 59/94 (-35) | 39.57 / 70.04 | 0.57x | 0.974 | 3.95 / 3.75 | **1.05x** | 0.889x [0.333, 2.375] |
| `cropbox_rotate_2page` p1@256 | 36/42 (-6) | 39.41 / 45.02 | 0.88x | 1.959 | 0.21 / 2.85 | **0.07x** | 0.087x [0.045, 0.169] |
| `cropbox_rotate_2page` p1@4096 | 87/150 (-63) | 45.97 / 77.65 | 0.59x | 0.845 | 3.45 / 3.90 | **0.88x** | 0.858x [0.624, 1.181] |
| `integration_coat_of_arms` p0@1024 | 153/207 (-54) | 315.58 / 261.25 | 1.21x | 1.507 | 75.82 / 60.86 | **1.25x** | 1.395x [1.183, 1.644] |
| `integration_coat_of_arms` p0@256 | 68/75 (-7) | 306.31 / 230.40 | 1.33x | 1.505 | 56.39 / 58.46 | **0.96x** | 0.980x [0.782, 1.227] |
| `integration_coat_of_arms` p0@4096 | 1097/1902 (-805) | 513.19 / 623.87 | 0.82x | 0.917 | 241.02 / 213.14 | **1.13x** | 1.154x [1.100, 1.211] |
| `page_rotation_90` p0@1024 | 76/126 (-50) | 56.53 / 78.07 | 0.72x | 1.163 | 10.60 / 14.24 | **0.74x** | 0.805x [0.410, 1.583] |
| `page_rotation_90` p0@256 | 36/46 (-10) | 47.80 / 52.47 | 0.91x | 1.117 | 2.69 / 2.81 | **0.96x** | 0.944x [0.373, 2.391] |
| `page_rotation_90` p0@4096 | 274/509 (-235) | 98.56 / 165.58 | 0.60x | 0.637 | 22.62 / 27.60 | **0.82x** | 0.771x [0.707, 0.839] |
| `path_rendering_16` p0@1024 | 107/171 (-64) | 186.67 / 149.60 | 1.25x | 1.292 | 32.26 / 26.85 | **1.20x** | 1.113x [0.949, 1.307] |
| `path_rendering_16` p0@256 | 54/53 (+1) | 114.08 / 91.60 | 1.25x | 1.554 | 26.41 / 19.57 | **1.35x** | 1.478x [1.074, 2.034] |
| `path_rendering_16` p0@4096 | 926/1756 (-830) | 351.94 / 413.02 | 0.85x | 0.931 | 62.22 / 81.59 | **0.76x** | 0.765x [0.562, 1.040] |
| `vector_paths` p0@1024 | 86/147 (-61) | 77.05 / 92.55 | 0.83x | 0.974 | 14.23 / 13.12 | **1.08x** | 0.846x [0.581, 1.231] |
| `vector_paths` p0@256 | 36/48 (-12) | 46.13 / 57.19 | 0.81x | 1.182 | 1.35 / 1.22 | **1.10x** | 1.067x [0.284, 4.013] |
| `vector_paths` p0@4096 | 464/887 (-423) | 131.51 / 248.88 | 0.53x | 0.730 | 26.27 / 56.70 | **0.46x** | 0.616x [0.443, 0.856] |

## 4. Linux `x86_64` Native (`ryzen-8845hs`, pinned `cpu=8`, `46` Scenarios)

- **Gate set (`34` `same_output` scenarios)**: `geo <= 1.00x & UB95 <= 1.00`: **7/34 PASS** (`steady med <= 1.00x`: `8/34`, `cold med <= 1.00x`: `11/34`). Steady geomean: **2.144x** (`aa_stats`) / **2.193x** (median ratio), range `0.556x`..`14.505x`.
- **Diagnostic set (`12` `diag-fma` scenarios)**: `geo <= 1.00x & UB95 <= 1.00`: **2/12**, steady geomean **2.110x** (`aa_stats`) / **2.239x** (median ratio), range `0.302x`..`8.371x`.
- **Combined `46` scenarios**: steady geomean **2.135x** (`aa_stats`) / **2.205x** (median ratio). Paired delta vs `w4-f6e58b89-samples.tsv.gz`: steady ratio-of-ratios **0.448x** (`2.23x` faster relative to Rust), cold **0.527x**.

### 4.1 Linux `x86_64` Gate Set (`34` `same_output` Scenarios)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `cropbox_rotate_2page` p1@1024 | 3.11 / 3.86 | 1.33 / 2.02 | 0.66x | 0.695x [0.531, 0.910] | 2.56 / 3.19 (0.80x) | PASS |
| `cropbox_rotate_2page` p1@256 | 0.35 / 0.48 | 0.06 / 0.09 | 0.69x | 0.568x [0.415, 0.776] | 0.07 / 0.09 (0.76x) | PASS |
| `cropbox_rotate_2page` p1@4096 | 4.95 / 7.61 | 2.71 / 4.87 | 0.56x | 0.589x [0.436, 0.794] | 5.00 / 7.66 (0.65x) | PASS |
| `encrypted_aes_256` p0@1024 | 6.51 / 7.30 | 4.04 / 4.09 | 0.99x | 0.971x [0.740, 1.275] | 6.13 / 4.36 (1.41x) | FAIL |
| `font_cid_2` p0@1024 | 7.08 / 8.16 | 4.21 / 3.91 | 1.08x | 1.036x [0.862, 1.246] | 6.16 / 5.52 (1.12x) | FAIL |
| `font_truetype_7` p1@1024 | 26.68 / 15.45 | 34.10 / 10.94 | 3.12x | 2.579x [1.937, 3.434] | 36.43 / 11.53 (3.16x) | FAIL |
| `font_type1_10` p0@1024 | 58.33 / 29.25 | 59.15 / 12.35 | 4.79x | 4.996x [4.084, 6.112] | 62.72 / 12.94 (4.85x) | FAIL |
| `font_type1_cff_5` p0@1024 | 16.18 / 10.39 | 12.76 / 6.43 | 1.98x | 1.928x [1.630, 2.280] | 15.03 / 6.79 (2.21x) | FAIL |
| `fonts_type1_latex` p0@1024 | 43.06 / 21.34 | 45.19 / 15.35 | 2.95x | 2.516x [2.109, 3.002] | 47.30 / 16.10 (2.94x) | FAIL |
| `image_ccit_3` p0@1024 | 119.55 / 14.70 | 117.18 / 8.08 | 14.50x | 12.763x [11.276, 14.447] | 117.50 / 8.26 (14.22x) | FAIL |
| `image_jbig2_2` p0@1024 | 334.07 / 42.95 | 248.89 / 24.56 | 10.13x | 10.092x [8.235, 12.367] | 249.58 / 24.83 (10.05x) | FAIL |
| `image_jbig2_crash` p0@1024 | 174.78 / 23.24 | 175.29 / 15.24 | 11.50x | 10.155x [7.265, 14.196] | 175.70 / 15.46 (11.37x) | FAIL |
| `image_rgb8_jpg` p0@1024 | 41.54 / 18.36 | 41.37 / 7.27 | 5.69x | 4.793x [3.642, 6.308] | 44.38 / 7.70 (5.76x) | FAIL |
| `image_rgba8_icc` p0@1024 | 42.16 / 18.01 | 41.42 / 7.65 | 5.42x | 5.226x [4.293, 6.361] | 44.55 / 8.02 (5.55x) | FAIL |
| `integration_coat_of_arms` p0@256 | 40.44 / 11.69 | 28.24 / 9.30 | 3.04x | 3.037x [2.552, 3.614] | 28.25 / 9.32 (3.03x) | FAIL |
| `mask_luminosity` p0@1024 | 57.60 / 25.98 | 44.28 / 20.01 | 2.21x | 2.943x [1.892, 4.578] | 45.18 / 23.84 (1.90x) | FAIL |
| `page_rotation_90` p0@256 | 0.80 / 0.79 | 0.33 / 0.22 | 1.52x | 1.522x [1.233, 1.880] | 0.35 / 0.24 (1.46x) | FAIL |
| `page_rotation_90` p0@4096 | 25.46 / 43.30 | 15.62 / 26.60 | 0.59x | 0.649x [0.520, 0.811] | 29.46 / 29.27 (1.01x) | PASS |
| `path_rendering_16` p0@1024 | 9.42 / 7.64 | 6.00 / 4.65 | 1.29x | 1.358x [1.171, 1.575] | 7.77 / 5.07 (1.53x) | FAIL |
| `path_rendering_16` p0@256 | 3.62 / 1.13 | 2.59 / 0.56 | 4.60x | 3.698x [2.990, 4.574] | 2.60 / 0.57 (4.54x) | FAIL |
| `path_rendering_16` p0@4096 | 84.09 / 106.81 | 56.41 / 101.33 | 0.56x | 0.506x [0.346, 0.740] | 101.90 / 143.40 (0.71x) | PASS |
| `pattern_shading_type2_many` p0@1024 | 53.57 / 20.60 | 49.80 / 16.97 | 2.93x | 3.585x [2.331, 5.513] | 50.71 / 17.07 (2.97x) | FAIL |
| `pattern_tiling_nested` p0@1024 | 49.55 / 11.88 | 56.88 / 7.13 | 7.98x | 7.262x [5.565, 9.475] | 62.35 / 7.54 (8.27x) | FAIL |
| `pdfjs_alphatrans` p0@1024 | 12.10 / 8.18 | 9.97 / 4.82 | 2.07x | 2.061x [1.636, 2.595] | 11.88 / 5.11 (2.33x) | FAIL |
| `pdfjs_arabiccidtruetype` p0@1024 | 10.40 / 11.53 | 7.44 / 5.40 | 1.38x | 1.369x [1.094, 1.714] | 9.78 / 5.70 (1.72x) | FAIL |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 19.52 / 8.02 | 14.42 / 2.01 | 7.18x | 7.722x [5.721, 10.423] | 16.41 / 2.23 (7.37x) | FAIL |
| `pdfjs_cid_cff` p0@1024 | 6.28 / 7.82 | 3.33 / 4.44 | 0.75x | 0.671x [0.619, 0.728] | 5.54 / 4.66 (1.19x) | PASS |
| `pdfjs_freeculture` p1@1024 | 19.29 / 13.80 | 13.41 / 7.02 | 1.91x | 2.023x [1.641, 2.493] | 15.93 / 7.38 (2.16x) | FAIL |
| `pdfjs_simpletype3font` p0@1024 | 4.77 / 7.03 | 2.43 / 3.82 | 0.64x | 0.607x [0.468, 0.787] | 4.97 / 4.11 (1.21x) | PASS |
| `resvg_masking_mask_with_image` p0@1024 | 81.87 / 16.84 | 45.95 / 12.39 | 3.71x | 3.908x [3.614, 4.225] | 46.61 / 13.94 (3.34x) | FAIL |
| `stream_jpx_1` p2@1024 | 40.52 / 18.83 | 37.61 / 13.35 | 2.82x | 3.048x [2.646, 3.511] | 39.89 / 13.68 (2.92x) | FAIL |
| `text_standard14` p0@1024 | 14.98 / 16.79 | 11.99 / 7.44 | 1.61x | 1.532x [1.221, 1.922] | 14.20 / 8.89 (1.60x) | FAIL |
| `vector_paths` p0@256 | 1.03 / 0.88 | 0.59 / 0.36 | 1.65x | 1.586x [1.426, 1.763] | 0.60 / 0.38 (1.60x) | FAIL |
| `xref_invalid_offsets` p0@1024 | 3.46 / 3.01 | 2.80 / 2.11 | 1.33x | 1.261x [1.154, 1.377] | 3.10 / 2.14 (1.45x) | FAIL |

### 4.2 Linux `x86_64` Rust-FMA Diagnostic Set (`12` Scenarios)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `corpus_0004641` p43@1024 | 362.51 / 103.28 | 368.43 / 71.61 | 5.14x | 4.970x [3.959, 6.239] | 369.95 / 71.96 (5.14x) | DIAG (Rust FMA) |
| `font_type3_filled_glyphs` p0@1024 | 35.01 / 17.48 | 36.00 / 15.69 | 2.29x | 1.815x [1.406, 2.341] | 38.56 / 16.47 (2.34x) | DIAG (Rust FMA) |
| `font_vertical` p0@1024 | 16.19 / 7.12 | 12.40 / 3.98 | 3.11x | 2.749x [2.214, 3.413] | 14.47 / 4.21 (3.44x) | DIAG (Rust FMA) |
| `image_cmyk_icc_jpg` p0@1024 | 96.86 / 34.21 | 101.30 / 27.43 | 3.69x | 3.651x [2.725, 4.890] | 104.10 / 30.76 (3.38x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@1024 | 72.01 / 22.60 | 47.71 / 15.74 | 3.03x | 3.400x [2.834, 4.079] | 49.81 / 16.20 (3.07x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@4096 | 213.19 / 150.09 | 169.50 / 131.41 | 1.29x | 1.374x [0.989, 1.908] | 202.04 / 189.70 (1.07x) | DIAG (Rust FMA) |
| `page_rotation_90` p0@1024 | 5.52 / 6.43 | 2.86 / 3.58 | 0.80x | 0.786x [0.737, 0.837] | 4.73 / 3.83 (1.24x) | DIAG (Rust FMA) |
| `pattern_shading_type6_2` p0@1024 | 730.27 / 2264.27 | 751.88 / 2488.45 | 0.30x | 0.299x [0.262, 0.341] | 754.21 / 2488.84 (0.30x) | DIAG (Rust FMA) |
| `pdfjs_cmykjpeg` p0@1024 | 38.54 / 31.29 | 40.60 / 4.85 | 8.37x | 6.751x [4.443, 10.259] | 42.86 / 7.03 (6.10x) | DIAG (Rust FMA) |
| `stream_jpx_5` p0@1024 | 143.66 / 37.74 | 149.22 / 38.67 | 3.86x | 4.018x [3.532, 4.570] | 152.10 / 39.09 (3.89x) | DIAG (Rust FMA) |
| `vector_paths` p0@1024 | 6.30 / 6.41 | 3.91 / 1.38 | 2.83x | 2.666x [2.435, 2.918] | 6.19 / 1.65 (3.75x) | DIAG (Rust FMA) |
| `vector_paths` p0@4096 | 41.74 / 66.79 | 23.30 / 17.15 | 1.36x | 1.085x [0.838, 1.405] | 42.30 / 26.44 (1.60x) | DIAG (Rust FMA) |

## 5. macOS `arm64` Native (`apple-m5-max`, `46` Scenarios)

Criterion: `steady geo <= 1.00x` and `UB95 <= 1.00` (with `+eps=0.03` checked separately). Paired on `apple-m5-max` against Rust `-O3` (`hayro`) compiled on the same host (`1 warmup + 5 rounds x 5 repeats`).

- **Gate set (`34` `same_output` scenarios)**: **3/34 PASS**, **31/34 FAIL** (note `cropbox_rotate_2page p1@1024` achieves steady `0.94x` / geo `0.962x` with `UB95=1.034`, missing `<= 1.03` by `0.004`). Steady geomean: **3.451x** (`aa_stats`) / **3.454x** (median ratio), range `0.594x`..`15.074x`.
- **Diagnostic set (`12` `diag-fma` scenarios)**: `1/12` faster (`pattern_shading_type6_2 p0@1024` `0.877x` [`0.823`, `0.935`]), steady geomean **2.810x** (`aa_stats`) / **2.765x** (median ratio), range `0.878x`..`22.217x`.
- **Combined `46` scenarios**: steady geomean **3.271x** (`aa_stats`) / **3.259x** (median ratio).

### 5.1 macOS `arm64` Gate Set (`34` `same_output` Scenarios)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `cropbox_rotate_2page` p1@1024 | 0.35 / 0.37 | 0.11 / 0.12 | 0.94x | 0.962x [0.895, 1.034] | 0.14 / 0.14 (1.00x) | FAIL |
| `cropbox_rotate_2page` p1@256 | 0.08 / 0.10 | 0.02 / 0.02 | 0.90x | 0.920x [0.871, 0.973] | 0.02 / 0.02 (0.88x) | PASS |
| `cropbox_rotate_2page` p1@4096 | 0.61 / 0.90 | 0.19 / 0.31 | 0.61x | 0.595x [0.543, 0.651] | 0.25 / 0.36 (0.71x) | PASS |
| `encrypted_aes_256` p0@1024 | 1.25 / 1.01 | 0.75 / 0.38 | 2.00x | 2.001x [1.980, 2.023] | 0.81 / 0.42 (1.94x) | FAIL |
| `font_cid_2` p0@1024 | 1.46 / 0.93 | 0.98 / 0.47 | 2.06x | 2.077x [2.037, 2.119] | 1.03 / 0.51 (2.00x) | FAIL |
| `font_truetype_7` p1@1024 | 7.48 / 3.12 | 6.71 / 2.29 | 2.92x | 2.921x [2.800, 3.048] | 6.76 / 2.33 (2.90x) | FAIL |
| `font_type1_10` p0@1024 | 18.18 / 5.14 | 17.42 / 2.11 | 8.26x | 8.272x [8.156, 8.390] | 17.50 / 2.15 (8.13x) | FAIL |
| `font_type1_cff_5` p0@1024 | 3.94 / 1.71 | 3.18 / 0.98 | 3.25x | 3.255x [3.207, 3.304] | 3.24 / 1.02 (3.17x) | FAIL |
| `fonts_type1_latex` p0@1024 | 13.65 / 5.87 | 12.92 / 4.92 | 2.63x | 2.646x [2.546, 2.750] | 12.98 / 4.96 (2.62x) | FAIL |
| `image_ccit_3` p0@1024 | 35.31 / 2.95 | 34.60 / 2.48 | 13.97x | 14.181x [13.923, 14.443] | 34.65 / 2.51 (13.80x) | FAIL |
| `image_jbig2_2` p0@1024 | 99.24 / 11.67 | 98.42 / 10.72 | 9.18x | 9.350x [9.108, 9.600] | 98.48 / 10.76 (9.15x) | FAIL |
| `image_jbig2_crash` p0@1024 | 57.17 / 5.90 | 56.58 / 5.09 | 11.13x | 11.012x [10.751, 11.279] | 56.64 / 5.12 (11.06x) | FAIL |
| `image_rgb8_jpg` p0@1024 | 13.65 / 1.63 | 13.01 / 0.86 | 15.07x | 15.310x [14.957, 15.671] | 13.09 / 0.92 (14.20x) | FAIL |
| `image_rgba8_icc` p0@1024 | 13.72 / 1.79 | 13.03 / 0.99 | 13.16x | 12.207x [10.113, 14.735] | 13.11 / 1.05 (12.50x) | FAIL |
| `integration_coat_of_arms` p0@256 | 12.10 / 4.08 | 10.09 / 3.00 | 3.36x | 3.253x [3.066, 3.451] | 10.10 / 3.01 (3.36x) | FAIL |
| `mask_luminosity` p0@1024 | 14.52 / 2.55 | 13.84 / 1.77 | 7.84x | 8.093x [7.854, 8.339] | 13.94 / 1.82 (7.65x) | FAIL |
| `page_rotation_90` p0@256 | 0.20 / 0.16 | 0.10 / 0.05 | 2.04x | 2.079x [2.024, 2.135] | 0.10 / 0.05 (2.00x) | FAIL |
| `page_rotation_90` p0@4096 | 2.85 / 2.50 | 1.17 / 0.96 | 1.23x | 1.227x [1.161, 1.295] | 1.48 / 1.17 (1.26x) | FAIL |
| `path_rendering_16` p0@1024 | 2.66 / 1.22 | 1.99 / 0.65 | 3.06x | 3.211x [2.985, 3.454] | 2.07 / 0.70 (2.97x) | FAIL |
| `path_rendering_16` p0@256 | 1.27 / 0.48 | 1.05 / 0.22 | 4.85x | 4.880x [4.709, 5.058] | 1.06 / 0.22 (4.80x) | FAIL |
| `path_rendering_16` p0@4096 | 15.88 / 13.00 | 8.68 / 4.13 | 2.10x | 2.044x [1.895, 2.205] | 9.75 / 4.90 (1.99x) | FAIL |
| `pattern_shading_type2_many` p0@1024 | 19.20 / 4.61 | 18.94 / 4.06 | 4.66x | 4.587x [4.341, 4.847] | 18.96 / 4.08 (4.65x) | FAIL |
| `pattern_tiling_nested` p0@1024 | 17.10 / 2.16 | 16.68 / 1.36 | 12.28x | 11.473x [10.513, 12.522] | 16.76 / 1.41 (11.85x) | FAIL |
| `pdfjs_alphatrans` p0@1024 | 3.33 / 1.18 | 2.77 / 0.60 | 4.60x | 4.564x [4.357, 4.781] | 2.82 / 0.64 (4.40x) | FAIL |
| `pdfjs_arabiccidtruetype` p0@1024 | 2.60 / 1.53 | 1.99 / 0.89 | 2.23x | 2.328x [2.184, 2.482] | 2.04 / 0.93 (2.19x) | FAIL |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 4.54 / 1.05 | 4.16 / 0.48 | 8.63x | 8.758x [8.450, 9.078] | 4.24 / 0.52 (8.13x) | FAIL |
| `pdfjs_cid_cff` p0@1024 | 0.97 / 0.90 | 0.52 / 0.41 | 1.27x | 1.279x [1.240, 1.321] | 0.58 / 0.45 (1.27x) | FAIL |
| `pdfjs_freeculture` p1@1024 | 7.53 / 3.14 | 4.79 / 1.56 | 3.08x | 3.037x [2.932, 3.146] | 4.86 / 1.61 (3.02x) | FAIL |
| `pdfjs_simpletype3font` p0@1024 | 0.59 / 0.70 | 0.17 / 0.28 | 0.59x | 0.586x [0.562, 0.611] | 0.23 / 0.33 (0.70x) | PASS |
| `resvg_masking_mask_with_image` p0@1024 | 16.20 / 2.63 | 15.17 / 1.71 | 8.89x | 8.984x [8.714, 9.262] | 15.25 / 1.76 (8.65x) | FAIL |
| `stream_jpx_1` p2@1024 | 12.03 / 3.09 | 11.25 / 2.24 | 5.02x | 5.013x [4.822, 5.211] | 11.30 / 2.28 (4.96x) | FAIL |
| `text_standard14` p0@1024 | 3.63 / 1.97 | 2.85 / 1.11 | 2.56x | 2.593x [2.480, 2.712] | 2.91 / 1.16 (2.51x) | FAIL |
| `vector_paths` p0@256 | 0.27 / 0.19 | 0.14 / 0.08 | 1.91x | 1.865x [1.772, 1.963] | 0.15 / 0.08 (1.89x) | FAIL |
| `xref_invalid_offsets` p0@1024 | 1.11 / 0.57 | 0.84 / 0.28 | 3.04x | 3.018x [2.880, 3.161] | 0.85 / 0.28 (3.01x) | FAIL |

### 5.2 macOS `arm64` Rust-FMA Diagnostic Set (`12` Scenarios)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `corpus_0004641` p43@1024 | 138.06 / 18.59 | 136.63 / 17.40 | 7.85x | 8.078x [7.884, 8.276] | 136.69 / 17.44 (7.84x) | DIAG (Rust FMA) |
| `font_type3_filled_glyphs` p0@1024 | 10.84 / 7.03 | 10.45 / 6.62 | 1.58x | 1.583x [1.557, 1.611] | 10.48 / 6.64 (1.58x) | DIAG (Rust FMA) |
| `font_vertical` p0@1024 | 3.33 / 1.74 | 2.62 / 0.99 | 2.64x | 2.612x [2.538, 2.689] | 2.68 / 1.04 (2.58x) | DIAG (Rust FMA) |
| `image_cmyk_icc_jpg` p0@1024 | 33.46 / 7.87 | 32.47 / 6.73 | 4.82x | 4.732x [4.537, 4.936] | 32.55 / 6.79 (4.79x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@1024 | 18.46 / 6.32 | 16.10 / 4.81 | 3.35x | 3.359x [3.329, 3.389] | 16.17 / 4.85 (3.33x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@4096 | 51.34 / 26.13 | 43.02 / 14.96 | 2.88x | 2.913x [2.872, 2.954] | 44.13 / 15.83 (2.79x) | DIAG (Rust FMA) |
| `page_rotation_90` p0@1024 | 0.76 / 0.80 | 0.40 / 0.30 | 1.35x | 1.333x [1.262, 1.407] | 0.45 / 0.33 (1.34x) | DIAG (Rust FMA) |
| `pattern_shading_type6_2` p0@1024 | 522.75 / 617.30 | 514.26 / 585.38 | 0.88x | 0.877x [0.823, 0.935] | 514.33 / 585.43 (0.88x) | DIAG (Rust FMA) |
| `pdfjs_cmykjpeg` p0@1024 | 12.53 / 3.16 | 11.88 / 0.53 | 22.22x | 22.555x [21.432, 23.737] | 11.94 / 0.58 (20.62x) | DIAG (Rust FMA) |
| `stream_jpx_5` p0@1024 | 61.17 / 17.51 | 60.43 / 16.63 | 3.63x | 3.789x [3.526, 4.072] | 60.52 / 16.71 (3.62x) | DIAG (Rust FMA) |
| `vector_paths` p0@1024 | 1.01 / 0.86 | 0.50 / 0.42 | 1.19x | 1.224x [1.144, 1.310] | 0.56 / 0.47 (1.19x) | DIAG (Rust FMA) |
| `vector_paths` p0@4096 | 5.43 / 4.98 | 2.05 / 1.77 | 1.16x | 1.282x [1.061, 1.548] | 2.58 / 2.15 (1.20x) | DIAG (Rust FMA) |

## 6. macOS `arm64` Hotspot Profile (`folio_prof`, `apple-m5-max`)

Collected with `pionc build --release --profile=cpu,alloc` (high repeat counts to amortize iter-0 `sha_block` hashing) and `--release --profile=rc` on the 5 target scenarios.

### 6.1 Summary Metrics & Top Hotspots Across the 5 Profiled Scenarios

| Scenario | `cpu+alloc` reps / samples | Wall / CPU ms | Managed Alloc (Total / Per-Rep) | RC-Only reps / `inc` / `dec` / `destroy` | Dominant Non-`sha_block` Self CPU (Top 5) | Dominant RC Sites |
|---|---|---|---|---|---|---|
| `path_rendering_16@4096` | 80 / 644 | 1091.4 / 1084.8 | 207.6 MB / 2657 KB | 5 / 1,422,692 / 1,695,796 / 273,526 | `rect_render` 21.0%; `fine_fill_solid_bytes` 14.0%; `intersect` 13.8%; `[external]` 6.0%; `Fine::row_mask` 5.9% | `rect_render` (rc:scope_drop, 28.4% @ `packages/sparse_strip/src/rect.pion:54`); `rect_render` (rc:other, 28.4% @ `packages/sparse_strip/src/rect.pion:54`) |
| `page_rotation_90@4096` | 200 / 112 | 299.0 / 298.8 | 43.1 MB / 221 KB | 10 / 253,088 / 290,237 / 37,571 | `fine_pack_bytes` 32.1%; `strip_render` 10.7%; `fine_fill_solid_bytes` 8.3%; `[external]` 7.1%; `intersect` 6.0% | `strip_render` (rc:scope_drop, 8.7% @ `packages/sparse_strip/src/strip.pion:251`); `strip_render` (rc:other, 8.7% @ `packages/sparse_strip/src/strip.pion:251`) |
| `integration_coat_of_arms@4096` | 30 / 875 | 1887.4 / 1882.2 | 402.9 MB / 13754 KB | 5 / 8,730,541 / 10,197,716 / 1,467,597 | `strip_render` 31.9%; `Tiles::sort_tiles` 6.6%; `[external]` 6.1%; `fine_pack_bytes` 5.3%; `pion_prof_on_rc_inc` 4.9% | `strip_render` (rc:scope_drop, 7.0% @ `packages/sparse_strip/src/strip.pion:251`); `strip_render` (rc:other, 7.0% @ `packages/sparse_strip/src/strip.pion:251`) |
| `fireworks@1024` | 15 / 770 | 1720.4 / 1715.6 | 432.6 MB / 29531 KB | 3 / 13,835,348 / 15,545,018 / 1,710,092 | `[external]` 9.6%; `radial_shading_t` 8.7%; `pion_prof_on_rc_inc` 7.0%; `pion_rc_dec` 6.0%; `PdfFunction::eval_into` 4.7% | `Renderer::draw_soft_mask` (rc:other, 38.5% @ `packages/folio_render/src/soft_mask.pion:145`); `Renderer::draw_soft_mask` (rc:scope_drop, 38.5% @ `packages/folio_render/src/soft_mask.pion:58`) |
| `pdftc_900k_0907@1024` | 5 / 564 | 1315.3 / 1312.6 | 133.1 MB / 27267 KB | 3 / 41,395,894 / 43,135,879 / 1,740,407 | `sample_filter` 29.4%; `[external]` 23.9%; `pion_prof_on_rc_inc` 8.4%; `prepare_image_at_resolution` 5.7%; `pion_prof_on_rc_dec` 5.5% | `prepare_image_at_resolution` (rc:other, 33.8% @ `packages/folio_render/src/image_pixels.pion:309`); `prepare_image_at_resolution` (rc:scope_drop, 33.8% @ `packages/folio_render/src/image_pixels.pion:315`) |

### 6.2 Per-Scenario Top-20 Self CPU & Top Managed Allocations (`cpu,alloc`)

<details><summary><code>path_rendering_16@4096</code> — CPU+Alloc reps=80 (644 samples, 115 in <code>sha_block</code>), RC reps=5 (1,422,692 inc / 1,695,796 dec)</summary>

| # | Function (Self CPU Top 20) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `sha_block` | 17.86% (115) | 0.00% | 17.86% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 2 | `rect_render` | 17.24% (111) | 20.98% | 22.36% | `user` | `packages/sparse_strip/src/rect.pion:17` |
| 3 | `fine_fill_solid_bytes` | 11.49% (74) | 13.99% | 11.49% | `user` | `packages/sparse_strip/src/fine.pion:419` |
| 4 | `intersect` | 11.34% (73) | 13.80% | 12.11% | `user` | `packages/sparse_strip/src/clip.pion:141` |
| 5 | `[external]` | 4.97% (32) | 6.05% | 100.00% | `external` | `-` |
| 6 | `Fine::row_mask` | 4.81% (31) | 5.86% | 4.81% | `user` | `packages/sparse_strip/src/fine.pion:131` |
| 7 | `pion_simd_over_solid_mask_rgba8` | 4.66% (30) | 5.67% | 4.66% | `external` | `-` |
| 8 | `pion_rc_dec` | 2.95% (19) | 3.59% | 6.06% | `runtime_rc` | `-` |
| 9 | `fine_pack_bytes` | 2.48% (16) | 3.02% | 2.48% | `user` | `packages/sparse_strip/src/fine.pion:447` |
| 10 | `pion_prof_on_rc_inc` | 2.48% (16) | 3.02% | 2.48% | `runtime_std` | `-` |
| 11 | `pion_prof_on_rc_dec` | 2.33% (15) | 2.84% | 2.33% | `runtime_std` | `-` |
| 12 | `pion_prof_type_slot` | 1.86% (12) | 2.27% | 1.86% | `runtime_std` | `-` |
| 13 | `pion_destroy` | 1.71% (11) | 2.08% | 4.97% | `runtime_rc` | `-` |
| 14 | `pion_rc_inc` | 1.71% (11) | 2.08% | 1.71% | `runtime_rc` | `-` |
| 15 | `pion_prof_on_alloc` | 1.24% (8) | 1.51% | 2.95% | `runtime_std` | `-` |
| 16 | `pion_prof_on_retire` | 1.24% (8) | 1.51% | 1.55% | `runtime_std` | `-` |
| 17 | `strip_render` | 0.78% (5) | 0.95% | 0.78% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 18 | `pion_simd_fill_rgba8` | 0.78% (5) | 0.95% | 0.78% | `external` | `-` |
| 19 | `read_instruction` | 0.62% (4) | 0.76% | 4.35% | `user` | `packages/folio_syntax/src/content.pion:183` |
| 20 | `read_number_simple` | 0.62% (4) | 0.76% | 1.24% | `user` | `packages/folio_syntax/src/number.pion:140` |

| # | Top Managed Self Alloc Function | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `read_instruction` | 2,363,752 | 54,817 | `packages/folio_syntax/src/content.pion:183` |
| 2 | `number_from_parts` | 1,334,560 | 33,364 | `packages/folio_syntax/src/number.pion:123` |
| 3 | `Bucketer::reset` | 1,147,160 | 15,365 | `packages/sparse_strip/src/coarse.pion:430` |
| 4 | `read_operator` | 1,023,648 | 21,326 | `packages/folio_syntax/src/content.pion:230` |
| 5 | `Ctx::interpret` | 850,320 | 21,256 | `packages/folio_interpret/src/ops.pion:357` |
| 6 | `convert` | 782,656 | 15,284 | `packages/folio_interpret/src/content.pion:32` |
| 7 | `dispatch` | 755,040 | 15,233 | `packages/folio_syntax/src/content.pion:564` |
| 8 | `Ctx::fill_path_impl` | 674,576 | 12,038 | `packages/folio_interpret/src/ops.pion:198` |
| 9 | `intersect` | 589,264 | 6,174 | `packages/sparse_strip/src/clip.pion:141` |
| 10 | `KRect::abs` | 512,400 | 9,150 | `packages/sparse_strip/src/kurbo_geom.pion:542` |

</details>

<details><summary><code>page_rotation_90@4096</code> — CPU+Alloc reps=200 (112 samples, 28 in <code>sha_block</code>), RC reps=10 (253,088 inc / 290,237 dec)</summary>

| # | Function (Self CPU Top 20) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `sha_block` | 25.00% (28) | 0.00% | 25.00% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 2 | `fine_pack_bytes` | 24.11% (27) | 32.14% | 24.11% | `user` | `packages/sparse_strip/src/fine.pion:447` |
| 3 | `strip_render` | 8.04% (9) | 10.71% | 8.93% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 4 | `fine_fill_solid_bytes` | 6.25% (7) | 8.33% | 6.25% | `user` | `packages/sparse_strip/src/fine.pion:419` |
| 5 | `[external]` | 5.36% (6) | 7.14% | 100.00% | `external` | `-` |
| 6 | `intersect` | 4.46% (5) | 5.95% | 8.04% | `user` | `packages/sparse_strip/src/clip.pion:141` |
| 7 | `pion_simd_fill_rgba8` | 4.46% (5) | 5.95% | 4.46% | `external` | `-` |
| 8 | `Tiles::sort_tiles` | 3.57% (4) | 4.76% | 3.57% | `user` | `packages/sparse_strip/src/tile.pion:188` |
| 9 | `Fine::row_mask` | 2.68% (3) | 3.57% | 2.68% | `user` | `packages/sparse_strip/src/fine.pion:131` |
| 10 | `RowIter::next` | 2.68% (3) | 3.57% | 2.68% | `user` | `packages/sparse_strip/src/clip.pion:86` |
| 11 | `pion_prof_on_rc_inc` | 2.68% (3) | 3.57% | 2.68% | `runtime_std` | `-` |
| 12 | `pion_prof_on_rc_dec` | 1.79% (2) | 2.38% | 1.79% | `runtime_std` | `-` |
| 13 | `pion_rc_dec` | 1.79% (2) | 2.38% | 1.79% | `runtime_rc` | `-` |
| 14 | `pion_simd_over_solid_mask_rgba8` | 1.79% (2) | 2.38% | 1.79% | `external` | `-` |
| 15 | `LongBuf::reserve` | 0.89% (1) | 1.19% | 0.89% | `user` | `packages/sparse_strip/src/util.pion:324` |
| 16 | `pion_alloc_uninit` | 0.89% (1) | 1.19% | 5.36% | `runtime_mem` | `-` |
| 17 | `pion_arr_new` | 0.89% (1) | 1.19% | 2.68% | `runtime_std` | `-` |
| 18 | `Tiles::push_row_extents` | 0.89% (1) | 1.19% | 1.79% | `user` | `packages/sparse_strip/src/tile.pion:286` |
| 19 | `pion_prof_type_slot` | 0.89% (1) | 1.19% | 0.89% | `runtime_std` | `-` |
| 20 | `pion_slab_alloc_slow` | 0.89% (1) | 1.19% | 0.89% | `runtime_mem` | `-` |

| # | Top Managed Self Alloc Function | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `Bucketer::reset` | 1,677,648 | 22,472 | `packages/sparse_strip/src/coarse.pion:430` |
| 2 | `read_instruction` | 232,696 | 5,506 | `packages/folio_syntax/src/content.pion:183` |
| 3 | `number_from_parts` | 158,000 | 3,950 | `packages/folio_syntax/src/number.pion:123` |
| 4 | `read_operator` | 74,736 | 1,557 | `packages/folio_syntax/src/content.pion:230` |
| 5 | `convert` | 70,256 | 1,185 | `packages/folio_interpret/src/content.pion:32` |
| 6 | `dispatch` | 69,472 | 1,185 | `packages/folio_syntax/src/content.pion:564` |
| 7 | `Ctx::interpret` | 63,728 | 1,588 | `packages/folio_interpret/src/ops.pion:357` |
| 8 | `n6` | 34,080 | 426 | `packages/folio_syntax/src/content.pion:511` |
| 9 | `GState::copy` | 33,288 | 493 | `packages/folio_interpret/src/state.pion:102` |
| 10 | `intersect` | 29,592 | 402 | `packages/sparse_strip/src/clip.pion:141` |

</details>

<details><summary><code>integration_coat_of_arms@4096</code> — CPU+Alloc reps=30 (875 samples, 106 in <code>sha_block</code>), RC reps=5 (8,730,541 inc / 10,197,716 dec)</summary>

| # | Function (Self CPU Top 20) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `strip_render` | 28.00% (245) | 31.86% | 31.31% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 2 | `sha_block` | 12.11% (106) | 0.00% | 12.11% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 3 | `Tiles::sort_tiles` | 5.83% (51) | 6.63% | 5.83% | `user` | `packages/sparse_strip/src/tile.pion:188` |
| 4 | `[external]` | 5.37% (47) | 6.11% | 100.00% | `external` | `-` |
| 5 | `fine_pack_bytes` | 4.69% (41) | 5.33% | 4.69% | `user` | `packages/sparse_strip/src/fine.pion:447` |
| 6 | `pion_prof_on_rc_inc` | 4.34% (38) | 4.94% | 4.34% | `runtime_std` | `-` |
| 7 | `pion_prof_on_rc_dec` | 4.00% (35) | 4.55% | 4.00% | `runtime_std` | `-` |
| 8 | `pion_rc_dec` | 2.40% (21) | 2.73% | 6.51% | `runtime_rc` | `-` |
| 9 | `Fine::row_mask` | 2.17% (19) | 2.47% | 2.17% | `user` | `packages/sparse_strip/src/fine.pion:131` |
| 10 | `pion_simd_fill_rgba8` | 2.06% (18) | 2.34% | 2.06% | `external` | `-` |
| 11 | `pion_prof_on_retire` | 1.94% (17) | 2.21% | 2.51% | `runtime_std` | `-` |
| 12 | `pion_prof_type_slot` | 1.83% (16) | 2.08% | 1.83% | `runtime_std` | `-` |
| 13 | `LongBuf::push` | 1.60% (14) | 1.82% | 1.60% | `user` | `packages/sparse_strip/src/util.pion:314` |
| 14 | `Tiles::push_row_extents` | 1.60% (14) | 1.82% | 2.86% | `user` | `packages/sparse_strip/src/tile.pion:286` |
| 15 | `pion_simd_over_solid_mask_rgba8` | 1.60% (14) | 1.82% | 1.60% | `external` | `-` |
| 16 | `pion_prof_on_alloc` | 1.49% (13) | 1.69% | 3.31% | `runtime_std` | `-` |
| 17 | `Tiles::make_tiles` | 1.37% (12) | 1.56% | 4.34% | `user` | `packages/sparse_strip/src/tile.pion:325` |
| 18 | `read_number_simple` | 1.14% (10) | 1.30% | 2.29% | `user` | `packages/folio_syntax/src/number.pion:140` |
| 19 | `ko_eval_err` | 1.03% (9) | 1.17% | 1.03% | `user` | `packages/sparse_strip/src/kurbo_offset.pion:381` |
| 20 | `pion_rc_inc` | 1.03% (9) | 1.17% | 1.03% | `runtime_rc` | `-` |

| # | Top Managed Self Alloc Function | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `read_instruction` | 6,114,536 | 146,927 | `packages/folio_syntax/src/content.pion:183` |
| 2 | `number_from_parts` | 5,818,040 | 145,451 | `packages/folio_syntax/src/number.pion:123` |
| 3 | `convert` | 2,120,968 | 29,394 | `packages/folio_interpret/src/content.pion:32` |
| 4 | `n6` | 1,733,840 | 21,673 | `packages/folio_syntax/src/content.pion:511` |
| 5 | `dispatch` | 1,693,520 | 23,658 | `packages/folio_syntax/src/content.pion:564` |
| 6 | `read_operator` | 1,671,936 | 34,832 | `packages/folio_syntax/src/content.pion:230` |
| 7 | `KCubicBez::tangents` | 1,217,520 | 30,438 | `packages/sparse_strip/src/kurbo_curves.pion:568` |
| 8 | `Ctx::interpret` | 1,187,360 | 29,682 | `packages/folio_interpret/src/ops.pion:357` |
| 9 | `ks_stroke_undashed` | 893,160 | 15,217 | `packages/sparse_strip/src/kurbo_stroke.pion:235` |
| 10 | `kurbo_offset_cubic_with` | 811,880 | 20,297 | `packages/sparse_strip/src/kurbo_offset.pion:194` |

</details>

<details><summary><code>fireworks@1024</code> — CPU+Alloc reps=15 (770 samples, 0 in <code>sha_block</code>), RC reps=3 (13,835,348 inc / 15,545,018 dec)</summary>

| # | Function (Self CPU Top 20) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `[external]` | 9.61% (74) | 9.61% | 100.00% | `external` | `-` |
| 2 | `radial_shading_t` | 8.70% (67) | 8.70% | 8.70% | `user` | `packages/folio_render/src/shading.pion:279` |
| 3 | `pion_prof_on_rc_inc` | 7.01% (54) | 7.01% | 7.01% | `runtime_std` | `-` |
| 4 | `pion_rc_dec` | 5.97% (46) | 5.97% | 10.13% | `runtime_rc` | `-` |
| 5 | `PdfFunction::eval_into` | 4.68% (36) | 4.68% | 6.75% | `user` | `packages/folio_render/src/pdf_function.pion:269` |
| 6 | `compose_blend_channel` | 4.55% (35) | 4.55% | 4.55% | `user` | `packages/sparse_strip/src/blend.pion:214` |
| 7 | `PdfShading::analytic_rgba` | 3.90% (30) | 3.90% | 25.45% | `user` | `packages/folio_render/src/shading.pion:323` |
| 8 | `pion_prof_on_rc_dec` | 3.90% (30) | 3.90% | 3.90% | `runtime_std` | `-` |
| 9 | `Renderer::draw_soft_mask` | 3.77% (29) | 3.77% | 59.35% | `user` | `packages/folio_render/src/soft_mask.pion:109` |
| 10 | `ShadingTexture::set` | 3.38% (26) | 3.38% | 3.38% | `user` | `packages/folio_render/src/shading_texture.pion:44` |
| 11 | `Fine::sampled_fill` | 2.86% (22) | 2.86% | 23.25% | `user` | `packages/sparse_strip/src/sampled_paint.pion:130` |
| 12 | `pion_prof_type_slot` | 2.47% (19) | 2.47% | 2.47% | `runtime_std` | `-` |
| 13 | `strip_render` | 1.82% (14) | 1.82% | 1.95% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 14 | `f32_lerp` | 1.69% (13) | 1.69% | 1.69% | `user` | `packages/icc/src/clut.pion:172` |
| 15 | `vector_f32_to_u8` | 1.56% (12) | 1.56% | 1.56% | `user` | `packages/folio_render/src/vector_color.pion:67` |
| 16 | `ImagePaint::pixel` | 1.56% (12) | 1.56% | 1.56% | `user` | `packages/sparse_strip/src/image_sampler.pion:117` |
| 17 | `pion_prof_on_alloc` | 1.56% (12) | 1.56% | 5.06% | `runtime_std` | `-` |
| 18 | `pion_rc_inc` | 1.56% (12) | 1.56% | 1.56% | `runtime_rc` | `-` |
| 19 | `sample_byte` | 1.43% (11) | 1.43% | 1.43% | `user` | `packages/folio_render/src/image_color.pion:224` |
| 20 | `div_255` | 1.30% (10) | 1.30% | 1.30% | `user` | `packages/sparse_strip/src/blend.pion:31` |

| # | Top Managed Self Alloc Function | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `Fine::sampled_fill` | 17,506,160 | 312,610 | `packages/sparse_strip/src/sampled_paint.pion:130` |
| 2 | `eval_mft_sample` | 3,758,400 | 78,300 | `packages/icc/src/clut.pion:847` |
| 3 | `number_from_parts` | 741,400 | 18,535 | `packages/folio_syntax/src/number.pion:123` |
| 4 | `read_instruction` | 682,136 | 15,932 | `packages/folio_syntax/src/content.pion:183` |
| 5 | `GradientCursor::next` | 529,704 | 9,459 | `packages/sparse_strip/src/gradient_sampler.pion:213` |
| 6 | `FunctionScratch::new` | 375,032 | 6,511 | `packages/folio_render/src/pdf_function.pion:213` |
| 7 | `read_operator` | 262,656 | 5,472 | `packages/folio_syntax/src/content.pion:230` |
| 8 | `Bucketer::reset` | 242,760 | 3,254 | `packages/sparse_strip/src/coarse.pion:430` |
| 9 | `Ctx::interpret` | 230,832 | 5,748 | `packages/folio_interpret/src/ops.pion:357` |
| 10 | `convert` | 226,312 | 4,211 | `packages/folio_interpret/src/content.pion:32` |

</details>

<details><summary><code>pdftc_900k_0907@1024</code> — CPU+Alloc reps=5 (564 samples, 3 in <code>sha_block</code>), RC reps=3 (41,395,894 inc / 43,135,879 dec)</summary>

| # | Function (Self CPU Top 20) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `sample_filter` | 29.26% (165) | 29.41% | 29.26% | `user` | `packages/folio_render/src/image_resample.pion:108` |
| 2 | `[external]` | 23.76% (134) | 23.89% | 100.00% | `external` | `-` |
| 3 | `pion_prof_on_rc_inc` | 8.33% (47) | 8.38% | 8.33% | `runtime_std` | `-` |
| 4 | `prepare_image_at_resolution` | 5.67% (32) | 5.70% | 34.40% | `user` | `packages/folio_render/src/image_pixels.pion:224` |
| 5 | `pion_prof_on_rc_dec` | 5.50% (31) | 5.53% | 5.50% | `runtime_std` | `-` |
| 6 | `pion_rc_dec` | 4.43% (25) | 4.46% | 12.06% | `runtime_rc` | `-` |
| 7 | `read_sample_bits` | 3.19% (18) | 3.21% | 3.19% | `user` | `packages/folio_render/src/pdf_function.pion:184` |
| 8 | `pion_rc_inc` | 2.13% (12) | 2.14% | 2.13% | `runtime_rc` | `-` |
| 9 | `hermite_filters` | 1.60% (9) | 1.60% | 6.21% | `user` | `packages/folio_render/src/image_resample.pion:60` |
| 10 | `ImagePaint::pixel` | 1.60% (9) | 1.60% | 1.60% | `user` | `packages/sparse_strip/src/image_sampler.pion:117` |
| 11 | `normalize_hermite` | 1.42% (8) | 1.43% | 3.55% | `user` | `packages/folio_render/src/image_resample.pion:22` |
| 12 | `JpegFrame::finish` | 1.24% (7) | 1.25% | 2.13% | `user` | `packages/jpeg/src/color.pion:1` |
| 13 | `inflate_copy_overlap` | 1.24% (7) | 1.25% | 1.24% | `user` | `packages/flate/src/inflate.pion:257` |
| 14 | `closure#37be20be_0` | 0.71% (4) | 0.71% | 0.71% | `user` | `packages/folio_render/src/image_resample.pion:43` |
| 15 | `adler32_update_slice` | 0.71% (4) | 0.71% | 0.71% | `user` | `packages/flate/src/checksum.pion:127` |
| 16 | `rs_insert_tail` | 0.71% (4) | 0.71% | 1.42% | `user` | `packages/folio_render/src/rust_sort.pion:186` |
| 17 | `pion_prof_record_stack` | 0.71% (4) | 0.71% | 0.71% | `runtime_std` | `-` |
| 18 | `resample_image_vertical` | 0.53% (3) | 0.53% | 22.87% | `user` | `packages/folio_render/src/image_resample.pion:118` |
| 19 | `closure#8fc97e58_0` | 0.53% (3) | 0.53% | 0.53% | `user` | `packages/jpeg/src/upsample.pion:16` |
| 20 | `sha_block` | 0.53% (3) | 0.00% | 0.53% | `user` | `packages/folio/cli/src/sha256.pion:16` |

| # | Top Managed Self Alloc Function | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `normalize_hermite` | 3,545,256 | 69,271 | `packages/folio_render/src/image_resample.pion:22` |
| 2 | `hermite_filters` | 1,951,392 | 48,650 | `packages/folio_render/src/image_resample.pion:60` |
| 3 | `number_from_parts` | 236,640 | 5,916 | `packages/folio_syntax/src/number.pion:123` |
| 4 | `ImagePaint::cursor` | 142,576 | 2,546 | `packages/sparse_strip/src/image_sampler.pion:292` |
| 5 | `read_instruction` | 134,944 | 3,092 | `packages/folio_syntax/src/content.pion:183` |
| 6 | `KBezPath::bounding_box` | 119,448 | 2,133 | `packages/sparse_strip/src/kurbo_geom.pion:1008` |
| 7 | `KRect::abs` | 108,192 | 1,932 | `packages/sparse_strip/src/kurbo_geom.pion:542` |
| 8 | `read_int_in` | 107,160 | 2,679 | `packages/folio_syntax/src/number.pion:334` |
| 9 | `Renderer::fill_cached_glyph` | 102,248 | 1,782 | `packages/folio_render/src/glyph.pion:169` |
| 10 | `read_object` | 75,440 | 1,886 | `packages/folio_syntax/src/object.pion:302` |

</details>

### 6.3 Root-Cause Classification: Pion Compiler/QBE/ARC vs Folio Algo/Alloc

**Pion Language / QBE / ARC Compiler & Runtime Bottlenecks (for `AFK-surf/pion`)**:
1. **Non-escaping local field-handle aliases emit full `rc:other` + `rc:scope_drop` pairs inside inner pixel/tile loops**:
   - `rect_render` (`packages/sparse_strip/src/rect.pion:54`, `let d = alphas.data`): **56.72%** (`884,470 + 884,470` of `3.12M` sited ops) of all RC traffic in `path_rendering_16@4096`.
   - `strip_render` (`packages/sparse_strip/src/strip.pion:251`, `let ad = alphas.data`): **14.08%** (`1.33M + 1.33M`) in `integration_coat_of_arms@4096` and **17.40%** in `page_rotation_90@4096`.
   - `Renderer::draw_soft_mask` (`packages/folio_render/src/soft_mask.pion:145` & `:58`, per-pixel call `mask_luminance(bytes, i)`): **77.04%** (`11.32M + 11.32M` of `29.38M` ops in 3 reps) of all RC traffic in `fireworks@1024`.
   - `prepare_image_at_resolution` (`packages/folio_render/src/image_pixels.pion:309,315`): **67.70%** (`28.61M + 28.61M` of `84.53M` ops in 3 reps -> `~19M` inc+dec pairs per single render!) in `pdftc_900k_0907@1024`.
2. **Scalar / QBE `arm64` lowering vs LLVM SLP/NEON auto-vectorization & small struct return boxing**:
   - Even manually unrolled 4x `i64` memory fill/copy loops (`fine_pack_bytes` = **32.14%** ex-`sha_block` CPU in `page_rotation_90@4096`; `fine_fill_solid_bytes` = **13.99%** in `path_rendering_16@4096`), `rect_render` (**20.98%**), `strip_render` (**31.86%** in `integration_coat_of_arms@4096`), and 4-tap `sample_filter` (**29.41%** in `pdftc_900k_0907@1024`) execute as scalar GPR instructions under QBE arm64 instead of 128-bit NEON vector loads/stores (`ldp`/`stp q*`) and NEON dot-product/multiply-add (`mla`/`umlal`). Meanwhile hand-written C NEON kernels (`pion_simd_over_solid_mask_rgba8`, `pion_simd_fill_rgba8`) stay at `1–6%`.
   - Heap-boxed small return tuples / `Option` wrappers and per-parse AST objects (`Fine::sampled_fill` in `sampled_paint.pion:130`: **17.51 MB / 312,610 allocs** across 15 reps of `fireworks@1024`; `read_instruction` + `number_from_parts`: **11.93 MB** self alloc across 30 reps of `coat_of_arms@4096`) create sustained ARC retain/release/destroy pressure (`1.71M–1.74M` heap frees in just 3–5 renders).
3. **Profiling instrumentation share note**: `--profile=cpu,alloc` adds `pion_prof_on_rc_inc/dec/type_slot/on_alloc/on_retire` accounting for ~`9–19%` of profiled samples (excluded in `--release` runtime), while actual `--release` RC overhead tracks un-elided `rc_inc`/`rc_dec` volume above.

**Folio Application / Library Bottlenecks (actionable in `AFK-surf/pion-packages`)**:
1. **Hermite resampling filter allocation & inner-loop re-fetching (`pdftc_900k_0907@1024`)**: `normalize_hermite` + `hermite_filters` (`image_resample.pion:22,60`) allocate `5.50 MB` (`117,921` arrays) per 5 renders, and `resample_image_horizontal` (`:138`) re-indexes `filters[x]` inside the `y * x` loop; `sample_filter` computes Q15 taps in scalar Pion instead of a C SIMD kernel.
2. **Soft-mask & pixel-conversion helper calls (`fireworks@1024`, `image_pixels.pion`)**: replacing per-pixel `mask_luminance(bytes, i)` calls with a `Ptr` scan / C helper and caching `fixed_array_data_ptr(...)` or hoisting buffer pointers eliminates millions of per-pixel RC pairs immediately even before compiler borrow inference.
3. **`sparse_strip` inner-loop handle hoisting & `Bucketer::reset` reuse**: hoisting `fixed_array_data_ptr(alphas.data)` above `while` / `for` loops in `rect.pion:54` and `strip.pion:251`, and clearing instead of reallocating scratch in `Bucketer::reset` (`coarse.pion:430`, `1.68 MB` in `page_rotation_90@4096`) directly remove hot-loop RC and heap allocs.
4. **Raster / Image / Type 1 decoders (`8x–22x` slower on arm64/x86_64)**: `pdfjs_cmykjpeg` (`22.56x` arm64 / `6.75x` x86_64), `image_rgb8_jpg` (`15.31x` / `4.79x`), `image_ccit_3` (`14.18x` / `12.76x`), `image_jbig2_2` (`9.35x` / `10.09x`), and `font_type1_10` (`8.27x` / `5.00x`) reflect scalar bit-decoding and color-conversion loops lacking SIMD fast paths.

## 7. Reproducible Raw Archives & Hygiene Checklist

- Wasm32 + Linux `x86_64` paired samples (15 W1 Wasm + 46 Native): [`w4-5222e4f0-linux-samples.tsv.gz`](./w4-5222e4f0-linux-samples.tsv.gz)
- Linux `x86_64` 46-scenario SHA256 & `same_output` classification: [`w4-5222e4f0-linux-native46.tsv`](./w4-5222e4f0-linux-native46.tsv)
- `313` custom PDFs Wasm32 linear memory pages (`@256` & `@1024`): [`w4-5222e4f0-custom-mem.tsv.gz`](./w4-5222e4f0-custom-mem.tsv.gz)
- macOS `arm64` (`apple-m5-max`) paired samples (46 scenarios): [`w4-5222e4f0-mac-samples.tsv.gz`](./w4-5222e4f0-mac-samples.tsv.gz)
- macOS `arm64` 46-scenario SHA256 & `same_output` classification: [`w4-5222e4f0-mac-native46.tsv`](./w4-5222e4f0-mac-native46.tsv)
- Hygiene fixes landed in the same PR: committed `packages/jbig2/bench/rust/Cargo.lock`, added `predictor_huge_columns_does_not_oom` in `packages/folio_syntax/folio_syntax_test.pion`, and scrubbed remaining internal hostnames in `packages/folio/bench/reports/*.md`.
