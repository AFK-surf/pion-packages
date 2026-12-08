# Folio Wave 4 Track R Gate Report (`pion@74ca0674` -> `b712be1f`)

Full verification and dual-architecture gate report for `PION_REV` upgrade from `AFK-surf/pion@a25325684aebd1ab04cb6e12a65493d43df45d75` to `AFK-surf/pion@74ca067445630877c3e4d005068b6a59c2dd4d6a` (`pion#506` SIMD Wave A, `#509` anonymous zero-page + memset + unrolled fill, `#513` static `.rodata` `ImmArray`/`ImmBytes` descriptors + pure `extern "C"` `init_consts` elision) together with `packages/brotli` staticization on `AFK-surf/pion-packages@150b768d`.

> **Revision note**: All full-matrix gate benchmarks and `folio_prof` profiles below were measured on `AFK-surf/pion@74ca067445630877c3e4d005068b6a59c2dd4d6a`. `PION_REV` in `.github/workflows/ci.yml` was subsequently advanced to `AFK-surf/pion@b712be1f3bde6b507dd1f546fab1026274ce736f` (adding only `#518` `diag native-size`, `#519` `Array` helpers, and `#520` 1-line `lean/PionLean/Basic.lean:392` `ImmBytes.from_string` Lean proof fix, with zero Folio codegen changes).

Reference baselines:
- Frozen Rust `hayro` oracle: `ci-pdf-worker.wasm` (`3,101,793 B` raw / `1,489,246 B` GNU `gzip -9n` / `1,243,890 B` `brotli -11`, `1,451` active data segments, SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`) and native `folio-rust-oracle-o3`.
- Previous gate baseline: [`w4-pion-rev-a2532568-gate.md`](./w4-pion-rev-a2532568-gate.md) (`pion@a2532568`, PR #107), plus intermediate PRs `#108`–`#116` on `main`.
- Hosts: `linux-x86_64` (`AMD Ryzen 7 PRO 8845HS`) for Wasm32 (`Node.js v24.22.1`) and x86_64 Native; `macos-arm64` (`apple-m5-max`) for arm64 Native and `folio_prof`.

## 1. CI Correctness, Hygiene & Toolchain Gates

- **Static & Python gates**:
  - `pionc fmt --check .`: `PASS` (linux & macos).
  - `pionc check --json .`: `ok=True`, `0` diagnostics (linux & macos).
  - `pionc extract-lean`: `58` `#verify` packages `PASS`.
  - `check_native_sources.py`, `check_path_deps.py --self-test` (`9/9`) & full (`150` pkgs), `gen_catalog.py --check` (`138` pkgs), `check_fixture_budget.py`, `gen_psl_index.py --check`, `gen_base_tables.py --check`, `packages/brotli/scripts/gen_tables.py --check` (added to `.github/workflows/ci.yml`), `check_folio_deps.py` (`13` pkgs / `0` errors), `test_folio_checks.py`, and bench Python unittests (`78/78` total across `folio/bench/tests`, `folio/cli/bench`, `folio_text/bench/tests`, `folio_font/bench/tests`): `PASS`.
- **Full package test suite**:
  - `pionc test --only-pkg --jobs 4 --json .`: **`151` packages, `7,971 / 7,971` tests `PASS`** (`0` failed, `0` deps skipped on both `linux-x86_64` and `macos-arm64`).
  - `check_folio_red.sh`: `0` failing red-zone packages (`0` regressions).
  - `thread_smoke` (`9` programs), `wasm32` smoke (`150` packages), `packages/crypto/audit/ct_ssa_check.py`, `packages/folio/worker/test_abi.mjs` (both unoptimized and `wasm-opt -Oz`): `PASS`.
- **SIMD & 0-FMA disassembly gates**:
  - `linux-x86_64`: `5` `_pion_simd_*_rgba8` symbols present, `235` AVX2 `ymm` instructions, **`0` FMA instructions** (`libpionrt.a` + `libpionrt_simd.a` + `folio-cli`).
  - `macos-arm64`: `5` `_pion_simd_*_rgba8` symbols present, `643` NEON vector instructions, **`0` arm64 FMA instructions**.
  - `wasm32` (`pdf-worker.wasm` `-Oz`): **`0` FMA instructions** in code sections (excluding `(data ...)` ASCII glyph names).
- **Pixel Parity Gates**:
  - **`201/201` manifest (`256, 1024, 4096 px`)**: `linux-x86_64` native, `macos-arm64` native (`3,023,480 B` `folio-cli`), `pdf-worker.wasm` (`-Oz`), and `folio-cli.wasm` ALL byte-identical to `packages/folio/bench/goldens/wasm32-simd128.tsv` (`198` `ok` + `3` expected `error:open_failed:Decryption`, `0` problems).
  - **`638/638` custom parity (`319` PDFs × `256, 1024 px`)**: `308 match + 5 partial + 6 expected_error = 319` per size (**`0` `OK_DIFFERS` / `STATUS_CHANGED` / `RUN_FAILED`**).
  - **Native 46 pixel parity vs `a2532568`**: `0` Folio pixel diffs on both `linux-x86_64` and `macos-arm64`; `34/46` exact SHA-256 `same_output` vs Rust `-O3` (`12` known Rust FMA rounding differences).

## 2. `packages/brotli` Staticization (`pion#513`)

Replaced startup Base64 dictionary decoding, top-level eager LUT initialization, and runtime LUT generators (`build_rev8`, `make_fixed_int`, `build_cmd_insert_lut`, `build_cmd_copy_lut`, `build_dict_offsets`, `build_init_mtf_words`; note `Mutex` had already been dropped on parent `150b768d` in `#115`) with compile-time static `.rodata` `ImmBytes` / `ImmArray` tables generated and checked by `packages/brotli/scripts/gen_tables.py --check` (`tables.pion` `1,142,813 B`; `static_dict` `122,784 B` SHA-256 `20e42eb1b511c21806d4d227d07e5dd06877d8ce7b3a817f378f313653f35c70`; `static_context_lut` `2,048 B` SHA-256 `0e4abc034ef46244934d117f15876cd477d0fb2ac94a023093338e72e37f7ad9`).
- `wasm_smoke` SSA verification: `57` `$__pion_imm_` line matches (`38` distinct immortal symbols), `0` `call $pion_arr_copy`, zero brotli/`Imm` runtime init inside `pion_init_consts`.
- **Decode benchmarks & true-parent 512 small-packet attribution (`linux-x86_64`, isolated core)**:
  - Three-way attribution on the 512 small-packet workload (`10 batches` / `90 batches`):
    - Parent code + swapped compiler/runtime only (`control/base`): **`1.0279×`** (`10` batches) / **`1.0256×`** (`90` batches).
    - New toolchain + swapped static tables only (`head/control`): **`0.9899×`** / **`1.0026×`** (zero table regression, plus `-35.2 KB` raw and **`-30,454 B`** `brotli -11` on `pdf-worker.wasm`, and speedups across cold single-packet, Web 2 MiB, and WOFF2 1 MiB).
    - Final combined vs true parent (`head/base`, `150b768d + a2532568`): **`1.0186× [1.0138, 1.0228]`** (`10` batches) / **`1.0283× [1.0258, 1.0306]`** (`90` batches). **Project decision**: accepted as a quantified trade-off in exchange for W1 `Instance+ABI` `8.6305× -> 0.8546×` (`-90.10%` vs Rust; Folio `114.596 -> 13.305 ms`, `-88.39%`), `-23.75%` M5 Max native total time, `-11.2%` Linux native geomean, and **`-26,614 B`** `brotli -11` (`a253` `915,162 B` -> `74ca` `Binaryen 123` `888,548 B`; same-toolchain static table swap **`-30,454 B`**); recorded and fed back upstream.
- **Same-toolchain decode benchmarks on `linux-x86_64`** (pinned core, `pion @ 74ca0674` staticized vs `150b768d` base, identical decoded SHA-256 across `pion_static`, `pion_base`, `rust_brotli`, `c_brotlidec`):

| Workload | `pion_static` | `pion_base` | vs `pion_base` | `rust_brotli` | `c_brotlidec` |
|---|---:|---:|---:|---:|---:|
| 512B HTML/CSS/Dict (`512 pkts × 10`, 15r) | `35.005 ms` | `36.074 ms` | **`0.970x`** (`1.03x` faster) | `40.681 ms` | `14.855 ms` |
| Small Packet Batch (`512 pkts × 10`, 15r) | `30.393 ms` | `31.410 ms` | **`0.968x`** (`1.03x` faster) | `36.590 ms` | `14.181 ms` |
| Web 2 MiB (`q6 × 10`, 25r) | `27.442 ms` | `28.279 ms` | **`0.970x`** (`1.03x` faster) | — | — |
| WOFF2 1 MiB (`q11 × 10`, 15r) | `25.859 ms` | `25.873 ms` | **`0.999x`** (`4.31` vs `6.41 MiB` RSS) | `15.904 ms` | `13.626 ms` |
| Cold Single 352B HTML+Dict (`iters=1`, 15r) | `3.901 ms` | `4.334 ms` | **`0.900x`** (`1.11x` faster) | `4.255 ms` | `4.240 ms` |

- **`pdf-worker.wasm` delta from `brotli` staticization alone** (both built on `pion@74ca0674`, 20 fresh Node processes): `2,057,605 -> 2,022,448 B` raw (`-35,157 B`), `1,039,703 -> 1,022,315 B` Python `gzip -9n`, `919,002 -> 888,548 B` `brotli -11` (`-30,454 B`), fresh startup total `6.429 -> 6.324 ms` (`compile` `5.735 -> 5.654 ms`, `inst` `0.705 -> 0.664 ms`).

## 3. Wasm32 Binary Size, Startup Breakdown & W1 18-Cell (`pdf-worker.wasm`)

### 3.1 Binary Size & Section Ledger (`wasm-opt -Oz`)

| Artifact | Raw bytes | `gzip -9n` (GNU) | `brotli -11` | Code bytes / fns | Data bytes / segs |
|---|---:|---:|---:|---:|---:|
| **Frozen Rust** (`ci-pdf-worker.wasm`) | `3,101,793 B` | `1,489,246 B` | `1,243,890 B` | `1,916,695 B` / `4,084` | `1,178,033 B` / `1,451` active |
| `pion@a2532568` (Track L) | `2,028,597 B` (`-34.60%`) | `1,032,359 B` (`-30.68%`) | `915,162 B` (`-26.43%`) | — | — |
| `pion@74ca0674` (`Binaryen 123`, SHA `a6cebd44…`) | `2,022,448 B` (`-34.80%`) | `1,024,170 B` (`-31.23%`) | `888,548 B` (`-28.57%`) | `955,495 B` / `1,386` | `1,062,843 B` / `90` active |
| **`pion@b712be1f` (`Binaryen 125`, SHA `49224295…`)** | **`2,022,201 B` (`-34.81%`)** | **`1,023,450 B` (`-31.28%`)** | **`888,716 B` (`-28.55%`)** | `1,385` fns | **`90` active** |

*(Both snapshots retain `90` active data segments. Under fixed `Binaryen 125`, `pion@74ca0674` and `pion@b712be1f` produce byte-identical `pdf-worker.wasm` (`SHA 49224295…`). Compared against `pion@a2532568`, the `74ca0674` `Binaryen 123` snapshot cuts `brotli -11` by **`-26,614 B`** (`915,162 -> 888,548 B`); same-toolchain static table swap cuts **`-30,454 B`** (`919,002 -> 888,548 B`). On `a6cebd44…`, Python `gzip.compress(..., compresslevel=9, mtime=0)` yields `1,022,315 B` vs Rust `1,488,844 B`, `-31.33%`.)*

### 3.2 Fresh-Process Startup Breakdown (`vector_paths p0@256`, pinned core, 2 warmup + 20 rounds)

Eliminating `init_consts` table reconstruction (`#513`) brings isolated pure `new WebAssembly.Instance` (`instantiate`) down to **`0.9313×`** (`1.230 vs 1.320 ms`) and `abi_version` alone down to **`0.2283×`** (`0.022 vs 0.095 ms`) vs Rust (see §3.3 for W1 paired `instantiate + first abi_version`: `8.6305× -> 0.8546×`, `-90.10%` relative to Rust / Folio `114.596 -> 13.305 ms`, `-88.39%`):

| Phase (20-round median) | Folio `74ca0674` | Frozen Rust | Ratio (`Folio / Rust`) |
|---|---:|---:|---:|
| `compile` (`new WebAssembly.Module`) | `9.027 ms` | `16.047 ms` | **`0.5625x`** (`-43.7%`) |
| `instantiate` (`new WebAssembly.Instance`) | `1.230 ms` | `1.320 ms` | **`0.9313x`** (`-6.9%`) |
| `abi_version` | `0.022 ms` | `0.095 ms` | **`0.2283x`** |
| **`compile + instantiate + abi_version`** | **`10.382 ms`** | **`17.551 ms`** | **`0.5915x`** (`-40.8%`) |
| `open` (`OPCODE_OPEN`) | `6.835 ms` | `3.574 ms` | `1.9126x` (`+91.3%`) |
| **`cold0`** (`render` iter 0) | **`23.708 ms`** | **`33.039 ms`** | **`0.7176x`** (`-28.2%`) |
| `warm` (median `render` iters `2..7`) | `1.242 ms` | `1.241 ms` | **`1.0015x`** (`warm/rust`) |

### 3.3 W1 18-Cell Paired Wasm32 (`aa_timing.py`, `--warmup 2 --rounds 5 --repeat 8`, `iters 2..7`)

*(Note: during W1/Native Linux collection, `linux-x86_64` shared host 1-minute load average was `21.8–34.6` on `default` and `13.7–21.1` on `steady`; runs remained strictly paired A/B on the quietest pinned core.)*

- **`default` tier** ([`w4-74ca0674-w1-wasm-default.tsv.gz`](./w4-74ca0674-w1-wasm-default.tsv.gz)):
  - **Bucket sum (`ALL all`)**: **`0.9236x [0.9039, 0.9438]`** (`p50 = 1,589.0 ms`, `p95 = 1,607.4 ms`, improved from `a253` `0.9304x`).
  - **Cold render0 (`ALL all`, `render` iter 0 only)**: **`0.8100x [0.7887, 0.8319]`**; **full cold-start phase sum** (`compile + Instance+ABI + copy_in + open + copy0 + render0`): **`0.8275×`**.
  - **Wasm compile (`ALL all`)**: `0.5642x [0.5397, 0.5898]`; **Wasm `instantiate + first abi_version` (`ALL all`)**: **`0.8546x [0.7887, 0.9261]`** (`13.305 ms` / round ≈ `0.89 ms/run`, down from **`8.6305x`** / `114.596 ms` on `a253`: **`-90.10%`** vs Rust, Folio **`-88.39%`**).
  - **Open (`ALL all`)**: `1.5620x [1.4820, 1.6462]`; **Copy in (`ALL all`)**: `3.8003x [3.6620, 3.9439]`; **Copy out (`ALL all`)**: `1.1533x [1.1187, 1.1890]`; **Process CPU (`ALL all`)**: **`0.9356x [0.9243, 0.9471]`**.
  - **18-cell per-page geomean**: **`0.7810x`**, **`5/18`** cells `> 1.00x` (`integration_coat_of_arms@256/1024/4096`, `path_rendering_16@256/1024`; down from `7/18` on `a253`).
- **`--no-liftoff` (`steady` tier)** ([`w4-74ca0674-w1-wasm-steady.tsv.gz`](./w4-74ca0674-w1-wasm-steady.tsv.gz)):
  - **Bucket sum (`ALL all`)**: **`0.7956x [0.7773, 0.8144]`** (`@256px` `1.3901x`, `@1024px` `1.0725x`, `@4096px` `0.6852x`).
  - **Cold render0 (`ALL all`, `render` iter 0 only)**: **`0.7039x [0.6864, 0.7218]`**; **full cold-start phase sum** (`compile + Instance+ABI + copy_in + open + copy0 + render0`): **`0.8215×`**; **Open (`ALL all`)**: **`0.9259x [0.9066, 0.9457]`**; **Process CPU (`ALL all`)**: **`0.8433x [0.8286, 0.8583]`**.
  - **18-cell per-page geomean**: **`0.5261x`**, only **`3/18`** cells `> 1.00x`: `integration_coat_of_arms:p0@256` (`1.4388x`), `integration_coat_of_arms:p0@1024` (`1.3380x`), and `path_rendering_16:p0@256` (`1.4244x`).

| W1 Cell (per render, `iter 2..7` median ms) | `default` Folio | `default` Rust | `default` Ratio [CI95] | `steady` Folio | `steady` Rust | `steady` Ratio [CI95] |
|---|---:|---:|---|---:|---:|---|
| `vector_paths` p0@256 | `3.822` | `3.585` | `0.8733x` [0.3579, 2.1306] | `0.355` | `0.459` | **`0.7615x`** [0.7033, 0.8245] |
| `vector_paths` p0@1024 | `7.575` | `7.135` | `0.9974x` [0.7130, 1.3952] | `1.222` | `3.166` | **`0.3902x`** [0.3666, 0.4153] |
| `vector_paths` p0@4096 | `11.584` | `23.148` | **`0.4893x`** [0.4671, 0.5126] | `8.002` | `23.103` | **`0.3463x`** [0.3365, 0.3564] |
| `path_rendering_16` p0@256 | `10.943` | `7.413` | `1.5650x` [1.3947, 1.7560] | `2.497` | `1.618` | `1.4244x` [1.2369, 1.6402] |
| `path_rendering_16` p0@1024 | `8.963` | `6.925` | `1.2678x` [1.1872, 1.3539] | `4.354` | `4.867` | **`0.8991x`** [0.8554, 0.9451] |
| `path_rendering_16` p0@4096 | `22.552` | `45.805` | **`0.5026x`** [0.4664, 0.5416] | `24.449` | `50.611` | **`0.4939x`** [0.4362, 0.5593] |
| `integration_coat_of_arms` p0@256 | `24.401` | `18.205` | `1.3668x` [1.3167, 1.4189] | `24.238` | `16.890` | `1.4388x` [1.3772, 1.5031] |
| `integration_coat_of_arms` p0@1024 | `40.267` | `25.879` | `1.4484x` [1.2456, 1.6841] | `39.102` | `29.492` | `1.3380x` [1.2268, 1.4592] |
| `integration_coat_of_arms` p0@4096 | `106.281` | `100.568` | `1.0569x` [1.0004, 1.1166] | `108.206` | `119.223` | **`0.9040x`** [0.8698, 0.9395] |
| `page_rotation_90` p0@256 | `1.648` | `1.482` | `0.9821x` [0.1973, 4.8885] | `0.231` | `0.327` | **`0.7140x`** [0.5653, 0.9019] |
| `page_rotation_90` p0@1024 | `5.894` | `8.172` | `0.7849x` [0.5993, 1.0280] | `0.922` | `2.480` | **`0.3547x`** [0.3142, 0.4005] |
| `page_rotation_90` p0@4096 | `7.972` | `16.305` | **`0.4825x`** [0.4068, 0.5722] | `4.078` | `13.917` | **`0.2895x`** [0.2643, 0.3172] |
| `cropbox_rotate_2page` p0@256 | `1.137` | `1.384` | `0.8417x` [0.4833, 1.4660] | `0.182` | `0.256` | **`0.6926x`** [0.6011, 0.7979] |
| `cropbox_rotate_2page` p0@1024 | `2.137` | `4.891` | **`0.5575x`** [0.3406, 0.9124] | `0.647` | `1.832` | **`0.3433x`** [0.3245, 0.3631] |
| `cropbox_rotate_2page` p0@4096 | `3.432` | `5.165` | **`0.6957x`** [0.5648, 0.8569] | `1.247` | `4.322` | **`0.3017x`** [0.2608, 0.3490] |
| `cropbox_rotate_2page` p1@256 | `0.134` | `0.295` | `0.6040x` [0.1037, 3.5192] | `0.051` | `0.143` | **`0.3768x`** [0.3371, 0.4212] |
| `cropbox_rotate_2page` p1@1024 | `1.290` | `1.898` | **`0.5245x`** [0.2981, 0.9229] | `0.323` | `1.493` | **`0.2055x`** [0.1911, 0.2210] |
| `cropbox_rotate_2page` p1@4096 | `1.163` | `3.664` | **`0.3414x`** [0.2582, 0.4515] | `0.569` | `2.844` | **`0.2068x`** [0.1790, 0.2390] |

## 4. 313 Custom Wasm32 Memory & `--no-liftoff` Steady Gate

Measured across all `313` custom PDFs (`308` `ok` + `5` `partial:unsupported` at `256` & `1024 px`) via `run_wasm.mjs --repeat 8`:

- **Linear memory high-water mark (`default`, [`w4-74ca0674-custom-mem.tsv.gz`](./w4-74ca0674-custom-mem.tsv.gz))**:
  - **`@256px`**: Folio `<=` Rust on **`291/313` (`93.0%`**, up from `266/313` on `a253`); total `16,393` pages (`1,024.6 MiB`) vs Rust `20,576` pages (`1,286.0 MiB`) (**`-20.33%`**, geomean `0.7628x`), corpus max `1,155p` (`72.19 MiB`) vs `1,142p` (`71.38 MiB`).
    - Top 5 `> Rust` (`@256px`, out of `22` files): `tile_clamp_bug.pdf` (`266 vs 146p`, `16.62 vs 9.12 MiB`, `+82.2%`), `stream_jpx_6.pdf` (`190 vs 136p`, `11.88 vs 8.50 MiB`, `+39.7%`), `stream_flate_bpc_1.pdf` (`144 vs 97p`, `9.00 vs 6.06 MiB`, `+48.5%`), `pdftc_900k_1016_page_3.pdf` (`126 vs 90p`, `7.88 vs 5.62 MiB`, `+40.0%`), `stream_jpx_3.pdf` (`135 vs 103p`, `8.44 vs 6.44 MiB`, `+31.1%`).
  - **`@1024px`**: Folio `<=` Rust on **`303/313` (`96.8%`**, up from `301/313` on `a253`); total `32,964` pages (`2,060.2 MiB`) vs Rust `56,290` pages (`3,518.1 MiB`) (**`-41.44%`**, geomean `0.6249x`), corpus max `1,157p` (`72.31 MiB`) vs Rust `6,591p` (`411.94 MiB`, different files).
    - All `10` `@1024px` files where Folio memory `>` Rust (highest excess first): `image_ccit_4.pdf` (`228 vs 154p` / `14.25 vs 9.62 MiB`, `+4.62 MiB`), `pdftc_900k_0907.pdf` (`299 vs 238p` / `18.69 vs 14.88 MiB`, `+3.81 MiB`), `tile_clamp_bug.pdf` (`400 vs 346p` / `25.00 vs 21.62 MiB`, `+3.38 MiB`), `filter_flate_1bit.pdf` (`258 vs 205p` / `16.12 vs 12.81 MiB`, `+3.31 MiB`), `image_inline_5.pdf` (`166 vs 132p` / `10.38 vs 8.25 MiB`, `+2.12 MiB`), `image_jbig2_crash.pdf` (`210 vs 179p` / `13.12 vs 11.19 MiB`, `+1.94 MiB`), `stream_jpx_6.pdf` (`268 vs 239p` / `16.75 vs 14.94 MiB`, `+1.81 MiB`), `flate_predictor_bpc_1.pdf` (`1,157 vs 1,142p` / `72.31 vs 71.38 MiB`, `+0.94 MiB`), `issue_missing_jpeg_image.pdf` (`149 vs 140p` / `9.31 vs 8.75 MiB`, `+0.56 MiB`), `stream_flate_bpc_1.pdf` (`198 vs 196p` / `12.38 vs 12.25 MiB`, `+0.12 MiB`).
- **`--no-liftoff` true steady latency (`308` `ok` PDFs, `iters 2..7`, [`w4-74ca0674-custom-steady.tsv.gz`](./w4-74ca0674-custom-steady.tsv.gz))**:
  - **`@256px`**: geomean **`1.1469x`** (vs `1.246x` on `a253`), `< Rust`: **`107/308` (`34.7%`)**, `±5%`: **`100W / 15T / 193L`**, total **`4,972.0 vs 3,536.0 ms` (`1.4061x`)**, cold geomean `0.8643x`.
  - **`@1024px`**: geomean **`0.8877x`** (vs `0.964x` on `a253`), `< Rust`: **`148/308` (`48.1%`)**, `±5%`: **`139W / 25T / 144L`**, total **`22,665.8 vs 26,001.4 ms` (`0.8717x`, `-12.83%`)**, cold geomean `0.8696x`.

## 5. Native `x86_64` & `arm64` 46-Scenario Paired Gate (+ `image_ccit_4`)

Paired alternating execution (`2` warmup + `5` measured rounds × `5` repeats, steady render = mean of iters `1..4`, median over rounds). Zero Folio pixel diffs vs `a2532568`; **`34/46`** exact byte-identical `same_output` vs Rust `-O3` (the remaining `12` diagnostic cells are known Rust FMA rounding differences):

| Architecture | `46`-Cell Geomean | Prev (`a253`) Geomean | `46`-Cell Sum (`Folio / Rust`) | **`34/46` Same-Output Sum** (`Folio / Rust`) | Point `±5%` (`W/T/L`) | Strict 95% CI (`W/T/L`) | Cells `> 1.00x` | `image_ccit_4 p0@1024` |
|---|---:|---:|---:|---:|---|---|---:|---|
| **`linux-x86_64`** | **`1.2528x`** | `1.4109x` | `1,337.6 vs 2,259.3 ms` (**`0.5921x`**) | `337.4 vs 270.0 ms` (**`1.2496×`**) | `16W / 1T / 29L` | `15W / 4T / 27L` | `29/46` | `20.227 vs 8.070 ms` (**`2.6971x`** `[2.4446, 2.9756]`) |
| **`macos-arm64`** | **`1.7524x`** | `1.9052x` (`-8.02%`) | `783.1 vs 656.9 ms` (`1.1922x`) | `127.6 vs 56.4 ms` (**`2.2637×`**) | `6W / 3T / 37L` | `6W / 3T / 37L` | `39/46` | `11.224 vs 3.495 ms` (**`3.2526x`** `[3.2081, 3.2976]`) |

*(Note: on `linux-x86_64` under shared CPU load during this run, both engines slowed down vs the idle `a253` baseline — Rust `1.2253x`, Folio `1.0880x` — so the paired alternating `Folio / Rust` ratio improved from `1.4109x -> 1.2528x` (`-11.2%`). On `macos-arm64` at idle load, **`46`-scenario total elapsed time** dropped **`-23.75%`** (`783.1 vs 1,027.0 ms` = **`0.7625×`** vs `a253`), while the per-cell geomean improved from `1.9052x -> 1.7524x` (`-8.02%`). `34/46` same-output subtotals above sum each scenario's round-median ms over the exact `same_output=1` gate subset.)*

<details><summary>Full 46-Scenario Dual-Arch Paired Table (all cells, including all 29 Linux and 39 Mac cells &gt; 1.00x)</summary>

| Scenario | Eq | Linux Folio ms | Linux Rust ms | Linux Ratio [95% CI] | Linux `a253` | Mac Folio ms | Mac Rust ms | Mac Ratio [95% CI] | Mac `a253` |
|---|---:|---:|---:|---|---:|---:|---:|---|---:|
| `vector_paths` p0@256 | 1 | `0.428` | `0.284` | **`1.4734x`** [1.3294, 1.6330] | `1.7225x` | `0.120` | `0.075` | **`1.5900x`** [1.5678, 1.6126] | `1.6951x` |
| `vector_paths` p0@1024 | 0 | `2.884` | `1.307` | **`2.2207x`** [2.1520, 2.2916] | `2.3619x` | `0.392` | `0.361` | **`1.0696x`** [1.0391, 1.1009] | `1.0292x` |
| `vector_paths` p0@4096 | 0 | `13.041` | `17.191` | `0.9193x` [0.7483, 1.1293] | `1.3074x` | `2.836` | `1.730` | **`1.6336x`** [1.5757, 1.6936] | `1.6494x` |
| `path_rendering_16` p0@256 | 1 | `1.705` | `0.620` | **`2.7014x`** [2.4393, 2.9916] | `2.7696x` | `0.666` | `0.212` | **`3.1441x`** [3.0559, 3.2348] | `3.0099x` |
| `path_rendering_16` p0@1024 | 1 | `4.212` | `4.188` | `0.9551x` [0.8610, 1.0596] | `1.0412x` | `1.041` | `0.600` | **`1.7372x`** [1.7059, 1.7690] | `1.7870x` |
| `path_rendering_16` p0@4096 | 1 | `29.989` | `77.756` | `0.3823x` [0.3625, 0.4032] | `0.3772x` | `6.175` | `3.970` | **`1.5699x`** [1.5386, 1.6019] | `1.7281x` |
| `integration_coat_of_arms` p0@256 | 1 | `23.600` | `7.811` | **`2.7424x`** [2.2435, 3.3523] | `3.0503x` | `8.829` | `2.934` | **`3.0219x`** [3.0012, 3.0428] | `2.8816x` |
| `integration_coat_of_arms` p0@1024 | 0 | `46.220` | `15.009` | **`3.1432x`** [2.9597, 3.3381] | `3.1198x` | `14.244` | `4.615` | **`3.0600x`** [2.9910, 3.1305] | `3.0204x` |
| `integration_coat_of_arms` p0@4096 | 0 | `166.968` | `109.949` | **`1.5090x`** [1.4365, 1.5852] | `1.3137x` | `41.497` | `14.444` | **`2.8785x`** [2.8630, 2.8941] | `2.6976x` |
| `page_rotation_90` p0@256 | 1 | `0.228` | `0.163` | **`1.3921x`** [1.2059, 1.6070] | `1.1436x` | `0.079` | `0.048` | **`1.6820x`** [1.5943, 1.7744] | `1.7903x` |
| `page_rotation_90` p0@1024 | 0 | `2.120` | `2.787` | `0.7292x` [0.6453, 0.8240] | `0.7454x` | `0.282` | `0.278` | **`1.0314x`** [0.9958, 1.0683] | `1.0584x` |
| `page_rotation_90` p0@4096 | 1 | `8.781` | `20.657` | `0.4186x` [0.3827, 0.4578] | `0.4170x` | `0.925` | `0.860` | **`1.0754x`** [1.0372, 1.1149] | `1.0678x` |
| `cropbox_rotate_2page` p1@256 | 1 | `0.042` | `0.053` | `0.7729x` [0.6379, 0.9366] | `0.5872x` | `0.015` | `0.018` | `0.7706x` [0.7016, 0.8464] | `0.7608x` |
| `cropbox_rotate_2page` p1@1024 | 1 | `0.899` | `1.709` | `0.5532x` [0.5131, 0.5964] | `0.5853x` | `0.085` | `0.112` | `0.7552x` [0.7363, 0.7746] | `0.8055x` |
| `cropbox_rotate_2page` p1@4096 | 1 | `1.627` | `3.063` | `0.5118x` [0.4295, 0.6099] | `0.5814x` | `0.140` | `0.282` | `0.5016x` [0.4830, 0.5210] | `0.5456x` |
| `text_standard14` p0@1024 | 1 | `6.859` | `5.511` | **`1.2430x`** [1.1044, 1.3989] | `1.3484x` | `1.932` | `1.054` | **`1.8667x`** [1.8361, 1.8979] | `1.9814x` |
| `font_type1_10` p0@1024 | 1 | `12.918` | `8.368` | **`1.5338x`** [1.3635, 1.7254] | `1.8787x` | `4.679` | `2.008` | **`2.3316x`** [2.2951, 2.3687] | `2.6581x` |
| `fonts_type1_latex` p0@1024 | 1 | `16.204` | `12.614` | **`1.3257x`** [1.2400, 1.4173] | `1.7664x` | `5.904` | `4.773` | **`1.2400x`** [1.2280, 1.2521] | `1.8329x` |
| `font_truetype_7` p1@1024 | 1 | `9.383` | `6.852` | **`1.3947x`** [1.3494, 1.4416] | `1.6432x` | `3.847` | `2.228` | **`1.7287x`** [1.6790, 1.7798] | `2.2999x` |
| `font_type1_cff_5` p0@1024 | 1 | `4.992` | `4.321` | **`1.2210x`** [1.0606, 1.4056] | `1.3726x` | `1.875` | `0.998` | **`1.8766x`** [1.8145, 1.9408] | `2.1357x` |
| `pdfjs_cid_cff` p0@1024 | 1 | `2.126` | `3.235` | `0.6214x` [0.5498, 0.7022] | `0.6040x` | `0.349` | `0.356` | `0.9576x` [0.9004, 1.0184] | `0.8742x` |
| `font_type3_filled_glyphs` p0@1024 | 0 | `15.976` | `15.007` | **`1.0992x`** [0.9715, 1.2438] | `0.9987x` | `9.385` | `6.222` | **`1.5238x`** [1.4540, 1.5970] | `1.3924x` |
| `pdfjs_simpletype3font` p0@1024 | 1 | `1.516` | `2.571` | `0.5564x` [0.5171, 0.5986] | `0.6004x` | `0.129` | `0.252` | `0.4996x` [0.4724, 0.5283] | `0.4295x` |
| `font_vertical` p0@1024 | 0 | `9.100` | `3.087` | **`2.8682x`** [2.7292, 3.0143] | `3.1737x` | `2.350` | `0.970` | **`2.3984x`** [2.2891, 2.5128] | `2.2652x` |
| `font_cid_2` p0@1024 | 1 | `1.769` | `2.359` | `0.7498x` [0.7306, 0.7696] | `1.0126x` | `0.384` | `0.428` | `0.8688x` [0.8390, 0.8997] | `1.6302x` |
| `pdfjs_arabiccidtruetype` p0@1024 | 1 | `4.364` | `3.570` | **`1.2016x`** [1.1027, 1.3094] | `1.0653x` | `1.459` | `0.815` | **`1.7741x`** [1.6917, 1.8605] | `1.7080x` |
| `image_rgb8_jpg` p0@1024 | 1 | `7.815` | `4.348` | **`1.8667x`** [1.7532, 1.9876] | `2.4047x` | `3.267` | `0.805` | **`4.0451x`** [3.9205, 4.1737] | `3.9092x` |
| `image_cmyk_icc_jpg` p0@1024 | 0 | `17.993` | `19.807` | `0.8342x` [0.7543, 0.9226] | `1.7214x` | `6.678` | `6.689` | **`1.0110x`** [0.9926, 1.0298] | `2.0783x` |
| `pdfjs_cmykjpeg` p0@1024 | 0 | `5.358` | `3.169` | **`1.6676x`** [1.4018, 1.9838] | `1.5655x` | `1.593` | `0.495` | **`3.2772x`** [3.1571, 3.4018] | `3.0277x` |
| `stream_jpx_5` p0@1024 | 0 | `61.662` | `26.300` | **`2.3296x`** [2.2018, 2.4648] | `2.3982x` | `30.603` | `16.000` | **`1.9056x`** [1.8850, 1.9264] | `1.9918x` |
| `stream_jpx_1` p2@1024 | 1 | `14.061` | `7.592` | **`1.8392x`** [1.6707, 2.0246] | `1.9492x` | `5.188` | `2.182` | **`2.3670x`** [2.3033, 2.4324] | `2.7029x` |
| `image_ccit_3` p0@1024 | 1 | `14.616` | `5.359` | **`2.8160x`** [2.6872, 2.9508] | `3.3522x` | `7.891` | `2.460` | **`3.2283x`** [3.1547, 3.3036] | `3.3113x` |
| `pdfjs_ccitt_EndOfBlock_false` p0@1024 | 1 | `3.614` | `1.468` | **`2.4786x`** [2.2911, 2.6815] | `3.6647x` | `1.208` | `0.444` | **`2.6523x`** [2.5346, 2.7754] | `2.4861x` |
| `image_jbig2_crash` p0@1024 | 1 | `30.530` | `11.229` | **`2.5326x`** [2.2422, 2.8606] | `2.7026x` | `12.873` | `5.151` | **`2.5229x`** [2.4764, 2.5704] | `2.6166x` |
| `image_jbig2_2` p0@1024 | 1 | `51.584` | `19.280` | **`2.6269x`** [2.4856, 2.7762] | `2.8854x` | `25.245` | `10.942` | **`2.2038x`** [1.9952, 2.4342] | `2.3528x` |
| `mask_luminosity` p0@1024 | 1 | `6.766` | `7.810` | `0.8847x` [0.8251, 0.9486] | `1.6525x` | `3.314` | `1.695` | **`1.9472x`** [1.8953, 2.0005] | `3.4908x` |
| `resvg_masking_mask_with_image` p0@1024 | 1 | `7.740` | `8.882` | `0.8928x` [0.8114, 0.9824] | `1.6888x` | `2.167` | `1.687` | **`1.2929x`** [1.2807, 1.3052] | `3.3287x` |
| `image_rgba8_icc` p0@1024 | 1 | `10.415` | `5.639` | **`1.7094x`** [1.5493, 1.8860] | `1.8472x` | `3.118` | `0.970` | **`3.2319x`** [3.1912, 3.2731] | `3.1157x` |
| `pdfjs_alphatrans` p0@1024 | 1 | `5.179` | `4.480` | **`1.0885x`** [0.9698, 1.2218] | `1.3060x` | `1.335` | `0.594` | **`2.2249x`** [2.1947, 2.2555] | `2.2112x` |
| `pattern_shading_type2_many` p0@1024 | 1 | `27.555` | `10.986` | **`2.6313x`** [2.3081, 2.9997] | `2.3521x` | `13.405` | `4.027` | **`3.3540x`** [3.3119, 3.3965] | `3.4200x` |
| `pattern_shading_type6_2` p0@1024 | 0 | `547.933` | `1724.770` | `0.3170x` [0.3088, 0.3253] | `0.3433x` | `496.772` | `533.178` | `0.9311x` [0.9190, 0.9433] | `0.9369x` |
| `pattern_tiling_nested` p0@1024 | 1 | `14.986` | `6.012` | **`2.5222x`** [2.4362, 2.6112] | `3.9230x` | `6.205` | `1.281` | **`4.8685x`** [4.8130, 4.9246] | `6.8351x` |
| `pdfjs_freeculture` p1@1024 | 1 | `7.274` | `6.118` | **`1.1542x`** [1.0856, 1.2270] | `1.4092x` | `2.905` | `1.509` | **`1.9333x`** [1.8700, 1.9987] | `1.7267x` |
| `corpus_0004641` p43@1024 | 0 | `110.975` | `50.904` | **`2.0956x`** [1.9784, 2.2198] | `2.3422x` | `48.872` | `15.504` | **`3.1463x`** [3.1177, 3.1751] | `3.3579x` |
| `encrypted_aes_256` p0@1024 | 1 | `2.161` | `3.224` | `0.6880x` [0.6501, 0.7282] | `0.7037x` | `0.397` | `0.347` | **`1.1463x`** [1.1208, 1.1724] | `1.0885x` |
| `xref_invalid_offsets` p0@1024 | 1 | `1.443` | `1.860` | `0.7893x` [0.7236, 0.8610] | `0.8150x` | `0.455` | `0.251` | **`1.7906x`** [1.6867, 1.9009] | `1.5280x` |

</details>

## 6. `apple-m5-max` (`arm64`) `folio_prof` W3A+W3B Hotspot Attribution (9 Slow Cells)

Fresh `--release --profile=cpu,alloc` (`PION_PROF_MODES=3`, `PION_PROF_SAMPLE_RATE=16`) + `--release --profile=rc` (`PION_PROF_MODES=4`) + uninstrumented clean baseline (`--repeat 6` steady median) across the 9 representative slow cells on `macos-arm64`:

| Scenario (`cell`) | Clean `--repeat 6` med | `cpu_ms` (`ca`) | Ex-`sha` samples | Managed Alloc (`objects`) | Backing Alloc (`objects`) | RC `inc` / `dec` / `destroy` | Dominant Non-`sha_block` Self CPU (Ex-`sha` %) | Top RC Sites |
|---|---:|---:|---:|---:|---:|---|---|---|
| `pattern_tiling_nested@1024` | `6.208 ms` | `993.5` | `468/479` | `12.71 MiB` (`237,528`) | `684.20 MiB` (`72,252`) | `29,794 / 38,325 / 8,535` | `image_bilinear_at` `39.5%`; `fill_sampled_span` `19.2%`; `wrap_index` `9.2%`; `image_coord_rcp` `9.0%` | `Tiles::push_row_extents` (`rc:other` + `rc:scope_drop`, `12.4%` @ `sparse_strip/src/tile.pion:308`) |
| `image_rgb8_jpg@1024` | `3.229 ms` | `832.7` | `431/438` | `26.01 MiB` (`618,234`) | `1,140.44 MiB` (`60,753`) | `83,699 / 96,596 / 12,901` | `fill_axis_span` `72.9%`; `copy_words` `5.1%`; `pion_simd_over_rgba8` `3.2%`; `write_rgba` `2.3%` | `ScanState::decode_block` (`rc:other` `20.8%` / `rc:scope_drop` `15.6%` @ `jpeg/src/scan.pion:296,305`) |
| `mask_luminosity@1024` | `3.243 ms` | `838.4` | `397/405` | `14.60 MiB` (`267,500`) | `2,405.16 MiB` (`97,256`) | `55,124 / 61,022 / 5,902` | `composite_alpha_normal` `57.4%`; `fill_luminance` `15.1%`; `pion_simd_over_rgba8` `6.3%`; `copy_words` `5.5%` | `Fine::paint_fill` (`rc:scope_drop` + `rc:other`, `13.2%` @ `sparse_strip/src/fine.pion:240,199`) |
| `image_ccit_3@1024` | `8.159 ms` | `991.5` | `621/621` | `3.07 MiB` (`56,365`) | `1,060.29 MiB` (`18,877`) | `119,946 / 122,879 / 2,937` | `weight_sum` `16.3%`; `gray_taps` `16.1%`; `fill_axis_span` `15.1%`; `vertical_row` `13.5%` | `read_2d_line` (`rc:other` `37.7%` @ `ccitt/src/lines.pion:118`); `FaxLine::advance` (`26.0%` @ `:61`) |
| `image_cmyk_icc_jpg@1024` | `6.693 ms` | `681.2` | `545/553` | `13.91 MiB` (`332,652`) | `1,028.96 MiB` (`31,553`) | `104,311 / 121,471 / 17,164` | `copy_words` `49.5%`; `bake_lut4_17_mft` `9.2%`; `eval_lut4_17_tri` `7.2%`; `decode_hex_opt` `4.2%` | `ScanState::decode_block` (`rc:other` `22.1%` / `rc:scope_drop` `16.6%` @ `jpeg/src/scan.pion:296,305`) |
| `font_type1_10@1024` | `4.652 ms` | `970.9` | `459/459` | `530.38 MiB` (`7,290,241`) | `1,119.73 MiB` (`1,545,794`) | `1,055,199 / 1,299,703 / 244,508` | `source_over_masked` `11.5%`; `fill_axis_tint_nearest` `5.2%`; `pion_rc_dec` `3.7%`; `gr_draw_line` `3.1%` | `intersect_with` (`rc:other` `6.2%` @ `sparse_strip/src/util.pion:292`); `CffHinter::hint` (`4.3%` @ `folio_font/src/cff_hint.pion:702`) |
| `corpus_0004641@1024` | `48.519 ms` | `1,029.1` | `601/613` | `65.66 MiB` (`1,198,923`) | `1,887.12 MiB` (`418,970`) | `249,866 / 456,754 / 206,892` | `store_tile_component` `22.0%`; `horizontal_rgb_row` `20.6%`; `lift_v_97_range` `9.5%`; `copy_words` `8.5%` | `decode_bands` (`rc:scope_drop` `6.6%` + `4.4%` @ `jpeg2000/src/bitplane.pion:793,766`) |
| `integration_coat_of_arms@4096` | `40.092 ms` | `1,538.3` | `797/880` | `193.21 MiB` (`4,036,927`) | `2,122.22 MiB` (`349,680`) | `3,409,721 / 4,083,011 / 673,294` | `copy_words` `33.8%`; `strip_render` `28.2%`; `Tiles::sort_tiles` `4.9%`; `fill_words` `4.1%` | `Tiles::push_row_extents` (`rc:other` + `rc:scope_drop`, `24.6%` @ `sparse_strip/src/tile.pion:308`) |
| `path_rendering_16@4096` | `6.103 ms` | `1,037.6` | `696/784` | `132.66 MiB` (`2,887,680`) | `6,712.71 MiB` (`532,840`) | `341,991 / 462,929 / 120,942` | `fill_words` `46.0%`; `copy_words` `21.8%`; `rect_render` `3.2%`; `pion_rc_dec` `1.4%` | `Ctx::interpret` (`rc:other` `7.2%` / `rc:scope_drop` `6.4%` @ `folio_interpret/src/ops.pion:400`) |

**Top 15 Aggregate CPU Hotspots across the 9 `folio_prof` cells** (mean ex-`sha_block` share across all 9 cells):

| Rank | Function | Category | Mean Ex-`sha` Share | Total Samples | Location |
|---:|---|---|---:|---:|---|
| 1 | `copy_words` | `user` | `14.37%` | `812` | `packages/sparse_strip/src/fine.pion:495` |
| 2 | `ImagePaint::fill_axis_span` | `user` | `9.88%` | `413` | `packages/sparse_strip/src/image_sampler.pion:753` |
| 3 | `[external]` | `external` | `6.86%` | `367` | — |
| 4 | `composite_alpha_normal` | `user` | `6.38%` | `228` | `packages/sparse_strip/src/sampled_paint.pion:290` |
| 5 | `fill_words` | `user` | `5.57%` | `353` | `packages/sparse_strip/src/fine.pion:475` |
| 6 | `image_bilinear_at` | `user` | `4.39%` | `185` | `packages/sparse_strip/src/image_sampler.pion:241` |
| 7 | `strip_render` | `user` | `3.42%` | `239` | `packages/sparse_strip/src/strip.pion:161` |
| 8 | `store_tile_component` | `user` | `2.44%` | `132` | `packages/jpeg2000/src/tiles.pion:202` |
| 9 | `horizontal_rgb_row` | `user` | `2.29%` | `124` | `packages/folio_render/src/image_resample.pion:516` |
| 10 | `ImagePaint::fill_sampled_span` | `user` | `2.14%` | `90` | `packages/sparse_strip/src/image_sampler.pion:467` |
| 11 | `weight_sum` | `user` | `1.81%` | `101` | `packages/folio_render/src/image_resample.pion:333` |
| 12 | `gray_taps` | `user` | `1.79%` | `100` | `packages/folio_render/src/image_resample.pion:414` |
| 13 | `fill_luminance` | `user` | `1.68%` | `60` | `packages/folio_render/src/soft_mask.pion:81` |
| 14 | `vertical_row` | `user` | `1.50%` | `84` | `packages/folio_render/src/image_resample.pion:279` |
| 15 | `source_over_masked` | `user` | `1.33%` | `55` | `packages/sparse_strip/src/blend.pion:237` |

## 7. Reproducible Raw Archives

- Linux W1 Wasm32 (`default` / `steady`): [`w4-74ca0674-w1-wasm-default.tsv.gz`](./w4-74ca0674-w1-wasm-default.tsv.gz), [`w4-74ca0674-w1-wasm-steady.tsv.gz`](./w4-74ca0674-w1-wasm-steady.tsv.gz)
- 313 Custom Wasm32 (`mem` / `--no-liftoff` `steady`): [`w4-74ca0674-custom-mem.tsv.gz`](./w4-74ca0674-custom-mem.tsv.gz), [`w4-74ca0674-custom-steady.tsv.gz`](./w4-74ca0674-custom-steady.tsv.gz)
- Linux Native 46 + `image_ccit_4`: [`w4-74ca0674-linux-samples.tsv.gz`](./w4-74ca0674-linux-samples.tsv.gz), [`w4-74ca0674-linux-native46.tsv`](./w4-74ca0674-linux-native46.tsv), [`w4-74ca0674-linux-ccit4.tsv.gz`](./w4-74ca0674-linux-ccit4.tsv.gz)
- macOS Native 46 + `image_ccit_4`: [`w4-74ca0674-mac-samples.tsv.gz`](./w4-74ca0674-mac-samples.tsv.gz), [`w4-74ca0674-mac-native46.tsv`](./w4-74ca0674-mac-native46.tsv), [`w4-74ca0674-mac-ccit4.tsv.gz`](./w4-74ca0674-mac-ccit4.tsv.gz)
