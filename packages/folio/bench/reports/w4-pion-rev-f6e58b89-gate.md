# Folio W4 `PION_REV` Upgrade (`pion@f6e58b89`) & Gate Benchmark Report

- **Repository base**: `AFK-surf/pion-packages` `main` @ `f539fd9f81ef15626d640d5b3b3ed9e544ae56d6`
- **Toolchain target**: `AFK-surf/pion` @ `f6e58b89b9b37f135fb1562fc6134193d285dbaa` (Track 2A Wasm32 4 KiB coalescing huge-block allocator + Track 2B Native `libpionrt_simd.a` / `ptr_*` / scalar leaf inline)
- **Rust oracle baseline**: Frozen CI `pdf-worker.wasm` (`ci-pdf-worker.wasm`, SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`) and Native `-O3` (`folio-rust-oracle-o3`, SHA-256 `06049362a75443f784d5cb4852b372da13e69404376e7bd71f2d95bd07b0a5d6`)
- **Reproducible sample archives (checked into this directory)**:
  - [`w4-f6e58b89-samples.tsv.gz`](./w4-f6e58b89-samples.tsv.gz) (`22,017 B`, SHA-256 `9a4e1bccb81c7c5fd1a7009d68208d0492097c104fea12c20f8dc2221b95e4c8`): per-round raw nanosecond timings & Wasm pages across all `15` Wasm32 W1 cells and `46` Native `-O3` scenarios.
  - [`w4-f6e58b89-native46.tsv`](./w4-f6e58b89-native46.tsv): per-cell RGBA SHA-256 comparison across all `46` Native scenarios (`34` byte-identical + `12` Rust `-O3` FMA divergences).
  - [`w4-f6e58b89-custom-mem.tsv.gz`](./w4-f6e58b89-custom-mem.tsv.gz) (`5,225 B`, SHA-256 `d9f48e07c24478af3103c145e6d140dc7fccb136143f0c27fa8a28bfd8125404`): `313` renderable custom PDFs × `256/1024 px` memory pages plus `no-wasm-opt` instance-memoized `256 px` cold comparison.
- **Parallel `#74` baseline caveat (`folio_render.pion:226` CMap bundle)**: On `f539fd9`, every render call decompresses the ~1.9 MB `folio_cmaps::bundle()`, adding `~6–11 ms` Native / `~25–35 ms` Wasm32 repeated-render CPU tax (`71.7%` cumulative CPU on `cropbox_rotate_2page@256`). However, as verified by Astra's `no-wasm-opt` single-instance memoization test (`312/313` PDFs unchanged at `256 px`, only `shading_mesh_same_dict.pdf` changed `60 -> 82` pages), **instance-level lazy caching eliminates the repeated-render CPU tax only — fresh per-PDF Worker cold memory peaks remain unchanged unless CMap decompression itself is made on-demand / skipped for CMap-free pages**. `folio_render/` is unmodified in this change.

---

## 1. Toolchain Upgrade, CI Gates & 0-FMA Correctness

- **CI upgrade (`.github/workflows/ci.yml`)**:
  - Updated `PION_REV` to `f6e58b89b9b37f135fb1562fc6134193d285dbaa` and compiler cache key to `pionc-${{ runner.os }}-${{ runner.arch }}-${{ env.PION_REV }}-v2` in `ci` and `pq-interop`.
  - Updated `Bootstrap pionc (seed -> Stage 1)` to build runtime archives via `sh "$P/scripts/build-runtime.sh" --out-dir "$O" --cli`, link `pionc0` against `$O/libpionrt_cli.a`, export `$O/libpionrt_simd.a` into `$PION_OUT/`, and enforce `test -f "$PION_OUT/libpionrt_simd.a"` in `Set up pionc`.
- **Full CI gate verification (Linux x86_64, `pvg-office-1`)**:
  - `check_native_sources.py`, `gen_catalog.py --check`, `check_fixture_budget.py`, `check_folio_deps.py`, `test_folio_checks.py` (`84` bench tests + `15` cli/bench tests), `fmt --check .`, `check --json .` (`ok=true, diagnostics=0`): **PASS**.
  - `pionc test --only-pkg --jobs 4 --json .`: **`132` packages, `7,518/7,518` tests passed (`0` failed, `0` deps skipped)**.
  - `wasm32` smoke builds: **`131` modules built (`0` failures)**.
  - `ct_ssa_check.py` (native + wasm32) & `check_folio_red.sh` (`red packages=0, tests=0, failed=0`): **PASS**.
  - `packages/folio/worker/build.sh` + `test_abi.mjs`: **`pdf-worker ABI v1 contract passed`**.
- **Native SIMD linkage & 0-FMA invariant**:
  - `nm` on `folio-cli` confirmed all 5 `libpionrt_simd.a` kernels linked: `pion_simd_fill_rgba8`, `pion_simd_over_mask_rgba8`, `pion_simd_over_rgba8`, `pion_simd_over_solid_mask_rgba8`, `pion_simd_over_solid_rgba8`.
  - `objdump -d folio-cli` FMA instruction count: **`0`**.
- **Folio cross-target & pixel parity (`201` manifest scenarios + `638` custom runs)**:
  - `folio-cli` (Native + `libpionrt_simd.a`) vs `folio-cli.wasm` (Wasm32) across all `201` manifest rows: **`0` diffs** (`195 ok`, `3 partial:unsupported` on `pdfjs_freeculture` p0 @ `256/1024/4096`, `3 error:open_failed:Decryption` on `password_encrypted_aes_128`).
  - `pdf-worker.wasm` vs frozen `wasm32-simd128.tsv` golden: **`195/195` `ok` exact match (`0` diffs)**, **`3/3` expected errors match**, and **`3/3` `partial:unsupported:image-icc-rgb-in-place`** on `pdfjs_freeculture` p0 (`run_wasm.mjs` maps error frames generically).
  - `hayro` custom corpus (`319` PDFs × `256, 1024 px` = `638` runs vs frozen `ci-pdf-worker.wasm`): **`612 match`, `14 partial`, `12 expected_error` (`0 OK_DIFFERS`, `0 STATUS_CHANGED`, `0 RUN_FAILED`)**, and **`0` diffs** between Native `folio-cli` and Wasm32 `folio-cli.wasm` across all `638` runs.

---

## 2. Wasm32 Binary Size (`pdf-worker.wasm`, `wasm-opt -Oz --enable-simd`)

| Artifact / Compression | Frozen Rust CI (`2a1daba9`) | Folio W4 (`a32cd01e`) | Delta | % Change |
|---|---:|---:|---:|---:|
| Raw `.wasm` | 3,101,793 B (3,101.79 KB / 2.96 MiB) | 1,977,996 B (1,978.00 KB / 1.89 MiB) | -1,123,797 B (-1,123.80 KB / -1.07 MiB) | **-36.23%** |
| `gzip -9n` | 1,489,246 B (1,489.25 KB / 1.42 MiB) | 1,014,657 B (1,014.66 KB / 0.97 MiB) | -474,589 B (-474.59 KB / -0.45 MiB) | **-31.87%** |
| `brotli -11` | 1,243,890 B (1,243.89 KB / 1.19 MiB) | 894,598 B (894.60 KB / 0.85 MiB) | -349,292 B (-349.29 KB / -0.33 MiB) | **-28.08%** |

- **W4 `pdf-worker.wasm` section breakdown**: `code` payload `886,675 B` (`886.68 KB`, `1,308` functions, `44.83%` of file) vs Rust CI `1,916,695 B` (`4,084` functions, `-53.74%`); `data` payload `1,087,673 B` (`1,087.67 KB`, `554` segments, `54.99%` of file; mostly compressed ICC/CMap tables) vs Rust CI `1,178,033 B` (`-7.67%`).

---

## 3. Wasm32 Linear Memory High-Water Mark (64 KiB Pages)

- Initial memory pages: Rust CI Worker `35` pages (`2.19 MiB`), Folio W4 Worker `36` pages (`2.25 MiB`).
- **Measurement scope & attribution**: Figures below are raw observed peak `memory.buffer.byteLength / 65536` values on the current candidate (`pion-packages@f539fd9` + `pion@f6e58b89`, Track 2A) compared against frozen Rust CI Worker without a pre-Track-2A control build; hence win counts (`259 < Rust / 1 ==` at `1024 px`) measure the current candidate vs Rust rather than isolating Track 2A's standalone delta.
- **Cold memory vs repeated CPU tax (`#74` CMap bundle)**: Every fresh Worker instance still calls `folio_cmaps::bundle()` on its first `render()`. Because Astra's fresh-instance comparison confirmed instance-level caching leaves **`312/313`** PDF cold peaks unchanged (`256 px` under `no-wasm-opt`), reducing first-render cold pages requires **on-demand / per-CMap lazy decompression** (not eager whole-bundle decoding on pages without CMap lookups), whereas single-instance caching fixes repeated-render CPU tax.

### 3.1 W1 15-Cell Peak Linear Memory

| Case | Page | Edge | Rust Worker (pages / MiB) | Folio CLI Wasm (pages / MiB) | Folio Worker (pages / MiB) | Worker vs Rust (pages / MiB) | % Delta |
|---|---:|---:|---:|---:|---:|---:|---:|
| `vector_paths` | 0 | 256 | 48 (3.00) | 54 (3.38) | 54 (3.38) | +6 (+0.38) | +12.50% |
| `vector_paths` | 0 | 1024 | 147 (9.19) | 162 (10.12) | 109 (6.81) | -38 (-2.38) | -25.85% |
| `vector_paths` | 0 | 4096 | 887 (55.44) | 907 (56.69) | 485 (30.31) | -402 (-25.12) | -45.32% |
| `path_rendering_16` | 0 | 256 | 53 (3.31) | 81 (5.06) | 81 (5.06) | +28 (+1.75) | +52.83% |
| `path_rendering_16` | 0 | 1024 | 171 (10.69) | 178 (11.12) | 128 (8.00) | -43 (-2.69) | -25.15% |
| `path_rendering_16` | 0 | 4096 | 1756 (109.75) | 1738 (108.62) | 946 (59.12) | -810 (-50.62) | -46.13% |
| `integration_coat_of_arms` | 0 | 256 | 75 (4.69) | 100 (6.25) | 100 (6.25) | +25 (+1.56) | +33.33% |
| `integration_coat_of_arms` | 0 | 1024 | 207 (12.94) | 227 (14.19) | 174 (10.88) | -33 (-2.06) | -15.94% |
| `integration_coat_of_arms` | 0 | 4096 | 1902 (118.88) | 1964 (122.75) | 1118 (69.88) | -784 (-49.00) | -41.22% |
| `page_rotation_90` | 0 | 256 | 46 (2.88) | 81 (5.06) | 81 (5.06) | +35 (+2.19) | +76.09% |
| `page_rotation_90` | 0 | 1024 | 126 (7.88) | 141 (8.81) | 98 (6.12) | -28 (-1.75) | -22.22% |
| `page_rotation_90` | 0 | 4096 | 509 (31.81) | 529 (33.06) | 296 (18.50) | -213 (-13.31) | -41.85% |
| `cropbox_rotate_2page` | 1 | 256 | 42 (2.62) | 81 (5.06) | 54 (3.38) | +12 (+0.75) | +28.57% |
| `cropbox_rotate_2page` | 1 | 1024 | 94 (5.88) | 110 (6.88) | 81 (5.06) | -13 (-0.81) | -13.83% |
| `cropbox_rotate_2page` | 1 | 4096 | 150 (9.38) | 166 (10.38) | 110 (6.88) | -40 (-2.50) | -26.67% |

- At `1024 px` and `4096 px`, the candidate Worker uses **fewer pages than Rust CI Worker on `10/10` W1 cells** (`-13.83%` to `-46.13%`), notably `integration_coat_of_arms@1024`: `174 vs 207` (`-33` pages / `-2.06 MiB`, `-15.94%`) and `integration_coat_of_arms@4096`: `1,118 vs 1,902` (`-784` pages / `-49.00 MiB`, `-41.22%`).
- At `256 px`, all `5/5` W1 cells are `54`, `81`, or `100` pages vs Rust `42–75` (`coat_of_arms@256`: `100 vs 75`, `+25` pages / `+1.56 MiB`, `+33.33%`), reflecting the initial 1.9 MB CMap bundle decode footprint plus `min(cur_pages >>> 1, 32)` growth steps (`36 -> 54 -> 81 -> 100`).

### 3.2 Full 313 Renderable Custom PDFs (`pdf-worker.wasm` vs Frozen Rust CI Worker)

| Resolution | PDFs (`ok` + `partial`) | Folio `< Rust` | `== Rust` | Folio `> Rust` | Excess `1..58p` | Excess `> 58p` | Total Rust (pages / MiB) | Total Folio (pages / MiB) | Net Delta (pages / MiB / %) | Median Ratio |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 256 px | 313 (306+7) | 5 | 0 | 308 | 291 | 17 | 18,527 (1,157.94) | 26,928 (1,683.00) | +8,401 (+525.06 / +45.34%) | 1.36x |
| 1024 px | 313 (306+7) | 259 | 1 | 53 | 42 | 11 | 55,915 (3,494.69) | 43,661 (2,728.81) | -12,254 (-765.88 / -21.92%) | 0.79x |

#### All Custom PDFs Exceeding Rust Worker by `> 58` Pages (`> 3.62 MiB`, Top Outliers)

**At `256 px` (17/313 PDFs):**

| PDF | Expected Status | Rust (pages / MiB) | Folio (pages / MiB) | Excess (pages / MiB) | % Delta |
|---|---|---:|---:|---:|---:|
| `flate_predictor_bpc_1.pdf` | `partial:unsupported` | 1142 (71.38) | 1693 (105.81) | +551 (+34.44) | +48.2% |
| `pdftc_900k_0907.pdf` | `ok` | 127 (7.94) | 421 (26.31) | +294 (+18.38) | +231.5% |
| `tile_clamp_bug.pdf` | `ok` | 129 (8.06) | 405 (25.31) | +276 (+17.25) | +214.0% |
| `image_jbig2_crash.pdf` | `ok` | 135 (8.44) | 401 (25.06) | +266 (+16.62) | +197.0% |
| `image_inline_8.pdf` | `ok` | 62 (3.88) | 181 (11.31) | +119 (+7.44) | +191.9% |
| `issue_stream_abbreviations.pdf` | `ok` | 64 (4.00) | 181 (11.31) | +117 (+7.31) | +182.8% |
| `stream_jpx_6.pdf` | `ok` | 136 (8.50) | 253 (15.81) | +117 (+7.31) | +86.0% |
| `issue_missing_jpeg_image.pdf` | `partial:unsupported` | 63 (3.94) | 176 (11.00) | +113 (+7.06) | +179.4% |
| `stream_flate_bpc_1.pdf` | `ok` | 74 (4.62) | 183 (11.44) | +109 (+6.81) | +147.3% |
| `pdftc_900k_1016_page_3.pdf` | `ok` | 90 (5.62) | 197 (12.31) | +107 (+6.69) | +118.9% |
| `fireworks.pdf` | `ok` | 86 (5.38) | 177 (11.06) | +91 (+5.69) | +105.8% |
| `filter_flate_1bit.pdf` | `ok` | 206 (12.88) | 282 (17.62) | +76 (+4.75) | +36.9% |
| `image_ccit_4.pdf` | `ok` | 141 (8.81) | 217 (13.56) | +76 (+4.75) | +53.9% |
| `filter_tiff_predictor_gray.pdf` | `ok` | 72 (4.50) | 147 (9.19) | +75 (+4.69) | +104.2% |
| `pdftc_900k_0584_page_1.pdf` | `ok` | 67 (4.19) | 142 (8.88) | +75 (+4.69) | +111.9% |
| `image_ccit_3.pdf` | `ok` | 94 (5.88) | 157 (9.81) | +63 (+3.94) | +67.0% |
| `color_space_indexed.pdf` | `ok` | 78 (4.88) | 138 (8.62) | +60 (+3.75) | +76.9% |

**At `1024 px` (11/313 PDFs):**

| PDF | Expected Status | Rust (pages / MiB) | Folio (pages / MiB) | Excess (pages / MiB) | % Delta |
|---|---|---:|---:|---:|---:|
| `fireworks.pdf` | `ok` | 261 (16.31) | 1158 (72.38) | +897 (+56.06) | +343.7% |
| `flate_predictor_bpc_1.pdf` | `partial:unsupported` | 1142 (71.38) | 1693 (105.81) | +551 (+34.44) | +48.2% |
| `image_jbig2_crash.pdf` | `ok` | 179 (11.19) | 485 (30.31) | +306 (+19.12) | +170.9% |
| `pdftc_900k_0907.pdf` | `ok` | 238 (14.88) | 495 (30.94) | +257 (+16.06) | +108.0% |
| `image_ccit_4.pdf` | `ok` | 154 (9.62) | 310 (19.38) | +156 (+9.75) | +101.3% |
| `filter_flate_1bit.pdf` | `ok` | 205 (12.81) | 341 (21.31) | +136 (+8.50) | +66.3% |
| `stream_flate_bpc_1.pdf` | `ok` | 196 (12.25) | 316 (19.75) | +120 (+7.50) | +61.2% |
| `tile_clamp_bug.pdf` | `ok` | 346 (21.62) | 437 (27.31) | +91 (+5.69) | +26.3% |
| `stream_jpx_6.pdf` | `ok` | 239 (14.94) | 328 (20.50) | +89 (+5.56) | +37.2% |
| `image_inline_5.pdf` | `ok` | 132 (8.25) | 213 (13.31) | +81 (+5.06) | +61.4% |
| `filter_tiff_predictor_gray.pdf` | `ok` | 71 (4.44) | 147 (9.19) | +76 (+4.75) | +107.0% |

- Across `313` renderable custom PDFs at `1024 px`, the candidate finishes at `<= Rust` on **`83.07%` (`260/313`: `259 lt / 1 eq`)**, saving **`12,254` pages (`-765.88 MiB`, `-21.92%`)** in aggregate against Rust CI Worker; `42/53` over-Rust entries sit within `1..58` pages (`<= 3.62 MiB`) and **`11/313`** exceed by `> 58` pages, driven by per-pixel allocation storms (`fireworks.pdf`, `pdftc_900k_0907.pdf`, `image_jbig2_crash.pdf`) and large `Bytes::concat`/`png_unfilter` buffers (`flate_predictor_bpc_1.pdf`) detailed in §6.

---

## 4. Wasm32 Single-Core Latency (Frozen Rust CI Worker vs Folio Worker)

- **Host & harness**: `pvg-office-2` (AMD Ryzen 7 PRO 8845HS, Linux x86_64, Node `v24.22.1`), pinned to `taskset -c 6`, `5` cold+steady rounds via `packages/folio/worker/bench_w1.py` (raw sample fixture: [`w4-f6e58b89-samples.tsv.gz`](./w4-f6e58b89-samples.tsv.gz)).
- **Gate distinction (`descriptive median < 1.00x` vs `aa_stats.paired UB95 <= 1.03x`)**: While two `4096 px` cells show descriptive medians below `1.00x` (`integration_coat_of_arms@4096` cold `0.97x`, `path_rendering_16@4096` steady `0.97x`), recomputing paired `t`-intervals via `aa_stats.paired` across the 5 rounds gives one-sided `UB95 = 1.176x` and `UB95 = 1.104x` respectively (both `> 1.03x`). **Neither Wasm32 `0.97x` cell passes the strict `UB95 <= 1.03x` paired CI gate.**

| Case | Page | Edge | Rust Cold ms | Folio Cold ms | Cold Med Ratio | Cold Paired Geo | Cold `UB95` | Rust Steady ms | Folio Steady ms | Steady Med Ratio | Steady Paired Geo | Steady `UB95` | Gate (`UB95<=1.03x`) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| `vector_paths` | 0 | 256 | 44.72 | 89.94 | 2.01x | 1.949x | 2.224x | 0.95 | 31.31 | 33.08x | 18.816x | 42.210x | FAIL (C=2.22, S=42.21) |
| `vector_paths` | 0 | 1024 | 56.22 | 119.02 | 2.12x | 1.741x | 2.079x | 8.40 | 37.75 | 4.50x | 3.847x | 5.884x | FAIL (C=2.08, S=5.88) |
| `vector_paths` | 0 | 4096 | 194.58 | 230.28 | 1.18x | 1.189x | 1.450x | 28.18 | 34.93 | 1.24x | 1.280x | 1.390x | FAIL (C=1.45, S=1.39) |
| `path_rendering_16` | 0 | 256 | 101.54 | 199.28 | 1.96x | 2.047x | 2.859x | 21.51 | 88.50 | 4.11x | 4.170x | 6.617x | FAIL (C=2.86, S=6.62) |
| `path_rendering_16` | 0 | 1024 | 150.66 | 272.21 | 1.81x | 1.803x | 1.962x | 22.62 | 72.65 | 3.21x | 3.105x | 3.625x | FAIL (C=1.96, S=3.62) |
| `path_rendering_16` | 0 | 4096 | 272.57 | 383.13 | 1.41x | 1.183x | 1.298x | 50.06 | 48.72 | 0.97x | 0.941x | 1.104x | FAIL (C=1.30, S=1.10) |
| `integration_coat_of_arms` | 0 | 256 | 163.68 | 344.33 | 2.10x | 2.213x | 2.539x | 43.65 | 58.02 | 1.33x | 1.137x | 1.370x | FAIL (C=2.54, S=1.37) |
| `integration_coat_of_arms` | 0 | 1024 | 172.44 | 332.56 | 1.93x | 1.754x | 2.028x | 37.74 | 66.86 | 1.77x | 1.647x | 1.777x | FAIL (C=2.03, S=1.78) |
| `integration_coat_of_arms` | 0 | 4096 | 549.54 | 534.46 | 0.97x | 0.965x | 1.176x | 139.58 | 155.94 | 1.12x | 1.128x | 1.305x | FAIL (C=1.18, S=1.30) |
| `page_rotation_90` | 0 | 256 | 54.64 | 114.68 | 2.10x | 2.180x | 2.479x | 1.16 | 44.77 | 38.73x | 19.815x | 38.226x | FAIL (C=2.48, S=38.23) |
| `page_rotation_90` | 0 | 1024 | 73.78 | 128.50 | 1.74x | 1.974x | 2.168x | 14.20 | 46.73 | 3.29x | 3.571x | 5.068x | FAIL (C=2.17, S=5.07) |
| `page_rotation_90` | 0 | 4096 | 144.77 | 161.49 | 1.12x | 1.111x | 1.182x | 25.47 | 51.15 | 2.01x | 1.918x | 2.541x | FAIL (C=1.18, S=2.54) |
| `cropbox_rotate_2page` | 1 | 256 | 44.29 | 105.66 | 2.39x | 2.418x | 2.725x | 2.06 | 25.28 | 12.29x | 7.753x | 9.984x | FAIL (C=2.73, S=9.98) |
| `cropbox_rotate_2page` | 1 | 1024 | 57.97 | 107.30 | 1.85x | 1.849x | 1.912x | 3.05 | 31.43 | 10.30x | 6.816x | 10.159x | FAIL (C=1.91, S=10.16) |
| `cropbox_rotate_2page` | 1 | 4096 | 66.90 | 120.43 | 1.80x | 1.634x | 2.050x | 3.71 | 32.21 | 8.69x | 7.202x | 9.772x | FAIL (C=2.05, S=9.77) |

- **Aggregates across W1 (15 cells)**:
  - Cold E2E: median **`1.85x`**, geomean **`1.71x`** (`256 px`: `2.10x`; `1024 px`: `1.85x`; `4096 px`: `1.18x`). `integration_coat_of_arms@4096` cold descriptive median is `0.97x` (`534.46 vs 549.54 ms`, paired geo `0.965x`), but `UB95 = 1.176x > 1.03x` (paired gate NOT passed).
  - Steady render: median **`3.29x`**, geomean **`4.13x`** (`256 px`: `12.29x`; `1024 px`: `3.29x`; `4096 px`: `1.24x`). `path_rendering_16@4096` steady descriptive median is `0.97x` (`48.72 vs 50.06 ms`, paired geo `0.941x`), but `UB95 = 1.104x > 1.03x` (paired gate NOT passed).
  - Repeat steady renders continue to pay `#74`'s `~25–35 ms` Wasm CMap decompression tax (`vector_paths@256`: `31.31 vs 0.95 ms`; `page_rotation_90@256`: `44.77 vs 1.16 ms`), inflating all `< 50 ms` Wasm ratios until process/instance CMap caching lands.

---

## 5. Native Linux x86_64 Single-Core Throughput vs Rust `-O3`

- **Host & harness**: `pvg-office-2` (AMD Ryzen 7 PRO 8845HS, `taskset -c 6`), interleaved `rust_o3` / `folio` (`libpionrt_simd.a` enabled, 0 FMA), `1` warmup + `5` timed rounds × `5` repeats across `46` scenarios (`15` W1 + `31` representative bucket scenarios; raw fixture [`w4-f6e58b89-samples.tsv.gz`](./w4-f6e58b89-samples.tsv.gz), RGBA check [`w4-f6e58b89-native46.tsv`](./w4-f6e58b89-native46.tsv)).
- **Output equivalence classification (`34` same-output gate vs `12` Rust `-O3` FMA diagnostic-only)**:
  - While Folio `folio-cli` (Native + `libpionrt_simd.a`, 0 FMA) matches Folio Wasm32 (`wasm32-simd128.tsv`) on **`46/46` (`201/201` overall)**, `folio-rust-oracle-o3` compiles with default x86_64 FMA contraction enabled and emits different RGBA digests on **`12/46`** scenarios (`vector_paths@1024/4096`, `integration_coat_of_arms@1024/4096`, `page_rotation_90@1024`, `font_type3_filled_glyphs@1024`, `font_vertical@1024`, `image_cmyk_icc_jpg@1024`, `pdfjs_cmykjpeg@1024`, `stream_jpx_5@1024`, `pattern_shading_type6_2@1024`, `corpus_0004641 p43@1024`).
  - Those `12` cells are retained below **strictly as hotspot diagnostics (`FMA diff — diagnostic only`)** and **excluded from same-output win counts**.
- **Aggregate summary**:
  - **Same-output gate set (`34/46` scenarios)**:
    - Cold E2E `<= 1.00x` (descriptive median): **`3/34`** — `page_rotation_90@4096` (`0.77x`), `pdfjs_cid_cff@1024` (`0.81x`), `path_rendering_16@4096` (`0.85x`). Under paired `aa_stats.paired`, cold `UB95` exceeds `1.03x` on all 3 (`1.582x`, `1.224x`, `1.057x`).
    - Steady render `<= 1.00x` (descriptive median & paired `UB95 <= 1.03x`): **`2/34`** — `path_rendering_16@4096` (median **`0.66x`**, `67.25 vs 102.11 ms`, paired geo `0.639x`, **`UB95 = 0.728x <= 1.03x PASS`**) and `page_rotation_90@4096` (median **`0.81x`**, `19.40 vs 23.86 ms`, paired geo `0.819x`, **`UB95 = 0.843x <= 1.03x PASS`**).
    - Medians / geomeans over the `34` same-output scenarios: cold median `3.01x` (geomean `3.28x`), steady median `3.79x` (geomean `5.28x`).
  - **Full `46/46` set (including `12` FMA-diff diagnostics)**: cold median **`2.95x`** (geomean `3.02x`); steady render median **`3.72x`** (geomean `4.84x`). Note `vector_paths@4096` cold (`0.74x`, `UB95=0.798x`) is in the `12`-cell FMA-diff diagnostic set and excluded from gate wins; `vector_paths@256` (`28.52 ms` steady) saw brief host `cpu6` contention in round 4 (`39–68 ms` vs `9–23 ms` in cleaner rounds) and retains its raw measured median.

### 5.1 Complete 46-Scenario Native `-O3` Table (Sorted by Steady Render Ratio Descending)

| Group | Bucket | ID | Page | Edge | Output Check (vs Rust `-O3`) | Rust Cold ms | Folio Cold ms | Cold Ratio | Rust Steady ms | Folio Steady ms | Steady Ratio (`UB95`) | Rust `r+c` ms | Folio `r+c` ms |
|---|---|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| w1 | page-geometry | `cropbox_rotate_2page` | 1 | 256 | `match` (gate) | 0.38 | 7.02 | 18.42x | 0.06 | 6.19 | **102.80x** (113.56x) | 0.06 | 6.20 |
| w1 | vector | `vector_paths` | 0 | 256 | `match` (gate) | 1.40 | 25.98 | 18.58x | 0.43 | 28.52 | **66.17x** (85.88x) | 0.47 | 29.25 |
| rep | image-jbig2 | `image_jbig2_2` | 0 | 1024 | `match` (gate) | 22.92 | 603.22 | 26.32x | 17.12 | 608.89 | **35.56x** (41.24x) | 17.25 | 609.30 |
| w1 | page-geometry | `page_rotation_90` | 0 | 256 | `match` (gate) | 0.64 | 7.01 | 10.96x | 0.19 | 6.14 | **32.08x** (46.44x) | 0.20 | 6.16 |
| rep | image-jbig2 | `image_jbig2_crash` | 0 | 1024 | `match` (gate) | 19.87 | 244.92 | 12.32x | 11.87 | 269.87 | **22.73x** (25.10x) | 12.07 | 270.43 |
| rep | image-ccitt | `image_ccit_3` | 0 | 1024 | `match` (gate) | 10.23 | 76.78 | 7.51x | 4.71 | 85.00 | **18.04x** (20.85x) | 4.81 | 85.25 |
| rep | image-ccitt | `pdfjs_ccitt_EndOfBlock_false` | 0 | 1024 | `match` (gate) | 5.92 | 19.63 | 3.32x | 1.06 | 16.48 | **15.61x** (13.29x) | 1.23 | 18.20 |
| w1 | vector | `path_rendering_16` | 0 | 256 | `match` (gate) | 1.60 | 11.11 | 6.93x | 0.76 | 10.16 | **13.35x** (14.53x) | 0.79 | 10.18 |
| rep | image-dct | `pdfjs_cmykjpeg` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 25.03 | 52.69 | 2.11x | 4.73 | 47.89 | **10.13x** (11.95x) | 6.87 | 50.22 |
| rep | text-type3 | `font_type3_filled_glyphs` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 24.61 | 195.59 | 7.95x | 17.12 | 133.91 | **7.82x** (8.94x) | 18.19 | 134.95 |
| rep | gradient-pattern | `pattern_tiling_nested` | 0 | 1024 | `match` (gate) | 7.88 | 42.71 | 5.42x | 5.59 | 41.44 | **7.41x** (7.91x) | 5.83 | 43.63 |
| w1 | vector | `vector_paths` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 9.19 | 13.92 | 1.51x | 1.51 | 10.89 | **7.22x** (11.02x) | 1.76 | 13.34 |
| rep | long-document | `corpus_0004641` | 43 | 1024 | `diff` (**diag only**: Rust FMA) | 55.15 | 322.44 | 5.85x | 48.11 | 327.34 | **6.80x** (8.04x) | 48.30 | 327.80 |
| rep | transparency-softmask-icc | `resvg_masking_mask_with_image` | 0 | 1024 | `match` (gate) | 12.43 | 48.24 | 3.88x | 6.63 | 43.16 | **6.51x** (6.88x) | 6.90 | 43.86 |
| rep | image-dct | `image_rgb8_jpg` | 0 | 1024 | `match` (gate) | 11.15 | 60.96 | 5.47x | 7.19 | 45.25 | **6.29x** (6.89x) | 7.67 | 48.19 |
| rep | text-type1 | `font_type1_10` | 0 | 1024 | `match` (gate) | 57.56 | 75.07 | 1.30x | 12.31 | 68.02 | **5.53x** (5.77x) | 13.51 | 69.97 |
| rep | image-jpx | `stream_jpx_1` | 2 | 1024 | `match` (gate) | 12.88 | 53.38 | 4.15x | 9.30 | 47.96 | **5.16x** (5.19x) | 9.55 | 50.08 |
| rep | transparency-softmask-icc | `image_rgba8_icc` | 0 | 1024 | `match` (gate) | 11.66 | 42.17 | 3.62x | 6.72 | 34.09 | **5.07x** (5.45x) | 7.00 | 36.68 |
| rep | image-jpx | `stream_jpx_5` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 40.58 | 164.69 | 4.06x | 33.86 | 154.90 | **4.57x** (4.72x) | 34.33 | 157.69 |
| rep | broken-repair | `xref_invalid_offsets` | 0 | 1024 | `match` (gate) | 2.30 | 7.21 | 3.14x | 1.41 | 6.30 | **4.46x** (5.34x) | 1.43 | 6.34 |
| w1 | vector | `integration_coat_of_arms` | 0 | 256 | `match` (gate) | 10.23 | 41.15 | 4.02x | 7.89 | 33.60 | **4.26x** (4.47x) | 7.91 | 33.61 |
| rep | gradient-pattern | `pattern_shading_type2_many` | 0 | 1024 | `match` (gate) | 18.42 | 55.54 | 3.02x | 14.82 | 57.13 | **3.85x** (4.29x) | 14.95 | 57.92 |
| rep | image-dct | `image_cmyk_icc_jpg` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 34.01 | 99.97 | 2.94x | 25.89 | 96.34 | **3.72x** (4.12x) | 28.03 | 98.63 |
| w1 | vector | `integration_coat_of_arms` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 20.79 | 68.63 | 3.30x | 15.95 | 59.36 | **3.72x** (3.87x) | 16.36 | 61.64 |
| rep | transparency-softmask-icc | `mask_luminosity` | 0 | 1024 | `match` (gate) | 14.19 | 41.99 | 2.96x | 8.20 | 30.47 | **3.72x** (3.99x) | 10.29 | 31.03 |
| rep | text-truetype | `font_truetype_7` | 1 | 1024 | `match` (gate) | 25.97 | 44.70 | 1.72x | 10.83 | 38.27 | **3.53x** (4.36x) | 11.32 | 40.21 |
| w1 | page-geometry | `cropbox_rotate_2page` | 1 | 1024 | `match` (gate) | 4.13 | 16.30 | 3.95x | 2.33 | 8.00 | **3.44x** (4.27x) | 3.54 | 9.25 |
| rep | transparency-softmask-icc | `pdfjs_alphatrans` | 0 | 1024 | `match` (gate) | 5.29 | 15.59 | 2.95x | 3.68 | 12.66 | **3.44x** (4.19x) | 3.90 | 14.15 |
| rep | text-type1 | `fonts_type1_latex` | 0 | 1024 | `match` (gate) | 28.75 | 86.43 | 3.01x | 15.52 | 48.52 | **3.13x** (5.81x) | 15.92 | 50.85 |
| w1 | vector | `path_rendering_16` | 0 | 1024 | `match` (gate) | 7.67 | 16.75 | 2.18x | 4.74 | 13.91 | **2.93x** (3.04x) | 5.20 | 15.81 |
| w1 | page-geometry | `page_rotation_90` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 5.89 | 10.33 | 1.75x | 3.24 | 8.74 | **2.70x** (3.84x) | 3.48 | 10.54 |
| rep | cjk-vertical-rtl | `font_vertical` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 12.87 | 23.38 | 1.82x | 6.89 | 18.08 | **2.62x** (3.39x) | 8.48 | 20.26 |
| rep | long-document | `pdfjs_freeculture` | 1 | 1024 | `match` (gate) | 12.77 | 26.66 | 2.09x | 6.30 | 16.03 | **2.55x** (2.84x) | 6.58 | 18.48 |
| rep | text-type1 | `text_standard14` | 0 | 1024 | `match` (gate) | 14.78 | 29.56 | 2.00x | 7.12 | 18.11 | **2.54x** (2.88x) | 8.38 | 20.64 |
| rep | encrypted | `encrypted_aes_256` | 0 | 1024 | `match` (gate) | 6.09 | 13.08 | 2.15x | 3.84 | 9.72 | **2.53x** (2.78x) | 4.07 | 11.83 |
| rep | cjk-vertical-rtl | `font_cid_2` | 0 | 1024 | `match` (gate) | 10.96 | 14.51 | 1.32x | 4.31 | 10.88 | **2.53x** (5.00x) | 6.20 | 12.96 |
| rep | cjk-vertical-rtl | `pdfjs_arabiccidtruetype` | 0 | 1024 | `match` (gate) | 16.20 | 35.13 | 2.17x | 5.65 | 13.78 | **2.44x** (3.59x) | 5.91 | 15.81 |
| rep | text-cff | `font_type1_cff_5` | 0 | 1024 | `match` (gate) | 18.45 | 22.21 | 1.20x | 8.17 | 19.85 | **2.43x** (2.84x) | 8.73 | 22.10 |
| w1 | page-geometry | `cropbox_rotate_2page` | 1 | 4096 | `match` (gate) | 7.31 | 11.60 | 1.59x | 3.70 | 8.67 | **2.34x** (2.55x) | 5.60 | 11.16 |
| rep | text-cff | `pdfjs_cid_cff` | 0 | 1024 | `match` (gate) | 16.38 | 13.24 | 0.81x | 5.02 | 10.30 | **2.05x** (3.31x) | 5.38 | 12.62 |
| rep | text-type3 | `pdfjs_simpletype3font` | 0 | 1024 | `match` (gate) | 10.91 | 20.27 | 1.86x | 4.45 | 8.74 | **1.96x** (2.91x) | 4.80 | 11.09 |
| w1 | vector | `vector_paths` | 0 | 4096 | `diff` (**diag only**: Rust FMA) | 62.86 | 46.38 | 0.74x | 14.93 | 28.54 | **1.91x** (1.75x) | 28.76 | 48.55 |
| rep | gradient-pattern | `pattern_shading_type6_2` | 0 | 1024 | `diff` (**diag only**: Rust FMA) | 2032.97 | 3354.82 | 1.65x | 1996.08 | 3605.29 | **1.81x** (1.97x) | 1996.42 | 3607.44 |
| w1 | vector | `integration_coat_of_arms` | 0 | 4096 | `diff` (**diag only**: Rust FMA) | 164.52 | 270.24 | 1.64x | 126.84 | 180.83 | **1.43x** (1.87x) | 165.35 | 217.48 |
| w1 | page-geometry | `page_rotation_90` | 0 | 4096 | `match` (gate) | 41.57 | 31.98 | 0.77x | 23.86 | 19.40 | **0.81x** (0.84x) | 26.18 | 30.83 |
| w1 | vector | `path_rendering_16` | 0 | 4096 | `match` (gate) | 143.62 | 121.66 | 0.85x | 102.11 | 67.25 | **0.66x** (0.73x) | 139.63 | 109.72 |

---

## 6. Built-in `--profile=cpu,alloc` Hotspot Attribution & Next-Step Targets

Built-in profiler (`pionc build --release --profile=cpu,alloc`, `PION_PROF_MODES=3`, `997 Hz` CPU sampling, sample rate `16`) run on `pvg-office-1` across slow Native buckets and Wasm memory outliers:

| Scenario (`1024 px` unless noted) | Repeat | Native Steady Ratio / Wasm Mem Excess | Managed / Render | Backing / Render | Top Sampled Hotspots (CPU & Managed Alloc Counts) | Owner |
|---|---:|---|---:|---:|---|---|
| `cropbox_rotate_2page` p1@256 | 20 | 102.80x (`6.19 vs 0.06 ms`), `+12p` Wasm | 0.70 MB | 1.87 MB | `decode_mb_multi_fresh` 56.5%, `decode_strict_str` 6.5%, `build_prefix_from_scratch` 4.3% | W3 (`#74` Folio) |
| `image_jbig2_2` | 3 | 35.56x (`608.89 vs 17.12 ms`) | 591.42 MB | 48.13 MB | `read_generic_mq` 20.6%, `pion_prof_on_alloc` 10.9%, `pion_prof_on_retire` 8.7% | Folio (JBIG2 + `prepare_image_at_resolution`) |
| `image_jbig2_crash` | 5 | 22.73x (`269.87 vs 11.87 ms`), `+306p` Wasm | 359.08 MB | 36.34 MB | `pion_prof_on_alloc` 12.7%, `pion_prof_on_retire` 11.0%, `pion_prof_type_slot` 8.5% | Folio (`ImageColorSpace::to_rgb` + `prepare_image_at_resolution`) |
| `font_type3_filled_glyphs` | 5 | 7.82x (`133.91 vs 17.12 ms`, diag FMA) | 41.97 MB | 10.74 MB | `pion_str_eq` 11.1%, `pion_prof_on_rc_dec` 10.4%, `pion_rc_dec` 7.8% | Folio (`run_calculator` Type 4 interpreter) |
| `pattern_tiling_nested` | 5 | 7.41x (`41.44 vs 5.59 ms`) | 0.94 MB | 10.62 MB | `ImagePaint::pixel` 13.8%, `pion_bytes_new` 10.0%, `lerp_image_channel` 10.0% | Folio + Pion (`ImagePaint`/`ImageCursor::sample` + `#74`) |
| `corpus_0004641` p43 | 5 | 6.80x (`327.34 vs 48.11 ms`, diag FMA) | 173.24 MB | 119.42 MB | `prepare_image_at_resolution` 10.8%, `lift` 10.8%, `sample_filter` 7.8% | Folio (JPX `prepare_image_at_resolution` / `lift`) |
| `image_rgb8_jpg` | 10 | 6.29x (`45.25 vs 7.19 ms`) | 4.05 MB | 11.18 MB | `Fine::paint_column` 21.3%, `decode_mb_multi_fresh` 10.0%, `pion_bytes_new` 9.6% | Folio + Pion (`Fine::paint_column` + `ImageCursor::sample` + `#74`) |
| `pdfjs_cmykjpeg` | 10 | 10.13x (`47.89 vs 4.73 ms`, diag FMA) | 11.91 MB | 11.61 MB | `decode_mb_multi_fresh` 7.9%, `lut_interp_linear_f32_slice` 7.0%, `hypercube_quadlinear_vec3` 5.6% | Folio (`eval_mft_sample` ICC LUT per-pixel allocs) |
| `font_type1_10` | 10 | 5.53x (`68.02 vs 12.31 ms`) | 22.24 MB | 15.85 MB | `decode_mb_multi_fresh` 6.2%, `pion_prof_type_slot` 5.1%, `pion_rc_dec` 5.1% | Folio (`eval_mft_sample` + glyph cache) |
| `stream_jpx_5` | 5 | 4.57x (`154.90 vs 33.86 ms`, diag FMA) | 21.89 MB | 18.74 MB | `Coefficients::pass` 18.2%, `Coefficients::neighbors` 16.8%, `MQ::bit` 9.3% | Folio (JPX MQ / DWT `Coefficients::pass`/`neighbors`) |
| `image_cmyk_icc_jpg` | 10 | 3.72x (`96.34 vs 25.89 ms`, diag FMA) | 12.75 MB | 18.91 MB | `decode_hex_opt` 9.9%, `Fine::paint_column` 7.1%, `pion_bytes_new` 4.9% | Folio (`eval_mft_sample` + `decode_hex_opt` + `Fine::paint_column`) |
| `integration_coat_of_arms` | 10 | 3.72x (`59.36 vs 15.95 ms`, diag FMA), Wasm `-15.94%` | 14.58 MB | 16.52 MB | `strip_render` 26.5%, `decode_mb_multi_fresh` 5.5%, `pion_prof_on_alloc` 5.5% | Folio + Pion (`strip_render`, `#74`, `read_instruction`/`number_from_parts`) |
| `path_rendering_16` | 10 | 2.93x (`13.91 vs 4.74 ms`), Wasm `-25.15%` | 3.22 MB | 10.09 MB | `decode_mb_multi_fresh` 21.7%, `pion_bytes_new` 13.3%, `[external]` 8.3% | W3 (`#74` `decode_mb_multi_fresh` 25% cum + `pion_bytes_new` 13.3%) |
| `fireworks.pdf` (custom) | 3 | Wasm `1,158 vs 261p` (`+897p`, `+343.7%`) | 7708.32 MB | 810.71 MB | `pion_prof_on_alloc` 13.2%, `pion_prof_record_stack.constprop.0` 12.8%, `pion_prof_on_retire` 10.0% | Folio (`shading_rgba` / `shade_texture` / `PdfFunction::evaluate` per-pixel allocs) |
| `pdftc_900k_0907` (Manifest/custom) | 5 | Wasm `495 vs 238p` (`+257p`, `+108.0%`) | 2349.91 MB | 721.40 MB | `pion_prof_on_alloc` 12.5%, `pion_prof_on_retire` 9.7%, `pion_prof_record_stack.constprop.0` 8.0% | Folio (`ImageColorSpace::to_rgb` / `default_decode` per-pixel allocs) |
| `flate_predictor_bpc_1.pdf` (custom) | 3 | Wasm `1,693 vs 1,142p` (`+551p`, `+48.2%`) | 10.95 MB | 212.93 MB | `pion_bytes_from_ptr` 21.4%, `png_unfilter` 15.6%, `pion_bytes_concat` 15.0% | Folio (`pion_bytes_from_ptr` / `pion_bytes_concat` / `png_unfilter`) |
| `image_ccit_4` (Manifest/custom) | 5 | Wasm `310 vs 154p` (`+156p`, `+101.3%`) | 1.24 MB | 24.20 MB | `materialize_alpha` 31.4%, `sample_filter` 28.1%, `read_sample_bits` 5.6% | Folio (`materialize_alpha` 37% cum + `sample_filter` 28.1%) |

### Concrete Follow-Up Split (Folio vs Pion Compiler/Runtime)

1. **`#74` CMap bundle caching vs cold footprint (Folio)**:
   - Process/instance-level caching removes the `~6–11 ms` Native / `~25–35 ms` Wasm32 **repeated-render CPU tax** across all subsequent renders.
   - To ALSO reduce **first-render cold Worker memory footprint** on CMap-free pages (`312/313` PDFs unchanged under instance memoization alone), `folio_cmaps` needs **on-demand / per-CMap lazy decompression** rather than decompressing the whole 1.9 MB bundle up front.
2. **Folio-side allocation storms (`fireworks.pdf`, `pdftc_900k_0907`, `image_jbig2_2`/`crash`, `corpus_0004641`)**:
   - Eliminate per-pixel managed struct/array allocations in `shading_rgba` / `shade_texture` / `PdfFunction::evaluate` (`7.71 GB` / render on `fireworks.pdf`, `214x` reserved/in-use), `ImageColorSpace::to_rgb` / `eval_mft_sample` (`2.35 GB` / render on `pdftc_900k_0907`), and `prepare_image_at_resolution` (`591 MB` / render on `image_jbig2_2`, `359 MB` / render on `image_jbig2_crash`).
   - Fix `png_unfilter` / `Bytes::concat` churning large backing buffers (`213 MB/render` on `flate_predictor_bpc_1.pdf`, `281.9x` reserved/in-use).
   - Replace string-matched stack operations (`pion_str_eq` 11.1%, `calc_binary` managed allocs) in `run_calculator` (Type 4 PostScript function interpreter) with an enum bytecode/int-tag VM (`font_type3_filled_glyphs`, `7.82x`).
   - Hoist per-instruction parser allocations (`read_instruction`, `number_from_parts`, `KCubicBez::tangents`) in `integration_coat_of_arms` (`14.58 MB` / render).
3. **Pion compiler/runtime-side (`Fine::paint_column`, `strip_render`, `ImagePaint::pixel`, `ImageCursor::sample`, `lerp_rgba8`)**:
   - Track 2B native SIMD (`libpionrt_simd.a`) already delivers passing paired throughput (`UB95 <= 1.03x`) on `4096 px` fills (`path_rendering_16` `0.66x / UB95 0.73x`, `page_rotation_90` `0.81x / UB95 0.84x`). Next compiler wins are QBE/native auto-vectorization or dedicated SIMD intrinsics for `strip_render` sparse alpha strips, `ImageCursor::sample` bilinear `lerp_rgba8` / `lerp_image_channel`, and avoiding boxing / `rc_inc` inside flat color/geometry loops.
