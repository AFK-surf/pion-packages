# Folio W4 Track L Gate Report (`pion@a2532568` + W4 `#83..#101`)

- **Code baseline**: `AFK-surf/pion-packages@903f3f3a540ff8281624e2d92d403e9abf3e6fa7` (accumulates `#83` Track E, `#85` W4 `#7` sparse_strip SWAR/inline, `#86` W4 `#8` jpeg2000/icc, `#93` W4 `#9` folio_syntax operand stack, `#98` W4 `#10` folio_font tokenizers, `#101` W4 `#11` 1-bit/JBIG2).
- **Upgraded `PION_REV`**: `ce0d4eddf16ea071caf483b95c4c7fcc3276c412` -> `a25325684aebd1ab04cb6e12a65493d43df45d75` (includes `pion#482` anonymous zero-page `mmap` for `>256 KiB`, `#483` `ptr_*`/`math_sqrt` leaf inlining, `#495` WasmRegTab, `#496`).
- **Frozen Rust oracle baseline**: `hayro 0.9.0` + `vello_cpu 0.3.0` (`rustup 1.95.0`, `pdf-worker.wasm` `3,101,793 B` raw / `1,489,246 B` `gzip -9` / `1,243,890 B` `brotli -11`).
- **Benchmark harness upgrade (`packages/folio/bench/`)**: `aa_timing.py` adds `--wasm-tier {default,steady,liftoff}` (`steady` passes Node `--no-liftoff`) and `aa_stats.py` discards the first `2` renders (`iterations 2..`) on Wasm32 runs with `--repeat >= 8` to eliminate V8 2nd-render Liftoff->TurboFan tier-up jitter.
- **Hosts**: `linux-x86_64` (`ryzen-8845hs`, pinned core `--cpu 8`), `wasm32-simd128` (`node` on `ryzen-8845hs`, `--cpu 8`, `--cpu 2` for custom `--no-liftoff`), `macos-arm64` (`apple-m5-max`).

## Executive Summary

| Gate | Baseline (`7a164387`) | Current (`903f3f3a` + `pion@a2532568`) | Delta vs `7a164387` / Frozen Rust |
|---|---|---|---|
| Static + CI (`pionc check/test`, `extract-lean`, `toml`, `wasm abi`, `0-FMA`, `check_folio_red`) | 132 pkgs / 7,553 tests | 151 pkgs / 7,869 tests (`0` fail, `0` diag, `0` FMA on x86_64 & arm64) | PASS on both OSes |
| `pdf-worker.wasm` size (raw / `gzip -9` / `brotli -11`) | `1,997,757 B` | `2,028,597 B` / `1,032,359 B` / `915,162 B` (`a253 == ce0d`) | `-34.60%` / `-30.68%` / `-26.43%` vs Rust (`3,101,793 B`); `+1.54%` raw vs `7a16` |
| Parity (`manifest` `201` + `custom` `319x2=638`) | `201/201` + `638/638` | `201/201` (`198 ok + 3 expected`) + `638/638` (`308 match + 6 expected + 5 partial`) | `0` regressions; `0` Folio pixel diffs vs `7a16` on Native 46 |
| W1 Wasm32 (`repeat=8`, `iter 2..7`) | `0.9294x` (default `--repeat 5`) | **Default tier**: bucket sum **`0.9304x [0.8914, 0.9712]`** (`7/18` cells point-est `> 1.0x`; 18-cell geo `0.8163x`). `--no-liftoff` steady control: `0.7787x [0.7131, 0.8505]` (18-cell geo `0.4957x`) | Startup (`default`, per-run): `compile` `0.5442x` (`5.25 vs 9.74 ms`), `instantiate` **`8.63x`** (`7.64 vs 0.88 ms`, `554` data segs), `compile+instantiate` **`1.21x`** (`12.89 vs 10.62 ms`), `Open` **`1.54x`** (`2.78 vs 1.76 ms`) |
| 313 Custom Wasm32 (`@256px` / `@1024px`, `repeat=8`) | `@256`: `227/313`; `@1024`: `299/313` | Mem `<=Rust`: `@256` `266/313 (85.0%)`, `@1024` `301/313 (96.2%)`, max `72.56 vs 411.94 MiB` (`-82.4%`, corpus-wide max per engine, not same file); **`--no-liftoff` true steady** (`308 ok`): `@256` geo **`1.246x`** (sum `1.214x`, `89/308 < Rust`), `@1024` geo **`0.964x`** (sum `0.857x`, `146/308 < Rust`) | Default tier-up window (non-steady `iter 2..7`): `@256` geo `1.038x`, `@1024` geo `1.041x`; `@1024` mem geo `0.656x` (`-34.4%`) |
| Pure toolchain `ce0d4edd -> a2532568` (W1 15 Native / 18 Wasm) | — | Linux geo `0.9582x` (`@4096`: `0.8674x`, `-13.3%`); Mac geo `0.9992x`; Wasm `a253 == ce0d` (`1.0137x`) | `pion#482` cuts `@4096` Linux render `-12.0%..-19.3%` & Mac `path_rendering_16@4096` `-7.0%` |
| `linux-x86_64` Native 46 paired vs Rust `-O3` | `1.6653x` (`1,835.1 ms`) | **1.4109x** (`same_output(34)`: **1.3734x**), sum `1,275.8 vs 2,136.2 ms` (`0.5972x`); point `±5%`: `11W/3T/32L`, strict 95% CI: **`11W/5T/30L`** | Folio vs `7a16`: **0.6466x (`-35.3%`)**, sum `-30.5%` |
| `macos-arm64` Native 46 paired vs Rust `-O3` | `2.6884x` (`1,096.8 ms`) | **1.9052x** (`same_output(34)`: **1.9180x**), sum `1,027.0 vs 874.6 ms` (`1.1742x`); point `±5%`: `6W/1T/39L`, strict 95% CI: **`4W/3T/39L`** | Folio vs `7a16`: **0.8084x (`-19.2%`)**, sum `-6.4%` |

## 1. CI Gates, Binary Sizes, Vectorization & Parity

- **Static & repo checks**: `check_native_sources.py`, `gen_catalog.py --check` (`137` packages), `check_fixture_budget.py`, `gen_psl_index.py --check`, `gen_base_tables.py --check`, `check_folio_deps.py` (`13` packages, `0` errors), plus Python unit suites (`folio/bench/tests` `87`, `folio/cli/bench` `15`, `folio_text/bench` `20`, `folio_font/bench` `31`, `test_folio_checks.py`) — all PASS.
- **`pion@a2532568` compiler/test gates**: `pionc fmt --check .` PASS; `pionc check --json` `ok=True`, `0` diagnostics; `pionc test --json`: `151` packages, `7,869` tests (`7,869` passed, `0` failed, `0` skipped) on both `linux-x86_64` and `macos-arm64`; `extract-lean`, `toml-thread-smoke`, `test_abi.mjs` (`unopt` & `-Oz`), `ct_ssa_check.py`, `check_folio_red.sh` (`red packages=0`) PASS.
- **Native sizes & instruction verification**:
  - `linux-x86_64`: `folio-cli-a253` `3,320,664 B` (`ce0d`: `3,316,456 B`), `libpionrt.a` `57,832 B`, `libpionrt_simd.a` `14,066 B` (Rust `-O3` oracle `6,558,776 B`, debug oracle `5,739,064 B`). Disassembly: `165` AVX2 `%ymm` instructions; **`0` FMA** instructions.
  - `macos-arm64`: `folio-cli-a253` `3,030,720 B`, `libpionrt.a` `60,744 B`, `libpionrt_simd.a` `11,216 B` (Rust `-O3` `4,875,536 B`, debug `4,154,352 B`). All `5` `_pion_simd_*_rgba8` symbols present; `553` NEON vector instructions; **`0` FMA** instructions.
- **`pdf-worker.wasm` (`a253` byte-identical to `ce0d`, SHA-256 `c17316698b22b10b72de2cb6e504bf8dd82d92426a1c78388fbeb8c580840653`)**:
  - Raw: `2,028,597 B` (`Code`: `935,392 B` across `1,366` functions; `Data`: `1,089,153 B` across `554` segments) vs Frozen Rust `3,101,793 B` (`-34.60%`).
  - `gzip -9n`: `1,032,359 B` vs Rust `1,489,246 B` (`-30.68%`). `brotli -q 11`: `915,162 B` vs Rust `1,243,890 B` (`-26.43%`).
- **Cross-target parity**: `201/201` manifest (`198 ok + 3 expected error:open_failed:Decryption`) identical across Linux Native (`a253`/`ce0d`), Linux Wasm32 (`a253`), Mac Native (`a253`/`ce0d`), and `expected.tsv` golden hashes. `custom_review.py` `319 x 2 = 638` runs (`256px` + `1024px`): `308 match + 6 expected_error + 5 partial:unsupported` (`0` regressions).

## 2. Isolated Pure-Toolchain Delta (`ce0d4edd -> a2532568`, Identical Source)

Paired `folio-cli-a253` vs `folio-cli-ce0d` (`2` warmup + `5` measured rounds x `5` repeats) on all `15` W1 Native cells (`cropbox_rotate_2page` `p1`), plus W1 Wasm32 (`steady` `--no-liftoff`, `repeat=8`). Notice `pdf-worker.wasm` is byte-identical between `ce0d` and `a253`, so Wasm32 serves as an A/A repeatability control while Native `@4096` (`64 MiB` framebuffer + large strip allocations) exercises `pion#482` (>256 KiB anonymous `mmap` zero-page allocation).

| Scenario | `px` | Linux `a253` ms | Linux `ce0d` ms | Linux Ratio `[95% CI]` | Linux Cold Ratio | Mac `a253` ms | Mac `ce0d` ms | Mac Ratio `[95% CI]` |
|---|---:|---:|---:|---|---:|---:|---:|---|
| `vector_paths p0` | 256 | 0.381 | 0.407 | 1.126x [0.857, 1.480] (+12.6%) | 1.057x | 0.122 | 0.123 | 1.002x [0.952, 1.054] (+0.2%) |
| `path_rendering_16 p0` | 256 | 1.255 | 1.256 | 0.974x [0.862, 1.099] (-2.6%) | 1.109x | 0.662 | 0.669 | 0.946x [0.849, 1.054] (-5.4%) |
| `integration_coat_of_arms p0` | 256 | 19.790 | 19.703 | 1.008x [0.973, 1.045] (+0.8%) | 1.002x | 9.186 | 8.931 | 1.013x [0.997, 1.030] (+1.3%) |
| `page_rotation_90 p0` | 256 | 0.176 | 0.179 | 0.881x [0.654, 1.186] (-11.9%) | 1.030x | 0.076 | 0.079 | 0.991x [0.957, 1.026] (-0.9%) |
| `cropbox_rotate_2page p1` | 256 | 0.026 | 0.025 | 1.251x [0.679, 2.306] (+25.1%) | 0.896x | 0.015 | 0.015 | 1.029x [1.020, 1.038] (+2.9%) |
| `vector_paths p0` | 1024 | 2.550 | 2.837 | 0.916x [0.862, 0.974] (-8.4%) | 0.858x | 0.436 | 0.433 | 0.997x [0.933, 1.064] (-0.3%) |
| `path_rendering_16 p0` | 1024 | 3.822 | 3.910 | 0.963x [0.928, 0.999] (-3.7%) | 1.000x | 1.074 | 1.132 | 0.960x [0.886, 1.042] (-4.0%) |
| `integration_coat_of_arms p0` | 1024 | 39.994 | 39.845 | 1.077x [0.876, 1.323] (+7.7%) | 0.960x | 14.741 | 14.794 | 1.005x [0.968, 1.043] (+0.5%) |
| `page_rotation_90 p0` | 1024 | 2.824 | 2.833 | 0.924x [0.862, 0.990] (-7.6%) | 0.932x | 0.316 | 0.322 | 0.981x [0.890, 1.081] (-1.9%) |
| `cropbox_rotate_2page p1` | 1024 | 0.858 | 0.870 | 1.003x [0.874, 1.151] (+0.3%) | 0.900x | 0.091 | 0.089 | 1.009x [0.974, 1.044] (+0.9%) |
| `vector_paths p0` | 4096 | 15.374 | 17.741 | 0.863x [0.815, 0.914] (-13.7%) | 0.832x | 3.225 | 2.928 | 1.096x [1.022, 1.176] (+9.6%) |
| `path_rendering_16 p0` | 4096 | 28.232 | 33.006 | 0.834x [0.796, 0.874] (-16.6%) | 0.910x | 6.843 | 7.377 | 0.930x [0.880, 0.984] (-7.0%) |
| `integration_coat_of_arms p0` | 4096 | 136.315 | 141.355 | 0.961x [0.907, 1.017] (-3.9%) | 1.008x | 42.170 | 42.119 | 1.010x [0.982, 1.038] (+1.0%) |
| `page_rotation_90 p0` | 4096 | 8.175 | 9.431 | 0.807x [0.642, 1.014] (-19.3%) | 0.891x | 0.964 | 0.947 | 1.013x [1.003, 1.024] (+1.3%) |
| `cropbox_rotate_2page p1` | 4096 | 1.780 | 1.992 | 0.880x [0.814, 0.952] (-12.0%) | 0.925x | 0.175 | 0.170 | 1.017x [0.955, 1.083] (+1.7%) |
| **Geomean (15 cells / `@4096` 5 cells)** | all | — | — | **0.9582x** (`@4096`: **0.8674x**, `-13.3%`) | — | — | — | **0.9992x** |

- On `linux-x86_64`, all 5 `@4096` scenarios sped up under `a2532568` (`-3.9%` to `-19.3%` steady, `0.8674x` geomean) and 4/5 improved cold start (`0.832x..0.925x`), directly matching `#482` avoiding userspace zero-fill on `>256 KiB` buffers. On `macos-arm64`, `path_rendering_16@4096` improved `-7.0%` (`0.930x [0.880, 0.984]`, cold `-7.5%`), while overall Mac 15-cell geomean stayed flat (`0.9992x`) due to Mach VM 16 KiB fault cost offsetting smaller allocations (`vector_paths@4096` `+9.6%` steady, `-2.4%` cold).

## 3. Wasm32 W1 Methodology & Results (`--wasm-tier default` vs `steady`, `repeat=8`)

With `aa_timing.py --repeat 8` and `aa_stats.py` discarding iterations `0` and `1` (`iterations 2..7`), we report **both** `--wasm-tier default` (real-world default V8 tiering, primary summary position) and `--wasm-tier steady` (`node --no-liftoff`, pure TurboFan steady-state control eliminating mid-flight tier-up):
- **Bucket-sum `ALL all` steady ratio**: **`--wasm-tier default`** gives **`0.9304x [0.8914, 0.9712]`** (`1,385.18 ms` bucket total; **7 of 18 cells have point estimate `> 1.0x`**, 18-cell geo `0.8163x`), `--wasm-tier steady` (`--no-liftoff`) gives **`0.7787x [0.7131, 0.8505]`** (`1,086.47 ms` bucket total; 3/18 cells `> 1.0x`, 18-cell geo `0.4957x`), and the `a253` vs `ce0d` control gives `1.0010x [0.9477, 1.0573]`.
- **Full startup phase breakdown (`--wasm-tier default`, 15 doc×px runs per round)**:
  - `Wasm compile`: **`0.5442x [0.5389, 0.5496]`** (`5.25 vs 9.74 ms` per-run / `78.69 vs 146.07 ms` round sum; `-45.6%` compile work due to `-34.6%` smaller Wasm binary).
  - `Wasm instantiate`: **`8.6305x [8.3240, 8.9482]`** (`7.64 vs 0.88 ms` per-run / `114.60 vs 13.25 ms` round sum; **`554` Data segments** pending follow-up consolidation).
  - `compile + instantiate` combined: **`1.2126x`** (`12.89 vs 10.62 ms` per-run / `193.29 vs 159.32 ms` round sum).
  - `Open`: **`1.5400x [1.5002, 1.5809]`** (`2.78 vs 1.76 ms` per-run / `41.77 vs 26.42 ms` round sum).
  - `Copy doc`: `0.2193x [0.2106, 0.2283]` (`0.06 vs 0.28 ms` per-run / `0.90 vs 4.13 ms` round sum).
  - `Render, cold`: `0.7892x [0.7747, 0.8041]` in `default` (`0.6584x` in `--no-liftoff`, where eager TurboFan compile shifts into `Wasm instantiate` at `~132–212 ms` per round-bucket vs `default` `~14–24 ms`).

| Scenario | `px` | Steady (`--no-liftoff`) F/R ms | Steady Ratio `[95% CI]` | Default F/R ms | Default Ratio | Mem F / R MiB |
|---|---:|---|---|---|---:|---|
| `cropbox_rotate_2page p0` | 256 | 0.150 / 0.190 | **0.780x** [0.736, 0.826] (-22.0%) | 1.312 / 1.379 | 1.093x | 2.2 / 2.8 |
| `cropbox_rotate_2page p1` | 256 | 0.031 / 0.104 | **0.314x** [0.286, 0.345] (-68.6%) | 0.564 / 0.170 | 0.768x | 2.2 / 2.8 |
| `integration_coat_of_arms p0` | 256 | 19.273 / 13.894 | **1.304x** [1.079, 1.576] (+30.4%) | 20.758 / 14.689 | 1.408x | 4.2 / 4.9 |
| `page_rotation_90 p0` | 256 | 0.189 / 0.272 | **0.695x** [0.648, 0.746] (-30.5%) | 0.419 / 1.166 | 0.499x | 2.2 / 3.1 |
| `path_rendering_16 p0` | 256 | 1.979 / 1.410 | **1.339x** [1.141, 1.571] (+33.9%) | 8.649 / 4.977 | 1.731x | 3.4 / 3.3 |
| `vector_paths p0` | 256 | 0.250 / 0.343 | **0.775x** [0.666, 0.902] (-22.5%) | 1.810 / 0.591 | 2.091x | 2.2 / 3.2 |
| `cropbox_rotate_2page p0` | 1024 | 0.502 / 1.509 | **0.341x** [0.333, 0.349] (-65.9%) | 2.778 / 4.015 | 0.704x | 3.9 / 6.4 |
| `cropbox_rotate_2page p1` | 1024 | 0.219 / 1.207 | **0.179x** [0.168, 0.191] (-82.1%) | 0.946 / 1.822 | 0.384x | 3.9 / 6.4 |
| `integration_coat_of_arms p0` | 1024 | 31.396 / 24.492 | **1.266x** [1.207, 1.327] (+26.6%) | 33.765 / 24.321 | 1.452x | 9.4 / 12.9 |
| `page_rotation_90 p0` | 1024 | 0.730 / 2.061 | **0.342x** [0.328, 0.357] (-65.8%) | 5.550 / 5.548 | 0.932x | 4.6 / 7.9 |
| `path_rendering_16 p0` | 1024 | 3.891 / 4.125 | **0.910x** [0.780, 1.061] (-9.0%) | 8.106 / 6.964 | 1.205x | 6.6 / 10.7 |
| `vector_paths p0` | 1024 | 1.031 / 2.726 | **0.363x** [0.328, 0.402] (-63.7%) | 5.170 / 6.708 | 0.758x | 5.4 / 9.2 |
| `cropbox_rotate_2page p0` | 4096 | 0.922 / 3.768 | **0.260x** [0.222, 0.304] (-74.0%) | 3.309 / 4.009 | 0.739x | 6.9 / 12.2 |
| `cropbox_rotate_2page p1` | 4096 | 0.420 / 2.502 | **0.178x** [0.153, 0.207] (-82.2%) | 1.014 / 3.058 | 0.349x | 6.9 / 12.2 |
| `integration_coat_of_arms p0` | 4096 | 89.406 / 102.850 | **0.927x** [0.780, 1.102] (-7.3%) | 90.979 / 88.453 | 1.044x | 67.9 / 118.9 |
| `page_rotation_90 p0` | 4096 | 3.313 / 11.856 | **0.264x** [0.240, 0.289] (-73.6%) | 6.579 / 14.000 | 0.456x | 16.9 / 31.8 |
| `path_rendering_16 p0` | 4096 | 21.357 / 46.628 | **0.495x** [0.393, 0.624] (-50.5%) | 21.246 / 40.928 | 0.538x | 57.5 / 109.8 |
| `vector_paths p0` | 4096 | 6.411 / 21.175 | **0.290x** [0.265, 0.318] (-71.0%) | 12.559 / 22.185 | 0.548x | 28.9 / 55.4 |
| **18-page-cell geomean** | all | — | **0.4957x** (`-50.4%`) | — | **0.8163x** | — |

## 4. 313 Custom PDFs Wasm32 Linear Memory & Latency (`@256px` & `@1024px`, `repeat=8`)

Measured with `run_wasm.mjs --repeat 8` on `linux-x86_64` (`cold` = `compile + instantiate + copy_in + open + render0 + copy0`; `steady` = median of `renders[2..7]`, discarding first 2 renders) under both **`--no-liftoff` true TurboFan steady state** (`w4-a2532568-custom-steady.tsv.gz`, primary steady-state column, pinned `--cpu 2`) and **`default` V8 tier-up window (non-steady)** (`w4-a2532568-custom-mem.tsv.gz`, pinned `--cpu 8`; `iter 2..7` in default mode still catches Liftoff->TurboFan tier-up on fast `@256px` documents, making Rust appear slower than its compiled steady state). All `313` non-decryption-error custom PDFs emit `memory_pages`; latency parity is reported on all `308` PDFs that succeed on page 0 (`5` `partial:unsupported` error on page 0).

- **`@256px`**:
  - Linear memory (`N=313`, identical across tiers): Folio `<=` Rust on **`266/313` (`85.0%`)**, strictly `<` on `258/313`, `>` on `47` (vs `7a16`: `227/313`). Median `2.25` vs `3.38 MiB`, p90 `5.06` vs `5.12 MiB`, max `72.44` (`flate_predictor_bpc_1.pdf`) vs `71.38 MiB` (`flate_predictor_bpc_1.pdf`), geomean **`0.805x`** (`-19.5%`).
  - **True steady (`--no-liftoff`, `N=308 ok`)**: `Folio < Rust` on **`89/308` (`28.9%`)**, geomean **`1.246x`**, total sum **`3,264.3` vs `2,688.1 ms` (`1.214x`)**. Cold (`--no-liftoff`, dominated by eager TurboFan compile): `213/308 (69.2%)`, geo `0.929x`, sum `255,631.2 vs 272,504.0 ms (0.938x)`.
  - *Default V8 tier-up window (non-steady, `N=308 ok`)*: Cold `200/308 (64.9%)`, geo `0.950x`; `iter 2..7` `168/308 (54.5%)`, geo `1.038x`, sum `3,332.7` vs `3,255.6 ms` (`1.024x`).
- **`@1024px`**:
  - Linear memory (`N=313`, identical across tiers): Folio `<=` Rust on **`301/313` (`96.2%`)**, strictly `<` on `300/313`, `>` on `12` (vs `7a16`: `299/313`). Median `6.06` vs `10.12 MiB`, p90 `10.00` vs `12.56 MiB`, max **`72.56` vs `411.94 MiB`** (**`-82.4%`**, **corpus-wide max per engine, not the same file**: Folio max `flate_predictor_bpc_1.pdf` `72.56 MiB` vs Rust max `pattern_shading_type6_2.pdf` `411.94 MiB`), geomean **`0.656x`** (`-34.4%`).
  - **True steady (`--no-liftoff`, `N=308 ok`)**: `Folio < Rust` on **`146/308` (`47.4%`)**, geomean **`0.964x` (`-3.6%`)**, total sum **`15,378.3` vs `17,944.7 ms` (`0.857x`)** (Folio stays faster on heavy Coons/tensor shading meshes, while fast/tiled/font PDFs remain slower; note host loadavg rose to `17.5 -> 35.7` during this run though engines alternated back-to-back on `--cpu 2`). Cold (`--no-liftoff`): `213/308 (69.2%)`, geo `0.915x`, sum `208,581.2 vs 228,506.5 ms (0.913x)`.
  - *Default V8 tier-up window (non-steady, `N=308 ok`)*: Cold `207/308 (67.2%)`, geo `0.909x`; `iter 2..7` `135/308 (43.8%)`, geo `1.041x`, sum `13,170.1` vs `13,260.5 ms` (`0.993x`).
  - All `12` `@1024px` files where Folio memory `>` Rust (highest excess first): `image_ccit_4.pdf` (14.50 vs 9.62 MiB), `pdftc_900k_0907.pdf` (19.12 vs 14.88 MiB), `filter_flate_1bit.pdf` (16.38 vs 12.81 MiB), `tile_clamp_bug.pdf` (24.62 vs 21.62 MiB), `image_jbig2_crash.pdf` (13.31 vs 11.19 MiB), `stream_jpx_6.pdf` (17.00 vs 14.94 MiB), `flate_predictor_bpc_1.pdf` (72.56 vs 71.38 MiB), `issue_missing_jpeg_image.pdf` (9.56 vs 8.75 MiB), `image_inline_5.pdf` (8.62 vs 8.25 MiB), `pdftc_900k_1016_page_3.pdf` (11.88 vs 11.56 MiB), `stream_flate_bpc_1.pdf` (12.56 vs 12.25 MiB), `mask_reuse.pdf` (6.56 vs 6.38 MiB).

## 5. Native `x86_64` & `arm64` 46-Scenario Paired Gate (+ `image_ccit_4`)

Paired execution (`2` warmup + `5` measured rounds x `5` repeats, alternating order, pinned CPU on Linux). `same_output=1` marks exact SHA-256 pixel parity (`34/46`); the remaining `12` are known Rust FMA rounding diagnostics (`diag-fma`; Folio is compiled `0-FMA` on both targets). Plus `image_ccit_4 p0@1024` paired: Linux `21.181 vs 6.955 ms` (**`3.091x`** `[2.796, 3.418]`, `+209.1%`), Mac `12.704 vs 3.753 ms` (**`3.329x`** `[3.167, 3.500]`, `+232.9%`).

| Scenario | `px` | Parity | Linux Folio/Rust ms | Linux Ratio `[95% CI]` | Mac Folio/Rust ms | Mac Ratio `[95% CI]` |
|---|---:|:---:|---|---|---|
| `vector_paths p0` | 256 | same | 0.330 / 0.187 | 1.723x [1.431, 2.074] (+72.3%) | 0.157 / 0.099 | 1.695x [1.571, 1.830] (+69.5%) |
| `vector_paths p0` | 1024 | diag-fma | 2.278 / 0.951 | 2.362x [2.123, 2.628] (+136.2%) | 0.505 / 0.502 | 1.029x [0.964, 1.099] (+2.9%) |
| `vector_paths p0` | 4096 | diag-fma | 13.494 / 10.364 | 1.307x [1.278, 1.338] (+30.7%) | 3.523 / 2.121 | 1.649x [1.473, 1.847] (+64.9%) |
| `path_rendering_16 p0` | 256 | same | 1.157 / 0.405 | 2.770x [2.606, 2.943] (+177.0%) | 0.853 / 0.264 | 3.010x [2.747, 3.298] (+201.0%) |
| `path_rendering_16 p0` | 1024 | same | 3.353 / 3.157 | 1.041x [0.952, 1.139] (+4.1%) | 1.315 / 0.695 | 1.787x [1.671, 1.911] (+78.7%) |
| `path_rendering_16 p0` | 4096 | same | 26.550 / 69.836 | 0.377x [0.362, 0.394] (-62.3%) | 8.153 / 4.527 | 1.728x [1.523, 1.960] (+72.8%) |
| `integration_coat_of_arms p0` | 256 | same | 18.098 / 5.873 | 3.050x [2.896, 3.213] (+205.0%) | 10.644 / 3.806 | 2.882x [2.733, 3.039] (+188.2%) |
| `integration_coat_of_arms p0` | 1024 | diag-fma | 34.518 / 11.288 | 3.120x [3.022, 3.221] (+212.0%) | 17.462 / 5.515 | 3.020x [2.767, 3.297] (+202.0%) |
| `integration_coat_of_arms p0` | 4096 | diag-fma | 121.953 / 91.212 | 1.314x [1.260, 1.369] (+31.4%) | 45.360 / 16.575 | 2.698x [2.368, 3.073] (+169.8%) |
| `page_rotation_90 p0` | 256 | same | 0.183 / 0.154 | 1.144x [0.879, 1.488] (+14.4%) | 0.087 / 0.050 | 1.790x [1.597, 2.007] (+79.0%) |
| `page_rotation_90 p0` | 1024 | diag-fma | 1.688 / 2.279 | 0.745x [0.660, 0.842] (-25.5%) | 0.345 / 0.334 | 1.058x [1.008, 1.111] (+5.8%) |
| `page_rotation_90 p0` | 4096 | same | 7.508 / 17.853 | 0.417x [0.375, 0.464] (-58.3%) | 1.053 / 1.006 | 1.068x [1.021, 1.116] (+6.8%) |
| `cropbox_rotate_2page p1` | 256 | same | 0.024 / 0.039 | 0.587x [0.512, 0.673] (-41.3%) | 0.017 / 0.021 | 0.761x [0.717, 0.808] (-23.9%) |
| `cropbox_rotate_2page p1` | 1024 | same | 0.672 / 1.165 | 0.585x [0.548, 0.625] (-41.5%) | 0.098 / 0.125 | 0.805x [0.777, 0.835] (-19.5%) |
| `cropbox_rotate_2page p1` | 4096 | same | 1.694 / 2.818 | 0.581x [0.556, 0.608] (-41.9%) | 0.185 / 0.343 | 0.546x [0.525, 0.567] (-45.4%) |
| `text_standard14 p0` | 1024 | same | 5.460 / 4.358 | 1.348x [1.226, 1.484] (+34.8%) | 2.232 / 1.260 | 1.981x [1.788, 2.195] (+98.1%) |
| `font_type1_10 p0` | 1024 | same | 11.734 / 6.422 | 1.879x [1.788, 1.974] (+87.9%) | 6.363 / 2.329 | 2.658x [2.522, 2.802] (+165.8%) |
| `fonts_type1_latex p0` | 1024 | same | 15.355 / 8.733 | 1.766x [1.443, 2.162] (+76.6%) | 10.044 / 5.449 | 1.833x [1.744, 1.927] (+83.3%) |
| `font_truetype_7 p1` | 1024 | same | 9.750 / 5.938 | 1.643x [1.617, 1.670] (+64.3%) | 5.852 / 2.454 | 2.300x [2.135, 2.478] (+130.0%) |
| `font_type1_cff_5 p0` | 1024 | same | 5.211 / 3.958 | 1.373x [1.238, 1.522] (+37.3%) | 2.394 / 1.104 | 2.136x [2.054, 2.221] (+113.6%) |
| `pdfjs_cid_cff p0` | 1024 | same | 1.577 / 2.602 | 0.604x [0.568, 0.642] (-39.6%) | 0.402 / 0.454 | 0.874x [0.744, 1.028] (-12.6%) |
| `font_type3_filled_glyphs p0` | 1024 | diag-fma | 13.366 / 13.610 | 0.999x [0.935, 1.067] (-0.1%) | 9.544 / 6.971 | 1.392x [1.316, 1.474] (+39.2%) |
| `pdfjs_simpletype3font p0` | 1024 | same | 1.241 / 2.133 | 0.600x [0.488, 0.738] (-40.0%) | 0.139 / 0.332 | 0.430x [0.416, 0.443] (-57.0%) |
| `font_vertical p0` | 1024 | diag-fma | 7.069 / 2.240 | 3.174x [3.001, 3.356] (+217.4%) | 2.441 / 1.090 | 2.265x [2.104, 2.439] (+126.5%) |
| `font_cid_2 p0` | 1024 | same | 2.205 / 2.127 | 1.013x [0.941, 1.090] (+1.3%) | 0.875 / 0.531 | 1.630x [1.532, 1.735] (+63.0%) |
| `pdfjs_arabiccidtruetype p0` | 1024 | same | 4.063 / 3.797 | 1.065x [0.975, 1.164] (+6.5%) | 1.684 / 0.978 | 1.708x [1.591, 1.834] (+70.8%) |
| `image_rgb8_jpg p0` | 1024 | same | 10.303 / 4.232 | 2.405x [2.205, 2.622] (+140.5%) | 3.651 / 0.926 | 3.909x [3.623, 4.218] (+290.9%) |
| `image_cmyk_icc_jpg p0` | 1024 | diag-fma | 31.244 / 17.440 | 1.721x [1.467, 2.020] (+72.1%) | 15.016 / 7.207 | 2.078x [2.023, 2.135] (+107.8%) |
| `pdfjs_cmykjpeg p0` | 1024 | diag-fma | 4.182 / 2.684 | 1.565x [1.512, 1.620] (+56.5%) | 1.724 / 0.555 | 3.028x [2.888, 3.174] (+202.8%) |
| `stream_jpx_5 p0` | 1024 | diag-fma | 53.527 / 22.327 | 2.398x [2.343, 2.455] (+139.8%) | 34.295 / 17.042 | 1.992x [1.848, 2.147] (+99.2%) |
| `stream_jpx_1 p2` | 1024 | same | 11.589 / 5.946 | 1.949x [1.898, 2.002] (+94.9%) | 6.758 / 2.402 | 2.703x [2.559, 2.855] (+170.3%) |
| `image_ccit_3 p0` | 1024 | same | 12.954 / 3.873 | 3.352x [3.136, 3.583] (+235.2%) | 8.659 / 2.585 | 3.311x [3.221, 3.404] (+231.1%) |
| `pdfjs_ccitt_EndOfBlock_false p0` | 1024 | same | 3.865 / 1.084 | 3.665x [3.521, 3.815] (+266.5%) | 1.347 / 0.547 | 2.486x [2.157, 2.865] (+148.6%) |
| `image_jbig2_crash p0` | 1024 | same | 22.266 / 8.249 | 2.703x [2.652, 2.755] (+170.3%) | 14.880 / 5.553 | 2.617x [2.353, 2.909] (+161.7%) |
| `image_jbig2_2 p0` | 1024 | same | 42.328 / 14.799 | 2.885x [2.825, 2.947] (+188.5%) | 26.582 / 11.576 | 2.353x [2.179, 2.540] (+135.3%) |
| `mask_luminosity p0` | 1024 | same | 10.003 / 6.210 | 1.653x [1.471, 1.856] (+65.3%) | 6.670 / 1.934 | 3.491x [3.344, 3.644] (+249.1%) |
| `resvg_masking_mask_with_image p0` | 1024 | same | 11.677 / 7.026 | 1.689x [1.528, 1.866] (+68.9%) | 6.082 / 1.798 | 3.329x [3.189, 3.475] (+232.9%) |
| `image_rgba8_icc p0` | 1024 | same | 8.409 / 4.460 | 1.847x [1.723, 1.981] (+84.7%) | 3.332 / 1.082 | 3.116x [3.051, 3.182] (+211.6%) |
| `pdfjs_alphatrans p0` | 1024 | same | 3.549 / 2.865 | 1.306x [1.092, 1.561] (+30.6%) | 1.494 / 0.655 | 2.211x [2.078, 2.353] (+121.1%) |
| `pattern_shading_type2_many p0` | 1024 | same | 22.684 / 9.203 | 2.352x [2.121, 2.609] (+135.2%) | 14.729 / 4.325 | 3.420x [3.322, 3.521] (+242.0%) |
| `pattern_shading_type6_2 p0` | 1024 | diag-fma | 570.720 / 1686.352 | 0.343x [0.323, 0.365] (-65.7%) | 672.594 / 732.348 | 0.937x [0.803, 1.093] (-6.3%) |
| `pattern_tiling_nested p0` | 1024 | same | 26.028 / 6.362 | 3.923x [3.436, 4.479] (+292.3%) | 11.385 / 1.682 | 6.835x [6.609, 7.069] (+583.5%) |
| `pdfjs_freeculture p1` | 1024 | same | 8.060 / 5.883 | 1.409x [1.238, 1.604] (+40.9%) | 3.741 / 1.958 | 1.727x [1.143, 2.609] (+72.7%) |
| `corpus_0004641 p43` | 1024 | diag-fma | 108.324 / 48.769 | 2.342x [2.026, 2.708] (+134.2%) | 61.135 / 20.588 | 3.358x [2.525, 4.465] (+235.8%) |
| `encrypted_aes_256 p0` | 1024 | same | 2.094 / 3.154 | 0.704x [0.607, 0.816] (-29.6%) | 0.601 / 0.523 | 1.089x [1.000, 1.184] (+8.9%) |
| `xref_invalid_offsets p0` | 1024 | same | 1.472 / 1.807 | 0.815x [0.699, 0.950] (-18.5%) | 0.561 / 0.388 | 1.528x [1.189, 1.963] (+52.8%) |
| **TOTAL (46 scenarios)** | all | 34+12 | **1275.81 / 2136.23** (`0.5972x`) | **1.4109x** (`same34`: `1.3734x`) | **1026.96 / 874.61** (`1.1742x`) | **1.9052x** (`same34`: `1.9180x`) |

### Track F (`7a164387`) -> Track L (`903f3f3a` + `a2532568`) Comparison & Honest Regressions
- **`0` Folio SHA-256 pixel diffs** across all 46 Native scenarios on both Linux and Mac.
- **`W/T/L` classification rules** (across 46 scenarios):
  - **Point-estimate `±5%` rule** (`<0.95x` win, `0.95–1.05x` tie, `>1.05x` loss): Linux **`11W/3T/32L`**, Mac **`6W/1T/39L`**.
  - **Strict 95% CI rule** (`UB95 < 1.0x` win, CI straddles `1.0x` tie, `LB95 > 1.0x` loss): Linux **`11W/5T/30L`**, Mac **`4W/3T/39L`**.
- **Wins (`7a16 -> a253`)**: Linux geomean improved `1.6653x -> 1.4109x` (Folio self-geomean **`0.6466x` / `-35.3%`**, sum `1,835.1 -> 1,275.8 ms`, `12W/1T/33L -> 11W/3T/32L` point / `11W/5T/30L` strict CI — led by `path_rendering_16@256` `5.53 -> 1.16 ms` / `0.209x`, `image_ccit_3` `59.48 -> 12.95 ms` / `0.218x`, `image_jbig2_crash` `75.90 -> 22.27 ms` / `0.293x`, `image_jbig2_2` `136.06 -> 42.33 ms` / `0.311x`). Mac geomean improved `2.6884x -> 1.9052x` (Folio self-geomean **`0.8084x` / `-19.2%`**, sum `1,096.8 -> 1,027.0 ms`, `4W/1T/41L -> 6W/1T/39L` point / `4W/3T/39L` strict CI — led by `image_ccit_3` `33.27 -> 8.66 ms` / `0.260x`, `image_jbig2_2` `83.42 -> 26.58 ms` / `0.319x`, `image_rgba8_icc` `7.88 -> 3.33 ms` / `0.423x`, `image_rgb8_jpg` `8.07 -> 3.65 ms` / `0.452x`).
- **Honest regressions vs `7a16`**: `@4096` coarse/wide-canvas vector cells slowed relative to `7a16` even after `#482` helped: `path_rendering_16@4096` (`14.83 -> 26.55 ms` Linux, `6.37 -> 8.15 ms` Mac), `vector_paths@4096` (`9.64 -> 13.49 ms` Linux, `1.96 -> 3.52 ms` Mac), `integration_coat_of_arms@4096` (`90.40 -> 121.95 ms` Linux), and Mac `pattern_shading_type6_2` (`508.38 -> 672.59 ms`; note Rust on that single Coons-mesh PDF also moved from `~480-732 ms` across runs). Both `path_rendering_16@4096` and `coat_of_arms@4096` are profiled directly in section 6.

## 6. `apple-m5-max` (`arm64`) `folio_prof` W3A+W3B Hotspot Attribution & Next-Wave Targets

Fresh W3A (`--profile=cpu,alloc`, `cpu_ms ~1.1–3.1s`) + W3B (`--profile=rc`) + clean uninstrumented baseline (`--repeat 6`) across 9 representative slower Native cells on `macos-arm64`:

| Cell | Clean ms | Managed MiB / Allocs | Backing MiB | Top CPU ex-SHA Symbols | RC Ops (reps) & Top RC Site |
|---|---:|---|---:|---|---|
| `pattern_tiling_nested_p0_1024` | 9.30 | 12.25 / 228,578 | 684.39 | `image_bilinear_at` 28.2%, `floor_f32` 26.8%, `image_coord_rcp` 22.5%, `ImagePaint::fill_sampled_span` 12.5% | inc 61,115 / dec 77,639 (10x); `Tiles::push_row_extents` 6.1% |
| `image_rgb8_jpg_p0_1024` | 3.33 | 31.11 / 740,284 | 1368.70 | `ImagePaint::fill_sampled_span` 71.2%, `copy_words` 3.3%, `pion_simd_over_rgba8` 3.3%, `pion_prof_record_stack` 3.1% | inc 187,831 / dec 213,761 (10x); `ScanState::decode_block` 18.7% |
| `mask_luminosity_p0_1024` | 6.05 | 11.57 / 213,100 | 1924.34 | `composite_px` 50.1%, `Renderer::draw_soft_mask` 28.5%, `Fine::composite_layer` 7.5%, `copy_words` 2.7% | inc 111,421 / dec 123,317 (10x); `Fine::paint_fill` 6.5% |
| `image_ccit_3_p0_1024` | 8.16 | 3.80 / 70,005 | 1325.51 | `weight_sum` 16.4%, `vertical_row` 15.4%, `ImagePaint::fill_sampled_span` 15.3%, `gray_taps` 13.8% | inc 267,026 / dec 272,957 (10x); `read_2d_line` 33.9% |
| `image_cmyk_icc_jpg_p0_1024` | 14.23 | 13.84 / 331,602 | 1025.96 | `decode_hex_opt` 34.9%, `copy_words` 29.9%, `[external]` 20.1%, `bake_lut4_17_mft` 8.5% | inc 116,948 / dec 134,771 (5x); `ScanState::decode_block` 19.9% |
| `font_type1_10_p0_1024` | 5.47 | 1197.56 / 19,230,481 | 1525.54 | `pion_prof_record_stack` 25.7%, `pion_prof_capture_stack` 15.3%, `[external]` 10.1%, `source_over_masked` 7.0% | inc 2,039,207 / dec 3,002,904 (10x); `intersect_with` 5.7% |
| `corpus_0004641_p43_1024` | 49.48 | 81.75 / 1,491,368 | 2356.55 | `horizontal_rgb_row` 19.3%, `lift_h_97` 14.0%, `lift_v_97_range` 11.9%, `[external]` 9.2% | inc 255,938 / dec 463,562 (3x); `decode_bands` 6.5% |
| `integration_coat_of_arms_p0_4096` | 39.33 | 224.21 / 4,704,162 | 2475.54 | `copy_words` 33.4%, `strip_render` 22.2%, `[external]` 8.4%, `Tiles::sort_tiles` 4.3% | inc 3,401,812 / dec 4,074,950 (5x); `Tiles::push_row_extents` 12.3% |
| `path_rendering_16_p0_4096` | 6.59 | 165.76 / 3,608,840 | 8390.99 | `fill_words` 41.4%, `copy_words` 22.6%, `[external]` 15.9%, `pion_prof_record_stack` 3.5% | inc 342,120 / dec 463,771 (5x); `Ctx::interpret` 7.2% |

### Concrete Next-Wave Attribution (Pion Toolchain vs Folio Libraries)
1. **Pion toolchain / runtime targets**:
   - **Value-type / unboxed array & tuple passing in hot inner loops**: `font_type1_10` still churns `~6.0 MiB / ~96K` managed objects per page (`467.5 MiB / 8.89M` `String` across `200` reps) with `~500K RC ops/page`; `Tiles::push_row_extents` (`sparse_strip:308`, `24.68%` of RC on `coat_of_arms@4096`), `ScanState::decode_block` (`jpeg:296/305`, `~33%` RC on `image_rgb8_jpg`), `read_2d_line` / `FaxLine::advance` (`ccitt`, `57.4%` RC on `image_ccit_3`), and `Ctx::interpret` / `ContentParser::dispatch` (`19.6%` RC on `path_rendering_16@4096`) show compiler borrow/escape elision of short-lived slices/structs remains high leverage.
   - **Wide `memcpy`/`memset` lowering for `<=256 KiB` & reused buffers**: `#482` helped >256 KiB anonymous mmaps (`-7.0%..-16.6%` `@4096`), leaving `fill_words` (`41.4%`) + `copy_words` (`22.6%`) = `64.0%` on `path_rendering_16@4096`, `copy_words` `33.4%` on `coat_of_arms@4096`, and `copy_words` `29.9%` on `image_cmyk_icc_jpg` bound in scalar/word loops instead of SIMD stores or unzeroed buffer reuse.
   - **Scalar FP/pixel auto-vectorization or intrinsics**: `floor_f32` (`26.8%`) + `image_bilinear_at` (`28.2%`) + `image_coord_rcp` (`22.5%`) in `pattern_tiling_nested`, `ImagePaint::fill_sampled_span` (`71.2%` on `image_rgb8_jpg`), and `composite_px` (`50.1%`) + `draw_soft_mask` (`28.5%`) on `mask_luminosity` all await NEON/AVX2/wasm-simd vectorization.
2. **Folio / `sparse_strip` algorithmic targets**:
   - **Tiled image sampler & soft-mask SIMD kernels** (`sparse_strip`): replace per-pixel `image_bilinear_at` + `floor_f32` + `image_coord_rcp` and `composite_px` (`mask_luminosity`) with affine span-stepping + `pion_simd` premultiplied RGBA8 compositing.
   - **`image_cmyk_icc_jpg` (`decode_hex_opt` `34.9%`, `bake_lut4_17_mft` `8.5%`)** & **1-bit CCITT/JBIG2 resampling (`weight_sum` `16.4%`, `vertical_row` `15.4%`, `gray_taps` `13.8%`)**: cache baked CMYK LUTs per ICC profile and specialize 1-bit fast path without generic multi-tap float weights when nearest/integer box suffices.
   - **`@4096` coarse zeroing & Enum boxing (`coat_of_arms@4096` `188.0 MiB / 4.10M Enum` over `35` reps; `path_rendering_16@4096` `8.39 GiB` backing over `150` reps)**: avoid clearing untouched `@4096` tiles (`fill_words` `41.4%`) and unbox tile-command enums into flat packed `Array[UInt]`/`FixedArray`.
   - **`tile_clamp_bug.pdf` Wasm32 memory (`@256px`: `16.88 vs 9.12 MiB`; `@1024px`: `24.62 vs 21.62 MiB`)**: dedicated clamp/tiling allocation fix for one of the top Wasm memory outliers.

## 7. Archived Artifacts (`packages/folio/bench/reports/`)
- Reproducible TSV/TSV.GZ archives: `w4-a2532568-linux-samples.tsv.gz`, `w4-a2532568-linux-native46.tsv`, `w4-a2532568-linux-ccit4.tsv.gz`, `w4-a2532568-mac-samples.tsv.gz`, `w4-a2532568-mac-native46.tsv`, `w4-a2532568-mac-ccit4.tsv.gz`, `w4-a2532568-custom-mem.tsv.gz`, `w4-a2532568-custom-steady.tsv.gz`, `w4-a253-toolchain-linux-samples.tsv.gz`, `w4-a253-toolchain-mac-samples.tsv.gz`, `w4-a2532568-w1-wasm-default.tsv.gz`, `w4-a2532568-w1-wasm-steady.tsv.gz`, `w4-a253-toolchain-w1-wasm.tsv.gz`.

