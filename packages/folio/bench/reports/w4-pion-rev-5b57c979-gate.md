# Folio W4 Track BI Gate Report (`main@a8e8089a`, `pion@5b57c979`)

> **Target**: `AFK-surf/pion-packages` `origin/main` @ `a8e8089ac7bc1026a1bb08664e7db6204ccb06cf`  
> **Pinned Toolchain**: `PION_REV = 5b57c979bbd0374030ba2ed26d90630dcdf38d3a` (`pionc 0.1.0, abi pionc-v0.41, self-hosted`)  
> **Orthogonal Optimization PRs Included Since `#185` (`e855b8ae` / `pion@38caa7f2`)**: `#187`, `#188`, `#190`, `#191`, `#193`, `#194`, `#196`  
> **Locked Baseline**: `hayro` `3f3825c3e50bb41ed6ec6c3f4b6007978bd13def` (`201` manifest + `319` Custom × `2` sizes = `638` cases), Rust oracle `2a1daba9` (`folio-rust-oracle-o3` compiled natively per architecture & `ci-pdf-worker.wasm` `3,101,793 B`), Binaryen `version_125`, Node `v24.22.1` (Linux `x86_64`)

## Executive Summary

| Gate / Benchmark | Scope | Result (`5b57c979`) | vs `#185` (`e855b8ae` / `pion@38caa7f2`) & Locked Rust (`2a1daba9`) |
|---|---|---|---|
| Repo / Python checks & unittests | Linux `x86_64` | **PASS** | `check_native_sources`, `check_path_deps` (+ self-test), `gen_catalog`, `check_fixture_budget`, `check_error_strings` (+ self-test), `gen_psl_index`, `gen_base_tables`, `gen_tables`, `unicode_width`/`unicode_segment`, `check_folio_deps`, `test_folio_checks`, `unittest` across `folio/bench/tests`, `folio/cli/bench`, `folio_text/bench/tests`, `folio_font/bench/tests` all PASS |
| `pionc fmt` / `check` / `extract-lean` | Linux `x86_64` + macOS `arm64` | **PASS** | `fmt --check` PASS; `check` `ok=true, diagnostics=0`; `extract-lean` `58` pkgs PASS |
| Native unit tests (`pionc test --only-pkg`) | Linux `x86_64` + macOS `arm64` | **`9,010 / 9,010`** | Both architectures `159` packages, `0` failed, `0` deps skipped (`#185`: `8,599 / 8,599` across `154` pkgs) |
| True No-Slab ASan + LSan (`PION_USE_SLAB=0`) | Linux `x86_64` (9 Folio/image pkgs) | **`886 / 886`** | `sparse_strip 183`, `folio_interpret 39`, `folio_render 247`, `folio 9`, `flate 32`, `folio_syntax 72`, `ccitt 74`, `jbig2 211`, `jpeg2000 19` (`0` leaks/errors; `#185`: `865 / 865`) |
| `thread_smoke` / `wasm_smoke` / `ct_ssa` / `red` | Linux `x86_64` + macOS `arm64` | **PASS** | `thread_smoke 17/17` (Linux & Mac); `wasm_smoke 153+` PASS; `ct_ssa_check.py` PASS; `check_folio_red.sh` PASS (`0` red) |
| `pionc test --target wasm32 --only-pkg` | Linux `x86_64` | `9,008 / 9,009` | `159` pkgs: 9 Folio/image pkgs **`886 / 886`** PASS; pre-existing single fail in `texmath: security: deep nesting depth guard` (`deps_skipped=0`) |
| Native SIMD & `0-FMA` audit | `x86_64` + `arm64` + `wasm32` | **PASS (`0-FMA`)** | Linux `folio-cli` (`3,387,208 B`): `9/9` SIMD syms, `270` AVX2 `%ymm`, `0` FMA; Mac `folio-cli` (`2.9M`): `9/9` SIMD syms, `1,095` NEON (`libpionrt_simd.a`), `0` FMA; Wasm `0` `qfma/qfms` |
| `pdf-worker.wasm` (Binaryen `125 -Oz`, ABI v1) | `wasm32` (Linux & Mac bit-identical) | **`2,053,947 B`** (`66.22%` of Rust raw) | Raw SHA `b06ba590...` identical Linux/Mac; `-Oz` SHA `88c949ac...` (`-25,543 B` / `-1.23%` vs `#185` `2,079,490 B`); GNU `gzip -9nc` **`1,050,727 B`** (`70.55%` of Rust `1,489,246 B`, `-2,051 B` vs `#185`); CLI `brotli -q 11` **`911,182 B`** (`73.25%` of Rust `1,243,890 B`, `-1,925 B` vs `#185`); `0` imports |
| Manifest `201/201` Parity | vs `goldens/wasm32-simd128.tsv` (3 targets) | **`201 / 201` 0-diff** | Folio Linux Native / Mac Native / Wasm32 all byte-exact vs `wasm32-simd128.tsv` (`198` `ok` + `3` `error:open_failed:Decryption`; pre-existing `57/201` Rust Native vs Wasm diff unchanged) |
| Custom `638/638` Parity | Linux Native / Mac Native / Wasm32 | **0 Folio diffs (`0/638`)** | Wasm `616/616` match vs Rust `ci-pdf-worker.wasm`; Linux Native `502` Exact / `114` Diff vs Linux Rust; Mac Native `501` Exact / `115` Diff vs Mac Rust; `10` partial + `12` expected_error |
| `313` Custom Wasm32 Linear Memory | `wasm32` | **`313 / 313 <= Rust` @1024p0** | `@256px p0`: `13,602p` (`850.1 MiB`, `311/313 <= Rust`, `-575p` vs `#185`); `@1024px p0`: **`30,400p` (`1,900.0 MiB`, `313/313 <= Rust`, `-680p` vs `#185`)**; `@1024px --all`: `31,053p` (`1,940.8 MiB`, `312/313`, `-680p` vs `#185`) |
| Startup Breakdown (`vector_paths p0@256`) | Single-vCPU Wasm (`taskset -c 1`, `n=20`) | **`0.8127x` / `0.6533x` steady** | `default` (`compile 0.5879x`, `open 1.2411x`, `cold0 0.4471x`, `steady 0.8127x`); `--no-liftoff` (`compile 0.6012x`, `open 2.2512x`, `cold0 0.8359x`, `steady 0.6533x`; `#185`: `0.7211x` / `0.5749x`) |
| W1 `18`-Cell Wasm32 | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.4393x` (`18/18` wins)** | `default` per-round med geo `0.5381x` (`15/18 <1.0`, `14/18 UB95<1.0`), `ALL all` steady `0.6674x`; `--no-liftoff` per-round med geo **`0.4393x`** (**`18/18` `1s UB95 < 1.0`, `17/18` `2s CI < 1.0`**), `ALL all` steady `0.6326x` (`#185`: `0.4126x` / `0.3441x`) |
| `308 ok` Custom `--no-liftoff` steady `@256px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.7659x`** mean (`0.7742x` med) | Folio faster `210/308`, W/T/L(5%) `196/24/88`; steady mean sum `2568.10` vs `2467.82 ms` (`1.0406x`), cold0 sum `159844.46` vs `180212.97 ms` (`0.8870x`) (`#185`: `0.7596x` mean) |
| `308 ok` Custom `--no-liftoff` steady `@1024px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.6059x`** mean (`0.5996x` med) | Folio faster `251/308`, W/T/L(5%) `241/15/52`; steady mean sum `16976.16` vs `23862.99 ms` (`0.7114x`), cold0 sum `297929.17` vs `355454.99 ms` (`0.8382x`) (`#185`: `0.5486x` mean) |
| Native `-O3` 46 + `image_ccit_4` (Linux `x86_64`) | vs Linux Rust `-O3` (`warmup=1, 5r×5rep`) | **`0.8158x`** (`29/46` <=1.0) | `#185` `0.8386x -> 0.8158x` (`-2.72%`); Exact 34: `0.7977x` (`23/34`, `#185`: `0.8025x`); `image_ccit_4` `1.1922x -> 1.4509x` steady (`0.6917x` cold0) |
| Native `-O3` 46 + `image_ccit_4` (macOS `arm64`) | vs Mac Rust `-O3` (`warmup=1, 5r×5rep`) | **`1.0610x`** (`18/46` <=1.0) | `#185` `1.0654x -> 1.0610x` (`-0.41%`); Exact 34: `1.0278x` (`14/34`, `#185`: `1.0155x`); `image_ccit_4` `1.0415x -> 0.9527x` steady (`0.9162x` cold0, **beats Rust**) |
| Fresh Apple M5 Max 9-cell `folio_prof` | `--profile=cpu,alloc` + `rc` (`4,608` samples) | **Top-15 & RC/alloc refreshed** | `user 68.9%` (incl. `sha_block`), `external 26.2%`, `runtime_std 3.2%`, `runtime_rc 1.3%`, `runtime_mem 0.3%`; `allocs/run` and `rc_ops/run` reduced across `font_type1_10` (`46,054 -> 11,161` allocs, `435.7k -> 244.3k` rc) & `corpus_0004641` (`39,626 -> 35,799` allocs) |

## 1. Toolchain, Repository Checks & Unit/Sanitizer Gates

- **`PION_REV` Pin**: `origin/main@a8e8089a` pins `5b57c979bbd0374030ba2ed26d90630dcdf38d3a`. Both Linux `x86_64` and macOS `arm64` toolchains were bootstrapped and compiled cleanly from `5b57c979` (`pionc 0.1.0, abi pionc-v0.41, self-hosted`).
- **No-Slab ASan + LSan (`PION_USE_SLAB=0`)**: Built `libpionrt_asan.a` with `-std=c11 -O1 -ffp-contract=off -g -DPION_USE_SLAB=0 -fsanitize=address,leak -fno-omit-frame-pointer` (`0` `pion_slab_alloc` symbols in `nm`) and linked via a `cc -fsanitize=address,leak` `PATH` wrapper. All `9` Folio and image codec packages passed **`886 / 886`** tests with `0` leaks or memory errors (`sparse_strip 183`, `folio_interpret 39`, `folio_render 247`, `folio 9`, `flate 32`, `folio_syntax 72`, `ccitt 74`, `jbig2 211`, `jpeg2000 19`).
- **`wasm32` Test Suite**: `pionc test --target wasm32 --only-pkg --jobs 4` executed `159` packages (`9,009` total tests): **`9,008 / 9,009` PASS**, `deps_skipped=0`, with the sole pre-existing failure `texmath: security: deep nesting depth guard`. All `9` Folio/image packages passed **`886 / 886`** under `wasm32`.

## 2. `pdf-worker.wasm` (Binaryen `125 -Oz`), Section Breakdown & Cross-Host Reproducibility

| Metric | `pdf-worker.wasm` (`5b57c979`) | `#185` (`38caa7f2`) | Locked Rust `ci-pdf-worker.wasm` (`2a1daba9`) | Folio / Rust Ratio |
|---|---:|---:|---:|---:|
| Raw `.wasm` (`PION_NO_WASM_OPT=1`) | `2,509,586` B (SHA `b06ba590...`, Linux & Mac bit-identical) | SHA `68e31589...` | — | `test_abi.mjs` PASS (raw) |
| Binaryen `125 -Oz` (`pdf-worker.wasm`) | **`2,053,947` B** (`1.96 MiB`) | `2,079,490` B | `3,101,793` B (`2.96 MiB`) | **`66.22%`** (`-1,047,846 B`, `-25,543 B` vs `#185`) |
| Final SHA-256 (`-Oz`) | `88c949ac9c34856fc8d7937d4cde8c43e97690c41cfc3cd89582bcecd4ce5ae1` | `ae8ce359...` | `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` | `test_abi.mjs` PASS (`-Oz`) |
| GNU `gzip -9nc` | **`1,050,727` B** | `1,052,778` B | `1,489,246` B | **`70.55%`** (`-438,519 B`, `-2,051 B` vs `#185`) |
| Node `zlib` `gzip-9` (host zlib) | `1,050,907` B | `1,050,463` B | `1,488,844` B | **`70.59%`** (`-437,937 B`) |
| CLI `brotli -q 11` | **`911,182` B** | `913,107` B | `1,243,890` B | **`73.25%`** (`-332,708 B`, `-1,925 B` vs `#185`) |
| Node `zlib` `brotli-11` | `911,674` B | `912,901` B | `1,243,890` B | **`73.29%`** (`-332,216 B`) |
| Wasm `Code` section (id=10) | `1,032,045` B (`1,528` fns) | `1,012,997` B (`1,496` fns) | `1,916,695` B (`4,084` fns) | **`53.85%`** code size (`+19,048 B`, `+32` fns vs `#185`) |
| Wasm `Data` section (id=11) | `1,017,050` B | `1,061,860` B | `1,178,033` B | **`86.33%`** (`-44,810 B` vs `#185`) |
| Imports / Exports / FMA (`qfma|qfms`) | **`0` / `11` / `0` FMA** | `0` / `11` / `0` | `0` / `7` / `0` FMA | Standalone host-free ABI v1 |

> **Cross-host reproducibility check**: `PION_NO_WASM_OPT=1 pionc build --release --target wasm32 --wasm-plugin -o pdf-worker.raw.wasm packages/folio/worker` produced exact SHA-256 `b06ba590fd22d632cc08873278b6999960c4c594dca1b60d1df5224707f4013d` independently on both Linux `x86_64` and macOS `arm64`.

## 3. Cross-Target Parity (`201` Manifest + `638` Custom)

| Suite | Linux Native `-O3` (`201`: vs Wasm golden; `638`: vs Linux Rust `-O3`) | macOS `arm64` Native `-O3` (`201`: vs Wasm golden; `638`: vs Mac Rust `-O3`) | `wasm32` (`pdf-worker.wasm` vs Wasm golden / `ci-pdf-worker.wasm`) | Folio Cross-Arch Diff |
|---|---|---|---|---|
| Manifest `201` (vs `goldens/wasm32-simd128.tsv`) | **`201/201` exact (`0` diffs vs Wasm golden)** | **`201/201` exact (`0` diffs vs Wasm golden)** | **`201/201` exact (`0` diffs vs Wasm golden)** | **`0 / 201`** (`198 ok + 3 error:open_failed:Decryption`; pre-existing `57/201` Rust Native vs Wasm golden diffs unchanged) |
| Custom `638` (`ok=616`) | `502` Exact / `114` Diff | `501` Exact / `115` Diff | **`616 / 616` match (`0` diffs)** | **`0 / 638`** Folio Linux Native vs Mac Native (`0` regressions vs `#185`) |
| Custom `partial:unsupported` (`10`) | `10` best-effort RGBA (`5 × 2`) | `10` best-effort RGBA (identical to Linux) | `10` `error:other` (ABI v1 parity with `#185`) | Native Linux/Mac agree `10/10` |
| Custom `expected_error` (`12`) | `12 / 12` `Decryption` | `12 / 12` `Decryption` | `12 / 12` `Decryption` | `0 / 12` |

## 4. `313` Custom `wasm32` Linear Memory (`64 KiB` Pages)

| Scope | Folio <= Rust | Total Folio Memory | Total Rust (`2a1daba9`) | Median (MiB) | Geomean Ratio | vs `#185` (`38caa7f2`) |
|---|---|---|---|---|---|---|
| `@256px p0` (`313` valid, `308 ok`) | `311 / 313` (`306 / 308 ok`) | `13,602p` (`850.1 MiB`) | `18,527p` (`1,157.9 MiB`) | `2.19` vs `2.94 MiB` | **`0.7439x`** | `14,177p -> 13,602p` (`-575p`, `-4.06%`) |
| **`@1024px p0` (`313` valid, `308 ok`)** | **`313 / 313` (`100%`, `308 / 308`)** | **`30,400p` (`1,900.0 MiB`)** | `55,915p` (`3,494.7 MiB`) | **`5.69` vs `10.12 MiB`** | **`0.5949x`** | `31,080p -> 30,400p` (`-680p`, `-2.19%`) |
| `@1024px --all-pages` (`313` valid) | `312 / 313` | `31,053p` (`1,940.8 MiB`) | `56,751p` (`3,546.9 MiB`) | `5.81` vs `10.38 MiB` | **`0.5959x`** | `31,733p -> 31,053p` (`-680p`, `-2.14%`) |

- **Tracked Flate / Shading memory highlights (`5b57c979`)**:
  - `filter_flate_1bit.pdf`: `@256px` `60p` vs Rust `206p` (`0.2913x`); `@1024px p0` `158p` vs `205p` (`--all-pages` `158p` vs `205p`).
  - `stream_flate_bpc_1.pdf`: `@256px` `45p` vs `74p`; `@1024px p0` `145p` vs `196p`; `@1024px --all-pages` `199p` vs `196p` (sole remaining `--all-pages` overage, `+3` pages = `+192 KiB`, improved `-1p` from `#185`'s `200p`).
  - `flate_predictor_bpc_1.pdf`: `@256px` `1,083p` vs `1,142p`; `@1024px p0` `1,083p` vs `1,142p`.
  - `pattern_shading_type6_2.pdf @1024px`: `234p` vs `6,591p` (`0.0355x`); `pattern_shading_type4_2.pdf @1024px`: `118p` vs `845p` (`0.1396x`).
- **Remaining `@256px p0` > Rust (`2 / 313`, down from `4 / 313` in `#185`)**: `issue_missing_jpeg_image.pdf` (`72 vs 63p`) and `stream_jpx_3.pdf` (`100 vs 97p`). Both `fonts_type1_latex.pdf` (`80 <= 86p`) and `pdftc_900k_0974_page_1.pdf` (`58 <= 58p`) dropped to `<= Rust`.

## 5. `wasm32` Timing: Startup Breakdown, W1 `18`-Cell & `308 ok` `--no-liftoff` Steady

### 5.1 Startup Breakdown (`vector_paths p0@256`, `n = 20`, `2w+20r`, `repeat=8`, `taskset -c 1`)

| Metric | `default` Folio p50 (ms) | `default` Rust p50 (ms) | `default` Ratio (`2s CI`) | `--no-liftoff` Folio p50 (ms) | `--no-liftoff` Rust p50 (ms) | `--no-liftoff` Ratio (`2s CI`) |
|---|---:|---:|---|---:|---:|---|
| Wasm `compile` | `9.499` | `16.720` | **`0.5879x`** (`[0.5202, 0.6644]`) | `8.005` | `13.221` | **`0.6012x`** (`[0.5847, 0.6182]`) |
| Wasm `instantiate` | `1.228` | `1.480` | **`0.7769x`** (`[0.6773, 0.8911]`) | `2.038` | `1.746` | **`1.1710x`** (`[1.1155, 1.2291]`) |
| `copy_in` | `2.008` | `0.360` | **`5.4644x`** (`[4.6583, 6.4099]`) | `45.776` | `6.006` | **`7.4271x`** (`[7.0398, 7.8358]`) |
| `open` | `4.919` | `3.508` | **`1.2411x`** (`[1.0954, 1.4063]`) | `174.166` | `80.327` | **`2.2512x`** (`[2.1389, 2.3694]`) |
| Render `cold0` (`iter=0`) | `18.227` | `39.899` | **`0.4471x`** (`[0.3993, 0.5007]`) | `415.344` | `504.562` | **`0.8359x`** (`[0.8032, 0.8698]`) |
| Render `steady` sum (`iter=2..7`) | `23.819` | `28.029` | **`0.8127x`** (`[0.6519, 1.0132]`) | `2.169` | `3.349` | **`0.6533x`** (`[0.6278, 0.6798]`) |
| `copy` out | `0.633` | `0.737` | **`0.8326x`** (`[0.4243, 1.6337]`) | `0.305` | `0.359` | **`0.8810x`** (`[0.7913, 0.9808]`) |
| Process `cpu` (user+sys) | `203.732` | `247.919` | **`0.8215x`** (`[0.7916, 0.8525]`) | `719.168` | `688.742` | **`1.0687x`** (`[1.0329, 1.1058]`) |

- **Startup Wasm linear memory high-water mark**: `2.2 MiB` vs Rust `3.2 MiB` (`35p` vs `52p`; `-1p` vs `#185`'s `36p`); `load1` during measurement `default` `20.42..22.28` (med `21.35`), `--no-liftoff` `21.34..23.78` (med `22.64`).

### 5.2 W1 `18`-Cell `wasm32` (`default` & `--no-liftoff`)

#### W1 `default` (V8 Liftoff -> TurboFan) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 18.55..21.84`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | `#185` Ratio |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `121.359` | `198.482` | **`0.6051x`** | `[0.5852, 0.6257]` | `0.6651x` |
| Wasm `instantiate` | `13.808` | `17.026` | **`0.8347x`** | `[0.7865, 0.8859]` | `0.9126x` |
| `copy_in` | `22.688` | `6.042` | **`3.6642x`** | `[2.9536, 4.5458]` | `3.7633x` |
| `open` | `56.384` | `38.004` | **`1.4798x`** | `[1.4007, 1.5635]` | `2.2729x` |
| Render `cold0` (`iter=0`) | `1198.407` | `1790.352` | **`0.6551x`** | `[0.6406, 0.6700]` | `0.6575x` |
| Render `steady` sum (`iter=2..7`) | `1477.849` | `2223.287` | **`0.6674x`** | `[0.6561, 0.6789]` | `0.6305x` |
| `copy` frames out | `1036.057` | `998.531` | **`1.0331x`** | `[0.9765, 1.0931]` | `0.9444x` |
| Process `cpu` (user+sys) | `5495.650` | `7125.492` | **`0.7776x`** | `[0.7716, 0.7836]` | `0.8178x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.5381x`** (`<1.0x`: `15/18`, `1s UB95 < 1.0`: `14/18`, `2s CI < 1.0`: `14/18`); `cold0` geomean = **`0.4815x`**.

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `0.378` | `0.740` | `0.4147x` | `[0.2271, 0.7573]` | `0.5632x` |
| `cropbox_rotate_2page` p0 | `1024` | `2.420` | `5.046` | `0.4448x` | `[0.2552, 0.7752]` | `0.4061x` |
| `cropbox_rotate_2page` p0 | `4096` | `1.687` | `5.877` | `0.3192x` | `[0.2280, 0.4467]` | `0.3828x` |
| `cropbox_rotate_2page` p1 | `256` | `0.102` | `0.303` | `0.3633x` | `[0.2997, 0.4404]` | `0.1869x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.502` | `2.765` | `0.1869x` | `[0.1182, 0.2956]` | `0.4555x` |
| `cropbox_rotate_2page` p1 | `4096` | `0.711` | `3.737` | `0.1975x` | `[0.1587, 0.2456]` | `0.2831x` |
| `integration_coat_of_arms` p0 | `256` | `20.425` | `21.253` | `0.9722x` | `[0.9551, 0.9897]` | `1.0775x` |
| `integration_coat_of_arms` p0 | `1024` | `32.138` | `33.017` | `0.9734x` | `[0.9489, 0.9985]` | `1.0189x` |
| `integration_coat_of_arms` p0 | `4096` | `96.258` | `125.011` | `0.7737x` | `[0.7587, 0.7890]` | `0.6844x` |
| `page_rotation_90` p0 | `256` | `0.458` | `0.820` | `0.5518x` | `[0.4318, 0.7052]` | `0.4251x` |
| `page_rotation_90` p0 | `1024` | `8.341` | `11.350` | `0.8652x` | `[0.5481, 1.3657]` | `0.3501x` |
| `page_rotation_90` p0 | `4096` | `8.815` | `17.958` | `0.4828x` | `[0.3959, 0.5888]` | `0.3359x` |
| `path_rendering_16` p0 | `256` | `11.916` | `6.939` | `1.5750x` | `[1.0703, 2.3177]` | `0.8432x` |
| `path_rendering_16` p0 | `1024` | `8.923` | `8.673` | `1.0292x` | `[0.7416, 1.4281]` | `0.7415x` |
| `path_rendering_16` p0 | `4096` | `20.572` | `57.976` | `0.3717x` | `[0.3457, 0.3995]` | `0.6255x` |
| `vector_paths` p0 | `256` | `1.101` | `0.974` | `1.3151x` | `[0.6377, 2.7120]` | `0.4721x` |
| `vector_paths` p0 | `1024` | `3.372` | `10.067` | `0.3831x` | `[0.2026, 0.7243]` | `0.3826x` |
| `vector_paths` p0 | `4096` | `9.586` | `27.461` | `0.3543x` | `[0.3265, 0.3845]` | `0.3462x` |

#### W1 `--no-liftoff` (Pure TurboFan steady state) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 15.25..22.03`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | `#185` Ratio |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `119.423` | `202.547` | **`0.6062x`** | `[0.5924, 0.6203]` | `0.6149x` |
| Wasm `instantiate` | `28.763` | `25.474` | **`1.1729x`** | `[1.1111, 1.2382]` | `0.9838x` |
| `copy_in` | `687.016` | `94.414` | **`7.2475x`** | `[7.0947, 7.4036]` | `6.1903x` |
| `open` | `2777.744` | `1233.974` | **`2.1590x`** | `[2.0593, 2.2636]` | `2.1597x` |
| Render `cold0` (`iter=0`) | `7442.394` | `9068.128` | **`0.8356x`** | `[0.7862, 0.8880]` | `0.7909x` |
| Render `steady` sum (`iter=2..7`) | `1204.182` | `1910.209` | **`0.6326x`** | `[0.6119, 0.6539]` | `0.5281x` |
| `copy` frames out | `920.027` | `961.271` | **`0.9607x`** | `[0.9214, 1.0017]` | `0.9992x` |
| Process `cpu` (user+sys) | `14488.030` | `14876.898` | **`0.9753x`** | `[0.9424, 1.0093]` | `0.9424x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.4393x`** (`<1.0x`: `18/18`, `1s UB95 < 1.0`: `18/18`, `2s CI < 1.0`: `17/18`); `cold0` geomean = **`0.8868x`**.

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `0.200` | `0.320` | `0.6464x` | `[0.4500, 0.9286]` | `0.8938x` |
| `cropbox_rotate_2page` p0 | `1024` | `0.728` | `2.174` | `0.3549x` | `[0.3149, 0.4000]` | `0.8876x` |
| `cropbox_rotate_2page` p0 | `4096` | `1.325` | `4.759` | `0.2714x` | `[0.2478, 0.2971]` | `0.8538x` |
| `cropbox_rotate_2page` p1 | `256` | `0.054` | `0.156` | `0.3654x` | `[0.2808, 0.4755]` | `1.3017x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.349` | `1.691` | `0.2266x` | `[0.1739, 0.2954]` | `1.2552x` |
| `cropbox_rotate_2page` p1 | `4096` | `0.598` | `3.169` | `0.1785x` | `[0.1463, 0.2178]` | `1.1374x` |
| `integration_coat_of_arms` p0 | `256` | `18.261` | `19.004` | `0.9390x` | `[0.8770, 1.0053]` | `0.8309x` |
| `integration_coat_of_arms` p0 | `1024` | `30.768` | `32.798` | `0.9412x` | `[0.9169, 0.9661]` | `0.8523x` |
| `integration_coat_of_arms` p0 | `4096` | `98.018` | `131.327` | `0.7582x` | `[0.7191, 0.7994]` | `0.7269x` |
| `page_rotation_90` p0 | `256` | `0.225` | `0.381` | `0.5969x` | `[0.5118, 0.6960]` | `0.8372x` |
| `page_rotation_90` p0 | `1024` | `1.004` | `3.037` | `0.3278x` | `[0.3111, 0.3453]` | `0.8403x` |
| `page_rotation_90` p0 | `4096` | `4.039` | `14.608` | `0.2674x` | `[0.2449, 0.2919]` | `0.8015x` |
| `path_rendering_16` p0 | `256` | `1.690` | `2.227` | `0.7654x` | `[0.7057, 0.8300]` | `0.8336x` |
| `path_rendering_16` p0 | `1024` | `3.033` | `6.023` | `0.5117x` | `[0.4717, 0.5551]` | `0.8167x` |
| `path_rendering_16` p0 | `4096` | `19.312` | `58.020` | `0.3359x` | `[0.2972, 0.3796]` | `0.6572x` |
| `vector_paths` p0 | `256` | `0.331` | `0.492` | `0.6694x` | `[0.5935, 0.7550]` | `0.9262x` |
| `vector_paths` p0 | `1024` | `1.390` | `3.699` | `0.3909x` | `[0.3199, 0.4776]` | `0.8968x` |
| `vector_paths` p0 | `4096` | `8.215` | `25.426` | `0.3348x` | `[0.3130, 0.3580]` | `0.8479x` |

### 5.3 `308 ok` Custom `--no-liftoff` Steady (`@256px` & `@1024px`, `repeat=8`, `taskset -c 1`)

| Resolution | Steady Mean Geomean | Steady Med Geomean | Steady Mean Sum (ms) | Cold0 Sum (ms) | Faster (`mean`) | W/T/L (`5%` deadband) | `#185` Mean Geomean |
|---|---:|---:|---:|---:|---:|---|---:|
| `@256px` (`308 ok`) | **`0.7659x`** | **`0.7742x`** | `2568.10` vs `2467.82` (`1.0406x`) | `159844.46` vs `180212.97` (`0.8870x`) | `210 / 308` | `196 / 24 / 88` | `0.7596x` |
| `@1024px` (`308 ok`) | **`0.6059x`** | **`0.5996x`** | `16976.16` vs `23862.99` (`0.7114x`) | `297929.17` vs `355454.99` (`0.8382x`) | `251 / 308` | `241 / 15 / 52` | `0.5486x` |

- **`@1024px` Top 5 wins (`med`)**: `shading_mesh_same_dict.pdf` (`77.143` vs `1476.282 ms`, `0.0523x`), `resvg_masking_clipPath_self_recursive.pdf` (`1.034` vs `11.838 ms`, `0.0873x`), `metadata_in_object_stream_encrypted.pdf` (`0.319` vs `2.903 ms`, `0.1099x`), `dict_read_as_stream.pdf` (`0.277` vs `2.453 ms`, `0.1129x`), `issue1023.pdf` (`0.385` vs `2.647 ms`, `0.1454x`)
- **`@1024px` Top 5 slowest (`med`)**: `resvg_masking_mask_mask_type_alpha.pdf` (`135.399` vs `32.915 ms`, `4.1136x`), `pattern_shading_type3_1.pdf` (`20.642` vs `7.446 ms`, `2.7722x`), `shading_operator_2.pdf` (`29.698` vs `10.889 ms`, `2.7273x`), `image_inline_3.pdf` (`599.444` vs `225.176 ms`, `2.6621x`), `stream_flate_bpc_1.pdf` (`39.576` vs `14.926 ms`, `2.6515x`)
- **`@1024px` Tracked codecs/shading (`med`)**: `image_cmyk_icc_jpg.pdf` `9.268` vs `44.069 ms` (`0.2103x`); `mask_luminosity.pdf` `6.268` vs `21.893 ms` (`0.2863x`); `resvg_masking_mask_with_image.pdf` `7.219` vs `20.817 ms` (`0.3468x`); `image_ccit_4.pdf` `12.143` vs `28.667 ms` (`0.4236x`); `image_ccit_3.pdf` `8.642` vs `20.338 ms` (`0.4249x`); `pattern_shading_type6_2.pdf` `1701.561` vs `3692.455 ms` (`0.4608x`); `image_jbig2_crash.pdf` `14.814` vs `30.443 ms` (`0.4866x`); `path_rendering_16.pdf` `3.547` vs `6.693 ms` (`0.5300x`); `font_type1_10.pdf` `14.049` vs `17.426 ms` (`0.8062x`); `stream_jpx_5.pdf` `73.495` vs `82.825 ms` (`0.8874x`); `integration_coat_of_arms.pdf` `33.679` vs `35.871 ms` (`0.9389x`).

## 6. Dual-Architecture Native `-O3` 46-Cell + `image_ccit_4` (`Linux x86_64` & `macOS arm64`)

- **Protocol**: `warmup=1`, `rounds=5` (alternating AB/BA order), `repeat=5` (Linux `taskset -c 1`, `load1 ~53..72`; Mac `--cpu -1`).

### 6.1 Slice Summary (Each Architecture vs Its Own Native Rust `-O3`)

**Linux `x86_64` vs Linux Rust `-O3`**:

| Slice | Count | Steady Geomean | `#185` Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`0.8158x`** | `0.8386x` | `0.6808x` | `2734.69` vs `7286.34 ms` (`0.3753x`) | `29/46` | `27/5/14` | `15/25/6` |
| Exact 34 | `34` | **`0.7977x`** | `0.8025x` | `0.6842x` | `555.33` vs `726.11 ms` (`0.7648x`) | `23/34` | — | — |
| Diff 12 | `12` | **`0.8694x`** | `0.9497x` | `0.6715x` | `2179.36` vs `6560.23 ms` (`0.3322x`) | `6/12` | — | — |
| `image_ccit_4` (+1) | `1` | **`1.4509x`** | `1.1922x` | `0.6917x` | `24.971` vs `17.127 ms` (`1.4580x`) | `0/1` | `0/0/1` | `0/1/0` |

**macOS `arm64` (Apple M5 Max) vs Mac Rust `-O3`**:

| Slice | Count | Steady Geomean | `#185` Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`1.0610x`** | `1.0654x` | `0.8784x` | `678.98` vs `748.13 ms` (`0.9076x`) | `18/46` | `17/3/26` | `16/5/25` |
| Exact 34 | `34` | **`1.0278x`** | `1.0155x` | `0.8699x` | `68.04` vs `59.50 ms` (`1.1434x`) | `14/34` | — | — |
| Diff 12 | `12` | **`1.1611x`** | `1.2204x` | `0.9029x` | `610.95` vs `688.62 ms` (`0.8872x`) | `4/12` | — | — |
| `image_ccit_4` (+1) | `1` | **`0.9527x`** | `1.0415x` | `0.9162x` | `3.589` vs `3.752 ms` (`0.9565x`) | **`1/1`** | `0/1/0` | `0/1/0` |

### 6.2 `> 1.00x` Slowdown Tail Top 10 (Per Architecture)

**Linux `x86_64` Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) | `cold0` Ratio |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `59.995` | `25.552` | **`2.3048x`** (`[1.5670, 3.3898]`) | — |
| 2 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `45.057` | `20.205` | **`2.2774x`** (`[1.4034, 3.6959]`) | `3.6269x` |
| 3 | `path_rendering_16` p0@256 | `vector` | `1` | `2.234` | `1.091` | **`1.9949x`** (`[1.0847, 3.6689]`) | `0.9929x` |
| 4 | `pattern_tiling_nested` p0@1024 | `gradient-pattern` | `1` | `29.698` | `17.745` | **`1.8909x`** (`[0.7707, 4.6390]`) | — |
| 5 | `vector_paths` p0@1024 | `vector` | `0` | `3.659` | `1.990` | **`1.8529x`** (`[1.1614, 2.9562]`) | — |
| 6 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `139.617` | `72.425` | **`1.7454x`** (`[1.2721, 2.3949]`) | — |
| 7 | `image_ccit_3` p0@1024 | `image-ccitt` | `1` | `23.108` | `11.668` | **`1.6313x`** (`[1.1115, 2.3941]`) | — |
| 8 | `image_jbig2_2` p0@1024 | `image-jbig2` | `1` | `68.772` | `53.869` | **`1.6010x`** (`[0.8610, 2.9771]`) | — |
| 9 | `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1` | `4.488` | `2.363` | **`1.5253x`** (`[0.7582, 3.0684]`) | — |
| 10 | `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0` | `13.778` | `6.435` | **`1.4279x`** (`[0.5538, 3.6816]`) | — |

**macOS `arm64` M5 Max Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) |
|---:|---|---|---:|---:|---:|---|
| 1 | `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0` | `1.272` | `0.556` | **`2.3639x`** (`[2.1900, 2.5517]`) |
| 2 | `integration_coat_of_arms` p0@4096 | `vector` | `0` | `27.430` | `15.135` | **`1.8149x`** (`[1.6595, 1.9849]`) |
| 3 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `8.843` | `4.752` | **`1.8045x`** (`[1.6813, 1.9368]`) |
| 4 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `5.338` | `3.084` | **`1.7549x`** (`[1.6548, 1.8612]`) |
| 5 | `path_rendering_16` p0@256 | `vector` | `1` | `0.342` | `0.209` | **`1.7318x`** (`[1.5274, 1.9635]`) |
| 6 | `font_type1_10` p0@1024 | `text-type1` | `1` | `3.798` | `2.295` | **`1.7094x`** (`[1.4509, 2.0140]`) |
| 7 | `stream_jpx_1` p2@1024 | `image-jpx` | `1` | `4.154` | `2.651` | **`1.6526x`** (`[1.5768, 1.7320]`) |
| 8 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `27.495` | `16.658` | **`1.6430x`** (`[1.6047, 1.6823]`) |
| 9 | `pdfjs_alphatrans` p0@1024 | `transparency-softmask-icc` | `1` | `0.961` | `0.610` | **`1.5935x`** (`[1.5346, 1.6547]`) |
| 10 | `pdfjs_freeculture` p1@1024 | `long-document` | `1` | `2.620` | `1.639` | **`1.5855x`** (`[1.4551, 1.7276]`) |

<details>
<summary>Full 47-Cell Dual-Architecture Native `-O3` Comparison Table (Linux `x86_64` &amp; macOS `arm64`)</summary>

| Cell | Bucket | Same (L/M) | Linux F/R (ms) | Linux Steady (`95% CI`) | Mac F/R (ms) | Mac Steady (`95% CI`) |
|---|---|---:|---:|---|---:|---|
| `vector_paths` p0@256 | `vector` | `1/1` | `0.329/0.374` | `0.7477x` `[0.3844, 1.4543]` | `0.088/0.075` | `1.2432x` `[1.1336, 1.3633]` |
| `path_rendering_16` p0@256 | `vector` | `1/1` | `2.234/1.091` | `1.9949x` `[1.0847, 3.6689]` | `0.342/0.209` | `1.7318x` `[1.5274, 1.9635]` |
| `integration_coat_of_arms` p0@256 | `vector` | `1/1` | `45.057/20.205` | `2.2774x` `[1.4034, 3.6959]` | `5.338/3.084` | `1.7549x` `[1.6548, 1.8612]` |
| `page_rotation_90` p0@256 | `page-geometry` | `1/1` | `0.186/0.329` | `0.6411x` `[0.3860, 1.0648]` | `0.052/0.042` | `1.2456x` `[1.2114, 1.2808]` |
| `cropbox_rotate_2page` p1@256 | `page-geometry` | `1/1` | `0.033/0.102` | `0.3397x` `[0.1824, 0.6326]` | `0.016/0.019` | `0.8431x` `[0.7456, 0.9534]` |
| `vector_paths` p0@1024 | `vector` | `0/0` | `3.659/1.990` | `1.8529x` `[1.1614, 2.9562]` | `0.300/0.437` | `0.7241x` `[0.6635, 0.7903]` |
| `path_rendering_16` p0@1024 | `vector` | `1/1` | `5.703/7.368` | `0.5487x` `[0.2555, 1.1783]` | `0.604/0.615` | `0.9892x` `[0.9325, 1.0493]` |
| `integration_coat_of_arms` p0@1024 | `vector` | `0/0` | `59.995/25.552` | `2.3048x` `[1.5670, 3.3898]` | `8.843/4.752` | `1.8045x` `[1.6813, 1.9368]` |
| `page_rotation_90` p0@1024 | `page-geometry` | `0/0` | `2.157/9.977` | `0.3259x` `[0.1456, 0.7296]` | `0.226/0.299` | `0.7650x` `[0.7269, 0.8051]` |
| `cropbox_rotate_2page` p1@1024 | `page-geometry` | `1/1` | `1.152/2.760` | `0.4151x` `[0.1829, 0.9417]` | `0.087/0.110` | `0.7751x` `[0.7157, 0.8394]` |
| `vector_paths` p0@4096 | `vector` | `0/0` | `28.840/30.516` | `0.9047x` `[0.7674, 1.0664]` | `2.492/1.725` | `1.4170x` `[1.3453, 1.4926]` |
| `path_rendering_16` p0@4096 | `vector` | `1/1` | `58.697/215.579` | `0.2958x` `[0.1951, 0.4484]` | `5.177/4.066` | `1.3490x` `[1.1537, 1.5774]` |
| `integration_coat_of_arms` p0@4096 | `vector` | `0/0` | `172.834/197.812` | `0.7981x` `[0.6304, 1.0104]` | `27.430/15.135` | `1.8149x` `[1.6595, 1.9849]` |
| `page_rotation_90` p0@4096 | `page-geometry` | `1/1` | `15.352/45.594` | `0.3892x` `[0.2645, 0.5727]` | `0.638/0.929` | `0.6767x` `[0.5905, 0.7753]` |
| `cropbox_rotate_2page` p1@4096 | `page-geometry` | `1/1` | `2.906/6.039` | `0.5262x` `[0.4017, 0.6894]` | `0.135/0.309` | `0.4265x` `[0.3956, 0.4598]` |
| `text_standard14` p0@1024 | `text-type1` | `1/1` | `12.639/11.062` | `0.9996x` `[0.7040, 1.4194]` | `1.788/1.130` | `1.5197x` `[1.2935, 1.7854]` |
| `font_type1_10` p0@1024 | `text-type1` | `1/1` | `20.184/19.514` | `1.0009x` `[0.7387, 1.3562]` | `3.798/2.295` | `1.7094x` `[1.4509, 2.0140]` |
| `fonts_type1_latex` p0@1024 | `text-type1` | `1/1` | `25.491/23.131` | `1.1456x` `[0.9170, 1.4313]` | `5.155/5.183` | `1.0234x` `[0.9684, 1.0814]` |
| `font_truetype_7` p1@1024 | `text-truetype` | `1/1` | `19.077/19.274` | `0.9096x` `[0.5873, 1.4087]` | `2.905/2.255` | `1.2411x` `[1.1377, 1.3539]` |
| `font_type1_cff_5` p0@1024 | `text-cff` | `1/1` | `10.422/19.251` | `0.6845x` `[0.5321, 0.8806]` | `1.517/1.043` | `1.4717x` `[1.3759, 1.5741]` |
| `pdfjs_cid_cff` p0@1024 | `text-cff` | `1/1` | `4.200/5.576` | `0.6903x` `[0.4224, 1.1283]` | `0.312/0.422` | `0.7554x` `[0.6921, 0.8245]` |
| `font_type3_filled_glyphs` p0@1024 | `text-type3` | `0/0` | `43.977/38.098` | `1.0300x` `[0.8169, 1.2987]` | `8.001/6.734` | `1.1722x` `[1.0974, 1.2521]` |
| `pdfjs_simpletype3font` p0@1024 | `text-type3` | `1/1` | `4.016/6.147` | `0.4961x` `[0.3252, 0.7569]` | `0.121/0.334` | `0.3720x` `[0.3055, 0.4529]` |
| `font_vertical` p0@1024 | `cjk-vertical-rtl` | `0/0` | `9.357/8.830` | `1.2331x` `[0.8477, 1.7937]` | `1.526/1.003` | `1.5665x` `[1.4059, 1.7454]` |
| `font_cid_2` p0@1024 | `cjk-vertical-rtl` | `1/1` | `3.256/6.549` | `0.5409x` `[0.3892, 0.7517]` | `0.238/0.491` | `0.5153x` `[0.4520, 0.5874]` |
| `pdfjs_arabiccidtruetype` p0@1024 | `cjk-vertical-rtl` | `1/1` | `6.550/9.100` | `0.7959x` `[0.5277, 1.2004]` | `1.119/0.998` | `1.1287x` `[0.9498, 1.3412]` |
| `image_rgb8_jpg` p0@1024 | `image-dct` | `1/1` | `7.171/9.628` | `0.5220x` `[0.3252, 0.8381]` | `0.829/0.925` | `0.8813x` `[0.8210, 0.9460]` |
| `image_cmyk_icc_jpg` p0@1024 | `image-dct` | `0/0` | `12.171/62.376` | `0.2712x` `[0.1639, 0.4486]` | `2.200/7.168` | `0.2803x` `[0.2078, 0.3782]` |
| `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0/0` | `13.778/6.435` | `1.4279x` `[0.5538, 3.6816]` | `1.272/0.556` | `2.3639x` `[2.1900, 2.5517]` |
| `stream_jpx_5` p0@1024 | `image-jpx` | `0/0` | `139.617/72.425` | `1.7454x` `[1.2721, 2.3949]` | `27.495/16.658` | `1.6430x` `[1.6047, 1.6823]` |
| `stream_jpx_1` p2@1024 | `image-jpx` | `1/1` | `32.587/25.444` | `1.2857x` `[0.9960, 1.6598]` | `4.154/2.651` | `1.6526x` `[1.5768, 1.7320]` |
| `image_ccit_3` p0@1024 | `image-ccitt` | `1/1` | `23.108/11.668` | `1.6313x` `[1.1115, 2.3941]` | `2.819/2.688` | `1.0870x` `[0.9580, 1.2334]` |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1/1` | `4.488/2.363` | `1.5253x` `[0.7582, 3.0684]` | `0.446/0.473` | `0.9460x` `[0.8782, 1.0189]` |
| `image_jbig2_crash` p0@1024 | `image-jbig2` | `1/1` | `38.956/35.069` | `1.2963x` `[0.9352, 1.7969]` | `4.417/5.361` | `0.8307x` `[0.8006, 0.8619]` |
| `image_jbig2_2` p0@1024 | `image-jbig2` | `1/1` | `68.772/53.869` | `1.6010x` `[0.8610, 2.9771]` | `11.177/10.852` | `1.0322x` `[1.0181, 1.0465]` |
| `mask_luminosity` p0@1024 | `transparency-softmask-icc` | `1/1` | `8.751/25.508` | `0.3821x` `[0.2311, 0.6317]` | `0.941/1.834` | `0.5343x` `[0.5145, 0.5549]` |
| `resvg_masking_mask_with_image` p0@1024 | `transparency-softmask-icc` | `1/1` | `15.936/25.299` | `0.6448x` `[0.6178, 0.6730]` | `0.936/1.806` | `0.5151x` `[0.4906, 0.5409]` |
| `image_rgba8_icc` p0@1024 | `transparency-softmask-icc` | `1/1` | `20.658/16.545` | `0.9346x` `[0.6093, 1.4337]` | `1.286/1.004` | `1.3246x` `[1.2734, 1.3777]` |
| `pdfjs_alphatrans` p0@1024 | `transparency-softmask-icc` | `1/1` | `8.672/8.209` | `1.0459x` `[0.4107, 2.6636]` | `0.961/0.610` | `1.5935x` `[1.5346, 1.6547]` |
| `pattern_shading_type2_many` p0@1024 | `gradient-pattern` | `1/1` | `42.395/51.967` | `0.9022x` `[0.5198, 1.5659]` | `5.269/4.004` | `1.3009x` `[1.2128, 1.3953]` |
| `pattern_shading_type6_2` p0@1024 | `gradient-pattern` | `0/0` | `1563.432/5946.348` | `0.2294x` `[0.1738, 0.3028]` | `506.716/616.860` | `0.8357x` `[0.7713, 0.9055]` |
| `pattern_tiling_nested` p0@1024 | `gradient-pattern` | `1/1` | `29.698/17.745` | `1.8909x` `[0.7707, 4.6390]` | `2.027/1.379` | `1.4865x` `[1.3688, 1.6143]` |
| `pdfjs_freeculture` p1@1024 | `long-document` | `1/1` | `11.479/12.024` | `0.8740x` `[0.6823, 1.1195]` | `2.620/1.639` | `1.5855x` `[1.4551, 1.7276]` |
| `corpus_0004641` p43@1024 | `long-document` | `0/0` | `129.540/159.871` | `0.9429x` `[0.6203, 1.4333]` | `24.444/17.296` | `1.3975x` `[1.3477, 1.4492]` |
| `encrypted_aes_256` p0@1024 | `encrypted` | `1/1` | `2.845/9.188` | `0.3464x` `[0.1748, 0.6864]` | `0.325/0.402` | `0.8277x` `[0.7843, 0.8734]` |
| `xref_invalid_offsets` p0@1024 | `broken-repair` | `1/1` | `2.333/2.538` | `0.9920x` `[0.5187, 1.8971]` | `0.402/0.271` | `1.4263x` `[1.2455, 1.6333]` |
| `image_ccit_4` p0@1024 | `ccit4` | `1/1` | `24.971/17.127` | `1.4509x` `[0.7344, 2.8666]` | `3.589/3.752` | `0.9530x` `[0.8714, 1.0421]` |

</details>

## 7. Fresh Apple M5 Max `arm64` 9-Cell `folio_prof` Profile (`cpu,alloc` + `rc`)

- **Sampling totals**: `4,608` CPU self samples across `9` cells (`221..797` per cell), `user = 3,177 (68.95%, incl. CLI sha_block)` / `external = 1,209 (26.24%)` / `runtime_std = 149 (3.23%)` / `runtime_rc = 59 (1.28%)` / `runtime_mem = 14 (0.30%)` (within top-200 functions per cell).

### 7.1 User-Only (ex-`sha_block`) Top 15 (9-Cell Unweighted Mean)

| # | Function | Source Location | Mean Share | Peak Cell (`max`) | Cells | Raw Samples |
|---:|---|---|---:|---|---:|---:|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | `packages/sparse_strip/src/image_sampler.pion:1332` | **`9.05%`** | `pattern_tiling_nested p0@1024` (`81.49%`) | `1/9` | `559` |
| 2 | `composite_alpha_normal_impl` | `packages/sparse_strip/src/sampled_paint.pion:348` | **`4.93%`** | `mask_luminosity p0@1024` (`44.39%`) | `1/9` | `87` |
| 3 | `eval_lut4_17_tri` | `packages/icc/src/clut.pion:2380` | **`3.83%`** | `image_cmyk_icc_jpg p0@1024` (`34.45%`) | `1/9` | `134` |
| 4 | `horizontal_gray_exact_lut` | `packages/folio_render/src/image_resample.pion:810` | **`3.68%`** | `image_ccit_3 p0@1024` (`33.14%`) | `1/9` | `226` |
| 5 | `fill_axis_nearest_unmasked_upscale` | `packages/sparse_strip/src/image_sampler.pion:2250` | **`3.61%`** | `image_rgb8_jpg p0@1024` (`26.08%`) | `2/9` | `140` |
| 6 | `Tiles::sort_tiles` | `packages/sparse_strip/src/tile.pion:188` | **`3.43%`** | `integration_coat_of_arms p0@4096` (`18.80%`) | `6/9` | `31` |
| 7 | `fill_axis_nearest_same_row_upscale` | `packages/sparse_strip/src/image_sampler.pion:2084` | **`2.91%`** | `image_rgb8_jpg p0@1024` (`21.09%`) | `2/9` | `113` |
| 8 | `fill_luminance` | `packages/folio_render/src/soft_mask.pion:87` | **`2.89%`** | `mask_luminosity p0@1024` (`26.02%`) | `1/9` | `51` |
| 9 | `inverse_h_rows` | `packages/jpeg2000/src/wavelet.pion:84` | **`2.05%`** | `corpus_0004641 p43@1024` (`18.44%`) | `1/9` | `33` |
| 10 | `decode_g4_row` | `packages/ccitt/src/lines.pion:567` | **`1.97%`** | `image_ccit_3 p0@1024` (`17.74%`) | `1/9` | `121` |
| 11 | `ContentParser::next_op` | `packages/folio_syntax/src/content.pion:309` | **`1.92%`** | `path_rendering_16 p0@4096` (`11.11%`) | `4/9` | `11` |
| 12 | `blit_run` | `packages/sparse_strip/src/glyph_blit.pion:196` | **`1.86%`** | `font_type1_10 p0@1024` (`16.74%`) | `1/9` | `37` |
| 13 | `fill_axis_nearest_unmasked_slow` | `packages/sparse_strip/src/image_sampler.pion:2190` | **`1.78%`** | `image_ccit_3 p0@1024` (`15.98%`) | `1/9` | `109` |
| 14 | `rgb_row` | `packages/jpeg/src/color.pion:396` | **`1.76%`** | `image_rgb8_jpg p0@1024` (`15.87%`) | `1/9` | `70` |
| 15 | `decode_hex_prefix` | `packages/folio_syntax/src/object.pion:708` | **`1.74%`** | `image_cmyk_icc_jpg p0@1024` (`15.17%`) | `2/9` | `61` |

### 7.2 All-Category Top 15 (ex-`sha_block`, % of Total Cell CPU Samples, 9-Cell Unweighted Mean)

| # | Category | Function | Mean Share | Peak Cell (`max`) | Cells | Raw Samples |
|---:|---|---|---:|---|---:|---:|
| 1 | `external` | `[external]` | **`15.23%`** | `integration_coat_of_arms p0@4096` (`44.77%`) | `9/9` | `538` |
| 2 | `user` | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | **`7.85%`** | `pattern_tiling_nested p0@1024` (`70.67%`) | `1/9` | `559` |
| 3 | `external` | `pion_simd_fill_rgba8_bytes` | **`5.59%`** | `path_rendering_16 p0@4096` (`46.76%`) | `3/9` | `149` |
| 4 | `external` | `pion_simd_over_rgba8` | **`3.54%`** | `image_rgb8_jpg p0@1024` (`14.29%`) | `5/9` | `190` |
| 5 | `user` | `eval_lut4_17_tri` | **`3.39%`** | `image_cmyk_icc_jpg p0@1024` (`30.52%`) | `1/9` | `134` |
| 6 | `user` | `horizontal_gray_exact_lut` | **`3.34%`** | `image_ccit_3 p0@1024` (`30.05%`) | `1/9` | `226` |
| 7 | `external` | `pion_simd_fill_rgba8` | **`2.87%`** | `mask_luminosity p0@1024` (`15.60%`) | `6/9` | `155` |
| 8 | `user` | `fill_axis_nearest_unmasked_upscale` | **`2.57%`** | `image_rgb8_jpg p0@1024` (`17.48%`) | `2/9` | `140` |
| 9 | `user` | `fill_axis_nearest_same_row_upscale` | **`2.08%`** | `image_rgb8_jpg p0@1024` (`14.13%`) | `2/9` | `113` |
| 10 | `user` | `decode_g4_row` | **`1.79%`** | `image_ccit_3 p0@1024` (`16.09%`) | `1/9` | `121` |
| 11 | `user` | `composite_alpha_normal_impl` | **`1.71%`** | `mask_luminosity p0@1024` (`15.43%`) | `1/9` | `87` |
| 12 | `user` | `inverse_h_rows` | **`1.71%`** | `corpus_0004641 p43@1024` (`15.42%`) | `1/9` | `33` |
| 13 | `user` | `fill_axis_nearest_unmasked_slow` | **`1.61%`** | `image_ccit_3 p0@1024` (`14.49%`) | `1/9` | `109` |
| 14 | `external` | `pion_simd_over_solid_rgba8` | **`1.58%`** | `mask_luminosity p0@1024` (`14.18%`) | `1/9` | `80` |
| 15 | `user` | `decode_hex_prefix` | **`1.53%`** | `image_cmyk_icc_jpg p0@1024` (`13.44%`) | `2/9` | `61` |

### 7.3 Per-Cell `cpu` + `alloc` + `rc` Totals (`rc_alloc_repeat = 5`)

| Cell | Clean ms | `cpu_repeat` | CPU Samples (`uex/sha`) | IPC | Managed Allocs / run | Managed KB / run | RC Ops (`5` runs) | Peak Reserved (MiB) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `pattern_tiling_nested p0@1024` | `2.027` | `540` | `797` (`686/6`) | `6.30` | `1,832` | `103.3` | `43,694` (`8,739/run`) | `6.47` | `9.5` |
| `image_rgb8_jpg p0@1024` | `0.829` | `1834` | `663` (`441/5`) | `6.29` | `493` | `30.1` | `47,727` (`9,545/run`) | `6.70` | `9.4` |
| `mask_luminosity p0@1024` | `0.941` | `1086` | `567` (`196/3`) | `6.13` | `838` | `52.4` | `82,564` (`16,513/run`) | `7.34` | `10.2` |
| `image_ccit_3 p0@1024` | `2.819` | `472` | `759` (`682/7`) | `4.71` | `415` | `25.8` | `145,556` (`29,111/run`) | `7.01` | `10.2` |
| `image_cmyk_icc_jpg p0@1024` | `2.200` | `559` | `448` (`389/9`) | `6.80` | `544` | `32.7` | `49,077` (`9,815/run`) | `12.15` | `16.7` |
| `font_type1_10 p0@1024` | `3.798` | `160` | `330` (`221/9`) | `5.09` | `11,161` | `563.0` | `1,221,515` (`244,303/run`) | `7.71` | `11.8` |
| `corpus_0004641 p43@1024` | `24.444` | `15` | `221` (`179/7`) | `5.99` | `35,799` | `2104.4` | `671,951` (`134,390/run`) | `18.88` | `25.7` |
| `integration_coat_of_arms p0@4096` | `27.430` | `15` | `454` (`133/110`) | `5.31` | `9,004` | `546.3` | `2,029,424` (`405,885/run`) | `65.96` | `71.3` |
| `path_rendering_16 p0@4096` | `5.177` | `60` | `369` (`18/76`) | `4.39` | `4,627` | `275.1` | `301,610` (`60,322/run`) | `55.40` | `60.2` |

- **Hotspot Shift vs `#185` (`38caa7f2`)**:
  - `font_type1_10 p0@1024`: managed allocations dropped from `46,054 -> 11,161 / run` (`-75.8%`, `3539.3 -> 563.0 KB`), RC ops dropped `435,706 -> 244,303 / run` (`-43.9%`).
  - `corpus_0004641 p43@1024`: peak reserved dropped `39.37 -> 18.88 MiB` (`-52.0%`), peak RSS `49.5 -> 25.7 MiB`, RC ops `182,653 -> 134,390 / run` (`-26.4%`).
  - `strip_render` & `rect_render` & `store_tile_component` dropped out of the User Top 15; `ContentParser::next_op` fell from `#8` (`2.79%`) to `#11` (`1.92%`).

## 8. Archived Raw Artifacts (`AFK-surf/folio-corpus`)

All `14` raw artifacts (`389,192 B` total) are archived in [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus/commit/17ee6a63206b88545e1a871c781f8152ce11cf7a) under `sha256/<sha256>` and indexed in `bench-artifacts.tsv`, keeping `packages/folio` in-repo fixtures at `+0 B`.

| Artifact Name | SHA-256 | Size (B) |
|---|---|---:|
| `w4-5b57c979-custom-mem.tsv.gz` | `6114d8fd587dbefb0748f91af97fdb67d8be9505d171ba24271804afe5a2c0bc` | `4,145` |
| `w4-5b57c979-custom-review.tsv.gz` | `c8d25e1002575599c470ddbfbdb7b24c1a1dff05dbe18e7138634726e653722b` | `36,008` |
| `w4-5b57c979-custom-steady.tsv.gz` | `819e1163428307e662dab9539c2e8e0291529dfa37923f9d1828b5493301bd6d` | `16,446` |
| `w4-5b57c979-linux-ccit4.tsv.gz` | `98d3e1583d001fb4653505a4bdc6c0f0f47a4ffbb0fffc5c11e5aff161df13f0` | `1,559` |
| `w4-5b57c979-linux-native46.tsv` | `44a6db4045ddc8c6b8f0aff0651877182d66664023dd60b02d55775ff661f9d8` | `3,865` |
| `w4-5b57c979-linux-samples.tsv.gz` | `ed71bdf719c209bfdce9178f6fbfded59c9af6884d386ef80cb4db2a9c3bc7d6` | `62,025` |
| `w4-5b57c979-mac-ccit4.tsv.gz` | `a907bddeec01dfeb893d27d232f59f9c30be12495914c141744eadf16f502674` | `1,390` |
| `w4-5b57c979-mac-native46.tsv` | `e2b43e0c08b6556f8d3aafb960437fa433532967f8494bca6f1322fc1e131588` | `3,815` |
| `w4-5b57c979-mac-prof-9cells.json.gz` | `9b95b3961acf6da6cdb614fa142f804bc6c64d450c90e60841ad8898c1e1f818` | `108,829` |
| `w4-5b57c979-mac-samples.tsv.gz` | `8a50acfafc63b1409ae5d00051577aa1f372162caac6055ac81b7918919e12ec` | `55,822` |
| `w4-5b57c979-startup-default.tsv.gz` | `229aeb9673aa7e913c933085faacd3e2e9da6b5d7153ae74c4794e1b39c45e2d` | `8,756` |
| `w4-5b57c979-startup-steady.tsv.gz` | `1c0105523ec431976080a8b067879d1c7464d1722f90182c06944b9c9e6bb10b` | `8,632` |
| `w4-5b57c979-w1-wasm-default.tsv.gz` | `7e0515bb3c525b04b1fec4dcd33a25c137384f9804014fa62ba1e3fcd4ef1495` | `41,798` |
| `w4-5b57c979-w1-wasm-steady.tsv.gz` | `1898d7e780f9b0f6576e8cdb5918546beb1ab5fe934d69d37ce60b86dc9d4c25` | `41,909` |
