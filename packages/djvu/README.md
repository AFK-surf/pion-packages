# `djvu`

Pure-Pion MIT clean-room DjVu v3 decoder covering both bilevel and colour/compound pages
(container, bundled/indirect directory, `INCL`/`FORM:DJVI` shared dictionaries, `INFO`,
Z'-Coder, BZZ block-sorting decompressor, JB2 bilevel masks, IW44 colour/grayscale wavelets,
`FGbz` foreground palettes, three-layer page composition, gamma correction, and orientation
rotation).

## Features

- Zero external dependencies and zero `World` usage. `Document::open` snapshots mutable
  input, and `Document::open_indirect` snapshots the component buffers used for deferred
  decoding. `Document::open_immutable` shares a caller's `ImmBytes` without a book-sized
  copy. Callers with a uniquely owned file buffer can transfer it via `Bytes::take_imm()`.
- Deterministic pure-Pion arithmetic — byte-identical output across native and Wasm32
  targets (dev and `--release`).
- Pre-allocation resource bounds (`Limits`) with 64-bit pixel-area overflow protection and
  zero panics across all negative and mutation inputs.
- Container (`AT&T` preamble + IFF85 chunks) and multi-page directory (`DIRM` bundled &
  indirect, `INCL` / `FORM:DJVI` with cycle rejection and depth limit).
- Adaptive binary arithmetic decoder (Z'-Coder) with deterministic generated state table
  (`tools/gen_zp_table.py --check`), both pass-through variants (`BZZ` and `WAVELET`), and
  21-byte `0xFF` tail-padding enforcement.
- General-purpose block-sorting decompressor (`BZZ`).
- JB2 mask and shape dictionary decoder (`Sjbz` / `Djbz`) with per-blit pixel index tracking
  (D5: later blit wins on overlapping palette blits).
- IW44 wavelet decoder (`BG44` / `FG44`) supporting grayscale and colour modes, progressive
  multi-chunk slice accumulation, chrominance delay, full- and half-resolution chrominance,
  fresh-coefficient bias, short-row inverse lifting, and `minor < 2` rejection (`Unsupported`).
- Foreground colour palette (`FGbz` version 0) with BZZ-compressed per-blit index tables and
  bilevel fallback when a usable colour pair is absent.
- Three-layer composition (`Photo`, `Compound`, `Bilevel`, `Blank`) with 1/16-step bilinear
  background upsampling, nearest-sample `FG44` foreground, gamma LUT (`gamma_x10`), and
  display orientation rotation (`1`/`6`/`2`/`5`).

## Verification Coverage

- **21/21** M1 positive fixtures + **21/21** M2 positive fixtures (`page_info`, `decode_page_mask`,
  and `decode_page_rgba` byte-exact SHA-256 against `fixtures/fixtures_manifest.json`).
- **53/53** negative fixtures (37 M1 + 16 M2) + **10/10** BZZ unit vectors.
- **3,121** fixed-seed byte-mutation cases + M1 & M2 adversarial regression tests.
- Native and Wasm32 (dev & `--release`) full test suite + `wasm_smoke` byte-identical check.

## Benchmark

`sh packages/djvu/bench/run_bench.sh` renders the pages of `bench/inputs/mixed_5p.djvu` to PPM
against an installed reference renderer and stops on the first run whose stdout SHA-256
differs. Set `DJVU_BASELINE` to a benchmark driver built at the baseline revision to
interleave before and after runs with the reference. `bench/gen_inputs.py` writes that file from pages it draws itself. The numbers below
come from [docs/data/djvu_bench.json](../../docs/data/djvu_bench.json); the cross-package
index is [BENCHMARKS.md](../../BENCHMARKS.md).

<!-- docs:begin:djvu -->
Intel Xeon Platinum 8581C, Debian 13, Linux 6.12.122 x86_64, all runs pinned to one logical CPU. The reference is ddjvu (Debian djvulibre-bin 3.5.28-2.2), an installed command-line program run as a black box. Pion before is commit `7ef42ad3`. Pion after uses decoder tree `6334aaca` and driver tree `276d2283`. Both Pion builds use `pionc build --release` at `3ce68b25`.
Each run is one process that decodes the page once (`all`: every page in order) from `mixed_5p.djvu` (243,766 bytes) and writes PPM RGB24 to stdout; 1 warmup and 11 interleaved rounds. All three write the same bytes in every case; MB/s counts those bytes.

| Case | Page | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs reference |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `bilevel_text_2480x3508` | 1 | Reference | 90.305 | 66.550 | 99.307 | 289 | 40.12 | 1.00x |
| `bilevel_text_2480x3508` | 1 | Pion before | 212.007 | 172.396 | 238.231 | 123 | 65.03 | 0.43x |
| `bilevel_text_2480x3508` | 1 | Pion | 224.503 | 172.442 | 254.149 | 116 | 64.77 | 0.40x |
| `photo_color_1600x1200` | 2 | Reference | 88.684 | 84.760 | 99.713 | 65 | 24.38 | 1.00x |
| `photo_color_1600x1200` | 2 | Pion before | 280.488 | 263.433 | 344.598 | 21 | 57.12 | 0.32x |
| `photo_color_1600x1200` | 2 | Pion | 136.585 | 117.499 | 187.131 | 42 | 36.39 | 0.65x |
| `compound_fg44_1654x2339` | 3 | Reference | 87.860 | 76.608 | 109.891 | 132 | 30.62 | 1.00x |
| `compound_fg44_1654x2339` | 3 | Pion before | 177.658 | 158.375 | 198.411 | 65 | 33.96 | 0.49x |
| `compound_fg44_1654x2339` | 3 | Pion | 143.141 | 116.492 | 159.901 | 81 | 34.09 | 0.61x |
| `compound_fgbz_1240x1754` | 4 | Reference | 42.607 | 35.263 | 48.962 | 153 | 19.41 | 1.00x |
| `compound_fgbz_1240x1754` | 4 | Pion before | 51.957 | 45.058 | 59.342 | 126 | 20.12 | 0.82x |
| `compound_fgbz_1240x1754` | 4 | Pion | 54.554 | 43.556 | 68.244 | 120 | 19.77 | 0.78x |
| `photo_gray_1024x1024` | 5 | Reference | 35.888 | 32.240 | 46.076 | 88 | 13.19 | 1.00x |
| `photo_gray_1024x1024` | 5 | Pion before | 83.828 | 73.553 | 101.980 | 38 | 14.21 | 0.43x |
| `photo_gray_1024x1024` | 5 | Pion | 48.120 | 40.241 | 60.563 | 65 | 10.26 | 0.75x |
| `all_pages_5` | all | Reference | 342.785 | 277.776 | 374.788 | 155 | 39.99 | 1.00x |
| `all_pages_5` | all | Pion before | 961.690 | 802.715 | 1041.845 | 55 | 65.08 | 0.36x |
| `all_pages_5` | all | Pion | 627.496 | 522.534 | 767.130 | 85 | 64.83 | 0.55x |

| Case | Change in Pion median time | Change in Pion MB/s | Change in Pion peak RSS |
| --- | ---: | ---: | ---: |
| `bilevel_text_2480x3508` | +5.9% | -5.6% | -0.4% |
| `photo_color_1600x1200` | -51.3% | +105.4% | -36.3% |
| `compound_fg44_1654x2339` | -19.4% | +24.1% | +0.4% |
| `compound_fgbz_1240x1754` | +5.0% | -4.8% | -1.7% |
| `photo_gray_1024x1024` | -42.6% | +74.2% | -27.8% |
| `all_pages_5` | -34.8% | +53.3% | -0.4% |

Pion is behind in 6 of 6 cases. Not pinned, the same run gave 0.40x to 0.77x.

Pages: 1, 2480x3508 bilevel text at 300 dpi (`Sjbz`); 2, 1600x1200 colour picture in three wavelet chunks (`BG44`); 3, 1654x2339 text mask over a 1/3 wavelet background with a 1/12 wavelet foreground (`Sjbz` + `FG44` + `BG44`); 4, 1240x1754 text in six palette colours over a 1/12 background (`Sjbz` + `FGbz` + `BG44`); 5, 1024x1024 gray picture in three wavelet chunks (`BG44`).
<!-- docs:end:djvu -->

## Provenance

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the dual-room clean-room
provenance statement.
