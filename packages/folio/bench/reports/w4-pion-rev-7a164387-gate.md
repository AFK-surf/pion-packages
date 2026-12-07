# Folio Wave 4 Track F Gate Report (`pion@7a164387` + `#79..#82` + Hygiene Closure)

Toolchain upgrade (`AFK-surf/pion@5222e4f0d37bb08a10cec1530e5efcd9962065ac` -> `7a16438725ff5dcdc053e1236133aa3a1817337c`), isolated same-source pure-toolchain measurement (`5222e4f0` vs `7a164387`), full-stack (`#75..#82` on `main @ 00923ae1` + `pion@7a164387`) dual-architecture paired gate benchmarks against frozen Rust `hayro`, `wasm32` size/memory/latency verification, macOS `arm64` (`apple-m5-max`) W3A+W3B (`--profile=cpu,alloc` + `--profile=rc`) hotspot attribution, and P2 hygiene closure.

## 1. Toolchain Upgrade, CI Hardening & Hygiene Closure

- **`AFK-surf/pion` revision**: `5222e4f0d37bb08a10cec1530e5efcd9962065ac` -> `7a16438725ff5dcdc053e1236133aa3a1817337c`.
- **CI linkage & tightened `0-FMA` gate (`.github/workflows/ci.yml`)**: narrowed `fma_count` grep to decoded instruction lines via `awk '/^[[:space:]]*[0-9a-f]+:/{print $0}'` (preventing symbol-name false positives) and verified across both architectures:
  - Linux `x86_64` (`ryzen-8845hs`): `libpionrt.a` `61,556 B`, `libpionrt_simd.a` `10,336 B`, `folio-cli` `3,233,216 B`, all 5 `pion_simd_*_rgba8` linked, `110` AVX2 `%ymm` vector instructions, **`0` FMA** (`vfmadd*`/`vfmsub*`/`vfnm*`).
  - macOS `arm64` (`apple-m5-max`): `libpionrt.a` `63,448 B`, `libpionrt_simd.a` `7,248 B`, `folio-cli` `2,959,640 B`, all 5 `_pion_simd_*_rgba8` linked, `551` NEON vector instructions, **`0` arm64 FMA** (`fmadd`/`fmsub`/`fnmadd`/`fnmsub`/`fmla`/`fmls`).
- **Full-repo CI verification (`pion@7a164387`)**:
  - `pionc fmt --check .` PASS; `pionc check --json .` (`ok=true`, `diagnostics=0`); `extract-lean` (`57/57` packages PASS); `pionc test --only-pkg --jobs 4` (`132` packages, `7,553/7,553` passed, `0` failed, `0` skipped); `wasm32` smoke builds (`131` PASS); `packages/folio/worker/test_abi.mjs` PASS under both `PION_NO_WASM_OPT=1` (`--no-opt`) and `wasm-opt -Oz`; `ct_ssa_check.py` PASS; `scripts/check_folio_red.sh` PASS (`red packages=0`); `quic` interop (`classic` + `datagram_mtu`) PASS; `tls13` interop PASS.
  - Python & repo hygiene gates: `check_native_sources.py` PASS, `gen_catalog.py --check` (`118` packages) PASS, `check_fixture_budget.py` PASS, `check_folio_deps.py` (`13` packages, `0` errors) PASS, `scripts/test_folio_checks.py` (`27` tests, `26` OK / `1` skipped), `packages/folio/bench/tests` (`85` OK), `packages/folio/cli/bench` (`15` OK), `packages/folio_text/bench/tests` (`20` OK), `packages/folio_font/bench/tests` (`31` OK).
- **4 P2 Hygiene Items Closed**:
  1. `packages/folio_syntax/src/filter.pion` (`encoded_samples_length`): returns `0` whenever an image dict declares `/BPC` or `/BitsPerComponent` != `p.bpc`, or `width > 0 && p.columns != width` (handling `flate_predictor_bpc_1.pdf` metadata mismatch without over-allocating); unit-tested by `flate_predictor_mismatch_returns_zero_expected_length` in `packages/folio_syntax/stream_mem_test.pion`.
  2. Committed `packages/jpeg/bench/rust/Cargo.lock` (`cargo build --locked` verified cleanly on Linux `x86_64` and macOS `arm64`) and `packages/ccitt/bench/rust/Cargo.lock`.
  3. Scrubbed internal hostnames in `packages/folio_text/bench/GATE.md` and `packages/unicode_segment/audit/REPORT.md`.
  4. `packages/folio/bench/rust-oracle/run_wasm.mjs`: emits `memory_pages` in the `catch (err)` path for non-`ok` (`partial:*` / `error:*`) pages as well, verified by `test_non_ok_page_still_reports_memory_pages` in `packages/folio/bench/tests/test_oracle_run.py`.

## 2. Pixel Parity & Regression Gates

| Check | Scope | Result |
|---|---|---|
| `201` manifest (`5222e4f0` vs `7a164387`, Native == Wasm32 == `wasm32-simd128.tsv` golden) | `ryzen-8845hs` (`x86_64` + `wasm32`) | **201 / 201** (`0` pixel diffs) |
| `201` manifest (`5222e4f0` vs `7a164387` == `wasm32-simd128.tsv` golden) | `apple-m5-max` (`arm64`) | **201 / 201** (`0` pixel diffs) |
| `319` custom PDFs x `{256, 1024}` (`638` runs, `5222 == 7a16 == Native == Wasm32 == Worker`) | `ryzen-8845hs` | **638 / 638** `0-diff` (`match=616`, `partial=10`, `expected_error=12`) |
| `46` Native scenarios vs Rust `-O3` (`hayro`) | `ryzen-8845hs` & `apple-m5-max` | **34 / 46** bit-exact (`same_output`); **12 / 46** `diag-fma` (`0` change vs `5222e4f0`) |

## 3. Pure Toolchain Delta (`pion@5222e4f0 -> pion@7a164387`, Identical Source)

Measured back-to-back on identical `AFK-surf/pion-packages` source (`00923ae1` + Track F hygiene fixes), isolating pure compiler/runtime gains (`ratio = folio_7a16 / folio_5222`).

### 3.1 `pdf-worker.wasm` Size Ledger (Same Source, `wasm-opt -Oz --enable-simd`)

| Variant | Raw (B) | Code / Functions | Data (B) | `gzip -9n` (B) | `brotli -11` (B) |
|---|---:|---|---:|---:|---:|
| Pion `5222e4f0` (on current source) | 2,012,407 | 919,572 B / 1,348 fns | 1,088,948 | 1,026,601 | 908,983 |
| **Pion `7a164387` (same source)** | **1,997,757** (`-14,650 B` / **-0.73%**) | **904,901 B** (`-14,671 B` / **-1.60%**) / 1,352 fns | 1,088,948 (`+0`) | **1,022,018** (`-4,583 B` / **-0.45%**) | **905,888** (`-3,095 B` / **-0.34%**) |
| Frozen Rust CI (`sha256: 2a1daba9`) | 3,101,793 | 1,916,695 B / 4,084 fns | 1,178,033 | 1,489,246 | 1,243,890 |
| **Full-Stack `7a164387` vs Frozen Rust** | **-35.59%** (`-1,104,036 B`) | **-52.79% code** | **-7.56% data** | **-31.37%** (`-467,228 B`) | **-27.17%** (`-338,002 B`) |

### 3.2 Pure Toolchain Latency & Wasm32 Linear Memory (`7a164387 / 5222e4f0`)

| Surface | Paired Rounds | Steady `TOTAL` Sum (`aa_stats`) | Per-Case Steady Geomean | `render+copy` `TOTAL` | Cold `TOTAL` | Notes |
|---|---:|---|---|---|---|---|
| Wasm32 W1 (`15` cells, `ryzen-8845hs` cpu=8) | 5 x 3 | **1.0012x** `[0.9413, 1.0649]` (`sd=6.47%`) | **0.9892x** (med `0.9752x`) | **0.9915x** `[0.9711, 1.0124]` | **0.9940x** `[0.9397, 1.0514]` | W1 linear memory unchanged: `3,527p` vs `3,527p` |
| Linux `x86_64` Native (`46` scenarios, cpu=8) | 5 x 5 | **0.9744x** `[0.9569, 0.9923]` (`sd=1.91%`, **PASS**) | **0.9651x** (med `0.9885x`) | **0.9725x** `[0.9566, 0.9886]` | **0.9637x** `[0.9376, 0.9905]` | `24/46` steady med faster; `2.56%` total time reduction |
| macOS `arm64` Native (`46` scenarios, `apple-m5-max`) | 5 x 5 | **0.9431x** `[0.8266, 1.0758]` (`sd=13.83%`) | **0.9744x** (med `0.9788x`) | **0.9435x** `[0.8267, 1.0768]` | **0.9658x** `[0.7081, 1.3174]` | `26/46` steady med faster, `28/46` cold med faster (shared-host `shading_type6` jitter) |

<details><summary>Pure-toolchain per-cell Wasm32 W1 (15 cells) & Top/Bottom-8 movers on Linux/Mac</summary>

#### Wasm32 W1 (`folio_7a16 / folio_5222`)

| Scenario | Steady ms (`5222 / 7a16`) | `aa_stats` Geo [`LB95`, `UB95`] | Delta |
|---|---:|---|---|
| `vector_paths` p0@256 | 7.33 / 2.26 | **0.367x** [0.212, 0.635] | -63.3% |
| `cropbox_rotate_2page` p1@256 | 0.22 / 0.18 | **0.882x** [0.778, 0.999] | -11.8% |
| `path_rendering_16` p0@4096 | 60.28 / 55.52 | **0.917x** [0.843, 0.999] | -8.3% |
| `vector_paths` p0@4096 | 31.69 / 28.01 | **0.928x** [0.781, 1.104] | -7.2% |
| `page_rotation_90` p0@4096 | 36.19 / 31.40 | **0.953x** [0.719, 1.263] | -4.7% |
| `integration_coat_of_arms` p0@256 | 67.06 / 67.47 | **0.961x** [0.871, 1.061] | -3.9% |
| `vector_paths` p0@1024 | 16.70 / 19.78 | **0.970x** [0.706, 1.331] | -3.0% |
| `integration_coat_of_arms` p0@1024 | 95.19 / 87.80 | **1.000x** [0.933, 1.071] | -0.0% |
| `integration_coat_of_arms` p0@4096 | 215.17 / 224.05 | **1.005x** [0.962, 1.050] | +0.5% |
| `cropbox_rotate_2page` p1@1024 | 5.33 / 9.55 | **1.008x** [0.361, 2.810] | +0.8% |
| `path_rendering_16` p0@256 | 41.49 / 45.02 | **1.068x** [0.898, 1.270] | +6.8% |
| `cropbox_rotate_2page` p1@4096 | 7.90 / 10.15 | **1.226x** [0.759, 1.981] | +22.6% |
| `path_rendering_16` p0@1024 | 31.53 / 36.61 | **1.229x** [0.799, 1.890] | +22.9% |
| `page_rotation_90` p0@256 | 7.09 / 6.62 | **1.243x** [0.511, 3.026] | +24.3% |
| `page_rotation_90` p0@1024 | 18.75 / 23.33 | **1.715x** [0.482, 6.103] | +71.5% |

#### Linux `x86_64` Top 8 Gains & Bottom 8 (`folio_7a16 / folio_5222`)

| Scenario | Steady ms (`5222 / 7a16`) | `aa_stats` Geo [`LB95`, `UB95`] | Delta |
|---|---:|---|---|
| `path_rendering_16` p0@256 | 8.06 / 6.63 | **0.799x** [0.655, 0.975] | -20.1% |
| `path_rendering_16` p0@1024 | 19.25 / 19.93 | **0.808x** [0.588, 1.110] | -19.2% |
| `image_jbig2_2` p0@1024 | 643.37 / 522.06 | **0.812x** [0.709, 0.931] | -18.8% |
| `image_jbig2_crash` p0@1024 | 364.82 / 294.45 | **0.835x** [0.721, 0.968] | -16.5% |
| `integration_coat_of_arms` p0@256 | 94.60 / 91.64 | **0.851x** [0.680, 1.065] | -14.9% |
| `path_rendering_16` p0@4096 | 144.70 / 135.21 | **0.861x** [0.706, 1.050] | -13.9% |
| `cropbox_rotate_2page` p1@256 | 0.11 / 0.14 | **0.869x** [0.552, 1.367] | -13.1% |
| `pdfjs_cmykjpeg` p0@1024 | 29.46 / 25.71 | **0.898x** [0.789, 1.022] | -10.2% |
| `integration_coat_of_arms` p0@1024 | 175.29 / 189.29 | **1.053x** [1.016, 1.091] | +5.3% |
| `image_ccit_3` p0@1024 | 237.87 / 256.94 | **1.053x** [0.955, 1.161] | +5.3% |
| `vector_paths` p0@4096 | 72.27 / 78.31 | **1.057x** [0.976, 1.146] | +5.7% |
| `font_truetype_7` p1@1024 | 62.51 / 63.85 | **1.073x** [0.880, 1.308] | +7.3% |
| `pdfjs_simpletype3font` p0@1024 | 6.54 / 8.16 | **1.074x** [0.951, 1.214] | +7.4% |
| `font_type1_10` p0@1024 | 75.14 / 89.72 | **1.078x** [0.924, 1.259] | +7.8% |
| `page_rotation_90` p0@1024 | 7.64 / 8.50 | **1.083x** [0.988, 1.186] | +8.3% |
| `font_type1_cff_5` p0@1024 | 32.17 / 36.08 | **1.095x** [1.024, 1.170] | +9.5% |

#### macOS `arm64` Top 8 Gains & Bottom 8 (`folio_7a16 / folio_5222`)

| Scenario | Steady ms (`5222 / 7a16`) | `aa_stats` Geo [`LB95`, `UB95`] | Delta |
|---|---:|---|---|
| `fonts_type1_latex` p0@1024 | 149.92 / 122.94 | **0.776x** [0.564, 1.067] | -22.4% |
| `integration_coat_of_arms` p0@4096 | 495.77 / 408.49 | **0.783x** [0.548, 1.118] | -21.7% |
| `pattern_shading_type6_2` p0@1024 | 4647.81 / 3973.53 | **0.800x** [0.692, 0.925] | -20.0% |
| `image_jbig2_crash` p0@1024 | 557.74 / 407.18 | **0.811x** [0.734, 0.896] | -18.9% |
| `stream_jpx_1` p2@1024 | 111.45 / 97.29 | **0.816x** [0.665, 1.001] | -18.4% |
| `pdfjs_cmykjpeg` p0@1024 | 22.99 / 22.04 | **0.816x** [0.650, 1.024] | -18.4% |
| `font_type1_cff_5` p0@1024 | 30.83 / 26.66 | **0.831x** [0.671, 1.030] | -16.9% |
| `pdfjs_alphatrans` p0@1024 | 19.99 / 19.37 | **0.844x** [0.635, 1.120] | -15.6% |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 23.98 / 24.69 | **1.081x** [0.974, 1.199] | +8.1% |
| `encrypted_aes_256` p0@1024 | 6.36 / 5.74 | **1.090x** [0.823, 1.444] | +9.0% |
| `pdfjs_freeculture` p1@1024 | 83.09 / 107.70 | **1.120x** [0.997, 1.257] | +12.0% |
| `image_rgba8_icc` p0@1024 | 77.47 / 94.30 | **1.144x** [0.910, 1.438] | +14.4% |
| `font_vertical` p0@1024 | 26.02 / 24.72 | **1.186x** [0.791, 1.779] | +18.6% |
| `text_standard14` p0@1024 | 26.78 / 29.99 | **1.187x** [1.036, 1.360] | +18.7% |
| `vector_paths` p0@256 | 1.15 / 1.31 | **1.196x** [1.083, 1.322] | +19.6% |
| `stream_jpx_5` p0@1024 | 519.03 / 554.79 | **1.829x** [0.788, 4.245] | +82.9% |

</details>

## 4. Full-Stack (`#75..#82` + `pion@7a164387`) vs Frozen Rust Baseline

### 4.1 `313` Custom PDFs Linear Memory (`max_pages`, 64 KiB/page) vs Frozen Rust (`2a1daba9`)

| Dataset / Resolution | `n` | `folio < rust` | `eq` | `folio > rust` (`<=58p` / `>58p`) | Total Rust Pages | Total Folio Pages | Delta vs Rust | Delta `5222 -> 7a16` |
|---|---:|---:|---:|---|---:|---:|---:|---:|
| `5222e4f0` `@ 256px` | 313 | 198 | 4 | 111 (103 / 8) | 18,527 | 18,741 | +214 (+1.16%) | - |
| **`7a164387` `@ 256px`** | 313 | **222** | 5 | **86** (83 / 3) | 18,527 | **17,439** | **-1,088 (-5.87%)** | **-1,302p** |
| `5222e4f0` `@ 1024px` | 313 | 294 | 0 | 19 (11 / 8) | 55,915 | 35,834 | -20,081 (-35.91%) | - |
| **`7a164387` `@ 1024px`** | 313 | **297** | 2 | **14** (12 / 2) | 55,915 | **34,472** | **-21,443 (-38.35%)** | **-1,362p** |

- Top `5222 -> 7a16` reductions (`#79-#82` + `7a164387`): `pdftc_900k_0907.pdf` (`361 -> 192p` `@256px` `-169p`, `481 -> 305p` `@1024px` `-176p`), `image_inline_8.pdf` (`-106p` / `-76p`), `issue_stream_abbreviations.pdf` (`-106p` / `-77p`), `stream_flate_bpc_1.pdf` (`298 -> 205p` `@1024px`, `-93p`). Only `2` PDFs exceed Rust by `> 58p` at `@1024px`: `image_ccit_4.pdf` (`154 -> 248p`, `+94p`) and `pdftc_900k_0907.pdf` (`238 -> 305p`, `+67p`).
- Top `folio < rust` wins (`@ 1024px`): `pattern_shading_type6_2.pdf` (`6,591 -> 241p`, `-6,350p`), `pattern_shading_type4_2.pdf` (`845 -> 123p`, `-722p`), `shading_mesh_same_dict.pdf` (`342 -> 222p`, `-120p`), `devicen_none.pdf` (`203 -> 111p`, `-92p`), `image_cmyk_jpg.pdf` (`208 -> 116p`, `-92p`).

### 4.2 W1 `15` Cells Wasm32 Paired Latency (`ryzen-8845hs`, pinned `cpu=8`, `1 warmup + 5 rounds x 3 repeats`)

- **Linear memory total (`15` cells)**: Folio **`3,527p`** (down from `3,559p` on `5222e4f0`) vs Rust `6,213p` (**`-43.23%`**, `14/15` cells strictly lower).
- **`TOTAL` steady sum (`aa_stats.paired`)**: **`0.9294x`** **`[0.8638, 1.0000]`** (`sd=7.69%`, **PASS `UB95 <= 1.03x`**, down from `1.0170x [0.9454, 1.0941]` on `5222e4f0`).
- **`TOTAL` cold sum (`aa_stats.paired`)**: **`0.8785x`** `[0.8525, 0.9052]` (**PASS**); **`TOTAL` `render+copy`**: **`0.9664x`** `[0.9002, 1.0375]`.
- **Per-cell geomean vs Rust (`15` cells)**: steady **`0.7185x`** (median-ratio `0.6902x`; `6/15` individual cells pass `UB95 <= 1.03x`, `10/15` point estimate `< 1.00x`); cold **`0.8254x`**.
- **Full-stack improvement vs `w4-5222e4f0-linux-samples.tsv.gz`** (ratio-of-ratios): steady **`0.8864x`** (`-11.36%`), cold **`0.9445x`** (`-5.55%`).

| Scenario | Pages (F/R) | Cold ms (F/R) | Cold Ratio | Cold `UB95` | Steady p50 ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | Gate (`UB95 <= 1.03`) |
|---|---|---:|---:|---:|---:|---:|---|---|
| `cropbox_rotate_2page` p1@1024 | 57/94 (-37) | 23.83 / 37.31 | 0.580x | 0.728 | 11.18 / 10.35 | **1.08x** | 1.344x [0.779, 2.319] | FAIL |
| `cropbox_rotate_2page` p1@256 | 36/42 (-6) | 22.46 / 26.17 | 0.833x | 0.913 | 0.17 / 6.42 | **0.03x** | 0.026x [0.016, 0.042] | PASS |
| `cropbox_rotate_2page` p1@4096 | 85/150 (-65) | 30.40 / 48.31 | 0.635x | 0.726 | 9.03 / 12.54 | **0.72x** | 0.729x [0.539, 0.986] | PASS |
| `integration_coat_of_arms` p0@1024 | 150/207 (-57) | 187.39 / 150.83 | 1.229x | 1.390 | 84.19 / 65.29 | **1.29x** | 1.282x [1.009, 1.627] | FAIL |
| `integration_coat_of_arms` p0@256 | 67/75 (-8) | 166.13 / 134.90 | 1.241x | 1.350 | 66.82 / 66.15 | **1.01x** | 0.965x [0.875, 1.065] | FAIL |
| `integration_coat_of_arms` p0@4096 | 1087/1902 (-815) | 297.57 / 355.96 | 0.842x | 0.904 | 212.57 / 207.57 | **1.02x** | 1.025x [0.933, 1.125] | FAIL |
| `page_rotation_90` p0@1024 | 74/126 (-52) | 36.12 / 56.17 | 0.720x | 0.897 | 15.08 / 19.66 | **0.77x** | 0.917x [0.495, 1.701] | FAIL |
| `page_rotation_90` p0@256 | 36/46 (-10) | 29.50 / 35.36 | 0.797x | 0.905 | 1.12 / 1.12 | **1.00x** | 0.856x [0.115, 6.372] | FAIL |
| `page_rotation_90` p0@4096 | 271/509 (-238) | 58.62 / 94.73 | 0.627x | 0.692 | 25.91 / 39.50 | **0.66x** | 0.653x [0.504, 0.846] | PASS |
| `path_rendering_16` p0@1024 | 105/171 (-66) | 102.96 / 82.61 | 1.163x | 1.409 | 35.39 / 31.53 | **1.12x** | 1.036x [0.803, 1.337] | FAIL |
| `path_rendering_16` p0@256 | 54/53 (+1) | 70.24 / 61.32 | 1.128x | 1.289 | 42.40 / 21.86 | **1.94x** | 1.897x [1.334, 2.699] | FAIL |
| `path_rendering_16` p0@4096 | 921/1756 (-835) | 179.53 / 247.03 | 0.777x | 0.870 | 55.81 / 102.64 | **0.54x** | 0.535x [0.472, 0.606] | PASS |
| `vector_paths` p0@1024 | 86/147 (-61) | 42.91 / 51.73 | 0.852x | 1.009 | 12.30 / 19.77 | **0.62x** | 0.688x [0.563, 0.839] | PASS |
| `vector_paths` p0@256 | 36/48 (-12) | 30.93 / 39.62 | 0.785x | 0.885 | 3.24 / 5.16 | **0.63x** | 0.952x [0.308, 2.941] | FAIL |
| `vector_paths` p0@4096 | 462/887 (-425) | 79.65 / 126.40 | 0.583x | 0.638 | 27.58 / 46.78 | **0.59x** | 0.628x [0.527, 0.749] | PASS |

### 4.3 Linux `x86_64` Native (`ryzen-8845hs`, pinned `cpu=8`, `46` Scenarios vs Rust `-O3`)

- **Gate set (`34` `same_output` scenarios)**: `8/34` PASS (`UB95 <= 1.03x`: 3x `cropbox_rotate_2page`, `encrypted_aes_256`, `page_rotation_90@4096`, `path_rendering_16@4096`, `pdfjs_cid_cff`, `pdfjs_simpletype3font`); per-case steady geomean **`1.8370x`** (down from `2.144x` on `5222e4f0`), `TOTAL` steady sum **`2.5719x`** `[2.3549, 2.8088]` (overall FAIL).
- **Diagnostic set (`12` `diag-fma` scenarios)**: `2/12` faster (`pattern_shading_type6_2@1024` `0.297x [0.253, 0.350]`, `page_rotation_90@1024` `0.855x [0.789, 0.927]`); per-case steady geomean **`1.7955x`** (down from `2.110x`), `TOTAL` steady sum **`0.5244x`** `[0.4425, 0.6215]`.
- **Combined `46` scenarios**: per-case steady geomean **`1.8261x`** (down from `2.1353x` on `5222e4f0`); **`TOTAL` steady sum `0.7152x [0.6081, 0.8411]`** (driven by `pattern_shading_type6_2` weight in the un-normalized sum). Full-stack improvement vs `5222e4f0`: steady ratio-of-ratios **`0.8552x`** (`-14.48%`), cold **`0.9376x`** (`-6.24%`).

<details><summary>Linux <code>x86_64</code> Gate Set (<code>34</code> <code>same_output</code>) &amp; Rust-FMA Diagnostic Set (<code>12</code>)</summary>

#### Gate Set (`34` `same_output`)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `cropbox_rotate_2page` p1@1024 | 1.98 / 3.32 | 3.62 / 5.86 | 0.62x | 0.599x [0.546, 0.657] | 7.46 / 9.06 (0.82x) | PASS |
| `cropbox_rotate_2page` p1@256 | 0.30 / 0.42 | 0.17 / 0.29 | 0.59x | 0.567x [0.447, 0.720] | 0.18 / 0.30 (0.61x) | PASS |
| `cropbox_rotate_2page` p1@4096 | 4.30 / 6.49 | 6.68 / 12.90 | 0.52x | 0.594x [0.445, 0.794] | 13.88 / 20.19 (0.69x) | PASS |
| `encrypted_aes_256` p0@1024 | 4.49 / 5.44 | 9.93 / 11.18 | 0.89x | 0.830x [0.733, 0.941] | 16.52 / 11.87 (1.39x) | PASS |
| `font_cid_2` p0@1024 | 4.57 / 5.10 | 11.93 / 10.23 | 1.17x | 1.009x [0.846, 1.203] | 18.75 / 15.07 (1.24x) | FAIL |
| `font_truetype_7` p1@1024 | 15.74 / 9.64 | 53.99 / 28.43 | 1.90x | 2.036x [1.842, 2.250] | 59.75 / 29.99 (1.99x) | FAIL |
| `font_type1_10` p0@1024 | 37.74 / 20.81 | 63.99 / 31.56 | 2.03x | 2.134x [1.901, 2.394] | 70.57 / 33.33 (2.12x) | FAIL |
| `font_type1_cff_5` p0@1024 | 10.13 / 6.55 | 26.29 / 17.53 | 1.50x | 1.587x [1.258, 2.003] | 31.64 / 18.40 (1.72x) | FAIL |
| `fonts_type1_latex` p0@1024 | 25.75 / 15.43 | 96.47 / 42.04 | 2.29x | 2.343x [2.195, 2.503] | 99.99 / 43.39 (2.30x) | FAIL |
| `image_ccit_3` p0@1024 | 66.86 / 10.28 | 237.92 / 23.45 | 10.15x | 10.749x [9.349, 12.359] | 239.38 / 24.13 (9.92x) | FAIL |
| `image_jbig2_2` p0@1024 | 134.40 / 28.94 | 544.26 / 71.67 | 7.59x | 7.685x [6.782, 8.707] | 545.85 / 72.34 (7.55x) | FAIL |
| `image_jbig2_crash` p0@1024 | 82.02 / 18.28 | 303.59 / 42.47 | 7.15x | 6.681x [5.770, 7.736] | 304.71 / 42.83 (7.11x) | FAIL |
| `image_rgb8_jpg` p0@1024 | 17.74 / 7.52 | 61.21 / 20.94 | 2.92x | 3.231x [2.603, 4.010] | 69.22 / 22.74 (3.04x) | FAIL |
| `image_rgba8_icc` p0@1024 | 25.73 / 9.53 | 64.58 / 25.24 | 2.56x | 3.237x [2.447, 4.284] | 74.18 / 26.56 (2.79x) | FAIL |
| `integration_coat_of_arms` p0@256 | 28.05 / 9.74 | 96.77 / 30.24 | 3.20x | 3.522x [3.035, 4.087] | 96.82 / 30.31 (3.19x) | FAIL |
| `mask_luminosity` p0@1024 | 27.50 / 14.70 | 82.89 / 34.38 | 2.41x | 2.821x [2.442, 3.259] | 85.44 / 41.44 (2.06x) | FAIL |
| `page_rotation_90` p0@256 | 0.59 / 0.55 | 0.88 / 0.56 | 1.58x | 1.485x [1.010, 2.183] | 0.92 / 0.60 (1.53x) | FAIL |
| `page_rotation_90` p0@4096 | 21.92 / 31.85 | 40.46 / 74.83 | 0.54x | 0.475x [0.406, 0.556] | 80.45 / 81.85 (0.98x) | PASS |
| `path_rendering_16` p0@1024 | 6.95 / 5.62 | 18.97 / 14.82 | 1.28x | 1.288x [1.123, 1.478] | 26.00 / 16.23 (1.60x) | FAIL |
| `path_rendering_16` p0@256 | 2.45 / 1.32 | 8.09 / 2.33 | 3.47x | 3.634x [3.144, 4.201] | 8.13 / 2.37 (3.44x) | FAIL |
| `path_rendering_16` p0@4096 | 63.27 / 100.07 | 147.97 / 290.58 | 0.51x | 0.513x [0.436, 0.605] | 260.52 / 388.72 (0.67x) | PASS |
| `pattern_shading_type2_many` p0@1024 | 35.12 / 17.58 | 159.04 / 62.17 | 2.56x | 3.226x [2.802, 3.713] | 162.00 / 62.59 (2.59x) | FAIL |
| `pattern_tiling_nested` p0@1024 | 33.19 / 8.49 | 134.59 / 25.45 | 5.29x | 5.146x [4.225, 6.268] | 144.74 / 26.88 (5.39x) | FAIL |
| `pdfjs_alphatrans` p0@1024 | 10.18 / 7.81 | 29.32 / 17.57 | 1.67x | 1.480x [1.194, 1.836] | 37.66 / 18.41 (2.05x) | FAIL |
| `pdfjs_arabiccidtruetype` p0@1024 | 7.79 / 6.01 | 17.88 / 15.28 | 1.17x | 1.228x [1.012, 1.488] | 24.17 / 18.20 (1.33x) | FAIL |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 8.27 / 5.42 | 25.71 / 6.94 | 3.70x | 4.516x [3.800, 5.366] | 33.07 / 7.79 (4.24x) | FAIL |
| `pdfjs_cid_cff` p0@1024 | 3.79 / 5.14 | 9.42 / 12.36 | 0.76x | 0.822x [0.658, 1.027] | 14.55 / 13.04 (1.12x) | PASS |
| `pdfjs_freeculture` p1@1024 | 19.36 / 12.25 | 41.51 / 25.54 | 1.63x | 1.588x [1.436, 1.756] | 51.22 / 26.85 (1.91x) | FAIL |
| `pdfjs_simpletype3font` p0@1024 | 3.34 / 4.73 | 5.89 / 10.20 | 0.58x | 0.562x [0.477, 0.662] | 11.97 / 10.86 (1.10x) | PASS |
| `resvg_masking_mask_with_image` p0@1024 | 30.77 / 10.77 | 104.03 / 30.22 | 3.44x | 3.724x [3.443, 4.028] | 106.41 / 34.89 (3.05x) | FAIL |
| `stream_jpx_1` p2@1024 | 20.86 / 13.04 | 96.89 / 29.69 | 3.26x | 3.092x [2.670, 3.581] | 101.11 / 30.38 (3.33x) | FAIL |
| `text_standard14` p0@1024 | 10.36 / 6.86 | 30.03 / 20.56 | 1.46x | 1.561x [1.355, 1.798] | 38.84 / 24.58 (1.58x) | FAIL |
| `vector_paths` p0@256 | 0.76 / 0.83 | 1.50 / 1.09 | 1.38x | 1.673x [1.474, 1.898] | 1.53 / 1.15 (1.33x) | FAIL |
| `xref_invalid_offsets` p0@1024 | 2.15 / 2.42 | 6.63 / 5.96 | 1.11x | 1.195x [1.097, 1.301] | 7.46 / 6.04 (1.24x) | FAIL |

#### Diagnostic Set (`12` Rust-FMA)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `corpus_0004641` p43@1024 | 265.66 / 58.02 | 985.22 / 207.74 | 4.74x | 4.529x [4.048, 5.068] | 986.91 / 208.42 (4.74x) | DIAG (Rust FMA) |
| `font_type3_filled_glyphs` p0@1024 | 16.22 / 17.87 | 63.40 / 64.41 | 0.98x | 0.950x [0.836, 1.079] | 66.06 / 67.45 (0.98x) | DIAG (Rust FMA) |
| `font_vertical` p0@1024 | 10.35 / 6.37 | 32.07 / 10.95 | 2.93x | 2.696x [2.033, 3.575] | 38.45 / 11.62 (3.31x) | DIAG (Rust FMA) |
| `image_cmyk_icc_jpg` p0@1024 | 69.93 / 29.77 | 242.41 / 93.46 | 2.59x | 2.830x [2.439, 3.283] | 249.49 / 101.62 (2.46x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@1024 | 60.44 / 20.92 | 241.96 / 51.45 | 4.70x | 4.374x [3.799, 5.036] | 252.30 / 52.76 (4.78x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@4096 | 201.57 / 134.42 | 650.89 / 411.81 | 1.58x | 1.548x [1.362, 1.760] | 781.17 / 540.60 (1.45x) | DIAG (Rust FMA) |
| `page_rotation_90` p0@1024 | 3.65 / 4.24 | 7.62 / 9.77 | 0.78x | 0.855x [0.789, 0.927] | 13.19 / 10.38 (1.27x) | DIAG (Rust FMA) |
| `pattern_shading_type6_2` p0@1024 | 603.87 / 2108.72 | 2584.24 / 8604.48 | 0.30x | 0.297x [0.253, 0.350] | 2592.27 / 8606.04 (0.30x) | DIAG (Rust FMA) |
| `pdfjs_cmykjpeg` p0@1024 | 34.46 / 20.78 | 31.16 / 16.72 | 1.86x | 1.842x [1.677, 2.023] | 38.91 / 24.77 (1.57x) | DIAG (Rust FMA) |
| `stream_jpx_5` p0@1024 | 102.46 / 30.26 | 381.43 / 100.62 | 3.79x | 3.716x [3.532, 3.910] | 391.58 / 101.62 (3.85x) | DIAG (Rust FMA) |
| `vector_paths` p0@1024 | 5.03 / 6.20 | 11.66 / 3.88 | 3.00x | 3.012x [2.847, 3.186] | 18.92 / 4.55 (4.16x) | DIAG (Rust FMA) |
| `vector_paths` p0@4096 | 33.66 / 44.35 | 53.20 / 58.44 | 0.91x | 0.964x [0.807, 1.151] | 116.20 / 88.88 (1.31x) | DIAG (Rust FMA) |

</details>

### 4.4 macOS `arm64` Native (`apple-m5-max`, `46` Scenarios vs Rust `-O3`)

- **Gate set (`34` `same_output` scenarios)**: `3/34` PASS (`UB95 <= 1.03x`: `cropbox_rotate_2page@256`, `cropbox_rotate_2page@4096`, `pdfjs_simpletype3font`; `cropbox_rotate_2page@1024` is `1.005x [0.901, 1.121]`); per-case steady geomean **`2.8529x`** (down from `3.451x` on `5222e4f0`), `TOTAL` steady sum **`5.3132x`** `[5.1684, 5.4621]` (overall FAIL).
- **Diagnostic set (`12` `diag-fma` scenarios)**: `1/12` faster (`pattern_shading_type6_2@1024` `0.873x [0.856, 0.890]`); per-case steady geomean **`2.2721x`** (down from `2.810x`), `TOTAL` steady sum **`1.2201x`** `[1.1866, 1.2546]`.
- **Combined `46` scenarios**: per-case steady geomean **`2.6884x`** (down from `3.2712x` on `5222e4f0`), **`TOTAL` steady sum `1.5615x [1.5029, 1.6225]`** (`sd=4.02%`). Full-stack improvement vs `5222e4f0`: steady ratio-of-ratios **`0.8218x`** (`-17.82%`), cold **`0.8880x`** (`-11.20%`).

<details><summary>macOS <code>arm64</code> Gate Set (<code>34</code> <code>same_output</code>) &amp; Rust-FMA Diagnostic Set (<code>12</code>)</summary>

#### Gate Set (`34` `same_output`)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `cropbox_rotate_2page` p1@1024 | 0.35 / 0.37 | 0.41 / 0.43 | 0.96x | 1.005x [0.901, 1.121] | 0.55 / 0.54 (1.03x) | FAIL |
| `cropbox_rotate_2page` p1@256 | 0.08 / 0.11 | 0.06 / 0.08 | 0.78x | 0.759x [0.725, 0.794] | 0.07 / 0.09 (0.77x) | PASS |
| `cropbox_rotate_2page` p1@4096 | 0.62 / 0.93 | 0.74 / 1.20 | 0.61x | 0.559x [0.464, 0.673] | 1.02 / 1.40 (0.73x) | PASS |
| `encrypted_aes_256` p0@1024 | 1.11 / 1.04 | 2.32 / 1.47 | 1.58x | 1.570x [1.487, 1.657] | 2.54 / 1.64 (1.55x) | FAIL |
| `font_cid_2` p0@1024 | 1.35 / 0.93 | 3.47 / 1.89 | 1.84x | 1.852x [1.752, 1.957] | 3.69 / 2.05 (1.80x) | FAIL |
| `font_truetype_7` p1@1024 | 6.83 / 3.12 | 24.20 / 8.63 | 2.80x | 2.721x [2.562, 2.889] | 24.42 / 8.79 (2.78x) | FAIL |
| `font_type1_10` p0@1024 | 16.33 / 5.27 | 23.44 / 8.44 | 2.78x | 2.862x [2.669, 3.069] | 23.65 / 8.60 (2.75x) | FAIL |
| `font_type1_cff_5` p0@1024 | 3.20 / 1.70 | 10.00 / 3.82 | 2.62x | 2.393x [2.021, 2.834] | 10.24 / 3.99 (2.56x) | FAIL |
| `fonts_type1_latex` p0@1024 | 12.37 / 5.98 | 45.83 / 20.19 | 2.27x | 2.198x [1.972, 2.450] | 46.10 / 20.37 (2.26x) | FAIL |
| `image_ccit_3` p0@1024 | 32.90 / 2.99 | 133.07 / 9.99 | 13.32x | 14.201x [12.106, 16.659] | 133.25 / 10.12 (13.17x) | FAIL |
| `image_jbig2_2` p0@1024 | 84.27 / 11.96 | 333.68 / 43.76 | 7.62x | 7.848x [7.463, 8.253] | 333.91 / 43.93 (7.60x) | FAIL |
| `image_jbig2_crash` p0@1024 | 43.58 / 6.16 | 176.39 / 21.23 | 8.31x | 8.537x [8.027, 9.080] | 176.62 / 21.38 (8.26x) | FAIL |
| `image_rgb8_jpg` p0@1024 | 8.75 / 1.69 | 32.30 / 3.28 | 9.86x | 9.139x [8.188, 10.200] | 32.66 / 3.50 (9.32x) | FAIL |
| `image_rgba8_icc` p0@1024 | 8.45 / 1.82 | 31.52 / 4.00 | 7.88x | 8.041x [7.615, 8.491] | 31.86 / 4.22 (7.54x) | FAIL |
| `integration_coat_of_arms` p0@256 | 11.75 / 4.20 | 39.49 / 11.84 | 3.33x | 3.239x [3.112, 3.371] | 39.51 / 11.86 (3.33x) | FAIL |
| `mask_luminosity` p0@1024 | 12.10 / 2.52 | 46.43 / 6.83 | 6.80x | 6.816x [6.617, 7.021] | 46.75 / 7.06 (6.62x) | FAIL |
| `page_rotation_90` p0@256 | 0.20 / 0.17 | 0.37 / 0.18 | 1.98x | 1.982x [1.946, 2.019] | 0.38 / 0.19 (1.94x) | FAIL |
| `page_rotation_90` p0@4096 | 2.82 / 2.59 | 4.49 / 3.62 | 1.24x | 1.228x [1.179, 1.279] | 5.66 / 4.45 (1.27x) | FAIL |
| `path_rendering_16` p0@1024 | 2.11 / 1.16 | 5.96 / 2.49 | 2.40x | 2.400x [2.355, 2.445] | 6.21 / 2.67 (2.33x) | FAIL |
| `path_rendering_16` p0@256 | 1.12 / 0.42 | 3.40 / 0.86 | 3.94x | 3.874x [3.588, 4.183] | 3.42 / 0.88 (3.90x) | FAIL |
| `path_rendering_16` p0@4096 | 12.77 / 13.21 | 25.49 / 16.07 | 1.59x | 1.618x [1.496, 1.751] | 30.92 / 19.50 (1.59x) | FAIL |
| `pattern_shading_type2_many` p0@1024 | 17.99 / 4.67 | 69.47 / 16.29 | 4.27x | 3.976x [3.454, 4.578] | 69.57 / 16.36 (4.25x) | FAIL |
| `pattern_tiling_nested` p0@1024 | 16.01 / 2.15 | 60.33 / 5.42 | 11.14x | 10.986x [10.673, 11.308] | 60.66 / 5.65 (10.73x) | FAIL |
| `pdfjs_alphatrans` p0@1024 | 2.75 / 1.26 | 8.58 / 2.47 | 3.47x | 3.469x [3.323, 3.620] | 8.79 / 2.63 (3.34x) | FAIL |
| `pdfjs_arabiccidtruetype` p0@1024 | 2.46 / 1.55 | 7.38 / 3.56 | 2.07x | 2.399x [1.712, 3.364] | 7.61 / 3.72 (2.05x) | FAIL |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 2.99 / 1.07 | 11.00 / 1.95 | 5.63x | 5.711x [5.463, 5.970] | 11.22 / 2.12 (5.30x) | FAIL |
| `pdfjs_cid_cff` p0@1024 | 0.90 / 0.96 | 1.81 / 1.64 | 1.10x | 1.054x [0.958, 1.158] | 2.09 / 1.81 (1.15x) | FAIL |
| `pdfjs_freeculture` p1@1024 | 6.83 / 3.19 | 15.63 / 5.98 | 2.61x | 2.705x [2.604, 2.810] | 15.94 / 6.21 (2.57x) | FAIL |
| `pdfjs_simpletype3font` p0@1024 | 0.57 / 0.74 | 0.67 / 1.25 | 0.54x | 0.553x [0.521, 0.587] | 0.90 / 1.42 (0.63x) | PASS |
| `resvg_masking_mask_with_image` p0@1024 | 13.25 / 2.56 | 51.59 / 6.74 | 7.66x | 7.476x [6.983, 8.005] | 51.90 / 6.96 (7.46x) | FAIL |
| `stream_jpx_1` p2@1024 | 9.90 / 3.16 | 37.11 / 8.94 | 4.15x | 4.009x [3.763, 4.271] | 37.33 / 9.10 (4.10x) | FAIL |
| `text_standard14` p0@1024 | 3.30 / 1.96 | 10.19 / 4.20 | 2.43x | 2.540x [2.314, 2.789] | 10.46 / 4.39 (2.38x) | FAIL |
| `vector_paths` p0@256 | 0.25 / 0.18 | 0.51 / 0.30 | 1.67x | 1.700x [1.653, 1.748] | 0.52 / 0.32 (1.65x) | FAIL |
| `xref_invalid_offsets` p0@1024 | 0.96 / 0.60 | 2.68 / 1.08 | 2.49x | 2.484x [2.427, 2.542] | 2.71 / 1.10 (2.46x) | FAIL |

#### Diagnostic Set (`12` Rust-FMA)

| Scenario | Cold ms (F/R) | Steady ms (F/R) | Steady Med Ratio | `aa_stats` Geo [`LB95`, `UB95`] | `render+copy` ms (F/R) | Verdict |
|---|---:|---:|---:|---|---:|---|
| `corpus_0004641` p43@1024 | 127.70 / 18.96 | 508.34 / 65.51 | 7.76x | 7.650x [7.546, 7.756] | 508.58 / 65.68 (7.74x) | DIAG (Rust FMA) |
| `font_type3_filled_glyphs` p0@1024 | 11.00 / 7.15 | 41.53 / 26.90 | 1.54x | 1.526x [1.445, 1.612] | 41.62 / 26.97 (1.54x) | DIAG (Rust FMA) |
| `font_vertical` p0@1024 | 3.24 / 1.79 | 9.78 / 4.04 | 2.42x | 2.475x [2.370, 2.586] | 9.99 / 4.21 (2.38x) | DIAG (Rust FMA) |
| `image_cmyk_icc_jpg` p0@1024 | 27.05 / 8.07 | 103.31 / 26.94 | 3.83x | 3.835x [3.688, 3.989] | 103.76 / 27.17 (3.82x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@1024 | 17.96 / 6.32 | 62.49 / 19.25 | 3.25x | 3.266x [3.186, 3.349] | 62.74 / 19.44 (3.23x) | DIAG (Rust FMA) |
| `integration_coat_of_arms` p0@4096 | 49.83 / 24.59 | 167.45 / 60.15 | 2.78x | 2.795x [2.761, 2.830] | 171.72 / 63.61 (2.70x) | DIAG (Rust FMA) |
| `page_rotation_90` p0@1024 | 0.74 / 0.81 | 1.42 / 1.16 | 1.23x | 1.200x [1.158, 1.243] | 1.63 / 1.31 (1.24x) | DIAG (Rust FMA) |
| `pattern_shading_type6_2` p0@1024 | 509.43 / 600.52 | 2033.51 / 2317.48 | 0.88x | 0.873x [0.856, 0.890] | 2033.96 / 2317.70 (0.88x) | DIAG (Rust FMA) |
| `pdfjs_cmykjpeg` p0@1024 | 11.96 / 3.24 | 8.68 / 2.08 | 4.17x | 3.998x [3.630, 4.402] | 8.91 / 2.25 (3.95x) | DIAG (Rust FMA) |
| `stream_jpx_5` p0@1024 | 57.71 / 17.18 | 221.00 / 64.88 | 3.41x | 3.598x [3.214, 4.029] | 221.45 / 65.11 (3.40x) | DIAG (Rust FMA) |
| `vector_paths` p0@1024 | 0.96 / 0.88 | 1.83 / 1.66 | 1.11x | 1.134x [1.066, 1.205] | 2.09 / 1.85 (1.13x) | DIAG (Rust FMA) |
| `vector_paths` p0@4096 | 5.34 / 4.82 | 7.82 / 6.97 | 1.12x | 1.095x [1.020, 1.176] | 10.03 / 8.57 (1.17x) | DIAG (Rust FMA) |

</details>

## 5. macOS `arm64` Hotspot Profile (`folio_prof` W3A+W3B, `5222e4f0 -> 7a164387`)

Measured on `apple-m5-max` comparing `5222e4f0` vs `7a164387` built from the identical source (`--release --profile=cpu,alloc` with `PION_PROF_MODES=3` and `--release --profile=rc` with `PION_PROF_MODES=4`):

- Pure toolchain RC traffic dropped dramatically across every profiled workload: **`-25.11%`** (`path_rendering_16@4096`), **`-37.09%`** (`integration_coat_of_arms@4096`), **`-72.47%`** (`page_rotation_90@4096`), **`-81.36%`** (`fireworks@1024`), and **`-82.39%`** (`pdftc_900k_0907@1024`, eliminating `~58.3M` RC ops in 3 renders).
- Instrumented CPU time (`cpu_ms`) fell **`-17.7%` to `-39.9%`** across all 5 cases (`hw_cycles -19.4%..-32.4%`, `hw_instructions -3.0%..-22.3%`).
- Previous `#1` ARC hotspots (`rect.pion:54`, `soft_mask.pion:145`, `image_pixels.pion:309`) dropped out of Top 5 RC sites; remaining RC bottlenecks are `PdfFunction::eval_into` (`pdf_function.pion:306`, `64.3%` in `fireworks@1024`) and `resample_rows_into` (`image_resample.pion:199`, `45.9%` in `pdftc_900k_0907@1024`).

| Scenario | `cpu+alloc` reps / samples | CPU ms (`5222 -> 7a16`) | Managed Alloc (`5222 -> 7a16`) | RC `inc` / `dec` / `destroy` (`5222 -> 7a16`, total Δ) | Dominant Non-`sha_block` Self CPU (`7a16`) | Dominant RC Sites (`7a16`) |
|---|---:|---:|---:|---|---|---|
| `path_rendering_16@4096` | 80 / 1062 | 2155.5 -> **1774.2** (-17.7%) | 152.31 -> 149.70 MiB (3,385,232x) | 5 reps: 424,685 / 637,267 / 213,004 (`1,702,424` -> `1,274,956`, **-25.11%**) | `intersect_with` 16.1%; `fine_fill_solid_bytes` 13.6%; `[external]` 8.2%; `pion_simd_over_solid_mask_rgba8` 7.2%; `Fine::row_mask` 6.8% | `read_instruction` (rc:scope_drop, 6.3% @ `packages/folio_syntax/src/content.pion:178`); `Ctx::interpret` (rc:other, 5.4% @ `packages/folio_interpret/src/ops.pion:361`) |
| `page_rotation_90@4096` | 200 / 263 | 811.5 -> **487.7** (-39.9%) | 16.74 -> 16.62 MiB (350,403x) | 10 reps: 114,552 / 132,960 / 18,830 (`967,580` -> `266,342`, **-72.47%**) | `fine_pack_bytes` 23.3%; `fine_fill_solid_bytes` 10.3%; `strip_render` 9.9%; `intersect_with` 8.1%; `[external]` 7.6% | `Fine::paint_fill` (rc:other, 13.7% @ `packages/sparse_strip/src/fine.pion:152`); `Fine::paint_fill` (rc:scope_drop, 13.7% @ `packages/sparse_strip/src/fine.pion:193`) |
| `integration_coat_of_arms@4096` | 30 / 2334 | 4709.4 -> **3606.8** (-23.4%) | 347.61 -> 347.30 MiB (7,576,238x) | 5 reps: 4,260,237 / 5,523,675 / 1,263,860 (`17,561,826` -> `11,047,772`, **-37.09%**) | `strip_render` 25.5%; `pion_prof_capture_stack` 7.3%; `[external]` 7.2%; `pion_prof_record_stack` 5.6%; `Tiles::sort_tiles` 5.1% | `Tiles::push_row_extents` (rc:other, 9.4% @ `packages/sparse_strip/src/tile.pion:306`); `Tiles::push_row_extents` (rc:scope_drop, 9.4% @ `packages/sparse_strip/src/tile.pion:306`) |
| `fireworks@1024` | 15 / 1137 | 3393.6 -> **2182.0** (-35.7%) | 93.20 -> 91.80 MiB (2,006,446x) | 3 reps: 2,227,054 / 2,696,279 / 469,647 (`28,929,882` -> `5,392,980`, **-81.36%**) | `radial_shading_t` 12.4%; `ShadingTexture::set` 7.1%; `[external]` 6.9%; `compose_blend_channel` 6.8%; `pion_prof_record_stack` 6.1% | `PdfFunction::eval_into` (rc:scope_drop, 32.2% @ `packages/folio_render/src/pdf_function.pion:306`); `PdfFunction::eval_into` (rc:other, 32.2% @ `packages/folio_render/src/pdf_function.pion:306`) |
| `pdftc_900k_0907@1024` | 5 / 1067 | 3113.4 -> **1917.3** (-38.4%) | 129.93 -> 128.79 MiB (2,860,809x) | 3 reps: 4,515,960 / 6,233,434 / 1,717,896 (`70,801,394` -> `12,467,290`, **-82.39%**) | `sample_filter` 29.2%; `[external]` 20.6%; `pion_prof_capture_stack` 8.2%; `prepare_image_at_resolution` 5.8%; `pion_prof_record_stack` 4.7% | `resample_rows_into` (rc:scope_drop, 22.9% @ `packages/folio_render/src/image_resample.pion:199`); `resample_rows_into` (rc:other, 22.9% @ `packages/folio_render/src/image_resample.pion:199`) |


<details><summary><code>path_rendering_16@4096</code> — CPU+Alloc reps=80 (1062 samples, 211 in <code>sha_block</code>), RC reps=5 (<code>5222</code> 1,702,424 -> <code>7a16</code> 1,274,956, -25.11%)</summary>

- **Counters (`5222e4f0 -> 7a164387`)**: `cpu_ms` 2155.5 -> 1774.2 (-17.69%); `hw_instructions` 23,683,681,772 -> 22,970,068,233 (-3.01%); `hw_cycles` 5,623,164,954 -> 4,534,573,757 (-19.36%); RC `inc` 635,360 -> 424,685 (-33.16%), `dec` 851,001 -> 637,267 (-25.12%), `destroy` 216,063 -> 213,004, `immortal` 54,336 -> 30,060; `peak_rss` 68,048 KiB.

| # | Function (Self CPU Top 20, `7a164387`) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `sha_block` | 19.87% (211) | 0.00% | 19.87% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 2 | `intersect_with` | 12.90% (137) | 16.10% | 13.47% | `user` | `packages/sparse_strip/src/clip.pion:157` |
| 3 | `fine_fill_solid_bytes` | 10.92% (116) | 13.63% | 10.92% | `user` | `packages/sparse_strip/src/fine.pion:427` |
| 4 | `[external]` | 6.59% (70) | 8.23% | 100.00% | `external` | - |
| 5 | `pion_simd_over_solid_mask_rgba8` | 5.74% (61) | 7.17% | 5.74% | `external` | - |
| 6 | `Fine::row_mask` | 5.46% (58) | 6.82% | 5.46% | `user` | `packages/sparse_strip/src/fine.pion:134` |
| 7 | `pion_prof_record_stack` | 5.08% (54) | 6.35% | 6.69% | `runtime_std` | - |
| 8 | `pion_prof_capture_stack` | 4.99% (53) | 6.23% | 4.99% | `runtime_std` | - |
| 9 | `rect_render` | 4.90% (52) | 6.11% | 5.08% | `user` | `packages/sparse_strip/src/rect.pion:17` |
| 10 | `fine_pack_bytes` | 3.48% (37) | 4.35% | 3.48% | `user` | `packages/sparse_strip/src/fine.pion:455` |
| 11 | `pion_prof_on_alloc` | 2.54% (27) | 3.17% | 12.99% | `runtime_std` | - |
| 12 | `pion_prof_on_rc_dec` | 1.51% (16) | 1.88% | 1.51% | `runtime_std` | - |
| 13 | `read_instruction` | 1.22% (13) | 1.53% | 13.28% | `user` | `packages/folio_syntax/src/content.pion:183` |
| 14 | `pion_prof_type_slot` | 1.22% (13) | 1.53% | 1.22% | `runtime_std` | - |
| 15 | `pion_rc_dec` | 1.22% (13) | 1.53% | 2.82% | `runtime_rc` | - |
| 16 | `pion_alloc_uninit` | 1.04% (11) | 1.29% | 13.94% | `runtime_mem` | - |
| 17 | `strip_render` | 1.04% (11) | 1.29% | 1.04% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 18 | `pion_prof_on_retire` | 1.04% (11) | 1.29% | 1.79% | `runtime_std` | - |
| 19 | `pion_prof_on_rc_inc` | 0.94% (10) | 1.18% | 0.94% | `runtime_std` | - |
| 20 | `read_number_simple` | 0.85% (9) | 1.06% | 3.39% | `user` | `packages/folio_syntax/src/number.pion:140` |

| # | Top Managed Self Alloc Function (`7a164387`) | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `read_instruction` | 37,765,760 | 875,920 | `packages/folio_syntax/src/content.pion:183` |
| 2 | `number_from_parts` | 21,393,760 | 534,844 | `packages/folio_syntax/src/number.pion:123` |
| 3 | `read_operator` | 16,373,760 | 341,120 | `packages/folio_syntax/src/content.pion:230` |
| 4 | `Ctx::interpret` | 13,655,680 | 341,360 | `packages/folio_interpret/src/ops.pion:357` |
| 5 | `convert` | 12,456,960 | 243,520 | `packages/folio_interpret/src/content.pion:32` |
| 6 | `dispatch` | 12,077,440 | 243,680 | `packages/folio_syntax/src/content.pion:564` |
| 7 | `Ctx::fill_path_impl` | 10,787,840 | 192,640 | `packages/folio_interpret/src/ops.pion:198` |
| 8 | `n2` | 7,776,000 | 194,400 | `packages/folio_syntax/src/content.pion:484` |
| 9 | `Path::fast_bounding_box` | 5,384,960 | 96,160 | `packages/folio_interpret/src/geom.pion:230` |
| 10 | `Path::as_rect` | 5,376,000 | 96,000 | `packages/folio_interpret/src/geom.pion:510` |

| # | Top RC Site (`7a164387`) | Reason | Count | Share % | Location |
|---:|---|---|---:|---:|---|
| 1 | `read_instruction` | `rc:scope_drop` | 66,850 | 6.30% | `packages/folio_syntax/src/content.pion:178` |
| 2 | `Ctx::interpret` | `rc:other` | 57,855 | 5.45% | `packages/folio_interpret/src/ops.pion:361` |
| 3 | `Ctx::interpret` | `rc:scope_drop` | 51,770 | 4.87% | `packages/folio_interpret/src/ops.pion:361` |
| 4 | `dispatch` | `rc:other` | 48,600 | 4.58% | `packages/folio_syntax/src/content.pion:568` |
| 5 | `read_instruction` | `rc:other` | 33,435 | 3.15% | `packages/folio_syntax/src/content.pion:178` |

</details>

<details><summary><code>page_rotation_90@4096</code> — CPU+Alloc reps=200 (263 samples, 40 in <code>sha_block</code>), RC reps=10 (<code>5222</code> 967,580 -> <code>7a16</code> 266,342, -72.47%)</summary>

- **Counters (`5222e4f0 -> 7a164387`)**: `cpu_ms` 811.5 -> 487.7 (-39.90%); `hw_instructions` 8,489,991,418 -> 7,320,341,911 (-13.78%); `hw_cycles` 1,957,457,845 -> 1,480,374,998 (-24.37%); RC `inc` 465,048 -> 114,552 (-75.37%), `dec` 483,579 -> 132,960 (-72.51%), `destroy` 18,953 -> 18,830, `immortal` 4,968 -> 4,106; `peak_rss` 21,184 KiB.

| # | Function (Self CPU Top 20, `7a164387`) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `fine_pack_bytes` | 19.77% (52) | 23.32% | 19.77% | `user` | `packages/sparse_strip/src/fine.pion:455` |
| 2 | `sha_block` | 15.21% (40) | 0.00% | 15.21% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 3 | `fine_fill_solid_bytes` | 8.75% (23) | 10.31% | 8.75% | `user` | `packages/sparse_strip/src/fine.pion:427` |
| 4 | `strip_render` | 8.37% (22) | 9.87% | 9.89% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 5 | `intersect_with` | 6.84% (18) | 8.07% | 9.13% | `user` | `packages/sparse_strip/src/clip.pion:157` |
| 6 | `[external]` | 6.46% (17) | 7.62% | 100.00% | `external` | - |
| 7 | `pion_simd_fill_rgba8` | 4.94% (13) | 5.83% | 4.94% | `external` | - |
| 8 | `pion_prof_capture_stack` | 3.80% (10) | 4.48% | 3.80% | `runtime_std` | - |
| 9 | `pion_simd_over_solid_mask_rgba8` | 3.42% (9) | 4.04% | 3.42% | `external` | - |
| 10 | `Fine::row_mask` | 2.66% (7) | 3.14% | 2.66% | `user` | `packages/sparse_strip/src/fine.pion:134` |
| 11 | `Tiles::sort_tiles` | 2.28% (6) | 2.69% | 2.28% | `user` | `packages/sparse_strip/src/tile.pion:188` |
| 12 | `pion_prof_record_stack` | 1.90% (5) | 2.24% | 1.90% | `runtime_std` | - |
| 13 | `RowIter::next` | 1.14% (3) | 1.35% | 1.14% | `user` | `packages/sparse_strip/src/clip.pion:98` |
| 14 | `pion_rc_dec` | 1.14% (3) | 1.35% | 1.90% | `runtime_rc` | - |
| 15 | `read_instruction` | 0.76% (2) | 0.90% | 4.18% | `user` | `packages/folio_syntax/src/content.pion:183` |
| 16 | `ByteBuf::reserve` | 0.76% (2) | 0.90% | 0.76% | `user` | `packages/sparse_strip/src/util.pion:227` |
| 17 | `Bucketer::alloc_cmd_chunk` | 0.76% (2) | 0.90% | 0.76% | `user` | `packages/sparse_strip/src/coarse.pion:455` |
| 18 | `Bucketer::ensure_row_layers` | 0.76% (2) | 0.90% | 0.76% | `user` | `packages/sparse_strip/src/coarse.pion:512` |
| 19 | `ByteBuf::extend_from` | 0.76% (2) | 0.90% | 0.76% | `user` | `packages/sparse_strip/src/util.pion:261` |
| 20 | `Fine::paint_fill` | 0.76% (2) | 0.90% | 8.37% | `user` | `packages/sparse_strip/src/fine.pion:192` |

| # | Top Managed Self Alloc Function (`7a164387`) | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `read_instruction` | 3,718,400 | 88,000 | `packages/folio_syntax/src/content.pion:183` |
| 2 | `number_from_parts` | 2,529,480 | 63,237 | `packages/folio_syntax/src/number.pion:123` |
| 3 | `read_operator` | 1,190,400 | 24,800 | `packages/folio_syntax/src/content.pion:230` |
| 4 | `convert` | 1,124,800 | 19,000 | `packages/folio_interpret/src/content.pion:32` |
| 5 | `dispatch` | 1,113,600 | 19,000 | `packages/folio_syntax/src/content.pion:564` |
| 6 | `Ctx::interpret` | 1,019,200 | 25,400 | `packages/folio_interpret/src/ops.pion:357` |
| 7 | `n6` | 544,000 | 6,800 | `packages/folio_syntax/src/content.pion:511` |
| 8 | `GState::copy` | 537,600 | 8,000 | `packages/folio_interpret/src/state.pion:102` |
| 9 | `n2` | 408,000 | 10,200 | `packages/folio_syntax/src/content.pion:484` |
| 10 | `RenderContext::new` | 377,600 | 5,800 | `packages/sparse_strip/src/sparse_strip.pion:88` |

| # | Top RC Site (`7a164387`) | Reason | Count | Share % | Location |
|---:|---|---|---:|---:|---|
| 1 | `Fine::paint_fill` | `rc:other` | 33,970 | 13.72% | `packages/sparse_strip/src/fine.pion:152` |
| 2 | `Fine::paint_fill` | `rc:scope_drop` | 33,970 | 13.72% | `packages/sparse_strip/src/fine.pion:193` |
| 3 | `intersect_with` | `rc:scope_drop` | 21,780 | 8.80% | `packages/sparse_strip/src/util.pion:266` |
| 4 | `intersect_with` | `rc:other` | 21,780 | 8.80% | `packages/sparse_strip/src/util.pion:266` |
| 5 | `fine_rasterize` | `rc:other` | 7,680 | 3.10% | `packages/sparse_strip/src/fine.pion:152` |

</details>

<details><summary><code>integration_coat_of_arms@4096</code> — CPU+Alloc reps=30 (2334 samples, 197 in <code>sha_block</code>), RC reps=5 (<code>5222</code> 17,561,826 -> <code>7a16</code> 11,047,772, -37.09%)</summary>

- **Counters (`5222e4f0 -> 7a164387`)**: `cpu_ms` 4709.4 -> 3606.8 (-23.41%); `hw_instructions` 47,841,610,855 -> 44,347,378,223 (-7.30%); `hw_cycles` 12,376,024,612 -> 9,814,178,437 (-20.70%); RC `inc` 7,516,295 -> 4,260,237 (-43.32%), `dec` 8,780,702 -> 5,523,675 (-37.09%), `destroy` 1,264,829 -> 1,263,860, `immortal` 130,018 -> 82,456; `peak_rss` 79,856 KiB.

| # | Function (Self CPU Top 20, `7a164387`) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `strip_render` | 23.35% (545) | 25.50% | 25.15% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 2 | `sha_block` | 8.44% (197) | 0.00% | 8.44% | `user` | `packages/folio/cli/src/sha256.pion:16` |
| 3 | `pion_prof_capture_stack` | 6.68% (156) | 7.30% | 6.68% | `runtime_std` | - |
| 4 | `[external]` | 6.56% (153) | 7.16% | 100.00% | `external` | - |
| 5 | `pion_prof_record_stack` | 5.14% (120) | 5.62% | 6.08% | `runtime_std` | - |
| 6 | `Tiles::sort_tiles` | 4.67% (109) | 5.10% | 4.71% | `user` | `packages/sparse_strip/src/tile.pion:188` |
| 7 | `fine_pack_bytes` | 3.60% (84) | 3.93% | 3.60% | `user` | `packages/sparse_strip/src/fine.pion:455` |
| 8 | `read_instruction` | 2.14% (50) | 2.34% | 18.25% | `user` | `packages/folio_syntax/src/content.pion:183` |
| 9 | `Fine::row_mask` | 2.06% (48) | 2.25% | 2.06% | `user` | `packages/sparse_strip/src/fine.pion:134` |
| 10 | `pion_prof_on_rc_inc` | 1.97% (46) | 2.15% | 1.97% | `runtime_std` | - |
| 11 | `pion_prof_on_rc_dec` | 1.93% (45) | 2.11% | 1.93% | `runtime_std` | - |
| 12 | `Tiles::make_tiles` | 1.84% (43) | 2.01% | 4.84% | `user` | `packages/sparse_strip/src/tile.pion:325` |
| 13 | `pion_simd_over_solid_mask_rgba8` | 1.84% (43) | 2.01% | 1.84% | `external` | - |
| 14 | `pion_prof_type_slot` | 1.80% (42) | 1.97% | 1.80% | `runtime_std` | - |
| 15 | `Tiles::push_row_extents` | 1.76% (41) | 1.92% | 2.91% | `user` | `packages/sparse_strip/src/tile.pion:286` |
| 16 | `pion_prof_on_alloc` | 1.67% (39) | 1.82% | 14.61% | `runtime_std` | - |
| 17 | `pion_simd_fill_rgba8` | 1.59% (37) | 1.73% | 1.59% | `external` | - |
| 18 | `pion_rc_dec` | 1.54% (36) | 1.68% | 3.86% | `runtime_rc` | - |
| 19 | `read_number_simple` | 1.37% (32) | 1.50% | 4.88% | `user` | `packages/folio_syntax/src/number.pion:140` |
| 20 | `pion_prof_on_retire` | 1.24% (29) | 1.36% | 1.67% | `runtime_std` | - |

| # | Top Managed Self Alloc Function (`7a164387`) | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `read_instruction` | 108,822,240 | 2,617,350 | `packages/folio_syntax/src/content.pion:183` |
| 2 | `number_from_parts` | 84,083,040 | 2,102,076 | `packages/folio_syntax/src/number.pion:123` |
| 3 | `convert` | 30,588,720 | 424,050 | `packages/folio_interpret/src/content.pion:32` |
| 4 | `dispatch` | 30,385,920 | 424,050 | `packages/folio_syntax/src/content.pion:564` |
| 5 | `n6` | 24,957,600 | 311,970 | `packages/folio_syntax/src/content.pion:511` |
| 6 | `read_operator` | 24,769,440 | 516,030 | `packages/folio_syntax/src/content.pion:230` |
| 7 | `Ctx::interpret` | 20,645,280 | 516,120 | `packages/folio_interpret/src/ops.pion:357` |
| 8 | `GState::copy` | 7,237,440 | 107,700 | `packages/folio_interpret/src/state.pion:102` |
| 9 | `Ctx::fill_path_impl` | 4,495,680 | 80,280 | `packages/folio_interpret/src/ops.pion:198` |
| 10 | `to_bez` | 3,834,960 | 75,690 | `packages/folio_render/src/renderer.pion:68` |

| # | Top RC Site (`7a164387`) | Reason | Count | Share % | Location |
|---:|---|---|---:|---:|---|
| 1 | `Tiles::push_row_extents` | `rc:other` | 922,705 | 9.43% | `packages/sparse_strip/src/tile.pion:306` |
| 2 | `Tiles::push_row_extents` | `rc:scope_drop` | 922,705 | 9.43% | `packages/sparse_strip/src/tile.pion:306` |
| 3 | `Fine::paint_fill` | `rc:other` | 755,475 | 7.72% | `packages/sparse_strip/src/fine.pion:152` |
| 4 | `Fine::paint_fill` | `rc:scope_drop` | 755,475 | 7.72% | `packages/sparse_strip/src/fine.pion:193` |
| 5 | `read_instruction` | `rc:scope_drop` | 700,440 | 7.16% | `packages/folio_syntax/src/content.pion:178` |

</details>

<details><summary><code>fireworks@1024</code> — CPU+Alloc reps=15 (1137 samples, 14 in <code>sha_block</code>), RC reps=3 (<code>5222</code> 28,929,882 -> <code>7a16</code> 5,392,980, -81.36%)</summary>

- **Counters (`5222e4f0 -> 7a164387`)**: `cpu_ms` 3393.6 -> 2182.0 (-35.70%); `hw_instructions` 48,128,402,868 -> 37,403,372,960 (-22.28%); `hw_cycles` 8,821,509,425 -> 5,966,174,102 (-32.37%); RC `inc` 13,989,595 -> 2,227,054 (-84.08%), `dec` 14,464,730 -> 2,696,279 (-81.36%), `destroy` 475,557 -> 469,647, `immortal` 71,613 -> 59,727; `peak_rss` 27,680 KiB.

| # | Function (Self CPU Top 20, `7a164387`) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `radial_shading_t` | 12.23% (139) | 12.38% | 12.23% | `user` | `packages/folio_render/src/shading.pion:305` |
| 2 | `ShadingTexture::set` | 7.04% (80) | 7.12% | 7.04% | `user` | `packages/folio_render/src/shading_texture.pion:44` |
| 3 | `[external]` | 6.86% (78) | 6.95% | 100.00% | `external` | - |
| 4 | `compose_blend_channel` | 6.68% (76) | 6.77% | 6.68% | `user` | `packages/sparse_strip/src/blend.pion:214` |
| 5 | `pion_prof_record_stack` | 5.98% (68) | 6.06% | 6.77% | `runtime_std` | - |
| 6 | `Renderer::draw_soft_mask` | 5.01% (57) | 5.08% | 57.43% | `user` | `packages/folio_render/src/soft_mask.pion:110` |
| 7 | `pion_prof_capture_stack` | 4.93% (56) | 4.99% | 4.93% | `runtime_std` | - |
| 8 | `PdfShading::analytic_rgba` | 4.75% (54) | 4.81% | 31.57% | `user` | `packages/folio_render/src/shading.pion:349` |
| 9 | `PdfFunction::eval_into` | 4.40% (50) | 4.45% | 7.83% | `user` | `packages/folio_render/src/pdf_function.pion:278` |
| 10 | `strip_render` | 2.46% (28) | 2.49% | 2.73% | `user` | `packages/sparse_strip/src/strip.pion:161` |
| 11 | `Fine::sampled_fill` | 2.20% (25) | 2.23% | 21.55% | `user` | `packages/sparse_strip/src/sampled_paint.pion:130` |
| 12 | `mixed_source` | 2.11% (24) | 2.14% | 2.11% | `user` | `packages/sparse_strip/src/blend.pion:180` |
| 13 | `vector_f32_to_u8` | 1.93% (22) | 1.96% | 1.93% | `user` | `packages/folio_render/src/vector_color.pion:67` |
| 14 | `image_coord` | 1.85% (21) | 1.87% | 4.22% | `user` | `packages/sparse_strip/src/image_sampler.pion:135` |
| 15 | `nearest_even` | 1.85% (21) | 1.87% | 1.85% | `user` | `packages/sparse_strip/src/image_sampler.pion:127` |
| 16 | `pion_prof_on_rc_dec` | 1.58% (18) | 1.60% | 1.58% | `runtime_std` | - |
| 17 | `sample_byte` | 1.50% (17) | 1.51% | 1.50% | `user` | `packages/folio_render/src/image_color.pion:235` |
| 18 | `blend_compose_rgba8` | 1.41% (16) | 1.42% | 10.11% | `user` | `packages/sparse_strip/src/blend.pion:242` |
| 19 | `rgba8_scale` | 1.41% (16) | 1.42% | 1.41% | `user` | `packages/sparse_strip/src/blend.pion:44` |
| 20 | `ImagePaint::pixel` | 1.41% (16) | 1.42% | 1.41% | `user` | `packages/sparse_strip/src/image_sampler.pion:149` |

| # | Top Managed Self Alloc Function (`7a164387`) | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `number_from_parts` | 11,929,200 | 298,230 | `packages/folio_syntax/src/number.pion:123` |
| 2 | `read_instruction` | 10,800,120 | 252,315 | `packages/folio_syntax/src/content.pion:183` |
| 3 | `FunctionScratch::new` | 5,996,160 | 104,100 | `packages/folio_render/src/pdf_function.pion:222` |
| 4 | `read_operator` | 4,245,120 | 88,440 | `packages/folio_syntax/src/content.pion:230` |
| 5 | `eval_mft_sample` | 4,009,008 | 83,521 | `packages/icc/src/clut.pion:847` |
| 6 | `Ctx::interpret` | 3,660,000 | 91,140 | `packages/folio_interpret/src/ops.pion:357` |
| 7 | `convert` | 3,653,280 | 68,010 | `packages/folio_interpret/src/content.pion:32` |
| 8 | `dispatch` | 3,522,960 | 68,010 | `packages/folio_syntax/src/content.pion:564` |
| 9 | `read_int_in` | 3,360,400 | 84,010 | `packages/folio_syntax/src/number.pion:334` |
| 10 | `GState::copy` | 3,220,560 | 47,925 | `packages/folio_interpret/src/state.pion:102` |

| # | Top RC Site (`7a164387`) | Reason | Count | Share % | Location |
|---:|---|---|---:|---:|---|
| 1 | `PdfFunction::eval_into` | `rc:scope_drop` | 1,583,343 | 32.16% | `packages/folio_render/src/pdf_function.pion:306` |
| 2 | `PdfFunction::eval_into` | `rc:other` | 1,583,343 | 32.16% | `packages/folio_render/src/pdf_function.pion:306` |
| 3 | `eval_mft_sample` | `rc:scope_drop` | 83,521 | 1.70% | `packages/icc/src/clut.pion:867` |
| 4 | `read_instruction` | `rc:scope_drop` | 65,550 | 1.33% | `packages/folio_syntax/src/content.pion:178` |
| 5 | `Tiles::push_row_extents` | `rc:other` | 58,344 | 1.19% | `packages/sparse_strip/src/tile.pion:306` |

</details>

<details><summary><code>pdftc_900k_0907@1024</code> — CPU+Alloc reps=5 (1067 samples, 7 in <code>sha_block</code>), RC reps=3 (<code>5222</code> 70,801,394 -> <code>7a16</code> 12,467,290, -82.39%)</summary>

- **Counters (`5222e4f0 -> 7a164387`)**: `cpu_ms` 3113.4 -> 1917.3 (-38.42%); `hw_instructions` 41,945,744,992 -> 32,758,753,664 (-21.90%); `hw_cycles` 7,078,100,513 -> 5,530,562,160 (-21.86%); RC `inc` 33,668,938 -> 4,515,960 (-86.59%), `dec` 35,400,486 -> 6,233,434 (-82.39%), `destroy` 1,731,970 -> 1,717,896, `immortal` 130,470 -> 86,463; `peak_rss` 27,248 KiB.

| # | Function (Self CPU Top 20, `7a164387`) | Self % | Ex-`sha_block` % | Cum % | Category | Location |
|---:|---|---:|---:|---:|---|---|
| 1 | `sample_filter` | 29.05% (310) | 29.25% | 29.05% | `user` | `packages/folio_render/src/image_resample.pion:108` |
| 2 | `[external]` | 20.43% (218) | 20.57% | 100.00% | `external` | - |
| 3 | `pion_prof_capture_stack` | 8.15% (87) | 8.21% | 8.15% | `runtime_std` | - |
| 4 | `prepare_image_at_resolution` | 5.81% (62) | 5.85% | 16.59% | `user` | `packages/folio_render/src/image_pixels.pion:227` |
| 5 | `pion_prof_record_stack` | 4.69% (50) | 4.72% | 5.90% | `runtime_std` | - |
| 6 | `hermite_filters` | 3.28% (35) | 3.30% | 25.40% | `user` | `packages/folio_render/src/image_resample.pion:60` |
| 7 | `read_sample_bits` | 2.72% (29) | 2.74% | 2.72% | `user` | `packages/folio_render/src/pdf_function.pion:193` |
| 8 | `pion_prof_type_slot` | 1.69% (18) | 1.70% | 1.69% | `runtime_std` | - |
| 9 | `rs_insert_tail` | 1.50% (16) | 1.51% | 2.62% | `user` | `packages/folio_render/src/rust_sort.pion:186` |
| 10 | `normalize_hermite` | 1.41% (15) | 1.42% | 16.78% | `user` | `packages/folio_render/src/image_resample.pion:22` |
| 11 | `closure#37be20be_0` | 1.31% (14) | 1.32% | 1.31% | `user` | `packages/folio_render/src/image_resample.pion:43` |
| 12 | `pion_rc_dec` | 1.31% (14) | 1.32% | 2.44% | `runtime_rc` | - |
| 13 | `ImagePaint::pixel` | 1.22% (13) | 1.23% | 1.22% | `user` | `packages/sparse_strip/src/image_sampler.pion:149` |
| 14 | `pion_alloc_uninit` | 1.12% (12) | 1.13% | 14.71% | `runtime_mem` | - |
| 15 | `source_over_channel` | 1.12% (12) | 1.13% | 1.12% | `user` | `packages/sparse_strip/src/blend.pion:194` |
| 16 | `image_coord` | 0.94% (10) | 0.94% | 0.94% | `user` | `packages/sparse_strip/src/image_sampler.pion:135` |
| 17 | `JReader::baseline_block` | 0.84% (9) | 0.85% | 0.94% | `user` | `packages/jpeg/src/scan.pion:34` |
| 18 | `ImagePaint::fill_sampled_span` | 0.84% (9) | 0.85% | 4.59% | `user` | `packages/sparse_strip/src/image_sampler.pion:377` |
| 19 | `pion_prof_on_alloc` | 0.84% (9) | 0.85% | 13.12% | `runtime_std` | - |
| 20 | `pion_prof_on_rc_inc` | 0.75% (8) | 0.75% | 0.75% | `runtime_std` | - |

| # | Top Managed Self Alloc Function (`7a164387`) | Self Bytes | Self Objects | Location |
|---:|---|---:|---:|---|
| 1 | `normalize_hermite` | 56,584,920 | 1,105,775 | `packages/folio_render/src/image_resample.pion:22` |
| 2 | `hermite_filters` | 31,323,240 | 780,945 | `packages/folio_render/src/image_resample.pion:60` |
| 3 | `ScanState::decode_block` | 6,162,000 | 154,050 | `packages/jpeg/src/scan.pion:291` |
| 4 | `number_from_parts` | 3,921,800 | 98,045 | `packages/folio_syntax/src/number.pion:123` |
| 5 | `read_instruction` | 2,242,760 | 51,450 | `packages/folio_syntax/src/content.pion:183` |
| 6 | `read_int_in` | 1,838,880 | 45,972 | `packages/folio_syntax/src/number.pion:334` |
| 7 | `Renderer::fill_cached_glyph` | 1,468,360 | 25,650 | `packages/folio_render/src/glyph.pion:169` |
| 8 | `read_object` | 1,406,000 | 35,150 | `packages/folio_syntax/src/object.pion:302` |
| 9 | `read_maybe_ref` | 1,312,160 | 32,804 | `packages/folio_syntax/src/object.pion:276` |
| 10 | `read_operator` | 1,108,560 | 23,095 | `packages/folio_syntax/src/content.pion:230` |

| # | Top RC Site (`7a164387`) | Reason | Count | Share % | Location |
|---:|---|---|---:|---:|---|
| 1 | `resample_rows_into` | `rc:scope_drop` | 2,464,899 | 22.93% | `packages/folio_render/src/image_resample.pion:199` |
| 2 | `resample_rows_into` | `rc:other` | 2,464,899 | 22.93% | `packages/folio_render/src/image_resample.pion:199` |
| 3 | `hermite_filters` | `rc:scope_drop` | 463,272 | 4.31% | `packages/folio_render/src/image_resample.pion:103` |
| 4 | `hermite_filters` | `rc:other` | 463,272 | 4.31% | `packages/folio_render/src/image_resample.pion:103` |
| 5 | `ScanState::decode_block` | `rc:other` | 369,720 | 3.44% | `packages/jpeg/src/scan.pion:296` |

</details>

## 6. Reproducible Raw Archives

- Full-stack Wasm32 + Linux `x86_64` paired samples (`7a164387` vs Rust, 15 W1 Wasm + 46 Native): [`w4-7a164387-linux-samples.tsv.gz`](./w4-7a164387-linux-samples.tsv.gz)
- Linux `x86_64` 46-scenario SHA-256 & `same_output` classification: [`w4-7a164387-linux-native46.tsv`](./w4-7a164387-linux-native46.tsv)
- `313` custom PDFs Wasm32 linear memory pages (`@256` & `@1024`, `7a164387` vs Frozen Rust): [`w4-7a164387-custom-mem.tsv.gz`](./w4-7a164387-custom-mem.tsv.gz)
- macOS `arm64` (`apple-m5-max`) paired samples (`7a164387` vs Rust, 46 scenarios): [`w4-7a164387-mac-samples.tsv.gz`](./w4-7a164387-mac-samples.tsv.gz)
- macOS `arm64` 46-scenario SHA-256 & `same_output` classification: [`w4-7a164387-mac-native46.tsv`](./w4-7a164387-mac-native46.tsv)
- Same-source pure-toolchain Linux `x86_64` + Wasm32 paired samples (`7a164387` vs `5222e4f0`): [`w4-toolchain-linux-samples.tsv.gz`](./w4-toolchain-linux-samples.tsv.gz)
- Same-source pure-toolchain macOS `arm64` paired samples (`7a164387` vs `5222e4f0`): [`w4-toolchain-mac-samples.tsv.gz`](./w4-toolchain-mac-samples.tsv.gz)
