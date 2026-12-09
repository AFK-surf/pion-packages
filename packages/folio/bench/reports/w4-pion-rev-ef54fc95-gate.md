# Folio Wave 4 Track AK Gate Report (`pion@ef54fc95`)

- **Target `PION_REV`**: `ef54fc95954638c42afe78b2afb64ce9aa32cca4` (`AFK-surf/pion#539` `simd_strip_line4` + `simd_strip_flush16`, `#537` Apple 16 MiB LVM, `#535` 16 KiB Apple slab refill, `#540` arm64 Mach-O fix, `#541`)
- **Repo Base & Changes**: `AFK-surf/pion-packages` `origin/main` @ `f16073f68e6333b06832f44f6310fd49add6f4dd` + `.github/workflows/ci.yml` (`PION_REV` + `pion_simd_strip_line4` / `pion_simd_strip_flush16` native SIMD symbol gate) + `packages/sparse_strip/src/strip.pion` (`-335` lines net: safe builtin `simd_strip_line4` & `simd_strip_flush16` wired into `strip_render`, deleted scalar `f32_signum` / `strip_pack_col_alphas` / `strip_tile_flush` / `strip_accum_row_finite` / `strip_accum_line_nonfinite`, and cached local `alphas.data` across tile flushes) + `packages/sparse_strip/strip_test.pion` (`6` boundary unit tests).
- **Compared Against**:
  - Previous Pion Gate: `fbab97443320ee0460e0c863b85a2e84b4666155` (`w4-pion-rev-fbab9744-gate.md`, `origin/main` @ `7e696765`)
  - Track AC Reference Baseline: `AFK-surf/pion-packages @ 2faf2bf3` with `PION_REV=6057c1ee`: W1 `default` `0.7759x [0.7616, 0.7904]` (18-cell geo `0.6691x`), W1 `--no-liftoff` `0.6511x [0.6450, 0.6574]` (18-cell geo `0.4009x`), Linux Native 46 geo `1.0845x` (`Exact 34` geo `1.0546x`), Mac Native 46 geo `1.3762x` (`Exact 34` geo `1.3477x`, `image_ccit_4 1.7988x`), `pdf-worker.wasm` `2,067 KB` raw / `903 KB` brotli-11.
  - Frozen Rust Oracle Baseline: `packages/folio/bench/rust-oracle` (`rust 1.95.0` / `Binaryen 125 -Oz`, `pdf-worker.wasm` `3,101,793 B` raw, SHA-256 `38c1d240db9f704a32169275089badbdea4e13dfac1a948a145b507bd7e6f6c4`).
- **Measurement Hosts**:
  - `linux-x86_64` (`AMD Ryzen 7 PRO 8845HS`, Node `v24.14.1` Wasm32 pinned to quietest core `taskset -c 8` + native AVX2 `--release`)
  - `macos-arm64` (`apple-m5-max`, native NEON `--release` + `folio_prof` User-Only, `9`-cell clean baselines collected at `load1 24.26` and Native 46+1 collected at `load1 24.18 -> 14.84`)

---

## 1. CI Correctness, Hygiene & Toolchain Gates

| Gate | `linux-x86_64` | `macos-arm64` |
| --- | --- | --- |
| `pionc --version` | `0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` | `0.1.0 (arm64_apple, abi pionc-v0.41, self-hosted)` |
| `pionc fmt --check .` | PASS | PASS |
| `pionc check --json .` | `ok=True, diags=0` | `ok=True, diags=0` |
| `pionc test --only-pkg --jobs 4 --json .` | **`151` pkgs / `8,095` passed / `0` failed (`deps_skipped=0`)** | **`151` pkgs / `8,095` passed / `0` failed (`deps_skipped=0`)** |
| 4 Folio pkgs (`sparse_strip` / `folio_interpret` / `folio_render` / `folio`) | Native **`430/430`** (`164 + 33 + 224 + 9`); Wasm32 **`430/430`**; True No-Slab ASan+LSan **`430/430`** (`slab` symbols absent in ASan `pion_rt.o`) | Native **`430/430`** (`164 + 33 + 224 + 9`) |
| `extract-lean` (`#verify` packages) | **`58/58 ok`** | N/A |
| `thread_smoke` (`12` targets) | **`12/12 ok`** (`wrong=0`) | **`12/12 ok`** (`wrong=0`) |
| `wasm_smoke` compile gate (all workspace) | **`150/150 ok`** (compile/link gate only) | N/A |
| `pionc test --target wasm32 --only-pkg` (Node execution) | 4 Folio pkgs **`430/430` PASS** (`sparse_strip 164/164`, `folio_interpret 33/33`, `folio_render 224/224`, `folio 9/9`). Full workspace (prior to final local `alphas.data` cache tweak): **`151` pkgs / `8,093` passed / `1` failed** (sole failure: `texmath security: deep nesting depth guard` — `RuntimeError: memory access out of bounds`; pre-existing on `6057c1ee` & `fbab9744`, `packages/texmath` untouched) | N/A |
| `packages/crypto/audit/ct_ssa_check.py` | **PASS** (`native` + `wasm32`) | N/A |
| `scripts/check_folio_red.sh` | **`0` red packages** | N/A |
| `packages/folio/worker/test_abi.mjs` | **PASS** (`ABI v1` on raw & Binaryen `-Oz`) | N/A |
| SIMD & `0-FMA` (`folio-cli --release`) | `3,385,720 B`, `AVX2 ymm=235`, `11/11` `pion_simd_*` text symbols (incl. `pion_simd_strip_line4`, `pion_simd_strip_flush16`), `FMA=0` | `3,057,416 B`, `7/7` required `_pion_simd_*` symbols, `NEON=677`, `FMA=0` |
| `pdf-worker.wasm` `0-FMA` & `0-import` | `imports=0`, `exports=11`, `0` relaxed-SIMD `f32x4.qfma`/`f64x2.qfma`/`qfms` ops (`wasm-opt --all-features --print`) | N/A |
| `201/201` manifest parity (`wasm32`, `linux`, `mac`) | **`0` diff lines** (`198 ok + 3 expected error:open_failed:Decryption` vs `wasm32-simd128.tsv`) | **`0` diff lines** vs `wasm32-simd128.tsv` |
| `638/638` custom parity (`319` PDFs × `@256/@1024`) | `pdf-worker.wasm` & Linux Native vs Rust `pdf-worker.wasm`: **`616` RGBA-identical (`308 × 2`) + `12` expected decryption errors (`6 × 2`) + `10` `partial:unsupported` (`5 × 2`) = `638/638` (`0` bad)**; **`0/638` diffs Linux vs Mac Native** (`SHA-256 d7aebb032ea3cb90900d03cc2633d50b6e256ed2bb0083126ae3c2bc499c9ddd`) | `638/638` expected statuses OK; identical `SHA-256 d7aebb03…` vs Linux Native |

---

## 2. `simd_strip_line4` / `simd_strip_flush16` Integration & Zero-Copy Caching

- Replaced the scalar tile line accumulation and flush loops (`strip_accum_row_finite`, `strip_accum_line_nonfinite`, `strip_tile_flush`, `strip_pack_col_alphas`, `f32_signum`) in `packages/sparse_strip/src/strip.pion` directly with safe compiler builtins `simd_strip_line4` and `simd_strip_flush16` (`AFK-surf/pion#539`), cutting `335` lines net while retaining `strip_seed_loc` and `strip_zero_acc` for culled-row transitions.
- Added `6` boundary tests in `packages/sparse_strip/strip_test.pion` (zero decimal floats, zero `Math::*`): vertical/shallow/horizontal/`NaN` `simd_strip_line4` cases, `simd_strip_flush16` `even_odd` / `aliasing` (`-1, 0, 128, 129, 256`) / `reset_loc`, and `RenderContext` left-viewport culling parity.
- **Profile-driven RC elimination (`alphas.data` local cache)**: Initial M5 Max `folio_prof` on `integration_coat_of_arms p0@4096` revealed `4,267k` sampled RC ops at `strip.pion:240` due to reloading mutable struct field `alphas.data` on every flushed tile. Caching `let mut alpha_data = alphas.data` and `alpha_cap = alpha_data.length()` outside the main loop (refreshing only after `alphas.reserve(16)` or culled-strip emissions) halved COA total RC ops (`3,760k/3,871k -> 1,634k/1,745k`, dropping COA `cpu_ms` under instrumentation from `957.3 ms` to `417.8 ms`).

---

## 3. Wasm32 Binary Size, Startup Breakdown & W1 18-Cell (`linux-x86_64`, `Node v24.14.1`)

### 3.1 `pdf-worker.wasm` Size Ledger (`Binaryen 125 -Oz`)

- SHA-256: `43116af58f7f622a4097431ac4aab79f398e9bb5f9bdfd1d143b40d59a6e822e`

| Metric | Folio `ef54fc95` | Frozen Rust (`pdf-worker.wasm`) | Ratio (Folio / Rust) |
| --- | ---: | ---: | ---: |
| Raw `.wasm` | `2,070,389 B` (`1.97 MiB`) | `3,101,793 B` (`2.96 MiB`) | **`0.6675x`** (`-1,031,404 B`) |
| `gzip -9` (`Node zlib`) | `1,039,180 B` (`1014.8 KiB`) | `1,497,414 B` (`1462.3 KiB`) | **`0.6940x`** |
| `brotli -11` (`Node zlib`) | `898,792 B` (`877.7 KiB`) | `1,243,131 B` (`1214.0 KiB`) | **`0.7230x`** (`-1,443 B` vs `fbab9744` `900,235 B`) |
| Code section | `1,001,873 B` (`2,142` fns) | `1,916,695 B` (`4,084` fns) | **`0.5227x`** |
| Data section | `1,061,508 B` (`92` segs) | `1,178,033 B` (`1,451` segs) | **`0.9011x`** |
| Wasm Imports / Exports | `0` imports / `11` exports | `0` imports | `0` imports |

### 3.2 Startup Breakdown (`vector_paths p0@256`, 2 warmup + 20 rounds, pinned `taskset -c 8`, `iter=2..7`)

| Mode | Phase | Folio p50 (ms) | Ratio `[95% CI]` |
| --- | --- | ---: | --- |
| `default` (Liftoff + TurboFan) | `compile` | `8.322` | **`0.6109x`** `[0.5529, 0.6749]` |
| `default` | `instantiate` | `1.226` | **`0.8974x`** `[0.8764, 0.9190]` |
| `default` | `open` | `2.165` | **`0.7636x`** `[0.6960, 0.8378]` |
| `default` | `copy_in` | `1.870` | `5.3246x` `[4.9843, 5.6880]` |
| `default` | `cold0` | `8.836` | **`0.2605x`** `[0.2440, 0.2782]` |
| `default` | `warm` (`iters 2..7` sum) | `12.573` | **`0.4405x`** `[0.3676, 0.5279]` |
| `--no-liftoff` | `compile` | `6.158` | **`0.5979x`** `[0.5623, 0.6359]` |
| `--no-liftoff` | `instantiate` | `1.577` | `1.1425x` `[1.0506, 1.2425]` |
| `--no-liftoff` | `open` | `35.362` | **`0.5811x`** `[0.5305, 0.6366]` |
| `--no-liftoff` | `copy_in` | `33.078` | `6.5568x` `[6.0176, 7.1444]` |
| `--no-liftoff` | `cold0` | `172.003` | **`0.4211x`** `[0.3789, 0.4679]` |
| `--no-liftoff` | `warm` (`iters 2..7` sum) | `1.654` | **`0.6568x`** `[0.6058, 0.7120]` |

### 3.3 W1 18-Cell Paired Gate Summary (`iter=2..7`, `steady_start_iter = 2`)

- `load1` at round starts: `9.08–12.98` (med `10.57`, `default`), `7.39–9.08` (med `8.00`, `--no-liftoff`), pinned on `taskset -c 8`.
- **Headline**: `--no-liftoff` hits **`18/18` cells beating Rust** (every cell `UB95 < 1.000`, geomean **`0.3964x`**), with all 3 `integration_coat_of_arms` sizes strictly faster (`0.8971x`, `0.8613x`, `0.6447x`). `default` improves 18-cell geomean from `0.6317x` (`fbab9744`) to **`0.5054x`**.

| Metric (15 doc×px or 18 cells) | `default` Folio vs Rust (Ratio `[95% CI]`) | `--no-liftoff` Folio vs Rust (Ratio `[95% CI]`) |
| --- | --- | --- |
| `compile` (`ALL all` p50) | `89.966 ms` (**`0.6151x`** `[0.5946, 0.6362]`) | `87.386 ms` (**`0.6074x`** `[0.5840, 0.6317]`) |
| `instantiate` (`ALL all` p50) | `7.336 ms` (**`0.7934x`** `[0.7509, 0.8382]`) | `22.365 ms` (`1.2433x` `[1.1736, 1.3171]`) |
| `Open` (`ALL all` p50) | `17.650 ms` (**`0.6608x`** `[0.6304, 0.6926]`) | `487.108 ms` (**`0.5910x`** `[0.5668, 0.6162]`) |
| `Copy in` / `Copy out` (`ALL all` p50) | `17.377 ms` (`3.9673x`) / `422.706 ms` (`0.9943x`) | `406.598 ms` (`6.4964x`) / `822.595 ms` (`1.1315x`) |
| Cold `render0` (`ALL all` p50) | `446.238 ms` (**`0.3738x`** `[0.3648, 0.3831]`) | `2596.068 ms` (**`0.4474x`** `[0.4227, 0.4734]`) |
| Bucket `Render, steady` (`ALL all` p50) | `1064.257 ms` (**`0.6579x`** `[0.6321, 0.6847]`) | `817.876 ms` (**`0.5449x`** `[0.5307, 0.5594]`) |
| Steady render sum (18 cell medians) | `170.762 vs 253.002 ms` (**`0.6749x`**) | `137.602 vs 244.710 ms` (**`0.5623x`**) |
| **18-Cell Steady Geomean (`iter=2..7`)** | **`0.5054x`** (`15/18 < 1.0x`, `-20.0%` vs `fbab9744`) | **`0.3964x`** (**`18/18` < Rust, all `UB95 < 1.0`**) |
| Process CPU (`ALL all` p50) | `3022.293 ms` (**`0.6609x`** `[0.6465, 0.6757]`) | `6327.312 ms` (**`0.6142x`** `[0.6022, 0.6264]`) |
| Linear Memory (`256 / 1024 / 4096`, MiB) | `vector`: `5.7 / 9.5 / 68.0` vs `4.9 / 12.9 / 118.9`; `page-geometry`: `2.2 / 4.4 / 16.7` vs `3.1 / 7.9 / 31.8` | Identical (`5.7/9.5/68.0`, `2.2/4.4/16.7`) |

<details>
<summary>W1 18-Cell Per-Cell Breakdown (<code>iter=2..7</code>, <code>default</code> &amp; <code>--no-liftoff</code>)</summary>

| Cell | `default` Folio med (ms) | `default` Rust med (ms) | `default` Ratio [95% CI] | `--no-liftoff` Folio med (ms) | `--no-liftoff` Rust med (ms) | `--no-liftoff` Ratio [95% CI] |
| --- | ---: | ---: | --- | ---: | ---: | --- |
| `cropbox_rotate_2page p0@256` | 0.738 | 2.019 | 0.4318x [0.2894, 0.6442] | 0.133 | 0.212 | **0.6655x** [0.5841, 0.7583] |
| `cropbox_rotate_2page p0@1024` | 1.908 | 3.542 | 0.4223x [0.3319, 0.5374] | 0.436 | 1.521 | **0.2826x** [0.2635, 0.3031] |
| `cropbox_rotate_2page p0@4096` | 2.533 | 4.483 | 0.6406x [0.5720, 0.7174] | 1.119 | 4.272 | **0.2487x** [0.1946, 0.3178] |
| `cropbox_rotate_2page p1@256` | 0.067 | 0.515 | 0.2352x [0.0406, 1.3609] | 0.033 | 0.109 | **0.3185x** [0.2597, 0.3907] |
| `cropbox_rotate_2page p1@1024` | 0.473 | 2.227 | 0.2102x [0.1717, 0.2572] | 0.191 | 1.233 | **0.1550x** [0.1444, 0.1663] |
| `cropbox_rotate_2page p1@4096` | 0.702 | 3.235 | 0.2144x [0.1895, 0.2426] | 0.525 | 2.561 | **0.1806x** [0.1500, 0.2174] |
| `integration_coat_of_arms p0@256` | 15.491 | 14.686 | 1.0590x [0.9754, 1.1497] | 13.486 | 14.881 | **0.8971x** [0.8718, 0.9232] |
| `integration_coat_of_arms p0@1024` | 24.993 | 26.251 | 1.0127x [0.9291, 1.1037] | 21.894 | 25.203 | **0.8613x** [0.8227, 0.9018] |
| `integration_coat_of_arms p0@4096` | 76.900 | 92.509 | 0.7977x [0.7600, 0.8372] | 71.145 | 104.712 | **0.6447x** [0.6154, 0.6754] |
| `page_rotation_90 p0@256` | 1.496 | 0.472 | 2.1210x [0.7347, 6.1235] | 0.153 | 0.296 | **0.5436x** [0.4792, 0.6166] |
| `page_rotation_90 p0@1024` | 2.249 | 5.997 | 0.4535x [0.2502, 0.8221] | 0.660 | 2.397 | **0.2859x** [0.2173, 0.3762] |
| `page_rotation_90 p0@4096` | 5.206 | 14.977 | 0.3377x [0.3048, 0.3742] | 3.208 | 12.000 | **0.2603x** [0.2260, 0.2997] |
| `path_rendering_16 p0@256` | 3.312 | 5.506 | 0.5957x [0.4578, 0.7753] | 1.272 | 1.441 | **0.8956x** [0.8217, 0.9761] |
| `path_rendering_16 p0@1024` | 4.486 | 6.860 | 0.6659x [0.5874, 0.7549] | 2.203 | 4.446 | **0.4838x** [0.4595, 0.5094] |
| `path_rendering_16 p0@4096` | 18.807 | 40.564 | 0.4352x [0.4048, 0.4679] | 14.134 | 45.025 | **0.3193x** [0.2927, 0.3482] |
| `vector_paths p0@256` | 1.023 | 1.848 | 0.5747x [0.2720, 1.2144] | 0.237 | 0.365 | **0.5892x** [0.5023, 0.6910] |
| `vector_paths p0@1024` | 2.230 | 5.848 | 0.3788x [0.3149, 0.4556] | 0.879 | 2.849 | **0.2936x** [0.2729, 0.3159] |
| `vector_paths p0@4096` | 8.148 | 21.462 | 0.3582x [0.3240, 0.3960] | 5.892 | 21.187 | **0.2899x** [0.2672, 0.3145] |

</details>

---

## 4. Native `x86_64` & `arm64` 46-Scenario Paired Gate (+ `image_ccit_4`)

- Both architectures recorded **`34/46` Exact** pixel-identical renders vs `folio-rust-oracle-o3` (`12` FMA/O3 precision diffs) and **`0/47` pixel differences between Linux and Mac Folio builds** (byte-identical parity ledgers vs `fbab9744`).
- **`image_ccit_4 p0@1024` SHA-256 verification**: `791×1023` (`bbox 433b0000 43720000`), RGBA SHA-256 `22eb367844b5f69bd7cc765797876b247a375c42b66c264ea13a6ea7a14bb509` (`ok`) on both `linux-x86_64` and `macos-arm64` Folio and Rust `-O3` binaries.
- **Track AF (`fbab9744`) & Track AC (`2faf2bf3 @ 6057c1ee`) comparison**:
  - `linux-x86_64`: 46-cell steady geomean **`0.9882x`** *(beats Rust `-O3`! vs `1.0079x` on `fbab9744` & `1.0845x` on Track AC, `-8.88%` vs Track AC)*, `Exact 34` geomean **`0.9667x`**, `All 46` sum `881.75 vs 1512.02 ms` (**`0.5832x`**).
  - `macos-arm64`: 46-cell steady geomean **`1.1891x`** *(vs `1.2530x` on `fbab9744` & `1.3762x` on Track AC, `-13.60%` vs Track AC)*, `Exact 34` geomean **`1.1729x`**, `All 46` sum `718.72 vs 741.79 ms` (**`0.9689x`**). Notice `integration_coat_of_arms p0@1024` dropped `20.005 -> 9.465 ms` and `p0@4096` dropped `62.945 -> 30.790 ms` (`1.7014x`).

| Platform | Subset | Steady Geomean | Cold Geomean | Steady Sum (Folio vs Rust) | `<= 1.00x` | W / T / L (±5%) | W / T / L (strict 95% CI) |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| `linux-x86_64` | **All 46** | **`0.9882x`** | **`0.8427x`** | `881.75 vs 1,512.02 ms` (**`0.5832x`**) | `22 / 46` | `21 / 2 / 23` | `18 / 6 / 22` |
| `linux-x86_64` | **Exact 34** | **`0.9667x`** | **`0.8422x`** | `185.67 vs 155.58 ms` (`1.1934x`) | `17 / 34` | `16 / 2 / 16` | `14 / 5 / 15` |
| `linux-x86_64` | Diff 12 | `1.0517x` | **`0.8441x`** | `696.08 vs 1,356.44 ms` (**`0.5132x`**) | `5 / 12` | `5 / 0 / 7` | `4 / 1 / 7` |
| `linux-x86_64` | `image_ccit_4 p0@1024` (extra) | `2.3112x` `[2.0802, 2.5679]` | `1.4307x` `[1.2894, 1.5875]` | `12.632 vs 5.459 ms` | `0 / 1` | — | Loss |
| `macos-arm64` | **All 46** | `1.1891x` | `1.0129x` | `718.72 vs 741.79 ms` (**`0.9689x`**) | `14 / 46` | `14 / 1 / 31` | `14 / 1 / 31` |
| `macos-arm64` | **Exact 34** | `1.1729x` | `1.0078x` | `92.48 vs 62.17 ms` (`1.4875x`) | `10 / 34` | `10 / 1 / 23` | `10 / 1 / 23` |
| `macos-arm64` | Diff 12 | `1.2364x` | `1.0276x` | `626.24 vs 679.62 ms` (**`0.9215x`**) | `4 / 12` | `4 / 0 / 8` | `4 / 0 / 8` |
| `macos-arm64` | `image_ccit_4 p0@1024` (extra) | `1.7290x` `[1.6054, 1.8621]` | `1.5565x` `[1.4174, 1.7093]` | `6.733 vs 3.716 ms` | `0 / 1` | — | Loss |

- **Top 10 Slowest `Exact 34` (Same-Output) Scenarios**:
  - **`linux-x86_64`**:
    1. `image_ccit_3 p0@1024`: `2.5734x [2.4843, 2.6657]` (`9.448 vs 3.844 ms`)
    2. `image_jbig2_2 p0@1024`: `2.1749x [2.0387, 2.3202]` (`32.334 vs 14.385 ms`)
    3. `integration_coat_of_arms p0@256`: `2.1107x [2.0720, 2.1501]` (`11.732 vs 5.619 ms`)
    4. `image_jbig2_crash p0@1024`: `1.9219x [1.8011, 2.0507]` (`16.974 vs 9.079 ms`)
    5. `pattern_tiling_nested p0@1024`: `1.8253x [1.6105, 2.0687]` (`6.660 vs 3.803 ms`)
    6. `path_rendering_16 p0@256`: `1.7081x [1.5790, 1.8477]` (`0.778 vs 0.437 ms`)
    7. `pattern_shading_type2_many p0@1024`: `1.7044x [1.6413, 1.7699]` (`16.403 vs 9.934 ms`)
    8. `stream_jpx_1 p2@1024`: `1.6288x [1.5688, 1.6910]` (`8.703 vs 5.311 ms`)
    9. `font_type1_10 p0@1024`: `1.5500x [1.4846, 1.6183]` (`9.944 vs 6.197 ms`)
    10. `pdfjs_ccitt_EndOfBlock_false p0@1024`: `1.5154x [1.1264, 2.0389]` (`1.836 vs 1.073 ms`)
  - **`macos-arm64`**:
    1. `pattern_shading_type2_many p0@1024`: `2.3928x [2.2395, 2.5566]` (`9.992 vs 4.617 ms`)
    2. `font_type1_10 p0@1024`: `2.2252x [2.0505, 2.4147]` (`5.313 vs 2.259 ms`)
    3. `path_rendering_16 p0@256`: `1.9304x [1.8455, 2.0192]` (`0.429 vs 0.219 ms`)
    4. `integration_coat_of_arms p0@256`: `1.9157x [1.7972, 2.0419]` (`6.067 vs 3.073 ms`)
    5. `image_ccit_3 p0@1024`: `1.8630x [1.8027, 1.9252]` (`4.628 vs 2.514 ms`)
    6. `stream_jpx_1 p2@1024`: `1.8063x [1.7197, 1.8973]` (`4.253 vs 2.359 ms`)
    7. `pattern_tiling_nested p0@1024`: `1.7591x [1.7139, 1.8056]` (`2.529 vs 1.411 ms`)
    8. `pdfjs_freeculture p1@1024`: `1.7444x [1.6354, 1.8607]` (`2.813 vs 1.614 ms`)
    9. `font_type1_cff_5 p0@1024`: `1.6406x [1.6015, 1.6807]` (`1.828 vs 1.146 ms`)
    10. `image_jbig2_2 p0@1024`: `1.6323x [1.5236, 1.7488]` (`18.612 vs 11.768 ms`)

<details>
<summary>Full 46 + 1 Paired Native Steady Table (<code>linux-x86_64</code> &amp; <code>macos-arm64</code>)</summary>

| Scenario | Parity | Linux Folio (ms) | Linux Rust (ms) | Linux Ratio [95% CI] | Mac Folio (ms) | Mac Rust (ms) | Mac Ratio [95% CI] |
| --- | --- | ---: | ---: | --- | ---: | ---: | --- |
| `corpus_0004641 p43@1024` | Diff (O3/FMA) | 62.092 | 32.521 | 1.8753x [1.7670, 1.9903] | 32.528 | 17.293 | 1.8474x [1.6531, 2.0645] |
| `cropbox_rotate_2page p1@256` | Exact | 0.017 | 0.052 | 0.3682x [0.2870, 0.4722] | 0.017 | 0.020 | 0.8374x [0.7432, 0.9436] |
| `cropbox_rotate_2page p1@1024` | Exact | 0.742 | 1.251 | 0.5737x [0.5256, 0.6262] | 0.086 | 0.117 | 0.6583x [0.5110, 0.8479] |
| `cropbox_rotate_2page p1@4096` | Exact | 0.881 | 1.624 | 0.5864x [0.4243, 0.8105] | 0.137 | 0.321 | 0.4122x [0.3655, 0.4649] |
| `encrypted_aes_256 p0@1024` | Exact | 1.693 | 2.086 | 0.7708x [0.5059, 1.1744] | 0.307 | 0.395 | 0.7509x [0.7021, 0.8032] |
| `font_cid_2 p0@1024` | Exact | 1.357 | 1.401 | 0.7642x [0.4962, 1.1770] | 0.332 | 0.516 | 0.6997x [0.6486, 0.7549] |
| `font_truetype_7 p1@1024` | Exact | 7.330 | 5.510 | 1.4272x [1.2375, 1.6460] | 3.999 | 2.533 | 1.5151x [1.4215, 1.6150] |
| `font_type1_10 p0@1024` | Exact | 9.944 | 6.197 | 1.5500x [1.4846, 1.6183] | 5.313 | 2.259 | 2.2252x [2.0505, 2.4147] |
| `font_type1_cff_5 p0@1024` | Exact | 4.048 | 3.505 | 1.1992x [1.0886, 1.3209] | 1.828 | 1.146 | 1.6406x [1.6015, 1.6807] |
| `font_type3_filled_glyphs p0@1024` | Diff (O3/FMA) | 11.300 | 14.009 | 0.8260x [0.8059, 0.8466] | 8.982 | 6.721 | 1.3114x [1.2824, 1.3411] |
| `font_vertical p0@1024` | Diff (O3/FMA) | 3.474 | 2.163 | 1.6786x [1.5024, 1.8755] | 1.825 | 1.083 | 1.6821x [1.6282, 1.7377] |
| `fonts_type1_latex p0@1024` | Exact | 10.861 | 8.520 | 1.2702x [1.2341, 1.3074] | 6.125 | 5.752 | 1.1291x [1.0245, 1.2444] |
| `image_ccit_3 p0@1024` | Exact | 9.448 | 3.844 | 2.5734x [2.4843, 2.6657] | 4.628 | 2.514 | 1.8630x [1.8027, 1.9252] |
| `image_cmyk_icc_jpg p0@1024` | Diff (O3/FMA) | 5.694 | 15.937 | 0.3563x [0.3383, 0.3752] | 2.545 | 7.058 | 0.3581x [0.3466, 0.3700] |
| `image_jbig2_2 p0@1024` | Exact | 32.334 | 14.385 | 2.1749x [2.0387, 2.3202] | 18.612 | 11.768 | 1.6323x [1.5236, 1.7488] |
| `image_jbig2_crash p0@1024` | Exact | 16.974 | 9.079 | 1.9219x [1.8011, 2.0507] | 7.850 | 5.533 | 1.4510x [1.3883, 1.5165] |
| `image_rgb8_jpg p0@1024` | Exact | 2.425 | 3.136 | 0.7931x [0.7503, 0.8383] | 1.045 | 0.947 | 1.1345x [1.0635, 1.2102] |
| `image_rgba8_icc p0@1024` | Exact | 3.792 | 3.703 | 1.0472x [0.9516, 1.1524] | 1.526 | 1.029 | 1.4240x [1.2898, 1.5721] |
| `integration_coat_of_arms p0@256` | Exact | 11.732 | 5.619 | 2.1107x [2.0720, 2.1501] | 6.067 | 3.073 | 1.9157x [1.7972, 2.0419] |
| `integration_coat_of_arms p0@1024` | Diff (O3/FMA) | 18.544 | 9.776 | 1.8842x [1.8027, 1.9694] | 9.465 | 5.052 | 1.9194x [1.8139, 2.0310] |
| `integration_coat_of_arms p0@4096` | Diff (O3/FMA) | 50.635 | 45.631 | 1.1305x [1.0822, 1.1809] | 30.790 | 16.099 | 1.7014x [1.3829, 2.0931] |
| `mask_luminosity p0@1024` | Exact | 1.890 | 5.937 | 0.3132x [0.2961, 0.3313] | 0.952 | 1.777 | 0.5543x [0.5325, 0.5769] |
| `page_rotation_90 p0@256` | Exact | 0.090 | 0.133 | 0.7870x [0.6265, 0.9885] | 0.066 | 0.046 | 1.4299x [1.2879, 1.5876] |
| `page_rotation_90 p0@1024` | Diff (O3/FMA) | 1.268 | 1.560 | 0.8318x [0.6608, 1.0470] | 0.247 | 0.340 | 0.7184x [0.6905, 0.7473] |
| `page_rotation_90 p0@4096` | Exact | 2.108 | 8.758 | 0.2666x [0.2310, 0.3076] | 0.713 | 1.078 | 0.6847x [0.6622, 0.7080] |
| `path_rendering_16 p0@256` | Exact | 0.778 | 0.437 | 1.7081x [1.5790, 1.8477] | 0.429 | 0.219 | 1.9304x [1.8455, 2.0192] |
| `path_rendering_16 p0@1024` | Exact | 2.242 | 2.525 | 0.8650x [0.8157, 0.9172] | 0.699 | 0.611 | 1.1386x [1.0383, 1.2487] |
| `path_rendering_16 p0@4096` | Exact | 9.454 | 24.579 | 0.3790x [0.3511, 0.4091] | 5.569 | 4.182 | 1.3344x [1.2697, 1.4024] |
| `pattern_shading_type2_many p0@1024` | Exact | 16.403 | 9.934 | 1.7044x [1.6413, 1.7699] | 9.992 | 4.617 | 2.3928x [2.2395, 2.5566] |
| `pattern_shading_type6_2 p0@1024` | Diff (O3/FMA) | 493.303 | 1202.284 | 0.4140x [0.3842, 0.4460] | 507.561 | 606.643 | 0.8288x [0.7940, 0.8652] |
| `pattern_tiling_nested p0@1024` | Exact | 6.660 | 3.803 | 1.8253x [1.6105, 2.0687] | 2.529 | 1.411 | 1.7591x [1.7139, 1.8056] |
| `pdfjs_alphatrans p0@1024` | Exact | 2.781 | 2.409 | 0.9846x [0.8605, 1.1265] | 1.120 | 0.669 | 1.6259x [1.4757, 1.7915] |
| `pdfjs_arabiccidtruetype p0@1024` | Exact | 3.076 | 2.930 | 1.0813x [0.9415, 1.2418] | 1.396 | 0.919 | 1.5990x [1.4667, 1.7432] |
| `pdfjs_ccitt_EndOfBlock_false p0@1024` | Exact | 1.836 | 1.073 | 1.5154x [1.1264, 2.0389] | 0.491 | 0.471 | 1.0251x [0.9795, 1.0728] |
| `pdfjs_cid_cff p0@1024` | Exact | 1.639 | 2.191 | 0.6522x [0.5058, 0.8408] | 0.343 | 0.442 | 0.8142x [0.7742, 0.8562] |
| `pdfjs_cmykjpeg p0@1024` | Diff (O3/FMA) | 3.017 | 2.176 | 1.4500x [1.2718, 1.6531] | 1.442 | 0.549 | 2.6838x [2.6207, 2.7485] |
| `pdfjs_freeculture p1@1024` | Exact | 5.285 | 4.050 | 1.2447x [1.1537, 1.3429] | 2.813 | 1.614 | 1.7444x [1.6354, 1.8607] |
| `pdfjs_simpletype3font p0@1024` | Exact | 0.656 | 1.385 | 0.5740x [0.4603, 0.7159] | 0.125 | 0.323 | 0.3737x [0.3380, 0.4132] |
| `resvg_masking_mask_with_image p0@1024` | Exact | 3.230 | 5.195 | 0.6161x [0.5384, 0.7050] | 0.981 | 1.816 | 0.6019x [0.4924, 0.7358] |
| `stream_jpx_1 p2@1024` | Exact | 8.703 | 5.311 | 1.6288x [1.5688, 1.6910] | 4.253 | 2.359 | 1.8063x [1.7197, 1.8973] |
| `stream_jpx_5 p0@1024` | Diff (O3/FMA) | 41.411 | 21.807 | 1.8895x [1.8545, 1.9252] | 28.060 | 16.560 | 1.6595x [1.6116, 1.7089] |
| `text_standard14 p0@1024` | Exact | 3.997 | 3.381 | 1.2188x [1.1048, 1.3446] | 1.670 | 1.323 | 1.3538x [1.2665, 1.4471] |
| `vector_paths p0@256` | Exact | 0.177 | 0.200 | 0.8706x [0.8020, 0.9450] | 0.091 | 0.077 | 1.2375x [1.1773, 1.3007] |
| `vector_paths p0@1024` | Diff (O3/FMA) | 1.120 | 0.797 | 1.8174x [1.5040, 2.1961] | 0.316 | 0.437 | 0.7387x [0.7022, 0.7771] |
| `vector_paths p0@4096` | Diff (O3/FMA) | 4.216 | 7.781 | 0.5409x [0.4792, 0.6107] | 2.485 | 1.788 | 1.3664x [1.2799, 1.4587] |
| `xref_invalid_offsets p0@1024` | Exact | 1.087 | 1.437 | 0.7442x [0.7011, 0.7899] | 0.374 | 0.296 | 1.2867x [1.1310, 1.4639] |
| `image_ccit_4 p0@1024` | Exact (extra) | 12.632 | 5.459 | 2.3112x [2.0802, 2.5679] | 6.733 | 3.716 | 1.7290x [1.6054, 1.8621] |

</details>

---

## 5. `apple-m5-max` (`macos-arm64`) `folio_prof` 9-Cell Hotspot Attribution (`cpu,alloc` + `rc`)

- Built clean with `pion@ef54fc95` (`pionc build --release --profile=cpu,alloc` / `--profile=rc`); uninstrumented clean medians (`--repeat 6`) collected at `load1=24.26`.
- **`strip_accum_row_finite` and `strip_tile_flush` are completely eliminated (0 samples)**; `strip_render` drops out of the Top 15 aggregate hotspots to **`1.34%`** mean ex-`sha_block` CPU share (`4` raw samples across `2/9` cells; down from `24.5% + 21.2% + 17.9% = 63.6%` on `integration_coat_of_arms p0@4096` in `fbab9744`).
- 9-cell aggregate totals: `1,129` CPU samples (`745` user, of which `sha_block` = `262`, leaving `483` ex-`sha_block` user samples), `119.07 MB` managed allocs, `4,559.24 MB` backing allocs, `20,352,856` RC ops (`8,453,828` inc / `10,176,401` dec / `1,722,618` destroy / `9` atomic) — down from `10,968,824` inc / `12,691,397` dec prior to caching `alphas.data`.

| Cell | Clean Med (`--repeat 6`) | `cpu_ms` | Ex-`sha_block` / User / Total | Managed / Backing | RC (inc / dec / dest) | Top User CPU Hotspots (ex-`sha_block`) | Top RC Sites |
| --- | ---: | ---: | --- | --- | --- | --- | --- |
| `pattern_tiling_nested p0@1024` | `2.84 ms` | `56.3 ms` | 16/25/34 (sha=9) | 1.85 / 76.64 MB | 57k / 90k / 33k | `ImagePaint::fill_bilinear_skew_repeat_unmasked` (62.5%), `bilinear_blend_4` (31.2%), `ks_finish` (6.2%) | `strip_render` (`packages/sparse_strip/src/util.pion:373` 16k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 12k) |
| `image_rgb8_jpg p0@1024` | `1.13 ms` | `212.5 ms` | 95/108/148 (sha=13) | 6.37 / 954.72 MB | 889k / 996k / 106k | `fill_axis_nearest_unmasked` (30.5%), `fill_axis_nearest_same_row` (16.8%), `rgb_row` (10.5%) | `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 153k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 153k) |
| `mask_luminosity p0@1024` | `1.17 ms` | `74.0 ms` | 9/15/36 (sha=6) | 3.52 / 604.34 MB | 472k / 530k / 57k | `composite_alpha_normal_impl` (44.4%), `Fine::run_cmd_words` (22.2%), `vello_default_stroke` (11.1%) | `Bucketer::ensure_row_layers` (`packages/sparse_strip/src/util.pion:434` 61k), `fine_rasterize` (`packages/sparse_strip/src/fine.pion:233` 61k) |
| `image_ccit_3 p0@1024` | `5.89 ms` | `104.4 ms` | 58/64/72 (sha=6) | 0.58 / 114.49 MB | 235k / 244k / 9k | `horizontal_gray_row` (37.9%), `vertical_row` (25.9%), `decode_group4_rows` (8.6%) | `decode_group4_rows` (`packages/ccitt/src/lines.pion:649` 252k), `decode_group4_rows` (`packages/ccitt/src/lines.pion:649` 50k) |
| `image_cmyk_icc_jpg p0@1024` | `3.31 ms` | `121.8 ms` | 59/73/81 (sha=14) | 1.52 / 295.44 MB | 184k / 210k / 26k | `eval_lut4_17_tri` (27.1%), `prepare_image_at_resolution` (16.9%), `fill_axis_nearest_unmasked` (11.9%) | `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 30k), `Fine::run_cmd_words` (`packages/sparse_strip/src/fine.pion:465` 30k) |
| `font_type1_10 p0@1024` | `6.74 ms` | `167.5 ms` | 35/44/100 (sha=9) | 74.65 / 155.46 MB | 3880k / 4855k / 974k | `source_over_masked` (28.6%), `ImagePaint::fill_axis_tint_nearest` (11.4%), `bake_lut4_17_mft` (5.7%) | `CffHinter::hint` (`packages/folio_font/src/cff_hint.pion:702` 403k), `ProgCsSink::curve_to` (`packages/folio_font/src/charstring.pion:200` 340k) |
| `corpus_0004641 p43@1024` | `37.80 ms` | `301.1 ms` | 179/196/234 (sha=17) | 18.33 / 593.17 MB | 461k / 770k / 309k | `inverse_v_rows` (19.0%), `horizontal_rgb_row` (17.3%), `store_tile_component` (15.6%) | `decode_and_reconstruct` (`packages/jpeg2000/src/bitplane.pion:881` 79k), `decode_and_reconstruct` (`packages/jpeg2000/src/bitplane.pion:881` 66k) |
| `integration_coat_of_arms p0@4096` | `30.32 ms` | `417.8 ms` | 29/118/238 (sha=89) | 6.60 / 594.01 MB | 1634k / 1745k / 110k | `Tiles::sort_tiles` (20.7%), `ContentParser::read_instruction` (20.7%), `Flattener::flatten_cubic` (10.3%) | `KBezPath::push_raw` (`packages/sparse_strip/src/kurbo_geom.pion:915` 234k), `KBezPath::push_raw` (`packages/sparse_strip/src/kurbo_geom.pion:916` 234k) |
| `path_rendering_16 p0@4096` | `6.78 ms` | `281.0 ms` | 3/102/186 (sha=99) | 5.66 / 1170.97 MB | 639k / 732k / 93k | `intersect_with` (33.3%), `ContentParser::op_f64` (33.3%), `Bucketer::row_append_cmd` (33.3%) | `ClipContext::path_ref` (`packages/sparse_strip/src/clip.pion:347` 84k), `StripGenerator::fill_rect_transformed` (`packages/sparse_strip/src/generator.pion:262` 72k) |

### 5.1 Top 15 Aggregate User CPU Hotspots (ex-`sha_block`, mean share across 9 cells)

| Rank | Function | Package & Location | Mean Share (9 cells) | Max Cell Share | Cells Present | Raw User Samples |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:1285` | 6.94% | 62.50% | 1/9 | 10 |
| 2 | `fill_axis_nearest_unmasked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:2007` | 5.48% | 30.53% | 3/9 | 40 |
| 3 | `composite_alpha_normal_impl` | `sparse_strip` `packages/sparse_strip/src/sampled_paint.pion:337` | 4.94% | 44.44% | 1/9 | 4 |
| 4 | `horizontal_gray_row` | `folio_render` `packages/folio_render/src/image_resample.pion:497` | 4.21% | 37.93% | 1/9 | 22 |
| 5 | `intersect_with` | `sparse_strip` `packages/sparse_strip/src/clip.pion:155` | 4.02% | 33.33% | 2/9 | 2 |
| 6 | `ContentParser::op_f64` | `folio_syntax` `packages/folio_syntax/src/content.pion:765` | 3.70% | 33.33% | 1/9 | 1 |
| 7 | `Bucketer::row_append_cmd` | `sparse_strip` `packages/sparse_strip/src/coarse.pion:216` | 3.70% | 33.33% | 1/9 | 1 |
| 8 | `source_over_masked` | `sparse_strip` `packages/sparse_strip/src/blend.pion:237` | 3.64% | 28.57% | 2/9 | 14 |
| 9 | `bilinear_blend_4` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:873` | 3.47% | 31.25% | 1/9 | 5 |
| 10 | `eval_lut4_17_tri` | `icc` `packages/icc/src/clut.pion:2380` | 3.01% | 27.12% | 1/9 | 16 |
| 11 | `vertical_row` | `folio_render` `packages/folio_render/src/image_resample.pion:318` | 2.94% | 25.86% | 2/9 | 16 |
| 12 | `fill_axis_nearest_same_row` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:1957` | 2.62% | 16.84% | 2/9 | 20 |
| 13 | `Fine::run_cmd_words` | `sparse_strip` `packages/sparse_strip/src/fine.pion:434` | 2.47% | 22.22% | 1/9 | 2 |
| 14 | `Tiles::sort_tiles` | `sparse_strip` `packages/sparse_strip/src/tile.pion:188` | 2.30% | 20.69% | 1/9 | 6 |
| 15 | `ContentParser::read_instruction` | `folio_syntax` `packages/folio_syntax/src/content.pion:445` | 2.30% | 20.69% | 1/9 | 6 |

---

## 6. Reproducible Raw Archives (`AFK-surf/folio-corpus`)

All 8 raw `.tsv` / `.tsv.gz` archives are stored in private repository [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus) (`8d15107d`, under `sha256/<sha256>`, indexed in `bench-artifacts.tsv`), keeping `packages/folio` in-repo fixtures at `+0 B`:

| Archive | Bytes | Description | SHA-256 | URI |
| --- | ---: | --- | --- | --- |
| `w4-ef54fc95-w1-wasm-default.tsv.gz` | 47,817 | W1 18-cell paired Wasm32 `default` samples (`iter=2..7`) | `6e9ab7b4faf6323c1b399210619881a4ada73940f175872771dedfcc6f4c5111` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6e9ab7b4faf6323c1b399210619881a4ada73940f175872771dedfcc6f4c5111` |
| `w4-ef54fc95-w1-wasm-steady.tsv.gz` | 48,383 | W1 18-cell paired Wasm32 `--no-liftoff` samples (`iter=2..7`) | `587c8f04454de0dae23e5695d8d35306d1f28153a770f2edbb515e9dd80d1362` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/587c8f04454de0dae23e5695d8d35306d1f28153a770f2edbb515e9dd80d1362` |
| `w4-ef54fc95-linux-native46.tsv` | 7,304 | Linux `x86_64` 46-scenario parity SHA-256 ledger | `5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` |
| `w4-ef54fc95-linux-samples.tsv.gz` | 14,621 | Linux `x86_64` 46-scenario raw paired timing samples | `d078905f584fcafde0eb20b473a240deced1c712f1fff1eadb2dd8d56ddcdc1b` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d078905f584fcafde0eb20b473a240deced1c712f1fff1eadb2dd8d56ddcdc1b` |
| `w4-ef54fc95-linux-ccit4.tsv.gz` | 465 | Linux `x86_64` `image_ccit_4 p0@1024` paired samples | `ca55367e8a11426751993ca50a40ca4b665551d6c44a8f52d3ba63c48ea711df` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/ca55367e8a11426751993ca50a40ca4b665551d6c44a8f52d3ba63c48ea711df` |
| `w4-ef54fc95-mac-native46.tsv` | 7,304 | macOS `arm64` 46-scenario parity SHA-256 ledger | `cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` |
| `w4-ef54fc95-mac-samples.tsv.gz` | 13,224 | macOS `arm64` 46-scenario raw paired timing samples | `7082df99004a6399613df46f3adba2f47240198e47078f03f83950e5aa0b8cca` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/7082df99004a6399613df46f3adba2f47240198e47078f03f83950e5aa0b8cca` |
| `w4-ef54fc95-mac-ccit4.tsv.gz` | 438 | macOS `arm64` `image_ccit_4 p0@1024` paired samples | `4dcc0273fa64c3e65b16172b3b11b0c94722377326333f7a90ac8e01c84a486e` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/4dcc0273fa64c3e65b16172b3b11b0c94722377326333f7a90ac8e01c84a486e` |
