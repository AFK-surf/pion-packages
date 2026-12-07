# Folio W0 Serial A/A Timing & RSS Baseline (`monoid@428e35b8d211`)

All A/A timing and RSS baselines below were measured strictly serially (never running 256, 1024, and 4096 px concurrently) with `--cpu` core pinning on the full W0-expanded corpus (**56 documents / 67 entries / 201 size×page scenarios**). Raw compressed `.tsv.gz` sample archives exceed the 64 KiB per-file / 1 MiB package limit enforced by `scripts/check_fixture_budget.py` (`105–476 KiB` / `107,099–487,935 B`) and are archived in the private content-addressed mirror [`AFK-surf/folio-corpus`](https://github.com/AFK-surf/folio-corpus) under `sha256/<sha256>` (listed in §1.1 below with exact SHA-256 checksums and `aa_stats.py` verification commands). Every `aa_stats.py` summary table generated from those TSVs is included below.

## 1. Environments & Binaries

- **Wasm32 artifact**: `pdf-worker.wasm` extracted from `AFK-surf/monoid` main CI (`monoid@428e35b8d211`, artifact `pdf-wasm-wasm32-f180a8c53d01190fef3ef59e`), `3,101,793 B`, SHA-256 `2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80`, executed on Node `v24.22.1`.
- **Native `-Oz` / `-O3` binaries**: Built on Linux x86_64 (AMD Ryzen 7 PRO 8845HS) from identical `rustc 1.95.0` / `Cargo.lock` (`folio-rust-oracle` with `opt-level = "z"`, `16,803,504 B`; `folio-rust-oracle-o3` with `opt-level = 3`). Both produce 0 pixel differences against the `native-x86_64` golden table (`201/201` exact hash matches).
- **Host A (`xeon-2.20ghz`, Native `-Oz`, `-O3`, and `--rss-only`)**: `Linux 7.0.0-1021-gcp x86_64`, 4× Intel Xeon @ 2.20 GHz, 31.3 GiB RAM, pinned `--cpu 3`, 0 competing tasks at start (brief background spikes hit `load1` 6.30 at round 27 of `-Oz@1024`, 6.82 at round 11 of `-Oz@4096`, and 5.69–6.33 during `-O3@256`).
- **Host B (`ryzen-8845hs`, Wasm32 `256/1024/4096` and same-host `--rss-only`)**: `Linux 6.12.118+deb13-amd64 x86_64`, 16× AMD Ryzen 7 PRO 8845HS w/ Radeon 780M Graphics (8C/16T, 16 MiB L3), 21 GiB RAM, pinned `--cpu 15`, `0` competing remote tasks at launch (`load1` rose mid-run on `-4096` to max `34.22`).
- **`arm64` / macOS Apple Silicon**: **NOT MEASURED / UNFROZEN** (`0` A/A rounds executed on `arm64`). Any W1 `arm64` regression check requires an isolated `arm64` A/A baseline first.

### 1.1 Archived Raw Sample TSVs (`AFK-surf/folio-corpus`)

All 14 raw gzip archives are stored in `AFK-surf/folio-corpus` under `sha256/<sha256>` (indexed in `bench-artifacts.tsv`):

| Archive | Bytes | SHA-256 | URI |
|---|---:|---|---|
| `aa-wasm-256.tsv.gz` | 414,599 | `e79cb9fed641bd03cceb1dddd890e64d514f0ee7cfae136edd85b380414cf048` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/e79cb9fed641bd03cceb1dddd890e64d514f0ee7cfae136edd85b380414cf048` |
| `aa-wasm-1024.tsv.gz` | 292,291 | `6475d6ce52d4395c1c393242a2d9398ca6cfcb6f6e90c62d2bc0d9afad33e827` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/6475d6ce52d4395c1c393242a2d9398ca6cfcb6f6e90c62d2bc0d9afad33e827` |
| `aa-wasm-4096.tsv.gz` | 278,532 | `1f3b0538288b7e3e1590ef96dece4a51e29149d215c07676517778c4f57ae343` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/1f3b0538288b7e3e1590ef96dece4a51e29149d215c07676517778c4f57ae343` |
| `aa-nat-oz-256.tsv.gz` | 487,935 | `b6b28e0b4d32e96daa69e4d2fb2c2ddd86f2fa91efec95e8b565a08030b03791` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/b6b28e0b4d32e96daa69e4d2fb2c2ddd86f2fa91efec95e8b565a08030b03791` |
| `aa-nat-oz-1024.tsv.gz` | 377,965 | `72f4700c3f913b5dece60952e20e5ff044e52b60debbf7988a5160fc0e0eb8b8` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/72f4700c3f913b5dece60952e20e5ff044e52b60debbf7988a5160fc0e0eb8b8` |
| `aa-nat-oz-4096.tsv.gz` | 208,964 | `cfb6ab309e43f19d5148a5b1f9ac1ecb71f9fb40885e8aca98e35c7af97e6f6d` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cfb6ab309e43f19d5148a5b1f9ac1ecb71f9fb40885e8aca98e35c7af97e6f6d` |
| `aa-nat-o3-256.tsv.gz` | 485,323 | `89fc794ede09138f946f92908cc38f81d224d4e0f613998fed79915e5236ba67` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/89fc794ede09138f946f92908cc38f81d224d4e0f613998fed79915e5236ba67` |
| `aa-nat-o3-1024.tsv.gz` | 198,350 | `adfaba5d1158ea83f97dd35948c53d2a0d19bfd10850558f9ab1f1354609f6aa` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/adfaba5d1158ea83f97dd35948c53d2a0d19bfd10850558f9ab1f1354609f6aa` |
| `aa-nat-o3-4096.tsv.gz` | 207,379 | `d9d3e3ddbe643aa286d8517c867c7ec9a9c4dfa3f00a42444453511716a655ea` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d9d3e3ddbe643aa286d8517c867c7ec9a9c4dfa3f00a42444453511716a655ea` |
| `cmp-nat-oz-vs-o3-1024.tsv.gz` | 107,099 | `492ea40ad8f56ad094a22e7ad1c6d4b500d8b5b131f6c9bf631bced432caffcf` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/492ea40ad8f56ad094a22e7ad1c6d4b500d8b5b131f6c9bf631bced432caffcf` |
| `rss-xeon-wasm.tsv.gz` | 5,984 | `05555fe9debfadfa5c4506c4e3f7ec3e2482cab1837ee5e8498ea196ee0bba9d` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/05555fe9debfadfa5c4506c4e3f7ec3e2482cab1837ee5e8498ea196ee0bba9d` |
| `rss-xeon-nat-oz-o3.tsv.gz` | 5,323 | `cf1fece313dc8336b2a64216680798ca2db0d899fad355d7c337fa898ca23cee` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/cf1fece313dc8336b2a64216680798ca2db0d899fad355d7c337fa898ca23cee` |
| `rss-ryzen-wasm.tsv.gz` | 5,930 | `007b5214cb11a91ac88a58e499056c00e3c28aac9183574be1038e2565e8d6bc` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/007b5214cb11a91ac88a58e499056c00e3c28aac9183574be1038e2565e8d6bc` |
| `rss-ryzen-nat-oz-o3.tsv.gz` | 5,315 | `d06ccf7b97eb3a59b13ebca7b3f434daadca2a37eead47fbc5749abab72a47b3` | `https://raw.githubusercontent.com/AFK-surf/folio-corpus/main/sha256/d06ccf7b97eb3a59b13ebca7b3f434daadca2a37eead47fbc5749abab72a47b3` |

Verification command (after downloading via `gh api` or HTTPS Bearer token into `/tmp/<hash>.gz`):

```sh
sha256sum /tmp/<hash>.gz
gzip -dc /tmp/<hash>.gz > /tmp/sample.tsv
python3 packages/folio/bench/aa_stats.py /tmp/sample.tsv
```

## 2. Aggregate `ALL` A/A Summary & Frozen `ε` Guidance

| Target | px | Protocol | Host | Load1 (min/med/max) | Metric | total p50 ms | CV % | ratio A/B | eps % | pair sd % |
|---|---:|---|---|---|---:|---:|---:|---:|---:|---:|
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `render_cold` | 3218.357 | 6.73 | 0.9901 | **2.13** | 3.37 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `render_steady` | 2262.435 | 8.16 | 1.0109 | **2.36** | 3.63 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `open` | 163.053 | 6.27 | 1.0109 | **2.69** | 4.58 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `copy_in` | 35.725 | 7.99 | 1.0102 | **2.73** | 4.89 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `copy` | 6.598 | 69.61 | 0.9822 | **27.60** | 76.47 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `compile` | 535.189 | 5.46 | 0.9994 | **0.72** | 1.94 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `instantiate` | 48.280 | 12.45 | 1.0001 | **1.76** | 5.06 |
| Wasm32 (`ci-pdf-worker.wasm`) | 256 | 25 (warmup 5, repeat 3) | ryzen-8845hs (`--cpu 15`) | 3.69 / 6.10 / 9.68 | `cpu` | 10030.696 | 7.28 | 1.0048 | **1.08** | 1.73 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `render_cold` | 6853.834 | 13.59 | 0.9974 | **1.48** | 3.35 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `render_steady` | 3575.641 | 17.72 | 1.0042 | **2.73** | 6.19 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `open` | 157.916 | 13.29 | 0.9794 | **4.10** | 5.73 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `copy_in` | 34.772 | 12.18 | 1.0053 | **1.52** | 2.68 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `copy` | 149.748 | 20.00 | 0.9397 | **14.90** | 27.05 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `compile` | 510.097 | 10.32 | 0.9898 | **1.93** | 2.53 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `instantiate` | 36.572 | 22.71 | 0.9995 | **1.59** | 4.23 |
| Wasm32 (`ci-pdf-worker.wasm`) | 1024 | 22 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.64 / 7.18 / 17.69 | `cpu` | 14485.480 | 14.21 | 0.9972 | **1.00** | 1.98 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `render_cold` | 14755.944 | 19.89 | 1.0023 | **2.01** | 4.56 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `render_steady` | 6191.195 | 21.98 | 1.0150 | **4.50** | 7.53 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `open` | 212.463 | 18.69 | 0.9888 | **3.33** | 5.84 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `copy_in` | 44.904 | 14.42 | 1.0028 | **3.42** | 7.97 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `copy` | 2667.960 | 17.75 | 1.0122 | **3.25** | 5.14 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `compile` | 630.488 | 12.43 | 1.0003 | **0.97** | 2.40 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `instantiate` | 52.990 | 16.22 | 0.9911 | **2.98** | 5.52 |
| Wasm32 (`ci-pdf-worker.wasm`) | 4096 | 20 (warmup 3, repeat 2) | ryzen-8845hs (`--cpu 15`) | 3.63 / 10.08 / 34.22 | `cpu` | 29229.208 | 13.70 | 1.0061 | **1.27** | 1.69 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `render_cold` | 1109.637 | 1.26 | 0.9907 | **1.48** | 1.77 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `render_steady` | 3867.528 | 1.60 | 1.0025 | **0.69** | 1.40 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `open` | 15.753 | 8.22 | 1.0425 | **7.12** | 8.75 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `copy_in` | 24.462 | 3.44 | 1.0123 | **2.53** | 4.13 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `copy` | 13.987 | 2.48 | 0.9985 | **1.01** | 2.78 |
| Native `-Oz` (`folio-rust-oracle`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 0.93 / 1.24 / 1.86 | `cpu` | 5464.986 | 1.33 | 0.9999 | **0.34** | 1.08 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `render_cold` | 6226.411 | 20.63 | 1.0001 | **4.05** | 12.78 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `render_steady` | 11978.776 | 16.11 | 1.0147 | **3.46** | 6.26 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `open` | 15.904 | 14.53 | 1.0314 | **6.26** | 9.62 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `copy_in` | 24.364 | 21.28 | 1.0200 | **4.21** | 6.90 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `copy` | 273.654 | 11.72 | 0.9995 | **0.47** | 1.37 |
| Native `-Oz` (`folio-rust-oracle`) | 1024 | 30 (warmup 5, repeat 3) | xeon-2.20ghz (`--cpu 3`) | 1.05 / 1.68 / 6.30 | `cpu` | 20386.075 | 15.85 | 1.0124 | **3.10** | 5.85 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `render_cold` | 13495.805 | 3.72 | 0.9809 | **4.49** | 6.91 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `render_steady` | 12949.197 | 14.82 | 0.9944 | **5.11** | 12.12 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `open` | 15.714 | 11.25 | 0.9950 | **2.75** | 5.90 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `copy_in` | 24.620 | 16.67 | 0.9968 | **5.12** | 12.78 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `copy` | 3560.857 | 3.16 | 0.9916 | **2.38** | 4.05 |
| Native `-Oz` (`folio-rust-oracle`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.21 / 1.68 / 6.82 | `cpu` | 44732.259 | 1.81 | 0.9949 | **1.11** | 1.58 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `render_cold` | 917.309 | 37.27 | 1.0342 | **8.95** | 16.79 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `render_steady` | 2948.917 | 34.78 | 1.0011 | **1.88** | 5.65 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `open` | 11.971 | 51.84 | 1.0595 | **13.47** | 22.10 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `copy_in` | 15.606 | 37.86 | 0.9873 | **4.62** | 11.12 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `copy` | 15.197 | 45.98 | 1.0043 | **6.05** | 17.57 |
| Native `-O3` (`folio-rust-oracle-o3`) | 256 | 30 (warmup 5, repeat 5) | xeon-2.20ghz (`--cpu 3`) | 2.63 / 3.95 / 6.33 | `cpu` | 3661.256 | 7.05 | 0.9959 | **0.98** | 1.86 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `render_cold` | 4135.985 | 8.17 | 0.9881 | **3.38** | 5.79 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `render_steady` | 3819.511 | 6.91 | 0.9794 | **4.28** | 5.91 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `open` | 10.071 | 10.03 | 0.9902 | **4.32** | 8.86 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `copy_in` | 14.124 | 7.49 | 0.9891 | **4.00** | 7.74 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `copy` | 201.778 | 7.50 | 1.0060 | **1.59** | 2.54 |
| Native `-O3` (`folio-rust-oracle-o3`) | 1024 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.51 / 2.12 / 3.54 | `cpu` | 10170.545 | 6.46 | 0.9871 | **2.79** | 3.96 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `render_cold` | 8635.677 | 17.33 | 0.9935 | **2.08** | 3.74 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `render_steady` | 8186.703 | 22.33 | 1.0119 | **2.48** | 3.27 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `open` | 10.213 | 18.84 | 0.9972 | **3.93** | 9.65 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `copy_in` | 14.077 | 14.48 | 0.9780 | **4.94** | 7.35 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `copy` | 3604.115 | 14.27 | 0.9998 | **0.90** | 2.30 |
| Native `-O3` (`folio-rust-oracle-o3`) | 4096 | 20 (warmup 3, repeat 2) | xeon-2.20ghz (`--cpu 3`) | 1.24 / 1.89 / 5.40 | `cpu` | 35371.797 | 15.53 | 0.9979 | **0.69** | 1.24 |

### Strict `≤ 3%` Qualifying vs Unfrozen Cell Matrix

DarkSky's W1 baseline policy sets a strict **`ε ≤ 3%`** repeatability ceiling with **zero threshold relaxation**. Every cell below is audited directly against `ε ≤ 3%` from the 9 archived A/A TSVs (`aa_stats.py`):

#### A. Qualifying (`FROZEN`, `ε ≤ 3%`) vs Unfrozen (`> 3%`) `ALL`-Corpus Cells

| Target / Host | px | `Process CPU` (`ALL`) | `Render cold` (`ALL`) | `Render steady` (`ALL`) | `Wasm compile` (`ALL`) | `Wasm instantiate` (`ALL`) | `Open` / `Copy in` / `Copy` (`ALL`) |
|---|---:|---|---|---|---|---|---|
| Wasm32 (`ryzen-8845hs`) | 256 | **FROZEN (`1.08%`)** | **FROZEN (`2.13%`)** | **FROZEN (`2.36%`)** | **FROZEN (`0.72%`)** | **FROZEN (`1.76%`)** | `Open` `2.69%`, `Copy in` `2.73%` (**FROZEN**); `Copy` `27.60%` (**UNFROZEN**) |
| Wasm32 (`ryzen-8845hs`) | 1024 | **FROZEN (`1.00%`)** | **FROZEN (`1.48%`)** | **FROZEN (`2.73%`)** | **FROZEN (`1.93%`)** | **FROZEN (`1.59%`)** | `Copy in` `1.52%` (**FROZEN**); `Open` `4.10%`, `Copy` `14.90%` (**UNFROZEN**) |
| Wasm32 (`ryzen-8845hs`) | 4096 | **FROZEN (`1.27%`)** | **FROZEN (`2.01%`)** | **UNFROZEN (`4.50%`)** | **FROZEN (`0.97%`)** | **FROZEN (`2.98%`)** | `Open` `3.33%`, `Copy in` `3.42%`, `Copy` `3.25%` (**UNFROZEN**) |
| Native `-Oz` (`xeon-2.20ghz`) | 256 | **FROZEN (`0.34%`)** | **FROZEN (`1.48%`)** | **FROZEN (`0.69%`)** | — | — | `Copy in` `2.53%`, `Copy` `1.01%` (**FROZEN**); `Open` `7.12%` (**UNFROZEN**) |
| Native `-Oz` (`xeon-2.20ghz`) | 1024 | **UNFROZEN (`3.10%`)** (`load1=6.30` spike) | **UNFROZEN (`4.05%`)** | **UNFROZEN (`3.46%`)** | — | — | `Copy` `0.47%` (**FROZEN**); `Open` `6.26%`, `Copy in` `4.21%` (**UNFROZEN**) |
| Native `-Oz` (`xeon-2.20ghz`) | 4096 | **FROZEN (`1.11%`)** | **UNFROZEN (`4.49%`)** | **UNFROZEN (`5.11%`)** | — | — | `Open` `2.75%`, `Copy` `2.38%` (**FROZEN**); `Copy in` `5.12%` (**UNFROZEN**) |
| Native `-O3` (`xeon-2.20ghz`) | 256 | **FROZEN (`0.98%`)** | **UNFROZEN (`8.95%`)** | **FROZEN (`1.88%`)** | — | — | `Open` `13.47%`, `Copy in` `4.62%`, `Copy` `6.05%` (**UNFROZEN**) |
| Native `-O3` (`xeon-2.20ghz`) | 1024 | **FROZEN (`2.79%`)** | **UNFROZEN (`3.38%`)** | **UNFROZEN (`4.28%`)** | — | — | `Copy` `1.59%` (**FROZEN**); `Open` `4.32%`, `Copy in` `4.00%` (**UNFROZEN**) |
| Native `-O3` (`xeon-2.20ghz`) | 4096 | **FROZEN (`0.69%`)** | **FROZEN (`2.08%`)** | **FROZEN (`2.48%`)** | — | — | `Copy` `0.90%` (**FROZEN**); `Open` `3.93%`, `Copy in` `4.94%` (**UNFROZEN**) |
| `arm64` / macOS | all | **UNFROZEN (`NOT MEASURED`)** | **UNFROZEN** | **UNFROZEN** | — | — | **UNFROZEN** |

> Caveat: `Process CPU ALL` is an aggregate whole-corpus floor; sub-millisecond phases (`open`/`copy_in`/`copy` at small sizes) and individual buckets below often exceed `3%`. Any cell marked **UNFROZEN** above or below **must not** be used as a `3%` W1 regression gate until re-run cleanly (`rounds >= 30`, isolated `load1 < 2`) with observed `ε ≤ 3%`.

#### B. Per-Bucket `ε > 3%` Exceedance Audit (16 Buckets per Cell)

| Suite | `Process CPU` buckets `> 3%` | `Render cold` buckets `> 3%` | `Render steady` buckets `> 3%` |
|---|---|---|---|
| Wasm32 `256` (`n=25`) | **6 / 16** (`text-type3` 4.32%, `cjk` 8.15%, `image-dct` 9.63%, `transp` 14.76%, `long-doc` 3.71%, `page-geom` 3.12%) | **13 / 16** (`3.15%–10.36%`) | **15 / 16** (`3.87%–37.92%`) |
| Wasm32 `1024` (`n=22`) | **6 / 16** (`text-tt` 5.79%, `image-dct` 4.21%, `grad` 3.34%, `long-doc` 4.71%, `enc` 3.47%, `page-geom` 3.10%) | **13 / 16** (`3.61%–7.94%`) | **16 / 16** (`3.98%–28.08%`) |
| Wasm32 `4096` (`n=20`) | **8 / 16** (`text-t1` 3.60%, `text-tt` 5.39%, `text-cff` 4.35%, `text-t3` 3.07%, `img-ccitt` 4.68%, `grad` 5.36%, `long-doc` 5.11%, `enc` 3.08%) | **12 / 16** (`3.29%–8.80%`) | **15 / 16** (`3.95%–18.15%`) |
| Native `-Oz 256` (`n=30`) | **0 / 16 (ALL 16/16 FROZEN `≤ 3%`, max `2.57%`)** | **9 / 16** (`3.20%–4.50%`) | **2 / 16** (`text-type3` 3.22%, `page-geom` 3.47%) |
| Native `-Oz 1024` (`n=30`) | **1 / 16** (`gradient-pattern` `5.09%`, `load1=6.30` spike) | **7 / 16** (`3.08%–6.06%`) | **5 / 16** (`3.16%–7.84%`) |
| Native `-Oz 4096` (`n=20`) | **2 / 16** (`gradient-pattern` 3.62%, `page-geom` 5.23%) | **6 / 16** (`3.25%–11.08%`) | **10 / 16** (`3.41%–12.65%`) |
| Native `-O3 256` (`n=30`) | **1 / 16** (`text-truetype` 4.59%) | **16 / 16** (`3.01%–32.62%`) | **14 / 16** (`3.14%–20.11%`) |
| Native `-O3 1024` (`n=20`) | **4 / 16** (`text-tt` 4.12%, `jbig2` 3.26%, `grad` 4.39%, `page-geom` 3.82%) | **14 / 16** (`3.01%–7.91%`) | **13 / 16** (`3.38%–8.88%`) |
| Native `-O3 4096` (`n=20`) | **6 / 16** (`text-tt` 8.65%, `img-dct` 3.20%, `transp` 7.44%, `long-doc` 4.88%, `broken` 3.47%, `page-geom` 3.08%) | **12 / 16** (`3.06%–12.81%`) | **13 / 16** (`3.14%–9.92%`) |

Policy rule: do **not** relax the `3%` threshold for any unfrozen cell above. Sub-millisecond phases (`open`, `copy_in`, tiny `2–16 ms` buckets) and high-variance `render_cold`/`render_steady` cells marked `UNFROZEN` require clean re-measurement with higher `--rounds` / `--repeat` on an isolated host (`load1 < 2`) before they can act as `3%` gates.

## 3. Native `-Oz` vs `-O3` Paired Comparison (`xeon-2.20ghz`, 1024 px, `n=10`, `repeat=2`)

load average (1 min) at round starts: min 3.99, median 4.70, max 7.89 over 12 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 272.930 | 451.121 | 28.45 | 1.5004 | 1.4467 | 1.5560 | 55.60 | 6.28 | 67.99 |
| text-type1 | 1024 | 10 | 169.557 | 280.694 | 30.78 | 1.3145 | 1.2292 | 1.4057 | 40.57 | 11.57 | 56.28 |
| text-truetype | 1024 | 10 | 36.973 | 45.296 | 22.28 | 1.5715 | 1.3831 | 1.7856 | 78.56 | 22.03 | 106.11 |
| text-cff | 1024 | 10 | 50.877 | 69.919 | 26.14 | 1.5490 | 1.4613 | 1.6420 | 64.20 | 10.06 | 77.44 |
| text-type3 | 1024 | 10 | 74.088 | 121.924 | 36.65 | 1.7657 | 1.5708 | 1.9848 | 98.48 | 20.18 | 126.99 |
| cjk-vertical-rtl | 1024 | 10 | 55.665 | 79.255 | 27.23 | 1.4621 | 1.2317 | 1.7356 | 73.56 | 29.59 | 159.70 |
| image-dct | 1024 | 10 | 201.279 | 368.148 | 42.87 | 1.5265 | 1.4041 | 1.6596 | 65.96 | 14.42 | 122.48 |
| image-jpx | 1024 | 10 | 157.047 | 198.184 | 17.50 | 1.5701 | 1.4967 | 1.6472 | 64.72 | 8.27 | 76.83 |
| image-ccitt | 1024 | 10 | 72.938 | 91.281 | 18.61 | 1.9166 | 1.8430 | 1.9933 | 99.33 | 6.76 | 108.89 |
| image-jbig2 | 1024 | 10 | 603.969 | 804.425 | 22.49 | 1.6227 | 1.5244 | 1.7273 | 72.73 | 10.78 | 97.08 |
| transparency-softmask-icc | 1024 | 10 | 202.007 | 300.349 | 23.34 | 2.5451 | 2.3739 | 2.7286 | 172.86 | 12.01 | 237.35 |
| gradient-pattern | 1024 | 10 | 5469.514 | 7342.310 | 19.30 | 1.3163 | 1.1042 | 1.5692 | 56.92 | 30.31 | 78.19 |
| long-document | 1024 | 10 | 658.630 | 1052.805 | 31.51 | 2.2063 | 2.0265 | 2.4021 | 140.21 | 14.67 | 175.48 |
| encrypted | 1024 | 10 | 26.970 | 41.861 | 24.93 | 1.4828 | 1.4068 | 1.5629 | 56.29 | 9.07 | 81.77 |
| broken-repair | 1024 | 10 | 33.684 | 40.246 | 12.92 | 1.2724 | 1.2133 | 1.3345 | 33.45 | 8.21 | 38.79 |
| page-geometry | 1024 | 10 | 25.699 | 39.392 | 27.12 | 1.5551 | 1.4394 | 1.6801 | 68.01 | 13.34 | 102.30 |
| ALL | 1024 | 10 | 8229.400 | 10978.997 | 20.12 | 1.4203 | 1.2483 | 1.6161 | 61.61 | 22.28 | 75.46 |
| ALL | all | 10 | 8229.400 | 10978.997 | 20.12 | 1.4203 | 1.2483 | 1.6161 | 61.61 | 22.28 | 75.46 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 213.772 | 359.355 | 28.83 | 1.8099 | 1.7471 | 1.8750 | 87.50 | 6.10 | 100.76 |
| text-type1 | 1024 | 10 | 131.065 | 237.626 | 37.97 | 1.6648 | 1.5388 | 1.8011 | 80.11 | 13.58 | 104.92 |
| text-truetype | 1024 | 10 | 32.621 | 38.697 | 20.28 | 1.7604 | 1.6931 | 1.8304 | 83.04 | 6.73 | 102.26 |
| text-cff | 1024 | 10 | 48.030 | 83.254 | 38.23 | 1.7441 | 1.5465 | 1.9670 | 96.70 | 20.75 | 199.67 |
| text-type3 | 1024 | 10 | 69.917 | 96.825 | 27.84 | 1.8245 | 1.5790 | 2.1083 | 110.83 | 24.94 | 198.49 |
| cjk-vertical-rtl | 1024 | 10 | 46.682 | 72.243 | 33.15 | 1.9238 | 1.6717 | 2.2138 | 121.38 | 24.22 | 198.63 |
| image-dct | 1024 | 10 | 140.669 | 226.381 | 36.29 | 1.6559 | 1.4806 | 1.8519 | 85.19 | 19.30 | 86.64 |
| image-jpx | 1024 | 10 | 147.050 | 178.720 | 17.81 | 1.6612 | 1.5763 | 1.7506 | 75.06 | 9.05 | 91.70 |
| image-ccitt | 1024 | 10 | 55.836 | 81.026 | 23.45 | 2.6090 | 2.3853 | 2.8537 | 185.37 | 15.47 | 271.57 |
| image-jbig2 | 1024 | 10 | 574.000 | 703.551 | 19.53 | 1.6136 | 1.5095 | 1.7249 | 72.49 | 11.51 | 91.83 |
| transparency-softmask-icc | 1024 | 10 | 188.687 | 299.775 | 31.42 | 3.1773 | 2.8638 | 3.5251 | 252.51 | 17.92 | 422.91 |
| gradient-pattern | 1024 | 10 | 5360.549 | 10671.558 | 44.70 | 1.4834 | 1.3620 | 1.6156 | 61.56 | 14.73 | 84.63 |
| long-document | 1024 | 10 | 588.635 | 879.845 | 29.96 | 2.5156 | 2.2826 | 2.7725 | 177.25 | 16.77 | 248.41 |
| encrypted | 1024 | 10 | 19.891 | 23.371 | 11.48 | 1.6598 | 1.4371 | 1.9172 | 91.72 | 24.86 | 111.07 |
| broken-repair | 1024 | 10 | 26.603 | 29.860 | 12.69 | 1.5297 | 1.4372 | 1.6281 | 62.81 | 10.76 | 76.82 |
| page-geometry | 1024 | 10 | 23.244 | 33.377 | 24.18 | 1.6346 | 1.4969 | 1.7849 | 78.49 | 15.18 | 115.15 |
| ALL | 1024 | 10 | 7571.327 | 13740.150 | 37.93 | 1.5880 | 1.4895 | 1.6929 | 69.29 | 11.04 | 84.11 |
| ALL | all | 10 | 7571.327 | 13740.150 | 37.93 | 1.5880 | 1.4895 | 1.6929 | 69.29 | 11.04 | 84.11 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 2.114 | 5.818 | 74.30 | 1.6814 | 1.5559 | 1.8171 | 81.71 | 13.39 | 119.38 |
| text-type1 | 1024 | 10 | 0.500 | 0.675 | 19.91 | 1.4714 | 1.3234 | 1.6359 | 63.59 | 18.29 | 85.58 |
| text-truetype | 1024 | 10 | 0.259 | 0.342 | 23.15 | 1.5518 | 1.2792 | 1.8826 | 88.26 | 33.33 | 141.89 |
| text-cff | 1024 | 10 | 0.296 | 0.393 | 18.36 | 1.6998 | 1.5437 | 1.8717 | 87.17 | 16.62 | 124.78 |
| text-type3 | 1024 | 10 | 0.258 | 1.518 | 142.54 | 2.0350 | 1.3075 | 3.1673 | 216.73 | 76.32 | 1525.25 |
| cjk-vertical-rtl | 1024 | 10 | 0.404 | 0.604 | 25.73 | 1.5760 | 1.3769 | 1.8040 | 80.40 | 23.31 | 163.29 |
| image-dct | 1024 | 10 | 0.578 | 0.675 | 14.53 | 1.1779 | 0.8114 | 1.7098 | 70.98 | 64.29 | 87.59 |
| image-jpx | 1024 | 10 | 0.445 | 0.761 | 34.17 | 1.6433 | 1.3991 | 1.9300 | 93.00 | 27.75 | 225.94 |
| image-ccitt | 1024 | 10 | 0.245 | 1.396 | 150.13 | 1.8223 | 1.3441 | 2.4705 | 147.05 | 52.51 | 685.27 |
| image-jbig2 | 1024 | 10 | 1.121 | 1.413 | 20.33 | 1.1800 | 0.6683 | 2.0833 | 108.33 | 98.07 | 117.07 |
| transparency-softmask-icc | 1024 | 10 | 0.503 | 0.601 | 16.38 | 1.6853 | 1.5629 | 1.8173 | 81.73 | 13.01 | 106.69 |
| gradient-pattern | 1024 | 10 | 0.842 | 0.974 | 16.30 | 1.4133 | 1.2531 | 1.5940 | 59.40 | 20.76 | 96.93 |
| long-document | 1024 | 10 | 12.235 | 18.733 | 30.37 | 1.6710 | 1.5205 | 1.8363 | 83.63 | 16.28 | 120.17 |
| encrypted | 1024 | 10 | 0.671 | 0.805 | 11.93 | 1.3156 | 1.2452 | 1.3899 | 38.99 | 9.48 | 55.75 |
| broken-repair | 1024 | 10 | 0.554 | 0.875 | 28.40 | 1.6123 | 1.4124 | 1.8405 | 84.05 | 22.84 | 175.53 |
| page-geometry | 1024 | 10 | 0.222 | 0.356 | 29.59 | 1.7074 | 1.4639 | 1.9913 | 99.13 | 26.54 | 224.93 |
| ALL | 1024 | 10 | 20.870 | 34.231 | 29.74 | 1.4885 | 1.2831 | 1.7267 | 72.67 | 25.61 | 82.50 |
| ALL | all | 10 | 20.870 | 34.231 | 29.74 | 1.4885 | 1.2831 | 1.7267 | 72.67 | 25.61 | 82.50 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 0.727 | 0.802 | 15.47 | 1.6710 | 1.1970 | 2.3326 | 133.26 | 57.55 | 145.56 |
| text-type1 | 1024 | 10 | 1.722 | 2.240 | 20.35 | 1.8462 | 1.7220 | 1.9795 | 97.95 | 12.02 | 121.56 |
| text-truetype | 1024 | 10 | 1.052 | 1.165 | 16.86 | 1.8995 | 1.6692 | 2.1615 | 116.15 | 22.30 | 158.28 |
| text-cff | 1024 | 10 | 0.139 | 0.159 | 15.91 | 1.8673 | 1.6820 | 2.0730 | 107.30 | 18.03 | 134.99 |
| text-type3 | 1024 | 10 | 0.107 | 0.146 | 24.77 | 2.3081 | 1.9912 | 2.6755 | 167.55 | 25.48 | 347.70 |
| cjk-vertical-rtl | 1024 | 10 | 0.707 | 1.027 | 31.95 | 2.2021 | 1.9251 | 2.5189 | 151.89 | 23.19 | 272.57 |
| image-dct | 1024 | 10 | 7.028 | 12.934 | 39.11 | 2.0929 | 1.7668 | 2.4791 | 147.91 | 29.21 | 331.98 |
| image-jpx | 1024 | 10 | 2.249 | 4.868 | 47.41 | 2.2294 | 1.8067 | 2.7510 | 175.10 | 36.27 | 456.31 |
| image-ccitt | 1024 | 10 | 0.100 | 0.112 | 15.33 | 2.0537 | 1.6500 | 2.5562 | 155.62 | 37.76 | 232.97 |
| image-jbig2 | 1024 | 10 | 3.486 | 4.563 | 21.52 | 2.0612 | 1.8053 | 2.3533 | 135.33 | 22.87 | 199.61 |
| transparency-softmask-icc | 1024 | 10 | 0.121 | 0.142 | 15.18 | 2.2631 | 2.0301 | 2.5229 | 152.29 | 18.75 | 171.50 |
| gradient-pattern | 1024 | 10 | 1.288 | 1.406 | 18.05 | 1.9282 | 1.7451 | 2.1306 | 113.06 | 17.22 | 162.17 |
| long-document | 1024 | 10 | 14.509 | 22.531 | 26.35 | 1.8456 | 1.7198 | 1.9807 | 98.07 | 12.18 | 127.74 |
| encrypted | 1024 | 10 | 0.143 | 0.177 | 17.71 | 1.9937 | 1.7547 | 2.2652 | 126.52 | 22.03 | 145.13 |
| broken-repair | 1024 | 10 | 0.045 | 0.054 | 16.68 | 2.4174 | 2.1999 | 2.6564 | 165.64 | 16.26 | 198.47 |
| page-geometry | 1024 | 10 | 0.025 | 0.027 | 13.48 | 3.0446 | 2.7637 | 3.3541 | 235.41 | 16.70 | 281.58 |
| ALL | 1024 | 10 | 34.748 | 46.504 | 20.67 | 1.9519 | 1.8704 | 2.0370 | 103.70 | 7.36 | 127.29 |
| ALL | all | 10 | 34.748 | 46.504 | 20.67 | 1.9519 | 1.8704 | 2.0370 | 103.70 | 7.36 | 127.29 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 68.686 | 117.727 | 28.11 | 1.0425 | 0.9476 | 1.1469 | 14.69 | 16.46 | 57.58 |
| text-type1 | 1024 | 10 | 17.276 | 26.823 | 26.83 | 1.2268 | 1.1617 | 1.2954 | 29.54 | 9.40 | 40.99 |
| text-truetype | 1024 | 10 | 3.761 | 5.121 | 19.61 | 1.0230 | 0.9292 | 1.1264 | 12.64 | 16.61 | 37.32 |
| text-cff | 1024 | 10 | 15.687 | 23.547 | 24.01 | 1.0577 | 0.9864 | 1.1342 | 13.42 | 12.05 | 32.32 |
| text-type3 | 1024 | 10 | 5.673 | 12.298 | 47.72 | 1.0347 | 0.9993 | 1.0713 | 7.13 | 5.99 | 13.21 |
| cjk-vertical-rtl | 1024 | 10 | 14.928 | 23.313 | 27.12 | 1.3643 | 1.1912 | 1.5626 | 56.26 | 23.41 | 112.79 |
| image-dct | 1024 | 10 | 18.067 | 32.410 | 32.56 | 1.0038 | 0.9530 | 1.0574 | 5.74 | 8.97 | 24.20 |
| image-jpx | 1024 | 10 | 7.774 | 9.137 | 11.81 | 0.9110 | 0.8857 | 0.9370 | 11.43 | 4.86 | 15.46 |
| image-ccitt | 1024 | 10 | 5.043 | 5.715 | 8.91 | 0.9301 | 0.8225 | 1.0518 | 17.75 | 21.21 | 35.39 |
| image-jbig2 | 1024 | 10 | 14.111 | 20.185 | 20.89 | 1.0692 | 1.0313 | 1.1085 | 10.85 | 6.22 | 14.06 |
| transparency-softmask-icc | 1024 | 10 | 20.372 | 25.877 | 16.14 | 1.0397 | 0.9857 | 1.0966 | 9.66 | 9.20 | 33.21 |
| gradient-pattern | 1024 | 10 | 8.443 | 10.050 | 11.88 | 0.9650 | 0.8857 | 1.0514 | 11.43 | 14.79 | 35.50 |
| long-document | 1024 | 10 | 8.617 | 17.702 | 44.14 | 1.1264 | 1.0117 | 1.2541 | 25.41 | 18.53 | 82.79 |
| encrypted | 1024 | 10 | 8.186 | 10.205 | 13.56 | 0.9703 | 0.8723 | 1.0794 | 12.77 | 18.38 | 32.13 |
| broken-repair | 1024 | 10 | 14.444 | 18.429 | 13.86 | 1.0368 | 0.9803 | 1.0966 | 9.66 | 9.67 | 21.24 |
| page-geometry | 1024 | 10 | 8.558 | 12.824 | 23.25 | 0.8533 | 0.7776 | 0.9364 | 22.24 | 16.04 | 34.19 |
| ALL | 1024 | 10 | 250.033 | 347.033 | 19.97 | 1.0496 | 1.0230 | 1.0769 | 7.69 | 4.43 | 14.02 |
| ALL | all | 10 | 250.033 | 347.033 | 19.97 | 1.0496 | 1.0230 | 1.0769 | 7.69 | 4.43 | 14.02 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 10 | 1144.313 | 1364.358 | 13.25 | 1.2227 | 1.2126 | 1.2330 | 23.30 | 1.44 | 24.61 |
| text-type1 | 1024 | 10 | 460.028 | 579.464 | 19.34 | 1.2880 | 1.2620 | 1.3146 | 31.46 | 3.52 | 37.68 |
| text-truetype | 1024 | 10 | 115.067 | 125.203 | 17.24 | 1.3419 | 1.3045 | 1.3805 | 38.05 | 4.89 | 45.32 |
| text-cff | 1024 | 10 | 231.552 | 256.213 | 15.88 | 1.2335 | 1.2058 | 1.2620 | 26.20 | 3.93 | 32.47 |
| text-type3 | 1024 | 10 | 205.239 | 229.837 | 17.06 | 1.4883 | 1.4546 | 1.5228 | 52.28 | 3.95 | 57.21 |
| cjk-vertical-rtl | 1024 | 10 | 230.649 | 249.151 | 15.86 | 1.2409 | 1.2142 | 1.2682 | 26.82 | 3.75 | 33.16 |
| image-dct | 1024 | 10 | 514.583 | 570.298 | 15.62 | 1.3091 | 1.2965 | 1.3217 | 32.17 | 1.66 | 33.58 |
| image-jpx | 1024 | 10 | 399.237 | 449.145 | 13.08 | 1.4148 | 1.3728 | 1.4580 | 45.80 | 5.19 | 57.31 |
| image-ccitt | 1024 | 10 | 200.265 | 210.006 | 9.74 | 1.5006 | 1.4566 | 1.5459 | 54.59 | 5.13 | 63.77 |
| image-jbig2 | 1024 | 10 | 1423.251 | 1526.272 | 14.21 | 1.4715 | 1.4276 | 1.5168 | 51.68 | 5.23 | 53.59 |
| transparency-softmask-icc | 1024 | 10 | 589.415 | 627.217 | 10.85 | 1.7258 | 1.6768 | 1.7763 | 77.63 | 4.97 | 92.09 |
| gradient-pattern | 1024 | 10 | 10538.895 | 12232.756 | 11.17 | 1.4579 | 1.3809 | 1.5392 | 53.92 | 9.36 | 70.37 |
| long-document | 1024 | 10 | 1467.708 | 1563.096 | 13.74 | 1.8174 | 1.7481 | 1.8895 | 88.95 | 6.71 | 98.35 |
| encrypted | 1024 | 10 | 136.531 | 147.213 | 11.48 | 1.1627 | 1.1148 | 1.2127 | 21.27 | 7.26 | 37.38 |
| broken-repair | 1024 | 10 | 176.773 | 200.961 | 12.89 | 1.1388 | 1.0878 | 1.1923 | 19.23 | 7.91 | 35.55 |
| page-geometry | 1024 | 10 | 138.748 | 152.477 | 14.78 | 1.1323 | 1.1161 | 1.1487 | 14.87 | 2.48 | 16.94 |
| ALL | 1024 | 10 | 18188.855 | 20067.193 | 10.45 | 1.4426 | 1.3981 | 1.4885 | 48.85 | 5.40 | 57.13 |
| ALL | all | 10 | 18188.855 | 20067.193 | 10.45 | 1.4426 | 1.3981 | 1.4885 | 48.85 | 5.40 | 57.13 |

## 4. Peak RSS Baselines (`--rss-only`, 256 / 1024 / 4096 px)

### Host B (`ryzen-8845hs`, Ryzen 7 PRO 8845HS): Wasm32 & Native (`-Oz` Side A vs `-O3` Side B)

#### Wasm32 (`ci-pdf-worker.wasm`, Node `v24.22.1`)

### Peak RSS, MiB (process maximum of one run)

| bucket | side | 256 | 1024 | 4096 |
|---|---|---:|---:|---:|
| vector | A | 93.8 | 96.0 | 256.4 |
| vector | B | 94.5 | 96.5 | 253.8 |
| text-type1 | A | 114.6 | 115.7 | 279.2 |
| text-type1 | B | 115.3 | 121.1 | 277.8 |
| text-truetype | A | 117.0 | 122.5 | 230.8 |
| text-truetype | B | 107.3 | 121.7 | 231.3 |
| text-cff | A | 91.3 | 102.9 | 317.6 |
| text-cff | B | 93.3 | 110.9 | 316.1 |
| text-type3 | A | 107.8 | 109.4 | 229.5 |
| text-type3 | B | 103.3 | 106.8 | 229.4 |
| cjk-vertical-rtl | A | 94.8 | 100.0 | 248.9 |
| cjk-vertical-rtl | B | 94.8 | 103.8 | 255.0 |
| image-dct | A | 111.2 | 122.2 | 235.6 |
| image-dct | B | 111.3 | 128.7 | 235.2 |
| image-jpx | A | 113.2 | 118.0 | 290.1 |
| image-jpx | B | 118.0 | 116.2 | 284.0 |
| image-ccitt | A | 106.3 | 110.3 | 240.1 |
| image-ccitt | B | 99.3 | 105.0 | 233.1 |
| image-jbig2 | A | 122.5 | 132.7 | 370.9 |
| image-jbig2 | B | 127.3 | 128.8 | 369.5 |
| transparency-softmask-icc | A | 89.0 | 94.7 | 220.7 |
| transparency-softmask-icc | B | 89.0 | 96.1 | 221.3 |
| gradient-pattern | A | 118.7 | 488.1 | 489.3 |
| gradient-pattern | B | 118.5 | 488.4 | 488.9 |
| long-document | A | 152.3 | 145.8 | 339.9 |
| long-document | B | 142.0 | 147.8 | 356.9 |
| encrypted | A | 78.5 | 89.8 | 116.2 |
| encrypted | B | 77.0 | 89.0 | 105.2 |
| broken-repair | A | 84.1 | 93.6 | 147.7 |
| broken-repair | B | 87.1 | 94.7 | 140.2 |
| page-geometry | A | 84.7 | 90.2 | 128.2 |
| page-geometry | B | 85.3 | 90.5 | 128.3 |

#### Native (`folio-rust-oracle` `-Oz` Side A vs `folio-rust-oracle-o3` `-O3` Side B)

### Peak RSS, MiB (process maximum of one run)

| bucket | side | 256 | 1024 | 4096 |
|---|---|---:|---:|---:|
| vector | A | 13.6 | 14.3 | 114.7 |
| vector | B | 13.6 | 14.2 | 115.0 |
| text-type1 | A | 13.6 | 16.1 | 111.5 |
| text-type1 | B | 13.6 | 16.4 | 111.6 |
| text-truetype | A | 13.6 | 13.6 | 100.1 |
| text-truetype | B | 13.6 | 13.6 | 100.3 |
| text-cff | A | 13.6 | 15.6 | 107.9 |
| text-cff | B | 13.6 | 16.2 | 108.0 |
| text-type3 | A | 13.6 | 13.6 | 104.6 |
| text-type3 | B | 13.6 | 13.6 | 104.9 |
| cjk-vertical-rtl | A | 13.6 | 13.6 | 98.4 |
| cjk-vertical-rtl | B | 13.6 | 13.6 | 98.7 |
| image-dct | A | 13.6 | 19.2 | 106.3 |
| image-dct | B | 13.6 | 19.4 | 106.2 |
| image-jpx | A | 13.6 | 15.5 | 135.8 |
| image-jpx | B | 13.6 | 15.4 | 135.9 |
| image-ccitt | A | 13.6 | 13.6 | 96.8 |
| image-ccitt | B | 13.6 | 13.6 | 96.4 |
| image-jbig2 | A | 15.4 | 15.2 | 137.5 |
| image-jbig2 | B | 15.4 | 15.1 | 137.5 |
| transparency-softmask-icc | A | 13.6 | 17.7 | 97.7 |
| transparency-softmask-icc | B | 13.6 | 18.0 | 98.1 |
| gradient-pattern | A | 33.5 | 404.7 | 404.8 |
| gradient-pattern | B | 33.7 | 404.6 | 404.9 |
| long-document | A | 23.3 | 39.8 | 117.3 |
| long-document | B | 23.6 | 40.0 | 117.2 |
| encrypted | A | 13.6 | 13.6 | 27.3 |
| encrypted | B | 13.6 | 13.6 | 27.7 |
| broken-repair | A | 13.6 | 13.9 | 49.3 |
| broken-repair | B | 13.6 | 14.2 | 49.2 |
| page-geometry | A | 13.6 | 13.6 | 34.8 |
| page-geometry | B | 13.6 | 13.6 | 34.9 |

### Host A (`xeon-2.20ghz`, GCP Xeon): Wasm32 & Native (`-Oz` Side A vs `-O3` Side B)

#### Wasm32 (`ci-pdf-worker.wasm`, Node `v24.22.1`)

### Peak RSS, MiB (process maximum of one run)

| bucket | side | 256 | 1024 | 4096 |
|---|---|---:|---:|---:|
| vector | A | 89.4 | 96.9 | 252.1 |
| vector | B | 89.0 | 94.9 | 251.6 |
| text-type1 | A | 102.3 | 113.8 | 272.9 |
| text-type1 | B | 111.4 | 117.1 | 270.9 |
| text-truetype | A | 110.4 | 115.2 | 232.3 |
| text-truetype | B | 110.5 | 117.7 | 236.6 |
| text-cff | A | 101.0 | 106.5 | 314.1 |
| text-cff | B | 100.7 | 104.2 | 317.5 |
| text-type3 | A | 101.1 | 103.7 | 229.6 |
| text-type3 | B | 101.0 | 103.1 | 230.7 |
| cjk-vertical-rtl | A | 93.3 | 101.0 | 248.0 |
| cjk-vertical-rtl | B | 93.2 | 101.5 | 246.3 |
| image-dct | A | 109.8 | 126.1 | 227.8 |
| image-dct | B | 103.7 | 127.1 | 237.1 |
| image-jpx | A | 112.8 | 115.1 | 272.5 |
| image-jpx | B | 111.9 | 115.2 | 273.7 |
| image-ccitt | A | 100.1 | 107.1 | 242.7 |
| image-ccitt | B | 102.0 | 105.5 | 232.8 |
| image-jbig2 | A | 125.2 | 124.7 | 360.0 |
| image-jbig2 | B | 120.8 | 126.8 | 365.5 |
| transparency-softmask-icc | A | 82.3 | 92.8 | 222.9 |
| transparency-softmask-icc | B | 81.4 | 92.6 | 223.0 |
| gradient-pattern | A | 101.9 | 485.2 | 485.2 |
| gradient-pattern | B | 102.9 | 489.3 | 488.7 |
| long-document | A | 137.0 | 140.8 | 342.3 |
| long-document | B | 136.7 | 144.3 | 343.0 |
| encrypted | A | 72.8 | 88.2 | 115.1 |
| encrypted | B | 72.7 | 88.0 | 115.4 |
| broken-repair | A | 81.8 | 90.0 | 138.4 |
| broken-repair | B | 82.0 | 90.3 | 137.6 |
| page-geometry | A | 75.3 | 87.2 | 126.7 |
| page-geometry | B | 75.4 | 87.7 | 125.0 |

#### Native (`folio-rust-oracle` `-Oz` Side A vs `folio-rust-oracle-o3` `-O3` Side B)

### Peak RSS, MiB (process maximum of one run)

| bucket | side | 256 | 1024 | 4096 |
|---|---|---:|---:|---:|
| vector | A | 13.2 | 13.9 | 115.3 |
| vector | B | 13.2 | 14.1 | 115.3 |
| text-type1 | A | 13.2 | 15.9 | 111.4 |
| text-type1 | B | 13.2 | 16.1 | 111.8 |
| text-truetype | A | 13.2 | 13.2 | 99.9 |
| text-truetype | B | 13.2 | 13.6 | 100.2 |
| text-cff | A | 13.2 | 15.9 | 107.6 |
| text-cff | B | 13.2 | 15.9 | 108.0 |
| text-type3 | A | 13.2 | 13.2 | 104.6 |
| text-type3 | B | 13.2 | 13.2 | 104.7 |
| cjk-vertical-rtl | A | 13.2 | 13.2 | 98.2 |
| cjk-vertical-rtl | B | 13.2 | 13.2 | 98.6 |
| image-dct | A | 13.2 | 19.5 | 106.0 |
| image-dct | B | 13.2 | 19.2 | 106.2 |
| image-jpx | A | 13.2 | 15.5 | 135.8 |
| image-jpx | B | 13.2 | 15.3 | 135.7 |
| image-ccitt | A | 13.2 | 13.2 | 96.5 |
| image-ccitt | B | 13.2 | 13.2 | 96.7 |
| image-jbig2 | A | 15.6 | 15.1 | 138.0 |
| image-jbig2 | B | 15.4 | 14.7 | 137.8 |
| transparency-softmask-icc | A | 13.2 | 17.9 | 97.6 |
| transparency-softmask-icc | B | 13.2 | 17.8 | 98.0 |
| gradient-pattern | A | 33.6 | 404.6 | 404.7 |
| gradient-pattern | B | 33.6 | 404.8 | 404.8 |
| long-document | A | 23.2 | 39.7 | 117.1 |
| long-document | B | 23.5 | 39.8 | 117.2 |
| encrypted | A | 13.2 | 13.2 | 27.2 |
| encrypted | B | 13.2 | 13.2 | 27.6 |
| broken-repair | A | 13.2 | 14.0 | 49.4 |
| broken-repair | B | 13.2 | 14.2 | 49.4 |
| page-geometry | A | 13.2 | 13.2 | 34.8 |
| page-geometry | B | 13.2 | 13.2 | 34.8 |

---

## 5. Full Per-Bucket `aa_stats.py` Outputs — Wasm32 (`ryzen-8845hs`, `--cpu 15`)

### Wasm32 `256 px` (`warmup=5, rounds=25, repeat=3`)

load average (1 min) at round starts: min 3.69, median 6.10, max 9.68 over 30 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 480.820 | 600.422 | 10.65 | 0.9791 | 0.9604 | 0.9981 | 3.96 | 5.63 | 14.72 |
| text-type1 | 256 | 25 | 309.818 | 435.070 | 14.41 | 1.0222 | 0.9950 | 1.0502 | 5.02 | 7.90 | 27.08 |
| text-truetype | 256 | 25 | 112.578 | 137.592 | 10.72 | 0.9627 | 0.9081 | 1.0205 | 9.19 | 17.04 | 48.29 |
| text-cff | 256 | 25 | 76.218 | 93.580 | 15.74 | 0.9995 | 0.9503 | 1.0512 | 5.12 | 14.74 | 37.08 |
| text-type3 | 256 | 25 | 78.329 | 99.479 | 15.55 | 0.9578 | 0.9024 | 1.0165 | 9.76 | 17.41 | 39.13 |
| cjk-vertical-rtl | 256 | 25 | 129.022 | 167.242 | 16.59 | 0.9984 | 0.9589 | 1.0395 | 4.11 | 11.80 | 24.97 |
| image-dct | 256 | 25 | 219.129 | 267.916 | 9.32 | 1.0136 | 0.9940 | 1.0335 | 3.35 | 5.70 | 26.61 |
| image-jpx | 256 | 25 | 176.552 | 244.155 | 15.23 | 0.9932 | 0.9706 | 1.0162 | 2.94 | 6.72 | 14.64 |
| image-ccitt | 256 | 25 | 79.972 | 87.700 | 6.01 | 0.9997 | 0.9780 | 1.0220 | 2.20 | 6.42 | 14.12 |
| image-jbig2 | 256 | 25 | 475.952 | 611.659 | 12.14 | 1.0168 | 0.9876 | 1.0469 | 4.69 | 8.52 | 41.14 |
| transparency-softmask-icc | 256 | 25 | 117.803 | 139.677 | 9.73 | 1.0144 | 0.9958 | 1.0334 | 3.34 | 5.42 | 11.49 |
| gradient-pattern | 256 | 25 | 325.311 | 370.791 | 8.67 | 0.9962 | 0.9789 | 1.0138 | 2.11 | 5.11 | 14.14 |
| long-document | 256 | 25 | 467.243 | 519.620 | 5.62 | 0.9537 | 0.8964 | 1.0147 | 10.36 | 18.11 | 51.38 |
| encrypted | 256 | 25 | 38.586 | 44.693 | 9.34 | 0.9853 | 0.9657 | 1.0054 | 3.43 | 5.88 | 11.80 |
| broken-repair | 256 | 25 | 55.345 | 63.228 | 13.22 | 0.9885 | 0.9685 | 1.0089 | 3.15 | 5.97 | 13.36 |
| page-geometry | 256 | 25 | 44.608 | 52.029 | 9.89 | 1.0092 | 0.9824 | 1.0366 | 3.66 | 7.85 | 16.81 |
| ALL | 256 | 25 | 3218.357 | 3633.046 | 6.73 | 0.9901 | 0.9787 | 1.0016 | 2.13 | 3.37 | 10.72 |
| ALL | all | 25 | 3218.357 | 3633.046 | 6.73 | 0.9901 | 0.9787 | 1.0016 | 2.13 | 3.37 | 10.72 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 188.364 | 226.111 | 12.90 | 1.0028 | 0.9576 | 1.0502 | 5.02 | 13.48 | 52.17 |
| text-type1 | 256 | 25 | 223.346 | 282.967 | 11.98 | 0.9578 | 0.9292 | 0.9873 | 7.08 | 8.87 | 19.08 |
| text-truetype | 256 | 25 | 100.625 | 166.629 | 25.14 | 1.0146 | 0.9716 | 1.0595 | 5.95 | 12.65 | 30.43 |
| text-cff | 256 | 25 | 70.499 | 98.937 | 20.38 | 1.0616 | 0.9696 | 1.1623 | 16.23 | 26.48 | 142.78 |
| text-type3 | 256 | 25 | 48.530 | 65.086 | 17.40 | 0.9918 | 0.9216 | 1.0674 | 7.84 | 21.47 | 49.24 |
| cjk-vertical-rtl | 256 | 25 | 87.759 | 103.514 | 20.18 | 1.0469 | 0.9506 | 1.1530 | 15.30 | 28.21 | 80.68 |
| image-dct | 256 | 25 | 178.171 | 196.688 | 10.35 | 1.0379 | 1.0031 | 1.0739 | 7.39 | 9.96 | 31.79 |
| image-jpx | 256 | 25 | 177.129 | 219.961 | 11.00 | 1.0234 | 1.0013 | 1.0461 | 4.61 | 6.39 | 14.58 |
| image-ccitt | 256 | 25 | 53.008 | 68.011 | 13.06 | 1.0246 | 0.9578 | 1.0961 | 9.61 | 19.71 | 59.17 |
| image-jbig2 | 256 | 25 | 361.153 | 547.414 | 26.41 | 1.0549 | 1.0046 | 1.1077 | 10.77 | 14.27 | 84.60 |
| transparency-softmask-icc | 256 | 25 | 58.266 | 81.883 | 29.68 | 0.9212 | 0.8210 | 1.0337 | 17.90 | 33.66 | 67.32 |
| gradient-pattern | 256 | 25 | 394.677 | 463.019 | 8.00 | 0.9912 | 0.9718 | 1.0109 | 2.82 | 5.76 | 15.72 |
| long-document | 256 | 25 | 251.172 | 273.485 | 5.37 | 0.9823 | 0.9613 | 1.0037 | 3.87 | 6.32 | 21.14 |
| encrypted | 256 | 25 | 14.887 | 19.527 | 14.28 | 1.0076 | 0.9367 | 1.0839 | 8.39 | 21.33 | 49.75 |
| broken-repair | 256 | 25 | 27.397 | 31.994 | 18.10 | 1.0246 | 0.9527 | 1.1020 | 10.20 | 21.28 | 48.11 |
| page-geometry | 256 | 25 | 8.917 | 12.983 | 57.63 | 1.0379 | 0.7810 | 1.3792 | 37.92 | 83.08 | 413.57 |
| ALL | 256 | 25 | 2262.435 | 2593.525 | 8.16 | 1.0109 | 0.9985 | 1.0236 | 2.36 | 3.63 | 17.53 |
| ALL | all | 25 | 2262.435 | 2593.525 | 8.16 | 1.0109 | 0.9985 | 1.0236 | 2.36 | 3.63 | 17.53 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 30.097 | 38.446 | 11.74 | 1.0058 | 0.9927 | 1.0190 | 1.90 | 3.82 | 12.64 |
| text-type1 | 256 | 25 | 5.258 | 7.175 | 22.90 | 1.0407 | 1.0007 | 1.0822 | 8.22 | 11.44 | 57.02 |
| text-truetype | 256 | 25 | 1.954 | 2.496 | 17.44 | 0.9591 | 0.8724 | 1.0543 | 12.76 | 27.68 | 70.82 |
| text-cff | 256 | 25 | 3.533 | 4.770 | 13.90 | 0.9991 | 0.9713 | 1.0277 | 2.87 | 8.24 | 22.37 |
| text-type3 | 256 | 25 | 3.121 | 3.960 | 10.73 | 0.9994 | 0.9679 | 1.0320 | 3.21 | 9.37 | 19.29 |
| cjk-vertical-rtl | 256 | 25 | 5.209 | 6.925 | 15.61 | 1.0339 | 1.0081 | 1.0604 | 6.04 | 7.39 | 27.85 |
| image-dct | 256 | 25 | 4.928 | 6.767 | 14.44 | 0.9837 | 0.9644 | 1.0034 | 3.56 | 5.79 | 14.26 |
| image-jpx | 256 | 25 | 3.829 | 6.325 | 27.98 | 1.0340 | 0.9469 | 1.1293 | 12.93 | 25.74 | 90.00 |
| image-ccitt | 256 | 25 | 3.229 | 3.500 | 4.84 | 0.9897 | 0.9604 | 1.0198 | 3.96 | 8.77 | 19.13 |
| image-jbig2 | 256 | 25 | 14.809 | 17.560 | 11.78 | 1.0083 | 0.9811 | 1.0364 | 3.64 | 8.01 | 29.94 |
| transparency-softmask-icc | 256 | 25 | 6.429 | 8.820 | 20.46 | 1.0309 | 0.9856 | 1.0782 | 7.82 | 13.13 | 77.88 |
| gradient-pattern | 256 | 25 | 5.435 | 6.263 | 9.23 | 1.0031 | 0.9665 | 1.0412 | 4.12 | 10.88 | 37.98 |
| long-document | 256 | 25 | 40.610 | 46.746 | 12.03 | 1.0067 | 0.9476 | 1.0694 | 6.94 | 17.67 | 37.20 |
| encrypted | 256 | 25 | 15.355 | 20.206 | 12.04 | 1.0252 | 1.0033 | 1.0476 | 4.76 | 6.31 | 30.31 |
| broken-repair | 256 | 25 | 13.937 | 16.466 | 11.40 | 1.0162 | 0.9912 | 1.0418 | 4.18 | 7.29 | 16.70 |
| page-geometry | 256 | 25 | 3.058 | 3.671 | 8.93 | 0.9830 | 0.9459 | 1.0216 | 5.41 | 11.25 | 26.85 |
| ALL | 256 | 25 | 163.053 | 179.207 | 6.27 | 1.0109 | 0.9952 | 1.0269 | 2.69 | 4.58 | 13.32 |
| ALL | all | 25 | 163.053 | 179.207 | 6.27 | 1.0109 | 0.9952 | 1.0269 | 2.69 | 4.58 | 13.32 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 4.063 | 5.051 | 9.22 | 0.9995 | 0.9844 | 1.0148 | 1.56 | 4.45 | 13.39 |
| text-type1 | 256 | 25 | 2.331 | 3.421 | 19.49 | 1.0566 | 0.9914 | 1.1261 | 12.61 | 18.62 | 50.63 |
| text-truetype | 256 | 25 | 1.418 | 1.722 | 21.56 | 0.9380 | 0.8390 | 1.0487 | 16.10 | 32.60 | 82.85 |
| text-cff | 256 | 25 | 0.502 | 0.636 | 12.89 | 1.0200 | 0.9953 | 1.0453 | 4.53 | 7.16 | 17.10 |
| text-type3 | 256 | 25 | 0.459 | 0.566 | 11.16 | 0.9663 | 0.8988 | 1.0389 | 10.12 | 21.17 | 60.61 |
| cjk-vertical-rtl | 256 | 25 | 0.951 | 1.352 | 14.42 | 1.0070 | 0.9674 | 1.0483 | 4.83 | 11.72 | 21.62 |
| image-dct | 256 | 25 | 5.361 | 6.600 | 32.96 | 1.0572 | 0.9917 | 1.1271 | 12.71 | 18.70 | 109.34 |
| image-jpx | 256 | 25 | 3.003 | 3.300 | 13.72 | 1.0988 | 1.0192 | 1.1845 | 18.45 | 21.96 | 81.53 |
| image-ccitt | 256 | 25 | 0.449 | 0.538 | 9.06 | 1.0027 | 0.9644 | 1.0426 | 4.26 | 11.40 | 27.75 |
| image-jbig2 | 256 | 25 | 3.045 | 3.475 | 8.43 | 0.9694 | 0.9333 | 1.0069 | 6.67 | 11.10 | 29.73 |
| transparency-softmask-icc | 256 | 25 | 0.863 | 1.146 | 12.57 | 0.9803 | 0.9565 | 1.0047 | 4.35 | 7.19 | 14.44 |
| gradient-pattern | 256 | 25 | 1.897 | 2.220 | 17.30 | 0.9651 | 0.8713 | 1.0689 | 12.87 | 29.86 | 73.64 |
| long-document | 256 | 25 | 9.326 | 10.314 | 5.23 | 0.9958 | 0.9777 | 1.0143 | 2.23 | 5.37 | 18.27 |
| encrypted | 256 | 25 | 0.704 | 0.934 | 20.98 | 1.0073 | 0.9558 | 1.0616 | 6.16 | 15.33 | 36.14 |
| broken-repair | 256 | 25 | 0.642 | 0.767 | 10.09 | 1.0223 | 0.9958 | 1.0494 | 4.94 | 7.67 | 16.12 |
| page-geometry | 256 | 25 | 0.421 | 0.506 | 9.86 | 0.9703 | 0.9049 | 1.0404 | 9.51 | 20.39 | 56.62 |
| ALL | 256 | 25 | 35.725 | 39.221 | 7.99 | 1.0102 | 0.9934 | 1.0273 | 2.73 | 4.89 | 15.96 |
| ALL | all | 25 | 35.725 | 39.221 | 7.99 | 1.0102 | 0.9934 | 1.0273 | 2.73 | 4.89 | 15.96 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 1.447 | 9.700 | 131.86 | 0.8955 | 0.6367 | 1.2593 | 36.33 | 99.65 | 941.71 |
| text-type1 | 256 | 25 | 0.394 | 10.046 | 233.67 | 1.5294 | 1.0818 | 2.1623 | 116.23 | 101.19 | 3131.66 |
| text-truetype | 256 | 25 | 0.084 | 0.162 | 31.91 | 1.0267 | 0.9290 | 1.1346 | 13.46 | 29.22 | 53.00 |
| text-cff | 256 | 25 | 0.266 | 0.574 | 342.45 | 0.7989 | 0.5399 | 1.1821 | 46.01 | 114.51 | 238.00 |
| text-type3 | 256 | 25 | 0.114 | 0.148 | 22.27 | 0.9921 | 0.9206 | 1.0691 | 7.94 | 21.85 | 59.47 |
| cjk-vertical-rtl | 256 | 25 | 0.241 | 0.369 | 26.25 | 0.8767 | 0.6307 | 1.2187 | 36.93 | 96.25 | 99.06 |
| image-dct | 256 | 25 | 0.278 | 0.404 | 54.97 | 0.8963 | 0.6901 | 1.1639 | 30.99 | 76.37 | 160.23 |
| image-jpx | 256 | 25 | 0.194 | 0.323 | 321.55 | 1.1662 | 0.8758 | 1.5529 | 55.29 | 83.70 | 5133.22 |
| image-ccitt | 256 | 25 | 0.130 | 0.187 | 22.74 | 1.0159 | 0.9322 | 1.1072 | 10.72 | 25.14 | 64.83 |
| image-jbig2 | 256 | 25 | 0.602 | 0.840 | 41.87 | 1.0656 | 0.9857 | 1.1520 | 15.20 | 22.79 | 180.47 |
| transparency-softmask-icc | 256 | 25 | 0.346 | 0.877 | 203.54 | 1.1675 | 0.9209 | 1.4803 | 48.03 | 69.36 | 2002.42 |
| gradient-pattern | 256 | 25 | 0.270 | 0.523 | 263.72 | 0.9639 | 0.7093 | 1.3097 | 30.97 | 89.61 | 3603.78 |
| long-document | 256 | 25 | 1.019 | 1.242 | 26.33 | 0.9863 | 0.8272 | 1.1760 | 17.60 | 51.41 | 161.71 |
| encrypted | 256 | 25 | 0.142 | 0.229 | 29.35 | 0.9887 | 0.8948 | 1.0924 | 10.52 | 29.15 | 114.39 |
| broken-repair | 256 | 25 | 0.207 | 0.275 | 31.74 | 1.0651 | 1.0055 | 1.1282 | 12.82 | 16.82 | 58.10 |
| page-geometry | 256 | 25 | 0.142 | 0.230 | 23.74 | 0.9942 | 0.9107 | 1.0854 | 8.93 | 25.65 | 56.53 |
| ALL | 256 | 25 | 6.598 | 22.959 | 69.61 | 0.9822 | 0.7560 | 1.2760 | 27.60 | 76.47 | 250.13 |
| ALL | all | 25 | 6.598 | 22.959 | 69.61 | 0.9822 | 0.7560 | 1.2760 | 27.60 | 76.47 | 250.13 |

### Wasm compile (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 170.375 | 201.436 | 8.62 | 1.0028 | 0.9937 | 1.0120 | 1.20 | 2.67 | 10.16 |
| text-type1 | 256 | 25 | 27.886 | 35.390 | 9.76 | 1.0152 | 0.9970 | 1.0338 | 3.38 | 5.30 | 16.89 |
| text-truetype | 256 | 25 | 9.438 | 11.098 | 10.42 | 0.9584 | 0.8829 | 1.0404 | 11.71 | 23.99 | 67.24 |
| text-cff | 256 | 25 | 18.868 | 23.186 | 10.04 | 0.9941 | 0.9558 | 1.0340 | 4.42 | 11.49 | 40.52 |
| text-type3 | 256 | 25 | 18.613 | 21.586 | 7.91 | 0.9798 | 0.9459 | 1.0149 | 5.41 | 10.28 | 37.69 |
| cjk-vertical-rtl | 256 | 25 | 28.218 | 34.774 | 10.01 | 1.0083 | 0.9867 | 1.0305 | 3.05 | 6.35 | 20.93 |
| image-dct | 256 | 25 | 27.995 | 32.922 | 7.01 | 0.9958 | 0.9834 | 1.0082 | 1.66 | 3.64 | 9.18 |
| image-jpx | 256 | 25 | 18.591 | 21.102 | 7.49 | 0.9996 | 0.9805 | 1.0190 | 1.95 | 5.64 | 12.12 |
| image-ccitt | 256 | 25 | 18.720 | 21.260 | 6.20 | 1.0056 | 0.9832 | 1.0284 | 2.84 | 6.58 | 25.36 |
| image-jbig2 | 256 | 25 | 28.379 | 34.138 | 13.74 | 1.0108 | 0.9845 | 1.0378 | 3.78 | 7.71 | 37.02 |
| transparency-softmask-icc | 256 | 25 | 37.575 | 46.294 | 12.64 | 1.0102 | 0.9823 | 1.0388 | 3.88 | 8.18 | 34.76 |
| gradient-pattern | 256 | 25 | 27.980 | 30.859 | 5.65 | 0.9853 | 0.9699 | 1.0010 | 3.01 | 4.61 | 10.65 |
| long-document | 256 | 25 | 18.549 | 20.293 | 4.51 | 0.9919 | 0.9683 | 1.0159 | 3.17 | 7.01 | 16.36 |
| encrypted | 256 | 25 | 28.272 | 30.738 | 8.17 | 1.0008 | 0.9908 | 1.0108 | 1.08 | 2.92 | 8.67 |
| broken-repair | 256 | 25 | 28.182 | 31.354 | 11.17 | 1.0107 | 0.9994 | 1.0221 | 2.21 | 3.28 | 8.43 |
| page-geometry | 256 | 25 | 18.821 | 22.231 | 10.58 | 0.9957 | 0.9728 | 1.0192 | 2.72 | 6.82 | 19.32 |
| ALL | 256 | 25 | 535.189 | 585.314 | 5.46 | 0.9994 | 0.9928 | 1.0061 | 0.72 | 1.94 | 5.92 |
| ALL | all | 25 | 535.189 | 585.314 | 5.46 | 0.9994 | 0.9928 | 1.0061 | 0.72 | 1.94 | 5.92 |

### Wasm instantiate (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 15.252 | 18.665 | 16.01 | 0.9874 | 0.9623 | 1.0132 | 3.77 | 7.54 | 27.73 |
| text-type1 | 256 | 25 | 2.520 | 3.097 | 18.95 | 1.0322 | 0.9866 | 1.0800 | 8.00 | 13.22 | 28.35 |
| text-truetype | 256 | 25 | 0.843 | 1.050 | 22.27 | 1.0361 | 0.9733 | 1.1029 | 10.29 | 18.27 | 59.76 |
| text-cff | 256 | 25 | 1.658 | 2.194 | 83.03 | 1.0886 | 0.9605 | 1.2338 | 23.38 | 36.59 | 483.14 |
| text-type3 | 256 | 25 | 1.592 | 1.987 | 21.50 | 0.9592 | 0.9056 | 1.0160 | 9.44 | 16.81 | 46.15 |
| cjk-vertical-rtl | 256 | 25 | 2.449 | 3.109 | 18.71 | 1.0158 | 0.9752 | 1.0581 | 5.81 | 11.92 | 28.61 |
| image-dct | 256 | 25 | 2.486 | 3.103 | 13.36 | 1.0099 | 0.9727 | 1.0484 | 4.84 | 10.95 | 25.34 |
| image-jpx | 256 | 25 | 1.651 | 2.211 | 19.61 | 1.0069 | 0.9589 | 1.0572 | 5.72 | 14.26 | 36.29 |
| image-ccitt | 256 | 25 | 1.626 | 1.748 | 14.06 | 0.9995 | 0.9394 | 1.0635 | 6.35 | 18.13 | 61.57 |
| image-jbig2 | 256 | 25 | 2.461 | 2.957 | 16.64 | 0.9742 | 0.9474 | 1.0017 | 5.26 | 8.14 | 22.97 |
| transparency-softmask-icc | 256 | 25 | 3.389 | 4.057 | 17.60 | 0.9749 | 0.9438 | 1.0071 | 5.62 | 9.49 | 22.30 |
| gradient-pattern | 256 | 25 | 2.415 | 2.893 | 14.93 | 0.9968 | 0.9482 | 1.0480 | 5.18 | 14.63 | 44.60 |
| long-document | 256 | 25 | 1.597 | 1.828 | 13.63 | 0.9701 | 0.9265 | 1.0158 | 7.35 | 13.44 | 34.77 |
| encrypted | 256 | 25 | 2.518 | 3.307 | 20.33 | 1.0222 | 0.9939 | 1.0512 | 5.12 | 8.19 | 22.24 |
| broken-repair | 256 | 25 | 2.479 | 3.184 | 22.39 | 0.9957 | 0.9307 | 1.0652 | 6.93 | 19.72 | 67.25 |
| page-geometry | 256 | 25 | 1.668 | 2.340 | 19.15 | 1.0215 | 0.9728 | 1.0727 | 7.27 | 14.27 | 42.51 |
| ALL | 256 | 25 | 48.280 | 51.468 | 12.45 | 1.0001 | 0.9829 | 1.0176 | 1.76 | 5.06 | 17.76 |
| ALL | all | 25 | 48.280 | 51.468 | 12.45 | 1.0001 | 0.9829 | 1.0176 | 1.76 | 5.06 | 17.76 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 25 | 1708.508 | 2237.026 | 11.19 | 0.9985 | 0.9903 | 1.0069 | 0.97 | 2.44 | 6.02 |
| text-type1 | 256 | 25 | 757.660 | 1061.962 | 14.03 | 1.0070 | 0.9958 | 1.0184 | 1.84 | 3.27 | 9.67 |
| text-truetype | 256 | 25 | 337.679 | 474.675 | 15.00 | 0.9928 | 0.9758 | 1.0101 | 2.42 | 5.05 | 16.33 |
| text-cff | 256 | 25 | 356.028 | 497.641 | 15.78 | 0.9930 | 0.9741 | 1.0122 | 2.59 | 5.62 | 12.33 |
| text-type3 | 256 | 25 | 318.813 | 413.435 | 13.71 | 0.9775 | 0.9568 | 0.9986 | 4.32 | 6.25 | 20.87 |
| cjk-vertical-rtl | 256 | 25 | 578.031 | 736.676 | 19.99 | 1.0248 | 0.9711 | 1.0815 | 8.15 | 15.73 | 32.76 |
| image-dct | 256 | 25 | 657.147 | 802.006 | 12.54 | 1.0444 | 0.9950 | 1.0963 | 9.63 | 14.17 | 27.30 |
| image-jpx | 256 | 25 | 588.785 | 784.636 | 11.96 | 1.0005 | 0.9909 | 1.0102 | 1.02 | 2.82 | 5.22 |
| image-ccitt | 256 | 25 | 419.801 | 464.993 | 6.35 | 0.9966 | 0.9796 | 1.0139 | 2.04 | 5.02 | 10.66 |
| image-jbig2 | 256 | 25 | 1043.014 | 1283.742 | 10.31 | 1.0088 | 0.9920 | 1.0258 | 2.58 | 4.90 | 18.10 |
| transparency-softmask-icc | 256 | 25 | 545.358 | 665.823 | 21.48 | 1.0530 | 0.9661 | 1.1476 | 14.76 | 25.16 | 62.82 |
| gradient-pattern | 256 | 25 | 977.338 | 1116.736 | 7.61 | 0.9976 | 0.9859 | 1.0095 | 1.41 | 3.46 | 10.80 |
| long-document | 256 | 25 | 914.511 | 1014.435 | 5.14 | 0.9847 | 0.9629 | 1.0071 | 3.71 | 6.56 | 25.04 |
| encrypted | 256 | 25 | 235.128 | 262.126 | 11.87 | 1.0016 | 0.9894 | 1.0140 | 1.40 | 3.59 | 9.18 |
| broken-repair | 256 | 25 | 270.139 | 314.280 | 13.25 | 1.0085 | 0.9984 | 1.0186 | 1.86 | 2.93 | 6.00 |
| page-geometry | 256 | 25 | 168.013 | 211.755 | 13.43 | 0.9971 | 0.9688 | 1.0263 | 3.12 | 8.42 | 18.50 |
| ALL | 256 | 25 | 10030.696 | 11359.137 | 7.28 | 1.0048 | 0.9989 | 1.0108 | 1.08 | 1.73 | 3.51 |
| ALL | all | 25 | 10030.696 | 11359.137 | 7.28 | 1.0048 | 0.9989 | 1.0108 | 1.08 | 1.73 | 3.51 |

### Wasm linear memory high-water mark, MiB (64 KiB pages x 64 / 1024)

| bucket | side | 256 |
|---|---|---:|
| vector | A | 4.7 |
| vector | B | 4.7 |
| text-type1 | A | 6.3 |
| text-type1 | B | 6.3 |
| text-truetype | A | 4.7 |
| text-truetype | B | 4.7 |
| text-cff | A | 3.6 |
| text-cff | B | 3.6 |
| text-type3 | A | 3.0 |
| text-type3 | B | 3.0 |
| cjk-vertical-rtl | A | 3.4 |
| cjk-vertical-rtl | B | 3.4 |
| image-dct | A | 8.9 |
| image-dct | B | 8.9 |
| image-jpx | A | 5.5 |
| image-jpx | B | 5.5 |
| image-ccitt | A | 9.5 |
| image-ccitt | B | 9.5 |
| image-jbig2 | A | 12.4 |
| image-jbig2 | B | 12.4 |
| transparency-softmask-icc | A | 3.3 |
| transparency-softmask-icc | B | 3.3 |
| gradient-pattern | A | 36.7 |
| gradient-pattern | B | 36.7 |
| long-document | A | 22.0 |
| long-document | B | 22.0 |
| encrypted | A | 3.1 |
| encrypted | B | 3.1 |
| broken-repair | A | 3.5 |
| broken-repair | B | 3.5 |
| page-geometry | A | 2.9 |
| page-geometry | B | 2.9 |

### Wasm32 `1024 px` (`warmup=3, rounds=22, repeat=2`)

load average (1 min) at round starts: min 3.64, median 7.18, max 17.69 over 25 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 760.111 | 997.366 | 13.95 | 0.9993 | 0.9864 | 1.0124 | 1.36 | 3.55 | 9.84 |
| text-type1 | 1024 | 22 | 398.279 | 553.249 | 19.28 | 1.0219 | 0.9999 | 1.0443 | 4.43 | 5.92 | 24.51 |
| text-truetype | 1024 | 22 | 148.551 | 248.072 | 26.43 | 1.0196 | 0.9632 | 1.0794 | 7.94 | 15.53 | 49.19 |
| text-cff | 1024 | 22 | 116.781 | 156.867 | 13.84 | 1.0103 | 0.9790 | 1.0425 | 4.25 | 8.56 | 18.10 |
| text-type3 | 1024 | 22 | 148.248 | 196.372 | 14.40 | 0.9901 | 0.9514 | 1.0305 | 4.86 | 10.88 | 26.34 |
| cjk-vertical-rtl | 1024 | 22 | 186.483 | 265.806 | 17.98 | 0.9812 | 0.9579 | 1.0050 | 4.21 | 6.54 | 15.19 |
| image-dct | 1024 | 22 | 278.724 | 411.488 | 17.73 | 1.0241 | 0.9896 | 1.0598 | 5.98 | 9.33 | 40.03 |
| image-jpx | 1024 | 22 | 328.822 | 465.842 | 18.52 | 1.0174 | 0.9990 | 1.0361 | 3.61 | 4.97 | 15.21 |
| image-ccitt | 1024 | 22 | 143.716 | 179.779 | 12.33 | 1.0225 | 0.9894 | 1.0566 | 5.66 | 8.95 | 25.75 |
| image-jbig2 | 1024 | 22 | 526.740 | 765.894 | 22.07 | 0.9923 | 0.9599 | 1.0259 | 4.01 | 9.07 | 26.56 |
| transparency-softmask-icc | 1024 | 22 | 216.530 | 289.761 | 13.80 | 1.0113 | 0.9979 | 1.0249 | 2.49 | 3.64 | 9.77 |
| gradient-pattern | 1024 | 22 | 2664.789 | 3417.307 | 14.01 | 0.9799 | 0.9518 | 1.0089 | 4.82 | 7.95 | 22.49 |
| long-document | 1024 | 22 | 692.609 | 1069.433 | 18.09 | 1.0232 | 0.9877 | 1.0599 | 5.99 | 9.62 | 49.93 |
| encrypted | 1024 | 22 | 68.998 | 90.557 | 13.69 | 0.9892 | 0.9400 | 1.0410 | 6.00 | 13.91 | 28.13 |
| broken-repair | 1024 | 22 | 92.429 | 116.981 | 12.32 | 0.9899 | 0.9707 | 1.0094 | 2.93 | 5.33 | 13.37 |
| page-geometry | 1024 | 22 | 68.953 | 95.675 | 16.96 | 0.9783 | 0.9348 | 1.0238 | 6.52 | 12.40 | 33.49 |
| ALL | 1024 | 22 | 6853.834 | 9417.779 | 13.59 | 0.9974 | 0.9852 | 1.0097 | 1.48 | 3.35 | 8.04 |
| ALL | all | 22 | 6853.834 | 9417.779 | 13.59 | 0.9974 | 0.9852 | 1.0097 | 1.48 | 3.35 | 8.04 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 193.305 | 248.577 | 14.53 | 0.9816 | 0.9602 | 1.0035 | 3.98 | 6.01 | 17.33 |
| text-type1 | 1024 | 22 | 112.598 | 154.410 | 21.01 | 1.0091 | 0.9669 | 1.0531 | 5.31 | 11.64 | 19.78 |
| text-truetype | 1024 | 22 | 48.867 | 82.413 | 31.66 | 1.0016 | 0.9338 | 1.0745 | 7.45 | 19.13 | 60.20 |
| text-cff | 1024 | 22 | 59.753 | 92.687 | 28.97 | 1.0425 | 0.9289 | 1.1699 | 16.99 | 31.45 | 134.30 |
| text-type3 | 1024 | 22 | 64.925 | 95.809 | 20.74 | 1.0348 | 0.9489 | 1.1285 | 12.85 | 23.63 | 60.76 |
| cjk-vertical-rtl | 1024 | 22 | 65.200 | 79.413 | 14.51 | 1.0027 | 0.9341 | 1.0764 | 7.64 | 19.32 | 40.50 |
| image-dct | 1024 | 22 | 110.524 | 135.921 | 15.12 | 0.9952 | 0.9539 | 1.0383 | 4.61 | 11.55 | 26.74 |
| image-jpx | 1024 | 22 | 141.962 | 178.875 | 18.51 | 0.9735 | 0.9371 | 1.0113 | 6.29 | 10.38 | 26.67 |
| image-ccitt | 1024 | 22 | 46.270 | 65.736 | 22.15 | 0.9665 | 0.9006 | 1.0372 | 9.94 | 19.24 | 43.70 |
| image-jbig2 | 1024 | 22 | 219.889 | 371.486 | 21.22 | 1.0074 | 0.9678 | 1.0487 | 4.87 | 10.95 | 35.05 |
| transparency-softmask-icc | 1024 | 22 | 65.394 | 90.389 | 20.89 | 1.0053 | 0.9546 | 1.0587 | 5.87 | 14.10 | 38.39 |
| gradient-pattern | 1024 | 22 | 2162.051 | 3133.809 | 20.97 | 1.0059 | 0.9690 | 1.0441 | 4.41 | 10.17 | 34.45 |
| long-document | 1024 | 22 | 210.980 | 297.164 | 18.55 | 1.0072 | 0.9685 | 1.0474 | 4.74 | 10.67 | 25.64 |
| encrypted | 1024 | 22 | 18.957 | 26.272 | 20.96 | 0.9725 | 0.8662 | 1.0919 | 13.38 | 31.56 | 98.45 |
| broken-repair | 1024 | 22 | 26.831 | 35.863 | 22.79 | 1.1474 | 1.0278 | 1.2808 | 28.08 | 29.99 | 145.82 |
| page-geometry | 1024 | 22 | 13.875 | 24.328 | 37.64 | 0.8894 | 0.7574 | 1.0443 | 24.26 | 43.78 | 117.60 |
| ALL | 1024 | 22 | 3575.641 | 4866.164 | 17.72 | 1.0042 | 0.9817 | 1.0273 | 2.73 | 6.19 | 16.75 |
| ALL | all | 22 | 3575.641 | 4866.164 | 17.72 | 1.0042 | 0.9817 | 1.0273 | 2.73 | 6.19 | 16.75 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 30.134 | 41.757 | 17.95 | 0.9743 | 0.9504 | 0.9989 | 4.96 | 6.79 | 23.54 |
| text-type1 | 1024 | 22 | 5.074 | 8.031 | 25.21 | 1.0242 | 0.9797 | 1.0708 | 7.08 | 12.11 | 41.85 |
| text-truetype | 1024 | 22 | 1.945 | 2.550 | 15.72 | 0.9244 | 0.8263 | 1.0341 | 17.37 | 30.57 | 69.56 |
| text-cff | 1024 | 22 | 3.548 | 5.195 | 16.26 | 0.9855 | 0.9549 | 1.0172 | 4.51 | 8.61 | 22.76 |
| text-type3 | 1024 | 22 | 3.096 | 4.430 | 17.27 | 0.9603 | 0.9063 | 1.0175 | 9.37 | 15.78 | 49.97 |
| cjk-vertical-rtl | 1024 | 22 | 5.181 | 6.811 | 18.44 | 0.9913 | 0.9642 | 1.0191 | 3.58 | 7.55 | 21.75 |
| image-dct | 1024 | 22 | 5.028 | 8.210 | 19.65 | 0.9523 | 0.9102 | 0.9963 | 8.98 | 12.32 | 31.58 |
| image-jpx | 1024 | 22 | 3.763 | 5.552 | 27.04 | 1.0216 | 0.9463 | 1.1028 | 10.28 | 20.86 | 135.51 |
| image-ccitt | 1024 | 22 | 3.398 | 4.379 | 14.48 | 1.0278 | 0.9932 | 1.0636 | 6.36 | 9.34 | 33.83 |
| image-jbig2 | 1024 | 22 | 14.696 | 23.618 | 31.22 | 0.9859 | 0.9014 | 1.0783 | 9.86 | 24.42 | 60.90 |
| transparency-softmask-icc | 1024 | 22 | 6.485 | 8.425 | 15.26 | 0.9998 | 0.9631 | 1.0378 | 3.78 | 10.17 | 28.93 |
| gradient-pattern | 1024 | 22 | 5.413 | 6.721 | 10.66 | 0.9848 | 0.9438 | 1.0276 | 5.62 | 11.58 | 21.31 |
| long-document | 1024 | 22 | 38.186 | 48.677 | 15.95 | 0.9618 | 0.9142 | 1.0119 | 8.58 | 13.84 | 23.19 |
| encrypted | 1024 | 22 | 14.415 | 19.471 | 17.80 | 0.9850 | 0.9715 | 0.9986 | 2.85 | 3.75 | 12.44 |
| broken-repair | 1024 | 22 | 13.850 | 19.008 | 13.95 | 0.9913 | 0.9639 | 1.0195 | 3.61 | 7.64 | 14.21 |
| page-geometry | 1024 | 22 | 3.225 | 4.260 | 19.10 | 0.9938 | 0.9488 | 1.0409 | 5.12 | 12.62 | 54.89 |
| ALL | 1024 | 22 | 157.916 | 211.620 | 13.29 | 0.9794 | 0.9590 | 1.0002 | 4.10 | 5.73 | 16.49 |
| ALL | all | 22 | 157.916 | 211.620 | 13.29 | 0.9794 | 0.9590 | 1.0002 | 4.10 | 5.73 | 16.49 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 4.172 | 5.076 | 11.68 | 0.9913 | 0.9775 | 1.0053 | 2.25 | 3.82 | 6.60 |
| text-type1 | 1024 | 22 | 2.220 | 3.126 | 30.94 | 1.0583 | 0.9777 | 1.1455 | 14.55 | 21.59 | 85.82 |
| text-truetype | 1024 | 22 | 1.371 | 2.042 | 22.64 | 0.9890 | 0.8843 | 1.1060 | 11.57 | 30.49 | 85.30 |
| text-cff | 1024 | 22 | 0.521 | 0.667 | 16.48 | 1.0107 | 0.9523 | 1.0727 | 7.27 | 16.23 | 49.09 |
| text-type3 | 1024 | 22 | 0.474 | 0.623 | 18.18 | 0.9959 | 0.9447 | 1.0498 | 5.53 | 14.38 | 33.88 |
| cjk-vertical-rtl | 1024 | 22 | 0.955 | 1.177 | 20.84 | 1.0000 | 0.9593 | 1.0424 | 4.24 | 11.32 | 36.31 |
| image-dct | 1024 | 22 | 5.197 | 7.030 | 13.31 | 1.0057 | 0.9586 | 1.0551 | 5.51 | 13.07 | 33.32 |
| image-jpx | 1024 | 22 | 2.803 | 4.125 | 25.57 | 1.0270 | 0.9746 | 1.0823 | 8.23 | 14.28 | 41.85 |
| image-ccitt | 1024 | 22 | 0.456 | 0.570 | 12.35 | 0.9997 | 0.9613 | 1.0397 | 3.97 | 10.69 | 20.36 |
| image-jbig2 | 1024 | 22 | 3.128 | 5.251 | 23.08 | 1.0290 | 0.9389 | 1.1278 | 12.78 | 24.98 | 61.20 |
| transparency-softmask-icc | 1024 | 22 | 0.864 | 1.318 | 17.60 | 0.9940 | 0.9513 | 1.0386 | 4.87 | 11.96 | 28.29 |
| gradient-pattern | 1024 | 22 | 1.870 | 2.445 | 17.46 | 0.9183 | 0.8464 | 0.9962 | 15.36 | 22.21 | 48.91 |
| long-document | 1024 | 22 | 9.347 | 11.912 | 11.65 | 1.0138 | 0.9914 | 1.0366 | 3.66 | 6.08 | 17.10 |
| encrypted | 1024 | 22 | 0.695 | 0.948 | 14.67 | 1.0205 | 0.9787 | 1.0641 | 6.41 | 11.41 | 28.47 |
| broken-repair | 1024 | 22 | 0.621 | 0.777 | 11.76 | 0.9848 | 0.9606 | 1.0096 | 3.94 | 6.79 | 13.86 |
| page-geometry | 1024 | 22 | 0.411 | 0.542 | 14.46 | 0.9743 | 0.9156 | 1.0367 | 8.44 | 16.93 | 60.53 |
| ALL | 1024 | 22 | 34.772 | 47.159 | 12.18 | 1.0053 | 0.9955 | 1.0152 | 1.52 | 2.68 | 5.05 |
| ALL | all | 22 | 34.772 | 47.159 | 12.18 | 1.0053 | 0.9955 | 1.0152 | 1.52 | 2.68 | 5.05 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 31.789 | 52.798 | 30.94 | 0.9815 | 0.8479 | 1.1360 | 15.21 | 39.86 | 95.02 |
| text-type1 | 1024 | 22 | 5.850 | 16.184 | 65.28 | 0.8121 | 0.5864 | 1.1246 | 41.36 | 88.76 | 417.12 |
| text-truetype | 1024 | 22 | 1.243 | 12.821 | 148.01 | 1.3967 | 0.8352 | 2.3356 | 133.56 | 140.15 | 2325.07 |
| text-cff | 1024 | 22 | 15.754 | 33.008 | 70.33 | 0.7287 | 0.4882 | 1.0876 | 51.18 | 109.17 | 726.94 |
| text-type3 | 1024 | 22 | 1.684 | 2.579 | 156.64 | 0.8543 | 0.5526 | 1.3208 | 44.74 | 118.75 | 1948.08 |
| cjk-vertical-rtl | 1024 | 22 | 7.748 | 21.908 | 75.32 | 1.2854 | 0.7681 | 2.1511 | 115.11 | 140.35 | 1003.60 |
| image-dct | 1024 | 22 | 8.303 | 25.442 | 71.34 | 1.4132 | 1.0418 | 1.9171 | 91.71 | 83.13 | 775.34 |
| image-jpx | 1024 | 22 | 3.008 | 14.838 | 93.41 | 0.5795 | 0.3565 | 0.9420 | 64.35 | 132.44 | 666.37 |
| image-ccitt | 1024 | 22 | 1.309 | 16.228 | 126.92 | 1.1387 | 0.6658 | 1.9476 | 94.76 | 146.30 | 1688.98 |
| image-jbig2 | 1024 | 22 | 14.478 | 26.459 | 40.32 | 0.9787 | 0.7934 | 1.2071 | 20.71 | 57.19 | 134.85 |
| transparency-softmask-icc | 1024 | 22 | 6.427 | 11.533 | 45.43 | 0.8706 | 0.6693 | 1.1324 | 33.07 | 71.66 | 221.20 |
| gradient-pattern | 1024 | 22 | 5.207 | 13.051 | 59.67 | 1.4177 | 1.1739 | 1.7121 | 71.21 | 51.44 | 441.56 |
| long-document | 1024 | 22 | 17.050 | 23.945 | 27.73 | 0.8985 | 0.7847 | 1.0290 | 21.53 | 36.95 | 71.80 |
| encrypted | 1024 | 22 | 4.384 | 8.593 | 56.42 | 0.8063 | 0.5845 | 1.1124 | 41.55 | 87.71 | 454.58 |
| broken-repair | 1024 | 22 | 4.142 | 9.650 | 45.49 | 0.8070 | 0.6598 | 0.9870 | 34.02 | 54.89 | 116.80 |
| page-geometry | 1024 | 22 | 1.977 | 10.872 | 81.91 | 0.9491 | 0.6511 | 1.3835 | 38.35 | 102.72 | 529.40 |
| ALL | 1024 | 22 | 149.748 | 195.365 | 20.00 | 0.9397 | 0.8510 | 1.0378 | 14.90 | 27.05 | 71.96 |
| ALL | all | 22 | 149.748 | 195.365 | 20.00 | 0.9397 | 0.8510 | 1.0378 | 14.90 | 27.05 | 71.96 |

### Wasm compile (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 167.709 | 198.682 | 10.90 | 0.9857 | 0.9720 | 0.9996 | 2.80 | 3.81 | 11.09 |
| text-type1 | 1024 | 22 | 26.813 | 36.228 | 18.27 | 1.0026 | 0.9758 | 1.0302 | 3.02 | 7.40 | 20.04 |
| text-truetype | 1024 | 22 | 9.276 | 13.098 | 16.25 | 0.9680 | 0.8966 | 1.0451 | 10.34 | 20.88 | 57.95 |
| text-cff | 1024 | 22 | 18.155 | 23.485 | 14.05 | 0.9947 | 0.9719 | 1.0180 | 2.81 | 6.31 | 19.64 |
| text-type3 | 1024 | 22 | 18.093 | 24.546 | 16.72 | 0.9785 | 0.9331 | 1.0260 | 6.69 | 12.94 | 38.87 |
| cjk-vertical-rtl | 1024 | 22 | 27.160 | 34.912 | 11.77 | 0.9887 | 0.9591 | 1.0192 | 4.09 | 8.29 | 25.01 |
| image-dct | 1024 | 22 | 27.324 | 38.500 | 13.52 | 1.0055 | 0.9749 | 1.0371 | 3.71 | 8.43 | 38.61 |
| image-jpx | 1024 | 22 | 18.825 | 24.576 | 12.01 | 0.9856 | 0.9652 | 1.0063 | 3.48 | 5.68 | 11.09 |
| image-ccitt | 1024 | 22 | 18.015 | 23.333 | 13.82 | 1.0107 | 0.9845 | 1.0377 | 3.77 | 7.17 | 21.02 |
| image-jbig2 | 1024 | 22 | 28.281 | 44.740 | 19.45 | 0.9994 | 0.9767 | 1.0226 | 2.33 | 6.26 | 15.17 |
| transparency-softmask-icc | 1024 | 22 | 36.555 | 48.886 | 12.25 | 1.0041 | 0.9840 | 1.0247 | 2.47 | 5.53 | 15.52 |
| gradient-pattern | 1024 | 22 | 27.407 | 32.271 | 7.87 | 0.9852 | 0.9595 | 1.0116 | 4.05 | 7.21 | 14.65 |
| long-document | 1024 | 22 | 18.237 | 24.390 | 12.34 | 1.0182 | 0.9847 | 1.0528 | 5.28 | 9.11 | 37.45 |
| encrypted | 1024 | 22 | 26.919 | 31.450 | 11.85 | 0.9876 | 0.9684 | 1.0071 | 3.16 | 5.34 | 12.07 |
| broken-repair | 1024 | 22 | 27.141 | 35.323 | 11.14 | 1.0027 | 0.9768 | 1.0293 | 2.93 | 7.13 | 19.75 |
| page-geometry | 1024 | 22 | 18.084 | 23.778 | 14.45 | 0.9473 | 0.8956 | 1.0019 | 10.44 | 15.29 | 47.91 |
| ALL | 1024 | 22 | 510.097 | 646.053 | 10.32 | 0.9898 | 0.9807 | 0.9991 | 1.93 | 2.53 | 8.04 |
| ALL | all | 22 | 510.097 | 646.053 | 10.32 | 0.9898 | 0.9807 | 0.9991 | 1.93 | 2.53 | 8.04 |

### Wasm instantiate (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 12.178 | 19.035 | 24.67 | 0.9990 | 0.9682 | 1.0308 | 3.18 | 8.55 | 27.38 |
| text-type1 | 1024 | 22 | 2.006 | 3.083 | 45.46 | 1.0180 | 0.9589 | 1.0807 | 8.07 | 16.29 | 70.81 |
| text-truetype | 1024 | 22 | 0.749 | 0.971 | 24.22 | 1.0495 | 0.9611 | 1.1461 | 14.61 | 23.99 | 58.28 |
| text-cff | 1024 | 22 | 1.150 | 2.029 | 28.95 | 1.0180 | 0.9702 | 1.0682 | 6.82 | 13.11 | 65.28 |
| text-type3 | 1024 | 22 | 1.210 | 2.392 | 37.15 | 0.9660 | 0.9103 | 1.0250 | 8.97 | 16.18 | 50.28 |
| cjk-vertical-rtl | 1024 | 22 | 1.952 | 3.066 | 26.16 | 0.9875 | 0.9506 | 1.0258 | 4.94 | 10.38 | 23.47 |
| image-dct | 1024 | 22 | 1.975 | 3.755 | 32.08 | 1.0332 | 0.9779 | 1.0917 | 9.17 | 15.01 | 47.24 |
| image-jpx | 1024 | 22 | 1.156 | 2.133 | 35.50 | 0.9371 | 0.8961 | 0.9799 | 10.39 | 12.19 | 28.11 |
| image-ccitt | 1024 | 22 | 1.296 | 2.198 | 33.86 | 1.0323 | 0.9566 | 1.1140 | 11.40 | 20.76 | 51.28 |
| image-jbig2 | 1024 | 22 | 2.002 | 3.228 | 32.34 | 0.9782 | 0.9527 | 1.0044 | 4.73 | 7.21 | 14.16 |
| transparency-softmask-icc | 1024 | 22 | 2.496 | 4.611 | 30.52 | 0.9781 | 0.9174 | 1.0428 | 8.26 | 17.47 | 49.88 |
| gradient-pattern | 1024 | 22 | 1.893 | 2.723 | 24.12 | 1.0078 | 0.9606 | 1.0573 | 5.73 | 13.07 | 45.43 |
| long-document | 1024 | 22 | 1.219 | 1.617 | 24.90 | 1.0312 | 0.9753 | 1.0904 | 9.04 | 15.20 | 45.45 |
| encrypted | 1024 | 22 | 2.061 | 2.453 | 25.54 | 1.0219 | 0.9732 | 1.0731 | 7.31 | 13.31 | 31.33 |
| broken-repair | 1024 | 22 | 1.950 | 2.771 | 20.89 | 1.0057 | 0.9586 | 1.0551 | 5.51 | 13.08 | 28.50 |
| page-geometry | 1024 | 22 | 1.238 | 1.985 | 23.89 | 0.9863 | 0.9275 | 1.0488 | 7.25 | 16.74 | 48.81 |
| ALL | 1024 | 22 | 36.572 | 59.727 | 22.71 | 0.9995 | 0.9841 | 1.0152 | 1.59 | 4.23 | 10.39 |
| ALL | all | 22 | 36.572 | 59.727 | 22.71 | 0.9995 | 0.9841 | 1.0152 | 1.59 | 4.23 | 10.39 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 22 | 1960.387 | 2596.313 | 15.08 | 0.9944 | 0.9880 | 1.0008 | 1.20 | 1.76 | 7.08 |
| text-type1 | 1024 | 22 | 730.074 | 1003.575 | 20.17 | 1.0082 | 0.9924 | 1.0243 | 2.43 | 4.32 | 16.64 |
| text-truetype | 1024 | 22 | 316.831 | 513.706 | 20.82 | 1.0211 | 0.9856 | 1.0579 | 5.79 | 9.65 | 37.40 |
| text-cff | 1024 | 22 | 387.527 | 555.307 | 18.54 | 1.0013 | 0.9771 | 1.0262 | 2.62 | 6.67 | 16.02 |
| text-type3 | 1024 | 22 | 374.293 | 513.230 | 15.21 | 1.0046 | 0.9819 | 1.0278 | 2.78 | 6.22 | 14.18 |
| cjk-vertical-rtl | 1024 | 22 | 504.270 | 744.963 | 17.85 | 0.9917 | 0.9756 | 1.0082 | 2.44 | 4.48 | 11.98 |
| image-dct | 1024 | 22 | 664.508 | 975.370 | 15.36 | 0.9934 | 0.9579 | 1.0302 | 4.21 | 9.91 | 24.34 |
| image-jpx | 1024 | 22 | 639.010 | 935.228 | 20.63 | 1.0057 | 0.9851 | 1.0268 | 2.68 | 5.65 | 12.48 |
| image-ccitt | 1024 | 22 | 457.701 | 678.915 | 17.82 | 1.0094 | 0.9909 | 1.0284 | 2.84 | 5.07 | 13.71 |
| image-jbig2 | 1024 | 22 | 978.576 | 1453.532 | 21.64 | 0.9925 | 0.9708 | 1.0147 | 2.92 | 6.02 | 13.70 |
| transparency-softmask-icc | 1024 | 22 | 482.018 | 666.486 | 14.69 | 1.0049 | 0.9911 | 1.0188 | 1.88 | 3.76 | 11.61 |
| gradient-pattern | 1024 | 22 | 4986.508 | 6535.303 | 14.58 | 0.9877 | 0.9666 | 1.0093 | 3.34 | 5.89 | 15.23 |
| long-document | 1024 | 22 | 1087.410 | 1606.601 | 16.84 | 1.0181 | 0.9899 | 1.0471 | 4.71 | 7.66 | 34.54 |
| encrypted | 1024 | 22 | 255.366 | 305.112 | 12.46 | 0.9820 | 0.9653 | 0.9989 | 3.47 | 4.66 | 13.03 |
| broken-repair | 1024 | 22 | 292.972 | 380.122 | 13.94 | 1.0124 | 0.9974 | 1.0275 | 2.75 | 4.05 | 12.31 |
| page-geometry | 1024 | 22 | 196.802 | 278.104 | 16.99 | 0.9914 | 0.9690 | 1.0143 | 3.10 | 6.23 | 20.18 |
| ALL | 1024 | 22 | 14485.480 | 20055.268 | 14.21 | 0.9972 | 0.9900 | 1.0045 | 1.00 | 1.98 | 5.21 |
| ALL | all | 22 | 14485.480 | 20055.268 | 14.21 | 0.9972 | 0.9900 | 1.0045 | 1.00 | 1.98 | 5.21 |

### Wasm linear memory high-water mark, MiB (64 KiB pages x 64 / 1024)

| bucket | side | 1024 |
|---|---|---:|
| vector | A | 12.9 |
| vector | B | 12.9 |
| text-type1 | A | 12.1 |
| text-type1 | B | 12.1 |
| text-truetype | A | 10.5 |
| text-truetype | B | 10.5 |
| text-cff | A | 9.8 |
| text-cff | B | 9.8 |
| text-type3 | A | 8.5 |
| text-type3 | B | 8.5 |
| cjk-vertical-rtl | A | 8.9 |
| cjk-vertical-rtl | B | 8.9 |
| image-dct | A | 16.0 |
| image-dct | B | 16.0 |
| image-jpx | A | 14.4 |
| image-jpx | B | 14.4 |
| image-ccitt | A | 11.1 |
| image-ccitt | B | 11.1 |
| image-jbig2 | A | 11.5 |
| image-jbig2 | B | 11.5 |
| transparency-softmask-icc | A | 11.6 |
| transparency-softmask-icc | B | 11.6 |
| gradient-pattern | A | 411.9 |
| gradient-pattern | B | 411.9 |
| long-document | A | 36.9 |
| long-document | B | 36.9 |
| encrypted | A | 8.6 |
| encrypted | B | 8.6 |
| broken-repair | A | 10.4 |
| broken-repair | B | 10.4 |
| page-geometry | A | 7.9 |
| page-geometry | B | 7.9 |

### Wasm32 `4096 px` (`warmup=3, rounds=20, repeat=2`)

load average (1 min) at round starts: min 3.63, median 10.08, max 34.22 over 23 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 1925.624 | 2820.625 | 19.27 | 0.9936 | 0.9765 | 1.0109 | 2.35 | 4.48 | 10.34 |
| text-type1 | 4096 | 20 | 995.277 | 1203.909 | 18.42 | 0.9605 | 0.9268 | 0.9955 | 7.32 | 9.24 | 21.84 |
| text-truetype | 4096 | 20 | 456.536 | 689.336 | 26.64 | 1.0430 | 0.9998 | 1.0880 | 8.80 | 10.93 | 36.58 |
| text-cff | 4096 | 20 | 524.171 | 775.461 | 22.36 | 0.9884 | 0.9562 | 1.0217 | 4.38 | 8.57 | 20.81 |
| text-type3 | 4096 | 20 | 578.661 | 891.839 | 22.40 | 0.9525 | 0.9210 | 0.9849 | 7.90 | 8.67 | 30.50 |
| cjk-vertical-rtl | 4096 | 20 | 655.323 | 996.350 | 24.85 | 1.0137 | 0.9899 | 1.0380 | 3.80 | 6.14 | 21.85 |
| image-dct | 4096 | 20 | 543.554 | 790.343 | 24.64 | 1.0061 | 0.9799 | 1.0329 | 3.29 | 6.82 | 18.55 |
| image-jpx | 4096 | 20 | 898.776 | 1350.701 | 23.60 | 1.0024 | 0.9781 | 1.0273 | 2.73 | 6.35 | 16.18 |
| image-ccitt | 4096 | 20 | 662.317 | 932.826 | 19.45 | 1.0097 | 0.9674 | 1.0539 | 5.39 | 11.07 | 29.95 |
| image-jbig2 | 4096 | 20 | 1285.188 | 2427.807 | 31.11 | 1.0151 | 0.9707 | 1.0617 | 6.17 | 11.59 | 38.68 |
| transparency-softmask-icc | 4096 | 20 | 444.397 | 660.033 | 19.46 | 1.0061 | 0.9924 | 1.0200 | 2.00 | 3.55 | 6.97 |
| gradient-pattern | 4096 | 20 | 3558.120 | 5000.318 | 36.85 | 1.0112 | 0.9502 | 1.0762 | 7.62 | 16.10 | 53.79 |
| long-document | 4096 | 20 | 1362.108 | 2081.712 | 21.75 | 1.0111 | 0.9727 | 1.0510 | 5.10 | 10.01 | 26.47 |
| encrypted | 4096 | 20 | 137.284 | 216.200 | 23.42 | 1.0149 | 0.9772 | 1.0540 | 5.40 | 9.79 | 31.79 |
| broken-repair | 4096 | 20 | 192.364 | 287.899 | 20.82 | 1.0038 | 0.9843 | 1.0238 | 2.38 | 5.09 | 11.95 |
| page-geometry | 4096 | 20 | 134.160 | 188.548 | 24.98 | 0.9845 | 0.9476 | 1.0229 | 5.24 | 9.89 | 17.27 |
| ALL | 4096 | 20 | 14755.944 | 19396.763 | 19.89 | 1.0023 | 0.9848 | 1.0201 | 2.01 | 4.56 | 13.28 |
| ALL | all | 20 | 14755.944 | 19396.763 | 19.89 | 1.0023 | 0.9848 | 1.0201 | 2.01 | 4.56 | 13.28 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 472.838 | 708.926 | 20.08 | 1.0005 | 0.9825 | 1.0189 | 1.89 | 4.71 | 10.70 |
| text-type1 | 4096 | 20 | 270.472 | 319.630 | 18.25 | 0.9980 | 0.9605 | 1.0369 | 3.95 | 9.90 | 24.15 |
| text-truetype | 4096 | 20 | 66.171 | 106.265 | 40.12 | 0.9623 | 0.9233 | 1.0029 | 7.67 | 10.69 | 24.05 |
| text-cff | 4096 | 20 | 214.453 | 350.100 | 24.10 | 0.9472 | 0.8896 | 1.0085 | 11.04 | 16.21 | 41.55 |
| text-type3 | 4096 | 20 | 197.542 | 425.167 | 41.70 | 1.0387 | 0.9843 | 1.0961 | 9.61 | 13.91 | 36.31 |
| cjk-vertical-rtl | 4096 | 20 | 146.607 | 276.345 | 37.04 | 1.0072 | 0.9554 | 1.0618 | 6.18 | 13.64 | 44.55 |
| image-dct | 4096 | 20 | 190.966 | 292.904 | 26.19 | 1.0184 | 0.9890 | 1.0487 | 4.87 | 7.59 | 16.64 |
| image-jpx | 4096 | 20 | 189.672 | 277.751 | 32.12 | 0.9932 | 0.9479 | 1.0406 | 5.21 | 12.05 | 34.78 |
| image-ccitt | 4096 | 20 | 114.744 | 246.758 | 39.39 | 1.0122 | 0.9547 | 1.0732 | 7.32 | 15.12 | 56.04 |
| image-jbig2 | 4096 | 20 | 601.192 | 1195.224 | 36.01 | 1.0661 | 1.0194 | 1.1150 | 11.50 | 11.59 | 52.48 |
| transparency-softmask-icc | 4096 | 20 | 120.713 | 216.607 | 37.80 | 1.0114 | 0.9574 | 1.0684 | 6.84 | 14.18 | 69.12 |
| gradient-pattern | 4096 | 20 | 2893.927 | 4474.837 | 24.20 | 1.0172 | 0.9552 | 1.0832 | 8.32 | 16.27 | 38.42 |
| long-document | 4096 | 20 | 507.256 | 829.160 | 23.91 | 1.0215 | 0.9790 | 1.0659 | 6.59 | 11.00 | 25.79 |
| encrypted | 4096 | 20 | 28.025 | 52.368 | 31.68 | 0.9932 | 0.9075 | 1.0869 | 9.25 | 23.32 | 102.38 |
| broken-repair | 4096 | 20 | 47.793 | 73.437 | 31.02 | 1.0581 | 0.9719 | 1.1520 | 15.20 | 21.99 | 93.10 |
| page-geometry | 4096 | 20 | 32.369 | 65.033 | 39.47 | 1.0908 | 1.0070 | 1.1815 | 18.15 | 20.66 | 53.88 |
| ALL | 4096 | 20 | 6191.195 | 9507.409 | 21.98 | 1.0150 | 0.9859 | 1.0450 | 4.50 | 7.53 | 21.48 |
| ALL | all | 20 | 6191.195 | 9507.409 | 21.98 | 1.0150 | 0.9859 | 1.0450 | 4.50 | 7.53 | 21.48 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 38.125 | 66.437 | 25.91 | 0.9582 | 0.9251 | 0.9925 | 7.49 | 9.10 | 24.80 |
| text-type1 | 4096 | 20 | 6.627 | 9.915 | 21.78 | 0.9375 | 0.8764 | 1.0030 | 12.36 | 17.45 | 48.50 |
| text-truetype | 4096 | 20 | 2.439 | 4.656 | 52.60 | 1.0481 | 0.9626 | 1.1411 | 14.11 | 22.00 | 53.83 |
| text-cff | 4096 | 20 | 4.116 | 7.144 | 41.55 | 0.9581 | 0.8869 | 1.0351 | 11.31 | 19.98 | 43.28 |
| text-type3 | 4096 | 20 | 3.882 | 7.530 | 40.05 | 0.9669 | 0.9021 | 1.0364 | 9.79 | 17.95 | 70.91 |
| cjk-vertical-rtl | 4096 | 20 | 7.281 | 9.685 | 28.36 | 0.9981 | 0.9465 | 1.0525 | 5.35 | 13.72 | 30.90 |
| image-dct | 4096 | 20 | 6.576 | 12.799 | 36.20 | 0.9684 | 0.9086 | 1.0322 | 9.14 | 16.50 | 38.99 |
| image-jpx | 4096 | 20 | 5.327 | 12.193 | 44.37 | 1.0959 | 1.0037 | 1.1967 | 19.67 | 22.75 | 114.47 |
| image-ccitt | 4096 | 20 | 4.064 | 9.743 | 47.96 | 1.0798 | 0.9941 | 1.1729 | 17.29 | 21.39 | 90.20 |
| image-jbig2 | 4096 | 20 | 17.929 | 48.548 | 50.89 | 1.0877 | 1.0009 | 1.1821 | 18.21 | 21.53 | 96.69 |
| transparency-softmask-icc | 4096 | 20 | 7.736 | 12.170 | 23.24 | 1.0025 | 0.9784 | 1.0273 | 2.73 | 6.30 | 12.04 |
| gradient-pattern | 4096 | 20 | 7.115 | 9.548 | 21.66 | 1.0429 | 1.0095 | 1.0773 | 7.73 | 8.42 | 24.22 |
| long-document | 4096 | 20 | 48.359 | 68.128 | 20.96 | 0.9510 | 0.8780 | 1.0302 | 12.20 | 20.68 | 39.54 |
| encrypted | 4096 | 20 | 18.220 | 29.184 | 22.66 | 0.9837 | 0.9462 | 1.0228 | 5.38 | 10.07 | 21.83 |
| broken-repair | 4096 | 20 | 16.933 | 27.048 | 22.49 | 0.9576 | 0.9259 | 0.9904 | 7.41 | 8.71 | 22.67 |
| page-geometry | 4096 | 20 | 3.890 | 7.169 | 40.26 | 1.0444 | 0.9666 | 1.1285 | 12.85 | 20.03 | 71.20 |
| ALL | 4096 | 20 | 212.463 | 292.744 | 18.69 | 0.9888 | 0.9667 | 1.0113 | 3.33 | 5.84 | 14.05 |
| ALL | all | 20 | 212.463 | 292.744 | 18.69 | 0.9888 | 0.9667 | 1.0113 | 3.33 | 5.84 | 14.05 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 5.010 | 6.353 | 15.11 | 0.9945 | 0.9763 | 1.0132 | 2.37 | 4.80 | 10.30 |
| text-type1 | 4096 | 20 | 2.648 | 3.422 | 16.29 | 0.9299 | 0.8702 | 0.9938 | 12.98 | 17.18 | 42.99 |
| text-truetype | 4096 | 20 | 1.604 | 2.649 | 66.05 | 1.0399 | 0.8466 | 1.2773 | 27.73 | 53.18 | 444.49 |
| text-cff | 4096 | 20 | 0.587 | 0.859 | 22.59 | 1.0082 | 0.9542 | 1.0653 | 6.53 | 14.25 | 28.34 |
| text-type3 | 4096 | 20 | 0.566 | 0.817 | 19.45 | 0.9704 | 0.9137 | 1.0307 | 8.63 | 15.58 | 30.68 |
| cjk-vertical-rtl | 4096 | 20 | 1.289 | 1.556 | 17.85 | 0.9757 | 0.9169 | 1.0383 | 8.31 | 16.07 | 30.94 |
| image-dct | 4096 | 20 | 6.548 | 8.912 | 17.76 | 0.9723 | 0.9243 | 1.0227 | 7.57 | 13.09 | 32.28 |
| image-jpx | 4096 | 20 | 3.420 | 5.005 | 27.96 | 1.0130 | 0.8915 | 1.1512 | 15.12 | 33.07 | 107.18 |
| image-ccitt | 4096 | 20 | 0.581 | 0.756 | 22.67 | 0.9998 | 0.9426 | 1.0604 | 6.04 | 15.23 | 37.14 |
| image-jbig2 | 4096 | 20 | 3.545 | 5.458 | 42.66 | 0.9864 | 0.8622 | 1.1284 | 13.78 | 34.80 | 121.44 |
| transparency-softmask-icc | 4096 | 20 | 1.075 | 1.463 | 17.37 | 1.0054 | 0.9694 | 1.0427 | 4.27 | 9.42 | 18.33 |
| gradient-pattern | 4096 | 20 | 2.249 | 3.179 | 24.99 | 1.0288 | 0.9531 | 1.1105 | 11.05 | 19.77 | 104.20 |
| long-document | 4096 | 20 | 11.187 | 16.655 | 19.51 | 1.0584 | 0.9710 | 1.1538 | 15.38 | 22.30 | 83.63 |
| encrypted | 4096 | 20 | 0.827 | 1.167 | 19.73 | 0.9979 | 0.9465 | 1.0522 | 5.35 | 13.69 | 41.56 |
| broken-repair | 4096 | 20 | 0.786 | 1.092 | 18.14 | 0.9510 | 0.8904 | 1.0157 | 10.96 | 17.04 | 33.32 |
| page-geometry | 4096 | 20 | 0.503 | 0.679 | 18.94 | 0.9894 | 0.9420 | 1.0393 | 5.80 | 12.72 | 26.81 |
| ALL | 4096 | 20 | 44.904 | 54.246 | 14.42 | 1.0028 | 0.9724 | 1.0342 | 3.42 | 7.97 | 19.38 |
| ALL | all | 20 | 44.904 | 54.246 | 14.42 | 1.0028 | 0.9724 | 1.0342 | 3.42 | 7.97 | 19.38 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 430.913 | 623.745 | 16.26 | 0.9960 | 0.9705 | 1.0222 | 2.95 | 6.72 | 18.77 |
| text-type1 | 4096 | 20 | 232.087 | 291.275 | 17.86 | 1.0002 | 0.9694 | 1.0321 | 3.21 | 8.11 | 18.69 |
| text-truetype | 4096 | 20 | 54.581 | 125.671 | 37.28 | 0.9811 | 0.9311 | 1.0337 | 6.89 | 13.52 | 32.98 |
| text-cff | 4096 | 20 | 242.293 | 338.739 | 21.39 | 0.9649 | 0.9326 | 0.9984 | 6.74 | 8.81 | 16.48 |
| text-type3 | 4096 | 20 | 73.123 | 114.877 | 21.85 | 0.9756 | 0.9297 | 1.0237 | 7.03 | 12.46 | 22.73 |
| cjk-vertical-rtl | 4096 | 20 | 187.296 | 257.410 | 20.49 | 1.0245 | 0.9899 | 1.0602 | 6.02 | 8.86 | 21.55 |
| image-dct | 4096 | 20 | 101.559 | 170.804 | 28.24 | 1.0767 | 1.0346 | 1.1205 | 12.05 | 10.31 | 35.80 |
| image-jpx | 4096 | 20 | 144.196 | 257.687 | 28.98 | 1.0333 | 0.9887 | 1.0798 | 7.98 | 11.40 | 32.64 |
| image-ccitt | 4096 | 20 | 149.125 | 274.301 | 35.44 | 1.0109 | 0.9509 | 1.0746 | 7.46 | 15.81 | 31.93 |
| image-jbig2 | 4096 | 20 | 402.614 | 718.319 | 31.00 | 1.0498 | 0.9969 | 1.1055 | 10.55 | 13.37 | 59.49 |
| transparency-softmask-icc | 4096 | 20 | 83.510 | 113.233 | 30.89 | 1.0585 | 1.0023 | 1.1178 | 11.78 | 14.10 | 85.85 |
| gradient-pattern | 4096 | 20 | 18.965 | 22.730 | 19.53 | 0.9085 | 0.8044 | 1.0260 | 19.56 | 31.48 | 79.73 |
| long-document | 4096 | 20 | 337.998 | 516.099 | 19.85 | 1.0009 | 0.9423 | 1.0632 | 6.32 | 15.61 | 50.71 |
| encrypted | 4096 | 20 | 29.592 | 41.729 | 29.16 | 0.9456 | 0.8551 | 1.0456 | 14.49 | 26.00 | 82.41 |
| broken-repair | 4096 | 20 | 50.482 | 62.076 | 11.10 | 1.0214 | 0.9681 | 1.0777 | 7.77 | 13.86 | 42.23 |
| page-geometry | 4096 | 20 | 37.834 | 65.401 | 30.58 | 0.9978 | 0.9062 | 1.0987 | 9.87 | 24.90 | 50.42 |
| ALL | 4096 | 20 | 2667.960 | 3641.285 | 17.75 | 1.0122 | 0.9923 | 1.0325 | 3.25 | 5.14 | 16.47 |
| ALL | all | 20 | 2667.960 | 3641.285 | 17.75 | 1.0122 | 0.9923 | 1.0325 | 3.25 | 5.14 | 16.47 |

### Wasm compile (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 200.380 | 274.568 | 15.94 | 0.9995 | 0.9865 | 1.0126 | 1.35 | 3.38 | 7.08 |
| text-type1 | 4096 | 20 | 31.339 | 42.720 | 21.75 | 0.9843 | 0.9390 | 1.0317 | 6.10 | 12.18 | 30.46 |
| text-truetype | 4096 | 20 | 10.791 | 14.914 | 36.92 | 0.9824 | 0.9437 | 1.0228 | 5.63 | 10.41 | 20.04 |
| text-cff | 4096 | 20 | 21.267 | 30.159 | 21.62 | 0.9928 | 0.9542 | 1.0331 | 4.58 | 10.27 | 23.27 |
| text-type3 | 4096 | 20 | 21.363 | 39.034 | 25.93 | 1.0141 | 0.9668 | 1.0638 | 6.38 | 12.37 | 27.87 |
| cjk-vertical-rtl | 4096 | 20 | 34.278 | 62.242 | 32.79 | 1.0302 | 0.9776 | 1.0857 | 8.57 | 13.57 | 54.98 |
| image-dct | 4096 | 20 | 33.963 | 48.926 | 20.11 | 0.9913 | 0.9256 | 1.0617 | 7.44 | 17.73 | 37.95 |
| image-jpx | 4096 | 20 | 21.380 | 29.960 | 22.72 | 0.9912 | 0.9473 | 1.0372 | 5.27 | 11.73 | 33.75 |
| image-ccitt | 4096 | 20 | 22.454 | 42.659 | 35.36 | 1.0579 | 0.9914 | 1.1290 | 12.90 | 16.80 | 81.56 |
| image-jbig2 | 4096 | 20 | 31.989 | 51.985 | 23.02 | 1.0129 | 0.9785 | 1.0484 | 4.84 | 8.93 | 26.67 |
| transparency-softmask-icc | 4096 | 20 | 41.065 | 61.769 | 18.23 | 1.0061 | 0.9830 | 1.0297 | 2.97 | 5.99 | 22.26 |
| gradient-pattern | 4096 | 20 | 32.262 | 41.696 | 15.10 | 1.0024 | 0.9469 | 1.0613 | 6.13 | 14.75 | 47.05 |
| long-document | 4096 | 20 | 20.486 | 28.368 | 16.33 | 1.0042 | 0.9403 | 1.0725 | 7.25 | 17.01 | 41.09 |
| encrypted | 4096 | 20 | 31.917 | 43.704 | 17.01 | 0.9673 | 0.9342 | 1.0017 | 6.58 | 9.02 | 26.80 |
| broken-repair | 4096 | 20 | 33.756 | 42.734 | 17.09 | 0.9738 | 0.9442 | 1.0042 | 5.58 | 7.96 | 25.22 |
| page-geometry | 4096 | 20 | 20.368 | 30.107 | 23.73 | 0.9986 | 0.9682 | 1.0300 | 3.18 | 8.00 | 19.61 |
| ALL | 4096 | 20 | 630.488 | 764.862 | 12.43 | 1.0003 | 0.9911 | 1.0097 | 0.97 | 2.40 | 9.01 |
| ALL | all | 20 | 630.488 | 764.862 | 12.43 | 1.0003 | 0.9911 | 1.0097 | 0.97 | 2.40 | 9.01 |

### Wasm instantiate (per round; not applicable natively)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 17.232 | 23.873 | 20.78 | 0.9882 | 0.9623 | 1.0149 | 3.77 | 6.88 | 20.93 |
| text-type1 | 4096 | 20 | 2.676 | 4.984 | 34.21 | 0.9719 | 0.9226 | 1.0239 | 7.74 | 13.46 | 39.83 |
| text-truetype | 4096 | 20 | 0.943 | 1.552 | 30.04 | 1.0083 | 0.9249 | 1.0993 | 9.93 | 22.35 | 59.13 |
| text-cff | 4096 | 20 | 1.949 | 2.865 | 29.09 | 1.0019 | 0.9408 | 1.0669 | 6.69 | 16.27 | 33.96 |
| text-type3 | 4096 | 20 | 1.934 | 3.019 | 28.17 | 1.0521 | 0.9815 | 1.1278 | 12.78 | 17.97 | 44.29 |
| cjk-vertical-rtl | 4096 | 20 | 2.933 | 3.754 | 21.53 | 1.0270 | 0.9717 | 1.0855 | 8.55 | 14.32 | 53.14 |
| image-dct | 4096 | 20 | 3.152 | 4.240 | 24.25 | 0.9758 | 0.8600 | 1.1074 | 14.00 | 32.70 | 71.06 |
| image-jpx | 4096 | 20 | 1.785 | 2.911 | 26.72 | 0.9546 | 0.8745 | 1.0421 | 12.55 | 22.67 | 54.36 |
| image-ccitt | 4096 | 20 | 1.940 | 2.596 | 27.58 | 0.9672 | 0.9161 | 1.0211 | 8.39 | 14.03 | 28.87 |
| image-jbig2 | 4096 | 20 | 2.806 | 3.970 | 25.26 | 1.0104 | 0.9456 | 1.0797 | 7.97 | 17.15 | 44.32 |
| transparency-softmask-icc | 4096 | 20 | 3.516 | 5.067 | 22.39 | 1.0076 | 0.9760 | 1.0403 | 4.03 | 8.24 | 20.97 |
| gradient-pattern | 4096 | 20 | 2.511 | 3.643 | 23.12 | 1.0271 | 0.9692 | 1.0884 | 8.84 | 15.00 | 40.30 |
| long-document | 4096 | 20 | 1.962 | 2.769 | 27.21 | 1.1559 | 1.0592 | 1.2614 | 26.14 | 22.60 | 66.53 |
| encrypted | 4096 | 20 | 2.787 | 3.469 | 19.30 | 0.9734 | 0.9176 | 1.0326 | 8.24 | 15.27 | 35.45 |
| broken-repair | 4096 | 20 | 2.747 | 3.594 | 22.60 | 0.9368 | 0.8786 | 0.9988 | 12.14 | 16.58 | 35.43 |
| page-geometry | 4096 | 20 | 1.908 | 2.652 | 25.43 | 0.9940 | 0.9310 | 1.0613 | 6.90 | 16.93 | 47.83 |
| ALL | 4096 | 20 | 52.990 | 66.648 | 16.22 | 0.9911 | 0.9702 | 1.0125 | 2.98 | 5.52 | 15.83 |
| ALL | all | 20 | 52.990 | 66.648 | 16.22 | 0.9911 | 0.9702 | 1.0125 | 2.98 | 5.52 | 15.83 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 4316.726 | 6202.193 | 18.23 | 0.9996 | 0.9922 | 1.0071 | 0.78 | 1.93 | 4.49 |
| text-type1 | 4096 | 20 | 1811.731 | 2142.464 | 16.79 | 0.9855 | 0.9640 | 1.0075 | 3.60 | 5.71 | 12.37 |
| text-truetype | 4096 | 20 | 700.296 | 1057.300 | 26.56 | 1.0243 | 0.9955 | 1.0539 | 5.39 | 7.37 | 23.03 |
| text-cff | 4096 | 20 | 1234.489 | 1797.102 | 19.76 | 0.9817 | 0.9565 | 1.0077 | 4.35 | 6.75 | 15.51 |
| text-type3 | 4096 | 20 | 1018.681 | 1450.493 | 18.99 | 0.9835 | 0.9693 | 0.9978 | 3.07 | 3.75 | 9.50 |
| cjk-vertical-rtl | 4096 | 20 | 1331.002 | 1768.904 | 19.63 | 0.9945 | 0.9849 | 1.0041 | 1.51 | 2.49 | 5.75 |
| image-dct | 4096 | 20 | 1299.593 | 1822.001 | 21.63 | 1.0052 | 0.9898 | 1.0207 | 2.07 | 3.98 | 10.84 |
| image-jpx | 4096 | 20 | 1442.989 | 2053.869 | 20.05 | 1.0012 | 0.9858 | 1.0169 | 1.69 | 4.02 | 12.09 |
| image-ccitt | 4096 | 20 | 1121.997 | 1619.301 | 20.06 | 1.0218 | 0.9974 | 1.0468 | 4.68 | 6.25 | 23.68 |
| image-jbig2 | 4096 | 20 | 2695.959 | 3763.523 | 16.88 | 1.0047 | 0.9859 | 1.0238 | 2.38 | 4.87 | 15.93 |
| transparency-softmask-icc | 4096 | 20 | 925.580 | 1340.686 | 16.38 | 1.0038 | 0.9955 | 1.0123 | 1.23 | 2.17 | 4.61 |
| gradient-pattern | 4096 | 20 | 6694.843 | 8527.463 | 15.04 | 1.0202 | 0.9879 | 1.0536 | 5.36 | 8.33 | 26.08 |
| long-document | 4096 | 20 | 2568.739 | 3647.473 | 19.11 | 1.0201 | 0.9900 | 1.0511 | 5.11 | 7.75 | 16.28 |
| encrypted | 4096 | 20 | 400.861 | 577.668 | 18.76 | 1.0044 | 0.9786 | 1.0308 | 3.08 | 6.71 | 26.15 |
| broken-repair | 4096 | 20 | 537.259 | 775.668 | 18.48 | 0.9921 | 0.9750 | 1.0096 | 2.50 | 4.51 | 12.42 |
| page-geometry | 4096 | 20 | 339.492 | 523.457 | 21.54 | 1.0011 | 0.9745 | 1.0285 | 2.85 | 6.97 | 12.28 |
| ALL | 4096 | 20 | 29229.208 | 35608.371 | 13.70 | 1.0061 | 0.9995 | 1.0127 | 1.27 | 1.69 | 3.88 |
| ALL | all | 20 | 29229.208 | 35608.371 | 13.70 | 1.0061 | 0.9995 | 1.0127 | 1.27 | 1.69 | 3.88 |

### Wasm linear memory high-water mark, MiB (64 KiB pages x 64 / 1024)

| bucket | side | 4096 |
|---|---|---:|
| vector | A | 118.9 |
| vector | B | 118.9 |
| text-type1 | A | 107.7 |
| text-type1 | B | 107.7 |
| text-truetype | A | 97.9 |
| text-truetype | B | 97.9 |
| text-cff | A | 105.4 |
| text-cff | B | 105.4 |
| text-type3 | A | 101.4 |
| text-type3 | B | 101.4 |
| cjk-vertical-rtl | A | 94.9 |
| cjk-vertical-rtl | B | 94.9 |
| image-dct | A | 104.3 |
| image-dct | B | 104.3 |
| image-jpx | A | 134.4 |
| image-jpx | B | 134.4 |
| image-ccitt | A | 93.7 |
| image-ccitt | B | 93.7 |
| image-jbig2 | A | 135.1 |
| image-jbig2 | B | 135.1 |
| transparency-softmask-icc | A | 93.9 |
| transparency-softmask-icc | B | 93.9 |
| gradient-pattern | A | 411.9 |
| gradient-pattern | B | 411.9 |
| long-document | A | 135.9 |
| long-document | B | 135.9 |
| encrypted | A | 23.6 |
| encrypted | B | 23.6 |
| broken-repair | A | 46.4 |
| broken-repair | B | 46.4 |
| page-geometry | A | 31.8 |
| page-geometry | B | 31.8 |

---

## 6. Full Per-Bucket `aa_stats.py` Outputs — Native `-Oz` (`xeon-2.20ghz`, `--cpu 3`)

### Native `-Oz` `256 px` (`warmup=5, rounds=30, repeat=5`)

load average (1 min) at round starts: min 0.93, median 1.24, max 1.86 over 35 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 55.754 | 59.046 | 2.92 | 0.9955 | 0.9870 | 1.0041 | 1.30 | 2.77 | 6.14 |
| text-type1 | 256 | 30 | 80.305 | 85.612 | 3.50 | 0.9965 | 0.9869 | 1.0063 | 1.31 | 3.14 | 9.12 |
| text-truetype | 256 | 30 | 13.918 | 15.562 | 6.36 | 1.0138 | 0.9889 | 1.0394 | 3.94 | 8.02 | 29.36 |
| text-cff | 256 | 30 | 8.980 | 9.827 | 4.78 | 1.0097 | 0.9855 | 1.0344 | 3.44 | 7.80 | 20.15 |
| text-type3 | 256 | 30 | 7.872 | 8.701 | 4.86 | 1.0116 | 0.9916 | 1.0320 | 3.20 | 6.43 | 20.11 |
| cjk-vertical-rtl | 256 | 30 | 11.161 | 12.441 | 5.69 | 0.9861 | 0.9670 | 1.0055 | 3.30 | 6.29 | 16.94 |
| image-dct | 256 | 30 | 87.490 | 94.550 | 3.36 | 0.9953 | 0.9799 | 1.0110 | 2.01 | 5.03 | 13.47 |
| image-jpx | 256 | 30 | 38.727 | 43.561 | 6.12 | 1.0219 | 1.0070 | 1.0369 | 3.69 | 4.71 | 14.58 |
| image-ccitt | 256 | 30 | 15.794 | 17.088 | 5.30 | 1.0027 | 0.9882 | 1.0174 | 1.74 | 4.70 | 10.97 |
| image-jbig2 | 256 | 30 | 314.912 | 324.831 | 1.63 | 0.9783 | 0.9642 | 0.9925 | 3.58 | 4.66 | 13.52 |
| transparency-softmask-icc | 256 | 30 | 16.898 | 18.742 | 5.24 | 0.9993 | 0.9827 | 1.0162 | 1.73 | 5.40 | 18.62 |
| gradient-pattern | 256 | 30 | 294.958 | 310.970 | 3.38 | 0.9870 | 0.9719 | 1.0024 | 2.81 | 4.97 | 15.41 |
| long-document | 256 | 30 | 144.600 | 161.417 | 4.80 | 1.0034 | 0.9874 | 1.0197 | 1.97 | 5.19 | 16.98 |
| encrypted | 256 | 30 | 2.548 | 3.041 | 17.15 | 1.0233 | 1.0023 | 1.0448 | 4.48 | 6.70 | 19.57 |
| broken-repair | 256 | 30 | 5.512 | 6.486 | 7.42 | 0.9900 | 0.9647 | 1.0160 | 3.53 | 8.35 | 18.65 |
| page-geometry | 256 | 30 | 2.154 | 2.418 | 7.17 | 0.9843 | 0.9550 | 1.0145 | 4.50 | 9.74 | 34.55 |
| ALL | 256 | 30 | 1109.637 | 1133.366 | 1.26 | 0.9907 | 0.9852 | 0.9961 | 1.48 | 1.77 | 4.87 |
| ALL | all | 30 | 1109.637 | 1133.366 | 1.26 | 0.9907 | 0.9852 | 0.9961 | 1.48 | 1.77 | 4.87 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 171.057 | 181.880 | 3.41 | 1.0058 | 0.9977 | 1.0141 | 1.41 | 2.63 | 6.71 |
| text-type1 | 256 | 30 | 200.066 | 225.068 | 4.96 | 0.9999 | 0.9845 | 1.0155 | 1.55 | 4.99 | 14.03 |
| text-truetype | 256 | 30 | 49.731 | 54.687 | 4.76 | 0.9970 | 0.9779 | 1.0165 | 2.21 | 6.23 | 13.84 |
| text-cff | 256 | 30 | 28.819 | 32.769 | 5.36 | 0.9949 | 0.9771 | 1.0130 | 2.29 | 5.82 | 16.03 |
| text-type3 | 256 | 30 | 28.043 | 30.315 | 4.90 | 0.9831 | 0.9678 | 0.9987 | 3.22 | 5.05 | 13.76 |
| cjk-vertical-rtl | 256 | 30 | 35.967 | 40.349 | 4.99 | 0.9927 | 0.9833 | 1.0023 | 1.67 | 3.08 | 8.12 |
| image-dct | 256 | 30 | 233.100 | 249.532 | 3.27 | 0.9937 | 0.9820 | 1.0056 | 1.80 | 3.84 | 13.77 |
| image-jpx | 256 | 30 | 142.369 | 153.527 | 3.95 | 0.9970 | 0.9840 | 1.0101 | 1.60 | 4.21 | 9.75 |
| image-ccitt | 256 | 30 | 50.737 | 58.350 | 5.28 | 0.9969 | 0.9802 | 1.0139 | 1.98 | 5.44 | 15.33 |
| image-jbig2 | 256 | 30 | 1211.222 | 1260.813 | 2.10 | 1.0027 | 0.9945 | 1.0109 | 1.09 | 2.63 | 6.19 |
| transparency-softmask-icc | 256 | 30 | 54.069 | 58.873 | 4.21 | 1.0012 | 0.9928 | 1.0097 | 0.97 | 2.71 | 7.49 |
| gradient-pattern | 256 | 30 | 1172.149 | 1256.581 | 3.96 | 1.0088 | 0.9976 | 1.0202 | 2.02 | 3.61 | 9.53 |
| long-document | 256 | 30 | 444.836 | 469.093 | 3.30 | 0.9959 | 0.9833 | 1.0086 | 1.67 | 4.10 | 13.39 |
| encrypted | 256 | 30 | 6.338 | 7.376 | 8.05 | 0.9976 | 0.9786 | 1.0170 | 2.14 | 6.19 | 13.84 |
| broken-repair | 256 | 30 | 16.710 | 17.871 | 6.66 | 0.9993 | 0.9862 | 1.0125 | 1.38 | 4.25 | 9.52 |
| page-geometry | 256 | 30 | 5.002 | 5.741 | 11.70 | 0.9982 | 0.9653 | 1.0321 | 3.47 | 10.77 | 57.93 |
| ALL | 256 | 30 | 3867.528 | 3962.494 | 1.60 | 1.0025 | 0.9982 | 1.0069 | 0.69 | 1.40 | 2.75 |
| ALL | all | 30 | 3867.528 | 3962.494 | 1.60 | 1.0025 | 0.9982 | 1.0069 | 0.69 | 1.40 | 2.75 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 1.742 | 1.945 | 6.96 | 1.0247 | 1.0000 | 1.0501 | 5.01 | 7.89 | 28.86 |
| text-type1 | 256 | 30 | 0.430 | 0.507 | 9.46 | 0.9880 | 0.9540 | 1.0232 | 4.60 | 11.28 | 30.07 |
| text-truetype | 256 | 30 | 0.189 | 0.278 | 18.63 | 1.0206 | 0.9478 | 1.0989 | 9.89 | 23.83 | 60.70 |
| text-cff | 256 | 30 | 0.233 | 0.278 | 9.42 | 0.9577 | 0.9210 | 0.9959 | 7.90 | 12.60 | 29.25 |
| text-type3 | 256 | 30 | 0.210 | 0.272 | 14.40 | 1.0248 | 0.9757 | 1.0763 | 7.63 | 15.82 | 54.05 |
| cjk-vertical-rtl | 256 | 30 | 0.325 | 0.412 | 13.33 | 1.0170 | 0.9722 | 1.0638 | 6.38 | 14.50 | 55.22 |
| image-dct | 256 | 30 | 0.450 | 0.553 | 11.12 | 0.9925 | 0.9507 | 1.0361 | 4.93 | 13.85 | 37.42 |
| image-jpx | 256 | 30 | 0.348 | 0.491 | 16.65 | 1.0242 | 0.9687 | 1.0828 | 8.28 | 17.95 | 53.16 |
| image-ccitt | 256 | 30 | 0.184 | 0.282 | 23.49 | 0.9824 | 0.9022 | 1.0697 | 9.78 | 27.45 | 120.89 |
| image-jbig2 | 256 | 30 | 0.815 | 0.993 | 8.67 | 0.9676 | 0.9316 | 1.0050 | 6.84 | 12.23 | 31.82 |
| transparency-softmask-icc | 256 | 30 | 0.407 | 0.540 | 13.67 | 1.0190 | 0.9649 | 1.0760 | 7.60 | 17.56 | 42.57 |
| gradient-pattern | 256 | 30 | 0.643 | 0.780 | 8.31 | 0.9909 | 0.9542 | 1.0291 | 4.58 | 12.17 | 30.69 |
| long-document | 256 | 30 | 8.349 | 11.479 | 14.79 | 1.0741 | 1.0271 | 1.1233 | 12.33 | 14.43 | 62.87 |
| encrypted | 256 | 30 | 0.572 | 0.688 | 9.15 | 1.0124 | 0.9776 | 1.0484 | 4.84 | 11.26 | 22.25 |
| broken-repair | 256 | 30 | 0.471 | 0.585 | 11.00 | 0.9790 | 0.9368 | 1.0232 | 6.32 | 14.22 | 29.64 |
| page-geometry | 256 | 30 | 0.184 | 0.242 | 13.50 | 1.0269 | 0.9805 | 1.0755 | 7.55 | 14.89 | 59.69 |
| ALL | 256 | 30 | 15.753 | 18.983 | 8.22 | 1.0425 | 1.0146 | 1.0712 | 7.12 | 8.75 | 35.07 |
| ALL | all | 30 | 15.753 | 18.983 | 8.22 | 1.0425 | 1.0146 | 1.0712 | 7.12 | 8.75 | 35.07 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 0.540 | 0.683 | 11.82 | 1.0251 | 0.9763 | 1.0765 | 7.65 | 15.75 | 56.27 |
| text-type1 | 256 | 30 | 1.371 | 1.593 | 6.80 | 0.9933 | 0.9704 | 1.0168 | 2.96 | 7.52 | 16.94 |
| text-truetype | 256 | 30 | 0.716 | 0.916 | 10.29 | 0.9766 | 0.9359 | 1.0190 | 6.41 | 13.71 | 34.34 |
| text-cff | 256 | 30 | 0.103 | 0.141 | 16.34 | 1.0125 | 0.9508 | 1.0783 | 7.83 | 20.28 | 45.15 |
| text-type3 | 256 | 30 | 0.076 | 0.119 | 43.87 | 1.0504 | 0.9433 | 1.1697 | 16.97 | 34.67 | 295.11 |
| cjk-vertical-rtl | 256 | 30 | 0.465 | 0.611 | 11.95 | 0.9979 | 0.9563 | 1.0412 | 4.37 | 13.71 | 37.52 |
| image-dct | 256 | 30 | 4.738 | 5.254 | 6.02 | 0.9960 | 0.9712 | 1.0214 | 2.88 | 8.12 | 19.06 |
| image-jpx | 256 | 30 | 1.657 | 1.978 | 9.65 | 1.0183 | 0.9848 | 1.0529 | 5.29 | 10.78 | 40.99 |
| image-ccitt | 256 | 30 | 0.068 | 0.095 | 21.82 | 0.9314 | 0.8408 | 1.0318 | 15.92 | 32.99 | 118.83 |
| image-jbig2 | 256 | 30 | 2.419 | 2.763 | 6.20 | 0.9787 | 0.9455 | 1.0131 | 5.45 | 11.12 | 28.61 |
| transparency-softmask-icc | 256 | 30 | 0.095 | 0.134 | 19.47 | 1.0383 | 0.9815 | 1.0985 | 9.85 | 18.14 | 70.65 |
| gradient-pattern | 256 | 30 | 0.900 | 1.100 | 8.43 | 0.9560 | 0.9104 | 1.0039 | 8.96 | 15.76 | 37.42 |
| long-document | 256 | 30 | 10.832 | 12.934 | 8.27 | 1.0361 | 1.0077 | 1.0652 | 6.52 | 8.93 | 28.53 |
| encrypted | 256 | 30 | 0.118 | 0.159 | 24.46 | 1.0129 | 0.9448 | 1.0860 | 8.60 | 22.45 | 145.43 |
| broken-repair | 256 | 30 | 0.038 | 0.048 | 12.73 | 0.9955 | 0.9177 | 1.0799 | 8.23 | 26.24 | 68.89 |
| page-geometry | 256 | 30 | 0.019 | 0.026 | 70.14 | 1.0091 | 0.9050 | 1.1252 | 12.52 | 35.11 | 329.33 |
| ALL | 256 | 30 | 24.462 | 26.566 | 3.44 | 1.0123 | 0.9994 | 1.0253 | 2.53 | 4.13 | 14.52 |
| ALL | all | 30 | 24.462 | 26.566 | 3.44 | 1.0123 | 0.9994 | 1.0253 | 2.53 | 4.13 | 14.52 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 5.088 | 5.415 | 3.86 | 0.9924 | 0.9784 | 1.0067 | 2.16 | 4.61 | 16.70 |
| text-type1 | 256 | 30 | 0.933 | 1.089 | 7.86 | 0.9896 | 0.9713 | 1.0083 | 2.87 | 6.02 | 13.28 |
| text-truetype | 256 | 30 | 0.151 | 0.188 | 12.78 | 0.9847 | 0.9416 | 1.0298 | 5.84 | 14.44 | 66.72 |
| text-cff | 256 | 30 | 0.679 | 0.780 | 8.09 | 1.0277 | 0.9993 | 1.0570 | 5.70 | 9.05 | 23.06 |
| text-type3 | 256 | 30 | 0.251 | 0.293 | 8.16 | 0.9817 | 0.9335 | 1.0325 | 6.65 | 16.26 | 41.48 |
| cjk-vertical-rtl | 256 | 30 | 0.396 | 0.468 | 9.60 | 1.0006 | 0.9755 | 1.0263 | 2.63 | 8.18 | 26.39 |
| image-dct | 256 | 30 | 0.604 | 0.670 | 8.77 | 1.0199 | 0.9932 | 1.0472 | 4.72 | 8.53 | 24.56 |
| image-jpx | 256 | 30 | 0.411 | 0.470 | 6.71 | 1.0020 | 0.9699 | 1.0352 | 3.52 | 10.49 | 24.96 |
| image-ccitt | 256 | 30 | 0.278 | 0.353 | 11.23 | 1.0185 | 0.9690 | 1.0705 | 7.05 | 16.05 | 43.39 |
| image-jbig2 | 256 | 30 | 0.852 | 0.929 | 4.23 | 0.9833 | 0.9623 | 1.0048 | 3.77 | 6.97 | 13.65 |
| transparency-softmask-icc | 256 | 30 | 1.250 | 1.694 | 13.72 | 1.0255 | 0.9956 | 1.0562 | 5.62 | 9.51 | 39.03 |
| gradient-pattern | 256 | 30 | 0.594 | 0.662 | 8.44 | 1.0072 | 0.9699 | 1.0459 | 4.59 | 12.16 | 39.89 |
| long-document | 256 | 30 | 0.810 | 0.920 | 5.90 | 1.0000 | 0.9794 | 1.0210 | 2.10 | 6.72 | 17.00 |
| encrypted | 256 | 30 | 0.399 | 0.465 | 10.69 | 1.0015 | 0.9653 | 1.0392 | 3.92 | 11.88 | 23.79 |
| broken-repair | 256 | 30 | 0.609 | 0.774 | 11.47 | 0.9927 | 0.9429 | 1.0452 | 5.71 | 16.61 | 48.94 |
| page-geometry | 256 | 30 | 0.440 | 0.572 | 11.87 | 0.9557 | 0.9100 | 1.0036 | 9.00 | 15.78 | 39.97 |
| ALL | 256 | 30 | 13.987 | 14.546 | 2.48 | 0.9985 | 0.9899 | 1.0071 | 1.01 | 2.78 | 6.62 |
| ALL | all | 30 | 13.987 | 14.546 | 2.48 | 0.9985 | 0.9899 | 1.0071 | 1.01 | 2.78 | 6.62 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 335.464 | 350.267 | 2.83 | 1.0015 | 0.9961 | 1.0068 | 0.68 | 1.72 | 3.72 |
| text-type1 | 256 | 30 | 309.635 | 338.034 | 4.02 | 0.9998 | 0.9895 | 1.0101 | 1.05 | 3.33 | 10.46 |
| text-truetype | 256 | 30 | 74.228 | 81.438 | 4.31 | 0.9997 | 0.9851 | 1.0146 | 1.49 | 4.75 | 11.36 |
| text-cff | 256 | 30 | 51.713 | 56.427 | 4.17 | 0.9982 | 0.9838 | 1.0127 | 1.62 | 4.67 | 11.38 |
| text-type3 | 256 | 30 | 46.645 | 50.654 | 4.34 | 0.9914 | 0.9799 | 1.0029 | 2.01 | 3.75 | 10.37 |
| cjk-vertical-rtl | 256 | 30 | 66.587 | 74.087 | 4.55 | 0.9925 | 0.9836 | 1.0015 | 1.64 | 2.91 | 5.75 |
| image-dct | 256 | 30 | 366.606 | 390.577 | 2.62 | 0.9954 | 0.9852 | 1.0058 | 1.48 | 3.34 | 9.76 |
| image-jpx | 256 | 30 | 204.768 | 216.748 | 3.97 | 1.0052 | 0.9945 | 1.0160 | 1.60 | 3.45 | 6.55 |
| image-ccitt | 256 | 30 | 77.641 | 87.654 | 4.71 | 0.9976 | 0.9851 | 1.0102 | 1.49 | 4.06 | 9.14 |
| image-jbig2 | 256 | 30 | 1569.409 | 1615.523 | 1.67 | 0.9971 | 0.9901 | 1.0041 | 0.99 | 2.26 | 4.34 |
| transparency-softmask-icc | 256 | 30 | 95.603 | 105.223 | 4.07 | 0.9996 | 0.9932 | 1.0062 | 0.68 | 2.09 | 5.04 |
| gradient-pattern | 256 | 30 | 1485.169 | 1580.196 | 3.54 | 1.0041 | 0.9942 | 1.0141 | 1.41 | 3.19 | 7.80 |
| long-document | 256 | 30 | 676.772 | 709.090 | 2.78 | 0.9993 | 0.9896 | 1.0092 | 1.04 | 3.15 | 9.48 |
| encrypted | 256 | 30 | 24.817 | 27.573 | 7.86 | 1.0063 | 0.9955 | 1.0171 | 1.71 | 3.46 | 7.14 |
| broken-repair | 256 | 30 | 38.981 | 41.823 | 5.90 | 0.9884 | 0.9757 | 1.0012 | 2.43 | 4.14 | 10.94 |
| page-geometry | 256 | 30 | 18.601 | 20.505 | 6.04 | 0.9929 | 0.9743 | 1.0118 | 2.57 | 6.09 | 23.54 |
| ALL | 256 | 30 | 5464.986 | 5574.354 | 1.33 | 0.9999 | 0.9966 | 1.0032 | 0.34 | 1.08 | 2.01 |
| ALL | all | 30 | 5464.986 | 5574.354 | 1.33 | 0.9999 | 0.9966 | 1.0032 | 0.34 | 1.08 | 2.01 |

### Native `-Oz` `1024 px` (`warmup=5, rounds=30, repeat=3`)

load average (1 min) at round starts: min 1.05, median 1.68, max 6.30 over 35 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 229.958 | 257.755 | 14.23 | 0.9945 | 0.9859 | 1.0030 | 1.41 | 2.77 | 8.32 |
| text-type1 | 1024 | 30 | 136.159 | 165.668 | 14.27 | 1.0030 | 0.9931 | 1.0131 | 1.31 | 3.21 | 6.92 |
| text-truetype | 1024 | 30 | 25.511 | 28.257 | 15.12 | 0.9945 | 0.9720 | 1.0176 | 2.80 | 7.38 | 31.24 |
| text-cff | 1024 | 30 | 35.767 | 42.952 | 14.87 | 1.0068 | 0.9883 | 1.0255 | 2.55 | 5.95 | 22.64 |
| text-type3 | 1024 | 30 | 49.690 | 62.333 | 15.04 | 1.0110 | 0.9897 | 1.0327 | 3.27 | 6.87 | 17.41 |
| cjk-vertical-rtl | 1024 | 30 | 39.966 | 45.109 | 16.75 | 1.0110 | 0.9909 | 1.0316 | 3.16 | 6.50 | 23.60 |
| image-dct | 1024 | 30 | 138.654 | 230.501 | 22.60 | 1.0066 | 0.9949 | 1.0185 | 1.85 | 3.79 | 13.75 |
| image-jpx | 1024 | 30 | 117.405 | 191.274 | 21.96 | 0.9865 | 0.9720 | 1.0013 | 2.80 | 4.78 | 19.18 |
| image-ccitt | 1024 | 30 | 54.031 | 90.349 | 37.01 | 1.0095 | 0.9921 | 1.0272 | 2.72 | 5.61 | 19.51 |
| image-jbig2 | 1024 | 30 | 424.246 | 719.005 | 44.93 | 1.0036 | 0.9760 | 1.0320 | 3.20 | 9.00 | 54.90 |
| transparency-softmask-icc | 1024 | 30 | 170.069 | 269.027 | 31.99 | 1.0157 | 0.9810 | 1.0517 | 5.17 | 11.21 | 80.22 |
| gradient-pattern | 1024 | 30 | 4288.935 | 6772.179 | 22.88 | 0.9978 | 0.9394 | 1.0600 | 6.06 | 19.46 | 107.52 |
| long-document | 1024 | 30 | 430.969 | 551.064 | 12.98 | 1.0080 | 0.9951 | 1.0211 | 2.11 | 4.15 | 11.16 |
| encrypted | 1024 | 30 | 20.430 | 24.337 | 16.33 | 1.0056 | 0.9809 | 1.0308 | 3.08 | 8.00 | 29.15 |
| broken-repair | 1024 | 30 | 29.130 | 35.334 | 16.80 | 0.9951 | 0.9775 | 1.0130 | 2.25 | 5.75 | 14.21 |
| page-geometry | 1024 | 30 | 18.712 | 25.229 | 22.87 | 1.0029 | 0.9726 | 1.0340 | 3.40 | 9.87 | 34.77 |
| ALL | 1024 | 30 | 6226.411 | 10000.441 | 20.63 | 1.0001 | 0.9612 | 1.0405 | 4.05 | 12.78 | 66.49 |
| ALL | all | 30 | 6226.411 | 10000.441 | 20.63 | 1.0001 | 0.9612 | 1.0405 | 4.05 | 12.78 | 66.49 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 371.340 | 426.268 | 15.61 | 0.9978 | 0.9907 | 1.0050 | 0.93 | 2.31 | 7.06 |
| text-type1 | 1024 | 30 | 210.471 | 240.004 | 12.24 | 1.0026 | 0.9898 | 1.0157 | 1.57 | 4.16 | 14.22 |
| text-truetype | 1024 | 30 | 46.928 | 51.747 | 15.04 | 0.9962 | 0.9831 | 1.0095 | 1.69 | 4.27 | 12.45 |
| text-cff | 1024 | 30 | 70.244 | 76.530 | 17.39 | 0.9959 | 0.9775 | 1.0146 | 2.25 | 6.01 | 20.54 |
| text-type3 | 1024 | 30 | 91.317 | 101.625 | 13.24 | 0.9907 | 0.9747 | 1.0070 | 2.53 | 5.25 | 13.60 |
| cjk-vertical-rtl | 1024 | 30 | 64.657 | 73.116 | 11.35 | 0.9987 | 0.9827 | 1.0149 | 1.73 | 5.21 | 20.44 |
| image-dct | 1024 | 30 | 209.745 | 334.330 | 18.48 | 1.0062 | 0.9965 | 1.0159 | 1.59 | 3.11 | 7.28 |
| image-jpx | 1024 | 30 | 221.334 | 424.448 | 26.06 | 0.9806 | 0.9636 | 0.9979 | 3.64 | 5.65 | 20.07 |
| image-ccitt | 1024 | 30 | 83.023 | 141.440 | 39.60 | 1.0350 | 0.9933 | 1.0784 | 7.84 | 13.24 | 98.79 |
| image-jbig2 | 1024 | 30 | 809.646 | 1293.944 | 24.68 | 1.0106 | 0.9923 | 1.0292 | 2.92 | 5.88 | 21.64 |
| transparency-softmask-icc | 1024 | 30 | 308.926 | 503.684 | 22.43 | 0.9982 | 0.9844 | 1.0122 | 1.56 | 4.49 | 17.22 |
| gradient-pattern | 1024 | 30 | 8582.841 | 11830.683 | 17.68 | 1.0206 | 0.9938 | 1.0482 | 4.82 | 8.58 | 33.56 |
| long-document | 1024 | 30 | 764.293 | 832.069 | 12.40 | 0.9930 | 0.9841 | 1.0021 | 1.59 | 2.92 | 6.47 |
| encrypted | 1024 | 30 | 34.183 | 39.433 | 13.65 | 0.9923 | 0.9773 | 1.0075 | 2.27 | 4.90 | 9.90 |
| broken-repair | 1024 | 30 | 47.004 | 57.835 | 17.25 | 1.0176 | 1.0037 | 1.0316 | 3.16 | 4.42 | 19.23 |
| page-geometry | 1024 | 30 | 32.703 | 40.894 | 20.20 | 1.0176 | 0.9931 | 1.0427 | 4.27 | 7.86 | 24.52 |
| ALL | 1024 | 30 | 11978.776 | 16273.577 | 16.11 | 1.0147 | 0.9952 | 1.0346 | 3.46 | 6.26 | 24.29 |
| ALL | all | 30 | 11978.776 | 16273.577 | 16.11 | 1.0147 | 0.9952 | 1.0346 | 3.46 | 6.26 | 24.29 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 1.745 | 1.985 | 16.02 | 1.0090 | 0.9802 | 1.0386 | 3.86 | 9.33 | 26.46 |
| text-type1 | 1024 | 30 | 0.440 | 0.510 | 28.46 | 0.9939 | 0.9427 | 1.0478 | 5.73 | 17.04 | 38.64 |
| text-truetype | 1024 | 30 | 0.196 | 0.256 | 39.88 | 1.0436 | 0.9610 | 1.1333 | 13.33 | 26.59 | 183.54 |
| text-cff | 1024 | 30 | 0.238 | 0.326 | 14.97 | 0.9498 | 0.8813 | 1.0235 | 11.87 | 24.11 | 57.90 |
| text-type3 | 1024 | 30 | 0.191 | 0.274 | 16.35 | 0.9459 | 0.8729 | 1.0249 | 12.71 | 25.88 | 73.47 |
| cjk-vertical-rtl | 1024 | 30 | 0.321 | 0.419 | 30.70 | 1.0123 | 0.9510 | 1.0776 | 7.76 | 20.14 | 127.19 |
| image-dct | 1024 | 30 | 0.470 | 0.680 | 48.40 | 1.0293 | 0.9788 | 1.0824 | 8.24 | 16.21 | 49.84 |
| image-jpx | 1024 | 30 | 0.373 | 0.807 | 45.39 | 1.0758 | 0.9853 | 1.1745 | 17.45 | 28.31 | 240.18 |
| image-ccitt | 1024 | 30 | 0.204 | 0.407 | 58.97 | 1.0764 | 0.9753 | 1.1879 | 18.79 | 31.78 | 326.56 |
| image-jbig2 | 1024 | 30 | 0.840 | 1.382 | 79.43 | 1.0499 | 0.9434 | 1.1684 | 16.84 | 34.47 | 393.38 |
| transparency-softmask-icc | 1024 | 30 | 0.404 | 0.536 | 30.80 | 0.9957 | 0.9312 | 1.0646 | 6.88 | 21.59 | 142.11 |
| gradient-pattern | 1024 | 30 | 0.669 | 1.122 | 24.00 | 0.9612 | 0.9064 | 1.0194 | 9.36 | 18.94 | 45.63 |
| long-document | 1024 | 30 | 8.349 | 11.194 | 14.13 | 1.0346 | 0.9999 | 1.0705 | 7.05 | 10.99 | 32.50 |
| encrypted | 1024 | 30 | 0.569 | 0.709 | 12.38 | 0.9887 | 0.9407 | 1.0391 | 5.93 | 16.04 | 54.03 |
| broken-repair | 1024 | 30 | 0.482 | 0.802 | 65.48 | 1.0378 | 0.9198 | 1.1710 | 17.10 | 38.91 | 436.43 |
| page-geometry | 1024 | 30 | 0.185 | 0.268 | 18.74 | 1.0234 | 0.9614 | 1.0895 | 8.95 | 20.16 | 83.12 |
| ALL | 1024 | 30 | 15.904 | 22.838 | 14.53 | 1.0314 | 1.0010 | 1.0626 | 6.26 | 9.62 | 34.39 |
| ALL | all | 30 | 15.904 | 22.838 | 14.53 | 1.0314 | 1.0010 | 1.0626 | 6.26 | 9.62 | 34.39 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 0.533 | 0.643 | 8.36 | 0.9807 | 0.9408 | 1.0223 | 5.92 | 13.38 | 31.90 |
| text-type1 | 1024 | 30 | 1.429 | 1.857 | 12.67 | 1.0072 | 0.9667 | 1.0494 | 4.94 | 13.23 | 33.04 |
| text-truetype | 1024 | 30 | 0.735 | 0.886 | 58.45 | 1.0474 | 0.9567 | 1.1467 | 14.67 | 29.20 | 338.17 |
| text-cff | 1024 | 30 | 0.099 | 0.147 | 20.88 | 0.9970 | 0.9294 | 1.0696 | 7.06 | 22.65 | 58.35 |
| text-type3 | 1024 | 30 | 0.074 | 0.120 | 26.85 | 1.0096 | 0.9311 | 1.0948 | 9.48 | 26.12 | 129.24 |
| cjk-vertical-rtl | 1024 | 30 | 0.480 | 0.632 | 14.18 | 1.0003 | 0.9443 | 1.0597 | 5.97 | 18.59 | 61.93 |
| image-dct | 1024 | 30 | 4.742 | 7.435 | 33.77 | 1.0075 | 0.9734 | 1.0428 | 4.28 | 11.10 | 42.78 |
| image-jpx | 1024 | 30 | 1.666 | 2.976 | 37.35 | 1.0571 | 1.0044 | 1.1126 | 11.26 | 16.50 | 82.94 |
| image-ccitt | 1024 | 30 | 0.072 | 0.148 | 39.96 | 1.0628 | 0.9393 | 1.2025 | 20.25 | 39.81 | 219.67 |
| image-jbig2 | 1024 | 30 | 2.486 | 4.436 | 41.59 | 0.9917 | 0.9413 | 1.0449 | 5.87 | 16.83 | 47.09 |
| transparency-softmask-icc | 1024 | 30 | 0.090 | 0.124 | 16.96 | 0.9107 | 0.8421 | 0.9848 | 15.79 | 25.23 | 56.09 |
| gradient-pattern | 1024 | 30 | 0.901 | 2.456 | 53.30 | 1.0210 | 0.9390 | 1.1101 | 11.01 | 26.99 | 220.05 |
| long-document | 1024 | 30 | 10.741 | 13.936 | 17.28 | 1.0389 | 1.0128 | 1.0657 | 6.57 | 8.21 | 24.86 |
| encrypted | 1024 | 30 | 0.120 | 0.194 | 26.14 | 0.9300 | 0.8516 | 1.0155 | 14.84 | 28.38 | 116.16 |
| broken-repair | 1024 | 30 | 0.038 | 0.091 | 51.81 | 0.9760 | 0.8313 | 1.1460 | 16.87 | 51.75 | 275.89 |
| page-geometry | 1024 | 30 | 0.019 | 0.025 | 18.67 | 0.9165 | 0.8203 | 1.0239 | 17.97 | 35.73 | 75.77 |
| ALL | 1024 | 30 | 24.364 | 36.290 | 21.28 | 1.0200 | 0.9984 | 1.0421 | 4.21 | 6.90 | 24.10 |
| ALL | all | 30 | 24.364 | 36.290 | 21.28 | 1.0200 | 0.9984 | 1.0421 | 4.21 | 6.90 | 24.10 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 73.584 | 79.081 | 12.95 | 0.9990 | 0.9932 | 1.0048 | 0.68 | 1.87 | 4.50 |
| text-type1 | 1024 | 30 | 21.344 | 23.657 | 10.32 | 1.0001 | 0.9903 | 1.0099 | 0.99 | 3.16 | 6.89 |
| text-truetype | 1024 | 30 | 4.109 | 4.605 | 10.97 | 0.9857 | 0.9647 | 1.0072 | 3.53 | 6.95 | 21.60 |
| text-cff | 1024 | 30 | 17.188 | 19.234 | 13.09 | 0.9999 | 0.9873 | 1.0126 | 1.27 | 4.07 | 14.66 |
| text-type3 | 1024 | 30 | 7.828 | 9.036 | 25.05 | 1.0135 | 0.9886 | 1.0390 | 3.90 | 8.01 | 40.91 |
| cjk-vertical-rtl | 1024 | 30 | 15.725 | 17.044 | 8.83 | 0.9901 | 0.9763 | 1.0041 | 2.37 | 4.52 | 12.93 |
| image-dct | 1024 | 30 | 22.809 | 32.002 | 19.90 | 1.0026 | 0.9857 | 1.0198 | 1.98 | 5.48 | 17.56 |
| image-jpx | 1024 | 30 | 8.263 | 12.853 | 21.41 | 0.9889 | 0.9779 | 1.0001 | 2.21 | 3.62 | 9.34 |
| image-ccitt | 1024 | 30 | 5.323 | 6.025 | 22.46 | 1.0045 | 0.9705 | 1.0396 | 3.96 | 11.08 | 50.47 |
| image-jbig2 | 1024 | 30 | 18.740 | 32.850 | 24.15 | 0.9971 | 0.9823 | 1.0121 | 1.77 | 4.81 | 13.66 |
| transparency-softmask-icc | 1024 | 30 | 20.804 | 34.406 | 27.46 | 1.0045 | 0.9821 | 1.0274 | 2.74 | 7.26 | 39.88 |
| gradient-pattern | 1024 | 30 | 9.446 | 10.687 | 9.14 | 0.9864 | 0.9561 | 1.0176 | 4.39 | 10.05 | 37.59 |
| long-document | 1024 | 30 | 11.915 | 13.638 | 7.21 | 0.9946 | 0.9748 | 1.0147 | 2.52 | 6.46 | 20.16 |
| encrypted | 1024 | 30 | 8.199 | 9.156 | 9.67 | 0.9985 | 0.9801 | 1.0173 | 1.99 | 5.99 | 14.08 |
| broken-repair | 1024 | 30 | 20.479 | 22.767 | 13.20 | 1.0057 | 0.9938 | 1.0177 | 1.77 | 3.83 | 9.09 |
| page-geometry | 1024 | 30 | 8.084 | 8.939 | 18.71 | 1.0005 | 0.9766 | 1.0250 | 2.50 | 7.81 | 35.43 |
| ALL | 1024 | 30 | 273.654 | 345.376 | 11.72 | 0.9995 | 0.9953 | 1.0038 | 0.47 | 1.37 | 5.42 |
| ALL | all | 30 | 273.654 | 345.376 | 11.72 | 0.9995 | 0.9953 | 1.0038 | 0.47 | 1.37 | 5.42 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 30 | 1140.489 | 1326.370 | 14.35 | 1.0001 | 0.9959 | 1.0043 | 0.43 | 1.35 | 3.35 |
| text-type1 | 1024 | 30 | 488.537 | 570.036 | 12.65 | 1.0072 | 0.9998 | 1.0147 | 1.47 | 2.38 | 5.66 |
| text-truetype | 1024 | 30 | 107.771 | 114.575 | 14.71 | 1.0007 | 0.9900 | 1.0115 | 1.15 | 3.46 | 9.25 |
| text-cff | 1024 | 30 | 204.373 | 219.830 | 15.89 | 0.9961 | 0.9839 | 1.0084 | 1.61 | 3.96 | 12.47 |
| text-type3 | 1024 | 30 | 191.902 | 212.932 | 13.48 | 0.9956 | 0.9867 | 1.0045 | 1.33 | 2.89 | 7.19 |
| cjk-vertical-rtl | 1024 | 30 | 204.023 | 228.099 | 12.89 | 1.0051 | 0.9917 | 1.0186 | 1.86 | 4.31 | 17.66 |
| image-dct | 1024 | 30 | 498.656 | 778.331 | 19.37 | 1.0060 | 0.9978 | 1.0142 | 1.42 | 2.63 | 7.68 |
| image-jpx | 1024 | 30 | 417.408 | 697.030 | 22.25 | 0.9892 | 0.9765 | 1.0021 | 2.35 | 4.18 | 15.38 |
| image-ccitt | 1024 | 30 | 191.090 | 293.713 | 18.03 | 1.0107 | 0.9969 | 1.0247 | 2.47 | 4.44 | 22.01 |
| image-jbig2 | 1024 | 30 | 1433.208 | 2195.821 | 16.65 | 0.9958 | 0.9875 | 1.0042 | 1.25 | 2.70 | 6.22 |
| transparency-softmask-icc | 1024 | 30 | 634.689 | 914.767 | 14.96 | 0.9935 | 0.9847 | 1.0025 | 1.53 | 2.89 | 10.77 |
| gradient-pattern | 1024 | 30 | 13004.874 | 19037.078 | 18.02 | 1.0210 | 0.9920 | 1.0509 | 5.09 | 9.30 | 56.57 |
| long-document | 1024 | 30 | 1416.375 | 1645.461 | 12.37 | 0.9989 | 0.9932 | 1.0046 | 0.68 | 1.84 | 3.69 |
| encrypted | 1024 | 30 | 123.928 | 143.467 | 12.73 | 0.9945 | 0.9822 | 1.0070 | 1.78 | 4.02 | 13.97 |
| broken-repair | 1024 | 30 | 175.731 | 233.067 | 16.23 | 1.0031 | 0.9916 | 1.0148 | 1.48 | 3.73 | 14.46 |
| page-geometry | 1024 | 30 | 118.484 | 144.302 | 18.42 | 1.0010 | 0.9866 | 1.0155 | 1.55 | 4.65 | 11.22 |
| ALL | 1024 | 30 | 20386.075 | 28927.052 | 15.85 | 1.0124 | 0.9942 | 1.0310 | 3.10 | 5.85 | 31.61 |
| ALL | all | 30 | 20386.075 | 28927.052 | 15.85 | 1.0124 | 0.9942 | 1.0310 | 3.10 | 5.85 | 31.61 |

### Native `-Oz` `4096 px` (`warmup=3, rounds=20, repeat=2`)

load average (1 min) at round starts: min 1.21, median 1.68, max 6.82 over 23 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 1097.384 | 1262.961 | 5.33 | 0.9977 | 0.9835 | 1.0120 | 1.65 | 3.69 | 13.66 |
| text-type1 | 4096 | 20 | 689.412 | 778.330 | 4.84 | 1.0141 | 0.9961 | 1.0325 | 3.25 | 4.63 | 14.36 |
| text-truetype | 4096 | 20 | 170.542 | 181.308 | 3.94 | 0.9883 | 0.9599 | 1.0175 | 4.01 | 7.54 | 20.94 |
| text-cff | 4096 | 20 | 454.031 | 479.846 | 5.69 | 1.0139 | 0.9921 | 1.0362 | 3.62 | 5.63 | 22.04 |
| text-type3 | 4096 | 20 | 397.673 | 438.631 | 7.23 | 0.9912 | 0.9653 | 1.0178 | 3.47 | 6.85 | 16.34 |
| cjk-vertical-rtl | 4096 | 20 | 339.331 | 364.087 | 3.06 | 0.9977 | 0.9873 | 1.0082 | 1.27 | 2.71 | 5.81 |
| image-dct | 4096 | 20 | 342.753 | 362.273 | 2.53 | 0.9984 | 0.9889 | 1.0081 | 1.11 | 2.49 | 5.77 |
| image-jpx | 4096 | 20 | 601.821 | 653.596 | 3.91 | 1.0002 | 0.9823 | 1.0185 | 1.85 | 4.67 | 11.56 |
| image-ccitt | 4096 | 20 | 504.552 | 521.133 | 2.09 | 0.9937 | 0.9806 | 1.0070 | 1.94 | 3.43 | 9.32 |
| image-jbig2 | 4096 | 20 | 2099.128 | 2333.578 | 10.92 | 1.0053 | 0.9911 | 1.0198 | 1.98 | 3.70 | 10.51 |
| transparency-softmask-icc | 4096 | 20 | 509.880 | 575.346 | 19.98 | 0.9994 | 0.9803 | 1.0190 | 1.97 | 5.01 | 15.24 |
| gradient-pattern | 4096 | 20 | 4407.222 | 4696.222 | 3.63 | 0.9505 | 0.8892 | 1.0160 | 11.08 | 17.23 | 53.12 |
| long-document | 4096 | 20 | 1540.732 | 1664.826 | 11.54 | 0.9858 | 0.9736 | 0.9981 | 2.64 | 3.21 | 8.04 |
| encrypted | 4096 | 20 | 61.493 | 65.386 | 4.04 | 0.9962 | 0.9815 | 1.0111 | 1.85 | 3.84 | 8.12 |
| broken-repair | 4096 | 20 | 95.672 | 106.261 | 4.36 | 1.0076 | 0.9887 | 1.0269 | 2.69 | 4.90 | 12.92 |
| page-geometry | 4096 | 20 | 62.959 | 90.993 | 116.07 | 1.0157 | 0.9614 | 1.0731 | 7.31 | 14.21 | 80.39 |
| ALL | 4096 | 20 | 13495.805 | 14464.651 | 3.72 | 0.9809 | 0.9551 | 1.0075 | 4.49 | 6.91 | 26.00 |
| ALL | all | 20 | 13495.805 | 14464.651 | 3.72 | 0.9809 | 0.9551 | 1.0075 | 4.49 | 6.91 | 26.00 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 998.406 | 1072.913 | 3.93 | 0.9796 | 0.9659 | 0.9935 | 3.41 | 3.65 | 11.15 |
| text-type1 | 4096 | 20 | 631.310 | 655.555 | 2.57 | 1.0046 | 0.9909 | 1.0185 | 1.85 | 3.55 | 8.81 |
| text-truetype | 4096 | 20 | 168.325 | 243.120 | 15.14 | 1.0080 | 0.9657 | 1.0522 | 5.22 | 11.09 | 40.83 |
| text-cff | 4096 | 20 | 448.079 | 475.295 | 3.62 | 0.9961 | 0.9778 | 1.0148 | 2.22 | 4.80 | 15.00 |
| text-type3 | 4096 | 20 | 388.506 | 448.296 | 7.12 | 1.0164 | 0.9869 | 1.0468 | 4.68 | 7.62 | 31.76 |
| cjk-vertical-rtl | 4096 | 20 | 321.709 | 347.238 | 3.84 | 0.9906 | 0.9740 | 1.0074 | 2.60 | 4.36 | 10.75 |
| image-dct | 4096 | 20 | 304.487 | 326.713 | 4.91 | 1.0284 | 1.0147 | 1.0424 | 4.24 | 3.48 | 12.88 |
| image-jpx | 4096 | 20 | 593.070 | 618.319 | 2.10 | 1.0138 | 1.0023 | 1.0253 | 2.53 | 2.93 | 6.01 |
| image-ccitt | 4096 | 20 | 505.228 | 519.570 | 2.06 | 1.0101 | 0.9984 | 1.0220 | 2.20 | 3.03 | 6.12 |
| image-jbig2 | 4096 | 20 | 2040.111 | 2212.232 | 10.07 | 1.0161 | 0.9895 | 1.0434 | 4.34 | 6.86 | 33.27 |
| transparency-softmask-icc | 4096 | 20 | 475.188 | 529.334 | 7.02 | 0.9728 | 0.9236 | 1.0247 | 7.64 | 13.43 | 44.19 |
| gradient-pattern | 4096 | 20 | 4329.965 | 4942.093 | 36.76 | 0.9973 | 0.8830 | 1.1265 | 12.65 | 31.49 | 173.68 |
| long-document | 4096 | 20 | 1511.509 | 1782.042 | 17.49 | 0.9783 | 0.9337 | 1.0251 | 6.63 | 12.08 | 39.67 |
| encrypted | 4096 | 20 | 44.837 | 48.028 | 4.59 | 1.0022 | 0.9771 | 1.0280 | 2.80 | 6.56 | 18.41 |
| broken-repair | 4096 | 20 | 69.360 | 73.975 | 4.12 | 0.9929 | 0.9650 | 1.0216 | 3.50 | 7.37 | 20.44 |
| page-geometry | 4096 | 20 | 53.612 | 64.065 | 47.45 | 0.9469 | 0.8872 | 1.0107 | 11.28 | 16.85 | 48.63 |
| ALL | 4096 | 20 | 12949.197 | 14282.350 | 14.82 | 0.9944 | 0.9489 | 1.0422 | 5.11 | 12.12 | 36.29 |
| ALL | all | 20 | 12949.197 | 14282.350 | 14.82 | 0.9944 | 0.9489 | 1.0422 | 5.11 | 12.12 | 36.29 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 1.790 | 1.983 | 7.61 | 1.0109 | 0.9817 | 1.0410 | 4.10 | 7.59 | 13.34 |
| text-type1 | 4096 | 20 | 0.439 | 0.492 | 8.64 | 0.9911 | 0.9467 | 1.0376 | 5.33 | 11.85 | 22.46 |
| text-truetype | 4096 | 20 | 0.195 | 0.262 | 15.80 | 0.9796 | 0.8811 | 1.0890 | 11.89 | 27.39 | 47.84 |
| text-cff | 4096 | 20 | 0.240 | 0.286 | 11.64 | 1.0216 | 0.9698 | 1.0762 | 7.62 | 13.46 | 36.62 |
| text-type3 | 4096 | 20 | 0.192 | 0.231 | 12.74 | 0.9882 | 0.9325 | 1.0472 | 6.75 | 15.00 | 27.84 |
| cjk-vertical-rtl | 4096 | 20 | 0.329 | 0.379 | 8.41 | 0.9796 | 0.9415 | 1.0192 | 5.85 | 10.25 | 27.57 |
| image-dct | 4096 | 20 | 0.470 | 0.515 | 7.85 | 0.9957 | 0.9483 | 1.0455 | 5.17 | 12.62 | 23.74 |
| image-jpx | 4096 | 20 | 0.334 | 0.416 | 10.11 | 0.9043 | 0.8243 | 0.9921 | 17.57 | 23.96 | 50.59 |
| image-ccitt | 4096 | 20 | 0.178 | 0.211 | 11.01 | 0.9781 | 0.9213 | 1.0385 | 7.87 | 15.48 | 50.66 |
| image-jbig2 | 4096 | 20 | 0.811 | 0.994 | 9.72 | 1.0366 | 0.9822 | 1.0939 | 9.39 | 13.93 | 34.28 |
| transparency-softmask-icc | 4096 | 20 | 0.404 | 0.628 | 71.58 | 1.0689 | 0.9292 | 1.2296 | 22.96 | 36.22 | 315.14 |
| gradient-pattern | 4096 | 20 | 0.672 | 0.833 | 10.10 | 1.0388 | 0.9834 | 1.0973 | 9.73 | 14.18 | 25.68 |
| long-document | 4096 | 20 | 8.167 | 10.776 | 20.87 | 0.9816 | 0.9427 | 1.0220 | 5.73 | 10.44 | 28.76 |
| encrypted | 4096 | 20 | 0.581 | 0.665 | 8.97 | 1.0047 | 0.9605 | 1.0509 | 5.09 | 11.64 | 32.53 |
| broken-repair | 4096 | 20 | 0.502 | 0.585 | 11.48 | 0.9929 | 0.9353 | 1.0541 | 6.47 | 15.46 | 24.98 |
| page-geometry | 4096 | 20 | 0.183 | 0.241 | 13.25 | 0.9729 | 0.9022 | 1.0492 | 9.78 | 19.53 | 51.01 |
| ALL | 4096 | 20 | 15.714 | 18.238 | 11.25 | 0.9950 | 0.9725 | 1.0179 | 2.75 | 5.90 | 14.24 |
| ALL | all | 20 | 15.714 | 18.238 | 11.25 | 0.9950 | 0.9725 | 1.0179 | 2.75 | 5.90 | 14.24 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 0.532 | 0.694 | 11.95 | 0.9994 | 0.9359 | 1.0673 | 6.73 | 16.99 | 44.91 |
| text-type1 | 4096 | 20 | 1.423 | 1.635 | 7.37 | 1.0198 | 0.9726 | 1.0693 | 6.93 | 12.26 | 28.79 |
| text-truetype | 4096 | 20 | 0.772 | 1.029 | 13.22 | 0.9768 | 0.9107 | 1.0478 | 8.93 | 18.14 | 43.76 |
| text-cff | 4096 | 20 | 0.103 | 0.152 | 20.13 | 1.0800 | 0.9903 | 1.1779 | 17.79 | 22.43 | 79.16 |
| text-type3 | 4096 | 20 | 0.074 | 0.106 | 15.90 | 1.0221 | 0.9627 | 1.0851 | 8.51 | 15.48 | 43.92 |
| cjk-vertical-rtl | 4096 | 20 | 0.471 | 0.597 | 12.02 | 0.9628 | 0.8968 | 1.0337 | 10.32 | 18.38 | 41.03 |
| image-dct | 4096 | 20 | 4.746 | 5.165 | 5.25 | 0.9768 | 0.9491 | 1.0054 | 5.09 | 7.45 | 25.01 |
| image-jpx | 4096 | 20 | 1.654 | 1.949 | 9.50 | 1.0038 | 0.9661 | 1.0430 | 4.30 | 9.89 | 21.64 |
| image-ccitt | 4096 | 20 | 0.068 | 0.102 | 24.03 | 1.0484 | 0.9484 | 1.1589 | 15.89 | 25.92 | 117.04 |
| image-jbig2 | 4096 | 20 | 2.493 | 2.736 | 6.66 | 0.9588 | 0.8769 | 1.0483 | 12.31 | 23.10 | 56.66 |
| transparency-softmask-icc | 4096 | 20 | 0.097 | 0.128 | 21.91 | 1.0788 | 0.9905 | 1.1750 | 17.50 | 22.10 | 117.35 |
| gradient-pattern | 4096 | 20 | 0.980 | 1.243 | 14.79 | 1.0430 | 0.9770 | 1.1134 | 11.34 | 16.90 | 31.48 |
| long-document | 4096 | 20 | 10.775 | 13.150 | 36.09 | 1.0016 | 0.9244 | 1.0852 | 8.52 | 20.74 | 120.32 |
| encrypted | 4096 | 20 | 0.124 | 0.167 | 13.71 | 0.9962 | 0.9386 | 1.0573 | 6.14 | 15.40 | 37.18 |
| broken-repair | 4096 | 20 | 0.039 | 0.094 | 38.01 | 1.1151 | 0.9604 | 1.2946 | 29.46 | 38.61 | 167.30 |
| page-geometry | 4096 | 20 | 0.020 | 0.026 | 26.18 | 1.0635 | 0.9700 | 1.1661 | 16.61 | 23.81 | 146.56 |
| ALL | 4096 | 20 | 24.620 | 27.308 | 16.67 | 0.9968 | 0.9488 | 1.0473 | 5.12 | 12.78 | 61.06 |
| ALL | all | 20 | 24.620 | 27.308 | 16.67 | 0.9968 | 0.9488 | 1.0473 | 5.12 | 12.78 | 61.06 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 577.806 | 606.590 | 2.17 | 0.9877 | 0.9771 | 0.9984 | 2.29 | 2.79 | 9.51 |
| text-type1 | 4096 | 20 | 310.043 | 326.721 | 2.57 | 1.0070 | 0.9956 | 1.0185 | 1.85 | 2.93 | 6.50 |
| text-truetype | 4096 | 20 | 89.682 | 100.140 | 6.43 | 0.9898 | 0.9682 | 1.0118 | 3.18 | 5.70 | 14.40 |
| text-cff | 4096 | 20 | 296.826 | 312.507 | 8.14 | 1.0168 | 0.9875 | 1.0469 | 4.69 | 7.55 | 36.07 |
| text-type3 | 4096 | 20 | 109.299 | 119.420 | 4.15 | 1.0154 | 0.9982 | 1.0329 | 3.29 | 4.43 | 13.36 |
| cjk-vertical-rtl | 4096 | 20 | 204.917 | 219.390 | 2.72 | 0.9964 | 0.9875 | 1.0054 | 1.25 | 2.32 | 5.11 |
| image-dct | 4096 | 20 | 122.366 | 131.260 | 3.92 | 0.9912 | 0.9780 | 1.0045 | 2.20 | 3.45 | 7.82 |
| image-jpx | 4096 | 20 | 216.565 | 228.775 | 2.74 | 1.0035 | 0.9918 | 1.0153 | 1.53 | 3.02 | 5.20 |
| image-ccitt | 4096 | 20 | 163.660 | 172.991 | 2.61 | 1.0047 | 0.9958 | 1.0137 | 1.37 | 2.31 | 4.83 |
| image-jbig2 | 4096 | 20 | 651.668 | 696.575 | 11.98 | 1.0103 | 0.9842 | 1.0372 | 3.72 | 6.78 | 32.73 |
| transparency-softmask-icc | 4096 | 20 | 120.281 | 136.637 | 8.71 | 0.9593 | 0.8807 | 1.0448 | 11.93 | 22.10 | 61.90 |
| gradient-pattern | 4096 | 20 | 22.738 | 24.277 | 2.98 | 1.0167 | 0.9996 | 1.0340 | 3.40 | 4.38 | 8.72 |
| long-document | 4096 | 20 | 535.697 | 578.605 | 7.20 | 0.9749 | 0.9134 | 1.0407 | 8.66 | 16.87 | 51.97 |
| encrypted | 4096 | 20 | 25.623 | 26.803 | 3.48 | 0.9919 | 0.9793 | 1.0047 | 2.07 | 3.32 | 7.51 |
| broken-repair | 4096 | 20 | 56.007 | 58.216 | 2.43 | 0.9817 | 0.9691 | 0.9945 | 3.09 | 3.34 | 7.77 |
| page-geometry | 4096 | 20 | 27.904 | 35.422 | 74.47 | 0.9902 | 0.9568 | 1.0248 | 4.32 | 8.88 | 27.46 |
| ALL | 4096 | 20 | 3560.857 | 3802.949 | 3.16 | 0.9916 | 0.9762 | 1.0072 | 2.38 | 4.05 | 16.01 |
| ALL | all | 20 | 3560.857 | 3802.949 | 3.16 | 0.9916 | 0.9762 | 1.0072 | 2.38 | 4.05 | 16.01 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 5184.531 | 5693.179 | 4.40 | 0.9874 | 0.9821 | 0.9927 | 1.79 | 1.40 | 5.10 |
| text-type1 | 4096 | 20 | 2908.324 | 3059.670 | 2.72 | 1.0091 | 1.0013 | 1.0171 | 1.71 | 2.02 | 6.00 |
| text-truetype | 4096 | 20 | 789.845 | 905.656 | 5.43 | 0.9905 | 0.9719 | 1.0094 | 2.81 | 4.89 | 13.44 |
| text-cff | 4096 | 20 | 2346.750 | 2500.400 | 2.64 | 1.0042 | 0.9943 | 1.0143 | 1.43 | 2.58 | 6.01 |
| text-type3 | 4096 | 20 | 1362.905 | 1472.603 | 5.15 | 1.0080 | 0.9895 | 1.0268 | 2.68 | 4.79 | 17.28 |
| cjk-vertical-rtl | 4096 | 20 | 1728.941 | 1804.024 | 2.32 | 0.9952 | 0.9901 | 1.0004 | 0.99 | 1.34 | 2.67 |
| image-dct | 4096 | 20 | 1339.995 | 1440.331 | 2.89 | 1.0056 | 0.9976 | 1.0137 | 1.37 | 2.08 | 4.92 |
| image-jpx | 4096 | 20 | 2291.016 | 2373.074 | 2.14 | 1.0059 | 0.9952 | 1.0167 | 1.67 | 2.77 | 5.20 |
| image-ccitt | 4096 | 20 | 1821.315 | 1847.599 | 1.88 | 1.0046 | 0.9972 | 1.0120 | 1.20 | 1.91 | 5.29 |
| image-jbig2 | 4096 | 20 | 7394.051 | 7742.163 | 2.36 | 0.9971 | 0.9827 | 1.0117 | 1.73 | 3.77 | 12.32 |
| transparency-softmask-icc | 4096 | 20 | 1683.521 | 1826.699 | 4.01 | 0.9912 | 0.9777 | 1.0049 | 2.23 | 3.55 | 11.36 |
| gradient-pattern | 4096 | 20 | 8925.919 | 9481.321 | 3.85 | 0.9835 | 0.9638 | 1.0037 | 3.62 | 5.25 | 16.58 |
| long-document | 4096 | 20 | 5715.986 | 6203.292 | 4.25 | 0.9989 | 0.9873 | 1.0106 | 1.27 | 3.02 | 8.09 |
| encrypted | 4096 | 20 | 304.997 | 319.881 | 3.23 | 0.9938 | 0.9811 | 1.0067 | 1.89 | 3.33 | 8.45 |
| broken-repair | 4096 | 20 | 482.614 | 528.358 | 3.69 | 0.9909 | 0.9797 | 1.0023 | 2.03 | 2.94 | 7.76 |
| page-geometry | 4096 | 20 | 327.959 | 376.891 | 7.28 | 0.9747 | 0.9477 | 1.0025 | 5.23 | 7.27 | 25.51 |
| ALL | 4096 | 20 | 44732.259 | 46476.146 | 1.81 | 0.9949 | 0.9889 | 1.0010 | 1.11 | 1.58 | 4.51 |
| ALL | all | 20 | 44732.259 | 46476.146 | 1.81 | 0.9949 | 0.9889 | 1.0010 | 1.11 | 1.58 | 4.51 |

---

## 7. Full Per-Bucket `aa_stats.py` Outputs — Native `-O3` (`xeon-2.20ghz`, `--cpu 3`)

### Native `-O3` `256 px` (`warmup=5, rounds=30, repeat=5`)

load average (1 min) at round starts: min 2.63, median 3.95, max 6.33 over 35 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 43.453 | 86.427 | 37.78 | 1.0048 | 0.9715 | 1.0393 | 3.93 | 10.88 | 39.73 |
| text-type1 | 256 | 30 | 70.139 | 125.993 | 33.21 | 0.9971 | 0.9699 | 1.0250 | 3.01 | 8.91 | 22.99 |
| text-truetype | 256 | 30 | 10.470 | 18.417 | 33.47 | 0.9724 | 0.9371 | 1.0092 | 6.29 | 11.95 | 28.69 |
| text-cff | 256 | 30 | 8.612 | 16.882 | 39.03 | 0.9754 | 0.9130 | 1.0420 | 8.70 | 21.30 | 93.95 |
| text-type3 | 256 | 30 | 5.931 | 12.151 | 41.83 | 1.0006 | 0.9380 | 1.0673 | 6.73 | 20.80 | 68.35 |
| cjk-vertical-rtl | 256 | 30 | 10.459 | 24.220 | 47.38 | 0.9891 | 0.9298 | 1.0522 | 7.02 | 19.94 | 110.80 |
| image-dct | 256 | 30 | 92.522 | 151.030 | 33.36 | 1.0304 | 0.9913 | 1.0711 | 7.11 | 12.48 | 51.41 |
| image-jpx | 256 | 30 | 28.297 | 58.366 | 46.40 | 0.9898 | 0.9554 | 1.0254 | 4.46 | 11.40 | 44.09 |
| image-ccitt | 256 | 30 | 11.310 | 29.629 | 47.33 | 1.0649 | 1.0295 | 1.1015 | 10.15 | 10.91 | 28.78 |
| image-jbig2 | 256 | 30 | 230.060 | 444.397 | 35.33 | 0.9784 | 0.9518 | 1.0056 | 4.82 | 8.87 | 23.13 |
| transparency-softmask-icc | 256 | 30 | 10.182 | 19.484 | 35.57 | 0.9463 | 0.8898 | 1.0063 | 11.02 | 19.83 | 47.13 |
| gradient-pattern | 256 | 30 | 237.012 | 481.582 | 82.55 | 1.0720 | 0.9808 | 1.1718 | 17.18 | 28.68 | 348.84 |
| long-document | 256 | 30 | 113.253 | 200.297 | 35.57 | 1.0111 | 0.9838 | 1.0392 | 3.92 | 8.84 | 28.31 |
| encrypted | 256 | 30 | 2.623 | 10.787 | 69.23 | 1.0652 | 0.9072 | 1.2507 | 25.07 | 51.75 | 354.29 |
| broken-repair | 256 | 30 | 5.662 | 13.972 | 49.31 | 1.0025 | 0.9340 | 1.0761 | 7.61 | 22.83 | 68.94 |
| page-geometry | 256 | 30 | 1.759 | 4.026 | 40.96 | 0.8149 | 0.6738 | 0.9856 | 32.62 | 61.29 | 136.66 |
| ALL | 256 | 30 | 917.309 | 1654.691 | 37.27 | 1.0342 | 0.9817 | 1.0895 | 8.95 | 16.79 | 143.99 |
| ALL | all | 30 | 917.309 | 1654.691 | 37.27 | 1.0342 | 0.9817 | 1.0895 | 8.95 | 16.79 | 143.99 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 107.836 | 213.802 | 36.50 | 0.9796 | 0.9577 | 1.0021 | 4.23 | 7.31 | 21.00 |
| text-type1 | 256 | 30 | 134.349 | 273.122 | 37.28 | 0.9993 | 0.9821 | 1.0167 | 1.79 | 5.59 | 12.18 |
| text-truetype | 256 | 30 | 36.626 | 65.831 | 34.61 | 0.9865 | 0.9501 | 1.0244 | 4.99 | 12.15 | 42.33 |
| text-cff | 256 | 30 | 24.432 | 43.376 | 35.20 | 0.9881 | 0.9531 | 1.0244 | 4.69 | 11.62 | 22.68 |
| text-type3 | 256 | 30 | 18.433 | 29.121 | 36.87 | 0.9569 | 0.9280 | 0.9867 | 7.20 | 9.88 | 28.20 |
| cjk-vertical-rtl | 256 | 30 | 31.306 | 51.126 | 43.09 | 1.0219 | 0.9837 | 1.0615 | 6.15 | 12.26 | 52.51 |
| image-dct | 256 | 30 | 213.653 | 375.069 | 36.99 | 1.0063 | 0.9723 | 1.0415 | 4.15 | 11.07 | 29.51 |
| image-jpx | 256 | 30 | 104.781 | 207.010 | 43.40 | 1.0025 | 0.9841 | 1.0212 | 2.12 | 5.98 | 17.45 |
| image-ccitt | 256 | 30 | 28.106 | 63.152 | 38.94 | 0.9823 | 0.9568 | 1.0086 | 4.32 | 8.50 | 18.79 |
| image-jbig2 | 256 | 30 | 886.247 | 1776.500 | 36.11 | 1.0071 | 0.9833 | 1.0314 | 3.14 | 7.70 | 17.68 |
| transparency-softmask-icc | 256 | 30 | 22.524 | 44.907 | 38.25 | 0.9851 | 0.9576 | 1.0133 | 4.24 | 9.10 | 21.79 |
| gradient-pattern | 256 | 30 | 898.273 | 1763.483 | 46.66 | 0.9884 | 0.9554 | 1.0225 | 4.46 | 10.94 | 37.58 |
| long-document | 256 | 30 | 269.118 | 513.966 | 36.11 | 1.0109 | 0.9888 | 1.0336 | 3.36 | 7.13 | 25.15 |
| encrypted | 256 | 30 | 5.323 | 11.003 | 46.45 | 0.9871 | 0.9214 | 1.0575 | 7.86 | 22.19 | 67.57 |
| broken-repair | 256 | 30 | 15.535 | 33.902 | 55.21 | 1.0274 | 0.9685 | 1.0898 | 8.98 | 19.02 | 147.72 |
| page-geometry | 256 | 30 | 3.153 | 8.939 | 64.55 | 0.9233 | 0.7989 | 1.0671 | 20.11 | 46.66 | 224.43 |
| ALL | 256 | 30 | 2948.917 | 5276.781 | 34.78 | 1.0011 | 0.9837 | 1.0188 | 1.88 | 5.65 | 22.95 |
| ALL | all | 30 | 2948.917 | 5276.781 | 34.78 | 1.0011 | 0.9837 | 1.0188 | 1.88 | 5.65 | 22.95 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 1.222 | 7.926 | 134.72 | 1.2663 | 1.0285 | 1.5590 | 55.90 | 67.05 | 1703.13 |
| text-type1 | 256 | 30 | 0.301 | 1.989 | 154.43 | 1.1539 | 0.9468 | 1.4062 | 40.62 | 63.75 | 1116.97 |
| text-truetype | 256 | 30 | 0.130 | 1.826 | 227.77 | 1.2592 | 0.9675 | 1.6388 | 63.88 | 84.95 | 2701.09 |
| text-cff | 256 | 30 | 0.154 | 0.223 | 161.47 | 0.9862 | 0.7660 | 1.2697 | 26.97 | 81.45 | 1431.70 |
| text-type3 | 256 | 30 | 0.134 | 0.216 | 340.64 | 1.1795 | 0.9319 | 1.4928 | 49.28 | 75.94 | 5803.73 |
| cjk-vertical-rtl | 256 | 30 | 0.218 | 0.280 | 12.09 | 0.9636 | 0.9185 | 1.0109 | 8.15 | 15.45 | 44.57 |
| image-dct | 256 | 30 | 0.365 | 1.746 | 119.82 | 1.0863 | 0.8747 | 1.3490 | 34.90 | 69.82 | 954.17 |
| image-jpx | 256 | 30 | 0.252 | 0.324 | 18.80 | 0.8255 | 0.6764 | 1.0075 | 32.36 | 64.23 | 93.58 |
| image-ccitt | 256 | 30 | 0.118 | 0.173 | 241.46 | 1.1408 | 0.9318 | 1.3967 | 39.67 | 65.24 | 2859.43 |
| image-jbig2 | 256 | 30 | 0.562 | 3.628 | 125.88 | 1.0034 | 0.8024 | 1.2548 | 25.48 | 72.06 | 562.23 |
| transparency-softmask-icc | 256 | 30 | 0.251 | 2.878 | 169.28 | 1.1051 | 0.8018 | 1.5231 | 52.31 | 103.43 | 1514.58 |
| gradient-pattern | 256 | 30 | 0.487 | 3.391 | 131.82 | 1.1862 | 0.9633 | 1.4606 | 46.06 | 67.09 | 1007.43 |
| long-document | 256 | 30 | 6.276 | 12.088 | 35.17 | 0.9479 | 0.8776 | 1.0237 | 12.24 | 24.82 | 79.43 |
| encrypted | 256 | 30 | 0.463 | 0.623 | 20.76 | 0.9786 | 0.8643 | 1.1081 | 13.57 | 40.05 | 119.48 |
| broken-repair | 256 | 30 | 0.326 | 2.379 | 140.70 | 1.0035 | 0.7651 | 1.3163 | 31.63 | 87.45 | 1370.07 |
| page-geometry | 256 | 30 | 0.114 | 0.178 | 198.27 | 1.1527 | 0.9692 | 1.3711 | 37.11 | 55.92 | 1697.18 |
| ALL | 256 | 30 | 11.971 | 35.213 | 51.84 | 1.0595 | 0.9893 | 1.1347 | 13.47 | 22.10 | 115.00 |
| ALL | all | 30 | 11.971 | 35.213 | 51.84 | 1.0595 | 0.9893 | 1.1347 | 13.47 | 22.10 | 115.00 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 0.276 | 0.343 | 9.82 | 0.9040 | 0.7984 | 1.0237 | 20.16 | 40.06 | 88.01 |
| text-type1 | 256 | 30 | 0.839 | 1.395 | 58.34 | 0.9712 | 0.8196 | 1.1509 | 18.04 | 54.71 | 390.81 |
| text-truetype | 256 | 30 | 0.430 | 3.454 | 126.84 | 1.0309 | 0.7769 | 1.3678 | 36.78 | 91.16 | 740.65 |
| text-cff | 256 | 30 | 0.057 | 0.073 | 297.48 | 0.9397 | 0.6891 | 1.2816 | 31.09 | 100.01 | 4019.45 |
| text-type3 | 256 | 30 | 0.042 | 0.059 | 17.39 | 1.0531 | 1.0059 | 1.1027 | 10.27 | 14.81 | 42.23 |
| cjk-vertical-rtl | 256 | 30 | 0.277 | 1.418 | 145.23 | 1.0457 | 0.8196 | 1.3342 | 33.42 | 78.54 | 1034.79 |
| image-dct | 256 | 30 | 3.165 | 7.111 | 42.71 | 1.0179 | 0.9436 | 1.0982 | 9.82 | 24.46 | 88.19 |
| image-jpx | 256 | 30 | 1.006 | 4.031 | 92.22 | 0.8907 | 0.7632 | 1.0395 | 23.68 | 49.79 | 79.37 |
| image-ccitt | 256 | 30 | 0.034 | 0.055 | 23.33 | 0.8491 | 0.6462 | 1.1157 | 35.38 | 88.03 | 98.96 |
| image-jbig2 | 256 | 30 | 1.419 | 4.462 | 58.98 | 0.9916 | 0.8429 | 1.1665 | 16.65 | 52.37 | 229.20 |
| transparency-softmask-icc | 256 | 30 | 0.047 | 0.144 | 314.76 | 1.2073 | 0.9355 | 1.5580 | 55.80 | 82.22 | 5692.15 |
| gradient-pattern | 256 | 30 | 0.541 | 2.817 | 99.08 | 0.8479 | 0.6499 | 1.1062 | 35.01 | 85.71 | 631.73 |
| long-document | 256 | 30 | 6.881 | 15.080 | 49.29 | 1.0264 | 0.9646 | 1.0921 | 9.21 | 20.00 | 125.34 |
| encrypted | 256 | 30 | 0.062 | 0.087 | 16.33 | 0.9974 | 0.9523 | 1.0446 | 4.77 | 14.92 | 50.68 |
| broken-repair | 256 | 30 | 0.015 | 0.028 | 31.80 | 0.9927 | 0.9063 | 1.0875 | 9.37 | 29.38 | 82.70 |
| page-geometry | 256 | 30 | 0.008 | 0.025 | 124.90 | 1.2566 | 1.0446 | 1.5116 | 51.16 | 59.56 | 883.87 |
| ALL | 256 | 30 | 15.606 | 34.398 | 37.86 | 0.9873 | 0.9538 | 1.0219 | 4.62 | 11.12 | 31.02 |
| ALL | all | 30 | 15.606 | 34.398 | 37.86 | 0.9873 | 0.9538 | 1.0219 | 4.62 | 11.12 | 31.02 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 5.648 | 19.865 | 62.72 | 1.0042 | 0.9427 | 1.0697 | 6.97 | 20.37 | 51.45 |
| text-type1 | 256 | 30 | 0.765 | 3.902 | 98.07 | 1.0848 | 0.8918 | 1.3197 | 31.97 | 63.17 | 597.87 |
| text-truetype | 256 | 30 | 0.217 | 0.249 | 9.30 | 0.9122 | 0.7844 | 1.0609 | 21.56 | 48.66 | 92.52 |
| text-cff | 256 | 30 | 0.634 | 3.657 | 99.89 | 1.0682 | 0.8901 | 1.2818 | 28.18 | 58.78 | 550.46 |
| text-type3 | 256 | 30 | 0.267 | 0.343 | 12.89 | 1.0239 | 0.9819 | 1.0676 | 6.76 | 13.48 | 41.42 |
| cjk-vertical-rtl | 256 | 30 | 0.476 | 2.267 | 154.20 | 0.9888 | 0.7904 | 1.2370 | 23.70 | 72.19 | 1264.62 |
| image-dct | 256 | 30 | 0.579 | 3.587 | 104.42 | 1.2202 | 0.9758 | 1.5257 | 52.57 | 72.04 | 563.33 |
| image-jpx | 256 | 30 | 0.390 | 0.695 | 107.37 | 0.8483 | 0.6231 | 1.1548 | 37.69 | 99.43 | 764.11 |
| image-ccitt | 256 | 30 | 0.287 | 0.374 | 13.49 | 1.0578 | 1.0146 | 1.1028 | 10.28 | 13.44 | 55.32 |
| image-jbig2 | 256 | 30 | 1.042 | 4.074 | 86.82 | 0.9587 | 0.7460 | 1.2322 | 25.40 | 80.88 | 626.89 |
| transparency-softmask-icc | 256 | 30 | 1.120 | 4.241 | 78.74 | 0.9311 | 0.7759 | 1.1173 | 22.41 | 58.76 | 278.34 |
| gradient-pattern | 256 | 30 | 0.689 | 1.046 | 69.87 | 0.8412 | 0.6833 | 1.0355 | 31.67 | 67.00 | 356.47 |
| long-document | 256 | 30 | 0.699 | 0.820 | 70.31 | 0.9979 | 0.8738 | 1.1395 | 13.95 | 42.79 | 381.71 |
| encrypted | 256 | 30 | 0.444 | 4.041 | 157.10 | 1.1452 | 0.9170 | 1.4303 | 43.03 | 71.65 | 876.59 |
| broken-repair | 256 | 30 | 0.619 | 4.277 | 121.33 | 0.9839 | 0.7585 | 1.2763 | 27.63 | 83.88 | 869.02 |
| page-geometry | 256 | 30 | 0.464 | 3.594 | 128.14 | 1.1444 | 0.8536 | 1.5343 | 53.43 | 94.51 | 899.95 |
| ALL | 256 | 30 | 15.197 | 39.311 | 45.98 | 1.0043 | 0.9510 | 1.0605 | 6.05 | 17.57 | 57.89 |
| ALL | all | 30 | 15.197 | 39.311 | 45.98 | 1.0043 | 0.9510 | 1.0605 | 6.05 | 17.57 | 57.89 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 256 | 30 | 244.688 | 274.885 | 6.79 | 0.9892 | 0.9809 | 0.9976 | 1.91 | 2.72 | 9.64 |
| text-type1 | 256 | 30 | 216.059 | 252.815 | 8.11 | 1.0034 | 0.9902 | 1.0168 | 1.68 | 4.28 | 12.13 |
| text-truetype | 256 | 30 | 50.284 | 66.203 | 11.27 | 0.9800 | 0.9541 | 1.0067 | 4.59 | 8.64 | 32.19 |
| text-cff | 256 | 30 | 40.725 | 51.189 | 11.03 | 1.0026 | 0.9857 | 1.0199 | 1.99 | 5.50 | 16.31 |
| text-type3 | 256 | 30 | 29.269 | 39.217 | 13.82 | 0.9931 | 0.9774 | 1.0090 | 2.26 | 5.13 | 12.51 |
| cjk-vertical-rtl | 256 | 30 | 51.265 | 68.680 | 13.26 | 1.0025 | 0.9921 | 1.0130 | 1.30 | 3.35 | 11.57 |
| image-dct | 256 | 30 | 271.797 | 374.218 | 14.41 | 1.0057 | 0.9847 | 1.0270 | 2.70 | 6.78 | 20.56 |
| image-jpx | 256 | 30 | 144.185 | 197.265 | 12.18 | 0.9979 | 0.9874 | 1.0085 | 1.26 | 3.40 | 9.12 |
| image-ccitt | 256 | 30 | 47.663 | 58.720 | 10.03 | 1.0040 | 0.9889 | 1.0193 | 1.93 | 4.88 | 14.31 |
| image-jbig2 | 256 | 30 | 1034.031 | 1324.310 | 10.77 | 0.9994 | 0.9812 | 1.0179 | 1.88 | 5.92 | 17.08 |
| transparency-softmask-icc | 256 | 30 | 53.202 | 65.253 | 9.23 | 0.9961 | 0.9814 | 1.0109 | 1.86 | 4.76 | 12.74 |
| gradient-pattern | 256 | 30 | 1002.543 | 1250.018 | 8.92 | 0.9874 | 0.9731 | 1.0018 | 2.69 | 4.68 | 16.42 |
| long-document | 256 | 30 | 383.963 | 514.827 | 11.37 | 1.0024 | 0.9906 | 1.0144 | 1.44 | 3.82 | 7.53 |
| encrypted | 256 | 30 | 22.866 | 27.523 | 9.11 | 1.0110 | 0.9990 | 1.0231 | 2.31 | 3.84 | 10.13 |
| broken-repair | 256 | 30 | 36.126 | 40.147 | 6.13 | 1.0054 | 0.9935 | 1.0175 | 1.75 | 3.86 | 7.92 |
| page-geometry | 256 | 30 | 16.530 | 19.167 | 7.87 | 1.0022 | 0.9826 | 1.0223 | 2.23 | 6.40 | 16.74 |
| ALL | 256 | 30 | 3661.256 | 4393.269 | 7.05 | 0.9959 | 0.9902 | 1.0017 | 0.98 | 1.86 | 5.78 |
| ALL | all | 30 | 3661.256 | 4393.269 | 7.05 | 0.9959 | 0.9902 | 1.0017 | 0.98 | 1.86 | 5.78 |

### Native `-O3` `1024 px` (`warmup=3, rounds=20, repeat=2`)

load average (1 min) at round starts: min 1.51, median 2.12, max 3.54 over 23 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 155.349 | 193.969 | 10.71 | 1.0014 | 0.9886 | 1.0144 | 1.44 | 3.33 | 12.21 |
| text-type1 | 1024 | 20 | 98.840 | 154.088 | 30.40 | 1.0273 | 0.9780 | 1.0791 | 7.91 | 12.73 | 70.41 |
| text-truetype | 1024 | 20 | 16.959 | 23.424 | 14.46 | 0.9843 | 0.9570 | 1.0124 | 4.30 | 7.27 | 17.60 |
| text-cff | 1024 | 20 | 24.656 | 34.066 | 27.32 | 1.0157 | 0.9689 | 1.0648 | 6.48 | 12.21 | 56.71 |
| text-type3 | 1024 | 20 | 30.344 | 35.237 | 11.10 | 0.9981 | 0.9662 | 1.0310 | 3.38 | 8.39 | 18.02 |
| cjk-vertical-rtl | 1024 | 20 | 27.425 | 29.068 | 4.61 | 0.9810 | 0.9668 | 0.9954 | 3.32 | 3.77 | 7.39 |
| image-dct | 1024 | 20 | 95.191 | 116.046 | 8.93 | 0.9923 | 0.9570 | 1.0290 | 4.30 | 9.39 | 27.10 |
| image-jpx | 1024 | 20 | 80.362 | 91.715 | 12.20 | 1.0243 | 0.9833 | 1.0670 | 6.70 | 10.56 | 53.16 |
| image-ccitt | 1024 | 20 | 28.254 | 36.707 | 12.76 | 1.0216 | 0.9915 | 1.0526 | 5.26 | 7.74 | 23.38 |
| image-jbig2 | 1024 | 20 | 269.797 | 386.243 | 13.74 | 0.9751 | 0.9402 | 1.0112 | 5.98 | 9.41 | 32.34 |
| transparency-softmask-icc | 1024 | 20 | 66.196 | 79.360 | 7.21 | 1.0102 | 0.9903 | 1.0304 | 3.04 | 5.14 | 11.52 |
| gradient-pattern | 1024 | 20 | 2929.685 | 3749.682 | 9.80 | 0.9850 | 0.9523 | 1.0189 | 4.77 | 8.75 | 24.25 |
| long-document | 1024 | 20 | 216.176 | 266.104 | 14.33 | 0.9941 | 0.9722 | 1.0166 | 2.78 | 5.78 | 18.55 |
| encrypted | 1024 | 20 | 14.939 | 18.829 | 14.34 | 0.9670 | 0.9455 | 0.9889 | 5.45 | 5.80 | 12.38 |
| broken-repair | 1024 | 20 | 22.145 | 26.344 | 17.88 | 0.9890 | 0.9699 | 1.0084 | 3.01 | 5.03 | 12.68 |
| page-geometry | 1024 | 20 | 13.165 | 15.806 | 11.14 | 0.9879 | 0.9691 | 1.0071 | 3.09 | 4.97 | 13.45 |
| ALL | 1024 | 20 | 4135.985 | 4976.510 | 8.17 | 0.9881 | 0.9662 | 1.0105 | 3.38 | 5.79 | 17.04 |
| ALL | all | 20 | 4135.985 | 4976.510 | 8.17 | 0.9881 | 0.9662 | 1.0105 | 3.38 | 5.79 | 17.04 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 105.855 | 132.386 | 9.51 | 0.9970 | 0.9850 | 1.0091 | 1.50 | 3.13 | 7.53 |
| text-type1 | 1024 | 20 | 63.939 | 105.838 | 24.39 | 1.0061 | 0.9748 | 1.0384 | 3.84 | 8.18 | 36.03 |
| text-truetype | 1024 | 20 | 13.697 | 22.752 | 21.43 | 1.0141 | 0.9663 | 1.0642 | 6.42 | 12.48 | 46.18 |
| text-cff | 1024 | 20 | 22.513 | 31.964 | 13.71 | 0.9850 | 0.9658 | 1.0045 | 3.42 | 5.09 | 13.74 |
| text-type3 | 1024 | 20 | 25.556 | 31.035 | 8.63 | 0.9721 | 0.9112 | 1.0371 | 8.88 | 16.73 | 46.14 |
| cjk-vertical-rtl | 1024 | 20 | 18.855 | 20.979 | 5.18 | 1.0147 | 0.9915 | 1.0384 | 3.84 | 5.98 | 15.21 |
| image-dct | 1024 | 20 | 57.273 | 63.493 | 4.43 | 0.9819 | 0.9604 | 1.0039 | 3.96 | 5.73 | 13.56 |
| image-jpx | 1024 | 20 | 70.422 | 78.739 | 6.27 | 0.9937 | 0.9711 | 1.0169 | 2.89 | 5.96 | 13.57 |
| image-ccitt | 1024 | 20 | 17.327 | 21.434 | 10.42 | 1.0041 | 0.9752 | 1.0338 | 3.38 | 7.56 | 16.14 |
| image-jbig2 | 1024 | 20 | 248.285 | 300.037 | 11.19 | 0.9892 | 0.9728 | 1.0058 | 2.72 | 4.31 | 11.27 |
| transparency-softmask-icc | 1024 | 20 | 51.198 | 58.001 | 6.71 | 0.9832 | 0.9597 | 1.0072 | 4.03 | 6.24 | 14.21 |
| gradient-pattern | 1024 | 20 | 2901.771 | 3369.515 | 7.67 | 0.9758 | 0.9471 | 1.0054 | 5.29 | 7.72 | 22.24 |
| long-document | 1024 | 20 | 160.634 | 206.646 | 17.85 | 0.9887 | 0.9662 | 1.0117 | 3.38 | 5.94 | 15.63 |
| encrypted | 1024 | 20 | 9.571 | 12.348 | 32.18 | 1.0118 | 0.9705 | 1.0550 | 5.50 | 10.79 | 42.53 |
| broken-repair | 1024 | 20 | 14.353 | 17.628 | 12.30 | 0.9887 | 0.9615 | 1.0166 | 3.85 | 7.21 | 14.83 |
| page-geometry | 1024 | 20 | 11.392 | 12.772 | 11.37 | 0.9710 | 0.9368 | 1.0064 | 6.32 | 9.27 | 28.96 |
| ALL | 1024 | 20 | 3819.511 | 4310.167 | 6.91 | 0.9794 | 0.9572 | 1.0020 | 4.28 | 5.91 | 17.69 |
| ALL | all | 20 | 3819.511 | 4310.167 | 6.91 | 0.9794 | 0.9572 | 1.0020 | 4.28 | 5.91 | 17.69 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 1.112 | 1.495 | 12.88 | 0.9792 | 0.9274 | 1.0339 | 7.26 | 14.06 | 35.82 |
| text-type1 | 1024 | 20 | 0.300 | 0.430 | 14.69 | 0.9733 | 0.9183 | 1.0315 | 8.17 | 15.04 | 28.00 |
| text-truetype | 1024 | 20 | 0.117 | 0.172 | 19.51 | 0.9896 | 0.9258 | 1.0578 | 7.42 | 17.23 | 62.37 |
| text-cff | 1024 | 20 | 0.159 | 0.216 | 19.06 | 1.0532 | 0.9871 | 1.1237 | 12.37 | 16.77 | 51.82 |
| text-type3 | 1024 | 20 | 0.128 | 0.164 | 12.80 | 1.0222 | 0.9642 | 1.0838 | 8.38 | 15.12 | 47.10 |
| cjk-vertical-rtl | 1024 | 20 | 0.214 | 0.255 | 10.07 | 1.0083 | 0.9658 | 1.0527 | 5.27 | 11.14 | 29.23 |
| image-dct | 1024 | 20 | 0.343 | 0.397 | 9.06 | 0.9480 | 0.8844 | 1.0162 | 11.56 | 17.96 | 50.29 |
| image-jpx | 1024 | 20 | 0.237 | 0.284 | 10.42 | 1.0306 | 0.9714 | 1.0934 | 9.34 | 15.29 | 36.82 |
| image-ccitt | 1024 | 20 | 0.132 | 0.170 | 23.84 | 0.9847 | 0.8956 | 1.0827 | 10.44 | 24.53 | 92.04 |
| image-jbig2 | 1024 | 20 | 0.569 | 0.745 | 13.57 | 0.9701 | 0.9177 | 1.0254 | 8.23 | 14.35 | 27.43 |
| transparency-softmask-icc | 1024 | 20 | 0.251 | 0.348 | 18.87 | 1.0504 | 1.0021 | 1.1010 | 10.10 | 12.17 | 38.13 |
| gradient-pattern | 1024 | 20 | 0.472 | 0.554 | 13.32 | 0.9912 | 0.9352 | 1.0504 | 6.48 | 15.02 | 33.67 |
| long-document | 1024 | 20 | 4.994 | 7.335 | 15.96 | 0.9986 | 0.9354 | 1.0660 | 6.60 | 16.90 | 59.07 |
| encrypted | 1024 | 20 | 0.433 | 0.579 | 24.37 | 0.9585 | 0.9216 | 0.9968 | 7.84 | 10.15 | 22.03 |
| broken-repair | 1024 | 20 | 0.307 | 0.380 | 19.77 | 0.9819 | 0.8938 | 1.0786 | 10.62 | 24.31 | 55.79 |
| page-geometry | 1024 | 20 | 0.115 | 0.185 | 39.52 | 0.9820 | 0.8809 | 1.0948 | 11.91 | 28.12 | 150.58 |
| ALL | 1024 | 20 | 10.071 | 13.178 | 10.03 | 0.9902 | 0.9568 | 1.0247 | 4.32 | 8.86 | 27.26 |
| ALL | all | 20 | 10.071 | 13.178 | 10.03 | 0.9902 | 0.9568 | 1.0247 | 4.32 | 8.86 | 27.26 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 0.270 | 0.350 | 14.87 | 0.9472 | 0.8812 | 1.0182 | 11.88 | 18.69 | 41.02 |
| text-type1 | 1024 | 20 | 0.791 | 1.032 | 14.87 | 0.9997 | 0.9454 | 1.0572 | 5.72 | 14.46 | 35.58 |
| text-truetype | 1024 | 20 | 0.412 | 0.595 | 17.11 | 0.9926 | 0.9254 | 1.0646 | 7.46 | 18.11 | 68.67 |
| text-cff | 1024 | 20 | 0.054 | 0.225 | 295.35 | 1.2437 | 0.9163 | 1.6882 | 68.82 | 79.03 | 3195.73 |
| text-type3 | 1024 | 20 | 0.039 | 0.049 | 12.83 | 0.9394 | 0.8589 | 1.0274 | 14.11 | 23.16 | 45.48 |
| cjk-vertical-rtl | 1024 | 20 | 0.262 | 0.304 | 9.05 | 1.0113 | 0.9693 | 1.0552 | 5.52 | 10.98 | 21.24 |
| image-dct | 1024 | 20 | 2.662 | 3.129 | 7.09 | 0.9626 | 0.9195 | 1.0078 | 8.05 | 11.86 | 23.59 |
| image-jpx | 1024 | 20 | 0.942 | 1.139 | 10.62 | 0.9933 | 0.9476 | 1.0412 | 5.24 | 12.18 | 24.73 |
| image-ccitt | 1024 | 20 | 0.037 | 0.047 | 17.47 | 0.9460 | 0.8446 | 1.0595 | 15.54 | 29.31 | 66.92 |
| image-jbig2 | 1024 | 20 | 1.452 | 1.742 | 12.67 | 0.9374 | 0.8505 | 1.0331 | 14.95 | 25.15 | 63.99 |
| transparency-softmask-icc | 1024 | 20 | 0.044 | 0.061 | 16.75 | 1.0028 | 0.8336 | 1.2063 | 20.63 | 47.79 | 84.02 |
| gradient-pattern | 1024 | 20 | 0.511 | 0.683 | 12.81 | 1.0229 | 0.9644 | 1.0849 | 8.49 | 15.22 | 35.48 |
| long-document | 1024 | 20 | 6.384 | 7.448 | 8.34 | 1.0075 | 0.9649 | 1.0519 | 5.19 | 11.16 | 23.63 |
| encrypted | 1024 | 20 | 0.064 | 0.108 | 30.50 | 0.9652 | 0.8693 | 1.0717 | 13.07 | 27.07 | 56.68 |
| broken-repair | 1024 | 20 | 0.015 | 0.025 | 25.05 | 1.0733 | 0.9897 | 1.1639 | 16.39 | 20.98 | 59.14 |
| page-geometry | 1024 | 20 | 0.007 | 0.009 | 13.99 | 0.9712 | 0.8841 | 1.0670 | 11.59 | 24.32 | 45.08 |
| ALL | 1024 | 20 | 14.124 | 16.048 | 7.49 | 0.9891 | 0.9600 | 1.0192 | 4.00 | 7.74 | 18.27 |
| ALL | all | 20 | 14.124 | 16.048 | 7.49 | 0.9891 | 0.9600 | 1.0192 | 4.00 | 7.74 | 18.27 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 57.489 | 80.579 | 13.80 | 1.0092 | 0.9869 | 1.0320 | 3.20 | 5.78 | 17.24 |
| text-type1 | 1024 | 20 | 12.239 | 19.332 | 18.95 | 1.0160 | 0.9816 | 1.0516 | 5.16 | 8.91 | 43.63 |
| text-truetype | 1024 | 20 | 3.243 | 3.960 | 12.30 | 0.9981 | 0.9532 | 1.0451 | 4.68 | 11.91 | 34.24 |
| text-cff | 1024 | 20 | 12.752 | 17.532 | 15.46 | 1.0191 | 0.9980 | 1.0407 | 4.07 | 5.41 | 15.86 |
| text-type3 | 1024 | 20 | 4.505 | 5.304 | 8.75 | 1.0125 | 0.9757 | 1.0508 | 5.08 | 9.58 | 23.52 |
| cjk-vertical-rtl | 1024 | 20 | 9.094 | 10.025 | 5.89 | 1.0037 | 0.9826 | 1.0252 | 2.52 | 5.49 | 11.16 |
| image-dct | 1024 | 20 | 15.262 | 17.146 | 7.00 | 0.9924 | 0.9753 | 1.0098 | 2.47 | 4.50 | 8.53 |
| image-jpx | 1024 | 20 | 7.232 | 7.950 | 6.30 | 1.0092 | 0.9815 | 1.0378 | 3.78 | 7.22 | 13.39 |
| image-ccitt | 1024 | 20 | 3.929 | 4.742 | 9.26 | 0.9780 | 0.9524 | 1.0042 | 4.76 | 6.84 | 16.97 |
| image-jbig2 | 1024 | 20 | 11.319 | 13.959 | 9.61 | 1.0146 | 0.9859 | 1.0441 | 4.41 | 7.41 | 24.78 |
| transparency-softmask-icc | 1024 | 20 | 17.449 | 20.021 | 6.90 | 1.0218 | 0.9957 | 1.0486 | 4.86 | 6.69 | 20.97 |
| gradient-pattern | 1024 | 20 | 7.290 | 8.280 | 15.40 | 0.9904 | 0.9345 | 1.0496 | 6.55 | 15.02 | 63.48 |
| long-document | 1024 | 20 | 7.237 | 8.012 | 6.94 | 1.0055 | 0.9724 | 1.0397 | 3.97 | 8.66 | 21.68 |
| encrypted | 1024 | 20 | 6.580 | 9.567 | 21.63 | 0.9957 | 0.9685 | 1.0236 | 3.15 | 7.15 | 19.58 |
| broken-repair | 1024 | 20 | 12.335 | 15.220 | 15.34 | 0.9856 | 0.9554 | 1.0169 | 4.46 | 8.07 | 25.59 |
| page-geometry | 1024 | 20 | 8.121 | 9.506 | 14.95 | 0.9728 | 0.9450 | 1.0014 | 5.50 | 7.49 | 24.53 |
| ALL | 1024 | 20 | 201.778 | 226.020 | 7.50 | 1.0060 | 0.9962 | 1.0159 | 1.59 | 2.54 | 7.27 |
| ALL | all | 20 | 201.778 | 226.020 | 7.50 | 1.0060 | 0.9962 | 1.0159 | 1.59 | 2.54 | 7.27 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 1024 | 20 | 769.764 | 1001.640 | 11.30 | 1.0025 | 0.9956 | 1.0095 | 0.95 | 1.79 | 6.98 |
| text-type1 | 1024 | 20 | 289.640 | 443.716 | 16.83 | 0.9989 | 0.9887 | 1.0092 | 1.13 | 2.66 | 6.03 |
| text-truetype | 1024 | 20 | 62.647 | 90.595 | 14.42 | 0.9818 | 0.9588 | 1.0053 | 4.12 | 6.13 | 13.93 |
| text-cff | 1024 | 20 | 138.477 | 180.513 | 12.87 | 1.0074 | 0.9910 | 1.0240 | 2.40 | 4.24 | 17.07 |
| text-type3 | 1024 | 20 | 102.481 | 117.837 | 7.01 | 0.9974 | 0.9740 | 1.0213 | 2.60 | 6.14 | 15.26 |
| cjk-vertical-rtl | 1024 | 20 | 134.277 | 147.253 | 4.56 | 1.0013 | 0.9885 | 1.0141 | 1.41 | 3.30 | 9.33 |
| image-dct | 1024 | 20 | 289.973 | 340.650 | 7.68 | 0.9981 | 0.9756 | 1.0211 | 2.44 | 5.90 | 21.80 |
| image-jpx | 1024 | 20 | 227.692 | 252.456 | 5.65 | 0.9988 | 0.9790 | 1.0190 | 2.10 | 5.18 | 10.86 |
| image-ccitt | 1024 | 20 | 96.701 | 126.553 | 12.71 | 1.0015 | 0.9844 | 1.0188 | 1.88 | 4.44 | 14.90 |
| image-jbig2 | 1024 | 20 | 711.109 | 834.905 | 11.68 | 0.9865 | 0.9674 | 1.0059 | 3.26 | 5.05 | 17.39 |
| transparency-softmask-icc | 1024 | 20 | 268.906 | 306.997 | 8.57 | 1.0035 | 0.9883 | 1.0188 | 1.88 | 3.93 | 10.75 |
| gradient-pattern | 1024 | 20 | 5952.836 | 6907.568 | 7.78 | 0.9809 | 0.9561 | 1.0063 | 4.39 | 6.61 | 19.78 |
| long-document | 1024 | 20 | 587.057 | 755.180 | 15.27 | 1.0007 | 0.9793 | 1.0225 | 2.25 | 5.59 | 22.83 |
| encrypted | 1024 | 20 | 88.038 | 119.776 | 20.46 | 0.9915 | 0.9776 | 1.0057 | 2.24 | 3.67 | 6.69 |
| broken-repair | 1024 | 20 | 124.517 | 159.173 | 13.80 | 0.9917 | 0.9774 | 1.0062 | 2.26 | 3.75 | 8.84 |
| page-geometry | 1024 | 20 | 88.860 | 105.784 | 10.65 | 0.9778 | 0.9618 | 0.9941 | 3.82 | 4.27 | 11.61 |
| ALL | 1024 | 20 | 10170.545 | 11037.878 | 6.46 | 0.9871 | 0.9721 | 1.0024 | 2.79 | 3.96 | 11.88 |
| ALL | all | 20 | 10170.545 | 11037.878 | 6.46 | 0.9871 | 0.9721 | 1.0024 | 2.79 | 3.96 | 11.88 |

### Native `-O3` `4096 px` (`warmup=3, rounds=20, repeat=2`)

load average (1 min) at round starts: min 1.24, median 1.89, max 5.40 over 23 rounds

### Render, cold (iteration 0; sum over the bucket's pages, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 783.993 | 923.089 | 33.21 | 0.9824 | 0.9660 | 0.9991 | 3.40 | 4.36 | 14.71 |
| text-type1 | 4096 | 20 | 473.749 | 620.610 | 39.93 | 0.9827 | 0.9663 | 0.9994 | 3.37 | 4.36 | 14.45 |
| text-truetype | 4096 | 20 | 118.617 | 139.651 | 32.11 | 1.0467 | 0.9712 | 1.1281 | 12.81 | 19.36 | 129.83 |
| text-cff | 4096 | 20 | 339.001 | 469.757 | 12.84 | 1.0321 | 0.9918 | 1.0740 | 7.40 | 10.30 | 53.31 |
| text-type3 | 4096 | 20 | 262.522 | 298.523 | 12.19 | 1.0137 | 0.9900 | 1.0378 | 3.78 | 6.10 | 19.86 |
| cjk-vertical-rtl | 4096 | 20 | 252.125 | 278.791 | 17.79 | 1.0041 | 0.9919 | 1.0165 | 1.65 | 3.17 | 6.76 |
| image-dct | 4096 | 20 | 226.812 | 280.120 | 9.51 | 1.0172 | 0.9948 | 1.0402 | 4.02 | 5.77 | 25.83 |
| image-jpx | 4096 | 20 | 348.376 | 449.112 | 11.09 | 1.0276 | 1.0123 | 1.0431 | 4.31 | 3.87 | 14.59 |
| image-ccitt | 4096 | 20 | 235.575 | 289.554 | 9.64 | 1.0102 | 0.9941 | 1.0266 | 2.66 | 4.16 | 11.17 |
| image-jbig2 | 4096 | 20 | 1206.601 | 1535.980 | 11.94 | 0.9988 | 0.9846 | 1.0132 | 1.54 | 3.70 | 10.18 |
| transparency-softmask-icc | 4096 | 20 | 224.102 | 290.611 | 18.32 | 0.9777 | 0.9324 | 1.0251 | 6.76 | 12.26 | 32.98 |
| gradient-pattern | 4096 | 20 | 3024.917 | 4558.000 | 20.84 | 0.9950 | 0.9694 | 1.0214 | 3.06 | 6.76 | 13.01 |
| long-document | 4096 | 20 | 870.813 | 1249.472 | 18.93 | 0.9613 | 0.9286 | 0.9951 | 7.14 | 8.95 | 24.74 |
| encrypted | 4096 | 20 | 47.870 | 78.097 | 41.93 | 1.0166 | 0.9866 | 1.0476 | 4.76 | 7.75 | 29.16 |
| broken-repair | 4096 | 20 | 74.288 | 92.857 | 26.60 | 1.0094 | 0.9968 | 1.0221 | 2.21 | 3.24 | 7.49 |
| page-geometry | 4096 | 20 | 46.705 | 64.493 | 34.77 | 1.0234 | 0.9940 | 1.0537 | 5.37 | 7.55 | 36.88 |
| ALL | 4096 | 20 | 8635.677 | 13523.142 | 17.33 | 0.9935 | 0.9792 | 1.0079 | 2.08 | 3.74 | 11.14 |
| ALL | all | 20 | 8635.677 | 13523.142 | 17.33 | 0.9935 | 0.9792 | 1.0079 | 2.08 | 3.74 | 11.14 |

### Render, steady state (iterations 1..; sum over the bucket's pages and iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 695.770 | 814.927 | 31.68 | 0.9884 | 0.9734 | 1.0037 | 2.66 | 3.96 | 10.63 |
| text-type1 | 4096 | 20 | 421.281 | 584.948 | 35.67 | 0.9981 | 0.9769 | 1.0197 | 2.31 | 5.55 | 16.09 |
| text-truetype | 4096 | 20 | 120.180 | 161.938 | 15.65 | 1.0221 | 0.9817 | 1.0641 | 6.41 | 10.43 | 38.88 |
| text-cff | 4096 | 20 | 334.383 | 362.762 | 4.53 | 0.9832 | 0.9595 | 1.0076 | 4.05 | 6.33 | 16.25 |
| text-type3 | 4096 | 20 | 248.946 | 292.617 | 11.08 | 1.0042 | 0.9707 | 1.0389 | 3.89 | 8.77 | 22.56 |
| cjk-vertical-rtl | 4096 | 20 | 235.373 | 256.267 | 9.10 | 0.9813 | 0.9586 | 1.0046 | 4.14 | 6.07 | 20.27 |
| image-dct | 4096 | 20 | 185.052 | 214.725 | 6.94 | 1.0109 | 0.9909 | 1.0314 | 3.14 | 5.18 | 17.43 |
| image-jpx | 4096 | 20 | 343.382 | 414.963 | 9.35 | 0.9856 | 0.9534 | 1.0190 | 4.66 | 8.60 | 29.17 |
| image-ccitt | 4096 | 20 | 236.415 | 324.991 | 12.38 | 1.0188 | 0.9967 | 1.0415 | 4.15 | 5.69 | 18.75 |
| image-jbig2 | 4096 | 20 | 1167.275 | 2228.529 | 29.53 | 1.0392 | 0.9825 | 1.0992 | 9.92 | 14.51 | 63.04 |
| transparency-softmask-icc | 4096 | 20 | 184.182 | 241.792 | 17.05 | 0.9688 | 0.9360 | 1.0027 | 6.40 | 8.89 | 27.33 |
| gradient-pattern | 4096 | 20 | 3015.213 | 4404.808 | 29.77 | 1.0235 | 0.9923 | 1.0556 | 5.56 | 7.99 | 26.71 |
| long-document | 4096 | 20 | 841.821 | 1277.265 | 30.18 | 1.0083 | 0.9827 | 1.0346 | 3.46 | 6.67 | 18.97 |
| encrypted | 4096 | 20 | 30.457 | 37.384 | 29.60 | 0.9913 | 0.9732 | 1.0098 | 2.68 | 4.77 | 11.73 |
| broken-repair | 4096 | 20 | 47.368 | 57.583 | 17.51 | 0.9821 | 0.9482 | 1.0172 | 5.18 | 9.08 | 23.32 |
| page-geometry | 4096 | 20 | 37.797 | 55.768 | 22.96 | 1.0157 | 0.9890 | 1.0432 | 4.32 | 6.91 | 20.74 |
| ALL | 4096 | 20 | 8186.703 | 13049.846 | 22.33 | 1.0119 | 0.9992 | 1.0248 | 2.48 | 3.27 | 9.22 |
| ALL | all | 20 | 8186.703 | 13049.846 | 22.33 | 1.0119 | 0.9992 | 1.0248 | 2.48 | 3.27 | 9.22 |

### Open (sum over the bucket's documents, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 1.160 | 1.413 | 37.07 | 1.0348 | 1.0006 | 1.0701 | 7.01 | 8.68 | 26.79 |
| text-type1 | 4096 | 20 | 0.302 | 0.359 | 12.45 | 0.9416 | 0.8458 | 1.0482 | 15.42 | 27.74 | 66.38 |
| text-truetype | 4096 | 20 | 0.117 | 0.163 | 15.17 | 0.9867 | 0.8866 | 1.0981 | 11.34 | 27.67 | 58.10 |
| text-cff | 4096 | 20 | 0.154 | 0.215 | 17.64 | 0.9530 | 0.8729 | 1.0405 | 12.71 | 22.71 | 50.13 |
| text-type3 | 4096 | 20 | 0.128 | 0.245 | 29.45 | 1.0026 | 0.9001 | 1.1168 | 11.68 | 27.91 | 104.10 |
| cjk-vertical-rtl | 4096 | 20 | 0.225 | 0.280 | 12.87 | 0.9826 | 0.8877 | 1.0876 | 11.23 | 26.27 | 62.03 |
| image-dct | 4096 | 20 | 0.346 | 0.537 | 22.63 | 0.9740 | 0.8868 | 1.0697 | 11.32 | 24.25 | 102.86 |
| image-jpx | 4096 | 20 | 0.238 | 0.363 | 104.06 | 1.0790 | 0.9080 | 1.2821 | 28.21 | 44.62 | 574.56 |
| image-ccitt | 4096 | 20 | 0.134 | 0.233 | 83.33 | 1.0600 | 0.8873 | 1.2663 | 26.63 | 46.00 | 391.28 |
| image-jbig2 | 4096 | 20 | 0.574 | 0.821 | 16.00 | 0.9897 | 0.9386 | 1.0436 | 6.14 | 13.72 | 21.00 |
| transparency-softmask-icc | 4096 | 20 | 0.250 | 0.319 | 11.50 | 0.9632 | 0.9094 | 1.0202 | 9.06 | 14.88 | 39.14 |
| gradient-pattern | 4096 | 20 | 0.466 | 0.593 | 16.10 | 0.9828 | 0.9127 | 1.0583 | 8.73 | 19.15 | 74.19 |
| long-document | 4096 | 20 | 5.046 | 6.797 | 26.06 | 0.9911 | 0.9389 | 1.0463 | 6.11 | 14.01 | 33.91 |
| encrypted | 4096 | 20 | 0.438 | 0.610 | 42.49 | 1.0267 | 0.9811 | 1.0744 | 7.44 | 11.75 | 30.77 |
| broken-repair | 4096 | 20 | 0.324 | 0.410 | 18.30 | 0.9509 | 0.8885 | 1.0178 | 11.15 | 17.57 | 48.63 |
| page-geometry | 4096 | 20 | 0.112 | 0.152 | 35.58 | 0.9310 | 0.8728 | 0.9931 | 12.72 | 16.71 | 41.27 |
| ALL | 4096 | 20 | 10.213 | 15.041 | 18.84 | 0.9972 | 0.9607 | 1.0351 | 3.93 | 9.65 | 26.92 |
| ALL | all | 20 | 10.213 | 15.041 | 18.84 | 0.9972 | 0.9607 | 1.0351 | 3.93 | 9.65 | 26.92 |

### Copy of the document into the worker (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 0.274 | 0.466 | 31.26 | 1.0148 | 0.9305 | 1.1068 | 10.68 | 22.45 | 53.39 |
| text-type1 | 4096 | 20 | 0.779 | 1.038 | 31.39 | 0.9723 | 0.9064 | 1.0430 | 9.36 | 18.15 | 43.45 |
| text-truetype | 4096 | 20 | 0.410 | 0.544 | 13.21 | 1.0331 | 0.9687 | 1.1018 | 10.18 | 16.64 | 52.32 |
| text-cff | 4096 | 20 | 0.053 | 0.061 | 10.91 | 0.9330 | 0.8559 | 1.0170 | 14.41 | 22.30 | 55.14 |
| text-type3 | 4096 | 20 | 0.041 | 0.069 | 27.25 | 1.0718 | 0.9789 | 1.1734 | 17.34 | 23.44 | 94.89 |
| cjk-vertical-rtl | 4096 | 20 | 0.270 | 0.314 | 9.11 | 0.9140 | 0.7346 | 1.1373 | 26.54 | 56.52 | 91.25 |
| image-dct | 4096 | 20 | 2.749 | 2.894 | 4.45 | 0.9769 | 0.9516 | 1.0028 | 4.84 | 6.77 | 13.01 |
| image-jpx | 4096 | 20 | 0.988 | 1.136 | 9.20 | 1.0190 | 0.9702 | 1.0702 | 7.02 | 12.69 | 23.18 |
| image-ccitt | 4096 | 20 | 0.034 | 0.052 | 25.76 | 0.9449 | 0.8099 | 1.1024 | 19.01 | 39.87 | 132.60 |
| image-jbig2 | 4096 | 20 | 1.367 | 1.748 | 11.78 | 0.9676 | 0.9072 | 1.0320 | 9.28 | 16.68 | 40.84 |
| transparency-softmask-icc | 4096 | 20 | 0.043 | 0.052 | 10.92 | 0.9327 | 0.8396 | 1.0362 | 16.04 | 27.21 | 62.58 |
| gradient-pattern | 4096 | 20 | 0.526 | 0.766 | 20.19 | 0.9627 | 0.8813 | 1.0516 | 11.87 | 22.85 | 55.50 |
| long-document | 4096 | 20 | 6.372 | 7.518 | 28.13 | 0.9896 | 0.9661 | 1.0137 | 3.39 | 6.21 | 14.34 |
| encrypted | 4096 | 20 | 0.063 | 0.122 | 30.41 | 1.0265 | 0.9049 | 1.1644 | 16.44 | 32.61 | 128.55 |
| broken-repair | 4096 | 20 | 0.015 | 0.036 | 40.22 | 0.9423 | 0.7718 | 1.1503 | 22.82 | 51.60 | 126.19 |
| page-geometry | 4096 | 20 | 0.007 | 0.010 | 71.72 | 0.9948 | 0.9125 | 1.0845 | 8.75 | 22.32 | 44.23 |
| ALL | 4096 | 20 | 14.077 | 17.199 | 14.48 | 0.9780 | 0.9506 | 1.0062 | 4.94 | 7.35 | 21.44 |
| ALL | all | 20 | 14.077 | 17.199 | 14.48 | 0.9780 | 0.9506 | 1.0062 | 4.94 | 7.35 | 21.44 |

### Copy of the frames out of the worker (all iterations, per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 582.062 | 674.464 | 34.43 | 1.0087 | 0.9880 | 1.0299 | 2.99 | 5.36 | 24.48 |
| text-type1 | 4096 | 20 | 311.138 | 389.600 | 17.95 | 0.9923 | 0.9759 | 1.0090 | 2.41 | 4.31 | 13.73 |
| text-truetype | 4096 | 20 | 91.511 | 102.320 | 7.78 | 1.0060 | 0.9634 | 1.0505 | 5.05 | 11.19 | 43.93 |
| text-cff | 4096 | 20 | 295.383 | 331.721 | 6.09 | 0.9914 | 0.9721 | 1.0111 | 2.79 | 5.08 | 18.17 |
| text-type3 | 4096 | 20 | 111.394 | 121.002 | 9.29 | 1.0142 | 0.9884 | 1.0408 | 4.08 | 6.68 | 26.47 |
| cjk-vertical-rtl | 4096 | 20 | 208.794 | 234.026 | 13.41 | 1.0108 | 0.9925 | 1.0293 | 2.93 | 4.71 | 12.51 |
| image-dct | 4096 | 20 | 123.691 | 140.700 | 4.74 | 0.9975 | 0.9847 | 1.0105 | 1.53 | 3.34 | 5.63 |
| image-jpx | 4096 | 20 | 220.982 | 254.271 | 6.05 | 0.9769 | 0.9500 | 1.0046 | 5.00 | 7.22 | 22.98 |
| image-ccitt | 4096 | 20 | 168.513 | 191.568 | 6.45 | 1.0102 | 0.9977 | 1.0228 | 2.28 | 3.22 | 6.22 |
| image-jbig2 | 4096 | 20 | 671.901 | 1091.807 | 20.52 | 1.0254 | 0.9930 | 1.0588 | 5.88 | 8.30 | 34.38 |
| transparency-softmask-icc | 4096 | 20 | 116.470 | 148.425 | 16.22 | 0.9570 | 0.8945 | 1.0238 | 10.55 | 17.47 | 41.75 |
| gradient-pattern | 4096 | 20 | 22.770 | 37.033 | 27.65 | 1.0183 | 0.9799 | 1.0581 | 5.81 | 9.93 | 43.94 |
| long-document | 4096 | 20 | 543.293 | 713.894 | 16.15 | 0.9743 | 0.9535 | 0.9955 | 4.65 | 5.57 | 15.40 |
| encrypted | 4096 | 20 | 26.111 | 31.638 | 26.57 | 0.9914 | 0.9773 | 1.0057 | 2.27 | 3.70 | 10.61 |
| broken-repair | 4096 | 20 | 58.185 | 92.116 | 32.49 | 1.0453 | 1.0043 | 1.0881 | 8.81 | 10.36 | 52.09 |
| page-geometry | 4096 | 20 | 28.112 | 35.573 | 23.53 | 0.9988 | 0.9767 | 1.0213 | 2.33 | 5.78 | 16.05 |
| ALL | 4096 | 20 | 3604.115 | 5158.080 | 14.27 | 0.9998 | 0.9910 | 1.0088 | 0.90 | 2.30 | 8.03 |
| ALL | all | 20 | 3604.115 | 5158.080 | 14.27 | 0.9998 | 0.9910 | 1.0088 | 0.90 | 2.30 | 8.03 |

### Process CPU time, user + system, whole process including start-up (per round)

| bucket | px | n | total p50 ms | total p95 ms | CV % | ratio A/B | LB95 | UB95 | eps % | pair sd % | worst pair % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| vector | 4096 | 20 | 4602.845 | 5582.680 | 27.41 | 0.9963 | 0.9869 | 1.0058 | 1.31 | 2.45 | 6.74 |
| text-type1 | 4096 | 20 | 2478.113 | 3361.606 | 22.03 | 0.9893 | 0.9724 | 1.0066 | 2.76 | 4.47 | 14.77 |
| text-truetype | 4096 | 20 | 693.153 | 953.472 | 14.76 | 1.0371 | 0.9900 | 1.0865 | 8.65 | 12.03 | 49.72 |
| text-cff | 4096 | 20 | 2114.353 | 2431.003 | 8.39 | 1.0051 | 0.9919 | 1.0184 | 1.84 | 3.42 | 11.79 |
| text-type3 | 4096 | 20 | 1076.083 | 1165.418 | 9.07 | 1.0007 | 0.9795 | 1.0223 | 2.23 | 5.52 | 17.48 |
| cjk-vertical-rtl | 4096 | 20 | 1551.591 | 1663.858 | 9.49 | 1.0050 | 0.9961 | 1.0141 | 1.41 | 2.32 | 5.69 |
| image-dct | 4096 | 20 | 1111.369 | 1363.336 | 9.32 | 1.0157 | 0.9997 | 1.0320 | 3.20 | 4.11 | 13.06 |
| image-jpx | 4096 | 20 | 1774.230 | 2313.936 | 11.19 | 1.0009 | 0.9874 | 1.0145 | 1.45 | 3.50 | 11.36 |
| image-ccitt | 4096 | 20 | 1285.465 | 1717.861 | 11.96 | 1.0057 | 0.9986 | 1.0128 | 1.28 | 1.82 | 3.57 |
| image-jbig2 | 4096 | 20 | 5605.634 | 7468.125 | 15.12 | 1.0023 | 0.9909 | 1.0139 | 1.39 | 2.96 | 8.54 |
| transparency-softmask-icc | 4096 | 20 | 1085.756 | 1455.028 | 16.30 | 0.9689 | 0.9256 | 1.0143 | 7.44 | 11.83 | 31.27 |
| gradient-pattern | 4096 | 20 | 6213.399 | 8975.970 | 23.83 | 1.0100 | 0.9958 | 1.0244 | 2.44 | 3.66 | 11.88 |
| long-document | 4096 | 20 | 4348.900 | 5963.874 | 18.88 | 0.9730 | 0.9512 | 0.9953 | 4.88 | 5.86 | 18.65 |
| encrypted | 4096 | 20 | 278.921 | 418.775 | 31.26 | 0.9968 | 0.9832 | 1.0106 | 1.68 | 3.55 | 7.66 |
| broken-repair | 4096 | 20 | 443.126 | 628.606 | 26.09 | 1.0108 | 0.9874 | 1.0347 | 3.47 | 6.04 | 19.72 |
| page-geometry | 4096 | 20 | 297.729 | 418.747 | 28.78 | 1.0164 | 1.0022 | 1.0308 | 3.08 | 3.64 | 10.39 |
| ALL | 4096 | 20 | 35371.797 | 51891.954 | 15.53 | 0.9979 | 0.9931 | 1.0027 | 0.69 | 1.24 | 3.42 |
| ALL | all | 20 | 35371.797 | 51891.954 | 15.53 | 0.9979 | 0.9931 | 1.0027 | 0.69 | 1.24 | 3.42 |
