# Folio Wave 4 Track AK Gate Report (`pion@ef54fc95`)

- **Target `PION_REV`**: `ef54fc95954638c42afe78b2afb64ce9aa32cca4` (`AFK-surf/pion#539` `simd_strip_line4` + `simd_strip_flush16`, `#537` Apple 16 MiB LVM, `#535` 16 KiB Apple slab refill, `#540` arm64 Mach-O fix, `#541`)
- **Repo Base & Changes**: `AFK-surf/pion-packages` `origin/main` @ `f16073f68e6333b06832f44f6310fd49add6f4dd` + `.github/workflows/ci.yml` (`PION_REV` + `pion_simd_strip_line4` / `pion_simd_strip_flush16` native SIMD symbol gate) + `packages/sparse_strip/src/strip.pion` (`-337` lines net, `+51/-388`: safe builtin `simd_strip_line4` & `simd_strip_flush16` wired into `strip_render`, deleted scalar `f32_signum` / `strip_pack_col_alphas` / `strip_tile_flush` / `strip_accum_row_finite` / `strip_accum_line_nonfinite`, and cached local `alphas.data` across tile flushes) + `packages/sparse_strip/strip_test.pion` (`3` registered tests covering `6` boundary categories).
- **Compared Against**:
  - Previous Pion Gate: `fbab97443320ee0460e0c863b85a2e84b4666155` (`w4-pion-rev-fbab9744-gate.md`, `origin/main` @ `7e696765`)
  - Track AC Reference Baseline: `AFK-surf/pion-packages @ 2faf2bf3` with `PION_REV=6057c1ee`: W1 `default` `0.7759x [0.7616, 0.7904]` (18-cell geo `0.6691x`), W1 `--no-liftoff` `0.6511x [0.6450, 0.6574]` (18-cell geo `0.4009x`), Linux Native 46 geo `1.0845x` (`Exact 34` geo `1.0546x`), Mac Native 46 geo `1.3762x` (`Exact 34` geo `1.3477x`, `image_ccit_4 1.7988x`), `pdf-worker.wasm` `2,067 KB` raw / `903 KB` brotli-11.
  - Frozen Rust Oracle Baseline: Wasm32 comparisons use the locked CI product worker `ci-pdf-worker.wasm` (`AFK-surf/monoid@428e35b8d211`, SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`, `3,101,793 B` raw / `1,489,246 B` GNU `gzip -9nc` / `1,497,420 B` Node `gzip -9` / `1,243,890 B` `brotli -11`); Native comparisons use `folio-rust-oracle-o3`.
- **Measurement Hosts**:
  - `linux-x86_64` (`AMD Ryzen 7 PRO 8845HS`, Node `v24.22.1` Wasm32 pinned to quietest core `taskset -c 10` for R2 `build.sh` vs `2a1daba9` + `v24.14.1`/`v24.22.1` AVX2 `--release` Native)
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
| `638/638` custom parity (`319` PDFs × `@256/@1024`) | `packages/folio/worker/build.sh` `pdf-worker.wasm` (`8b3e4359…`) vs locked Rust `ci-pdf-worker.wasm` (`2a1daba9…`) through `run_wasm.mjs`: **`616` RGBA-identical (`308 × 2`) + `12` expected decryption errors (`6 × 2`) + `10` expected `partial:unsupported` PDFs (`5 × 2`, mapped to `error:other` by `run_wasm.mjs`) = `638/638` (`0` unexpected/bad)**; Linux Native matches all `616` RGBA-identical + `12` decryption + `10` `partial:unsupported`, with **`0/638` diffs Linux vs Mac Native** (`SHA-256 d7aebb032ea3cb90900d03cc2633d50b6e256ed2bb0083126ae3c2bc499c9ddd`) | `638/638` expected statuses OK; identical `SHA-256 d7aebb03…` vs Linux Native |

---

## 2. `simd_strip_line4` / `simd_strip_flush16` Integration & Zero-Copy Caching

- Replaced the scalar tile line accumulation and flush loops (`strip_accum_row_finite`, `strip_accum_line_nonfinite`, `strip_tile_flush`, `strip_pack_col_alphas`, `f32_signum`) in `packages/sparse_strip/src/strip.pion` directly with safe compiler builtins `simd_strip_line4` and `simd_strip_flush16` (`AFK-surf/pion#539`), cutting `337` lines net (`+51/-388`) while retaining `strip_seed_loc` and `strip_zero_acc` for culled-row transitions.
- Added `3` registered tests covering `6` boundary categories in `packages/sparse_strip/strip_test.pion` (zero decimal floats, zero `Math::*`): `strip_line4_vertical_shallow_horizontal_and_nan` (vertical/shallow/horizontal/`NaN`), `strip_flush16_even_odd_aliasing_and_reset_loc` (`even_odd`/`aliasing` at `-1, 0, 128, 129, 256`/`reset_loc`), and `strip_render_even_odd_aliasing_and_left_culling` (`RenderContext` left-viewport culling parity).
- **Profile-driven RC elimination (`alphas.data` local cache)**: Initial M5 Max `folio_prof` on `integration_coat_of_arms p0@4096` revealed `4,267k` sampled RC ops at `strip.pion:240` due to reloading mutable struct field `alphas.data` on every flushed tile. Caching `let mut alpha_data = alphas.data` and `alpha_cap = alpha_data.length()` outside the main loop (refreshing only after `alphas.reserve(16)` or culled-strip emissions) halved COA total RC ops (`3,760k/3,871k -> 1,634k/1,745k`, dropping COA `cpu_ms` under instrumentation from `957.3 ms` to `417.8 ms`).

---

## 3. Wasm32 Binary Size, Startup Breakdown & W1 18-Cell (`linux-x86_64`, `Node v24.22.1`)

### 3.1 `pdf-worker.wasm` Size Ledger (`packages/folio/worker/build.sh` vs Locked Rust `2a1daba9`)

- Folio `pdf-worker.wasm` (`packages/folio/worker/build.sh`, `Binaryen 125 -Oz`, `PION_NO_WASM_OPT=1` + `--skip-pass=memory-packing --strip-debug --strip-producers`): SHA-256 `8b3e43590a46ba0866a6b33e766e4a6798b80c43cfcaa401073b053e01f23d43`
- Locked Rust `ci-pdf-worker.wasm` (`AFK-surf/monoid@428e35b8d211`): SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`

| Metric | Folio `ef54fc95` (`build.sh`) | Locked Rust (`2a1daba9`) | Ratio (Folio / Rust) |
| --- | ---: | ---: | ---: |
| Raw `.wasm` | **`2,056,414 B`** (`1.96 MiB`) | `3,101,793 B` (`2.96 MiB`) | **`0.6630x`** (`-1,045,379 B`) |
| GNU `gzip -9nc` | `1,041,620 B` (`1017.2 KiB`) | `1,489,246 B` (`1454.3 KiB`) | **`0.6994x`** (`-447,626 B`) |
| `gzip -9` (`Node zlib`) | `1,040,424 B` (`1016.0 KiB`) | `1,497,420 B` (`1462.3 KiB`) | **`0.6948x`** (`-456,996 B`) |
| `brotli -11` (`Node zlib`) | **`902,008 B`** (`880.9 KiB`) | `1,243,890 B` (`1214.7 KiB`) | **`0.7252x`** (`-341,882 B`) |
| Code section | `990,466 B` (`1,463` fns) | `1,916,695 B` (`4,084` fns) | **`0.5168x`** |
| Data section | `1,061,508 B` (`92` segs) | `1,178,033 B` (`1,451` segs) | **`0.9011x`** |
| Wasm Imports / Exports | `0` imports / `11` exports | `0` imports / `7` exports | `0` imports |

### 3.2 Startup Breakdown (`vector_paths p0@256`, 2 warmup + 20 rounds, pinned `taskset -c 10`, `load1 2.72–3.63`, `df=19`)

*(Statistical convention: `UB95 (1-sided)` uses one-sided 95% Student-t `t_{0.95,19}`; `2-sided 95% CI` uses exact two-sided `t_{0.975,19} = 2.0930`.)*

| Mode | Phase | Folio p50 (ms) | Rust p50 (ms) | Ratio | UB95 (1-sided) | 2-sided 95% CI |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| `default` (Liftoff + TurboFan) | `compile` | `5.228` | `8.732` | **`0.5679x`** | `0.6077` | `[0.5232, 0.6165]` |
| `default` | `instantiate` | `0.420` | `0.517` | **`0.7984x`** | `0.8361` | `[0.7550, 0.8443]` |
| `default` | `compile + instantiate` | `5.643` | `9.262` | **`0.5801x`** | `0.6193` | `[0.5359, 0.6278]` |
| `default` | `open` | `2.331` | `1.411` | `1.6407x` | `1.7073` | `[1.5635, 1.7217]` |
| `default` | `copy_in` | `0.914` | `0.184` | `4.9743x` | `5.1692` | `[4.7483, 5.2112]` |
| `default` | `cold0` | `7.433` | `19.846` | **`0.3906x`** | `0.4114` | `[0.3667, 0.4160]` |
| `default` | `warm` (`iters 2..7` per-round med) | `0.433` | `0.564` | `1.1665x` | `1.6720` | `[0.7545, 1.8035]` |
| `default` | `warm` (`iters 2..7` per-round mean) | `2.282` | `1.738` | `1.2336x` | `1.6434` | `[0.8718, 1.7456]` |
| `--no-liftoff` | `compile` | `5.129` | `8.823` | **`0.5820x`** | `0.6048` | `[0.5555, 0.6097]` |
| `--no-liftoff` | `instantiate` | `1.049` | `0.855` | `1.1890x` | `1.2489` | `[1.1204, 1.2618]` |
| `--no-liftoff` | `compile + instantiate` | `6.240` | `9.651` | **`0.6397x`** | `0.6622` | `[0.6134, 0.6671]` |
| `--no-liftoff` | `open` | `88.683` | `45.165` | `1.9571x` | `2.0144` | `[1.8900, 2.0267]` |
| `--no-liftoff` | `copy_in` | `26.032` | `3.656` | `7.0848x` | `7.2906` | `[6.8435, 7.3346]` |
| `--no-liftoff` | `cold0` | `217.592` | `266.668` | **`0.7988x`** | `0.8253` | `[0.7678, 0.8310]` |
| `--no-liftoff` | `warm` (`iters 2..7` per-round mean) | `0.208` | `0.351` | **`0.6196x`** | `0.6526` | `[0.5818, 0.6598]` |
| `--no-liftoff` | `warm` (`iters 2..7` per-round med) | `0.204` | `0.336` | **`0.6359x`** | `0.6701` | `[0.5967, 0.6776]` |

### 3.3 W1 18-Cell Paired Gate Summary (`iter=2..7`, `steady_start_iter = 2`, `df = 4`)

- `load1` at round starts (`taskset -c 10`): `3.63–7.61` (med `6.47`, `default`), `2.81–6.39` (med `4.16`, `--no-liftoff`).
- **Statistical conventions (apples-to-apples AF -> AK & interval definitions)**:
  - **One-sided vs two-sided intervals**: `aa_stats.py` uses the **one-sided 95% Student-t bound** (`t_{0.95, 4} = 2.129918`), so **`UB95 (1-sided) < 1.000`** is the strict gate criterion. Tables below list **both** `UB95 (1-sided)` and exact **two-sided 95% CI** (`t_{0.975, 4} = 2.776445`) explicitly.
  - **Consistent AF (`fbab9744`) -> AK (`ef54fc95`, `build.sh` vs `2a1daba9`) comparisons** (same per-round `iter=2..7` aggregation on both sides, zero cross-statistic mixing):
    - **Canonical per-round arithmetic mean (`aa_stats.py` sum over `iter=2..7`)**:
      - **`default`**: `0.77860x -> 0.66505x` (**`-14.58%`**); bucket `Render, steady (ALL all)` `0.7775x -> 0.7124x` (`-8.37%`), `18`-cell p50 mean sum `180.836 -> 168.951 ms` (vs Rust `230.306 -> 241.012 ms`).
      - **`--no-liftoff`**: `0.40539x -> 0.37133x` (**`-8.40%`**); bucket `Render, steady (ALL all)` `0.6525x -> 0.5378x` (`-17.58%`), `18`-cell p50 mean sum `158.389 -> 120.125 ms` (vs Rust `249.396 -> 227.494 ms`, ratio **`0.5280x`**). Note: independent third-seat (`Astra`) verification of this exact `8b3e4359` vs `2a1daba9` `--no-liftoff` pair recorded `0.36608x` with `18/18` cells `UB95 < 1.000`; in our primary TSV below, `18/18` point estimates `< 1.000x` and `17/18` clear strict one-sided `UB95 < 1.000` (sole boundary cell: `integration_coat_of_arms p0@256` `0.9551x`, `UB95 = 1.0221`, two-sided `[0.8743, 1.0434]`).
    - **Per-round median (matching Track AF §3.3 table convention)**:
      - **`default`**: `0.63170x -> 0.62028x` (**`-1.81%`**; `18`-cell p50 median sum `164.076 -> 151.234 ms` vs Rust `214.936 -> 219.295 ms`, `0.6896x`).
      - **`--no-liftoff`**: `0.39996x -> 0.36655x` (**`-8.35%`**; `18`-cell p50 median sum `155.916 -> 119.784 ms` vs Rust `246.985 -> 225.657 ms`, `0.5308x`).

| Bucket Metric (`ALL all` p50, `aa_stats.py`) | `default` Folio vs Rust (`Ratio`, `1s UB95`, `2s 95% CI`) | `--no-liftoff` Folio vs Rust (`Ratio`, `1s UB95`, `2s 95% CI`) |
| --- | --- | --- |
| `compile` (`ALL all` p50) | `82.638` vs `139.523 ms` (**`0.5947x`**, `UB95=0.6055`, 2s `[0.5809, 0.6088]`) | `76.409` vs `128.927 ms` (**`0.6032x`**, `UB95=0.6142`, 2s `[0.5892, 0.6175]`) |
| `instantiate` (`ALL all` p50) | `7.387` vs `9.363 ms` (**`0.8279x`**, `UB95=0.8986`, 2s `[0.7440, 0.9213]`) | `15.391` vs `12.154 ms` (`1.2523x`, `UB95=1.3130`, 2s `[1.1775, 1.3319]`) |
| `Open` (`ALL all` p50) | `38.520` vs `24.257 ms` (`1.6512x`, `UB95=1.7700`, 2s `[1.5082, 1.8077]`) | `1249.723` vs `663.549 ms` (`1.8879x`, `UB95=1.9421`, 2s `[1.8196, 1.9589]`) |
| `Copy in` / `Copy out` (`ALL all` p50) | `15.464` vs `3.824 ms` (`4.0231x`) / `540.741` vs `557.695 ms` (`1.1024x`) | `374.653` vs `54.288 ms` (`6.9286x`) / `335.969` vs `315.710 ms` (`1.0866x`) |
| Cold `render0` (`ALL all` p50) | `759.226` vs `1096.504 ms` (**`0.6901x`**, `UB95=0.7187`, 2s `[0.6546, 0.7276]`) | `3571.592` vs `4417.540 ms` (**`0.8150x`**, `UB95=0.8240`, 2s `[0.8034, 0.8267]`) |
| Bucket `Render, steady` (`ALL all` p50) | `1007.509` vs `1437.440 ms` (**`0.7124x`**, `UB95=0.7377`, 2s `[0.6807, 0.7455]`) | `717.390` vs `1363.994 ms` (**`0.5378x`**, `UB95=0.5493`, 2s `[0.5232, 0.5529]`) |
| Steady render sum (18-cell mean p50) | `168.951` vs `241.012 ms` (**`0.7010x`**) | `120.125` vs `227.494 ms` (**`0.5280x`**) |
| **18-Cell Steady Geomean (per-round mean)** | **`0.66505x`** (`-14.58%` vs AF `0.77860x`; `16/18 < 1.0x`, `8/18 UB95 < 1.0`) | **`0.37133x`** (`-8.40%` vs AF `0.40539x`; **`18/18 < 1.0x`, `17/18 UB95 < 1.0`**) |
| **18-Cell Steady Geomean (per-round med)** | **`0.62028x`** (`-1.81%` vs AF `0.63170x`; `16/18 < 1.0x`, `9/18 UB95 < 1.0`) | **`0.36655x`** (`-8.35%` vs AF `0.39996x`; **`18/18 < 1.0x`, `17/18 UB95 < 1.0`**) |
| Process CPU (`ALL all` p50) | `3570.129` vs `4500.245 ms` (**`0.8156x`**, `UB95=0.8390`, 2s `[0.7859, 0.8463]`) | `7163.701` vs `7890.521 ms` (**`0.9125x`**, `UB95=0.9224`, 2s `[0.8998, 0.9254]`) |
| Linear Memory (`256 / 1024 / 4096`, MiB) | `vector`: `5.7 / 9.5 / 68.0` vs `4.9 / 12.9 / 118.9`; `page-geometry`: `2.2 / 4.4 / 16.7` vs `3.1 / 7.9 / 31.8` | Identical (`5.7/9.5/68.0`, `2.2/4.4/16.7`) |

<details>
<summary>W1 18-Cell Per-Cell Breakdown (per-round arithmetic mean across <code>iter=2..7</code>, one-sided <code>UB95</code> &amp; two-sided <code>95% CI</code>)</summary>

| Cell | `default` Folio | `default` Rust | `default` Ratio | `default` 1s `UB95` | `default` 2s 95% CI | `--no-liftoff` Folio | `--no-liftoff` Rust | `--no-liftoff` Ratio | `--no-liftoff` 1s `UB95` | `--no-liftoff` 2s 95% CI |
| --- | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | --- |
| `cropbox_rotate_2page p0@256` | 1.420 | 1.714 | 0.9855x | 1.3492 | [0.6544, 1.4842] | 0.128 | 0.185 | **0.6955x** | **0.7303** | [0.6527, 0.7412] |
| `cropbox_rotate_2page p0@1024` | 1.986 | 3.596 | 0.7521x | 1.3274 | [0.3586, 1.5773] | 0.328 | 1.372 | **0.2394x** | **0.2535** | [0.2222, 0.2579] |
| `cropbox_rotate_2page p0@4096` | 3.961 | 4.037 | 0.9197x | 1.0316 | [0.7919, 1.0682] | 0.720 | 3.457 | **0.2265x** | **0.2812** | [0.1708, 0.3003] |
| `cropbox_rotate_2page p1@256` | 0.068 | 0.482 | **0.1335x** | **0.3706** | [0.0353, 0.5052] | 0.036 | 0.102 | **0.3411x** | **0.3726** | [0.3041, 0.3827] |
| `cropbox_rotate_2page p1@1024` | 1.020 | 1.817 | 0.4764x | 1.0489 | [0.1703, 1.3328] | 0.158 | 1.122 | **0.1420x** | **0.1537** | [0.1281, 0.1574] |
| `cropbox_rotate_2page p1@4096` | 1.298 | 2.969 | **0.4819x** | **0.6883** | [0.3028, 0.7669] | 0.280 | 2.293 | **0.1247x** | **0.1372** | [0.1101, 0.1412] |
| `integration_coat_of_arms p0@256` | 14.674 | 14.826 | 0.9783x | 1.0432 | [0.8998, 1.0637] | 12.493 | 13.454 | 0.9551x | 1.0221 | [0.8743, 1.0434] |
| `integration_coat_of_arms p0@1024` | 22.069 | 22.841 | **0.9639x** | **0.9935** | [0.9266, 1.0027] | 20.735 | 23.152 | **0.8970x** | **0.9295** | [0.8564, 0.9396] |
| `integration_coat_of_arms p0@4096` | 64.970 | 85.777 | **0.7477x** | **0.7893** | [0.6968, 0.8024] | 61.849 | 97.557 | **0.6477x** | **0.6575** | [0.6351, 0.6605] |
| `page_rotation_90 p0@256` | 1.439 | 2.495 | 0.6729x | 1.0548 | [0.3746, 1.2089] | 0.162 | 0.256 | **0.6073x** | **0.6484** | [0.5575, 0.6615] |
| `page_rotation_90 p0@1024` | 4.195 | 6.203 | 0.7441x | 1.0841 | [0.4557, 1.2153] | 0.512 | 1.964 | **0.2599x** | **0.2806** | [0.2353, 0.2871] |
| `page_rotation_90 p0@4096` | 6.108 | 13.655 | **0.4621x** | **0.5092** | [0.4072, 0.5244] | 2.116 | 12.246 | **0.1794x** | **0.2010** | [0.1546, 0.2081] |
| `path_rendering_16 p0@256` | 8.905 | 5.672 | 1.5217x | 2.0359 | [1.0411, 2.2240] | 1.105 | 1.299 | **0.8618x** | **0.8840** | [0.8336, 0.8909] |
| `path_rendering_16 p0@1024` | 5.936 | 5.490 | 1.1604x | 1.5515 | [0.7946, 1.6945] | 2.014 | 3.902 | **0.5107x** | **0.5474** | [0.4666, 0.5590] |
| `path_rendering_16 p0@4096` | 14.786 | 39.005 | **0.3770x** | **0.4044** | [0.3440, 0.4131] | 11.977 | 41.200 | **0.2919x** | **0.3112** | [0.2686, 0.3173] |
| `vector_paths p0@256` | 2.387 | 3.686 | 0.7939x | 1.4131 | [0.3745, 1.6834] | 0.207 | 0.344 | **0.6354x** | **0.7030** | [0.5569, 0.7249] |
| `vector_paths p0@1024` | 5.028 | 5.898 | **0.8055x** | **0.9937** | [0.6126, 1.0592] | 0.671 | 2.504 | **0.2738x** | **0.2827** | [0.2626, 0.2854] |
| `vector_paths p0@4096` | 8.701 | 20.848 | **0.4463x** | **0.4838** | [0.4017, 0.4958] | 4.635 | 21.088 | **0.2253x** | **0.2488** | [0.1980, 0.2564] |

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

All 10 raw `.tsv` / `.tsv.gz` archives (`6` Native + `2` R2 canonical `build.sh` vs `2a1daba9` W1 Wasm32 + `2` R1 provenance W1 Wasm32) are stored in private repository [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus) (`a2b3e3a5`, under `sha256/<sha256>`, indexed in `bench-artifacts.tsv`), keeping `packages/folio` in-repo fixtures at `+0 B`:

| Archive | Bytes | Description | SHA-256 | URI |
| --- | ---: | --- | --- | --- |
| `w4-ef54fc95-r2-w1-wasm-default.tsv.gz` | 47,757 | R2 authoritative W1 18-cell paired Wasm32 `default` (`build.sh` `8b3e4359` vs locked `2a1daba9`, `iter=2..7`) | `2be861032371d2fef4928fed22fc4af3a25aca49489422bbff8f9b2013279da4` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/2be861032371d2fef4928fed22fc4af3a25aca49489422bbff8f9b2013279da4` |
| `w4-ef54fc95-r2-w1-wasm-steady.tsv.gz` | 47,473 | R2 authoritative W1 18-cell paired Wasm32 `--no-liftoff` (`build.sh` `8b3e4359` vs locked `2a1daba9`, `iter=2..7`) | `7f67c342b23291f89544ad1805623aa8675c41f049aa83b1c8e3f2f2839c9e8e` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/7f67c342b23291f89544ad1805623aa8675c41f049aa83b1c8e3f2f2839c9e8e` |
| `w4-ef54fc95-w1-wasm-default.tsv.gz` | 47,817 | R1 W1 18-cell paired Wasm32 `default` (`43116af5` vs `38c1d240`, superseded provenance) | `6e9ab7b4faf6323c1b399210619881a4ada73940f175872771dedfcc6f4c5111` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6e9ab7b4faf6323c1b399210619881a4ada73940f175872771dedfcc6f4c5111` |
| `w4-ef54fc95-w1-wasm-steady.tsv.gz` | 48,383 | R1 W1 18-cell paired Wasm32 `--no-liftoff` (`43116af5` vs `38c1d240`, superseded provenance) | `587c8f04454de0dae23e5695d8d35306d1f28153a770f2edbb515e9dd80d1362` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/587c8f04454de0dae23e5695d8d35306d1f28153a770f2edbb515e9dd80d1362` |
| `w4-ef54fc95-linux-native46.tsv` | 7,304 | Linux `x86_64` 46-scenario parity SHA-256 ledger | `5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/5a4f4b0183d800ea4119e4ecdef89cd6807f3e5eff8c8f546ab003e856e5c7ac` |
| `w4-ef54fc95-linux-samples.tsv.gz` | 14,621 | Linux `x86_64` 46-scenario raw paired timing samples | `d078905f584fcafde0eb20b473a240deced1c712f1fff1eadb2dd8d56ddcdc1b` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d078905f584fcafde0eb20b473a240deced1c712f1fff1eadb2dd8d56ddcdc1b` |
| `w4-ef54fc95-linux-ccit4.tsv.gz` | 465 | Linux `x86_64` `image_ccit_4 p0@1024` paired samples | `ca55367e8a11426751993ca50a40ca4b665551d6c44a8f52d3ba63c48ea711df` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/ca55367e8a11426751993ca50a40ca4b665551d6c44a8f52d3ba63c48ea711df` |
| `w4-ef54fc95-mac-native46.tsv` | 7,304 | macOS `arm64` 46-scenario parity SHA-256 ledger | `cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` |
| `w4-ef54fc95-mac-samples.tsv.gz` | 13,224 | macOS `arm64` 46-scenario raw paired timing samples | `7082df99004a6399613df46f3adba2f47240198e47078f03f83950e5aa0b8cca` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/7082df99004a6399613df46f3adba2f47240198e47078f03f83950e5aa0b8cca` |
| `w4-ef54fc95-mac-ccit4.tsv.gz` | 438 | macOS `arm64` `image_ccit_4 p0@1024` paired samples | `4dcc0273fa64c3e65b16172b3b11b0c94722377326333f7a90ac8e01c84a486e` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/4dcc0273fa64c3e65b16172b3b11b0c94722377326333f7a90ac8e01c84a486e` |
