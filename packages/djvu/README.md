# `djvu`

Pure-Pion MIT clean-room DjVu v3 decoder covering both bilevel and colour/compound pages
(container, bundled/indirect directory, `INCL`/`FORM:DJVI` shared dictionaries, `INFO`,
Z'-Coder, BZZ block-sorting decompressor, JB2 bilevel masks, IW44 colour/grayscale wavelets,
`FGbz` foreground palettes, three-layer page composition, gamma correction, and orientation
rotation).

## Features

- Zero external dependencies and zero `World` usage; input `Bytes` are snapshotted on
  `Document::open` and `Document::open_indirect` so caller buffer mutations cannot affect
  deferred decoding.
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
differs. `bench/gen_inputs.py` writes that file from pages it draws itself. The numbers below
come from [docs/data/djvu_bench.json](../../docs/data/djvu_bench.json); the cross-package
index is [BENCHMARKS.md](../../BENCHMARKS.md).

<!-- docs:begin:djvu -->
AMD Ryzen 7 PRO 8845HS, Debian 13, Linux 6.12 x86_64, both sides pinned to one logical CPU. The reference is ddjvu (Debian djvulibre-bin 3.5.28-2.2), an installed command-line program run as a black box; Pion is djvu 0.1.0 at `b5464b56`, `pionc build --release` at `3ce68b25`.
Each run is one process that decodes the page once (`all`: every page in order) from `mixed_5p.djvu` (243,766 bytes) and writes PPM RGB24 to stdout; 1 warmup and 11 interleaved rounds. Both write the same bytes in every case; MB/s counts those bytes.

| Case | Page | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs reference |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `bilevel_text_2480x3508` | 1 | Reference | 65.531 | 60.973 | 75.737 | 398 | 40.17 | 1.00x |
| `bilevel_text_2480x3508` | 1 | Pion | 115.735 | 107.458 | 125.231 | 226 | 65.09 | 0.57x |
| `photo_color_1600x1200` | 2 | Reference | 66.048 | 62.340 | 78.652 | 87 | 24.39 | 1.00x |
| `photo_color_1600x1200` | 2 | Pion | 205.366 | 203.166 | 229.761 | 28 | 57.14 | 0.32x |
| `compound_fg44_1654x2339` | 3 | Reference | 64.873 | 59.170 | 75.393 | 179 | 30.61 | 1.00x |
| `compound_fg44_1654x2339` | 3 | Pion | 104.669 | 101.385 | 120.390 | 111 | 33.99 | 0.62x |
| `compound_fgbz_1240x1754` | 4 | Reference | 34.211 | 31.396 | 42.609 | 191 | 19.48 | 1.00x |
| `compound_fgbz_1240x1754` | 4 | Pion | 37.937 | 36.309 | 47.747 | 172 | 20.13 | 0.90x |
| `photo_gray_1024x1024` | 5 | Reference | 25.857 | 24.221 | 26.579 | 122 | 13.31 | 1.00x |
| `photo_gray_1024x1024` | 5 | Pion | 55.262 | 53.272 | 61.099 | 57 | 14.22 | 0.47x |
| `all_pages_5` | all | Reference | 221.287 | 210.525 | 231.794 | 240 | 40.18 | 1.00x |
| `all_pages_5` | all | Pion | 515.449 | 500.382 | 556.974 | 103 | 65.08 | 0.43x |

Pion is behind in 6 of 6 cases. Not pinned, the same run gave 0.35x to 0.79x.

Pages: 1, 2480x3508 bilevel text at 300 dpi (`Sjbz`); 2, 1600x1200 colour picture in three wavelet chunks (`BG44`); 3, 1654x2339 text mask over a 1/3 wavelet background with a 1/12 wavelet foreground (`Sjbz` + `FG44` + `BG44`); 4, 1240x1754 text in six palette colours over a 1/12 background (`Sjbz` + `FGbz` + `BG44`); 5, 1024x1024 gray picture in three wavelet chunks (`BG44`).
<!-- docs:end:djvu -->

## Provenance

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the dual-room clean-room
provenance statement.
