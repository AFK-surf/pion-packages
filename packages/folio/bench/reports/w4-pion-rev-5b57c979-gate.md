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
| `pdf-worker.wasm` (`sh packages/folio/worker/build.sh`, Binaryen `125 -Oz`, ABI v1) | `wasm32` (Linux & Mac bit-identical raw) | **`2,056,506 B`** (`66.30%` of Rust raw) | Raw SHA `b06ba590...` identical Linux/Mac; `build.sh` SHA `6bbdedd1...` (`-22,984 B` / `-1.11%` vs `#185` `2,079,490 B`, `103` active Data segs); GNU `gzip -9nc` **`1,048,116 B`** (`70.38%` of Rust `1,489,246 B`, `-4,662 B` vs `#185`); `brotli -11` **`911,080 B`** (`73.24%` of Rust `1,243,890 B`, `-2,027 B` vs `#185`); `0` imports |
| Manifest `201/201` Parity | vs `goldens/wasm32-simd128.tsv` (3 targets) | **`201 / 201` 0-diff** | Folio Linux Native / Mac Native / Wasm32 all byte-exact vs `wasm32-simd128.tsv` (`198` `ok` + `3` `error:open_failed:Decryption`; pre-existing `57/201` Rust Native vs Wasm diff unchanged) |
| Custom `638/638` Parity | Linux Native / Mac Native / Wasm32 | **0 Folio diffs (`0/638`)** | Wasm `616/616` match vs Rust `ci-pdf-worker.wasm`; Linux Native `502` Exact / `114` Diff vs Linux Rust; Mac Native `501` Exact / `115` Diff vs Mac Rust; `10` partial + `12` expected_error |
| `313` Custom Wasm32 Linear Memory | `wasm32` | **`313 / 313 <= Rust` @1024p0** | `@256px p0`: `13,602p` (`850.1 MiB`, `311/313 <= Rust`, `-575p` vs `#185`); `@1024px p0`: **`30,400p` (`1,900.0 MiB`, `313/313 <= Rust`, `-680p` vs `#185`)**; `@1024px --all`: `31,053p` (`1,940.8 MiB`, `312/313`, `-680p` vs `#185`) |
| Startup Breakdown (`vector_paths p0@256`) | Single-vCPU Wasm (`taskset -c 1`, `n=20`) | **`0.7850x` / `0.5925x` steady** | `default` (`compile 0.6388x`, `open 1.7080x`, `cold0 0.4876x`, `steady 0.7850x`); `--no-liftoff` (`compile 0.6633x`, `open 2.2402x`, `cold0 0.7882x`, `steady 0.5925x`; `#185`: `0.7211x` / `0.5749x`) |
| W1 `18`-Cell Wasm32 | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.3589x` (`18/18` wins)** | `default` per-round med geo `0.4520x` (`17/18 <1.0` & `1s UB95<1.0`, `16/18 2s CI<1.0`), `ALL all` steady `0.6353x`; `--no-liftoff` per-round med geo **`0.3589x`** (**`18/18` `1s UB95 < 1.0` & `2s CI < 1.0`**), `ALL all` steady `0.5646x` (`#185`: `0.4126x` / `0.3441x`) |
| `308 ok` Custom `--no-liftoff` steady `@256px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.7259x`** mean (`0.7383x` med) | Folio faster `248/308`, W/T/L(5%) `229/36/43`; steady mean sum `4726.69` vs `5527.59 ms` (`0.8551x`), cold0 sum `274909.94` vs `327224.95 ms` (`0.8401x`) (`#185`: `0.7596x` mean) |
| `308 ok` Custom `--no-liftoff` steady `@1024px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.5183x`** mean (`0.5185x` med) | Folio faster `279/308`, W/T/L(5%) `273/9/26`; steady mean sum `31622.54` vs `44179.92 ms` (`0.7158x`), cold0 sum `307110.36` vs `371301.36 ms` (`0.8271x`) (`#185`: `0.5486x` mean) |
| Native `-O3` 46 + `image_ccit_4` (Linux `x86_64`) | vs Linux Rust `-O3` (`warmup=1, 5r×5rep`) | **`0.7975x`** (`34/46` <=1.0) | `#185` `0.8386x -> 0.7975x` (`-4.90%`); Exact 34: `0.7321x` (`27/34`, `#185`: `0.8025x`); `image_ccit_4` `1.1922x -> 2.0696x` steady (`0.7270x` cold0) |
| Native `-O3` 46 + `image_ccit_4` (macOS `arm64`) | vs Mac Rust `-O3` (`warmup=1, 5r×5rep`) | **`1.0610x`** (`18/46` <=1.0) | `#185` `1.0654x -> 1.0610x` (`-0.41%`); Exact 34: `1.0278x` (`14/34`, `#185`: `1.0155x`); `image_ccit_4` `1.0415x -> 0.9466x` steady (`[0.8693, 1.0309]`, `0.9162x` cold0; point estimate faster, 95% CI spans 1, non-significant) |
| Fresh Apple M5 Max 9-cell `folio_prof` | `--profile=cpu,alloc` + `rc` (`4,608` samples) | **Top-15 & RC/alloc refreshed** | `user 68.9%` (incl. `sha_block`), `external 26.2%`, `runtime_std 3.2%`, `runtime_rc 1.3%`, `runtime_mem 0.3%`; `allocs/run` and `rc_ops/run` reduced across `font_type1_10` (`46,054 -> 11,161` allocs, `435.7k -> 244.3k` rc) & `corpus_0004641` (`39,626 -> 35,799` allocs) |

## 1. Toolchain, Repository Checks & Unit/Sanitizer Gates

- **`PION_REV` Pin**: `origin/main@a8e8089a` pins `5b57c979bbd0374030ba2ed26d90630dcdf38d3a`. Both Linux `x86_64` and macOS `arm64` toolchains were bootstrapped and compiled cleanly from `5b57c979` (`pionc 0.1.0, abi pionc-v0.41, self-hosted`).
- **No-Slab ASan + LSan (`PION_USE_SLAB=0`)**: Built `libpionrt_asan.a` with `-std=c11 -O1 -ffp-contract=off -g -DPION_USE_SLAB=0 -fsanitize=address,leak -fno-omit-frame-pointer` (`0` `pion_slab_alloc` symbols in `nm`) and linked via a `cc -fsanitize=address,leak` `PATH` wrapper. All `9` Folio and image codec packages passed **`886 / 886`** tests with `0` leaks or memory errors (`sparse_strip 183`, `folio_interpret 39`, `folio_render 247`, `folio 9`, `flate 32`, `folio_syntax 72`, `ccitt 74`, `jbig2 211`, `jpeg2000 19`).
- **`wasm32` Test Suite**: `pionc test --target wasm32 --only-pkg --jobs 4` executed `159` packages (`9,009` total tests): **`9,008 / 9,009` PASS**, `deps_skipped=0`, with the sole pre-existing failure `texmath: security: deep nesting depth guard`. All `9` Folio/image packages passed **`886 / 886`** under `wasm32`.

## 2. `pdf-worker.wasm` (`sh packages/folio/worker/build.sh`, Binaryen `125 -Oz`), Section Breakdown & Cross-Host Reproducibility

| Metric | `pdf-worker.wasm` (`5b57c979`, `build.sh`) | `#185` (`38caa7f2`) | Locked Rust `ci-pdf-worker.wasm` (`2a1daba9`) | Folio / Rust Ratio |
|---|---:|---:|---:|---:|
| Raw `.wasm` (`PION_NO_WASM_OPT=1`) | `2,509,586` B (SHA `b06ba590...`, Linux & Mac bit-identical) | SHA `68e31589...` | — | `test_abi.mjs` PASS (raw) |
| Binaryen `125 -Oz` (`build.sh`, `--skip-pass=memory-packing`) | **`2,056,506` B** (`1.96 MiB`) | `2,079,490` B | `3,101,793` B (`2.96 MiB`) | **`66.30%`** (`-1,045,287 B`, `-22,984 B` vs `#185`) |
| Final SHA-256 (`build.sh`) | `6bbdedd1de40f50c0e4eac8c09e2b5d7740e4d1b8f60570983a1f7f3afc0026a` | `ae8ce359...` | `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` | `test_abi.mjs` PASS (`-Oz`) |
| GNU `gzip -9nc` | **`1,048,116` B** | `1,052,778` B | `1,489,246` B | **`70.38%`** (`-441,130 B`, `-4,662 B` vs `#185`) |
| Node `zlib` `gzip-9` (host zlib) | `1,048,440` B | `1,050,463` B | `1,488,844` B | **`70.42%`** (`-440,404 B`) |
| `brotli -11` | **`911,080` B** | `913,107` B | `1,243,890` B | **`73.24%`** (`-332,810 B`, `-2,027 B` vs `#185`) |
| Wasm `Code` section (id=10) | `1,032,045` B (`1,528` fns) | `1,012,997` B (`1,496` fns) | `1,916,695` B (`4,084` fns) | **`53.85%`** code size (`+19,048 B`, `+32` fns vs `#185`) |
| Wasm `Data` section (id=11) | `1,019,610` B (`103` active segs) | `1,061,860` B (`94` segs) | `1,178,033` B | **`86.55%`** (`-42,250 B` vs `#185`) |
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
| Wasm `compile` | `22.578` | `35.206` | **`0.6388x`** (`[0.6350, 0.6426]`) | `25.634` | `37.716` | **`0.6633x`** (`[0.6207, 0.7087]`) |
| Wasm `instantiate` | `3.540` | `3.912` | **`0.9057x`** (`[0.8937, 0.9180]`) | `11.058` | `8.297` | **`1.1834x`** (`[1.0419, 1.3441]`) |
| `copy_in` | `4.007` | `0.661` | **`6.0360x`** (`[5.9321, 6.1417]`) | `95.776` | `14.738` | **`6.2046x`** (`[5.9251, 6.4973]`) |
| `open` | `9.984` | `5.769` | **`1.7080x`** (`[1.6793, 1.7372]`) | `319.651` | `145.214` | **`2.2402x`** (`[2.1096, 2.3789]`) |
| Render `cold0` (`iter=0`) | `30.474` | `62.981` | **`0.4876x`** (`[0.4626, 0.5140]`) | `674.311` | `846.677` | **`0.7882x`** (`[0.7631, 0.8141]`) |
| Render `steady` sum (`iter=2..7`) | `50.617` | `64.958` | **`0.7850x`** (`[0.7345, 0.8390]`) | `4.182` | `6.858` | **`0.5925x`** (`[0.5687, 0.6173]`) |
| `copy` out | `0.969` | `0.470` | **`1.7433x`** (`[0.6425, 4.7302]`) | `0.378` | `0.427` | **`0.9008x`** (`[0.8749, 0.9275]`) |
| Process `cpu` (user+sys) | `356.425` | `428.494` | **`0.8399x`** (`[0.8162, 0.8643]`) | `1381.481` | `1304.861` | **`1.0447x`** (`[1.0184, 1.0717]`) |

- **Startup Wasm linear memory high-water mark**: `2.2 MiB` vs Rust `3.2 MiB` (`35p` vs `52p`; `-1p` vs `#185`'s `36p`); `load1` during measurement `default` `0.80..1.14` (med `0.81`), `--no-liftoff` `1.05..1.12` (med `1.08`).

### 5.2 W1 `18`-Cell `wasm32` (`default` & `--no-liftoff`)

#### W1 `default` (V8 Liftoff -> TurboFan) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 1.08..1.40`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | `#185` Ratio |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `417.497` | `647.951` | **`0.6381x`** | `[0.6227, 0.6539]` | `0.6651x` |
| Wasm `instantiate` | `93.976` | `101.059` | **`0.8987x`** | `[0.8698, 0.9287]` | `0.9126x` |
| `copy_in` | `69.281` | `17.806` | **`3.9679x`** | `[3.7994, 4.1439]` | `3.7633x` |
| `open` | `201.300` | `101.630` | **`1.9667x`** | `[1.9189, 2.0157]` | `2.2729x` |
| Render `cold0` (`iter=0`) | `3467.202` | `5586.370` | **`0.6247x`** | `[0.6070, 0.6429]` | `0.6575x` |
| Render `steady` sum (`iter=2..7`) | `2934.202` | `4657.894` | **`0.6353x`** | `[0.6008, 0.6718]` | `0.6305x` |
| `copy` frames out | `5879.915` | `5140.224` | **`1.1145x`** | `[1.0452, 1.1884]` | `0.9444x` |
| Process `cpu` (user+sys) | `19913.251` | `23242.412` | **`0.8355x`** | `[0.8046, 0.8676]` | `0.8178x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.4520x`** (`<1.0x`: `17/18`, `1s UB95 < 1.0`: `17/18`, `2s CI < 1.0`: `16/18`); `cold0` geomean = **`0.5095x`**.

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `1.032` | `5.576` | `0.1818x` | `[0.1513, 0.2185]` | `0.5567x` |
| `cropbox_rotate_2page` p0 | `1024` | `3.061` | `9.705` | `0.2959x` | `[0.2304, 0.3799]` | `0.3973x` |
| `cropbox_rotate_2page` p0 | `4096` | `2.740` | `14.332` | `0.2001x` | `[0.1738, 0.2305]` | `0.3672x` |
| `cropbox_rotate_2page` p1 | `256` | `0.282` | `0.837` | `0.3072x` | `[0.1925, 0.4901]` | `0.4989x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.921` | `3.532` | `0.2446x` | `[0.2144, 0.2790]` | `0.4691x` |
| `cropbox_rotate_2page` p1 | `4096` | `2.106` | `8.198` | `0.2810x` | `[0.2239, 0.3528]` | `0.2589x` |
| `integration_coat_of_arms` p0 | `256` | `39.552` | `44.602` | `0.9079x` | `[0.8299, 0.9932]` | `0.9801x` |
| `integration_coat_of_arms` p0 | `1024` | `64.722` | `68.980` | `0.9380x` | `[0.9351, 0.9408]` | `1.0357x` |
| `integration_coat_of_arms` p0 | `4096` | `186.487` | `266.710` | `0.6921x` | `[0.6608, 0.7249]` | `0.5857x` |
| `page_rotation_90` p0 | `256` | `5.644` | `8.675` | `0.5522x` | `[0.3355, 0.9090]` | `0.4034x` |
| `page_rotation_90` p0 | `1024` | `8.971` | `18.556` | `0.4936x` | `[0.4040, 0.6030]` | `0.3514x` |
| `page_rotation_90` p0 | `4096` | `13.224` | `32.356` | `0.4025x` | `[0.3596, 0.4506]` | `0.3846x` |
| `path_rendering_16` p0 | `256` | `23.269` | `20.253` | `1.1890x` | `[1.1043, 1.2803]` | `0.8909x` |
| `path_rendering_16` p0 | `1024` | `12.573` | `17.608` | `0.6940x` | `[0.6415, 0.7508]` | `0.8058x` |
| `path_rendering_16` p0 | `4096` | `37.250` | `122.331` | `0.3024x` | `[0.2684, 0.3406]` | `0.6324x` |
| `vector_paths` p0 | `256` | `8.256` | `8.627` | `0.9308x` | `[0.8652, 1.0013]` | `0.4401x` |
| `vector_paths` p0 | `1024` | `9.264` | `15.731` | `0.5870x` | `[0.5236, 0.6580]` | `0.4209x` |
| `vector_paths` p0 | `4096` | `13.704` | `50.454` | `0.3098x` | `[0.2257, 0.4252]` | `0.3988x` |

#### W1 `--no-liftoff` (Pure TurboFan steady state) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 1.06..1.36`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | `#185` Ratio |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `349.660` | `565.147` | **`0.6211x`** | `[0.6013, 0.6416]` | `0.6149x` |
| Wasm `instantiate` | `128.444` | `117.000` | **`1.0097x`** | `[0.8776, 1.1618]` | `0.9838x` |
| `copy_in` | `1363.315` | `220.279` | **`6.0172x`** | `[5.7238, 6.3256]` | `6.1903x` |
| `open` | `4639.296` | `2216.697` | **`2.1386x`** | `[2.0028, 2.2836]` | `2.1597x` |
| Render `cold0` (`iter=0`) | `11939.704` | `15876.110` | **`0.7829x`** | `[0.7331, 0.8362]` | `0.7909x` |
| Render `steady` sum (`iter=2..7`) | `2308.320` | `4076.739` | **`0.5646x`** | `[0.5549, 0.5745]` | `0.5281x` |
| `copy` frames out | `4122.292` | `3598.046` | **`1.1253x`** | `[0.9776, 1.2952]` | `0.9992x` |
| Process `cpu` (user+sys) | `29909.485` | `32611.874` | **`0.9409x`** | `[0.8800, 1.0060]` | `0.9424x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.3589x`** (`<1.0x`: `18/18`, `1s UB95 < 1.0`: `18/18`, `2s CI < 1.0`: `18/18`); `cold0` geomean = **`0.8291x`**.

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `0.372` | `0.581` | `0.6395x` | `[0.6336, 0.6454]` | `0.8193x` |
| `cropbox_rotate_2page` p0 | `1024` | `0.976` | `4.674` | `0.2134x` | `[0.1999, 0.2278]` | `0.8159x` |
| `cropbox_rotate_2page` p0 | `4096` | `1.797` | `10.147` | `0.1792x` | `[0.1734, 0.1852]` | `0.8222x` |
| `cropbox_rotate_2page` p1 | `256` | `0.109` | `0.285` | `0.3846x` | `[0.3777, 0.3916]` | `1.2402x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.504` | `3.568` | `0.1461x` | `[0.1346, 0.1586]` | `1.1883x` |
| `cropbox_rotate_2page` p1 | `4096` | `0.805` | `6.816` | `0.1218x` | `[0.1155, 0.1284]` | `1.1059x` |
| `integration_coat_of_arms` p0 | `256` | `34.274` | `40.270` | `0.8508x` | `[0.8476, 0.8541]` | `0.7991x` |
| `integration_coat_of_arms` p0 | `1024` | `59.915` | `68.895` | `0.8706x` | `[0.8684, 0.8728]` | `0.7395x` |
| `integration_coat_of_arms` p0 | `4096` | `184.274` | `286.164` | `0.6495x` | `[0.6254, 0.6745]` | `0.7816x` |
| `page_rotation_90` p0 | `256` | `0.480` | `0.744` | `0.6391x` | `[0.6253, 0.6532]` | `0.7190x` |
| `page_rotation_90` p0 | `1024` | `1.715` | `6.031` | `0.2855x` | `[0.2834, 0.2876]` | `0.7832x` |
| `page_rotation_90` p0 | `4096` | `6.345` | `28.384` | `0.2217x` | `[0.2167, 0.2268]` | `0.7125x` |
| `path_rendering_16` p0 | `256` | `2.943` | `4.651` | `0.6349x` | `[0.6296, 0.6403]` | `0.7603x` |
| `path_rendering_16` p0 | `1024` | `5.819` | `13.219` | `0.4395x` | `[0.4373, 0.4418]` | `0.7545x` |
| `path_rendering_16` p0 | `4096` | `30.699` | `124.973` | `0.2475x` | `[0.2327, 0.2632]` | `0.7840x` |
| `vector_paths` p0 | `256` | `0.684` | `0.999` | `0.6846x` | `[0.6705, 0.6990]` | `0.8054x` |
| `vector_paths` p0 | `1024` | `2.244` | `7.592` | `0.2987x` | `[0.2907, 0.3068]` | `0.7954x` |
| `vector_paths` p0 | `4096` | `10.778` | `50.818` | `0.2118x` | `[0.2102, 0.2135]` | `0.7164x` |

### 5.3 `308 ok` Custom `--no-liftoff` Steady (`@256px` & `@1024px`, `repeat=8`, `taskset -c 1`, `load1 ≈ 0.4–1.2`)

| Resolution | Steady Mean Geomean | Steady Med Geomean | Steady Mean Sum (ms) | Cold0 Sum (ms) | Faster (`mean`) | W/T/L (`5%` deadband) | `#185` Mean Geomean |
|---|---:|---:|---:|---:|---:|---|---:|
| `@256px` (`308 ok`) | **`0.7259x`** | **`0.7383x`** | `4726.69` vs `5527.59` (`0.8551x`) | `274909.94` vs `327224.95` (`0.8401x`) | `248 / 308` | `229 / 36 / 43` | `0.7596x` |
| `@1024px` (`308 ok`) | **`0.5183x`** | **`0.5185x`** | `31622.54` vs `44179.92` (`0.7158x`) | `307110.36` vs `371301.36` (`0.8271x`) | `279 / 308` | `273 / 9 / 26` | `0.5486x` |

- **`@1024px` Top 5 wins (`med`)**: `dict_read_as_stream.pdf` (`0.345` vs `4.405 ms`, `0.0783x`), `metadata_in_object_stream_encrypted.pdf` (`0.393` vs `4.845 ms`, `0.0811x`), `issue1023.pdf` (`0.620` vs `5.508 ms`, `0.1126x`), `object_stream_wrong_index.pdf` (`0.990` vs `8.090 ms`, `0.1224x`), `deeply_nested_object.pdf` (`0.700` vs `4.705 ms`, `0.1488x`)
- **`@1024px` Top 5 slowest (`med`)**: `image_inline_3.pdf` (`1126.928` vs `451.636 ms`, `2.4952x`), `issue_missing_jpeg_image.pdf` (`103.810` vs `47.127 ms`, `2.2028x`), `pattern_shading_type3_3.pdf` (`34.979` vs `20.298 ms`, `1.7233x`), `image_inline_4.pdf` (`210.961` vs `122.574 ms`, `1.7211x`), `pattern_shading_type3_1.pdf` (`34.689` vs `20.498 ms`, `1.6923x`)
- **`@1024px` Tracked codecs/shading (`med`)**: `image_cmyk_icc_jpg.pdf` `19.936` vs `96.893 ms` (`0.2058x`); `resvg_masking_mask_with_image.pdf` `8.471` vs `36.910 ms` (`0.2295x`); `mask_luminosity.pdf` `11.646` vs `37.248 ms` (`0.3127x`); `image_ccit_4.pdf` `21.437` vs `59.694 ms` (`0.3591x`); `image_ccit_3.pdf` `16.272` vs `43.983 ms` (`0.3700x`); `path_rendering_16.pdf` `5.826` vs `13.443 ms` (`0.4334x`); `image_jbig2_crash.pdf` `26.964` vs `57.591 ms` (`0.4682x`); `pattern_shading_type6_2.pdf` `3024.619` vs `4990.115 ms` (`0.6061x`); `font_type1_10.pdf` `22.743` vs `30.154 ms` (`0.7542x`); `integration_coat_of_arms.pdf` `59.447` vs `68.760 ms` (`0.8646x`); `stream_jpx_5.pdf` `113.053` vs `111.624 ms` (`1.0128x`).

## 6. Dual-Architecture Native `-O3` 46-Cell + `image_ccit_4` (`Linux x86_64` & `macOS arm64`)

- **Protocol**: `warmup=1`, `rounds=5` (alternating AB/BA order), `repeat=5`, `steady_start=1` (`iter=1..4` median per round, paired geometric mean across rounds) for both `46`-cell and `image_ccit_4` (Linux `taskset -c 1`, quiet `load1 <= 1.00`; Mac `--cpu -1`).

### 6.1 Slice Summary (Each Architecture vs Its Own Native Rust `-O3`)

**Linux `x86_64` vs Linux Rust `-O3`**:

| Slice | Count | Steady Geomean | `#185` Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`0.7975x`** | `0.8386x` | `0.6657x` | `4444.70` vs `6716.17 ms` (`0.6618x`) | `34/46` | `34/0/12` | `32/2/12` |
| Exact 34 | `34` | **`0.7321x`** | `0.8025x` | `0.6553x` | `793.00` vs `1116.99 ms` (`0.7099x`) | `27/34` | `27/0/7` | `25/2/7` |
| Diff 12 | `12` | **`1.0162x`** | `0.9497x` | `0.6960x` | `3651.69` vs `5599.18 ms` (`0.6522x`) | `7/12` | `7/0/5` | `7/0/5` |
| `image_ccit_4` (+1) | `1` | **`2.0696x`** | `1.1922x` | `0.7270x` | `35.660` vs `17.206 ms` (`2.0725x`) | `0/1` | `0/0/1` | `0/0/1` |

**macOS `arm64` (Apple M5 Max) vs Mac Rust `-O3`**:

| Slice | Count | Steady Geomean | `#185` Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`1.0610x`** | `1.0654x` | `0.8784x` | `678.98` vs `748.13 ms` (`0.9076x`) | `18/46` | `17/3/26` | `16/5/25` |
| Exact 34 | `34` | **`1.0278x`** | `1.0155x` | `0.8699x` | `68.04` vs `59.50 ms` (`1.1434x`) | `14/34` | — | — |
| Diff 12 | `12` | **`1.1611x`** | `1.2204x` | `0.9029x` | `610.95` vs `688.62 ms` (`0.8872x`) | `4/12` | — | — |
| `image_ccit_4` (+1) | `1` | **`0.9466x`** (`[0.8693, 1.0309]`) | `1.0415x` | `0.9162x` | `3.656` vs `3.872 ms` (`0.9443x`) | `1/1` | `1/0/0` (point) | `0/1/0` (95% CI spans 1, non-significant) |

### 6.2 `> 1.00x` Slowdown Tail Top 10 (Per Architecture)

**Linux `x86_64` Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) | `cold0` Ratio |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | `vector_paths` p0@1024 | `vector` | `0` | `12.184` | `2.040` | **`5.8765x`** (`[4.5890, 7.5253]`) | `0.5021x` |
| 2 | `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1` | `9.344` | `2.719` | **`3.4322x`** (`[3.2105, 3.6692]`) | `0.5270x` |
| 3 | `image_ccit_3` p0@1024 | `image-ccitt` | `1` | `26.328` | `12.307` | **`2.1443x`** (`[1.9036, 2.4153]`) | `0.6899x` |
| 4 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `29.166` | `17.354` | **`1.6808x`** (`[1.6561, 1.7059]`) | `1.6871x` |
| 5 | `vector_paths` p0@4096 | `vector` | `0` | `82.500` | `49.627` | **`1.6586x`** (`[1.3394, 2.0539]`) | `0.3215x` |
| 6 | `image_jbig2_crash` p0@1024 | `image-jbig2` | `1` | `40.977` | `25.028` | **`1.6369x`** (`[1.5976, 1.6772]`) | `0.7919x` |
| 7 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `124.947` | `79.380` | **`1.5752x`** (`[1.5092, 1.6442]`) | `1.3919x` |
| 8 | `image_jbig2_2` p0@1024 | `image-jbig2` | `1` | `71.654` | `47.682` | **`1.5009x`** (`[1.4020, 1.6067]`) | `0.9509x` |
| 9 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `63.041` | `43.020` | **`1.4658x`** (`[1.4267, 1.5059]`) | `1.2234x` |
| 10 | `font_type3_filled_glyphs` p0@1024 | `text-type3` | `0` | `72.816` | `51.358` | **`1.4180x`** (`[1.3893, 1.4473]`) | `1.3601x` |

**macOS `arm64` M5 Max Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) | `cold0` Ratio |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0` | `1.272` | `0.556` | **`2.3639x`** (`[2.1900, 2.5517]`) | `0.7680x` |
| 2 | `integration_coat_of_arms` p0@4096 | `vector` | `0` | `27.430` | `15.135` | **`1.8149x`** (`[1.6595, 1.9849]`) | `1.2554x` |
| 3 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `8.843` | `4.752` | **`1.8045x`** (`[1.6813, 1.9368]`) | `1.6954x` |
| 4 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `5.338` | `3.084` | **`1.7549x`** (`[1.6548, 1.8612]`) | `1.7240x` |
| 5 | `path_rendering_16` p0@256 | `vector` | `1` | `0.342` | `0.209` | **`1.7318x`** (`[1.5274, 1.9635]`) | `1.5110x` |
| 6 | `font_type1_10` p0@1024 | `text-type1` | `1` | `3.798` | `2.295` | **`1.7094x`** (`[1.4509, 2.0140]`) | `0.9978x` |
| 7 | `stream_jpx_1` p2@1024 | `image-jpx` | `1` | `4.154` | `2.651` | **`1.6526x`** (`[1.5768, 1.7320]`) | `1.4234x` |
| 8 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `27.495` | `16.658` | **`1.6430x`** (`[1.6047, 1.6823]`) | `1.6019x` |
| 9 | `pdfjs_alphatrans` p0@1024 | `transparency-softmask-icc` | `1` | `0.961` | `0.610` | **`1.5935x`** (`[1.5346, 1.6547]`) | `1.0141x` |
| 10 | `pdfjs_freeculture` p1@1024 | `long-document` | `1` | `2.620` | `1.639` | **`1.5855x`** (`[1.4551, 1.7276]`) | `1.2636x` |

<details>
<summary>Full 47-Cell Dual-Architecture Native `-O3` Comparison Table (Linux `x86_64` &amp; macOS `arm64`)</summary>

| Cell | Bucket | Same (L/M) | Linux F/R (ms) | Linux Steady (`95% CI`) | Mac F/R (ms) | Mac Steady (`95% CI`) |
|---|---|---:|---:|---|---:|---|
| `vector_paths` p0@256 | `vector` | `1/1` | `0.646/1.276` | `0.4989x` `[0.3723, 0.6685]` | `0.088/0.075` | `1.2432x` `[1.1336, 1.3633]` |
| `path_rendering_16` p0@256 | `vector` | `1/1` | `2.103/2.290` | `0.9231x` `[0.8012, 1.0635]` | `0.342/0.209` | `1.7318x` `[1.5274, 1.9635]` |
| `integration_coat_of_arms` p0@256 | `vector` | `1/1` | `29.166/17.354` | `1.6808x` `[1.6561, 1.7059]` | `5.338/3.084` | `1.7549x` `[1.6548, 1.8612]` |
| `page_rotation_90` p0@256 | `page-geometry` | `1/1` | `0.339/0.917` | `0.3723x` `[0.3105, 0.4464]` | `0.052/0.042` | `1.2456x` `[1.2114, 1.2808]` |
| `cropbox_rotate_2page` p1@256 | `page-geometry` | `1/1` | `0.071/0.313` | `0.2281x` `[0.2006, 0.2593]` | `0.016/0.019` | `0.8431x` `[0.7456, 0.9534]` |
| `vector_paths` p0@1024 | `vector` | `0/0` | `12.184/2.040` | `5.8765x` `[4.5890, 7.5253]` | `0.300/0.437` | `0.7241x` `[0.6635, 0.7903]` |
| `path_rendering_16` p0@1024 | `vector` | `1/1` | `16.437/23.892` | `0.6883x` `[0.6042, 0.7840]` | `0.604/0.615` | `0.9892x` `[0.9325, 1.0493]` |
| `integration_coat_of_arms` p0@1024 | `vector` | `0/0` | `63.041/43.020` | `1.4658x` `[1.4267, 1.5059]` | `8.843/4.752` | `1.8045x` `[1.6813, 1.9368]` |
| `page_rotation_90` p0@1024 | `page-geometry` | `0/0` | `8.992/18.765` | `0.4820x` `[0.4078, 0.5697]` | `0.226/0.299` | `0.7650x` `[0.7269, 0.8051]` |
| `cropbox_rotate_2page` p1@1024 | `page-geometry` | `1/1` | `5.347/10.848` | `0.4923x` `[0.4666, 0.5193]` | `0.087/0.110` | `0.7751x` `[0.7157, 0.8394]` |
| `vector_paths` p0@4096 | `vector` | `0/0` | `82.500/49.627` | `1.6586x` `[1.3394, 2.0539]` | `2.492/1.725` | `1.4170x` `[1.3453, 1.4926]` |
| `path_rendering_16` p0@4096 | `vector` | `1/1` | `178.400/374.210` | `0.4676x` `[0.3557, 0.6146]` | `5.177/4.066` | `1.3490x` `[1.1537, 1.5774]` |
| `integration_coat_of_arms` p0@4096 | `vector` | `0/0` | `308.989/431.751` | `0.7150x` `[0.6497, 0.7869]` | `27.430/15.135` | `1.8149x` `[1.6595, 1.9849]` |
| `page_rotation_90` p0@4096 | `page-geometry` | `1/1` | `50.192/105.376` | `0.4734x` `[0.4130, 0.5426]` | `0.638/0.929` | `0.6767x` `[0.5905, 0.7753]` |
| `cropbox_rotate_2page` p1@4096 | `page-geometry` | `1/1` | `11.713/22.119` | `0.5193x` `[0.3794, 0.7109]` | `0.135/0.309` | `0.4265x` `[0.3956, 0.4598]` |
| `text_standard14` p0@1024 | `text-type1` | `1/1` | `16.893/22.426` | `0.7528x` `[0.7306, 0.7757]` | `1.788/1.130` | `1.5197x` `[1.2935, 1.7854]` |
| `font_type1_10` p0@1024 | `text-type1` | `1/1` | `25.998/30.834` | `0.8433x` `[0.8224, 0.8648]` | `3.798/2.295` | `1.7094x` `[1.4509, 2.0140]` |
| `fonts_type1_latex` p0@1024 | `text-type1` | `1/1` | `32.166/28.631` | `1.1230x` `[1.0937, 1.1530]` | `5.155/5.183` | `1.0234x` `[0.9684, 1.0814]` |
| `font_truetype_7` p1@1024 | `text-truetype` | `1/1` | `22.087/29.157` | `0.7588x` `[0.7150, 0.8052]` | `2.905/2.255` | `1.2411x` `[1.1377, 1.3539]` |
| `font_type1_cff_5` p0@1024 | `text-cff` | `1/1` | `15.798/22.902` | `0.6907x` `[0.6608, 0.7220]` | `1.517/1.043` | `1.4717x` `[1.3759, 1.5741]` |
| `pdfjs_cid_cff` p0@1024 | `text-cff` | `1/1` | `8.998/17.708` | `0.5088x` `[0.4642, 0.5576]` | `0.312/0.422` | `0.7554x` `[0.6921, 0.8245]` |
| `font_type3_filled_glyphs` p0@1024 | `text-type3` | `0/0` | `72.816/51.358` | `1.4180x` `[1.3893, 1.4473]` | `8.001/6.734` | `1.1722x` `[1.0974, 1.2521]` |
| `pdfjs_simpletype3font` p0@1024 | `text-type3` | `1/1` | `8.017/17.165` | `0.4652x` `[0.4292, 0.5041]` | `0.121/0.334` | `0.3720x` `[0.3055, 0.4529]` |
| `font_vertical` p0@1024 | `cjk-vertical-rtl` | `0/0` | `16.565/20.715` | `0.7994x` `[0.7173, 0.8909]` | `1.526/1.003` | `1.5665x` `[1.4059, 1.7454]` |
| `font_cid_2` p0@1024 | `cjk-vertical-rtl` | `1/1` | `8.309/13.349` | `0.6215x` `[0.5565, 0.6941]` | `0.238/0.491` | `0.5153x` `[0.4520, 0.5874]` |
| `pdfjs_arabiccidtruetype` p0@1024 | `cjk-vertical-rtl` | `1/1` | `12.517/19.087` | `0.6590x` `[0.6137, 0.7077]` | `1.119/0.998` | `1.1287x` `[0.9498, 1.3412]` |
| `image_rgb8_jpg` p0@1024 | `image-dct` | `1/1` | `15.160/27.501` | `0.5516x` `[0.4862, 0.6257]` | `0.829/0.925` | `0.8813x` `[0.8210, 0.9460]` |
| `image_cmyk_icc_jpg` p0@1024 | `image-dct` | `0/0` | `22.999/63.854` | `0.3600x` `[0.3516, 0.3686]` | `2.200/7.168` | `0.2803x` `[0.2078, 0.3782]` |
| `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0/0` | `15.392/18.764` | `0.8179x` `[0.7536, 0.8878]` | `1.272/0.556` | `2.3639x` `[2.1900, 2.5517]` |
| `stream_jpx_5` p0@1024 | `image-jpx` | `0/0` | `124.947/79.380` | `1.5752x` `[1.5092, 1.6442]` | `27.495/16.658` | `1.6430x` `[1.6047, 1.6823]` |
| `stream_jpx_1` p2@1024 | `image-jpx` | `1/1` | `25.683/27.125` | `0.9474x` `[0.9090, 0.9874]` | `4.154/2.651` | `1.6526x` `[1.5768, 1.7320]` |
| `image_ccit_3` p0@1024 | `image-ccitt` | `1/1` | `26.328/12.307` | `2.1443x` `[1.9036, 2.4153]` | `2.819/2.688` | `1.0870x` `[0.9580, 1.2334]` |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1/1` | `9.344/2.719` | `3.4322x` `[3.2105, 3.6692]` | `0.446/0.473` | `0.9460x` `[0.8782, 1.0189]` |
| `image_jbig2_crash` p0@1024 | `image-jbig2` | `1/1` | `40.977/25.028` | `1.6369x` `[1.5976, 1.6772]` | `4.417/5.361` | `0.8307x` `[0.8006, 0.8619]` |
| `image_jbig2_2` p0@1024 | `image-jbig2` | `1/1` | `71.654/47.682` | `1.5009x` `[1.4020, 1.6067]` | `11.177/10.852` | `1.0322x` `[1.0181, 1.0465]` |
| `mask_luminosity` p0@1024 | `transparency-softmask-icc` | `1/1` | `5.977/32.173` | `0.1862x` `[0.1692, 0.2050]` | `0.941/1.834` | `0.5343x` `[0.5145, 0.5549]` |
| `resvg_masking_mask_with_image` p0@1024 | `transparency-softmask-icc` | `1/1` | `27.794/29.416` | `0.9489x` `[0.8933, 1.0079]` | `0.936/1.806` | `0.5151x` `[0.4906, 0.5409]` |
| `image_rgba8_icc` p0@1024 | `transparency-softmask-icc` | `1/1` | `21.776/27.637` | `0.7885x` `[0.7736, 0.8036]` | `1.286/1.004` | `1.3246x` `[1.2734, 1.3777]` |
| `pdfjs_alphatrans` p0@1024 | `transparency-softmask-icc` | `1/1` | `11.990/18.174` | `0.6612x` `[0.6270, 0.6972]` | `0.961/0.610` | `1.5935x` `[1.5346, 1.6547]` |
| `pattern_shading_type2_many` p0@1024 | `gradient-pattern` | `1/1` | `33.876/31.288` | `1.0832x` `[1.0565, 1.1105]` | `5.269/4.004` | `1.3009x` `[1.2128, 1.3953]` |
| `pattern_shading_type6_2` p0@1024 | `gradient-pattern` | `0/0` | `2791.268/4650.040` | `0.6017x` `[0.5452, 0.6640]` | `506.716/616.860` | `0.8357x` `[0.7713, 0.9055]` |
| `pattern_tiling_nested` p0@1024 | `gradient-pattern` | `1/1` | `25.347/29.270` | `0.8665x` `[0.8380, 0.8959]` | `2.027/1.379` | `1.4865x` `[1.3688, 1.6143]` |
| `pdfjs_freeculture` p1@1024 | `long-document` | `1/1` | `20.075/26.633` | `0.7542x` `[0.7349, 0.7740]` | `2.620/1.639` | `1.5855x` `[1.4551, 1.7276]` |
| `corpus_0004641` p43@1024 | `long-document` | `0/0` | `132.002/169.867` | `0.7783x` `[0.7188, 0.8427]` | `24.444/17.296` | `1.3975x` `[1.3477, 1.4492]` |
| `encrypted_aes_256` p0@1024 | `encrypted` | `1/1` | `8.529/16.200` | `0.5264x` `[0.5165, 0.5365]` | `0.325/0.402` | `0.8277x` `[0.7843, 0.8734]` |
| `xref_invalid_offsets` p0@1024 | `broken-repair` | `1/1` | `3.292/3.982` | `0.8267x` `[0.7898, 0.8653]` | `0.402/0.271` | `1.4263x` `[1.2455, 1.6333]` |
| `image_ccit_4` p0@1024 | `ccit4` | `1/1` | `35.660/17.206` | `2.0696x` `[1.9281, 2.2214]` | `3.656/3.872` | `0.9466x` `[0.8693, 1.0309]` |

</details>

## 7. Fresh Apple M5 Max `arm64` 9-Cell `folio_prof` Profile (`cpu,alloc` + `rc`)

- **Sampling totals**: `4,608` CPU self samples across `9` cells (`221..797` per cell), `user = 3,177 (68.95%, incl. CLI sha_block)` / `external = 1,209 (26.24%)` / `runtime_std = 149 (3.23%)` / `runtime_rc = 59 (1.28%)` / `runtime_mem = 14 (0.30%)` (within top-200 functions per cell).

### 7.1 User-Only (ex-`sha_block`) Top 15 (9-Cell Unweighted Mean)

> `Cells` counts appearance in `cpu_alloc.top_functions` (`Tiles::sort_tiles`: `6/9` in `top_functions`, `4/9` with `self_cpu_samples > 0`; `ContentParser::next_op`: `4/9` in `top_functions`, `3/9` with `self_cpu_samples > 0`).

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

### 7.2 All-Category Top 15 (`% of Ex-sha_block Cell CPU Samples`, 9-Cell Unweighted Mean)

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

All `14` raw artifacts (`397,132 B` total) are archived in [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus/commit/68ad78640dd855b8fedca85695bae50f76f0dd89) under `sha256/<sha256>` and indexed in `bench-artifacts.tsv`, keeping `packages/folio` in-repo fixtures at `+0 B`.

| Artifact Name | SHA-256 | Size (B) |
|---|---|---:|
| `w4-5b57c979-custom-mem.tsv.gz` | `6114d8fd587dbefb0748f91af97fdb67d8be9505d171ba24271804afe5a2c0bc` | `4,145` |
| `w4-5b57c979-custom-review.tsv.gz` | `e5aca06afb23ba75d69541ab61955639c84f8436c45e4ed7333efa1715295772` | `43,086` |
| `w4-5b57c979-custom-steady.tsv.gz` | `1e36b7f857d2323cd6bb77396dbc60ca47c91328504c42af0bf534f0ee037364` | `16,520` |
| `w4-5b57c979-linux-ccit4.tsv.gz` | `597fa419edd59457a9babd8c797e10870bc4aa61e438d157aab24e63ea9c00c4` | `1,506` |
| `w4-5b57c979-linux-native46.tsv` | `2809b9dabd67f2b4e3088c8c444ad1adaf9809881a2b4e635830b098e4d69b9b` | `3,887` |
| `w4-5b57c979-linux-samples.tsv.gz` | `4e3d6f4f65edcbc2e8da9fc40811ace5311b2954b7fd08af45c9058b56c014eb` | `60,681` |
| `w4-5b57c979-mac-ccit4.tsv.gz` | `a907bddeec01dfeb893d27d232f59f9c30be12495914c141744eadf16f502674` | `1,390` |
| `w4-5b57c979-mac-native46.tsv` | `e2b43e0c08b6556f8d3aafb960437fa433532967f8494bca6f1322fc1e131588` | `3,815` |
| `w4-5b57c979-mac-prof-9cells.json.gz` | `45a79eb3d023500acf7605a4b541f5069d83cfe096eda2f7857dd0739eb031f8` | `103,422` |
| `w4-5b57c979-mac-samples.tsv.gz` | `8a50acfafc63b1409ae5d00051577aa1f372162caac6055ac81b7918919e12ec` | `55,822` |
| `w4-5b57c979-startup-default.tsv.gz` | `583b767e3da91cc8916161405e64cf0c8272deb428bb99d2b42341abfa490f5c` | `8,704` |
| `w4-5b57c979-startup-steady.tsv.gz` | `a28f75e85aa1600f608e3f2443bb6e5bf4af28e7dc85a7b327bfb1e2e3281518` | `8,636` |
| `w4-5b57c979-w1-wasm-default.tsv.gz` | `9f4e2d87ec49f03f1b0555e5903f2335dbc4180eb9682970b3a6f85a83d26398` | `43,132` |
| `w4-5b57c979-w1-wasm-steady.tsv.gz` | `4f5c9928c031069c2a2d64ed23bb1e8fb84cf4aaa62446e7c8aed8bad0564a06` | `42,386` |
