# Folio W4 Track AQ Gate Report (`pion@cd90f684`)

- **Date**: 2026-12-09 (UTC)
- **Target `PION_REV`**: [`AFK-surf/pion@cd90f684cfbd4507f3016b6e83ae2e01a9d06b86`](https://github.com/AFK-surf/pion/commit/cd90f684cfbd4507f3016b6e83ae2e01a9d06b86) (`AFK-surf/pion#554` — Wasm32 Frontier/Sub-Arena tail-pinning removal, removal of 32-page speculative over-growth, and best-fit lowest-address front-splitting; **ABI v5** / `PION_WASM_RT_ABI = 5`)
- **`AFK-surf/pion-packages` base**: [`91952178bd7a8aace5875a453bc50287c6dca56f`](https://github.com/AFK-surf/pion-packages/commit/91952178bd7a8aace5875a453bc50287c6dca56f) (includes `#150/#151/#152/#153/#154`)
- **Locked Rust reference**: `AFK-surf/monoid@2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80` (`ci-pdf-worker.wasm` `3,101,793 B`; native `-O3` oracle `folio-rust-oracle-o3`)
- **Prior gate reference**: Track AK (`pion@ef54fc95954638c42afe78b2afb64ce9aa32cca4`), reported in [`w4-pion-rev-ef54fc95-gate.md`](./w4-pion-rev-ef54fc95-gate.md) (plus same-codebase pre-`#554` comparison against `ef54fc95` on `91952178`)
- **Archives**: All `14` raw `.tsv` / `.tsv.gz` / `.json.gz` files (`395,840 B` total) are stored in [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus/commit/659f5ee11ca85979e08a27982eef8f4176040192) (`ce13536b` + `659f5ee1`) under `sha256/<sha256>` (indexed in `bench-artifacts.tsv`, keeping in-repo `packages/folio` fixtures `+0 B`).

---

## 0. Code & Host RT Synchronization Audit

- **`.github/workflows/ci.yml`**: Upgraded `PION_REV` from `ef54fc95954638c42afe78b2afb64ce9aa32cca4` to `cd90f684cfbd4507f3016b6e83ae2e01a9d06b86`.
- **Host Wasm RT (`pion_wasm_rt*.mjs`) & Two-Layer ABI Checks**: Audited the full repository (`git grep` for `pion_wasm_rt`, `PION_WASM_RT`, `__pion_rt_abi`); `AFK-surf/pion-packages` does not vendor checked-in `pion_wasm_rt*.mjs` copies. CI dynamically fetches `pion_wasm_rt.mjs` from `AFK-surf/pion@$PION_REV`. Note the two distinct ABI checks:
  1. `packages/folio/worker/test_abi.mjs` verifies the zero-import release worker's (`pdf-worker.wasm`) Folio application protocol contract (`abi_version() == 1`, `WebAssembly.Module.imports(module) == []`) on both raw and Binaryen `-Oz` outputs.
  2. Pion Wasm runtime **ABI v5** (`export const PION_WASM_RT_ABI = 5`, checking module export `__pion_wasm_rt_abi.value == 5` and world import `__pion_rt_abi_v5`) is exercised by runtime-imported CLI/test binaries (`pionc test --target wasm32` and `wasm_smoke` `150/150`) paired with `cd90f684`'s `pion_wasm_rt.mjs`. No package source adaptation was needed anywhere in the workspace.
- **P2 Report Typo Fix (`#150` Astra review)**: Corrected line 109 of `packages/folio/bench/reports/w4-pion-rev-ef54fc95-gate.md` from `16/18` to `17/18` for the `default` per-round median `< 1.0x` count.

---

## 1. Dual-Architecture CI, ASan+LSan & Parity Gates

| Gate / Suite | `linux-x86_64` | `macos-arm64` | `wasm32` |
|---|---:|---:|---:|
| `pionc fmt --check .` | PASS | PASS | — |
| `pionc check --json .` | `ok=True`, `0` diags | `ok=True`, `0` diags | — |
| `pionc test --only-pkg` (`151` pkgs) | **`8,115 / 8,115`** (`0` failed, `0` skipped) | **`8,115 / 8,115`** (`0` failed, `0` skipped) | **`8,113 / 8,114`** (`460 / 460` PDF/image in 9 pkgs; sole fail pre-existing `texmath security: deep nesting depth guard`) |
| `thread_smoke` (`12` pkgs) | `12 / 12` (`wrong=0`) | `12 / 12` (`wrong=0`) | — |
| `wasm_smoke` (`150` pkgs) | — | — | `150 / 150` PASS |
| `extract-lean` | `58 / 58` PASS | — | — |
| `ct_ssa_check.py` | PASS (`0` bad) | — | PASS (`0` bad) |
| `check_folio_red.sh` | `0` red | — | — |
| `packages/folio/worker/test_abi.mjs` + runtime ABI v5 | — | — | `test_abi.mjs` PASS (`abi_version()==1`, `0` imports, raw & `-Oz`); runtime `__pion_wasm_rt_abi.value==5` PASS via `pion_wasm_rt.mjs` (`pionc test --target wasm32` / `wasm_smoke 150/150`) |
| True No-Slab ASan+LSan (`-DPION_USE_SLAB=0 -fsanitize=address,leak`) | **`827 / 827`** across 9 pkgs (`sparse_strip 173`, `folio_interpret 33`, `folio_render 229`, `folio 9`, `flate 31`, `folio_syntax 64`, `ccitt 68`, `jbig2 204`, `jpeg2000 16`) | — | — |
| Python `unittest` (`folio`, `cli`, `folio_text`, `folio_font`) | **`154 / 154`** (`88 + 15 + 20 + 31`) | — | — |
| Required SIMD symbols & FMA check | `11` syms (`7/7` required), `AVX2 ymm=235`, `FMA=0` | `8` syms (`7/7` required), `NEON=823`, `FMA=0` | `FMA=0`, `0` imports, `11` exports |
| `201`-scenario manifest parity | **`201 / 201`** (`198 ok + 3 expected_error`, `0` diff) | **`201 / 201`** (`0` diff) | **`201 / 201`** (`0` diff vs Linux Native & vs `2a1daba9`) |
| `638`-case custom parity (vs expected + Rust `-O3` oracle / `2a1daba9`; ledger `w4-cd90f684-custom-review.tsv.gz`) | **`502` Exact + `114` Diff(O3/FMA)** vs Linux Rust `-O3` (`616 ok`) + `10` `partial:unsupported` + `12` `expected_error`; **`0` hard_bad**, cross-arch SHA diffs `0 / 638` (`576def55…`) | **`501` Exact + `115` Diff(O3/FMA)** vs Mac Rust `-O3` (`616 ok`; sole class change `stream_jpx_6.pdf p0@256`) + `10` `partial:unsupported` + `12` `expected_error`; **`0` hard_bad**, `0 / 638` diffs vs Linux Folio | **`616` match** vs Linux/Mac Folio (`0` diffs) + **`10` `error:other`** (`partial:unsupported` vs Rust `2a1daba9` `ok`) + **`12` `error:open_failed:Decryption`** |
| `46`-cell + `image_ccit_4` Native SHA parity | `34 / 46 Exact`, `ccit4` Exact `22eb3678…` | `34 / 46 Exact`, `0 / 46` Folio diffs vs Linux, `ccit4` Exact `22eb3678…` | — |

- Custom `638` parity & partial details (see archived [`w4-cd90f684-custom-review.tsv.gz`](https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6f101595683e4e1892691e0b06fddc4c5ed3f43db582b9067c26fbb486413005)): Folio Linux and Folio Mac are 100% byte-for-byte identical across all `638` cases (`0` cross-arch diffs). On the `616 ok` cases, Linux Rust `-O3` agrees with Folio on `502 / 616` (`114` O3/FMA diffs), while Mac Rust `-O3` agrees on `501 / 616` (`115` O3/FMA diffs) — the sole difference in classification is `stream_jpx_6.pdf p0@256`, where Folio (Linux & Mac) and Linux Rust `-O3` all emit SHA `50a5962d…` while Mac Rust `-O3` emits `3932b979…`. On the `10 partial` cases (`expected = partial:unsupported`), Native `folio-cli` reports `partial:unsupported`, release worker `pdf-worker.wasm` intentionally rejects via `error:other` (per ABI v1 contract), and locked Rust worker `2a1daba9` returns `ok`; all `12 expected_error` cases return `error:open_failed:Decryption` across all 4 engines.

- ASan+LSan runtime object check: `nm pion_rt.o | grep -i slab` shows only the 5 `malloc`-backed `pion_slab_raw_*` wrappers (`-DPION_USE_SLAB=0`).
- Cross-target Folio Native consistency: both Linux (`3,430,040 B` `folio-cli`) and Mac (`3,093,608 B` `folio-cli`) produced byte-for-byte identical RGBA hashes (`0 / 46` diffs + `576def55b98e7b73a3a90da837a0666195bcf07bb35600bd76903cfb6b2185a5` on custom-638).

---

## 2. Wasm32 `pdf-worker.wasm` Binary Size (`packages/folio/worker/build.sh`)

Built identically on Linux and macOS paths via `packages/folio/worker/build.sh` (`Binaryen 125` `wasm-opt -Oz`):
- `pdf-worker.wasm` SHA-256: `8cb30c10507e426f9cdc9caabdde5c1c68f38b7fe55ed3e5444e1f5c8f962751`

| Metric | Track AK (`pion@ef54fc95`) | Track AQ (`pion@cd90f684`) | Locked Rust (`2a1daba9`) | AQ vs AK | AQ vs Rust |
|---|---:|---:|---:|---:|---:|
| Raw size (B) | `2,056,414` | **`2,080,320`** | `3,101,793` | `+23,906 B` (`+1.16%`) | **`0.6707x` (`-32.93%`)** |
| GNU `gzip -9nc` (B) | `1,041,620` | **`1,049,592`** | `1,489,246` | `+7,972 B` (`+0.77%`) | `0.7048x` (`-29.52%`) |
| Node `gzip-9` (B) | `1,040,424` | **`1,048,737`** | — | `+8,313 B` (`+0.80%`) | — |
| `brotli -11` (B) | `902,008` | **`909,865`** | `1,243,890` | `+7,857 B` (`+0.87%`) | **`0.7315x` (`-26.85%`)** |
| `Code` section (B / fns) | `990,466` / `1,463` | `1,014,130` / `1,485` | `1,916,695` / `4,084` | `+23,664 B` (`+22` fns) | `0.5291x` |
| `Data` section (B / segs) | `1,061,508` / `92` | `1,061,590` / `92` | `1,178,033` | `+82 B` (`+0` segs) | `0.9012x` |
| Imports / Exports / FMA | `0 / 11 / 0` | `0 / 11 / 0` | — | — | — |

---

## 3. Wasm32 Startup Breakdown & W1 18-Cell Benchmarks (`linux-x86_64`, Node `v24.22.1`)

Host: `AMD Ryzen 7 PRO 8845HS w/ Radeon 780M Graphics`, pinned single quiet CPU core (`taskset -c 6`), `aa_timing.py`, Folio (`8cb30c10…`) vs Rust (`2a1daba9…`).

### 3.1 Fresh-Process Startup Breakdown (`vector_paths p0@256`, `2 warmup + 20 measure rounds`, `repeat=8`, `df=19`)

Note: Under `aa_stats.py::t_quantile_95(19)` the Cornish-Fisher 1-sided approximation gives `1.729129` (`aa_stats.py` values shown below) and exact 2-sided `t_{0.975,19} = 2.093024`.

| Phase | `default` Folio / Rust (ms) | `default` Ratio | `default` 1s `UB95` / 2s CI | `--no-liftoff` Folio / Rust (ms) | `--no-liftoff` Ratio | `--no-liftoff` 1s `UB95` / 2s CI |
|---|---:|---:|---:|---:|---:|---:|
| `compile` | `5.692` / `9.553` | **`0.6017x`** | `0.6235` / `[0.5763, 0.6282]` | `5.543` / `8.983` | **`0.6389x`** | `0.6790` / `[0.5935, 0.6878]` |
| `instantiate` | `0.768` / `0.858` | **`0.8683x`** | `0.9353` / `[0.7935, 0.9501]` | `1.346` / `1.067` | `1.3411x` | `1.4328` / `[1.2380, 1.4529]` |
| `compile+instantiate` | `6.528` / `10.424` | **`0.6241x`** | `0.6470` / `[0.5976, 0.6519]` | `6.766` / `10.090` | **`0.7084x`** | `0.7512` / `[0.6599, 0.7605]` |
| `copy_in` | `1.074` / `0.204` | `5.4708x` | `5.8665` / `[5.0274, 5.9533]` | `31.047` / `3.720` | `8.3192x` | `9.0449` / `[7.5182, 9.2056]` |
| `open` | `2.601` / `1.576` | `1.6323x` | `1.7082` / `[1.5449, 1.7247]` | `95.331` / `48.414` | `2.0359x` | `2.1469` / `[1.9091, 2.1711]` |
| `cold0` (`iter=0`) | `9.721` / `20.973` | **`0.4493x`** | `0.4720` / `[0.4234, 0.4769]` | `237.019` / `288.346` | **`0.8208x`** | `0.8543` / `[0.7820, 0.8615]` |
| `render_steady` (`iter=2..7`) | `11.953` / `13.541` | `1.0827x` | `1.6092` / `[0.6703, 1.7491]` | `1.280` / `2.155` | **`0.5957x`** | `0.6195` / `[0.5680, 0.6247]` |
| `copy` (all iters) | `0.629` / `0.219` | `2.1032x` | `2.7002` / `[1.5544, 2.8459]` | `0.149` / `0.158` | **`0.9514x`** | `1.0449` / `[0.8492, 1.0658]` |
| Whole-process `cpu` | `94.195` / `107.858` | **`0.8412x`** | `0.8896` / `[0.7861, 0.9001]` | `421.707` / `401.482` | `1.0542x` | `1.0890` / `[1.0137, 1.0965]` |

### 3.2 W1 18-Cell Benchmark (`2 warmup + 5 measure rounds`, `repeat=8`, `iter=2..7` steady window, `df=4`)

Statistical contract: `1s UB95` uses Cornish-Fisher `t_quantile_95(4) = 2.129918` (from `aa_stats.py`); `2s 95% CI` uses exact `t_{0.975,4} = 2.776445`. Load average (`1 min`): `7.10..11.63` (`default`), `5.86..7.62` (`--no-liftoff`).

**Aggregate Summary (`aa_stats.py` Bucket Totals + 18-Cell Point Estimates):**
- **`default` (`iter=2..7`)**:
  - Per-round **mean** 18-cell geomean: **`0.81322x`** (`12/18 < 1.0x`, `8/18` `1s UB95 < 1.0`, `6/18` `2s CI < 1.0`, cell median sum `160.600 vs 227.383 ms = 0.7063x`).
  - Per-round **median** 18-cell geomean: **`0.58565x`** (`17/18 < 1.0x`, `10/18` `1s UB95 < 1.0`, `7/18` `2s CI < 1.0`, cell median sum `142.674 vs 211.200 ms = 0.6755x`; `-5.58%` vs Track AK `0.62028x`).
  - `aa_stats.py` phase totals (`ALL`): `compile 0.6034x`, `instantiate 0.7693x`, `open 1.6691x`, `copy_in 3.9148x`, `copy 1.1956x`, `cold0 0.6889x`, `render_steady 0.7101x` (`988.044 vs 1356.227 ms`), `cpu 0.8213x`.
- **`--no-liftoff` (`iter=2..7`)**:
  - Per-round **mean** 18-cell geomean: **`0.37692x`** (**`18/18 < 1.0x`, `18/18` `1s UB95 < 1.0`, `18/18` `2s CI < 1.0`**, cell median sum `134.066 vs 247.660 ms = 0.5413x`).
  - Per-round **median** 18-cell geomean: **`0.37904x`** (**`18/18 < 1.0x`, `18/18` `1s UB95 < 1.0`, `18/18` `2s CI < 1.0`**, cell median sum `131.802 vs 247.399 ms = 0.5328x`).
  - `aa_stats.py` phase totals (`ALL`): `compile 0.6409x`, `instantiate 1.2545x`, `open 1.9756x`, `copy_in 8.1142x`, `copy 0.9934x`, `cold0 0.8277x`, `render_steady 0.5484x` (`804.627 vs 1510.842 ms`), `cpu 0.9311x`.
- **W1 High-Water Linear Memory (MiB, `64 KiB` pages)**:
  - `vector` (`256 / 1024 / 4096`): Folio **`4.2 / 9.1 / 70.2 MiB`** vs Rust `4.9 / 12.9 / 118.9 MiB` (`-40.96%` at `4096px`).
  - `page-geometry` (`256 / 1024 / 4096`): Folio **`2.2 / 4.4 / 16.8 MiB`** vs Rust `3.1 / 7.9 / 31.8 MiB` (`-47.17%` at `4096px`).

#### W1 18-Cell Per-Round Median (`iter=2..7`, Primary Noise-Resistant View)

| Cell | `def` A (ms) | `def` B (ms) | `def` Ratio | `def` `UB95` | `def` 2s 95% CI | `steady` A (ms) | `steady` B (ms) | `steady` Ratio | `steady` `UB95` | `steady` 2s 95% CI |
|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|
| `cropbox_rotate_2page p0@256` | 0.271 | 0.399 | 0.6436x | 0.7380 | [0.5384, 0.7693] | 0.139 | 0.188 | 0.7031x | 0.8015 | [0.5927, 0.8340] |
| `cropbox_rotate_2page p0@1024` | 1.288 | 2.250 | 0.4704x | 0.8262 | [0.2258, 0.9802] | 0.383 | 1.553 | 0.2647x | 0.3085 | [0.2168, 0.3232] |
| `cropbox_rotate_2page p0@4096` | 1.258 | 3.520 | 0.3984x | 0.8626 | [0.1456, 1.0906] | 0.745 | 3.598 | 0.2142x | 0.2443 | [0.1805, 0.2542] |
| `cropbox_rotate_2page p1@256` | 0.064 | 0.165 | 0.3886x | 0.4237 | [0.3473, 0.4349] | 0.039 | 0.106 | 0.3397x | 0.4003 | [0.2742, 0.4207] |
| `cropbox_rotate_2page p1@1024` | 0.263 | 0.998 | 0.4375x | 0.9406 | [0.1613, 1.1867] | 0.183 | 1.238 | 0.1584x | 0.1916 | [0.1236, 0.2029] |
| `cropbox_rotate_2page p1@4096` | 0.951 | 2.780 | 0.2944x | 0.9333 | [0.0654, 1.3247] | 0.356 | 2.430 | 0.1401x | 0.1672 | [0.1113, 0.1764] |
| `integration_coat_of_arms p0@256` | 13.951 | 13.528 | 0.9962x | 1.0505 | [0.9297, 1.0675] | 13.099 | 16.027 | 0.8455x | 0.9363 | [0.7401, 0.9658] |
| `integration_coat_of_arms p0@1024` | 21.208 | 21.583 | 0.9980x | 1.0395 | [0.9463, 1.0525] | 22.914 | 25.522 | 0.9003x | 0.9515 | [0.8378, 0.9676] |
| `integration_coat_of_arms p0@4096` | 62.041 | 81.111 | 0.7812x | 0.8121 | [0.7428, 0.8217] | 67.989 | 106.286 | 0.6631x | 0.7180 | [0.5977, 0.7356] |
| `page_rotation_90 p0@256` | 0.283 | 0.434 | 0.7930x | 1.0751 | [0.5332, 1.1792] | 0.151 | 0.252 | 0.6083x | 0.6449 | [0.5638, 0.6564] |
| `page_rotation_90 p0@1024` | 1.078 | 1.910 | 0.5119x | 1.0012 | [0.2135, 1.2274] | 0.573 | 2.090 | 0.2645x | 0.2806 | [0.2448, 0.2857] |
| `page_rotation_90 p0@4096` | 5.351 | 12.682 | 0.3839x | 0.4887 | [0.2802, 0.5259] | 2.606 | 12.381 | 0.2167x | 0.2366 | [0.1931, 0.2431] |
| `path_rendering_16 p0@256` | 5.886 | 3.465 | 1.7980x | 2.2904 | [1.3114, 2.4650] | 1.170 | 1.442 | 0.8086x | 0.8872 | [0.7165, 0.9125] |
| `path_rendering_16 p0@1024` | 4.515 | 4.736 | 0.9730x | 1.4454 | [0.5809, 1.6299] | 2.121 | 4.603 | 0.4662x | 0.4849 | [0.4428, 0.4908] |
| `path_rendering_16 p0@4096` | 13.984 | 35.938 | 0.4017x | 0.4433 | [0.3533, 0.4568] | 13.322 | 44.766 | 0.3057x | 0.3507 | [0.2556, 0.3656] |
| `vector_paths p0@256` | 0.433 | 0.581 | 0.8608x | 1.0305 | [0.6809, 1.0883] | 0.215 | 0.341 | 0.5956x | 0.6876 | [0.4938, 0.7183] |
| `vector_paths p0@1024` | 3.498 | 6.090 | 0.4517x | 1.0981 | [0.1419, 1.4379] | 0.794 | 2.773 | 0.2812x | 0.2967 | [0.2621, 0.3016] |
| `vector_paths p0@4096` | 6.351 | 19.031 | 0.3289x | 0.3503 | [0.3030, 0.3570] | 5.003 | 21.803 | 0.2556x | 0.3183 | [0.1920, 0.3402] |

#### W1 18-Cell Per-Round Mean (`iter=2..7`, Tier-Up / OSR Sensitivity View)

| Cell | `def` A (ms) | `def` B (ms) | `def` Ratio | `def` `UB95` | `def` 2s 95% CI | `steady` A (ms) | `steady` B (ms) | `steady` Ratio | `steady` `UB95` | `steady` 2s 95% CI |
|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|
| `cropbox_rotate_2page p0@256` | 1.032 | 0.843 | 1.0021x | 2.0106 | [0.4043, 2.4837] | 0.141 | 0.191 | 0.7442x | 0.8935 | [0.5864, 0.9445] |
| `cropbox_rotate_2page p0@1024` | 2.792 | 3.222 | 0.8194x | 0.9433 | [0.6820, 0.9844] | 0.375 | 1.570 | 0.2652x | 0.3091 | [0.2172, 0.3238] |
| `cropbox_rotate_2page p0@4096` | 3.920 | 3.933 | 1.0024x | 1.3800 | [0.6607, 1.5207] | 0.823 | 3.616 | 0.2125x | 0.2587 | [0.1644, 0.2746] |
| `cropbox_rotate_2page p1@256` | 0.326 | 0.168 | 1.6202x | 2.7380 | [0.8176, 3.2107] | 0.040 | 0.111 | 0.3391x | 0.4063 | [0.2680, 0.4292] |
| `cropbox_rotate_2page p1@1024` | 1.795 | 1.561 | 0.9959x | 1.8453 | [0.4457, 2.2253] | 0.191 | 1.234 | 0.1610x | 0.1979 | [0.1230, 0.2107] |
| `cropbox_rotate_2page p1@4096` | 1.796 | 2.901 | 0.4572x | 1.0341 | [0.1578, 1.3248] | 0.359 | 2.494 | 0.1371x | 0.1568 | [0.1151, 0.1634] |
| `integration_coat_of_arms p0@256` | 13.761 | 14.137 | 0.9464x | 0.9802 | [0.9041, 0.9907] | 13.327 | 16.151 | 0.8324x | 0.9533 | [0.6975, 0.9934] |
| `integration_coat_of_arms p0@1024` | 21.126 | 22.156 | 0.9831x | 1.0508 | [0.9015, 1.0722] | 22.974 | 25.548 | 0.8947x | 0.9302 | [0.8505, 0.9413] |
| `integration_coat_of_arms p0@4096` | 62.044 | 81.477 | 0.7723x | 0.7971 | [0.7410, 0.8048] | 69.822 | 105.922 | 0.6711x | 0.7309 | [0.6004, 0.7501] |
| `page_rotation_90 p0@256` | 0.285 | 0.474 | 0.7351x | 1.1698 | [0.4012, 1.3469] | 0.159 | 0.264 | 0.5924x | 0.6263 | [0.5509, 0.6370] |
| `page_rotation_90 p0@1024` | 2.998 | 5.797 | 0.7000x | 0.9740 | [0.4551, 1.0767] | 0.583 | 2.158 | 0.2641x | 0.2740 | [0.2517, 0.2771] |
| `page_rotation_90 p0@4096` | 5.751 | 14.168 | 0.3855x | 0.4598 | [0.3064, 0.4851] | 2.611 | 12.349 | 0.2207x | 0.2429 | [0.1948, 0.2501] |
| `path_rendering_16 p0@256` | 7.765 | 6.646 | 1.4205x | 1.7713 | [1.0654, 1.8940] | 1.167 | 1.460 | 0.7761x | 0.8884 | [0.6507, 0.9256] |
| `path_rendering_16 p0@1024` | 6.578 | 5.939 | 1.1237x | 1.2817 | [0.9465, 1.3339] | 2.135 | 4.610 | 0.4510x | 0.4904 | [0.4043, 0.5031] |
| `path_rendering_16 p0@4096` | 13.911 | 36.097 | 0.3970x | 0.4396 | [0.3476, 0.4534] | 13.330 | 44.961 | 0.3045x | 0.3506 | [0.2533, 0.3659] |
| `vector_paths p0@256` | 1.822 | 0.944 | 1.7682x | 6.2885 | [0.3382, 9.2430] | 0.217 | 0.364 | 0.5742x | 0.6615 | [0.4774, 0.6906] |
| `vector_paths p0@1024` | 4.032 | 6.132 | 0.6167x | 0.9016 | [0.3759, 1.0118] | 0.799 | 2.792 | 0.2756x | 0.2974 | [0.2495, 0.3044] |
| `vector_paths p0@4096` | 8.867 | 20.787 | 0.4046x | 0.4557 | [0.3466, 0.4724] | 5.014 | 21.863 | 0.2580x | 0.3221 | [0.1933, 0.3445] |

---

## 4. `319` Custom Corpus Wasm32 Linear Memory & `--no-liftoff` Steady Throughput (`linux-x86_64`)

### 4.1 Linear Memory Comparison (`pion@cd90f684` vs Same-Codebase Pre-`#554` `ef54fc95 @ 91952178` vs Rust `2a1daba9`)

- **Scope & Coverage**: Primary memory tables below measure **first-page cold render (`--pages 0`)** across `319 × 2 = 638` cases (`308 ok + 5 partial + 6 expected_error` decryption PDFs). The `6` decryption PDFs error immediately on both engines (`0` memory pages). All-pages peak at `@1024px` (`cd90_all_pages_peak_1024`, archived in `w4-cd90f684-custom-review.tsv.gz`) is also reported below.
- **`@256px` (First-Page `--pages 0`)**:
  - `313` valid (`308 ok + 5 partial`): **`309 / 313 <= Rust`** (`4` outliers: `stream_jpx_3.pdf` `135 -> 108` vs `97p`, `issue_missing_jpeg_image.pdf` `73 -> 74` vs `63p`, `fonts_type1_latex.pdf` `101 -> 90` vs `86p`, `pdftc_900k_0974_page_1.pdf` `69 -> 59` vs `58p`).
  - Total pages: **`14,222p` (`888.9 MiB`)** vs `ef54fc95` `15,616p` (`976.0 MiB`, `-1,394p` / `-8.93%`) vs Rust `18,527p` (`1,157.9 MiB`, `-23.24%`); median **`2.25 MiB` (`36p`)** vs Rust `2.94 MiB` (`47p`); geomean **`0.7770x`** vs Rust (**`0.9299x`** vs pre-`#554` `ef54fc95`). Same-file max (`flate_predictor_bpc_1.pdf`): Folio `1,083p` (`67.69 MiB`) vs `ef54` `1,084p` (`67.75 MiB`) vs Rust `1,142p` (`71.38 MiB`).
  - `308 ok` subset: `304 / 308 <= Rust`, `12,966p` (`810.4 MiB`) vs `14,319p` (`894.9 MiB`) vs Rust `17,162p` (`1,072.6 MiB`); geomean `0.7762x` vs Rust (`0.9308x` vs `ef54`).
- **`@1024px` (First-Page `--pages 0` & All-Pages Peak)**:
  - `313` valid (`308 ok + 5 partial`, `--pages 0`): **`312 / 313 <= Rust`** (sole outlier: `fireworks.pdf` `264 -> 277p` vs `261p`). Total pages: **`31,171p` (`1,948.2 MiB`)** vs `ef54fc95` `32,204p` (`2,012.8 MiB`, `-1,033p` / `-3.21%`) vs Rust `55,915p` (`3,494.7 MiB`, `-44.25%`); median **`5.88 MiB` (`94p`)** vs Rust `10.12 MiB` (`162p`); geomean **`0.6101x`** vs Rust (**`0.9770x`** vs pre-`#554` `ef54fc95`). Same-file peaks: Folio corpus max `flate_predictor_bpc_1.pdf` `1,084p` (`67.75 MiB`) vs Rust `1,142p` (`71.38 MiB`); Rust corpus max `pattern_shading_type6_2.pdf` `6,591p` (`411.94 MiB`) vs Folio `235p` (`14.69 MiB`, `ef54` `237p`).
  - `313` valid (`--all-pages` peak at `@1024px`, `w4-cd90f684-custom-review.tsv.gz`): **`312 / 313 <= Rust`** (again only `fireworks.pdf` `277p vs 261p` exceeds Rust); total pages **`31,779p` (`1,986.2 MiB`)** vs `ef54` `32,945p` (`2,059.1 MiB`, `-1,166p`) vs Rust `56,751p` (`3,546.9 MiB`, `-44.00%`).
  - `308 ok` subset (`--pages 0`): `307 / 308 <= Rust`, `29,822p` (`1,863.9 MiB`) vs `30,858p` (`1,928.6 MiB`) vs Rust `54,328p` (`3,395.5 MiB`); median `5.88` vs `10.16 MiB`; geomean `0.6094x` vs Rust (`0.9765x` vs `ef54`).

**Named Focus Cases (`AFK-surf/pion#554` Verification, Pre-`#554` `ef54` -> `cd90` vs Rust `2a1daba9`):**

| File | `px` | `ef54` (`p` / `MiB`) | `cd90` (`p` / `MiB`) | Rust (`p` / `MiB`) | `cd90 - ef54` | `cd90` vs Rust |
|---|---:|---:|---:|---:|---:|---:|
| `mask_in_type3_glyph.pdf` | 256 | 54 (`3.38 MiB`) | 36 (`2.25 MiB`) | 52 (`3.25 MiB`) | `-18p` | `-16p` (`0.692x`) |
| `text_rendering_3.pdf` | 256 | 54 (`3.38 MiB`) | 41 (`2.56 MiB`) | 52 (`3.25 MiB`) | `-13p` | `-11p` (`0.788x`) |
| `image_jbig2_crash.pdf` | 1024 | 186 (`11.62 MiB`) | 147 (`9.19 MiB`) | 179 (`11.19 MiB`) | `-39p` | `-32p` (`0.821x`) |
| `pdftc_900k_0907.pdf` | 1024 | 267 (`16.69 MiB`) | 189 (`11.81 MiB`) | 238 (`14.88 MiB`) | `-78p` | `-49p` (`0.794x`) |
| `stream_flate_bpc_1.pdf` | 1024 | 153 (`9.56 MiB`) | 145 (`9.06 MiB`) | 196 (`12.25 MiB`) | `-8p` | `-51p` (`0.740x`) |
| `tile_clamp_bug.pdf` | 1024 | 392 (`24.50 MiB`) | 329 (`20.56 MiB`) | 346 (`21.62 MiB`) | `-63p` | `-17p` (`0.951x`) |
| `fireworks.pdf` | 1024 | 264 (`16.50 MiB`) | 277 (`17.31 MiB`) | 261 (`16.31 MiB`) | `+13p` | `+16p` (`1.061x`) |

### 4.2 `--no-liftoff` Steady Throughput (`308 ok`, `repeat=8`, `iter=2..7`, `taskset -c 11`)

- **`@256px` (`308 ok`)**:
  - Cold (`iter=0`): `172,781.6 vs 182,430.8 ms` (`0.9471x`).
  - Steady per-round **mean** geomean: **`0.8514x`** (sum `2,608.7 vs 2,491.0 ms = 1.0473x`; faster `186 / 308`, W/T/L `±5%`: `171 / 25 / 112`).
  - Steady per-round **median** geomean: **`0.8606x`** (sum `2,567.8 vs 2,427.1 ms = 1.0580x`).
- **`@1024px` (`308 ok`)**:
  - Cold (`iter=0`): `258,289.0 vs 290,944.4 ms` (`0.8878x`).
  - Steady per-round **mean** geomean: **`0.6303x`** (sum **`16,215.9 vs 22,456.4 ms = 0.7221x`**; faster `235 / 308`, W/T/L `±5%`: `227 / 13 / 68`).
  - Steady per-round **median** geomean: **`0.6124x`** (sum `16,011.1 vs 21,486.4 ms = 0.7452x`).

---

## 5. Dual-Architecture Native `-O3` 46 + `image_ccit_4` Benchmarks

Paired comparison of `folio-cli` (`pion@cd90f684`, QBE `-O3`) vs `folio-rust-oracle-o3` (`5` rounds x `repeat=5`, `iter=1..4` steady median):

### 5.1 Aggregate Summary (`linux-x86_64` & `macos-arm64`)

| Slice | Arch | Track AQ Steady Geo | Track AK Steady Geo | Cold Geo | AQ Steady Sum (ms) | `<= 1.00x` | W/T/L (`±5%`) | Strict 2s CI (W/T/L) |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **All 46** | `linux-x86_64` | **`0.9399x`** | `0.9882x` | `0.7925x` | `1262.02 vs 2741.29` (**`0.4604x`**) | `23 / 46` | `21 / 4 / 21` | `20 / 8 / 18` |
| **Exact 34** | `linux-x86_64` | **`0.9140x`** | `0.9667x` | `0.8027x` | `251.22 vs 262.28` (**`0.9579x`**) | `19 / 34` | `17 / 3 / 14` | `16 / 6 / 12` |
| **Diff 12** | `linux-x86_64` | `1.0174x` | — | `0.7642x` | `1010.80 vs 2479.01` (`0.4077x`) | `4 / 12` | `4 / 1 / 7` | `4 / 2 / 6` |
| **`image_ccit_4 p0@1024`** | `linux-x86_64` | `1.6894x` `[1.4924, 1.9124]` | — | `1.1684x` | `19.880 vs 10.815` | — | — | — |
| **All 46** | `macos-arm64` | **`1.1759x`** | `1.1891x` | `0.9996x` | `699.60 vs 692.70` (`1.0100x`) | `15 / 46` | `15 / 1 / 30` | `15 / 1 / 30` |
| **Exact 34** | `macos-arm64` | **`1.1477x`** | `1.1729x` | `0.9858x` | `82.57 vs 56.39` (`1.4643x`) | `11 / 34` | `11 / 1 / 22` | `11 / 1 / 22` |
| **Diff 12** | `macos-arm64` | `1.2598x` | — | `1.0399x` | `617.03 vs 636.31` (`0.9697x`) | `4 / 12` | `4 / 0 / 8` | `4 / 0 / 8` |
| **`image_ccit_4 p0@1024`** | `macos-arm64` | `1.5957x` `[1.3941, 1.8264]` | — | `1.3588x` | `6.257 vs 3.762` | — | — | — |

### 5.2 Per-Cell Native `-O3` 46 + `image_ccit_4` Breakdown

| Cell | Parity | Linux Folio (ms) | Linux Rust (ms) | Linux Ratio (2s 95% CI) | Mac Folio (ms) | Mac Rust (ms) | Mac Ratio (2s 95% CI) |
|---|---|---:|---:|---|---:|---:|---|
| `corpus_0004641 p43@1024` | Diff (O3/FMA) | 123.135 | 70.723 | 1.5821x [1.2012, 2.0837] | 31.788 | 16.297 | 1.9399x [1.9103, 1.9700] |
| `cropbox_rotate_2page p1@256` | Exact | 0.032 | 0.077 | 0.3226x [0.2344, 0.4440] | 0.013 | 0.017 | 0.8093x [0.6869, 0.9534] |
| `cropbox_rotate_2page p1@1024` | Exact | 1.080 | 2.336 | 0.4900x [0.4346, 0.5525] | 0.074 | 0.114 | 0.6732x [0.6206, 0.7303] |
| `cropbox_rotate_2page p1@4096` | Exact | 2.062 | 2.845 | 0.5617x [0.4121, 0.7655] | 0.119 | 0.295 | 0.4074x [0.3838, 0.4325] |
| `encrypted_aes_256 p0@1024` | Exact | 1.974 | 4.306 | 0.5563x [0.4567, 0.6777] | 0.279 | 0.357 | 0.7763x [0.7541, 0.7992] |
| `font_cid_2 p0@1024` | Exact | 1.966 | 2.809 | 0.7362x [0.4884, 1.1098] | 0.316 | 0.446 | 0.7092x [0.6519, 0.7716] |
| `font_truetype_7 p1@1024` | Exact | 12.854 | 7.154 | 1.5260x [1.2359, 1.8842] | 3.512 | 2.281 | 1.5591x [1.4659, 1.6582] |
| `font_type1_10 p0@1024` | Exact | 13.207 | 9.343 | 1.4165x [1.3947, 1.4385] | 3.949 | 2.084 | 1.8848x [1.7640, 2.0137] |
| `font_type1_cff_5 p0@1024` | Exact | 5.085 | 5.048 | 0.9790x [0.8454, 1.1337] | 1.504 | 0.966 | 1.5764x [1.4875, 1.6706] |
| `font_type3_filled_glyphs p0@1024` | Diff (O3/FMA) | 13.854 | 15.012 | 1.0408x [0.8200, 1.3211] | 8.737 | 6.392 | 1.3530x [1.3188, 1.3880] |
| `font_vertical p0@1024` | Diff (O3/FMA) | 4.584 | 2.614 | 1.7247x [1.5281, 1.9467] | 1.700 | 0.979 | 1.6943x [1.5884, 1.8072] |
| `fonts_type1_latex p0@1024` | Exact | 14.726 | 10.566 | 1.3626x [1.2420, 1.4950] | 5.468 | 4.873 | 1.1264x [1.0895, 1.1646] |
| `image_ccit_3 p0@1024` | Exact | 12.325 | 5.249 | 2.0789x [1.8748, 2.3052] | 4.311 | 2.438 | 1.7656x [1.7118, 1.8211] |
| `image_cmyk_icc_jpg p0@1024` | Diff (O3/FMA) | 5.926 | 18.160 | 0.3208x [0.3042, 0.3383] | 2.228 | 6.718 | 0.3322x [0.3285, 0.3360] |
| `image_jbig2_2 p0@1024` | Exact | 30.573 | 17.558 | 1.8328x [1.7505, 1.9191] | 15.886 | 10.563 | 1.4976x [1.4874, 1.5079] |
| `image_jbig2_crash p0@1024` | Exact | 20.417 | 10.903 | 1.9701x [1.8306, 2.1203] | 7.271 | 5.069 | 1.4260x [1.3854, 1.4677] |
| `image_rgb8_jpg p0@1024` | Exact | 3.542 | 5.404 | 0.6612x [0.5648, 0.7742] | 0.850 | 0.840 | 1.0207x [0.9593, 1.0860] |
| `image_rgba8_icc p0@1024` | Exact | 5.173 | 5.841 | 0.9029x [0.8577, 0.9505] | 1.391 | 0.919 | 1.5156x [1.4857, 1.5461] |
| `integration_coat_of_arms p0@256` | Exact | 13.584 | 7.743 | 2.0606x [1.7637, 2.4074] | 5.787 | 2.988 | 1.9110x [1.8096, 2.0181] |
| `integration_coat_of_arms p0@1024` | Diff (O3/FMA) | 22.561 | 12.583 | 1.8237x [1.6921, 1.9656] | 9.056 | 4.744 | 1.9050x [1.8714, 1.9392] |
| `integration_coat_of_arms p0@4096` | Diff (O3/FMA) | 73.698 | 100.899 | 0.7887x [0.6942, 0.8960] | 26.891 | 14.743 | 1.8212x [1.8033, 1.8392] |
| `mask_luminosity p0@1024` | Exact | 2.317 | 7.217 | 0.3751x [0.3158, 0.4456] | 0.940 | 1.694 | 0.5522x [0.5427, 0.5619] |
| `page_rotation_90 p0@256` | Exact | 0.163 | 0.174 | 0.7703x [0.6414, 0.9251] | 0.054 | 0.041 | 1.3112x [1.2759, 1.3474] |
| `page_rotation_90 p0@1024` | Diff (O3/FMA) | 1.617 | 2.556 | 0.6453x [0.5288, 0.7875] | 0.221 | 0.287 | 0.7672x [0.7448, 0.7902] |
| `page_rotation_90 p0@4096` | Exact | 3.989 | 15.483 | 0.3325x [0.2642, 0.4185] | 0.627 | 0.912 | 0.6867x [0.6738, 0.6999] |
| `path_rendering_16 p0@256` | Exact | 0.823 | 0.539 | 1.6160x [1.5155, 1.7230] | 0.396 | 0.208 | 1.9121x [1.8915, 1.9330] |
| `path_rendering_16 p0@1024` | Exact | 2.980 | 3.816 | 0.8067x [0.7062, 0.9216] | 0.651 | 0.593 | 1.0902x [1.0737, 1.1069] |
| `path_rendering_16 p0@4096` | Exact | 24.687 | 70.955 | 0.3479x [0.2118, 0.5715] | 5.011 | 4.026 | 1.2430x [1.2139, 1.2729] |
| `pattern_shading_type2_many p0@1024` | Exact | 19.134 | 10.401 | 2.0076x [1.7323, 2.3267] | 9.556 | 3.947 | 2.4159x [2.3175, 2.5185] |
| `pattern_shading_type6_2 p0@1024` | Diff (O3/FMA) | 685.750 | 2209.716 | 0.3036x [0.2469, 0.3732] | 505.274 | 567.440 | 0.8804x [0.8500, 0.9118] |
| `pattern_tiling_nested p0@1024` | Exact | 8.774 | 7.042 | 1.3037x [1.1480, 1.4804] | 1.873 | 1.361 | 1.3909x [1.3574, 1.4253] |
| `pdfjs_alphatrans p0@1024` | Exact | 4.617 | 4.982 | 0.9575x [0.8169, 1.1223] | 1.007 | 0.581 | 1.6939x [1.6126, 1.7794] |
| `pdfjs_arabiccidtruetype p0@1024` | Exact | 5.463 | 5.031 | 1.0642x [0.9399, 1.2050] | 1.298 | 0.822 | 1.6967x [1.3676, 2.1048] |
| `pdfjs_ccitt_EndOfBlock_false p0@1024` | Exact | 2.808 | 1.587 | 1.7272x [1.5028, 1.9851] | 0.433 | 0.460 | 0.9460x [0.8986, 0.9959] |
| `pdfjs_cid_cff p0@1024` | Exact | 1.905 | 3.881 | 0.5327x [0.3659, 0.7754] | 0.294 | 0.392 | 0.7530x [0.7034, 0.8062] |
| `pdfjs_cmykjpeg p0@1024` | Diff (O3/FMA) | 5.411 | 4.776 | 1.1707x [1.0009, 1.3694] | 1.411 | 0.517 | 2.7232x [2.6680, 2.7795] |
| `pdfjs_freeculture p1@1024` | Exact | 7.659 | 6.458 | 1.0864x [0.9071, 1.3011] | 2.576 | 1.496 | 1.7473x [1.6499, 1.8505] |
| `pdfjs_simpletype3font p0@1024` | Exact | 1.638 | 2.884 | 0.5749x [0.4202, 0.7865] | 0.112 | 0.286 | 0.3692x [0.3192, 0.4269] |
| `resvg_masking_mask_with_image p0@1024` | Exact | 5.474 | 7.613 | 0.7106x [0.6270, 0.8054] | 0.902 | 1.659 | 0.5425x [0.5288, 0.5567] |
| `stream_jpx_1 p2@1024` | Exact | 12.338 | 8.892 | 1.3970x [1.1485, 1.6993] | 4.158 | 2.248 | 1.8771x [1.7982, 1.9595] |
| `stream_jpx_5 p0@1024` | Diff (O3/FMA) | 54.541 | 29.007 | 1.8269x [1.6876, 1.9776] | 27.035 | 16.067 | 1.6816x [1.6690, 1.6942] |
| `text_standard14 p0@1024` | Exact | 6.018 | 6.052 | 1.0473x [0.9140, 1.2000] | 1.516 | 1.086 | 1.4102x [1.3475, 1.4758] |
| `vector_paths p0@256` | Exact | 0.262 | 0.312 | 0.7970x [0.6629, 0.9581] | 0.089 | 0.069 | 1.3033x [1.2289, 1.3823] |
| `vector_paths p0@1024` | Diff (O3/FMA) | 2.634 | 1.457 | 1.8484x [1.4391, 2.3741] | 0.300 | 0.403 | 0.7357x [0.7155, 0.7566] |
| `vector_paths p0@4096` | Diff (O3/FMA) | 17.086 | 11.509 | 1.2114x [0.7112, 2.0633] | 2.385 | 1.723 | 1.3700x [1.3378, 1.4030] |
| `xref_invalid_offsets p0@1024` | Exact | 1.580 | 1.776 | 0.8776x [0.8280, 0.9302] | 0.350 | 0.259 | 1.4221x [1.2684, 1.5944] |
| `image_ccit_4 p0@1024` | Exact (extra) | 19.880 | 10.815 | 1.6894x [1.4924, 1.9124] | 6.257 | 3.762 | 1.5957x [1.3941, 1.8264] |

---

## 6. Fresh `macos-arm64` (`Apple M5 Max`) 9-Cell `folio_prof` Hotspot Profile

Profiled with `--profile=cpu,alloc` (`PION_PROF_MODES=3 PION_PROF_HZ=999 PION_PROF_SAMPLE_RATE=1`) at tuned high repeats (`15..400` so every cell reaches `458..1,421` CPU samples, **`0` `H_LOW_SAMPLES` warnings**), plus separate clean `--profile=rc` (`PION_PROF_MODES=6 PION_PROF_SAMPLE_RATE=1 --repeat 5`) to measure managed/backing allocations & RC counts without high-repeat CPU skew. Full per-cell, per-function (incl. `category`) profiling JSON is archived in [`w4-cd90f684-mac-prof-9cells.json.gz`](https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cf74ceb83e0ebd7a8c03aa82bafdd4221f00deeb7017fa0e62268eabe24f932f).

- **Host Load & Methodology Separation**: The instrumented `folio_prof` CPU+RC capture was sampled at macOS host load `{ 31.48 16.01 10.28 }` pre-run -> `{ 44.89 24.81 14.29 }` post-run; the `Clean Med` column retains the uninstrumented clean medians (`1.847..31.925 ms`) measured separately during the quiet Native gate run (`{ 6.44 -> 4.94 }`).
- **9-Cell CPU Sample Totals (`7,999` samples)**: `user 4,687` (`sha_block 793`, user ex-`sha_block` `3,894`), `external 2,146` (`[external] 1,244` + `pion_simd_*`), `runtime_std 975` (`pion_prof_* 935`), `runtime_rc 150`, `runtime_mem 41`. Under Track AK's **User-Only ex-`sha_block` unweighted 9-cell mean** definition, `strip_render` is **`2.51%`** (`60` raw user samples across `7/9` cells, max `16.07%` in `integration_coat_of_arms p0@4096`), ranking #9 in the User-Only table.
- **9-Cell RC & Alloc Totals (`--repeat 5`)**: `37.93 MB` managed allocs, `1,246.25 MB` backing allocs, `2,504,520` inc / `3,075,361` dec / `570,886` destroy / `9` atomic (`1` per process).

| Cell | Clean Med (ms) | CPU Rep | CPU `cpu_ms` | Ex-`sha_block` / User / Total (`sha_block`) | Managed / Backing 5r (MB) | RC inc / dec / destroy / atomic (5r) | Top User CPU Hotspots (ex-`sha_block`) | Top-1 Non-Prof/Ext Overall |
|---|---:|---:|---:|---|---:|---|---|---|
| `pattern_tiling_nested p0@1024` | 1.847 | 200 | 1246.8 | `759 / 787 / 955` (`sha=28`) | `0.61 / 24.11` | `18,007 / 28,956 / 10,954 / 1` | `ImagePaint::fill_bilinear_skew_repeat_unmasked` (82.6%), `bilinear_blend_packed` (4.3%), `bilinear_blend_4` (2.6%) | `ImagePaint::fill_bilinear_skew_repeat_unmasked` (65.7%) |
| `image_rgb8_jpg p0@1024` | 0.847 | 400 | 872.8 | `426 / 442 / 647` (`sha=16`) | `0.20 / 24.02` | `22,557 / 25,957 / 3,405 / 1` | `fill_axis_nearest_unmasked_upscale` (14.3%), `rgb_row` (13.8%), `fill_axis_nearest_same_row_upscale` (9.9%) | `pion_simd_over_rgba8` (11.0%) |
| `mask_luminosity p0@1024` | 0.905 | 350 | 952.7 | `214 / 240 / 655` (`sha=26`) | `0.33 / 50.56` | `39,662 / 45,128 / 5,471 / 1` | `composite_alpha_normal_impl` (40.2%), `fill_luminance` (30.8%), `Bucketer::row_append_cmd` (2.3%) | `composite_alpha_normal_impl` (13.1%) |
| `image_ccit_3 p0@1024` | 4.215 | 80 | 775.6 | `396 / 407 / 458` (`sha=11`) | `0.18 / 28.85` | `59,094 / 62,175 / 3,086 / 1` | `horizontal_gray_exact_lut` (31.3%), `vertical_row` (24.2%), `vertical_col8_swar` (11.9%) | `horizontal_gray_exact_lut` (27.1%) |
| `image_cmyk_icc_jpg p0@1024` | 2.233 | 150 | 862.6 | `438 / 468 / 557` (`sha=30`) | `0.24 / 38.39` | `23,347 / 27,437 / 4,095 / 1` | `eval_lut4_17_tri` (34.0%), `decode_hex_prefix` (15.8%), `prepare_color_plane` (13.7%) | `eval_lut4_17_tri` (26.8%) |
| `font_type1_10 p0@1024` | 3.903 | 80 | 2130.9 | `480 / 498 / 1421` (`sha=18`) | `18.76 / 40.00` | `890,056 / 1,135,075 / 245,024 / 1` | `fill_axis_tint_nearest_masked` (16.9%), `gr_draw_line` (6.5%), `KBezPath::bounding_box` (3.3%) | `fill_axis_tint_nearest_masked` (5.7%) |
| `corpus_0004641 p43@1024` | 31.925 | 15 | 1417.0 | `870 / 905 / 1147` (`sha=35`) | `12.01 / 374.72` | `295,238 / 500,529 / 205,296 / 1` | `inverse_v_rows` (16.7%), `horizontal_rgb_row` (16.1%), `store_tile_component` (15.5%) | `inverse_v_rows` (12.6%) |
| `integration_coat_of_arms p0@4096` | 26.699 | 15 | 1473.4 | `280 / 622 / 1178` (`sha=342`) | `4.14 / 372.49` | `1,017,430 / 1,087,051 / 69,626 / 1` | `Tiles::sort_tiles` (21.1%), `strip_render` (16.1%), `ContentParser::read_instruction` (11.1%) | `pion_simd_strip_line4` (5.9%) |
| `path_rendering_16 p0@4096` | 4.999 | 60 | 1257.1 | `31 / 318 / 981` (`sha=287`) | `1.45 / 293.11` | `139,129 / 163,053 / 23,929 / 1` | `Fine::row_mask` (22.6%), `rect_render` (12.9%), `ContentParser::read_instruction` (9.7%) | `pion_simd_fill_rgba8_bytes` (31.7%) |

### 6.1 Top 15 User-Only CPU Hotspots (Track AK Comparable: ex-`sha_block`, ex-`external`/`pion_prof_*`, unweighted mean share across 9 cells)

| Rank | Function | Package & Location | Mean Share (9 cells) | Max Cell Share | Cells Present | Raw User Samples |
|---:|---|---|---:|---:|---:|---:|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:1328` | 9.18% | 82.61% | 1/9 | 627 |
| 2 | `composite_alpha_normal_impl` | `sparse_strip` `packages/sparse_strip/src/sampled_paint.pion:337` | 4.47% | 40.19% | 1/9 | 86 |
| 3 | `eval_lut4_17_tri` | `icc` `packages/icc/src/clut.pion:2380` | 3.85% | 34.02% | 2/9 | 152 |
| 4 | `horizontal_gray_exact_lut` | `folio_render` `packages/folio_render/src/image_resample.pion:496` | 3.48% | 31.31% | 1/9 | 124 |
| 5 | `fill_luminance` | `folio_render` `packages/folio_render/src/soft_mask.pion:83` | 3.43% | 30.84% | 1/9 | 66 |
| 6 | `Fine::row_mask` | `sparse_strip` `packages/sparse_strip/src/fine.pion:141` | 3.04% | 22.58% | 4/9 | 23 |
| 7 | `vertical_row` | `folio_render` `packages/folio_render/src/image_resample.pion:318` | 2.81% | 24.24% | 2/9 | 105 |
| 8 | `ContentParser::read_instruction` | `folio_syntax` `packages/folio_syntax/src/content.pion:445` | 2.57% | 11.07% | 6/9 | 42 |
| 9 | `strip_render` | `sparse_strip` `packages/sparse_strip/src/strip.pion:173` | 2.51% | 16.07% | 7/9 | 60 |
| 10 | `Tiles::sort_tiles` | `sparse_strip` `packages/sparse_strip/src/tile.pion:188` | 2.44% | 21.07% | 2/9 | 66 |
| 11 | `fill_axis_nearest_unmasked_upscale` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:2246` | 2.12% | 14.32% | 2/9 | 82 |
| 12 | `fill_axis_tint_nearest_masked` | `sparse_strip` `packages/sparse_strip/src/image_sampler.pion:2621` | 1.88% | 16.88% | 1/9 | 81 |
| 13 | `inverse_v_rows` | `jpeg2000` `packages/jpeg2000/src/wavelet.pion:238` | 1.85% | 16.67% | 1/9 | 145 |
| 14 | `decode_hex_prefix` | `folio_syntax` `packages/folio_syntax/src/object.pion:627` | 1.80% | 15.75% | 2/9 | 71 |
| 15 | `horizontal_rgb_row` | `folio_render` `packages/folio_render/src/image_resample.pion:683` | 1.79% | 16.09% | 1/9 | 140 |

### 6.2 Supplementary: Top 15 Rendering / SIMD Symbols (All-Category Combined View, ex-`sha_block` `793`, `[external]` `1,244`, `pion_prof_*` `935`)

| Rank | Symbol | Category | Samples | % Total (`7,999`) | % Ex-`sha_block` (`7,206`) | Peak Cell (`samples`) |
|---:|---|---|---:|---:|---:|---|
| 1 | `ImagePaint::fill_bilinear_skew_repeat_unmasked` | user | 627 | 7.84% | 8.70% | `pattern_tiling_nested p0@1024` (627) |
| 2 | `pion_simd_fill_rgba8_bytes` | external | 340 | 4.25% | 4.72% | `path_rendering_16 p0@4096` (311) |
| 3 | `pion_simd_over_rgba8` | external | 163 | 2.04% | 2.26% | `image_rgb8_jpg p0@1024` (71) |
| 4 | `eval_lut4_17_tri` | user | 152 | 1.90% | 2.11% | `image_cmyk_icc_jpg p0@1024` (149) |
| 5 | `inverse_v_rows` | user | 145 | 1.81% | 2.01% | `corpus_0004641 p43@1024` (145) |
| 6 | `pion_simd_fill_rgba8` | external | 144 | 1.80% | 2.00% | `mask_luminosity p0@1024` (78) |
| 7 | `horizontal_rgb_row` | user | 140 | 1.75% | 1.94% | `corpus_0004641 p43@1024` (140) |
| 8 | `store_tile_component` | user | 135 | 1.69% | 1.87% | `corpus_0004641 p43@1024` (135) |
| 9 | `inverse_h_rows` | user | 125 | 1.56% | 1.73% | `corpus_0004641 p43@1024` (125) |
| 10 | `horizontal_gray_exact_lut` | user | 124 | 1.55% | 1.72% | `image_ccit_3 p0@1024` (124) |
| 11 | `vertical_row` | user | 105 | 1.31% | 1.46% | `image_ccit_3 p0@1024` (96) |
| 12 | `pion_simd_strip_line4` | external | 101 | 1.26% | 1.40% | `integration_coat_of_arms p0@4096` (70) |
| 13 | `composite_alpha_normal_impl` | user | 86 | 1.08% | 1.19% | `mask_luminosity p0@1024` (86) |
| 14 | `fill_axis_nearest_unmasked_upscale` | user | 82 | 1.03% | 1.14% | `image_rgb8_jpg p0@1024` (61) |
| 15 | `fill_axis_tint_nearest_masked` | user | 81 | 1.01% | 1.12% | `font_type1_10 p0@1024` (81) |

---

## 7. Archived Raw Artifacts (`AFK-surf/folio-corpus` @ [`ce13536b`](https://github.com/AFK-surf/folio-corpus/commit/ce13536b17009ec45f40a60c738e0e2999e79b68) + [`659f5ee1`](https://github.com/AFK-surf/folio-corpus/commit/659f5ee11ca85979e08a27982eef8f4176040192))

| Artifact Name | SHA-256 | Size (B) | Raw URI |
|---|---|---:|---|
| `w4-cd90f684-custom-mem.tsv.gz` | `6450ec49000fd9392c3d6ab6ea851ea023e91538b4274178fcc56bdd6e5e6533` | 5,750 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6450ec49000fd9392c3d6ab6ea851ea023e91538b4274178fcc56bdd6e5e6533` |
| `w4-cd90f684-custom-review.tsv.gz` | `6f101595683e4e1892691e0b06fddc4c5ed3f43db582b9067c26fbb486413005` | 43,316 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6f101595683e4e1892691e0b06fddc4c5ed3f43db582b9067c26fbb486413005` |
| `w4-cd90f684-custom-steady.tsv.gz` | `57108aa4d3c75d28c2a788dba1091d00de1f0353d7c5ab7cf1aad9b73509e736` | 24,325 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/57108aa4d3c75d28c2a788dba1091d00de1f0353d7c5ab7cf1aad9b73509e736` |
| `w4-cd90f684-linux-ccit4.tsv.gz` | `61c42c0ee79fe6f6691d3e9cca91f7b579d7c6f2cb00d4a9e9b5e8d6834d5e6e` | 513 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/61c42c0ee79fe6f6691d3e9cca91f7b579d7c6f2cb00d4a9e9b5e8d6834d5e6e` |
| `w4-cd90f684-linux-native46.tsv` | `d876ff165e12ca9020e8ded964e3db7e358df5a6d17d78b03dff4baa91273aa7` | 7,304 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d876ff165e12ca9020e8ded964e3db7e358df5a6d17d78b03dff4baa91273aa7` |
| `w4-cd90f684-linux-samples.tsv.gz` | `542234d586dc4cccc0ca053eec6ef59172f24afa0d1e2132b88c23fc836b204c` | 16,188 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/542234d586dc4cccc0ca053eec6ef59172f24afa0d1e2132b88c23fc836b204c` |
| `w4-cd90f684-startup-default.tsv.gz` | `d03bd7a47002c0d59a2bb9ece4ca1835202e1b637ab56e179387f05d9448fd0b` | 8,510 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d03bd7a47002c0d59a2bb9ece4ca1835202e1b637ab56e179387f05d9448fd0b` |
| `w4-cd90f684-startup-steady.tsv.gz` | `fb9f3d8a9e4ac6068e395417ce1c84861ac0bdaf6d888aa3032620e5af4037b5` | 8,517 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/fb9f3d8a9e4ac6068e395417ce1c84861ac0bdaf6d888aa3032620e5af4037b5` |
| `w4-cd90f684-w1-wasm-default.tsv.gz` | `5465e9dad5c54f8c79e0547dc56583b84478d593ec690f1d724f551db798d3b2` | 47,836 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/5465e9dad5c54f8c79e0547dc56583b84478d593ec690f1d724f551db798d3b2` |
| `w4-cd90f684-w1-wasm-steady.tsv.gz` | `0eef275f4dc46fd7f7aed90db4cd47725d526c5971eff25deacf7ff48873fc34` | 47,821 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/0eef275f4dc46fd7f7aed90db4cd47725d526c5971eff25deacf7ff48873fc34` |
| `w4-cd90f684-mac-ccit4.tsv.gz` | `92544daa8d270d899735af6b1145f5cf1ec814b2a9e0bdccbbc7bdd0b1997f1e` | 486 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/92544daa8d270d899735af6b1145f5cf1ec814b2a9e0bdccbbc7bdd0b1997f1e` |
| `w4-cd90f684-mac-native46.tsv` | `cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` | 7,304 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cfec6a4dc15622dee40353b0b16ed25da3d0b20fffb29212372099f0817bd373` |
| `w4-cd90f684-mac-prof-9cells.json.gz` | `cf74ceb83e0ebd7a8c03aa82bafdd4221f00deeb7017fa0e62268eabe24f932f` | 163,827 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cf74ceb83e0ebd7a8c03aa82bafdd4221f00deeb7017fa0e62268eabe24f932f` |
| `w4-cd90f684-mac-samples.tsv.gz` | `35ee908736657d027866fb3cf111eb426364fc7aa351082607ae18e4a7419ab2` | 14,143 | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/35ee908736657d027866fb3cf111eb426364fc7aa351082607ae18e4a7419ab2` |
