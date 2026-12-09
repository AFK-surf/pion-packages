# Folio Wave 4 Track AF Gate Report (`pion@fbab9744`)

- **Target `PION_REV`**: `fbab97443320ee0460e0c863b85a2e84b4666155` (`AFK-surf/pion#536` QBE ARM64 `Oswap(reg, slot)` fix)
- **Repo Base**: `AFK-surf/pion-packages` `origin/main` @ `7e696765331f907b8454999d42775afa097c4b02` (`W4 Track AI`, rebased cleanly onto `#148`; full benchmark & profile suites sampled prior to rebase on `73bf9db31626fcb5eb5ff86db5c13b7908677e79` containing `#146` & `#147`)
- **Compared Against**:
  - Previous Pion Gate: `6057c1ee34623ec2b2481f5cd394e39e7f1fb3f6` (`w4-pion-rev-6057c1ee-gate.md`, `origin/main` `262cc9ea`)
  - Track AC Reference Baseline: `AFK-surf/pion-packages @ 2faf2bf3` with `PION_REV=6057c1ee` (post-`#129..#138`, prior to Track AD `#142` / AE `#144` / AI `#148`): W1 `default` `0.7759x [0.7616, 0.7904]` (18-cell geo `0.6691x`), W1 `--no-liftoff` `0.6511x [0.6450, 0.6574]` (18-cell geo `0.4009x`), 313 Custom `--no-liftoff` `@256px 0.9247x` (`159/308` faster) / `@1024px 0.6655x` (`218/308` faster), Custom mem `<= Rust` `@256px 295/313` / `@1024px 308/313`, Linux Native 46 geo `1.0845x` (`Exact 34` geo `1.0546x`), Mac Native 46 geo `1.3762x` (`Exact 34` geo `1.3477x`, `image_ccit_4 1.7988x`), `pdf-worker.wasm` `2,067 KB` raw / `903 KB` brotli-11
  - Frozen Rust Oracle Baseline: `packages/folio/bench/rust-oracle` (`rust 1.95.0` / `Binaryen 125 -Oz`, `ci-pdf-worker.wasm` `3,101,793 B` raw)
- **Measurement Hosts**:
  - `linux-x86_64` (`AMD Ryzen 7 PRO 8845HS`, Node `v24.14.1` Wasm32 + native AVX2 `--release`)
  - `macos-arm64` (`apple-m5-max`, native NEON `--release` + `folio_prof` User-Only)
    - *Load note*: `apple-m5-max` load averages were `25.50 / 29.11 / 26.72` across 18 cores at native 46 start due to concurrent host background activity, widening Mac 95% CIs relative to idle runs.

---

## 1. CI Correctness, Hygiene & Toolchain Gates

| Gate | `linux-x86_64` | `macos-arm64` |
| --- | --- | --- |
| `pionc --version` | `0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` | `0.1.0 (arm64_apple, abi pionc-v0.41, self-hosted)` |
| `pionc fmt --check .` | PASS | PASS |
| `pionc check --json .` | `ok=True, diags=0` | `ok=True, diags=0` |
| `pionc test --only-pkg --jobs 4 --json .` | **`151` pkgs / `8,089` passed / `0` failed (`deps_skipped=0`)** | **`151` pkgs / `8,089` passed / `0` failed (`deps_skipped=0`)** |
| ARM64 QBE regression checks (`ccitt` / `jbig2`) | `68/68 ok` / `203/203 ok` | **`68/68 ok` / `203/203 ok` (`0` SIGSEGV)** |
| `extract-lean` (`#verify` packages) | **`58/58 ok`** | N/A |
| `thread_smoke` (`12` targets) | **`12/12 ok`** (`wrong=0`) | **`12/12 ok`** (`wrong=0`) |
| `wasm_smoke` compile gate (all workspace) | **`150/150 ok`** (compile/link only) | N/A |
| `pionc test --target wasm32 --only-pkg` (Node execution) | **`151` pkgs / `8,087` passed / `1` failed** (sole failure: `texmath` `security: deep nesting depth guard` — `RuntimeError: memory access out of bounds`; verified pre-existing on `6057c1ee` baseline `184/185`, unchanged on `fbab9744` `184/185`, `packages/texmath` untouched) | N/A |
| `packages/crypto/audit/ct_ssa_check.py` | **PASS** (`native` + `wasm32`) | N/A |
| `packages/folio/scripts/check_folio_red.sh` | **`0` red packages** | N/A |
| `packages/folio/worker/test_abi.mjs` | **PASS** (`ABI v1`) | N/A |
| Repo Python / Static hygiene gates | **ALL PASS** (`check_native_sources`, `check_path_deps` `9+150`, `gen_catalog` `138`, `check_fixture_budget` `601/41/0`, `gen_psl_index`, `gen_base_tables`, `brotli/gen_tables`, `check_folio_deps` `13/0`, `test_folio_checks` `27 run / 1 skipped`, `folio/bench/tests` `88`, `folio/cli/bench` `15`, `folio_text` `20`, `folio_font` `31`) | Same checks |
| SIMD & `0-FMA` (`folio-cli --release`) | `3,379,680 B`, `AVX2 ymm=235`, `9` `pion_simd_*` symbols in ELF `.symtab`, `FMA=0` | `3,055,576 B`, `NEON=644`, `6/6` `_pion_simd_*` symbols, `FMA=0` |
| `pdf-worker.wasm` `0-FMA` & `0-import` | `imports=0`, `exports=11`, `0` relaxed-SIMD `f32x4.qfma`/`f64x2.qfma` ops (`wasm-opt --print`) | N/A |
| `201/201` manifest parity (`wasm32`, `linux`, `mac`) | **`0` diff lines** (`198 ok + 3 expected error:open_failed:Decryption`) | **`0` diff lines** vs `wasm32-simd128.tsv` |
| `638/638` custom parity (`319` PDFs × `@256/@1024`) | `wasm32` & `linux` Native vs `ci-pdf-worker.wasm`: **`616` RGBA-identical (`308 × 2`) + `12` expected decryption errors (`6 × 2`) + `10` `partial:unsupported` (`5 × 2`) = `638/638` (`0` bad)**; **`0/638` diffs Linux vs Mac Native** | vs `folio-rust-oracle-mac`: `0` hard_bad (`@256`: `267 match, 41 OK_DIFFERS [FMA], 5 partial, 6 expected_error`; `@1024`: `234 match, 74 OK_DIFFERS [FMA], 5 partial, 6 expected_error`) |

---

## 2. Upstream `#536` + Clean Rebase Summary

- `AFK-surf/pion#536` fixed the ARM64 QBE `Oswap(reg, slot)` register/stack-slot lowering bug that previously broke `ccitt` and `jbig2` on `macos-arm64`. Both suites pass `100%` (`68/68` and `203/203`) in `--dev` and `--release` with zero segfaults.
- Rebased onto `origin/main` (`73bf9db3`) cleanly, keeping only `PION_REV` (`fbab9744`) and repository reports/hygiene updates (`#147` `c805894a` already landed the `flate`/`crypto`/`webp` cleanup on `main`).
- Native `pion_simd_*` kernels linked cleanly on both targets (`avx2` `ymm=235` with `pion_simd_{f32,fill_rgba8,fill_rgba8_bytes,i8_dot,i8_mv,over_mask_rgba8,over_rgba8,over_solid_mask_rgba8,over_solid_rgba8}` on `linux-x86_64`; `neon=644` with `6/6` `_pion_simd_*` exports on `macos-arm64`), with `0` FMA instructions across `pdf-worker.wasm`, `folio-cli` (`linux-x86_64`), and `folio-cli` + runtime (`macos-arm64`).

---

## 3. Wasm32 Binary Size, Startup Breakdown & W1 18-Cell (`linux-x86_64`, `Node v24.14.1`)

### 3.1 `pdf-worker.wasm` Size Ledger (`Binaryen 125 -Oz`)

- SHA-256: `d2c9695ff52e9d8b0e27bde08c5d44114c3b5d1f279bf6b410baf80eb6c75c07`

| Metric | Folio `fbab9744` | Frozen Rust (`ci-pdf-worker.wasm`) | Ratio (Folio / Rust) |
| --- | ---: | ---: | ---: |
| Raw `.wasm` | `2,048,336 B` (`1.95 MiB`) | `3,101,793 B` (`2.96 MiB`) | **`0.6604x`** (`-1,053,457 B`) |
| GNU `gzip -9nc` | `1,038,852 B` (`1014.5 KiB`) | `1,489,246 B` (`1454.3 KiB`) | **`0.6976x`** |
| `brotli -q 11` (CLI / Node zlib) | `900,526 B` (`879.4 KiB`) / `900,235 B` | `1,243,890 B` (`1214.7 KiB`) | **`0.7240x`** (CLI) |
| Code section | `984,148 B` (`1,447` fns) | `1,916,695 B` (`4,084` fns) | **`0.5135x`** |
| Data section | `1,059,756 B` (`93` active / `93` total) | `1,178,033 B` (`1,451` segs) | **`0.8996x`** |
| Wasm Imports / Exports | `0` imports / `11` exports | `0` imports (WASM-only) | `0` imports |

### 3.2 Startup Breakdown (`vector_paths p0@256`, 2 warmup + 20 rounds, pinned CPU)

| Mode | Phase | Folio (ms) | Rust (ms) | Ratio (Folio / Rust) |
| --- | --- | ---: | ---: | ---: |
| `default` (Liftoff + TurboFan) | `compile` | `5.368` | `9.280` | **`0.5785x`** |
| `default` | `instantiate` | `0.437` | `0.525` | **`0.8324x`** |
| `default` | `compile + instantiate` | `5.817` | `9.850` | **`0.5906x`** |
| `default` | `open` | `2.386` | `1.539` | `1.5508x` |
| `default` | `cold0` | `8.099` | `22.318` | **`0.3629x`** |
| `default` | `warm` steady | `0.534` | `0.578` | **`0.9236x`** |
| `--no-liftoff` | `compile` | `5.678` | `9.281` | **`0.6118x`** |
| `--no-liftoff` | `instantiate` | `1.134` | `0.895` | `1.2667x` |
| `--no-liftoff` | `compile + instantiate` | `6.828` | `10.191` | **`0.6700x`** |
| `--no-liftoff` | `open` | `99.573` | `49.426` | `2.0146x` |
| `--no-liftoff` | `cold0` | `241.952` | `295.582` | **`0.8186x`** |
| `--no-liftoff` | `warm` steady | `0.263` | `0.345` | **`0.7629x`** |

### 3.3 W1 18-Cell Paired Gate Summary (`iter=2..7`, `steady_start_iter = 2`)

- `load1` during measure: `5.31–6.27` (med `5.70`, `default`), `4.51–8.02` (med `5.70`, `--no-liftoff`).
- Track AC baseline (`2faf2bf3 @ 6057c1ee`) 18-cell steady geomean: `0.6691x` (`default`) / `0.4009x` (`--no-liftoff`).

| Metric (sum across 15 doc×px or 18 cells) | `default` Folio vs Rust (Ratio) | `--no-liftoff` Folio vs Rust (Ratio) |
| --- | --- | --- |
| `compile` | `79.708 ms` (`0.6016x`) | `85.508 ms` (`0.5851x`) |
| `instantiate` | `6.712 ms` (`0.7941x`) | `16.099 ms` (`1.2246x`) |
| `Open` | `36.451 ms` (`1.5788x`) | `1468.179 ms` (`1.8833x`) |
| `Copy in` / `Copy out` | `14.521 ms` (`3.4681x`) / `453.483 ms` (`1.3942x`) | `424.494 ms` (`7.1431x`) / `414.230 ms` (`1.2166x`) |
| Cold `render0` sum (18 cell medians) | `725.292 vs 1024.246 ms` (**`0.7081x`**) | `4182.418 vs 4980.376 ms` (**`0.8398x`**) |
| Steady render sum (18 cell medians, `iter=2..7`) | `163.076 vs 215.113 ms` (**`0.7581x`**) | `154.725 vs 248.280 ms` (**`0.6232x`**) |
| **18-Cell Steady Geomean (`iter=2..7`)** | **`0.6317x`** (`-5.59%` vs Track AC `0.6691x`) | **`0.4000x`** (`-0.22%` vs Track AC `0.4009x`) |
| Process CPU | `3318.106 ms` (**`0.8483x`**) | `8619.282 ms` (**`0.9641x`**) |
| Linear Memory (`256 / 1024 / 4096`, MiB) | `vector`: `5.7 / 9.4 / 67.9` vs `4.9 / 12.9 / 118.9`; `page-geometry`: `2.2 / 4.4 / 16.7` vs `3.1 / 7.9 / 31.8` | Identical (`5.7/9.4/67.9`, `2.2/4.4/16.7`) |

<details>
<summary>W1 18-Cell Per-Cell Breakdown (<code>iter=2..7</code>, <code>default</code> &amp; <code>--no-liftoff</code>)</summary>

| Cell | `default` Folio med (ms) | `default` Rust med (ms) | `default` Ratio [95% CI] | `--no-liftoff` Folio med (ms) | `--no-liftoff` Rust med (ms) | `--no-liftoff` Ratio [95% CI] |
| --- | ---: | ---: | --- | ---: | ---: | --- |
| `cropbox_rotate_2page p0@256` | 0.257 | 0.390 | 0.6479x [0.5449, 0.7703] | 0.130 | 0.184 | 0.7140x [0.5304, 0.9611] |
| `cropbox_rotate_2page p0@1024` | 0.701 | 1.942 | 0.4820x [0.2380, 0.9759] | 0.403 | 1.664 | 0.2516x [0.1972, 0.3209] |
| `cropbox_rotate_2page p0@4096` | 1.839 | 3.558 | 0.5541x [0.2113, 1.4525] | 0.717 | 3.523 | 0.1958x [0.1708, 0.2244] |
| `cropbox_rotate_2page p1@256` | 0.060 | 0.162 | 0.3743x [0.3406, 0.4113] | 0.030 | 0.096 | 0.3768x [0.2348, 0.6047] |
| `cropbox_rotate_2page p1@1024` | 0.637 | 1.003 | 0.9352x [0.3300, 2.6499] | 0.172 | 1.257 | 0.1593x [0.0886, 0.2861] |
| `cropbox_rotate_2page p1@4096` | 0.807 | 3.219 | 0.2290x [0.1134, 0.4627] | 0.277 | 2.471 | 0.1205x [0.0956, 0.1519] |
| `integration_coat_of_arms p0@256` | 15.620 | 13.653 | 1.1727x [1.0841, 1.2686] | 15.422 | 14.062 | 1.0972x [1.0001, 1.2037] |
| `integration_coat_of_arms p0@1024` | 26.394 | 22.009 | 1.1888x [1.0702, 1.3205] | 29.578 | 25.404 | 1.2200x [0.9161, 1.6248] |
| `integration_coat_of_arms p0@4096` | 73.995 | 83.203 | 0.8986x [0.8556, 0.9437] | 81.261 | 104.365 | 0.7918x [0.7678, 0.8166] |
| `page_rotation_90 p0@256` | 0.289 | 0.454 | 0.6391x [0.5571, 0.7332] | 0.194 | 0.245 | 0.7181x [0.4996, 1.0324] |
| `page_rotation_90 p0@1024` | 0.997 | 1.999 | 0.4375x [0.1484, 1.2899] | 0.562 | 2.144 | 0.2711x [0.2460, 0.2987] |
| `page_rotation_90 p0@4096` | 4.792 | 12.634 | 0.4203x [0.3304, 0.5347] | 2.437 | 12.544 | 0.1987x [0.1661, 0.2376] |
| `path_rendering_16 p0@256` | 9.396 | 2.512 | 2.2451x [0.9012, 5.5934] | 1.129 | 1.505 | 0.7363x [0.6431, 0.8429] |
| `path_rendering_16 p0@1024` | 4.830 | 5.158 | 0.9010x [0.6382, 1.2719] | 1.992 | 4.351 | 0.4780x [0.4189, 0.5454] |
| `path_rendering_16 p0@4096` | 14.025 | 37.474 | 0.3735x [0.3390, 0.4116] | 13.618 | 48.213 | 0.2887x [0.2657, 0.3137] |
| `vector_paths p0@256` | 0.461 | 0.573 | 1.1224x [0.4564, 2.7601] | 0.249 | 0.336 | 0.8007x [0.4625, 1.3860] |
| `vector_paths p0@1024` | 1.523 | 5.660 | 0.4791x [0.2231, 1.0289] | 0.841 | 2.980 | 0.2950x [0.2289, 0.3801] |
| `vector_paths p0@4096` | 6.453 | 19.509 | 0.3093x [0.2769, 0.3454] | 5.713 | 22.936 | 0.2742x [0.1872, 0.4015] |

</details>

---

## 4. 313 Custom Wasm32 Memory & `--no-liftoff` Steady Gate (`linux-x86_64`, `Node v24.14.1`)

- Dataset: `319` custom PDFs in `hayro` corpus (`313` valid inputs including `5` expected `partial:unsupported` that return non-ok in worker ABI; `308/308` ok inputs produce `0` diff lines against `ci-pdf-worker.wasm` at `@256` and `@1024`).

### 4.1 Linear Memory Footprint (Cold / `default` V8)

| Resolution | Scope | `Folio <= Rust` | Total Pages / MiB (Folio vs Rust) | Median MiB | Memory Geomean |
| --- | --- | ---: | --- | ---: | ---: |
| `@256px` | All `313` (`+5` partial) | `292 / 313` | `15,777p (986.1 MiB)` vs `20,575p (1,285.9 MiB)` | `2.25 vs 3.38 MiB` | **`0.7482x`** |
| `@256px` | `308` ok | `289 / 308` | `14,379p (898.7 MiB)` vs `19,204p (1,200.2 MiB)` | `2.25 vs 3.38 MiB` | **`0.7455x`** |
| `@1024px` | All `313` (`+5` partial) | `310 / 313` | `32,398p (2,024.9 MiB)` vs `56,277p (3,517.3 MiB)` | `5.88 vs 10.12 MiB` | **`0.6196x`** |
| `@1024px` | `308` ok | `306 / 308` | `30,952p (1,934.5 MiB)` vs `54,664p (3,416.5 MiB)` | `5.88 vs 10.16 MiB` | **`0.6196x`** |

- Track AC (`2faf2bf3 @ 6057c1ee`) comparison: `@256px` `295/313 <= Rust` (`-23.59%`), `@1024px` `308/313 <= Rust` (`-42.39%`); `--no-liftoff` steady `@256px` `0.9247x` (`159/308` faster) / `@1024px` `0.6655x` (`218/308` faster).
- All `Folio > Rust` memory outliers:
  - **`@256px` (all 21)**: `tile_clamp_bug.pdf` (`249p` vs `145p`, `+104p`), `flate_predictor_bpc_1.pdf` (`partial:unsupported`, `1185p` vs `1142p`, `+43p`), `stream_jpx_3.pdf` (`135p` vs `103p`, `+32p`), `pattern_shading_type2_many.pdf` (`87p` vs `63p`, `+24p`), `pdftc_100k_1071.pdf` (`113p` vs `91p`, `+22p`), `pdftc_900k_1016_page_3.pdf` (`111p` vs `90p`, `+21p`), `pdftc_900k_0584_page_1.pdf` (`101p` vs `82p`, `+19p`), `pdftc_900k_0007_page_4.pdf` (`81p` vs `64p`, `+17p`), `pdftc_900k_0319_page_1.pdf` (`192p` vs `179p`, `+13p`), `integration_diagram.pdf` (`70p` vs `57p`, `+13p`), `integration_coat_of_arms.pdf` (`91p` vs `79p`, `+12p`), `fonts_type1_latex.pdf` (`101p` vs `90p`, `+11p`), `issue968.pdf` (`partial:unsupported`, `81p` vs `74p`, `+7p`), `image_inline_6.pdf` (`81p` vs `75p`, `+6p`), `pdftc_900k_0974_page_1.pdf` (`69p` vs `65p`, `+4p`), `andler-optimal-lot-size.pdf` (`54p` vs `51p`, `+3p`), `pdftc_100k_1731.pdf` (`88p` vs `86p`, `+2p`), `pdftc_900k_0240_page_2.pdf` (`81p` vs `79p`, `+2p`), `stream_jpx_1.pdf` (`63p` vs `61p`, `+2p`), `font_cid_7.pdf` (`54p` vs `52p`, `+2p`), `pdftc_100k_1894.pdf` (`54p` vs `53p`, `+1p`).
  - **`@1024px` (all 3)**: `tile_clamp_bug.pdf` (`403p` vs `346p`, `+57p`), `flate_predictor_bpc_1.pdf` (`partial:unsupported`, `1185p` vs `1142p`, `+43p`), `pdftc_900k_0907.pdf` (`267p` vs `238p`, `+29p`).

### 4.2 Steady Render Time (`308/308` ok, `default` & `--no-liftoff`)

| Mode & Resolution | Cold Sum (Folio vs Rust) | Steady Sum (Folio vs Rust) | Steady Geomean | W / T / L (±5%) | Faster (`< 1.0x`) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `default @256px` | `12,926.0 vs 15,582.3 ms` (**`0.8295x`**) | `2,945.0 vs 3,098.8 ms` (**`0.9504x`**) | **`0.8555x`** | `179 / 21 / 108` | `191 / 308` |
| `default @1024px` | `35,652.2 vs 43,524.5 ms` (**`0.8191x`**) | `15,604.4 vs 17,684.2 ms` (**`0.8824x`**) | **`0.6924x`** | `205 / 23 / 80` | `217 / 308` |
| `--no-liftoff @256px` | `148,990.2 vs 157,608.0 ms` (**`0.9453x`**) | `2,093.0 vs 2,056.5 ms` (`1.0178x`) | **`0.8508x`** | `160 / 27 / 121` | `175 / 308` |
| `--no-liftoff @1024px` | `175,682.6 vs 188,316.0 ms` (**`0.9329x`**) | `15,570.9 vs 19,951.0 ms` (**`0.7805x`**) | **`0.5910x`** | `229 / 19 / 60` | `242 / 308` |

---

## 5. Native `x86_64` & `arm64` 46-Scenario Paired Gate (+ `image_ccit_4`)

- Both architectures recorded **`34/46` Exact** pixel-identical renders vs `folio-rust-oracle-o3` (`12` FMA/O3 precision diffs) and **`0/47` pixel differences between Linux and Mac Folio builds**.
- **47th cell (`image_ccit_4 p0@1024`) SHA-256 verification**: `791×1023` (`bbox 433b0000 43720000`), RGBA SHA-256 `22eb367844b5f69bd7cc765797876b247a375c42b66c264ea13a6ea7a14bb509` (`ok`) across **all 4 binaries** (`linux-x86_64` Folio, `linux-x86_64` Rust `-O3`, `macos-arm64` Folio, `macos-arm64` Rust `-O3`).
- **Track AC baseline (`2faf2bf3 @ 6057c1ee`) comparison**:
  - `linux-x86_64`: 46-cell geomean `1.0079x` vs Track AC `1.0845x` (`-7.06%`), `Exact 34` geomean `0.9800x` vs Track AC `1.0546x` (`-7.07%`), All 46 sum `0.5255x` vs `0.6189x`.
  - `macos-arm64`: 46-cell geomean `1.2530x` *(under concurrent load `25.50 / 29.11 / 26.72`)* vs Track AC `1.3762x`, `Exact 34` geomean `1.2028x` vs Track AC `1.3477x`, All 46 sum `0.8115x` vs `1.0699x`, `image_ccit_4 p0@1024` `1.3991x` *(loaded)* vs Track AC `1.7988x`.

| Platform | Subset | Steady Geomean | Cold Geomean | Steady Sum (Folio vs Rust) | `<= 1.00x` | W / T / L (±5%) | W / T / L (strict 95% CI) |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `linux-x86_64` | **All 46** | `1.0079x` | `0.8439x` | `1,262.23 vs 2,401.75 ms` (**`0.5255x`**) | `20 / 46` | `18 / 7 / 21` | `17 / 7 / 22` |
| `linux-x86_64` | **Exact 34** | **`0.9800x`** | `0.8584x` | `367.26 vs 309.67 ms` (`1.1860x`) | `16 / 34` | `14 / 6 / 14` | `13 / 6 / 15` |
| `linux-x86_64` | Diff 12 | `1.0913x` | `0.8041x` | `894.97 vs 2,092.07 ms` (**`0.4278x`**) | `4 / 12` | `4 / 1 / 7` | `4 / 1 / 7` |
| `linux-x86_64` | `image_ccit_4 p0@1024` (extra) | `2.0363x` `[1.7495, 2.3702]` | `1.0361x` `[0.8612, 1.2466]` | `14.159 vs 6.615 ms` (cold `15.074 vs 14.339`) | `0 / 1` | — | Loss |
| `macos-arm64` *(loaded)* | **All 46** | `1.2530x` | `1.0797x` | `1,894.49 vs 2,334.45 ms` (**`0.8115x`**) | `14 / 46` | `13 / 1 / 32` | `7 / 10 / 29` |
| `macos-arm64` *(loaded)* | **Exact 34** | `1.2028x` | `1.0642x` | `175.82 vs 108.60 ms` (`1.6190x`) | `11 / 34` | `11 / 0 / 23` | `6 / 7 / 21` |
| `macos-arm64` *(loaded)* | Diff 12 | `1.4068x` | `1.1248x` | `1,718.67 vs 2,225.86 ms` (**`0.7721x`**) | `3 / 12` | `2 / 1 / 9` | `1 / 3 / 8` |
| `macos-arm64` *(loaded)* | `image_ccit_4 p0@1024` (extra) | `1.3991x` `[0.4437, 4.4121]` | `2.1759x` `[0.9568, 4.9483]` | `19.798 vs 13.477 ms` (cold `23.109 vs 12.621`) | `0 / 1` | — | Tie (wide CI) |

- **Top 10 Slowest `Exact 34` (Same-Output) Scenarios**:
  - **`linux-x86_64`**:
    1. `image_ccit_3 p0@1024`: `2.9242x [1.8878, 4.5296]` (`22.250 vs 7.654 ms`)
    2. `integration_coat_of_arms p0@256`: `2.4979x [2.2877, 2.7275]` (`28.357 vs 11.640 ms`)
    3. `image_jbig2_2 p0@1024`: `2.1684x [1.5065, 3.1213]` (`57.446 vs 25.174 ms`)
    4. `pattern_shading_type2_many p0@1024`: `2.1534x [1.3550, 3.4221]` (`60.774 vs 31.965 ms`)
    5. `image_jbig2_crash p0@1024`: `1.8632x [1.4491, 2.3956]` (`28.246 vs 14.927 ms`)
    6. `stream_jpx_1 p2@1024`: `1.8006x [1.0968, 2.9560]` (`21.871 vs 10.944 ms`)
    7. `path_rendering_16 p0@256`: `1.6415x [1.3693, 1.9677]` (`0.760 vs 0.469 ms`)
    8. `pdfjs_ccitt_EndOfBlock_false p0@1024`: `1.6335x [1.5665, 1.7033]` (`3.309 vs 2.015 ms`)
    9. `pattern_tiling_nested p0@1024`: `1.4360x [1.2919, 1.5963]` (`8.512 vs 5.956 ms`)
    10. `font_type1_10 p0@1024`: `1.3766x [1.2556, 1.5092]` (`11.649 vs 8.847 ms`)
  - **`macos-arm64` *(loaded)***:
    1. `font_type1_10 p0@1024`: `2.3374x [2.0799, 2.6268]` (`7.722 vs 3.194 ms`)
    2. `integration_coat_of_arms p0@256`: `2.3291x [2.0203, 2.6850]` (`10.659 vs 4.806 ms`)
    3. `pattern_shading_type2_many p0@1024`: `2.2790x [1.9173, 2.7089]` (`17.867 vs 7.559 ms`)
    4. `stream_jpx_1 p2@1024`: `2.1541x [1.5557, 2.9829]` (`8.024 vs 4.172 ms`)
    5. `pdfjs_alphatrans p0@1024`: `2.0285x [1.4916, 2.7588]` (`2.021 vs 1.078 ms`)
    6. `image_ccit_3 p0@1024`: `2.0191x [1.8177, 2.2428]` (`8.151 vs 4.102 ms`)
    7. `path_rendering_16 p0@256`: `1.8539x [1.6656, 2.0635]` (`0.535 vs 0.312 ms`)
    8. `pdfjs_freeculture p1@1024`: `1.8391x [1.6562, 2.0422]` (`19.795 vs 9.758 ms`)
    9. `pattern_tiling_nested p0@1024`: `1.8169x [1.1099, 2.9742]` (`12.429 vs 6.536 ms`)
    10. `image_jbig2_2 p0@1024`: `1.7977x [1.3173, 2.4532]` (`30.024 vs 18.474 ms`)

<details>
<summary>Full 46 + 1 Paired Native Steady Table (<code>linux-x86_64</code> &amp; <code>macos-arm64</code>)</summary>

| Scenario | Parity | Linux Folio (ms) | Linux Rust (ms) | Linux Ratio [95% CI] | Mac Folio (ms) | Mac Rust (ms) | Mac Ratio [95% CI] |
| --- | --- | ---: | ---: | --- | ---: | ---: | --- |
| `corpus_0004641 p43@1024` | Diff (O3/FMA) | 79.184 | 52.401 | 1.5232x [1.3675, 1.6965] | 155.172 | 59.026 | 2.3294x [1.7453, 3.1089] |
| `cropbox_rotate_2page p1@256` | Exact | 0.020 | 0.062 | 0.3759x [0.2529, 0.5587] | 0.021 | 0.028 | 0.7454x [0.5292, 1.0499] |
| `cropbox_rotate_2page p1@1024` | Exact | 0.763 | 1.390 | 0.5379x [0.4863, 0.5950] | 0.154 | 0.209 | 0.6175x [0.4554, 0.8372] |
| `cropbox_rotate_2page p1@4096` | Exact | 1.698 | 3.358 | 0.4950x [0.4658, 0.5260] | 0.181 | 0.529 | 0.3747x [0.2848, 0.4932] |
| `encrypted_aes_256 p0@1024` | Exact | 1.863 | 3.174 | 0.5970x [0.5385, 0.6619] | 0.763 | 1.190 | 0.7705x [0.3723, 1.5945] |
| `font_cid_2 p0@1024` | Exact | 1.632 | 2.536 | 0.6520x [0.6232, 0.6821] | 0.483 | 0.733 | 0.6619x [0.5828, 0.7519] |
| `font_truetype_7 p1@1024` | Exact | 8.527 | 6.923 | 1.2452x [1.1885, 1.3045] | 5.886 | 3.750 | 1.5695x [1.4896, 1.6537] |
| `font_type1_10 p0@1024` | Exact | 11.649 | 8.847 | 1.3766x [1.2556, 1.5092] | 7.722 | 3.194 | 2.3374x [2.0799, 2.6268] |
| `font_type1_cff_5 p0@1024` | Exact | 4.791 | 4.641 | 1.0496x [1.0033, 1.0980] | 2.857 | 1.699 | 1.6275x [1.4416, 1.8375] |
| `font_type3_filled_glyphs p0@1024` | Diff (O3/FMA) | 13.357 | 14.210 | 0.9300x [0.9012, 0.9597] | 14.043 | 11.954 | 1.2270x [1.0963, 1.3732] |
| `font_vertical p0@1024` | Diff (O3/FMA) | 5.539 | 2.548 | 2.1375x [2.0128, 2.2699] | 4.258 | 1.666 | 2.2685x [1.7625, 2.9198] |
| `fonts_type1_latex p0@1024` | Exact | 13.194 | 10.102 | 1.2962x [1.1732, 1.4321] | 8.972 | 7.472 | 1.2646x [1.1464, 1.3950] |
| `image_ccit_3 p0@1024` | Exact | 22.250 | 7.654 | 2.9242x [1.8878, 4.5296] | 8.151 | 4.102 | 2.0191x [1.8177, 2.2428] |
| `image_cmyk_icc_jpg p0@1024` | Diff (O3/FMA) | 5.965 | 16.648 | 0.3576x [0.3510, 0.3644] | 4.056 | 10.195 | 0.4192x [0.3796, 0.4630] |
| `image_jbig2_2 p0@1024` | Exact | 57.446 | 25.174 | 2.1684x [1.5065, 3.1213] | 30.024 | 18.474 | 1.7977x [1.3173, 2.4532] |
| `image_jbig2_crash p0@1024` | Exact | 28.246 | 14.927 | 1.8632x [1.4491, 2.3956] | 13.356 | 8.944 | 1.4928x [1.4299, 1.5584] |
| `image_rgb8_jpg p0@1024` | Exact | 4.857 | 4.945 | 0.8314x [0.6828, 1.0123] | 1.562 | 1.259 | 1.1953x [1.0175, 1.4041] |
| `image_rgba8_icc p0@1024` | Exact | 8.757 | 8.484 | 1.0079x [0.8721, 1.1649] | 2.392 | 1.732 | 1.4807x [1.1917, 1.8397] |
| `integration_coat_of_arms p0@256` | Exact | 28.357 | 11.640 | 2.4979x [2.2877, 2.7275] | 10.659 | 4.806 | 2.3291x [2.0203, 2.6850] |
| `integration_coat_of_arms p0@1024` | Diff (O3/FMA) | 27.961 | 11.286 | 2.3850x [2.0620, 2.7585] | 20.005 | 7.033 | 2.8671x [2.4037, 3.4199] |
| `integration_coat_of_arms p0@4096` | Diff (O3/FMA) | 98.177 | 93.246 | 1.0425x [0.9778, 1.1116] | 62.945 | 29.891 | 2.1720x [1.7127, 2.7544] |
| `mask_luminosity p0@1024` | Exact | 5.439 | 10.751 | 0.4486x [0.3682, 0.5466] | 1.662 | 2.956 | 0.5779x [0.4635, 0.7207] |
| `page_rotation_90 p0@256` | Exact | 0.138 | 0.139 | 0.9932x [0.8734, 1.1293] | 0.116 | 0.080 | 1.6754x [1.1845, 2.3698] |
| `page_rotation_90 p0@1024` | Diff (O3/FMA) | 1.500 | 2.336 | 0.6380x [0.5965, 0.6824] | 0.451 | 0.438 | 1.0582x [0.9977, 1.1225] |
| `page_rotation_90 p0@4096` | Exact | 8.002 | 19.107 | 0.4133x [0.3908, 0.4372] | 1.122 | 1.498 | 0.7569x [0.5537, 1.0347] |
| `path_rendering_16 p0@256` | Exact | 0.760 | 0.469 | 1.6415x [1.3693, 1.9677] | 0.535 | 0.312 | 1.8539x [1.6656, 2.0635] |
| `path_rendering_16 p0@1024` | Exact | 2.600 | 3.274 | 0.8128x [0.7855, 0.8410] | 0.905 | 0.727 | 1.2220x [0.9656, 1.5466] |
| `path_rendering_16 p0@4096` | Exact | 25.133 | 70.829 | 0.3940x [0.3028, 0.5125] | 7.990 | 6.161 | 1.3089x [1.1543, 1.4843] |
| `pattern_shading_type2_many p0@1024` | Exact | 60.774 | 31.965 | 2.1534x [1.3550, 3.4221] | 17.867 | 7.559 | 2.2790x [1.9173, 2.7089] |
| `pattern_shading_type6_2 p0@1024` | Diff (O3/FMA) | 600.300 | 1859.666 | 0.2909x [0.2121, 0.3988] | 1403.793 | 2077.036 | 0.5103x [0.2060, 1.2642] |
| `pattern_tiling_nested p0@1024` | Exact | 8.512 | 5.956 | 1.4360x [1.2919, 1.5963] | 12.429 | 6.536 | 1.8169x [1.1099, 2.9742] |
| `pdfjs_alphatrans p0@1024` | Exact | 7.877 | 7.177 | 1.0407x [0.7645, 1.4166] | 2.021 | 1.078 | 2.0285x [1.4916, 2.7588] |
| `pdfjs_arabiccidtruetype p0@1024` | Exact | 3.677 | 3.730 | 1.0005x [0.9687, 1.0334] | 2.569 | 1.466 | 1.7248x [1.4717, 2.0214] |
| `pdfjs_ccitt_EndOfBlock_false p0@1024` | Exact | 3.309 | 2.015 | 1.6335x [1.5665, 1.7033] | 0.917 | 0.864 | 1.0840x [0.9640, 1.2190] |
| `pdfjs_cid_cff p0@1024` | Exact | 1.823 | 3.241 | 0.5682x [0.5370, 0.6013] | 0.551 | 0.627 | 0.8596x [0.7382, 1.0009] |
| `pdfjs_cmykjpeg p0@1024` | Diff (O3/FMA) | 3.716 | 3.031 | 1.2221x [1.1685, 1.2782] | 2.309 | 0.955 | 2.5158x [2.2773, 2.7793] |
| `pdfjs_freeculture p1@1024` | Exact | 6.591 | 6.565 | 0.9924x [0.9324, 1.0563] | 19.795 | 9.758 | 1.8391x [1.6562, 2.0422] |
| `pdfjs_simpletype3font p0@1024` | Exact | 1.307 | 2.569 | 0.5067x [0.4742, 0.5414] | 0.169 | 0.506 | 0.2579x [0.1179, 0.5641] |
| `resvg_masking_mask_with_image p0@1024` | Exact | 8.631 | 10.539 | 0.7863x [0.6479, 0.9544] | 1.728 | 3.251 | 0.5407x [0.4547, 0.6430] |
| `stream_jpx_1 p2@1024` | Exact | 21.871 | 10.944 | 1.8006x [1.0968, 2.9560] | 8.024 | 4.172 | 2.1541x [1.5557, 2.9829] |
| `stream_jpx_5 p0@1024` | Diff (O3/FMA) | 44.187 | 24.825 | 1.7955x [1.6750, 1.9246] | 46.930 | 24.243 | 1.8968x [1.5847, 2.2703] |
| `text_standard14 p0@1024` | Exact | 5.415 | 4.933 | 1.1074x [1.0596, 1.1573] | 3.225 | 1.931 | 1.6908x [1.4912, 1.9171] |
| `vector_paths p0@256` | Exact | 0.241 | 0.205 | 1.2407x [1.0742, 1.4329] | 0.147 | 0.110 | 1.3963x [1.0506, 1.8559] |
| `vector_paths p0@1024` | Diff (O3/FMA) | 1.794 | 0.830 | 2.2076x [2.0628, 2.3626] | 0.666 | 0.693 | 0.9726x [0.8574, 1.1033] |
| `vector_paths p0@4096` | Diff (O3/FMA) | 13.292 | 11.046 | 1.1792x [1.1129, 1.2495] | 4.042 | 2.728 | 1.4165x [1.2384, 1.6203] |
| `xref_invalid_offsets p0@1024` | Exact | 1.111 | 1.407 | 0.7913x [0.7474, 0.8377] | 0.860 | 0.885 | 0.9377x [0.5935, 1.4816] |
| `image_ccit_4 p0@1024` | Exact (extra) | 14.159 | 6.615 | 2.0363x [1.7495, 2.3702] | 19.798 | 13.477 | 1.3991x [0.4437, 4.4121] |

</details>

---

## 6. `apple-m5-max` (`macos-arm64`) `folio_prof` 9-Cell Hotspot Attribution (`cpu,alloc` + `rc`)

- Built clean with `pion@fbab9744` (`pionc build --release --profile=cpu,alloc` / `--profile=rc`), no runtime ABI errors.
- 9-cell aggregate totals: `1,885` CPU samples (`1,264` user / `67.1%`, of which `folio_cli::sha_block` = `375` samples, leaving `889` ex-`sha_block` render/parse user samples), `127.25 MB` managed allocs, `5,978.45 MB` backing allocs, `19,277,166` RC ops (`7,726,775` inc / `9,638,556` dec / `1,911,826` destroy / `9` atomic).

| Cell | Clean Med | `cpu_ms` | Ex-`sha_block` / User / Total | Managed / Backing | RC (inc / dec / dest) | Top User CPU Hotspots (ex-`sha_block`) | Top RC Sites |
| --- | ---: | ---: | --- | --- | --- | --- | --- |
| `pattern_tiling_nested p0@1024` | 3.69 ms | 80.9 ms | 15/20/34 (sha=5) | 1.87 / 76.67 MB | 42k / 75k / 34k | `ImagePaint::fill_bilinear_skew_repeat_unmasked` (60.0%), `bilinear_blend_4` (33.3%), `strip_tile_flush` (6.7%) | `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 13k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 13k) |
| `image_rgb8_jpg p0@1024` | 1.55 ms | 570.5 ms | 152/157/210 (sha=5) | 12.27 / 1804.27 MB | 1671k / 1878k / 207k | `fill_axis_nearest_unmasked` (30.9%), `fill_axis_nearest_same_row` (16.4%), `rgb_row` (12.5%) | `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 290k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 290k) |
| `mask_luminosity p0@1024` | 1.57 ms | 43.6 ms | 2/7/16 (sha=5) | 0.99 / 161.29 MB | 125k / 141k / 16k | `Tiles::make_tiles` (50.0%), `composite_alpha_normal_impl` (50.0%) | `Bucketer::ensure_row_layers` (`packages/sparse_strip/src/util.pion:420` 17k), `fine_rasterize` (`packages/sparse_strip/src/fine.pion:233` 16k) |
| `image_ccit_3 p0@1024` | 6.77 ms | 122.8 ms | 32/35/38 (sha=3) | 0.48 / 91.64 MB | 188k / 196k / 8k | `horizontal_gray_row` (31.2%), `vertical_row` (28.1%), `fill_axis_nearest_unmasked` (15.6%) | `decode_group4_rows` (`packages/ccitt/src/lines.pion:649` 202k), `decode_group4_rows` (`packages/ccitt/src/lines.pion:649` 40k) |
| `image_cmyk_icc_jpg p0@1024` | 3.65 ms | 82.6 ms | 12/22/30 (sha=10) | 0.64 / 124.51 MB | 73k / 85k / 11k | `eval_lut4_17_tri` (33.3%), `prepare_image_at_resolution` (16.7%), `decode_baseline_block` (16.7%) | `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 12k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 12k) |
| `font_type1_10 p0@1024` | 7.27 ms | 175.1 ms | 41/47/84 (sha=6) | 59.00 / 126.53 MB | 2885k / 3654k / 769k | `source_over_masked` (14.6%), `ImagePaint::fill_axis_tint_nearest` (12.2%), `gr_draw_line` (7.3%) | `CffHinter::hint` (`packages/folio_font/src/cff_hint.pion:702` 322k), `ProgCsSink::curve_to` (`packages/folio_font/src/charstring.pion:200` 272k) |
| `corpus_0004641 p43@1024` | 46.20 ms | 786.3 ms | 359/377/468 (sha=18) | 35.19 / 1175.59 MB | 903k / 1490k / 587k | `store_tile_component` (28.7%), `horizontal_rgb_row` (25.3%), `inverse_h_rows` (9.5%) | `decode_and_reconstruct` (`packages/jpeg2000/src/bitplane.pion:881` 159k), `decode_and_reconstruct` (`packages/jpeg2000/src/bitplane.pion:881` 134k) |
| `integration_coat_of_arms p0@4096` | 60.82 ms | 1276.3 ms | 274/519/796 (sha=245) | 10.86 / 1188.35 MB | 1379k / 1562k / 182k | `strip_accum_row_finite` (24.5%), `strip_tile_flush` (21.2%), `strip_render` (17.9%) | `Tiles::sort_tiles` (`packages/sparse_strip/src/tile.pion:269` 274k), `Flattener::curve_to` (`packages/sparse_strip/src/flatten.pion:408` 197k) |
| `path_rendering_16 p0@4096` | 6.71 ms | 389.1 ms | 2/80/209 (sha=78) | 5.94 / 1229.60 MB | 461k / 559k / 98k | `ContentParser::nums_base` (50.0%), `ContentParser::read_instruction` (50.0%) | `ClipContext::path_ref` (`packages/sparse_strip/src/clip.pion:347` 88k), `StripGenerator::fill_rect_transformed` (`packages/sparse_strip/src/generator.pion:257` 76k) |

### 6.1 Top 15 Aggregate User CPU Hotspots (ex-`sha_block`, mean share across 9 cells)

| Rank | Function | Package & Location | Mean Share (9 cells) | Max Cell Share | Cells Present | Raw User Samples |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:1285` | 6.67% | 60.00% | 1/9 | 9 |
| 2 | `ContentParser::read_instruction` | `folio_syntax` `packages/folio_syntax/src/content.pion:445` | 5.96% | 50.00% | 2/9 | 11 |
| 3 | `Tiles::make_tiles` | `sparse_strip` `packages/sparse_strip/src/tile.pion:320` | 5.72% | 50.00% | 2/9 | 5 |
| 4 | `composite_alpha_normal_impl` | `sparse_strip` `packages/sparse_strip/src/sampled_paint.pion:337` | 5.56% | 50.00% | 1/9 | 1 |
| 5 | `ContentParser::nums_base` | `folio_syntax` `packages/folio_syntax/src/content.pion:881` | 5.56% | 50.00% | 1/9 | 1 |
| 6 | `fill_axis_nearest_unmasked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:2007` | 5.17% | 30.92% | 2/9 | 52 |
| 7 | `bilinear_blend_4` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:873` | 3.70% | 33.33% | 1/9 | 5 |
| 8 | `eval_lut4_17_tri` | `icc` `packages/icc/src/clut.pion:2380` | 3.70% | 33.33% | 1/9 | 4 |
| 9 | `horizontal_gray_row` | `folio_render` `packages/folio_render/src/image_resample.pion:497` | 3.47% | 31.25% | 1/9 | 10 |
| 10 | `store_tile_component` | `jpeg2000` `packages/jpeg2000/src/tiles.pion:211` | 3.19% | 28.69% | 1/9 | 103 |
| 11 | `vertical_row` | `folio_render` `packages/folio_render/src/image_resample.pion:318` | 3.19% | 28.12% | 2/9 | 11 |
| 12 | `strip_tile_flush` | `sparse_strip` `packages/sparse_strip/src/strip.pion:211` | 3.17% | 21.17% | 3/9 | 60 |
| 13 | `strip_accum_row_finite` | `sparse_strip` `packages/sparse_strip/src/strip.pion:262` | 3.14% | 24.45% | 3/9 | 69 |
| 14 | `horizontal_rgb_row` | `folio_render` `packages/folio_render/src/image_resample.pion:615` | 2.82% | 25.35% | 1/9 | 91 |
| 15 | `strip_render` | `sparse_strip` `packages/sparse_strip/src/strip.pion:402` | 2.21% | 17.88% | 2/9 | 52 |

---

## 7. Reproducible Raw Archives (`AFK-surf/folio-corpus`)

All 10 raw `.tsv` / `.tsv.gz` archives are stored in private repository [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus) under `sha256/<sha256>` (indexed in `bench-artifacts.tsv`), keeping `packages/folio` in-repo fixtures at `+0 B`:

| Archive | Bytes | Description | SHA-256 | URI |
| --- | ---: | --- | --- | --- |
| `w4-fbab9744-w1-wasm-default.tsv.gz` | 47,609 | W1 18-cell paired Wasm32 `default` samples | `c6e0557227703f5d4c2e3be792b42b755b67996e91545af03227e0010862e826` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/c6e0557227703f5d4c2e3be792b42b755b67996e91545af03227e0010862e826` |
| `w4-fbab9744-w1-wasm-steady.tsv.gz` | 47,888 | W1 18-cell paired Wasm32 `--no-liftoff` samples | `ed039672e02d4c0915eeedf29993e0239d3777bcac388ab7f72325344d96afa6` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/ed039672e02d4c0915eeedf29993e0239d3777bcac388ab7f72325344d96afa6` |
| `w4-fbab9744-custom-mem.tsv.gz` | 17,464 | 313 custom Wasm32 `default` memory + timing | `34530c65e5b1a6d0c7ed43c0d248d7b1545c6503e0325b07760bb5ec0eb96991` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/34530c65e5b1a6d0c7ed43c0d248d7b1545c6503e0325b07760bb5ec0eb96991` |
| `w4-fbab9744-custom-steady.tsv.gz` | 17,950 | 313 custom Wasm32 `--no-liftoff` steady timing | `49ba566f9dc21e286eefa44bf8a6d82fe74d39e69953654493ffa2c518b88873` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/49ba566f9dc21e286eefa44bf8a6d82fe74d39e69953654493ffa2c518b88873` |
| `w4-fbab9744-linux-native46.tsv` | 7,304 | Linux `x86_64` 46-scenario parity SHA-256 ledger | `5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` |
| `w4-fbab9744-linux-samples.tsv.gz` | 15,934 | Linux `x86_64` 46-scenario raw paired timing samples | `54d89a08140d7a237bcae90e25cf432032e9be8af69acaf90639bb41da756854` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/54d89a08140d7a237bcae90e25cf432032e9be8af69acaf90639bb41da756854` |
| `w4-fbab9744-linux-ccit4.tsv.gz` | 493 | Linux `x86_64` `image_ccit_4 p0@1024` paired samples | `ddc67af8d31f1bdfdc5b47f1333716f3e713259fb363f51c709aef97b4c518e1` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/ddc67af8d31f1bdfdc5b47f1333716f3e713259fb363f51c709aef97b4c518e1` |
| `w4-fbab9744-mac-native46.tsv` | 7,304 | macOS `arm64` 46-scenario parity SHA-256 ledger | `cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` |
| `w4-fbab9744-mac-samples.tsv.gz` | 14,618 | macOS `arm64` 46-scenario raw paired timing samples | `8599315d2328bee4330e7ceb86d61033a271dfbc1f5e58577069b406866415bb` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/8599315d2328bee4330e7ceb86d61033a271dfbc1f5e58577069b406866415bb` |
| `w4-fbab9744-mac-ccit4.tsv.gz` | 513 | macOS `arm64` `image_ccit_4 p0@1024` paired samples | `916523c98b9239f8c72f8606476c14f06eb3ed390e67002e8d6c8cb4d3122df4` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/916523c98b9239f8c72f8606476c14f06eb3ed390e67002e8d6c8cb4d3122df4` |

Verification example (fetch via `gh api` or authenticated HTTPS into `/tmp/<hash>.gz`):

```sh
gh api repos/AFK-surf/folio-corpus/contents/sha256/<sha256> -H "Accept: application/vnd.github.raw" > /tmp/<hash>.gz
sha256sum /tmp/<hash>.gz
```
