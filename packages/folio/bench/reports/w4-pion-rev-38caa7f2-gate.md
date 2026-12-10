# Folio W4 Track AY Gate Report (`main@e855b8ae`, `pion@38caa7f2`)

> **Target**: `AFK-surf/pion-packages` `origin/main` @ `e855b8aee9a71dea90c4ca82b34a5d6835c40b15`  
> **Pinned Toolchain**: `PION_REV = 38caa7f2d9f37575ba2c9fc0bd6abe768ee045cd` (`pionc 0.1.0 (38caa7f2d9f3, abi pionc-v0.41, self-hosted)`; bumped from `a20749c6` in PR `#182` `89704ae0` on `main`, confirmed as the Track AY target)  
> **Orthogonal Optimization PRs Included Since `#159` (`cd90f684`)**: `#167` (`92b440e0`), `#168` (`a8dfa5ee`), `#169` (`05ab1c53`), `#175` (`0f06d858`), `#177` (`27047a94`), `#178` (`6f9f3faf`), `#179` (`e855b8ae`)  
> **Locked Baseline**: `hayro` `3f3825c3e50bb41ed6ec6c3f4b6007978bd13def` (`201` manifest + `319` Custom × `2` sizes = `638` cases), Rust oracle `2a1daba9` (`folio-rust-oracle-o3` compiled natively per architecture & `ci-pdf-worker.wasm` `3,101,793 B`), Binaryen `version_125`, Node `v24.22.0` / `v24.22.1`

## Executive Summary

| Gate / Benchmark | Scope | Result | vs `#159` (`pion@cd90f684`) / Locked Rust (`2a1daba9`) |
|---|---|---|---|
| Repo / Python checks & unittests | Linux `x86_64` | **PASS** | `check_native_sources`, `check_path_deps` (+ self-test), `gen_catalog`, `check_fixture_budget`, `gen_psl_index`, `gen_base_tables`, `gen_tables`, `check_folio_deps`, `test_folio_checks` (`27`, `1 skipped`), unittest `88 + 15 + 20 + 31 = 154` OK |
| `pionc fmt` / `check` / `extract-lean` | Linux `x86_64` + macOS `arm64` | **PASS** | `fmt --check` PASS; `check` `ok=true, diags=0`; `extract-lean` `58` pkgs PASS |
| Native unit tests (`pionc test --only-pkg`) | Linux `x86_64` + macOS `arm64` | **`8,599 / 8,599`** | Both architectures `154` packages, `0` failed, `0` deps skipped |
| True No-Slab ASan + LSan (`PION_USE_SLAB=0`) | Linux `x86_64` (9 Folio/image pkgs) | **`865 / 865`** | `sparse_strip 173`, `folio_interpret 36`, `folio_render 243`, `folio 9`, `flate 31`, `folio_syntax 72`, `ccitt 74`, `jbig2 211`, `jpeg2000 16` (`0` leaks/errors) |
| `thread_smoke` / `wasm_smoke` / `ct_ssa` / `red` | Linux `x86_64` + macOS `arm64` | **PASS** | `thread_smoke 17/17` (Linux & Mac); `wasm_smoke 153/153`; `ct_ssa_check.py` PASS; `check_folio_red.sh` PASS |
| `pionc test --target wasm32 --only-pkg` | Linux `x86_64` | `8,597 / 8,598` | `154` pkgs: 9 Folio/image pkgs `865/865` PASS; pre-existing single fail in `texmath: security: deep nesting depth guard` (`deps_skipped=0`) |
| Native SIMD & `0-FMA` audit | `x86_64` + `arm64` + `wasm32` | **PASS (`0-FMA`)** | Linux `folio-cli` (`3,421,256 B`): `11` SIMD syms (`7/7` req), `235` AVX2 `%ymm`, `0` FMA; Mac `folio-cli` (`3.0M`): `8` SIMD syms (`7/7` req), `822` NEON, `0` FMA; Wasm `0` `qfma/qfms` |
| `pdf-worker.wasm` (Binaryen `125 -Oz`, ABI v1) | `wasm32` (Linux & Mac bit-identical) | **`2,079,490 B`** (`67.04%` of Rust raw) | Raw SHA `68e31589...` identical Linux/Mac; `-Oz` SHA `ae8ce359...`; GNU `gzip -9nc` `1,052,778 B` (`70.69%` of Rust `1,489,246 B` gzip-9), CLI `brotli -q 11` `913,107 B` (`73.41%` of Rust), Node `brotli-11` `912,901 B`; `0` imports |
| Manifest `201/201` Parity | vs `goldens/wasm32-simd128.tsv` (3 targets) | **`201 / 201` 0-diff** | Folio Linux Native / Mac Native / Wasm32 all byte-exact vs `wasm32-simd128.tsv` (`198` `ok` + `3` `Decryption`; pre-existing `57/201` Rust Native vs Wasm diff unchanged) |
| Custom `638/638` Parity | Linux Native / Mac Native / Wasm32 | **0 Folio diffs (`0/638`)** | Wasm `616/616` match vs Rust `ci-pdf-worker.wasm`; Linux Native `502` Exact / `114` Diff vs Linux Rust; Mac Native `501` Exact / `115` Diff vs Mac Rust (`18/638` Rust cross-arch diffs); `10` partial + `12` encrypted |
| `313` Custom Wasm32 Linear Memory | `wasm32` | **`313 / 313 <= Rust` @1024p0** | `@256px`: `14,177p` (`886.1 MiB`, `309/313 <= Rust`); `@1024px p0`: **`31,080p` (`1,942.5 MiB`, `313/313 <= Rust`, `fireworks` `277 -> 253p <= 261p`)**; `@1024px --all`: `31,733p` (`1,983.3 MiB`, `312/313`) |
| Startup Breakdown (`vector_paths p0@256`) | Single-vCPU Wasm (`taskset -c 1`, `n=20`) | **`0.7211x` / `0.5749x` steady** | `default` (`compile 0.6392x`, `open 2.2995x`, `cold0 0.4599x`, `steady 0.7211x`); `--no-liftoff` (`compile 0.6382x`, `cold0 0.8400x`, `steady 0.5749x`) |
| W1 `18`-Cell Wasm32 | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.3441x` (`18/18` wins)** | `default` per-round med geo **`0.4126x`** (`18/18 <1.0`, `17/18 UB95<1.0`), `ALL all` sum `0.6305x`; `--no-liftoff` per-round med geo **`0.3441x`** (**`18/18` `1s UB95 < 1.0` & `2s CI < 1.0`**), `ALL all` sum `0.5281x` |
| `308 ok` Custom `--no-liftoff` steady `@256px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.7596x`** mean (`0.7872x` med) | Folio faster `212/308`, W/T/L(5%) `197/30/81`; steady sum `2190.4` vs `2215.0 ms` (`0.9889x`), cold sum `215461.5` vs `192726.3 ms` |
| `308 ok` Custom `--no-liftoff` steady `@1024px` | Single-vCPU Wasm (`taskset -c 1`, `repeat=8`) | **`0.5486x`** mean (`0.5492x` med) | Folio faster `266/308`, W/T/L(5%) `249/20/39`; steady sum `13557.7` vs `16080.1 ms` (`0.8431x`), cold sum `231736.3` vs `214507.9 ms` |
| Native `-O3` 46 + `image_ccit_4` (Linux `x86_64`) | vs Linux Rust `-O3` (`warmup=1, 5r×5rep`) | **`0.8386x`** (`27/46` <=1.0) | `#159` `0.9399x -> 0.8386x`; Exact 34: `0.8025x` (`21/34`); `image_ccit_4` `1.6894x -> 1.1922x`; `pattern_shading_type2_many` `2.0076x -> 0.9606x` |
| Native `-O3` 46 + `image_ccit_4` (macOS `arm64`) | vs Mac Rust `-O3` (`warmup=1, 5r×5rep`) | **`1.0654x`** (`18/46` <=1.0) | `#159` `1.1759x -> 1.0654x`; Exact 34: **`1.0155x`** (near parity); `image_ccit_4` `1.5957x -> 1.0415x`; `image_jbig2_crash` `0.8288x` (beats Rust) |
| Fresh Apple M5 Max 9-cell `folio_prof` | `--profile=cpu,alloc` + `rc` (`4750` samples) | **`strip_render` `#11` (`2.19%`)** | `user 59.7%`, `external 27.4%`; `ContentParser::read_instruction` replaced by bitmask-classified `ContentParser::next_op` (`2.79%`, `#8`); Top 15 refreshed cleanly |

## 1. Toolchain, Repository Checks & Unit/Sanitizer Gates

- **`PION_REV` Note**: `origin/main@e855b8ae` pins `38caa7f2d9f37575ba2c9fc0bd6abe768ee045cd` via `.github/workflows/ci.yml` (bumped from `a20749c6` in PR `#182` `89704ae0` alongside bundled `std` staging). All Linux and macOS artifacts were bootstrapped and compiled cleanly from `38caa7f2d9f3` (`pionc 0.1.0 (38caa7f2d9f3, abi pionc-v0.41, self-hosted)`).
- **No-Slab ASan + LSan (`PION_USE_SLAB=0`)**: Built `libpionrt_asan.a` with `-std=c11 -O1 -ffp-contract=off -g -DPION_USE_SLAB=0 -fsanitize=address,leak -fno-omit-frame-pointer` (5 `pion_slab_raw_*` wrappers, `0` slab allocator symbols in `nm`) and linked via a `cc -fsanitize=address,leak` `PATH` wrapper + `PION_LDFLAGS=-fsanitize=address,leak`. All `9` Folio and image codec packages passed **`865 / 865`** tests with `0` leaks or memory errors (`sparse_strip 173`, `folio_interpret 36`, `folio_render 243`, `folio 9`, `flate 31`, `folio_syntax 72`, `ccitt 74`, `jbig2 211`, `jpeg2000 16`).
- **`wasm32` Test Suite**: `pionc test --target wasm32 --only-pkg --jobs 4` executed `154` packages (`8,598` total tests): **`8,597 / 8,598` PASS**, `deps_skipped=0`, with the sole pre-existing failure `texmath: security: deep nesting depth guard`. All `9` Folio/image packages passed **`865 / 865`** under `wasm32`.

## 2. `pdf-worker.wasm` (Binaryen `125 -Oz`), Section Breakdown & Cross-Host Reproducibility

| Metric | `pdf-worker.wasm` (`38caa7f2`) | `#159` (`cd90f684`) | Locked Rust `ci-pdf-worker.wasm` (`2a1daba9`) | Folio / Rust Ratio |
|---|---:|---:|---:|---:|
| Raw `.wasm` (`PION_NO_WASM_OPT=1`) | SHA-256 `68e31589...` (Linux & Mac bit-identical) | — | — | `test_abi.mjs` PASS (raw) |
| Binaryen `125 -Oz` (`pdf-worker.wasm`) | **`2,079,490` B** (`1.98 MiB`) | `2,080,320` B | `3,101,793` B (`2.96 MiB`) | **`0.6704x`** (`-1,022,303 B`, `-830 B` vs `#159`) |
| Final SHA-256 (`-Oz`) | `ae8ce35921b6ea8135adb808aa757af7aa265c198521ee29d7c91ce3e654fcc1` | — | `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` | `test_abi.mjs` PASS (`-Oz`) |
| GNU `gzip -9nc` | `1,052,778` B | `1,049,592` B | `1,489,246` B | **`0.7069x`** (`-436,468 B`, `+3,186 B` vs `#159`) |
| Node `zlib` `gzip-9` (host zlib) | `1,050,463` B | `1,048,737` B | `1,488,844` B | **`0.7056x`** (`-438,381 B`) |
| CLI `brotli -q 11` | **`913,107` B** | `909,865` B | `1,243,890` B | **`0.7341x`** (`-330,783 B`, `+3,242 B` vs `#159`) |
| Node `zlib` `brotli-11` | `912,901` B | — | `1,243,890` B | **`0.7339x`** (`-330,989 B`) |
| Wasm `Code` section (id=10) | `1,012,997` B (`1,496` fns) | `1,014,130` B (`1,485` fns) | `1,916,695` B (`4,084` fns) | **`0.5285x`** code size (`-1,133 B`, `+11` fns vs `#159`) |
| Wasm `Data` section (id=11) | `1,061,860` B (`94` segs) | `1,061,590` B (`92` segs) | `1,178,033` B (`1,451` segs) | **`0.9014x`** (`+270 B`, `+2` segs vs `#159`) |
| Imports / Exports / FMA (`qfma|qfms`) | **`0` / `11` / `0` FMA** | `0` / `11` / `0` | `0` / `7` / `0` FMA | Standalone host-free ABI v1 |

> **Cross-host reproducibility check**: `PION_NO_WASM_OPT=1 pionc build --release --target wasm32 --wasm-plugin -o pdf-worker.raw.wasm packages/folio/worker` produced exact SHA-256 `68e31589a2fadf9a967e6ffac407e96b88bf66b59e56297e4855e1825b9732e8` independently on both Linux `x86_64` and macOS `arm64`.

## 3. Cross-Target Parity (`201` Manifest + `638` Custom)

| Suite | Linux Native `-O3` (`201`: vs Wasm golden; `638`: vs Linux Rust `-O3`) | macOS `arm64` Native `-O3` (`201`: vs Wasm golden; `638`: vs Mac Rust `-O3`) | `wasm32` (`pdf-worker.wasm` vs Wasm golden / `ci-pdf-worker.wasm`) | Folio Cross-Arch Diff |
|---|---|---|---|---|
| Manifest `201` (vs `goldens/wasm32-simd128.tsv`) | **`201/201` exact (`0` diffs vs Wasm golden)** | **`201/201` exact (`0` diffs vs Wasm golden)** | **`201/201` exact (`0` diffs vs Wasm golden)** | **`0 / 201`** (`198 ok + 3 Decryption`; pre-existing `57/201` Rust Native vs Wasm golden diffs unchanged) |
| Custom `638` (`ok=616`) | `502` Exact / `114` Diff | `501` Exact / `115` Diff | **`616 / 616` match (`0` diffs)** | **`0 / 638`** Folio Linux Native vs Mac Native (`0` regressions vs `#159`) |
| Custom `partial:unsupported` (`10`) | `10` best-effort RGBA (`5 × 2`) | `10` best-effort RGBA (identical to Linux) | `10` `error:other` (ABI v1 parity with `#159`) | Native Linux/Mac agree `10/10` |
| Custom `expected_error` (`12`) | `12 / 12` `Decryption` | `12 / 12` `Decryption` | `12 / 12` `Decryption` | `0 / 12` |

- **Rust `-O3` Cross-Arch Divergence (`18 / 638`)**: Native `folio-rust-oracle-o3` produces different RGBA hashes between Linux `x86_64` and macOS `arm64` on **9 PDFs × 2 sizes (`18` cases)**: `color_space_lab.pdf`, `image_cmyk_icc_jpg.pdf`, `image_cmyk_jpg.pdf`, `image_lab.pdf`, `image_lab_2.pdf`, `pattern_shading_type1_6.pdf`, `pattern_shading_type1_transform.pdf`, `stream_jpx_6.pdf`, and `tile_clamp_bug.pdf`. On `stream_jpx_6.pdf p0@256`, Folio (`50a5962dede2`) matches Linux Rust `-O3` (`50a5962dede2`) while Mac Rust `-O3` differs (`3932b979d906`), explaining Linux `502` Exact vs Mac `501` Exact while Folio itself is **`0 / 638`** across both architectures and **`0 / 638`** changed relative to `#159`.

## 4. `313` Custom `wasm32` Linear Memory (`64 KiB` Pages)

| Scope | Folio <= Rust | Total Folio Memory | Total Rust (`2a1daba9`) | Median (MiB) | Geomean Ratio | vs `#159` (`cd90f684`) |
|---|---|---|---|---|---|---|
| `@256px p0` (`313` valid, `308 ok`) | `309 / 313` (`304 / 308 ok`) | `14,177p` (`886.1 MiB`) | `18,527p` (`1,157.9 MiB`) | `2.25` vs `2.94 MiB` | **`0.7750x`** (`ok 0.7742x`) | `14,222p -> 14,177p` (`-45p`) |
| **`@1024px p0` (`313` valid, `308 ok`)** | **`313 / 313` (`100%`, `308 / 308`)** | **`31,080p` (`1,942.5 MiB`)** | `55,915p` (`3,494.7 MiB`) | **`5.88` vs `10.12 MiB`** | **`0.6087x`** (`ok 0.6080x`) | `31,171p -> 31,080p` (`-91p`; `312/313 -> 313/313`) |
| `@1024px --all-pages` (`313` valid) | `312 / 313` | `31,733p` (`1,983.3 MiB`) | `56,751p` (`3,546.9 MiB`) | — | — | `31,779p -> 31,733p` (`-46p`) |

- **`@1024px p0` milestone (`313 / 313 <= Rust`)**: Eliminated the sole remaining `#159` `@1024px p0` overage (`fireworks.pdf`: `277p -> 253p` vs Rust `261p`).
- **Tracked Flate / CCITT memory highlights**:
  - `filter_flate_1bit.pdf`: `@256px` `64p -> 61p` vs Rust `206p` (`0.2961x`); `@1024px p0` `159p` vs `205p` (`--all-pages` `159p` vs `205p`).
  - `stream_flate_bpc_1.pdf`: `@256px` `47p` vs `74p`; `@1024px p0` `146p` vs `196p`; `@1024px --all-pages` `200p` vs `196p` (sole remaining `--all-pages` overage, `+4` pages = `+256 KiB`).
  - `flate_predictor_bpc_1.pdf`: `@256px` `1,084p` vs `1,142p`; `@1024px p0` `1,084p` vs `1,142p`.
  - `pattern_shading_type6_2.pdf @1024px`: `235p` vs `6,591p` (`0.0357x`); `pattern_shading_type4_2.pdf @1024px`: `120p` vs `845p` (`0.1420x`).
- **Remaining `@256px p0` > Rust (`4 / 313`)**: `fonts_type1_latex.pdf` (`90 vs 86p`), `issue_missing_jpeg_image.pdf` (`74 vs 63p`), `pdftc_900k_0974_page_1.pdf` (`59 vs 58p`), `stream_jpx_3.pdf` (`107 vs 97p`).

## 5. `wasm32` Timing: Startup Breakdown, W1 `18`-Cell & `308 ok` `--no-liftoff` Steady

### 5.1 Startup Breakdown (`vector_paths p0@256`, `n = 20`, `2w+20r`, `repeat=8`, `taskset -c 1`)

| Metric | `default` Folio p50 (ms) | `default` Rust p50 (ms) | `default` Ratio (`2s CI`, `1s UB95`) | `--no-liftoff` Folio p50 (ms) | `--no-liftoff` Rust p50 (ms) | `--no-liftoff` Ratio (`2s CI`, `1s UB95`) |
|---|---:|---:|---|---:|---:|---|
| Wasm `compile` | `12.980` | `20.068` | **`0.6392x`** (`[0.5994, 0.6816]`, `UB95 0.6740x`) | `11.965` | `19.239` | **`0.6382x`** (`[0.6025, 0.6759]`, `UB95 0.6692x`) |
| Wasm `instantiate` | `3.494` | `3.682` | **`0.9875x`** (`[0.8184, 1.1916]`, `UB95 1.1533x`) | `5.053` | `4.414` | **`1.0667x`** (`[0.9072, 1.2543]`, `UB95 1.2194x`) |
| `copy_in` | `2.197` | `0.375` | **`5.7063x`** (`[5.1332, 6.3433]`, `UB95 6.2276x`) | `50.224` | `7.822` | **`6.1998x`** (`[5.7929, 6.6352]`, `UB95 6.5574x`) |
| `open` | `7.405` | `3.208` | **`2.2995x`** (`[2.0669, 2.5584]`, `UB95 2.5114x`) | `165.818` | `70.789` | **`2.3307x`** (`[2.2478, 2.4166]`, `UB95 2.4015x`) |
| Render `cold0` (`iter=0`) | `23.487` | `48.010` | **`0.4599x`** (`[0.3837, 0.5513]`, `UB95 0.5342x`) | `329.203` | `398.003` | **`0.8400x`** (`[0.8189, 0.8616]`, `UB95 0.8578x`) |
| Render `steady` sum (`iter=2..7`) | `19.780` | `25.484` | **`0.7211x`** (`[0.6062, 0.8579]`, `UB95 0.8324x`) | `1.814` | `3.112` | **`0.5749x`** (`[0.5529, 0.5977]`, `UB95 0.5936x`) |
| `copy` out | `0.176` | `0.307` | **`1.8552x`** (`[0.4638, 7.4202]`, `UB95 5.8311x`) | `0.114` | `0.122` | **`0.8875x`** (`[0.7709, 1.0217]`, `UB95 0.9970x`) |
| Process `cpu` (user+sys) | `207.123` | `244.149` | **`0.8339x`** (`[0.7770, 0.8950]`, `UB95 0.8841x`) | `663.266` | `602.470` | **`1.1104x`** (`[1.0875, 1.1337]`, `UB95 1.1296x`) |

- **Startup Wasm linear memory high-water mark**: `2.2 MiB` vs Rust `3.2 MiB` (`36p` vs `52p`); `load1` `default` `0.00..0.15` (med `0.08`), `--no-liftoff` `0.15..0.59` (med `0.34`).

### 5.2 W1 `18`-Cell `wasm32` (`default` & `--no-liftoff`)

#### W1 `default` (V8 Liftoff -> TurboFan) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 0.62..1.05`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | 1-sided `UB95` |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `196.277` | `299.212` | **`0.6651x`** | `[0.6214, 0.7119]` | `0.7008x` |
| Wasm `instantiate` | `48.263` | `52.290` | **`0.9126x`** | `[0.8772, 0.9495]` | `0.9408x` |
| `copy_in` | `34.581` | `8.928` | **`3.7633x`** | `[3.2828, 4.3142]` | `4.1795x` |
| `open` | `109.426` | `48.182` | **`2.2729x`** | `[2.0922, 2.4692]` | `2.4221x` |
| Render `cold0` (`iter=0`) | `1849.813` | `2672.203` | **`0.6575x`** | `[0.6060, 0.7134]` | `0.7000x` |
| Render `steady` sum (`iter=2..7`) | `1173.347` | `1857.195` | **`0.6305x`** | `[0.6222, 0.6389]` | `0.6369x` |
| `copy` frames out | `3702.071` | `3934.932` | **`0.9444x`** | `[0.7809, 1.1423]` | `1.0929x` |
| Process `cpu` (user+sys) | `9355.022` | `10955.006` | **`0.8178x`** | `[0.7782, 0.8595]` | `0.8496x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.4126x`** (sum `186.820` vs `294.122 ms`, `<1.0x`: `18/18`, `1s UB95 < 1.0`: `17/18`, `2s CI < 1.0`: `17/18`); per-round `mean` steady geomean = **`0.4728x`** (sum `195.874` vs `309.476 ms`, `<1.0x`: `18/18`, `1s UB95 < 1.0`: `17/18`, `2s CI < 1.0`: `17/18`); `cold0` geomean = **`0.5519x`** (sum `1782.198` vs `2660.664 ms`).

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | Med `1s UB95` | Mean ratio | Mean `1s UB95` | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `0.342` | `2.056` | `0.1871x` | `[0.0798, 0.4387]` | `0.3600x` | `0.3368x` | `0.5745x` | `0.5344x` |
| `cropbox_rotate_2page` p0 | `1024` | `1.441` | `3.498` | `0.3473x` | `[0.1448, 0.8329]` | `0.6798x` | `0.3806x` | `0.5651x` | `0.4516x` |
| `cropbox_rotate_2page` p0 | `4096` | `1.002` | `4.667` | `0.2177x` | `[0.1978, 0.2395]` | `0.2343x` | `0.3417x` | `0.3804x` | `0.4109x` |
| `cropbox_rotate_2page` p1 | `256` | `0.095` | `0.215` | `0.4429x` | `[0.3888, 0.5046]` | `0.4895x` | `0.4243x` | `1.5576x` | `0.3222x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.310` | `1.284` | `0.2430x` | `[0.2021, 0.2922]` | `0.2800x` | `0.3989x` | `0.6129x` | `0.6491x` |
| `cropbox_rotate_2page` p1 | `4096` | `0.546` | `3.093` | `0.2021x` | `[0.1101, 0.3709]` | `0.3221x` | `0.2178x` | `0.3176x` | `0.6558x` |
| `integration_coat_of_arms` p0 | `256` | `17.884` | `18.715` | `0.9531x` | `[0.9296, 0.9771]` | `0.9715x` | `0.8647x` | `0.9008x` | `0.9355x` |
| `integration_coat_of_arms` p0 | `1024` | `27.797` | `28.963` | `0.9652x` | `[0.9571, 0.9734]` | `0.9715x` | `0.9488x` | `0.9581x` | `0.9269x` |
| `integration_coat_of_arms` p0 | `4096` | `83.165` | `109.482` | `0.7432x` | `[0.7093, 0.7787]` | `0.7703x` | `0.7625x` | `0.7894x` | `0.7396x` |
| `page_rotation_90` p0 | `256` | `0.433` | `2.810` | `0.1965x` | `[0.0758, 0.5095]` | `0.4084x` | `0.3123x` | `0.4827x` | `0.3581x` |
| `page_rotation_90` p0 | `1024` | `2.797` | `7.448` | `0.4126x` | `[0.2454, 0.6938]` | `0.6150x` | `0.3844x` | `0.4703x` | `0.4611x` |
| `page_rotation_90` p0 | `4096` | `5.841` | `13.529` | `0.4386x` | `[0.3912, 0.4918]` | `0.4789x` | `0.4053x` | `0.4226x` | `0.3883x` |
| `path_rendering_16` p0 | `256` | `7.688` | `8.168` | `0.9705x` | `[0.8304, 1.1343]` | `1.0940x` | `0.8339x` | `0.9389x` | `0.8339x` |
| `path_rendering_16` p0 | `1024` | `5.485` | `6.484` | `0.8571x` | `[0.8271, 0.8881]` | `0.8808x` | `0.7934x` | `0.8913x` | `0.7585x` |
| `path_rendering_16` p0 | `4096` | `19.885` | `48.428` | `0.4020x` | `[0.3835, 0.4214]` | `0.4168x` | `0.4028x` | `0.4146x` | `0.6418x` |
| `vector_paths` p0 | `256` | `1.428` | `4.184` | `0.2863x` | `[0.1269, 0.6462]` | `0.5349x` | `0.5971x` | `0.7327x` | `0.4660x` |
| `vector_paths` p0 | `1024` | `3.364` | `5.596` | `0.5703x` | `[0.4705, 0.6913]` | `0.6611x` | `0.5601x` | `0.6517x` | `0.4172x` |
| `vector_paths` p0 | `4096` | `7.319` | `25.501` | `0.2946x` | `[0.2702, 0.3211]` | `0.3148x` | `0.3184x` | `0.3380x` | `0.5114x` |

#### W1 `--no-liftoff` (Pure TurboFan steady state) (`n = 5`, `iter=2..7`, `repeat=8`, `taskset -c 1`, `load1 = 1.08..1.37`)

1. **Bucket-Sum Phase Totals (`ALL all`, 5 rounds `p50` ms, per-round paired `ratio A/B`)**:

| Phase | `pdf-worker.wasm` p50 (ms) | Rust `2a1daba9` p50 (ms) | Ratio `A/B` | 2-sided 95% CI | 1-sided `UB95` |
|---|---:|---:|---:|---:|---:|
| Wasm `compile` | `170.988` | `271.127` | **`0.6149x`** | `[0.5717, 0.6613]` | `0.6502x` |
| Wasm `instantiate` | `66.398` | `64.815` | **`0.9838x`** | `[0.9230, 1.0486]` | `1.0332x` |
| `copy_in` | `716.338` | `115.676` | **`6.1903x`** | `[5.9832, 6.4045]` | `6.3541x` |
| `open` | `2309.866` | `1070.962` | **`2.1597x`** | `[2.0998, 2.2214]` | `2.2069x` |
| Render `cold0` (`iter=0`) | `5918.506` | `7338.172` | **`0.7909x`** | `[0.7639, 0.8189]` | `0.8124x` |
| Render `steady` sum (`iter=2..7`) | `983.174` | `1845.010` | **`0.5281x`** | `[0.5223, 0.5339]` | `0.5325x` |
| `copy` frames out | `2748.056` | `2634.041` | **`0.9992x`** | `[0.9498, 1.0512]` | `1.0389x` |
| Process `cpu` (user+sys) | `14637.289` | `15252.935` | **`0.9424x`** | `[0.9294, 0.9556]` | `0.9525x` |

2. **Per-Cell `18`-Cell Breakdown**: per-round `median` steady geomean = **`0.3441x`** (sum `158.857` vs `303.854 ms`, `<1.0x`: `18/18`, `1s UB95 < 1.0`: `18/18`, `2s CI < 1.0`: `18/18`); per-round `mean` steady geomean = **`0.3410x`** (sum `163.164` vs `308.476 ms`, `<1.0x`: `18/18`, `1s UB95 < 1.0`: `18/18`, `2s CI < 1.0`: `18/18`); `cold0` geomean = **`0.8456x`** (sum `5907.881` vs `7328.419 ms`).

| PDF | `px` | Folio med (ms) | Rust med (ms) | Med ratio | Med 2s CI | Med `1s UB95` | Mean ratio | Mean `1s UB95` | `cold0` ratio |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `cropbox_rotate_2page` p0 | `256` | `0.157` | `0.244` | `0.6433x` | `[0.6125, 0.6755]` | `0.6679x` | `0.6508x` | `0.6900x` | `0.9442x` |
| `cropbox_rotate_2page` p0 | `1024` | `0.416` | `1.913` | `0.2184x` | `[0.2116, 0.2254]` | `0.2238x` | `0.2192x` | `0.2234x` | `0.9020x` |
| `cropbox_rotate_2page` p0 | `4096` | `0.723` | `4.362` | `0.1670x` | `[0.1644, 0.1697]` | `0.1690x` | `0.1547x` | `0.1608x` | `0.9402x` |
| `cropbox_rotate_2page` p1 | `256` | `0.044` | `0.123` | `0.3544x` | `[0.3417, 0.3677]` | `0.3646x` | `0.3555x` | `0.3605x` | `1.2139x` |
| `cropbox_rotate_2page` p1 | `1024` | `0.196` | `1.546` | `0.1277x` | `[0.1237, 0.1317]` | `0.1308x` | `0.1255x` | `0.1272x` | `1.1258x` |
| `cropbox_rotate_2page` p1 | `4096` | `0.297` | `2.894` | `0.1037x` | `[0.1017, 0.1057]` | `0.1052x` | `0.1053x` | `0.1080x` | `1.1012x` |
| `integration_coat_of_arms` p0 | `256` | `16.201` | `18.336` | `0.8840x` | `[0.8798, 0.8883]` | `0.8873x` | `0.8836x` | `0.8869x` | `0.8437x` |
| `integration_coat_of_arms` p0 | `1024` | `27.422` | `31.002` | `0.8876x` | `[0.8819, 0.8933]` | `0.8920x` | `0.8885x` | `0.8930x` | `0.8239x` |
| `integration_coat_of_arms` p0 | `4096` | `83.989` | `129.476` | `0.6455x` | `[0.6283, 0.6632]` | `0.6591x` | `0.6662x` | `0.6772x` | `0.6517x` |
| `page_rotation_90` p0 | `256` | `0.203` | `0.326` | `0.6207x` | `[0.6058, 0.6359]` | `0.6323x` | `0.5471x` | `0.5510x` | `0.8234x` |
| `page_rotation_90` p0 | `1024` | `0.684` | `2.698` | `0.2550x` | `[0.2533, 0.2566]` | `0.2562x` | `0.2565x` | `0.2590x` | `0.8264x` |
| `page_rotation_90` p0 | `4096` | `2.071` | `13.415` | `0.1669x` | `[0.1391, 0.2004]` | `0.1921x` | `0.1898x` | `0.2094x` | `0.7155x` |
| `path_rendering_16` p0 | `256` | `1.339` | `1.832` | `0.7302x` | `[0.7180, 0.7425]` | `0.7396x` | `0.7332x` | `0.7434x` | `0.8070x` |
| `path_rendering_16` p0 | `1024` | `2.441` | `5.305` | `0.4604x` | `[0.4579, 0.4629]` | `0.4623x` | `0.4601x` | `0.4619x` | `0.7799x` |
| `path_rendering_16` p0 | `4096` | `16.449` | `58.527` | `0.2802x` | `[0.2725, 0.2882]` | `0.2863x` | `0.2751x` | `0.2812x` | `0.6176x` |
| `vector_paths` p0 | `256` | `0.295` | `0.435` | `0.6782x` | `[0.6648, 0.6920]` | `0.6888x` | `0.5801x` | `0.6065x` | `0.8166x` |
| `vector_paths` p0 | `1024` | `0.925` | `3.326` | `0.2767x` | `[0.2704, 0.2831]` | `0.2816x` | `0.2771x` | `0.2818x` | `0.8288x` |
| `vector_paths` p0 | `4096` | `5.004` | `28.094` | `0.1757x` | `[0.1693, 0.1824]` | `0.1809x` | `0.1806x` | `0.1874x` | `0.6995x` |

- **W1 linear memory HWM (MiB)**: `vector` `@256`/`@1024`/`@4096` = `4.2`/`9.1`/`70.2 MiB` vs Rust `4.9`/`12.9`/`118.9 MiB`; `page-geometry` = `2.2`/`4.4`/`16.8 MiB` vs Rust `3.1`/`7.9`/`31.8 MiB`.

### 5.3 `308 ok` Custom `--no-liftoff` Steady (`@256px` & `@1024px`, `repeat=8`, `taskset -c 1`)

| Resolution | Steady Mean Geomean | Steady Med Geomean | Steady Mean Sum (ms) | Steady Med Sum (ms) | Cold0 Sum (ms) | Faster (`mean`) | W/T/L (`5%` deadband) |
|---|---:|---:|---:|---:|---:|---:|---|
| `@256px` (`308 ok`) | **`0.7596x`** | **`0.7872x`** | `2190.40` vs `2214.98` (`0.9889x`) | `2173.11` vs `2202.17` | `215461.46` vs `192726.31` (`1.1180x`) | `212 / 308` | `197 / 30 / 81` |
| `@1024px` (`308 ok`) | **`0.5486x`** | **`0.5492x`** | `13557.66` vs `16080.11` (`0.8431x`) | `13543.43` vs `16065.97` | `231736.34` vs `214507.91` (`1.0803x`) | `266 / 308` | `249 / 20 / 39` |

- **`@256px` Top 5 wins (`mean`)**: `dict_read_as_stream.pdf` (`0.022` vs `0.214 ms`, `0.1044x`), `metadata_in_object_stream_encrypted.pdf` (`0.018` vs `0.159 ms`, `0.1162x`), `page_contents_unresolvable.pdf` (`0.049` vs `0.345 ms`, `0.1433x`), `image_cmyk_icc_jpg.pdf` (`6.890` vs `40.706 ms`, `0.1693x`), `object_stream_wrong_index.pdf` (`0.055` vs `0.307 ms`, `0.1785x`)
- **`@256px` Top 5 slowest (`mean`)**: `issue_missing_jpeg_image.pdf` (`46.580` vs `13.148 ms`, `3.5427x`), `font_type3_widths_with_matrix.pdf` (`7.823` vs `3.793 ms`, `2.0623x`), `literal_string_raw_eol.pdf` (`1.270` vs `0.659 ms`, `1.9277x`), `image_rgb8_decode.pdf` (`3.125` vs `1.645 ms`, `1.8998x`), `image_smask_downscale.pdf` (`4.586` vs `2.466 ms`, `1.8601x`)
- **`@256px` Tracked codecs/shading**: `filter_flate_1bit.pdf` `7.810` vs `8.682 ms` (`0.8996x`); `image_ccit_3.pdf` `3.376` vs `6.953 ms` (`0.4855x`); `image_ccit_4.pdf` `4.149` vs `10.343 ms` (`0.4011x`); `pattern_shading_type2_many.pdf` `13.305` vs `32.522 ms` (`0.4091x`)
- **`@1024px` Top 5 wins (`mean`)**: `dict_read_as_stream.pdf` (`0.117` vs `1.982 ms`, `0.0589x`), `metadata_in_object_stream_encrypted.pdf` (`0.162` vs `2.397 ms`, `0.0675x`), `issue1023.pdf` (`0.291` vs `2.367 ms`, `0.1230x`), `blank_page_without_contents.pdf` (`0.334` vs `2.673 ms`, `0.1249x`), `page_media_box_zoomed_out.pdf` (`0.442` vs `3.426 ms`, `0.1289x`)
- **`@1024px` Top 5 slowest (`mean`)**: `image_inline_3.pdf` (`559.218` vs `187.100 ms`, `2.9889x`), `issue_missing_jpeg_image.pdf` (`46.533` vs `19.556 ms`, `2.3794x`), `pattern_shading_type3_3.pdf` (`13.949` vs `6.177 ms`, `2.2584x`), `pattern_shading_type3_1.pdf` (`13.925` vs `6.300 ms`, `2.2102x`), `image_inline_4.pdf` (`102.724` vs `48.242 ms`, `2.1294x`)
- **`@1024px` Tracked codecs/shading**: `filter_flate_1bit.pdf` `26.655` vs `28.262 ms` (`0.9431x`); `image_ccit_3.pdf` `7.138` vs `17.924 ms` (`0.3982x`); `image_ccit_4.pdf` `9.323` vs `26.112 ms` (`0.3570x`); `pattern_shading_type2_many.pdf` `16.884` vs `34.863 ms` (`0.4843x`)

## 6. Dual-Architecture Native `-O3` 46-Cell + `image_ccit_4` (`Linux x86_64` & `macOS arm64`)

- **Load averages**: Linux `x86_64` `pre=(24.43, 22.32, 21.97)` -> `post=(20.53, 21.62, 21.78)`; macOS M5 Max `pre=(18.34, 24.43, 24.58)` -> `post=(12.3, 21.63, 23.53)`. Protocol: `warmup=1`, `rounds=5` (alternating AB/BA order), `repeat=5`.

### 6.1 Slice Summary (Each Architecture vs Its Own Native Rust `-O3`)

**Linux `x86_64` vs Linux Rust `-O3`**:

| Slice | Count | Steady Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`0.8386x`** | `0.8261x` | `1124.18` vs `2499.97 ms` (`0.4497x`) | `27/46` | `25/4/17` | `19/17/10` |
| Exact 34 | `34` | **`0.8025x`** | `0.8344x` | `236.83` vs `301.29 ms` (`0.7861x`) | `21/34` | `19/4/11` | `15/13/6` |
| Diff 12 | `12` | **`0.9497x`** | `0.8031x` | `887.35` vs `2198.68 ms` (`0.4036x`) | `6/12` | `6/0/6` | `4/4/4` |
| `image_ccit_4` (+1) | `1` | **`1.1922x`** | `0.9583x` | `9.86` vs `8.34 ms` (`1.1829x`) | `0/1` | `0/0/1` | `0/1/0` |

**macOS `arm64` (Apple M5 Max) vs Mac Rust `-O3`**:

| Slice | Count | Steady Geomean | Cold0 Geomean | Steady Sum | `<= 1.00x` | W/T/L (`5%`) | 95% CI W/T/L |
|---|---:|---:|---:|---:|---:|---:|---:|
| All 46 | `46` | **`1.0654x`** | `1.0000x` | `677.96` vs `738.36 ms` (`0.9182x`) | `18/46` | `18/2/26` | `17/2/27` |
| Exact 34 | `34` | **`1.0155x`** | `0.9777x` | `67.62` vs `57.75 ms` (`1.1709x`) | `14/34` | `14/2/18` | `13/2/19` |
| Diff 12 | `12` | **`1.2204x`** | `1.0662x` | `610.34` vs `680.61 ms` (`0.8968x`) | `4/12` | `4/0/8` | `4/0/8` |
| `image_ccit_4` (+1) | `1` | **`1.0415x`** | `0.9515x` | `4.07` vs `3.67 ms` (`1.1090x`) | `0/1` | `0/1/0` | `0/1/0` |

### 6.2 `> 1.00x` Slowdown Tail Top 10 (Per Architecture)

**Linux `x86_64` Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) | `cold0` Ratio |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | `corpus_0004641` p43@1024 | `long-document` | `0` | `121.541` | `53.436` | **`1.9554x`** (`[1.6627, 2.2997]`) | `2.0117x` |
| 2 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `50.081` | `28.054` | **`1.7267x`** (`[1.4037, 2.1241]`) | `1.4440x` |
| 3 | `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1` | `2.114` | `1.508` | **`1.6191x`** (`[1.4156, 1.8518]`) | `0.5783x` |
| 4 | `vector_paths` p0@1024 | `vector` | `0` | `1.563` | `0.952` | **`1.6072x`** (`[0.6343, 4.0723]`) | `0.6200x` |
| 5 | `path_rendering_16` p0@256 | `vector` | `1` | `0.871` | `0.579` | **`1.5885x`** (`[1.1819, 2.1349]`) | `1.3111x` |
| 6 | `stream_jpx_1` p2@1024 | `image-jpx` | `1` | `14.744` | `8.920` | **`1.5181x`** (`[1.3088, 1.7608]`) | `1.1826x` |
| 7 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `15.284` | `8.951` | **`1.5119x`** (`[0.9299, 2.4580]`) | `2.0212x` |
| 8 | `image_ccit_3` p0@1024 | `image-ccitt` | `1` | `8.442` | `5.335` | **`1.5116x`** (`[1.3688, 1.6694]`) | `0.9829x` |
| 9 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `24.642` | `15.725` | **`1.4912x`** (`[1.1208, 1.9839]`) | `1.6780x` |
| 10 | `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0` | `4.665` | `3.906` | **`1.4581x`** (`[0.7941, 2.6771]`) | `0.5907x` |

**macOS `arm64` M5 Max Top 10 `ratio > 1.00x`**:

| # | Cell | Bucket | Same? | Folio (ms) | Rust `-O3` (ms) | Steady Ratio (`95% CI`) | `cold0` Ratio |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0` | `1.419` | `0.534` | **`2.6837x`** (`[2.4707, 2.9149]`) | `0.9858x` |
| 2 | `corpus_0004641` p43@1024 | `long-document` | `0` | `32.096` | `17.182` | **`1.8628x`** (`[1.8019, 1.9258]`) | `1.7551x` |
| 3 | `font_type1_10` p0@1024 | `text-type1` | `1` | `3.954` | `2.070` | **`1.8565x`** (`[1.7895, 1.9260]`) | `1.1224x` |
| 4 | `integration_coat_of_arms` p0@4096 | `vector` | `0` | `27.582` | `14.974` | **`1.8139x`** (`[1.7868, 1.8414]`) | `1.2960x` |
| 5 | `integration_coat_of_arms` p0@256 | `vector` | `1` | `5.748` | `3.222` | **`1.8039x`** (`[1.6949, 1.9200]`) | `1.7555x` |
| 6 | `integration_coat_of_arms` p0@1024 | `vector` | `0` | `8.938` | `4.972` | **`1.7955x`** (`[1.7502, 1.8419]`) | `1.7861x` |
| 7 | `stream_jpx_1` p2@1024 | `image-jpx` | `1` | `4.086` | `2.251` | **`1.7926x`** (`[1.7145, 1.8742]`) | `1.5598x` |
| 8 | `font_vertical` p0@1024 | `cjk-vertical-rtl` | `0` | `1.567` | `0.997` | **`1.6468x`** (`[1.3969, 1.9413]`) | `1.1918x` |
| 9 | `path_rendering_16` p0@256 | `vector` | `1` | `0.349` | `0.214` | **`1.6213x`** (`[1.5530, 1.6925]`) | `1.3703x` |
| 10 | `stream_jpx_5` p0@1024 | `image-jpx` | `0` | `26.719` | `16.375` | **`1.5818x`** (`[1.4344, 1.7443]`) | `1.5976x` |

- **`pdfjs_cmykjpeg` Mac vs Linux gap note**: Linux `4.665 vs 3.906 ms (1.4581x)`, Mac `1.419 vs 0.534 ms (2.6837x)`. Moving from Linux `x86_64` to Apple M5 Max speeds up Folio `3.29x` while LLVM/Clang-compiled Rust speeds up **`7.32x`** (a `4×` wider M5 Max scalar/SIMD advantage on YCbCr/CMYK decode).
- **Key `#159` -> Track AY Native `-O3` wins** (`#159` ratios per Table 5.2 `paired_med`):
  - `pattern_shading_type2_many`: Linux `2.0076x -> 0.9606x` (`11.230` vs `12.679 ms`, now beating Rust); Mac `2.4159x -> 1.2704x` (`5.125` vs `4.006 ms`).
  - `image_ccit_3` / `image_ccit_4`: Linux `2.0789x -> 1.5116x` / `1.6894x -> 1.1922x`; Mac `1.7656x -> 1.1851x` / `1.5957x -> 1.0415x`.
  - `image_jbig2_crash` / `image_jbig2_2`: Linux `1.9701x -> 1.3599x` / `1.8328x -> 1.2938x`; Mac `1.4260x -> 0.8288x` (beats Rust!) / `1.4976x -> 1.0313x`.
  - `pdfjs_alphatrans`: Linux `0.9575x -> 0.7137x` (`2.877` vs `4.791 ms`).
  - `font_truetype_7`: Linux `1.5260x -> 1.0780x`; `font_type1_10`: Linux `1.4165x -> 1.1830x`.

<details>
<summary>Full Dual-Architecture 47-Cell Table (46 Manifest + image_ccit_4)</summary>

| Cell | Bucket | Same (L/M) | Linux F/R (ms) | Linux Ratio (`95% CI`) | Mac F/R (ms) | Mac Ratio (`95% CI`) |
|---|---|---:|---:|---:|---:|---:|
| `vector_paths` p0@256 | `vector` | `1/1` | `0.226/0.243` | `0.8903x` `[0.710,1.116]` | `0.087/0.071` | `1.3151x` `[1.084,1.596]` |
| `vector_paths` p0@1024 | `vector` | `0/0` | `1.563/0.952` | `1.6072x` `[0.634,4.072]` | `0.300/0.424` | `0.7006x` `[0.662,0.741]` |
| `vector_paths` p0@4096 | `vector` | `0/0` | `16.095/14.936` | `0.8149x` `[0.441,1.507]` | `2.593/1.898` | `1.4429x` `[1.371,1.519]` |
| `path_rendering_16` p0@256 | `vector` | `1/1` | `0.871/0.579` | `1.5885x` `[1.182,2.135]` | `0.349/0.214` | `1.6213x` `[1.553,1.692]` |
| `path_rendering_16` p0@1024 | `vector` | `1/1` | `2.913/4.263` | `0.7651x` `[0.497,1.179]` | `0.599/0.614` | `0.9232x` `[0.793,1.075]` |
| `path_rendering_16` p0@4096 | `vector` | `1/1` | `27.520/81.288` | `0.3157x` `[0.260,0.384]` | `5.502/4.179` | `1.2728x` `[1.204,1.346]` |
| `integration_coat_of_arms` p0@256 | `vector` | `1/1` | `15.284/8.951` | `1.5119x` `[0.930,2.458]` | `5.748/3.222` | `1.8039x` `[1.695,1.920]` |
| `integration_coat_of_arms` p0@1024 | `vector` | `0/0` | `24.642/15.725` | `1.4912x` `[1.121,1.984]` | `8.938/4.972` | `1.7955x` `[1.750,1.842]` |
| `integration_coat_of_arms` p0@4096 | `vector` | `0/0` | `77.595/103.239` | `0.7693x` `[0.719,0.823]` | `27.582/14.974` | `1.8139x` `[1.787,1.841]` |
| `page_rotation_90` p0@256 | `page-geometry` | `1/1` | `0.129/0.211` | `0.6505x` `[0.543,0.779]` | `0.052/0.043` | `1.2054x` `[1.150,1.263]` |
| `page_rotation_90` p0@1024 | `page-geometry` | `0/0` | `1.651/2.387` | `0.5894x` `[0.415,0.837]` | `0.218/0.293` | `0.7367x` `[0.696,0.780]` |
| `page_rotation_90` p0@4096 | `page-geometry` | `1/1` | `6.870/22.957` | `0.3111x` `[0.168,0.577]` | `0.628/0.933` | `0.6754x` `[0.661,0.690]` |
| `cropbox_rotate_2page` p1@256 | `page-geometry` | `1/1` | `0.032/0.076` | `0.4184x` `[0.313,0.559]` | `0.013/0.018` | `0.7331x` `[0.626,0.858]` |
| `cropbox_rotate_2page` p1@1024 | `page-geometry` | `1/1` | `0.800/1.842` | `0.4317x` `[0.371,0.503]` | `0.086/0.113` | `0.7329x` `[0.652,0.824]` |
| `cropbox_rotate_2page` p1@4096 | `page-geometry` | `1/1` | `1.831/3.593` | `0.4503x` `[0.343,0.590]` | `0.120/0.301` | `0.4039x` `[0.369,0.442]` |
| `text_standard14` p0@1024 | `text-type1` | `1/1` | `6.415/6.991` | `1.0168x` `[0.825,1.253]` | `1.455/1.098` | `1.3352x` `[1.255,1.421]` |
| `font_type1_10` p0@1024 | `text-type1` | `1/1` | `11.778/10.211` | `1.1830x` `[1.072,1.305]` | `3.954/2.070` | `1.8565x` `[1.789,1.926]` |
| `fonts_type1_latex` p0@1024 | `text-type1` | `1/1` | `15.896/14.197` | `1.1696x` `[0.925,1.479]` | `5.189/4.929` | `1.0329x` `[0.962,1.109]` |
| `font_truetype_7` p1@1024 | `text-truetype` | `1/1` | `11.542/9.620` | `1.0780x` `[0.877,1.326]` | `3.111/2.235` | `1.4414x` `[1.251,1.661]` |
| `font_type1_cff_5` p0@1024 | `text-cff` | `1/1` | `5.970/5.767` | `0.9660x` `[0.709,1.316]` | `1.420/1.016` | `1.3993x` `[1.272,1.539]` |
| `pdfjs_cid_cff` p0@1024 | `text-cff` | `1/1` | `2.010/4.066` | `0.4902x` `[0.450,0.534]` | `0.299/0.380` | `0.7659x` `[0.682,0.860]` |
| `font_type3_filled_glyphs` p0@1024 | `text-type3` | `0/0` | `13.800/15.298` | `0.9074x` `[0.711,1.159]` | `8.524/6.594` | `1.2691x` `[1.232,1.307]` |
| `pdfjs_simpletype3font` p0@1024 | `text-type3` | `1/1` | `1.586/3.003` | `0.5731x` `[0.332,0.988]` | `0.124/0.314` | `0.3924x` `[0.364,0.423]` |
| `font_vertical` p0@1024 | `cjk-vertical-rtl` | `0/0` | `4.756/3.700` | `1.4245x` `[1.240,1.636]` | `1.567/0.997` | `1.6468x` `[1.397,1.941]` |
| `font_cid_2` p0@1024 | `cjk-vertical-rtl` | `1/1` | `1.786/3.138` | `0.6401x` `[0.482,0.850]` | `0.241/0.476` | `0.5169x` `[0.463,0.576]` |
| `pdfjs_arabiccidtruetype` p0@1024 | `cjk-vertical-rtl` | `1/1` | `3.965/4.159` | `0.8586x` `[0.625,1.180]` | `1.026/0.906` | `1.2171x` `[1.089,1.360]` |
| `image_rgb8_jpg` p0@1024 | `image-dct` | `1/1` | `3.516/6.005` | `0.5940x` `[0.475,0.743]` | `0.747/0.851` | `0.9041x` `[0.836,0.978]` |
| `image_cmyk_icc_jpg` p0@1024 | `image-dct` | `0/0` | `6.542/19.044` | `0.3312x` `[0.236,0.464]` | `2.264/6.770` | `0.3354x` `[0.330,0.341]` |
| `pdfjs_cmykjpeg` p0@1024 | `image-dct` | `0/0` | `4.665/3.906` | `1.4581x` `[0.794,2.677]` | `1.419/0.534` | `2.6837x` `[2.471,2.915]` |
| `stream_jpx_5` p0@1024 | `image-jpx` | `0/0` | `50.081/28.054` | `1.7267x` `[1.404,2.124]` | `26.719/16.375` | `1.5818x` `[1.434,1.744]` |
| `stream_jpx_1` p2@1024 | `image-jpx` | `1/1` | `14.744/8.920` | `1.5181x` `[1.309,1.761]` | `4.086/2.251` | `1.7926x` `[1.715,1.874]` |
| `image_ccit_3` p0@1024 | `image-ccitt` | `1/1` | `8.442/5.335` | `1.5116x` `[1.369,1.669]` | `2.776/2.481` | `1.1851x` `[1.055,1.331]` |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | `image-ccitt` | `1/1` | `2.114/1.508` | `1.6191x` `[1.416,1.852]` | `0.433/0.479` | `0.9364x` `[0.901,0.973]` |
| `image_jbig2_crash` p0@1024 | `image-jbig2` | `1/1` | `17.318/12.580` | `1.3599x` `[0.833,2.221]` | `4.351/5.207` | `0.8288x` `[0.780,0.881]` |
| `image_jbig2_2` p0@1024 | `image-jbig2` | `1/1` | `28.869/21.960` | `1.2938x` `[0.954,1.755]` | `11.062/10.748` | `1.0313x` `[1.025,1.038]` |
| `mask_luminosity` p0@1024 | `transparency-softmask-icc` | `1/1` | `2.892/9.967` | `0.3211x` `[0.235,0.438]` | `0.946/1.717` | `0.5447x` `[0.539,0.550]` |
| `resvg_masking_mask_with_image` p0@1024 | `transparency-softmask-icc` | `1/1` | `4.869/7.588` | `0.6610x` `[0.453,0.965]` | `0.902/1.699` | `0.5264x` `[0.509,0.544]` |
| `image_rgba8_icc` p0@1024 | `transparency-softmask-icc` | `1/1` | `4.906/6.412` | `0.8905x` `[0.679,1.168]` | `1.273/0.945` | `1.3353x` `[1.294,1.379]` |
| `pdfjs_alphatrans` p0@1024 | `transparency-softmask-icc` | `1/1` | `2.877/4.791` | `0.7137x` `[0.527,0.966]` | `0.922/0.607` | `1.5350x` `[1.428,1.650]` |
| `pattern_shading_type2_many` p0@1024 | `gradient-pattern` | `1/1` | `11.230/12.679` | `0.9606x` `[0.787,1.173]` | `5.125/4.006` | `1.2704x` `[1.242,1.300]` |
| `pattern_shading_type6_2` p0@1024 | `gradient-pattern` | `0/0` | `564.418/1938.008` | `0.2886x` `[0.235,0.354]` | `498.118/609.594` | `0.8115x` `[0.788,0.835]` |
| `pattern_tiling_nested` p0@1024 | `gradient-pattern` | `1/1` | `7.016/6.671` | `1.2024x` `[1.033,1.400]` | `1.901/1.386` | `1.3977x` `[1.309,1.493]` |
| `pdfjs_freeculture` p1@1024 | `long-document` | `1/1` | `6.976/6.524` | `1.0419x` `[0.825,1.315]` | `2.482/1.593` | `1.5284x` `[1.432,1.632]` |
| `corpus_0004641` p43@1024 | `long-document` | `0/0` | `121.541/53.436` | `1.9554x` `[1.663,2.300]` | `32.096/17.182` | `1.8628x` `[1.802,1.926]` |
| `encrypted_aes_256` p0@1024 | `encrypted` | `1/1` | `2.217/3.358` | `0.6479x` `[0.485,0.866]` | `0.271/0.385` | `0.7010x` `[0.687,0.715]` |
| `xref_invalid_offsets` p0@1024 | `broken-repair` | `1/1` | `1.419/1.835` | `0.7192x` `[0.621,0.833]` | `0.339/0.262` | `1.2593x` `[1.110,1.429]` |
| `image_ccit_4` p0@1024 | `ccit4` | `1/1` | `9.862/8.337` | `1.1922x` `[0.882,1.612]` | `4.072/3.671` | `1.0415x` `[0.920,1.179]` |

</details>

## 7. Fresh Apple M5 Max `arm64` 9-Cell `folio_prof` Profile (`cpu,alloc` + `rc`)

- **Sampling totals**: `4750` CPU self samples across `9` cells (`426..670` per cell, `0` `H_LOW_SAMPLES`), `user = 2836 (59.71%, 336 in CLI sha_block)` / `external = 1300 (27.37%)` / `runtime_std = 513 (10.80%)` / `runtime_rc = 77 (1.62%)` / `runtime_mem = 24 (0.51%)`.

### 7.1 User-Only (ex-`sha_block`) Top 15 (9-Cell Unweighted Mean)

| # | Function | Source Location | Mean Share | Peak Cell (`max`) | Cells | Raw Samples |
|---:|---|---|---:|---|---:|---:|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | `packages/sparse_strip/src/image_sampler.pion:1328` | **`9.05%`** | `pattern_tiling_nested p0@1024` (`81.41%`) | `1/9` | `289` |
| 2 | `composite_alpha_normal_impl` | `packages/sparse_strip/src/sampled_paint.pion:337` | **`5.50%`** | `mask_luminosity p0@1024` (`49.51%`) | `1/9` | `102` |
| 3 | `eval_lut4_17_tri` | `packages/icc/src/clut.pion:2380` | **`4.61%`** | `image_cmyk_icc_jpg p0@1024` (`41.45%`) | `1/9` | `160` |
| 4 | `fill_axis_nearest_unmasked_upscale` | `packages/sparse_strip/src/image_sampler.pion:2246` | **`3.88%`** | `image_rgb8_jpg p0@1024` (`27.91%`) | `2/9` | `111` |
| 5 | `horizontal_gray_exact_lut` | `packages/folio_render/src/image_resample.pion:810` | **`3.69%`** | `image_ccit_3 p0@1024` (`33.20%`) | `1/9` | `171` |
| 6 | `Tiles::sort_tiles` | `packages/sparse_strip/src/tile.pion:188` | **`3.54%`** | `integration_coat_of_arms p0@4096` (`25.17%`) | `5/9` | `43` |
| 7 | `fill_luminance` | `packages/folio_render/src/soft_mask.pion:85` | **`3.18%`** | `mask_luminosity p0@1024` (`28.64%`) | `1/9` | `59` |
| 8 | `ContentParser::next_op` | `packages/folio_syntax/src/content.pion:309` | **`2.79%`** | `path_rendering_16 p0@4096` (`21.05%`) | `4/9` | `11` |
| 9 | `rect_render` | `packages/sparse_strip/src/rect.pion:90` | **`2.53%`** | `path_rendering_16 p0@4096` (`21.05%`) | `2/9` | `8` |
| 10 | `store_tile_component` | `packages/jpeg2000/src/tiles.pion:211` | **`2.46%`** | `corpus_0004641 p43@1024` (`22.12%`) | `1/9` | `73` |
| 11 | `strip_render` | `packages/sparse_strip/src/strip.pion:173` | **`2.19%`** | `integration_coat_of_arms p0@4096` (`12.58%`) | `6/9` | `26` |
| 12 | `fill_axis_nearest_same_row_upscale` | `packages/sparse_strip/src/image_sampler.pion:2080` | **`2.13%`** | `image_rgb8_jpg p0@1024` (`15.28%`) | `2/9` | `61` |
| 13 | `decode_g4_row` | `packages/ccitt/src/lines.pion:567` | **`1.94%`** | `image_ccit_3 p0@1024` (`17.48%`) | `1/9` | `90` |
| 14 | `fill_axis_nearest_unmasked_slow` | `packages/sparse_strip/src/image_sampler.pion:2186` | **`1.90%`** | `image_ccit_3 p0@1024` (`17.09%`) | `1/9` | `88` |
| 15 | `fill_axis_tint_nearest_masked` | `packages/sparse_strip/src/image_sampler.pion:2621` | **`1.83%`** | `font_type1_10 p0@1024` (`16.46%`) | `1/9` | `39` |

### 7.2 All-Category Top 15 (ex-`sha_block`, % of Total Cell CPU Samples, 9-Cell Unweighted Mean)

| # | Category | Function | Mean Share | Peak Cell (`max`) | Cells | Raw Samples |
|---:|---|---|---:|---|---:|---:|
| 1 | `external` | `[external]` | **`13.72%`** | `integration_coat_of_arms p0@4096` (`30.84%`) | `9/9` | `651` |
| 2 | `user` | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | **`7.54%`** | `pattern_tiling_nested p0@1024` (`67.84%`) | `1/9` | `289` |
| 3 | `external` | `pion_simd_fill_rgba8_bytes` | **`4.08%`** | `path_rendering_16 p0@4096` (`34.81%`) | `3/9` | `168` |
| 4 | `user` | `eval_lut4_17_tri` | **`3.73%`** | `image_cmyk_icc_jpg p0@1024` (`33.61%`) | `1/9` | `160` |
| 5 | `runtime_std` | `pion_prof_record_stack` | **`3.42%`** | `font_type1_10 p0@1024` (`17.61%`) | `9/9` | `185` |
| 6 | `external` | `pion_simd_fill_rgba8` | **`3.27%`** | `mask_luminosity p0@1024` (`16.22%`) | `7/9` | `164` |
| 7 | `user` | `horizontal_gray_exact_lut` | **`3.21%`** | `image_ccit_3 p0@1024` (`28.93%`) | `1/9` | `171` |
| 8 | `external` | `pion_simd_over_rgba8` | **`3.20%`** | `image_rgb8_jpg p0@1024` (`12.30%`) | `5/9` | `155` |
| 9 | `runtime_std` | `pion_prof_capture_stack` | **`2.80%`** | `font_type1_10 p0@1024` (`11.79%`) | `9/9` | `146` |
| 10 | `user` | `fill_axis_nearest_unmasked_upscale` | **`2.45%`** | `image_rgb8_jpg p0@1024` (`16.41%`) | `2/9` | `111` |
| 11 | `user` | `composite_alpha_normal_impl` | **`1.90%`** | `mask_luminosity p0@1024` (`17.06%`) | `1/9` | `102` |
| 12 | `user` | `store_tile_component` | **`1.79%`** | `corpus_0004641 p43@1024` (`16.15%`) | `1/9` | `73` |
| 13 | `user` | `decode_g4_row` | **`1.69%`** | `image_ccit_3 p0@1024` (`15.23%`) | `1/9` | `90` |
| 14 | `user` | `fill_axis_nearest_unmasked_slow` | **`1.65%`** | `image_ccit_3 p0@1024` (`14.89%`) | `1/9` | `88` |
| 15 | `external` | `pion_simd_over_solid_rgba8` | **`1.54%`** | `mask_luminosity p0@1024` (`13.88%`) | `1/9` | `83` |

### 7.3 Per-Cell `cpu` + `alloc` + `rc` Totals (`rc_alloc_repeat = 5`)

| Cell | Clean ms | `cpu_repeat` | CPU Samples (`uex/sha`) | IPC | Managed Allocs / run | Managed KB / run | RC Ops (`5` runs) | Peak Reserved (MiB) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `pattern_tiling_nested p0@1024` | `1.901` | `540` | `426` (`355/8`) | `6.38` | `1,955` | `108.4` | `53,456` (`10,691/run`) | `6.49` | `9.7` |
| `image_rgb8_jpg p0@1024` | `0.747` | `1834` | `512` (`301/3`) | `6.14` | `600` | `35.1` | `50,464` (`10,093/run`) | `6.71` | `9.7` |
| `mask_luminosity p0@1024` | `0.946` | `1086` | `598` (`206/9`) | `5.86` | `941` | `56.7` | `87,174` (`17,435/run`) | `7.36` | `10.5` |
| `image_ccit_3 p0@1024` | `2.776` | `472` | `591` (`515/6`) | `4.68` | `528` | `31.1` | `147,936` (`29,587/run`) | `7.03` | `10.6` |
| `image_cmyk_icc_jpg p0@1024` | `2.264` | `559` | `476` (`386/10`) | `6.86` | `671` | `38.9` | `52,170` (`10,434/run`) | `12.16` | `17.1` |
| `font_type1_10 p0@1024` | `3.954` | `160` | `670` (`237/5`) | `4.18` | `46,054` | `3539.3` | `2,178,532` (`435,706/run`) | `7.88` | `12.7` |
| `corpus_0004641 p43@1024` | `32.096` | `15` | `452` (`330/19`) | `5.52` | `39,626` | `2277.5` | `913,264` (`182,653/run`) | `39.37` | `49.5` |
| `integration_coat_of_arms p0@4096` | `27.582` | `15` | `574` (`151/155`) | `4.85` | `13,647` | `797.0` | `2,170,982` (`434,196/run`) | `65.91` | `72.2` |
| `path_rendering_16 p0@4096` | `5.502` | `60` | `451` (`19/121`) | `4.11` | `4,756` | `281.2` | `325,416` (`65,083/run`) | `55.42` | `60.5` |

- **Hotspot Shift vs `#159` (`cd90f684`) & Track AK (`ef54fc95`)**:
  - `strip_render`: `#9` (`2.51%`, `7/9`) -> **`#11` (`2.19%`, `6/9` cells)**.
  - `ContentParser::read_instruction` (`#8` in `#159`): eliminated and replaced by bitmask-classified `ContentParser::next_op` (`#8`, `2.79%`, `4/9`; note `path_rendering_16 p0@4096` has only `19` ex-`sha_block` user samples because CLI `sha_block` dominates `121/140` user samples).
  - `decode_hex_prefix` (`1.25%`, `#22`), `Fine::row_mask` (`1.48%`, `#20`), `Fine::run_cmd_words` (`0.54%`, `#44`), `horizontal_rgb_row` (`1.65%`, `#17`), and `inverse_v_rows` (`1.62%`, `#18`) all dropped out of the Top 15.
  - **Remaining primary targets**: `ImagePaint::fill_bilinear_skew_repeat_unmasked` (`#1`, `9.05%`, `81.41%` of `pattern_tiling_nested`), `composite_alpha_normal_impl` (`#2`, `5.50%`), `eval_lut4_17_tri` (`#3`, `4.61%`), nearest image samplers (`#4`, `#12`, `#14`, `#15`), `Tiles::sort_tiles` (`#6`, `3.54%`), and high RC/alloc counts in `font_type1_10` (`46,054 allocs` & `435,706 rc_ops` per run) and `integration_coat_of_arms` (`434,196 rc_ops` per run).

## 8. Archived Raw Artifacts (`AFK-surf/folio-corpus`)

All `14` raw artifacts (`433,448 B` total) are archived in [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus/commit/ff3b6eac6b9b2df7531e3270b12a661b78314241) under `sha256/<sha256>` and indexed in `bench-artifacts.tsv`, keeping `packages/folio` in-repo fixtures at `+0 B`.

| Artifact Name | SHA-256 | Size (B) |
|---|---|---:|
| `w4-38caa7f2-custom-mem.tsv.gz` | `c00e4bcb81097bc80bfc449e64bcc04b361e357191808cd60f7124de80a09a18` | `6,020` |
| `w4-38caa7f2-custom-steady.tsv.gz` | `e3264f3124d5f809f5a5319098d04ac7e68939f973078ef723a08868dbd02015` | `22,689` |
| `w4-38caa7f2-linux-ccit4.tsv.gz` | `9a94d52b76692913bc83000e01bb639b559cade1d9f36d9e2a2dbdc55ab3725e` | `519` |
| `w4-38caa7f2-linux-native46.tsv` | `5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` | `7,304` |
| `w4-38caa7f2-linux-samples.tsv.gz` | `0088efedd2f0c99a8510cea0658184af15980fc96908f2cac5e7e33f3903d246` | `16,287` |
| `w4-38caa7f2-startup-default.tsv.gz` | `a3cfdcdecbfd85304d1a1913b8324beff6ab4dac554923e52ffd618dcbef7214` | `8,925` |
| `w4-38caa7f2-startup-steady.tsv.gz` | `4e3a0b8c3661f1c8023f12e72f49a2c31c9a019f318382e7a2db08e22f4d83d6` | `8,569` |
| `w4-38caa7f2-w1-wasm-default.tsv.gz` | `680720be8c64d5041851d0a1b29e63f113a5a05d191037faec0780012715f0dd` | `53,610` |
| `w4-38caa7f2-w1-wasm-steady.tsv.gz` | `e8b90f8da15869d8fe28a28fedadcdb9577ce7f302d0a2be2c719c4436481712` | `53,130` |
| `w4-38caa7f2-mac-ccit4.tsv.gz` | `a54400720bfff6d7e222d8017adfcbdd87f7b6a1ff77987efae449f07f7f3ca0` | `477` |
| `w4-38caa7f2-mac-native46.tsv` | `cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` | `7,304` |
| `w4-38caa7f2-mac-samples.tsv.gz` | `4c8e70f71e3edc98d92056cbe26686f1072110875c79cab52f8aea5f8b7bef5f` | `14,260` |
| `w4-38caa7f2-custom-review.tsv.gz` | `fa883b928234afac5075b847b4248a3c1e1e25f8a8d036fc1250fbbedb89ed14` | `42,655` |
| `w4-38caa7f2-mac-prof-9cells.json.gz` | `ee2f204f6e49f66dd6d9138c72a3e8361282aef7ef19a02b99a72973f3478ad8` | `191,699` |
