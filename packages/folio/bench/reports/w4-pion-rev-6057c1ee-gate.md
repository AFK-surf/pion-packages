# Folio Wave 4 Track V Gate Report (`pion@6057c1ee`)

Full verification and dual-architecture gate report for `PION_REV` upgrade from `AFK-surf/pion@b712be1f3bde6b507dd1f546fab1026274ce736f` to `AFK-surf/pion@6057c1ee34623ec2b2481f5cd394e39e7f1fb3f6` (`AFK-surf/pion#522` bulk copy/fill/blit primitives) together with `packages/sparse_strip` bulk integration (`Bytes::copy_from_fixed_array`, `FixedArray::blit_to`, `simd_fill_rgba8_bytes`) and `#119` P2 hygiene (`clip.pion` dead `RowIter` removal, `sampled_paint.pion` 64-bit `ptr_ok` hardening, and 3 test additions) on `AFK-surf/pion-packages@262cc9ea`.

Reference baselines:
- Frozen Rust `hayro` oracle: `ci-pdf-worker.wasm` (`3,101,793 B` raw / `1,489,246 B` GNU `gzip -9nc` / `1,243,890 B` `brotli -11`, `1,451` active data segments, SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`) and native `folio-rust-oracle-o3`.
- Previous gate baseline: [`w4-pion-rev-74ca0674-gate.md`](./w4-pion-rev-74ca0674-gate.md) (`pion@74ca0674` -> `b712be1f`, PR #117), plus PR `#119` (`W4 Track S`) and PR `#120`.
- Hosts: `linux-x86_64` (`AMD Ryzen 7 PRO 8845HS`) for Wasm32 (`Node.js v24.22.1`) and x86_64 Native; `macos-arm64` (`apple-m5-max`) for arm64 Native and `folio_prof`.

## 1. CI Correctness, Hygiene & Toolchain Gates

- **Static & Python gates**:
  - `pionc fmt --check .`: `PASS` (linux & macos).
  - `pionc check --json .`: `ok=True`, `0` diagnostics (linux & macos).
  - `pionc extract-lean`: `58` `#verify` packages, `fail=0` (`PASS`).
  - `check_native_sources.py` (`ok`), `check_path_deps.py --self-test` (`9 cases`) & full (`150` pkgs), `gen_catalog.py --check` (`138` pkgs), `check_fixture_budget.py`, `packages/brotli/scripts/gen_tables.py --check`, `check_folio_deps.py` (`13` pkgs / `0` errors), `test_folio_checks.py` (`27` tests, `1` skipped: `OK`), and bench/font/text Python unittests (`88 + 15 + 20 + 31` tests): `PASS`.
- **Full package test suite & sanitizers**:
  - `pionc test --only-pkg --jobs 4 --json .`: **`151` packages, `7,976 / 7,976` tests `PASS`** (`0` failed, `0` deps skipped on both `linux-x86_64` and `macos-arm64`).
  - ASan run: `3` packages, `355 / 355` tests `PASS`.
  - `scripts/check_folio_red.sh`: `0` red packages left (`PASS`).
  - `thread_smoke` (`9` programs), `wasm32` smoke (`150` packages), `packages/crypto/audit/ct_ssa_check.py` (`RESULT: PASS`), `packages/folio/worker/test_abi.mjs` (`Binaryen 123` and `Binaryen 125`): `PASS`.
- **SIMD & 0-FMA disassembly gates**:
  - `linux-x86_64`: `9` global text `pion_simd_*` symbols in `folio-cli` (`pion_simd_fill_rgba8_bytes`, `pion_simd_over_mask_rgba8`, `pion_simd_over_rgba8`, `pion_simd_over_solid_mask_rgba8`, `pion_simd_over_solid_rgba8`, `pion_simd_i8_dot`, `pion_simd_i8_mv`, plus `pion_simd_fill_rgba8` and `pion_simd_f32`), `235` AVX2 `ymm` instructions, **`0` FMA instructions** (`libpionrt.a` + `libpionrt_simd.a` + `folio-cli`).
  - `macos-arm64`: `6` `_pion_simd_*` symbols present (`_pion_simd_fill_rgba8`, `_pion_simd_fill_rgba8_bytes`, `_pion_simd_over_mask_rgba8`, `_pion_simd_over_rgba8`, `_pion_simd_over_solid_mask_rgba8`, `_pion_simd_over_solid_rgba8`), `645` NEON vector instructions (`3,056,168 B` `folio-cli`), **`0` arm64 FMA instructions**.
  - `wasm32` (`pdf-worker.wasm` `-Oz`, `Binaryen 123` & `Binaryen 125`): **`0` FMA instructions** in code sections (excluding multi-line `(data ...)` segments).
- **Pixel Parity Gates**:
  - **`201/201` manifest (`256, 1024, 4096 px`)**: `linux-x86_64` native, `macos-arm64` native, `pdf-worker.wasm` (`-Oz`), and `folio-cli.wasm` ALL byte-identical to `packages/folio/bench/goldens/wasm32-simd128.tsv` (`198` `ok` + `3` expected `error:open_failed:Decryption`, `0` problems).
  - **`638/638` custom parity (`319` PDFs × `256, 1024 px`)**: `308 match + 5 partial + 6 expected_error = 319` per size (**`0` `OK_DIFFERS` / `STATUS_CHANGED` / `RUN_FAILED`**).
  - **Native 46 pixel parity vs `b712be1f` / `74ca0674`**: `0` Folio pixel diffs on both `linux-x86_64` and `macos-arm64`; `34/46` exact SHA-256 `same_output` vs Rust `-O3` (`12` known Rust FMA rounding differences).

## 2. `pion#522` Bulk Primitives & `packages/sparse_strip` Integration

- Replaced pure-Pion word-by-word copy loops and manual fill loops in `packages/sparse_strip/src/{fine,util,tile}.pion` with `pion#522` bulk intrinsics (`Bytes::copy_from_fixed_array`, `FixedArray::blit_to`, and `simd_fill_rgba8_bytes`), eliminating `copy_words` and `fill_words` from the M5 Max `folio_prof` Top 20 completely (down from `#1 14.37%` and `#5 5.57%` on `74ca0674`).
- Closed remaining `#119` P2 cleanup items: removed dead `RowIter` methods in `packages/sparse_strip/src/clip.pion`, tightened 64-bit `ptr_ok` validation in `packages/sparse_strip/src/sampled_paint.pion`, and added regression tests in `packages/sparse_strip/{clip,hardening,axis_span}_test.pion`.
- `packages/folio_render/src/{folio_render,image_color,image_pixels,image_raster}.pion` left untouched.

## 3. Wasm32 Binary Size, Startup Breakdown & W1 18-Cell (`pdf-worker.wasm`)

### 3.1 Binary Size & Section Ledger (`wasm-opt -Oz`)

| Artifact | Raw bytes | `gzip -9nc` (GNU) | `brotli -11` | Code bytes / fns | Data bytes / segs |
|---|---:|---:|---:|---:|---:|
| **Frozen Rust** (`ci-pdf-worker.wasm`) | `3,101,793 B` | `1,489,246 B` | `1,243,890 B` | `1,916,695 B` / `4,084` | `1,178,033 B` / `1,451` active |
| `pion@a2532568` (Track L) | `2,028,597 B` (`-34.60%`) | `1,032,359 B` (`-30.68%`) | `915,162 B` (`-26.43%`) | — | — |
| `pion@b712be1f` (`Binaryen 125`, SHA `49224295…`) | `2,022,201 B` (`-34.81%`) | `1,023,450 B` (`-31.28%`) | `888,716 B` (`-28.55%`) | `1,385` fns | `90` active |
| `pion@6057c1ee` (`Binaryen 123`, SHA `6ab357eb…`) | `2,037,445 B` (`-34.31%`) | `1,029,753 B` (`-30.85%`) | `893,440 B` (`-28.17%`) | `970,416 B` / `1,393` | `1,062,839 B` / `90` active |
| **`pion@6057c1ee` (`Binaryen 125`, SHA `107aacc5…`)** | **`2,037,202 B` (`-34.32%`)** | **`1,029,810 B` (`-30.85%`)** | **`893,421 B` (`-28.18%`)** | **`970,175 B` / `1,392`** | **`1,062,839 B` / `90` active** |

*(Section ledger reflects PR `#119`/`#120` W4 pipeline changes on `pion-packages@262cc9ea` plus `pion#522` bulk helpers; retains `90` active data segments vs `1,451` in frozen Rust, `-34.32%` raw and `-28.18%` `brotli -11` vs Rust.)*

### 3.2 Fresh-Process Startup Breakdown (`vector_paths p0@256`, pinned core, 2 warmup + 20 rounds)

| Phase (20-round median) | `default` Folio | `default` Rust | `default` Ratio | `--no-liftoff` Folio | `--no-liftoff` Rust | `--no-liftoff` Ratio |
|---|---:|---:|---:|---:|---:|---:|
| `compile` (`new WebAssembly.Module`) | `5.594 ms` | `9.792 ms` | **`0.5713x`** | `5.257 ms` | `9.267 ms` | **`0.5673x`** |
| `instantiate` (`new WebAssembly.Instance`) | `0.767 ms` | `0.834 ms` | **`0.9187x`** | `1.270 ms` | `0.741 ms` | `1.7141x` |
| `abi_version` | `0.007 ms` | `0.049 ms` | **`0.1437x`** | `0.028 ms` | `0.355 ms` | **`0.0777x`** |
| **`compile + instantiate + abi_version`** | **`6.378 ms`** | **`10.648 ms`** | **`0.5990x`** | **`6.536 ms`** | **`10.300 ms`** | **`0.6346x`** |
| `open` (`OPCODE_OPEN`) | `2.540 ms` | `1.618 ms` | `1.5696x` | `43.474 ms` | `47.982 ms` | **`0.9060x`** |
| **`cold0`** (`render` iter 0) | **`11.997 ms`** | **`19.905 ms`** | **`0.6027x`** | **`172.881 ms`** | **`283.818 ms`** | **`0.6091x`** |
| `warm` (median `render` iters `2..7`) | `0.569 ms` | `0.573 ms` | **`0.9931x`** | `0.229 ms` | `0.340 ms` | **`0.6733x`** |

### 3.3 W1 18-Cell Paired Wasm32 (`aa_timing.py`, `--warmup 2 --rounds 5 --repeat 8`, `iters 2..7`)

*(Note: during W1 Wasm32 collection on `linux-x86_64`, shared host 1-minute load average was `11.49–16.30` on `default` and `16.37–42.31` on `steady`; runs remained strictly paired A/B on pinned quietest CPU core `13`. Per-cell 95% CIs use exact 5-round Student-t `t_0.025,4 = 2.776`; `aa_stats.py` bucket aggregates use the one-sided 95% Student-t approximation (factor `2.129918` at `n=5`).)*

- **`default` tier** ([`w4-6057c1ee-w1-wasm-default.tsv.gz`](./w4-6057c1ee-w1-wasm-default.tsv.gz)):
  - **Bucket sum (`ALL all`)**: **`0.8833x [0.8678, 0.8991]`** (`p50 = 1,573.082 ms`, `p95 = 1,815.711 ms`, improved from `74ca0674` `0.9236x` and `a253` `0.9304x`).
  - **Cold render0 (`ALL all`, `render` iter 0 only)**: **`0.7906x [0.7553, 0.8276]`**; **full cold-start phase sum** (`compile + Instance+ABI + copy_in + open + copy0 + render0`): **`0.8122x`**.
  - **Wasm compile (`ALL all`)**: `0.5643x [0.5257, 0.6057]`; **Wasm `Instance + ABI` (`instantiate` + first `abi_version`, `ALL all`)**: **`0.8921x [0.8278, 0.9613]`** (vs isolated `Instance` alone `0.9187x` in §3.2).
  - **Open (`ALL all`)**: `1.5222x [1.2904, 1.7957]`; **Copy in (`ALL all`)**: `4.4334x [4.0871, 4.8090]`; **Copy out (`ALL all`)**: `1.1048x [1.0588, 1.1527]`; **Process CPU (`ALL all`)**: **`0.9130x [0.8961, 0.9302]`**.
  - **18-cell per-page geomean**: **`0.6235x`** (improved from `0.6805x` on `74ca0674` / `0.7810x` legacy sum), **`6/18`** cells `> 1.00x` (`vector_paths@256`, `path_rendering_16@256/1024`, `integration_coat_of_arms@256/1024/4096`).
- **`--no-liftoff` (`steady` tier)** ([`w4-6057c1ee-w1-wasm-steady.tsv.gz`](./w4-6057c1ee-w1-wasm-steady.tsv.gz)):
  - **Bucket sum (`ALL all`)**: **`0.8174x [0.7560, 0.8837]`** (`@256px` `1.5363x`, `@1024px` `1.0753x`, `@4096px` `0.6891x`).
  - **Cold render0 (`ALL all`, `render` iter 0 only)**: **`0.6727x [0.6495, 0.6969]`**; **full cold-start phase sum**: **`0.7913x`**; **Open (`ALL all`)**: **`0.9548x [0.9092, 1.0026]`**; **Process CPU (`ALL all`)**: **`0.8270x [0.8019, 0.8527]`**.
  - **18-cell per-page geomean**: **`0.5328x`**, only **`3/18`** cells `> 1.00x`: `integration_coat_of_arms` p0@256 (`1.5977x`), `integration_coat_of_arms` p0@1024 (`1.3426x`), and `path_rendering_16` p0@256 (`1.3548x`).

| W1 Cell (per render, `iter 2..7` median ms) | `default` Folio | `default` Rust | `default` Ratio [CI95] | `steady` Folio | `steady` Rust | `steady` Ratio [CI95] |
|---|---:|---:|---|---:|---:|---|
| `vector_paths` p0@256 | `0.715` | `0.659` | `1.1234x` [0.9405, 1.3419] | `0.494` | `0.625` | `0.7963x` [0.6211, 1.0210] |
| `vector_paths` p0@1024 | `7.171` | `6.548` | `0.7165x` [0.3057, 1.6791] | `1.674` | `3.948` | **`0.3654x`** [0.2478, 0.5387] |
| `vector_paths` p0@4096 | `11.707` | `23.342` | **`0.5005x`** [0.4385, 0.5713] | `9.693` | `25.173` | **`0.3839x`** [0.3363, 0.4382] |
| `path_rendering_16` p0@256 | `11.128` | `8.108` | `1.5218x` [0.9643, 2.4015] | `3.507` | `2.396` | `1.3548x` [1.0985, 1.6709] |
| `path_rendering_16` p0@1024 | `7.032` | `6.448` | `1.1586x` [0.7521, 1.7847] | `6.060` | `6.551` | **`0.9073x`** [0.8727, 0.9434] |
| `path_rendering_16` p0@4096 | `21.611` | `50.813` | **`0.4603x`** [0.3741, 0.5663] | `30.859` | `60.520` | **`0.5195x`** [0.4401, 0.6133] |
| `integration_coat_of_arms` p0@256 | `23.963` | `16.597` | `1.3777x` [1.3264, 1.4310] | `32.141` | `22.245` | `1.5977x` [1.2019, 2.1238] |
| `integration_coat_of_arms` p0@1024 | `44.108` | `28.488` | `1.5539x` [1.2752, 1.8934] | `50.382` | `36.319` | `1.3426x` [1.2579, 1.4330] |
| `integration_coat_of_arms` p0@4096 | `99.341` | `96.382` | `1.0264x` [0.9551, 1.1030] | `108.322` | `136.958` | `0.8833x` [0.7385, 1.0565] |
| `page_rotation_90` p0@256 | `0.561` | `0.862` | `0.7413x` [0.4585, 1.1984] | `0.345` | `0.395` | **`0.7344x`** [0.5525, 0.9761] |
| `page_rotation_90` p0@1024 | `2.004` | `5.915` | **`0.4407x`** [0.2259, 0.8600] | `1.093` | `2.458` | **`0.3754x`** [0.3283, 0.4294] |
| `page_rotation_90` p0@4096 | `4.945` | `13.258` | **`0.3742x`** [0.3421, 0.4092] | `4.654` | `15.512` | **`0.2967x`** [0.2748, 0.3204] |
| `cropbox_rotate_2page` p0@256 | `0.360` | `0.554` | **`0.6052x`** [0.4460, 0.8211] | `0.196` | `0.251` | **`0.7540x`** [0.6146, 0.9249] |
| `cropbox_rotate_2page` p0@1024 | `1.898` | `4.649` | **`0.3503x`** [0.2152, 0.5702] | `0.807` | `2.231` | **`0.3557x`** [0.3190, 0.3966] |
| `cropbox_rotate_2page` p0@4096 | `1.665` | `4.388` | **`0.3932x`** [0.2516, 0.6145] | `1.497` | `4.657` | **`0.2738x`** [0.2168, 0.3458] |
| `cropbox_rotate_2page` p1@256 | `0.096` | `0.260` | **`0.3898x`** [0.2869, 0.5297] | `0.057` | `0.132` | **`0.4145x`** [0.3033, 0.5665] |
| `cropbox_rotate_2page` p1@1024 | `0.402` | `1.736` | **`0.2457x`** [0.1747, 0.3455] | `0.384` | `1.709` | **`0.2089x`** [0.1737, 0.2511] |
| `cropbox_rotate_2page` p1@4096 | `0.939` | `2.927` | **`0.2892x`** [0.1691, 0.4944] | `0.677` | `3.314` | **`0.1704x`** [0.1353, 0.2146] |

## 4. 313 Custom Wasm32 Memory & `--no-liftoff` Steady Gate

Measured across all `313` custom PDFs (`308` `ok` + `5` `partial:unsupported` at `256` & `1024 px`) via `run_wasm.mjs --timing --repeat 8`:

- **Linear memory high-water mark (`default`, [`w4-6057c1ee-custom-mem.tsv.gz`](./w4-6057c1ee-custom-mem.tsv.gz))**:
  - **`@256px`**: Folio `<=` Rust on **`291/313` (`93.0%`**, `< Rust` `288/313`); total `16,376` pages (`1,023.5 MiB`) vs Rust `20,576` pages (`1,286.0 MiB`) (**`-20.41%`**, geomean `0.7627x`, median `2.25 vs 3.38 MiB`), corpus max `1,155p` (`72.19 MiB`) vs `1,142p` (`71.38 MiB`). Under `default` tier (`308` `ok` PDFs), `steady_geo = 0.8798x`, `cold_geo = 0.7933x`, `< Rust = 186/308 (60.4%)`, `W/T/L = 177/20/111`, total `2,941.2 vs 3,136.8 ms` (`0.9376x`).
    - Top 5 `> Rust` (`@256px`, out of `22` files): `tile_clamp_bug.pdf` (`247 vs 146p`, `15.44 vs 9.12 MiB`, `+6.31 MiB` / `+69.2%`), `stream_jpx_6.pdf` (`190 vs 136p`, `11.88 vs 8.50 MiB`, `+3.38 MiB` / `+39.7%`), `stream_flate_bpc_1.pdf` (`144 vs 97p`, `9.00 vs 6.06 MiB`, `+2.94 MiB` / `+48.5%`), `pdftc_900k_1016_page_3.pdf` (`126 vs 90p`, `7.88 vs 5.62 MiB`, `+2.25 MiB` / `+40.0%`), `stream_jpx_3.pdf` (`135 vs 103p`, `8.44 vs 6.44 MiB`, `+2.00 MiB` / `+31.1%`).
  - **`@1024px`**: Folio `<=` Rust on **`303/313` (`96.8%`**, `< Rust` `303/313`); total `32,997` pages (`2,062.3 MiB`) vs Rust `56,290` pages (`3,518.1 MiB`) (**`-41.38%`**, geomean `0.6254x`, median `5.88 vs 10.12 MiB`), corpus max `1,157p` (`72.31 MiB`) vs Rust `6,591p` (`411.94 MiB`). Under `default` tier (`308` `ok` PDFs), `steady_geo = 0.7406x`, `cold_geo = 0.7332x`, `< Rust = 202/308 (65.6%)`, `W/T/L = 188/24/96`, total `12,153.3 vs 13,498.8 ms` (`0.9003x`).
    - All `10` `@1024px` files where Folio memory `>` Rust (highest excess first): `image_ccit_4.pdf` (`228 vs 154p`, `14.25 vs 9.62 MiB`, `+4.62 MiB` / `+48.1%`), `pdftc_900k_0907.pdf` (`299 vs 238p`, `18.69 vs 14.88 MiB`, `+3.81 MiB` / `+25.6%`), `tile_clamp_bug.pdf` (`403 vs 346p`, `25.19 vs 21.62 MiB`, `+3.56 MiB` / `+16.5%`), `filter_flate_1bit.pdf` (`258 vs 205p`, `16.12 vs 12.81 MiB`, `+3.31 MiB` / `+25.9%`), `image_inline_5.pdf` (`166 vs 132p`, `10.38 vs 8.25 MiB`, `+2.12 MiB` / `+25.8%`), `image_jbig2_crash.pdf` (`210 vs 179p`, `13.12 vs 11.19 MiB`, `+1.94 MiB` / `+17.3%`), `stream_jpx_6.pdf` (`268 vs 239p`, `16.75 vs 14.94 MiB`, `+1.81 MiB` / `+12.1%`), `flate_predictor_bpc_1.pdf` (`1,157 vs 1,142p`, `72.31 vs 71.38 MiB`, `+0.94 MiB` / `+1.3%`), `issue_missing_jpeg_image.pdf` (`149 vs 140p`, `9.31 vs 8.75 MiB`, `+0.56 MiB` / `+6.4%`), `stream_flate_bpc_1.pdf` (`198 vs 196p`, `12.38 vs 12.25 MiB`, `+0.12 MiB` / `+1.0%`).
- **`--no-liftoff` true steady latency (`308` `ok` PDFs, `iters 2..7`, [`w4-6057c1ee-custom-steady.tsv.gz`](./w4-6057c1ee-custom-steady.tsv.gz))**:
  - **`@256px`**: geomean **`0.9923x`** (down **`-13.48%`** vs `74ca0674` `1.1469x`), `< Rust`: **`129/308` (`41.9%`)**, `±5%`: **`123W / 17T / 168L`**, total **`2,201.3 vs 1,971.6 ms` (`1.1165x`)**, cold geomean **`0.7274x`**.
  - **`@1024px`**: geomean **`0.6936x`** (down **`-21.87%`** vs `74ca0674` `0.8877x`), `< Rust`: **`200/308` (`64.9%`, up from `148/308`)**, `±5%`: **`195W / 14T / 99L`**, total **`11,839.6 vs 15,726.9 ms` (`0.7528x`, `-24.72%`)**, cold geomean **`0.7340x`**.

## 5. Native `x86_64` & `arm64` 46-Scenario Paired Gate (+ `image_ccit_4`)

Paired alternating execution (`2` warmup + `5` measured rounds × `5` repeats, steady render = mean of iters `1..4`, median over rounds). Zero Folio pixel diffs vs `74ca0674` / `b712be1f`; **`34/46`** exact byte-identical `same_output` vs Rust `-O3` (the remaining `12` diagnostic cells are known Rust FMA rounding differences):

| Architecture | `46`-Cell Geomean | Prev (`74ca0674`) Geomean | `46`-Cell Sum (`Folio / Rust`) | **`34/46` Same-Output Sum** (`Folio / Rust`) | Point `±5%` (`W/T/L`) | Strict 95% CI (`W/T/L`, `df=4`) | Cells `> 1.00x` | `image_ccit_4 p0@1024` |
|---|---:|---:|---:|---:|---|---|---:|---|
| **`linux-x86_64`** | **`1.1695x`** (`-6.65%`) | `1.2528x` | `1,260.8 vs 1,871.8 ms` (**`0.6736x`**) | **`284.1 vs 257.1 ms` (`1.1049x`)** | `16W / 3T / 27L` | `14W / 8T / 24L` | `28/46` | `12.661 vs 5.589 ms` (**`2.2742x`** `[1.9715, 2.6234]`) |
| **`macos-arm64`** | **`1.4762x`** (`-15.76%`) | `1.7524x` | `761.9 vs 687.6 ms` (`1.1081x`) | **`106.0 vs 56.9 ms` (`1.8638x`)** | `11W / 1T / 34L` | `11W / 2T / 33L` | `34/46` | `7.382 vs 3.631 ms` (**`2.0243x`** `[1.9262, 2.1273]`) |

*(Note: on `34/46` same-output scenarios vs `74ca0674`, `linux-x86_64` elapsed sum dropped **`-15.80%`** (`337.4 -> 284.1 ms`, ratio `1.2496x -> 1.1049x`); `macos-arm64` clean idle run (`1`-min load average `6.82 -> 5.58` across 18 M5 Max cores) cut `34/46` same-output sum by **`-16.94%`** (`127.6 -> 106.0 ms`, ratio `2.2637x -> 1.8638x`) and cut total `46`-cell geomean **`-15.76%`** (`1.7524x -> 1.4762x`). Largest single-cell gains on `macos-arm64`: `image_rgb8_jpg` `3.267 -> 1.013 ms` (`-69.0%`, `4.0451x -> 1.2255x`), `pdfjs_ccitt_EndOfBlock_false` `-56.7%` (`2.6523x -> 1.1203x`), `pattern_tiling_nested` `-43.8%` (`4.8685x -> 2.4699x`), `image_rgba8_icc` `-43.2%` (`3.2319x -> 1.9526x`), `image_ccit_3` `-37.0%`, `image_jbig2_crash` `-35.9%`, `resvg_masking_mask_with_image` `-35.4%` (`1.2929x -> 0.8670x`).)*

<details><summary>Full 46-Scenario Dual-Arch Paired Table (all cells vs `74ca0674`, 95% Student-t CIs)</summary>

| Scenario | Eq | Linux Folio ms | Linux Rust ms | Linux Ratio [95% CI] | Linux `74ca` | Mac Folio ms | Mac Rust ms | Mac Ratio [95% CI] | Mac `74ca` |
|---|---:|---:|---:|---|---:|---:|---:|---|---:|
| `vector_paths` p0@256 | 1 | `0.357` | `0.229` | **`1.4870x`** [1.1016, 2.0071] | `1.4734x` | `0.113` | `0.073` | **`1.5346x`** [1.4559, 1.6176] | `1.5900x` |
| `vector_paths` p0@1024 | 0 | `2.683` | `1.040` | **`2.4969x`** [2.0357, 3.0627] | `2.2207x` | `0.394` | `0.414` | `0.9617x` [0.9115, 1.0147] | `1.0696x` |
| `vector_paths` p0@4096 | 0 | `16.936` | `12.762` | **`1.4358x`** [1.0979, 1.8776] | `0.9193x` | `2.637` | `1.718` | **`1.5118x`** [1.4330, 1.5950] | `1.6336x` |
| `path_rendering_16` p0@256 | 1 | `1.268` | `0.452` | **`2.8402x`** [2.7175, 2.9684] | `2.7014x` | `0.676` | `0.212` | **`3.1415x`** [3.0939, 3.1899] | `3.1441x` |
| `path_rendering_16` p0@1024 | 1 | `3.862` | `3.841` | `0.9880x` [0.9205, 1.0605] | `0.9551x` | `1.033` | `0.629` | **`1.6302x`** [1.5515, 1.7129] | `1.7372x` |
| `path_rendering_16` p0@4096 | 1 | `36.031` | `82.319` | `0.4401x` [0.3574, 0.5420] | `0.3823x` | `6.845` | `4.223` | **`1.4478x`** [1.2039, 1.7413] | `1.5699x` |
| `integration_coat_of_arms` p0@256 | 1 | `30.320` | `9.707` | **`3.2485x`** [3.0514, 3.4582] | `2.7424x` | `9.773` | `3.057` | **`3.0910x`** [2.7981, 3.4146] | `3.0219x` |
| `integration_coat_of_arms` p0@1024 | 0 | `61.855` | `16.587` | **`3.6446x`** [3.1935, 4.1595] | `3.1432x` | `15.081` | `4.905` | **`2.9609x`** [2.7783, 3.1555] | `3.0600x` |
| `integration_coat_of_arms` p0@4096 | 0 | `133.771` | `99.649` | **`1.3572x`** [1.3181, 1.3975] | `1.5090x` | `39.943` | `14.344` | **`2.7756x`** [2.7111, 2.8416] | `2.8785x` |
| `page_rotation_90` p0@256 | 1 | `0.158` | `0.127` | **`1.2737x`** [1.0084, 1.6089] | `1.3921x` | `0.077` | `0.045` | **`1.6518x`** [1.5590, 1.7500] | `1.6820x` |
| `page_rotation_90` p0@1024 | 0 | `1.583` | `2.117` | `0.7615x` [0.6990, 0.8296] | `0.7292x` | `0.262` | `0.288` | `0.8952x` [0.8441, 0.9495] | `1.0314x` |
| `page_rotation_90` p0@4096 | 1 | `7.659` | `18.890` | `0.4049x` [0.3943, 0.4158] | `0.4186x` | `0.726` | `0.917` | `0.7947x` [0.7694, 0.8209] | `1.0754x` |
| `cropbox_rotate_2page` p1@256 | 1 | `0.021` | `0.051` | `0.4215x` [0.3978, 0.4465] | `0.7729x` | `0.018` | `0.019` | **`1.1288x`** [0.7496, 1.6999] | `0.7706x` |
| `cropbox_rotate_2page` p1@1024 | 1 | `0.683` | `1.203` | `0.5759x` [0.5304, 0.6254] | `0.5532x` | `0.075` | `0.109` | `0.6901x` [0.6617, 0.7198] | `0.7552x` |
| `cropbox_rotate_2page` p1@4096 | 1 | `1.615` | `2.974` | `0.5163x` [0.4631, 0.5756] | `0.5118x` | `0.123` | `0.291` | `0.4339x` [0.3878, 0.4856] | `0.5016x` |
| `text_standard14` p0@1024 | 1 | `5.480` | `4.683` | **`1.1291x`** [0.9778, 1.3039] | `1.2430x` | `1.991` | `1.071` | **`1.8322x`** [1.8089, 1.8558] | `1.8667x` |
| `font_type1_10` p0@1024 | 1 | `10.665` | `7.335` | **`1.5004x`** [1.4105, 1.5961] | `1.5338x` | `4.810` | `2.065` | **`2.2594x`** [2.0802, 2.4540] | `2.3316x` |
| `fonts_type1_latex` p0@1024 | 1 | `12.687` | `9.991` | **`1.3536x`** [1.1546, 1.5869] | `1.3257x` | `5.860` | `4.969` | **`1.1702x`** [1.1295, 1.2124] | `1.2400x` |
| `font_truetype_7` p1@1024 | 1 | `8.813` | `6.834` | **`1.3142x`** [1.1584, 1.4910] | `1.3947x` | `4.223` | `2.214` | **`1.8167x`** [1.5918, 2.0735] | `1.7287x` |
| `font_type1_cff_5` p0@1024 | 1 | `4.841` | `4.397` | **`1.1010x`** [1.0075, 1.2032] | `1.2210x` | `2.333` | `1.392` | **`1.7086x`** [1.5750, 1.8535] | `1.8766x` |
| `pdfjs_cid_cff` p0@1024 | 1 | `1.758` | `2.910` | `0.5938x` [0.5460, 0.6457] | `0.6214x` | `0.338` | `0.407` | `0.8604x` [0.7945, 0.9317] | `0.9576x` |
| `font_type3_filled_glyphs` p0@1024 | 0 | `14.024` | `14.549` | **`1.1339x`** [0.8479, 1.5163] | `1.0992x` | `9.328` | `6.704` | **`1.4075x`** [1.3483, 1.4693] | `1.5238x` |
| `pdfjs_simpletype3font` p0@1024 | 1 | `1.251` | `2.425` | `0.5026x` [0.3951, 0.6394] | `0.5564x` | `0.124` | `0.294` | `0.4173x` [0.3454, 0.5042] | `0.4996x` |
| `font_vertical` p0@1024 | 0 | `7.422` | `2.558` | **`2.9839x`** [2.7633, 3.2220] | `2.8682x` | `2.348` | `0.994` | **`2.3611x`** [2.2494, 2.4784] | `2.3984x` |
| `font_cid_2` p0@1024 | 1 | `1.713` | `2.452` | `0.6708x` [0.5991, 0.7512] | `0.7498x` | `0.366` | `0.455` | `0.7878x` [0.7289, 0.8513] | `0.8688x` |
| `pdfjs_arabiccidtruetype` p0@1024 | 1 | `3.573` | `3.653` | **`1.0003x`** [0.8617, 1.1613] | `1.2016x` | `1.390` | `0.877` | **`1.5731x`** [1.4841, 1.6675] | `1.7741x` |
| `image_rgb8_jpg` p0@1024 | 1 | `3.974` | `4.835` | `0.9020x` [0.7856, 1.0358] | `1.8667x` | `1.013` | `0.817` | **`1.2255x`** [1.1964, 1.2552] | `4.0451x` |
| `image_cmyk_icc_jpg` p0@1024 | 0 | `11.240` | `17.242` | `0.6191x` [0.5309, 0.7219] | `0.8342x` | `4.474` | `6.666` | `0.6615x` [0.6468, 0.6765] | `1.0110x` |
| `pdfjs_cmykjpeg` p0@1024 | 0 | `4.019` | `3.062` | **`1.4743x`** [1.2247, 1.7748] | `1.6676x` | `1.527` | `0.555` | **`2.8107x`** [2.6539, 2.9768] | `3.2772x` |
| `stream_jpx_5` p0@1024 | 0 | `54.208` | `26.087` | **`2.0539x`** [1.9687, 2.1428] | `2.3296x` | `28.174` | `16.048` | **`1.7223x`** [1.6612, 1.7857] | `1.9056x` |
| `stream_jpx_1` p2@1024 | 1 | `11.655` | `7.323` | **`1.6033x`** [1.4854, 1.7306] | `1.8392x` | `4.358` | `2.162` | **`1.9854x`** [1.8659, 2.1125] | `2.3670x` |
| `image_ccit_3` p0@1024 | 1 | `11.895` | `5.582` | **`2.1951x`** [2.0272, 2.3769] | `2.8160x` | `4.971` | `2.436` | **`2.0232x`** [1.9555, 2.0933] | `3.2283x` |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 1 | `2.396` | `1.316` | **`1.7874x`** [1.4360, 2.2248] | `2.4786x` | `0.523` | `0.474` | **`1.1203x`** [1.0173, 1.2336] | `2.6523x` |
| `image_jbig2_crash` p0@1024 | 1 | `17.106` | `9.101` | **`1.8856x`** [1.8726, 1.8986] | `2.5326x` | `8.246` | `5.082` | **`1.6299x`** [1.6059, 1.6543] | `2.5229x` |
| `image_jbig2_2` p0@1024 | 1 | `36.089` | `15.838` | **`2.2971x`** [2.1848, 2.4152] | `2.6269x` | `18.247` | `10.233` | **`1.7651x`** [1.7214, 1.8099] | `2.2038x` |
| `mask_luminosity` p0@1024 | 1 | `6.463` | `8.208` | `0.7760x` [0.7109, 0.8471] | `0.8847x` | `2.927` | `1.695` | **`1.7563x`** [1.6912, 1.8240] | `1.9472x` |
| `resvg_masking_mask_with_image` p0@1024 | 1 | `5.952` | `7.626` | `0.7687x` [0.6626, 0.8918] | `0.8928x` | `1.399` | `1.598` | `0.8670x` [0.8248, 0.9113] | `1.2929x` |
| `image_rgba8_icc` p0@1024 | 1 | `7.389` | `5.712` | **`1.2604x`** [1.1775, 1.3492] | `1.7094x` | `1.770` | `0.916` | **`1.9526x`** [1.8914, 2.0159] | `3.2319x` |
| `pdfjs_alphatrans` p0@1024 | 1 | `3.825` | `3.924` | `0.9744x` [0.9064, 1.0475] | `1.0885x` | `1.187` | `0.555` | **`2.1154x`** [2.0606, 2.1716] | `2.2249x` |
| `pattern_shading_type2_many` p0@1024 | 1 | `24.877` | `10.114` | **`2.4604x`** [2.3668, 2.5577] | `2.6313x` | `13.448` | `3.942` | **`3.4055x`** [3.3779, 3.4333] | `3.3540x` |
| `pattern_shading_type6_2` p0@1024 | 0 | `579.164` | `1382.202` | `0.3959x` [0.3176, 0.4934] | `0.3170x` | `503.402` | `560.501` | `0.8961x` [0.8684, 0.9248] | `0.9311x` |
| `pattern_tiling_nested` p0@1024 | 1 | `11.512` | `4.824` | **`2.5460x`** [2.1682, 2.9897] | `2.5222x` | `3.485` | `1.414` | **`2.4699x`** [2.4208, 2.5199] | `4.8685x` |
| `pdfjs_freeculture` p1@1024 | 1 | `5.487` | `4.258` | **`1.2348x`** [0.9399, 1.6221] | `1.1542x` | `2.745` | `1.560` | **`1.7740x`** [1.6687, 1.8859] | `1.9333x` |
| `corpus_0004641` p43@1024 | 0 | `89.802` | `36.853` | **`2.5615x`** [2.3989, 2.7350] | `2.0956x` | `48.304` | `17.546` | **`2.7893x`** [2.5095, 3.1003] | `3.1463x` |
| `encrypted_aes_256` p0@1024 | 1 | `1.185` | `2.384` | `0.5311x` [0.4180, 0.6749] | `0.6880x` | `0.348` | `0.398` | `0.8834x` [0.8279, 0.9428] | `1.1463x` |
| `xref_invalid_offsets` p0@1024 | 1 | `1.525` | `1.588` | `0.8150x` [0.5956, 1.1152] | `0.7893x` | `0.432` | `0.268` | **`1.5442x`** [1.4225, 1.6764] | `1.7906x` |

</details>

## 6. `apple-m5-max` (`arm64`) `folio_prof` W3A+W3B Hotspot Attribution (9 Slow Cells)

Fresh `--release --profile=cpu,alloc` (`PION_PROF_MODES=3`, `PION_PROF_SAMPLE_RATE=16`) + `--release --profile=rc` (`PION_PROF_MODES=4`) + uninstrumented clean baseline (`--repeat 6` steady median) across the 9 representative slow cells on `macos-arm64`:

| Scenario (`cell`) | Clean `--repeat 6` med | `cpu_ms` (`ca`) | Ex-`sha` samples | Managed Alloc (`objects`) | Backing Alloc (`objects`) | RC `inc` / `dec` / `destroy` | Dominant Non-`sha_block` Self CPU (Ex-`sha` %) | Top RC Sites |
|---|---:|---:|---:|---:|---:|---|---|---|
| `pattern_tiling_nested@1024` | `64.441 ms` (`rep=16`) | `184.2` | `102/124` | `1.95 MiB` (`38,300`) | `73.08 MiB` (`7,932`) | `48,267 / 86,380 / 38,117` | `ImagePaint::fill_sampled_bilinear` `75.5%`; `[external]` `16.7%`; `strip_render` `2.9%`; `Path::as_rect` `1.0%` | `Fine::run_cmd_words` (`rc:other` `9.4%` + `rc:scope_drop` `9.4%` @ `sparse_strip/src/fine.pion:438`); `Tiles::make_tiles` (`rc:scope_drop` `9.0%` @ `sparse_strip/src/tile.pion:538`) |
| `image_rgb8_jpg@1024` | `2.380 ms` (`rep=378`) | `944.8` | `536/548` | `11.35 MiB` (`207,122`) | `1,720.62 MiB` (`72,073`) | `1,675,893 / 1,882,828 / 206,939` | `ImagePaint::fill_axis_span` `30.6%`; `pion_simd_over_rgba8` `11.0%`; `image_sample_color` `7.3%`; `rgb_row` `7.1%` | `Fine::run_cmd_words` (`rc:other` `8.2%` + `rc:scope_drop` `8.2%` @ `sparse_strip/src/fine.pion:438`); `Bucketer::ensure_row_layers` (`rc:scope_drop` `5.5%` @ `sparse_strip/src/util.pion:378`) |
| `mask_luminosity@1024` | `73.442 ms` (`rep=16`) | `156.8` | `80/102` | `0.96 MiB` (`17,726`) | `153.76 MiB` (`6,368`) | `126,197 / 143,736 / 17,543` | `composite_alpha_normal` `56.2%`; `fill_luminance` `13.8%`; `[external]` `10.0%`; `pion_simd_fill_rgba8` `6.2%` | `Bucketer::ensure_row_layers` (`rc:scope_drop` `6.1%` @ `sparse_strip/src/util.pion:378`); `fine_rasterize` (`rc:other` `6.1%` @ `sparse_strip/src/fine.pion:233` & `coarse.pion:149`) |
| `image_ccit_3@1024` | `117.707 ms` (`rep=16`) | `191.6` | `111/117` | `0.45 MiB` (`8,277`) | `141.64 MiB` (`2,789`) | `188,025 / 196,115 / 8,094` | `horizontal_gray_row` `27.9%`; `vertical_row` `18.9%`; `vertical_col8_swar` `11.7%`; `decode_group4_rows` `9.0%` | `decode_group4_rows` (`rc:other` `52.6%` + `rc:scope_drop` `10.5%` @ `ccitt/src/lines.pion:649`); `Fine::run_cmd_words` (`rc:other` `3.2%` @ `sparse_strip/src/fine.pion:438`) |
| `image_cmyk_icc_jpg@1024` | `125.914 ms` (`rep=16`) | `224.0` | `128/152` | `0.69 MiB` (`13,088`) | `170.10 MiB` (`4,429`) | `74,045 / 86,946 / 12,905` | `[external]` `49.2%`; `bake_lut4_17_mft` `21.1%`; `decode_hex_opt` `8.6%`; `eval_lut4_17_tri` `8.6%` | `Fine::run_cmd_words` (`rc:other` `7.6%` + `rc:scope_drop` `7.6%` @ `sparse_strip/src/fine.pion:438`); `Bucketer::ensure_row_layers` (`rc:scope_drop` `5.1%` @ `sparse_strip/src/util.pion:378`) |
| `font_type1_10@1024` | `82.658 ms` (`rep=16`) | `303.6` | `182/194` | `56.68 MiB` (`779,149`) | `120.62 MiB` (`165,294`) | `2,945,192 / 3,724,154 / 778,966` | `[external]` `13.7%`; `source_over_masked` `10.4%`; `pion_prof_on_alloc` `8.2%`; `ImagePaint::fill_axis_tint_nearest` `6.6%` | `CffHinter::hint` (`rc:other` `4.8%` @ `folio_font/src/cff_hint.pion:702`); `ProgCsSink::curve_to` (`rc:other` `4.1%` @ `folio_font/src/charstring.pion:200`); `ClipContext::path_ref` (`rc:other` `3.9%` @ `sparse_strip/src/clip.pion:347`) |
| `corpus_0004641@1024` | `445.620 ms` (`rep=16`) | `1,946.8` | `1,254/1,275` | `52.81 MiB` (`965,595`) | `1,511.83 MiB` (`335,890`) | `1,243,127 / 2,208,535 / 965,412` | `lift_v_97_range` `15.9%`; `store_tile_component` `13.8%`; `lift_h_97` `13.1%`; `horizontal_rgb_row` `13.0%` | `decode_bands` (`rc:scope_drop` `7.2%` @ `jpeg2000/src/bitplane.pion:793` & `4.8%` @ `:766`); `TagTree::read` (`rc:other` `4.1%` @ `jpeg2000/src/packets.pion:26`) |
| `integration_coat_of_arms@4096` | `210.404 ms` (`rep=16`) | `2,062.7` | `1,086/1,292` | `103.08 MiB` (`2,153,651`) | `1,133.49 MiB` (`186,622`) | `5,386,343 / 7,539,807 / 2,153,468` | `[external]` `37.9%`; `strip_render` `30.6%`; `Tiles::sort_tiles` `4.2%`; `pion_simd_fill_rgba8_bytes` `3.0%` | `ContentParser::num_at` (`rc:other` `8.7%` @ `folio_syntax/src/content.pion:544`); `ContentParser::read_instruction` (`rc:scope_drop` `8.7%` @ `:253`); `ContentParser::dispatch` (`rc:other` `8.5%` @ `:623`) |
| `path_rendering_16@4096` | `41.985 ms` (`rep=21`) | `765.7` | `303/557` | `23.25 MiB` (`506,016`) | `1,175.03 MiB` (`93,457`) | `1,212,970 / 1,718,799 / 505,833` | `pion_simd_fill_rgba8_bytes` `44.9%`; `[external]` `40.6%`; `rect_render` `4.6%`; `pion_prof_on_rc_dec` `1.7%` | `Ctx::interpret` (`rc:other` `8.3%` + `rc:scope_drop` `7.4%` @ `folio_interpret/src/ops.pion:400`); `ContentParser::dispatch` (`rc:other` `7.0%` @ `folio_syntax/src/content.pion:623`) |

*(Note: during the `folio_prof` profiling batch, background host CPU load inflated the clean baseline timing for the slow cells (`rep=16..378`), whereas the clean idle M5 Max paired gate latencies in §5 record the true uncontended render times.)*

**Top 15 Aggregate CPU Hotspots across the 9 `folio_prof` cells** (mean ex-`sha_block` share across all 9 cells):

| Rank | Function | Category | Mean Ex-`sha` Share | Total Samples | Location |
|---:|---|---|---:|---:|---|
| 1 | `[external]` | `external` | `21.43%` | `817` | — |
| 2 | `ImagePaint::fill_sampled_bilinear` | `user` | `8.39%` | `77` | `packages/sparse_strip/src/image_sampler.pion:731` |
| 3 | `composite_alpha_normal` | `user` | `6.25%` | `45` | `packages/sparse_strip/src/sampled_paint.pion:289` |
| 4 | `pion_simd_fill_rgba8_bytes` | `external` | `5.39%` | `170` | — |
| 5 | `ImagePaint::fill_axis_span` | `user` | `4.40%` | `174` | `packages/sparse_strip/src/image_sampler.pion:902` |
| 6 | `strip_render` | `user` | `4.01%` | `348` | `packages/sparse_strip/src/strip.pion:161` |
| 7 | `horizontal_gray_row` | `user` | `3.10%` | `31` | `packages/folio_render/src/image_resample.pion:497` |
| 8 | `bake_lut4_17_mft` | `user` | `2.53%` | `30` | `packages/icc/src/clut.pion:1322` |
| 9 | `vertical_row` | `user` | `2.11%` | `22` | `packages/folio_render/src/image_resample.pion:318` |
| 10 | `pion_prof_on_alloc` | `runtime_std` | `2.10%` | `77` | — |
| 11 | `lift_v_97_range` | `user` | `1.76%` | `199` | `packages/jpeg2000/src/wavelet.pion:84` |
| 12 | `pion_simd_over_rgba8` | `external` | `1.67%` | `64` | — |
| 13 | `store_tile_component` | `user` | `1.53%` | `173` | `packages/jpeg2000/src/tiles.pion:202` |
| 14 | `fill_luminance` | `user` | `1.53%` | `11` | `packages/folio_render/src/soft_mask.pion:81` |
| 15 | `lift_h_97` | `user` | `1.45%` | `164` | `packages/jpeg2000/src/wavelet.pion:56` |

## 7. Reproducible Raw Archives

- Linux W1 Wasm32 (`default` / `steady`): [`w4-6057c1ee-w1-wasm-default.tsv.gz`](./w4-6057c1ee-w1-wasm-default.tsv.gz), [`w4-6057c1ee-w1-wasm-steady.tsv.gz`](./w4-6057c1ee-w1-wasm-steady.tsv.gz)
- 313 Custom Wasm32 (`mem` / `--no-liftoff` `steady`): [`w4-6057c1ee-custom-mem.tsv.gz`](./w4-6057c1ee-custom-mem.tsv.gz), [`w4-6057c1ee-custom-steady.tsv.gz`](./w4-6057c1ee-custom-steady.tsv.gz)
- Linux Native 46 + `image_ccit_4`: [`w4-6057c1ee-linux-samples.tsv.gz`](./w4-6057c1ee-linux-samples.tsv.gz), [`w4-6057c1ee-linux-native46.tsv`](./w4-6057c1ee-linux-native46.tsv), [`w4-6057c1ee-linux-ccit4.tsv.gz`](./w4-6057c1ee-linux-ccit4.tsv.gz)
- macOS Native 46 + `image_ccit_4`: [`w4-6057c1ee-mac-samples.tsv.gz`](./w4-6057c1ee-mac-samples.tsv.gz), [`w4-6057c1ee-mac-native46.tsv`](./w4-6057c1ee-mac-native46.tsv), [`w4-6057c1ee-mac-ccit4.tsv.gz`](./w4-6057c1ee-mac-ccit4.tsv.gz)
