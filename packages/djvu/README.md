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
  For read-only mapped input to `open` or `open_immutable`, keep the file free of truncation
  and in-place writes while the mapping is in use.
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
  (D5: later blit wins on overlapping palette blits). Each document caches up to eight shared
  dictionaries within a 16 MiB shape storage budget.
- `decode_page_mask_with_cancel` and `decode_page_rgba_with_cancel` poll a caller-supplied
  callback during decoding and return `DjvuError::Cancelled` when it returns true.
- IW44 wavelet decoder (`BG44` / `FG44`) supporting grayscale and colour modes, progressive
  multi-chunk slice accumulation, chrominance delay, full- and half-resolution chrominance,
  fresh-coefficient bias, short-row inverse lifting, and `minor < 2` rejection (`Unsupported`).
- Foreground colour palette (`FGbz` version 0) with BZZ-compressed per-blit index tables and
  bilevel fallback when a usable colour pair is absent.
- Three-layer composition (`Photo`, `Compound`, `Bilevel`, `Blank`) with 1/16-step bilinear
  background upsampling, nearest-sample `FG44` foreground, gamma LUT (`gamma_x10`), and
  display orientation rotation (`1`/`6`/`2`/`5`).
- **v0.3 Immutable `Send` API & Streaming Exact Target Rendering**:
  - `ImmutableDocument` is a read-only, `Send` document handle without mutable cache state,
    safe to share across worker threads via `spawn` and `Channel`.
  - `prepare_page(page)` parses page metadata and chunk slices into an immutable `Send`
    `PreparedPage` (metadata only, zero large bitmap buffers; each `render_into` call decodes
    the page's compressed layers on demand).
  - `decode_shared_dict(dict_id, is_cancelled)` decodes a shared `Djbz` chunk once into an
    immutable `Send` 1-bit `SharedDictionary` that can be reused across pages and threads.
  - `render_into` / `render_into_with` stream-compose any display-oriented `SrcRect` directly
    into a caller-supplied RGBA8 buffer (`dst`, `dst_offset`, `dst_stride`, `dst_w`, `dst_h`)
    with exact rational box filtering, avoiding full-page RGBA, rotated RGBA, and `Int`
    `blit_indices` allocations.

## Verification Coverage

- **21/21** M1 positive fixtures + **21/21** M2 positive fixtures (`page_info`, `decode_page_mask`,
  and `decode_page_rgba` byte-exact SHA-256 against `fixtures/fixtures_manifest.json`).
- **53/53** negative fixtures (37 M1 + 16 M2) + **10/10** BZZ unit vectors.
- **3,121** fixed-seed byte-mutation cases + M1 & M2 adversarial regression tests.
- Native and Wasm32 (dev & `--release`) full test suite + `wasm_smoke` byte-identical check.

## Benchmark

`sh packages/djvu/bench/run_bench.sh` renders `bench/inputs/mixed_5p.djvu` and `bench/inputs/shared_djbz_10p.djvu` to PPM
against an installed reference renderer and stops on the first run whose stdout SHA-256
differs. Set `DJVU_BASELINE` to a benchmark driver built at the baseline revision to
interleave before and after runs with the reference. `bench/gen_inputs.py` draws the mixed bundle and its `--shared` mode bundles the original
JB2 fixture pages. The numbers below
come from [docs/data/djvu_bench.json](../../docs/data/djvu_bench.json); the cross-package
index is [BENCHMARKS.md](../../BENCHMARKS.md).

<!-- docs:begin:djvu -->
AMD Ryzen 7 7745HX, Debian 13, Linux 6.12.122+deb13-amd64 x86_64, all runs pinned to one logical CPU. The reference is ddjvu (Debian djvulibre-bin 3.5.28-2.2), an installed command-line program run as a black box. Pion before is commit `0c308b56`. Pion after uses decoder tree `25012c25` and driver tree `276d2283`. Both Pion builds use `pionc build --release` at `3ce68b25`.
Each run is one process that decodes the page once (`all`: every page in order) from `mixed_5p.djvu` (243,766 bytes), `shared_djbz_10p.djvu` (994 bytes) and writes PPM RGB24 to stdout; 1 warmup and 11 interleaved rounds. All three write the same bytes in every case. MB/s counts those bytes.

Logical CPU 7 and its SMT sibling were at most 2.7% busy in a three-second sample before timing. The small timing differences for compound_fgbz are within run-to-run variation.
The 994-byte ten-page bundle alternates two original fixture pages and shares one small JB2 dictionary. Its timings largely reflect process startup. The fixture exercises cache hits without estimating the gain on large multi-page scanned documents.

| Case | Page | | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS (MiB) | Speed vs reference |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `bilevel_text_2480x3508` | 1 | Reference | 46.572 | 44.165 | 47.386 | 560 | 40.29 | 1.00x |
| `bilevel_text_2480x3508` | 1 | Pion before | 83.930 | 81.374 | 85.782 | 311 | 64.81 | 0.55x |
| `bilevel_text_2480x3508` | 1 | Pion | 71.983 | 70.087 | 74.957 | 363 | 64.85 | 0.65x |
| `photo_color_1600x1200` | 2 | Reference | 54.627 | 53.611 | 56.989 | 105 | 24.61 | 1.00x |
| `photo_color_1600x1200` | 2 | Pion before | 77.111 | 75.228 | 80.358 | 75 | 36.41 | 0.71x |
| `photo_color_1600x1200` | 2 | Pion | 76.483 | 73.155 | 78.809 | 75 | 36.52 | 0.71x |
| `compound_fg44_1654x2339` | 3 | Reference | 48.741 | 47.206 | 51.220 | 238 | 30.65 | 1.00x |
| `compound_fg44_1654x2339` | 3 | Pion before | 72.827 | 70.594 | 76.317 | 159 | 34.10 | 0.67x |
| `compound_fg44_1654x2339` | 3 | Pion | 70.114 | 65.747 | 72.079 | 166 | 34.13 | 0.70x |
| `compound_fgbz_1240x1754` | 4 | Reference | 25.347 | 23.798 | 26.568 | 257 | 19.59 | 1.00x |
| `compound_fgbz_1240x1754` | 4 | Pion before | 29.911 | 28.375 | 31.723 | 218 | 19.78 | 0.85x |
| `compound_fgbz_1240x1754` | 4 | Pion | 28.258 | 27.201 | 31.154 | 231 | 19.78 | 0.90x |
| `photo_gray_1024x1024` | 5 | Reference | 21.432 | 19.982 | 23.325 | 147 | 14.29 | 1.00x |
| `photo_gray_1024x1024` | 5 | Pion before | 43.115 | 41.779 | 47.644 | 73 | 10.24 | 0.50x |
| `photo_gray_1024x1024` | 5 | Pion | 43.504 | 41.455 | 48.067 | 72 | 10.21 | 0.49x |
| `all_pages_5` | all | Reference | 176.163 | 168.065 | 284.190 | 302 | 40.22 | 1.00x |
| `all_pages_5` | all | Pion before | 311.745 | 291.081 | 326.962 | 170 | 64.85 | 0.57x |
| `all_pages_5` | all | Pion | 299.477 | 268.709 | 351.707 | 177 | 64.85 | 0.59x |
| `shared_djbz_10p` | all | Reference | 19.704 | 19.159 | 21.320 | 12 | 7.27 | 1.00x |
| `shared_djbz_10p` | all | Pion before | 2.888 | 2.552 | 4.737 | 82 | 1.96 | 6.82x |
| `shared_djbz_10p` | all | Pion | 2.649 | 2.408 | 3.204 | 89 | 1.96 | 7.44x |

| Case | Change in Pion median time | Change in Pion MB/s | Change in Pion peak RSS |
| --- | ---: | ---: | ---: |
| `bilevel_text_2480x3508` | -11.947 ms (-14.2%) | +16.6% | +0.04 MiB (+0.1%) |
| `photo_color_1600x1200` | -0.628 ms (-0.8%) | +0.8% | +0.11 MiB (+0.3%) |
| `compound_fg44_1654x2339` | -2.713 ms (-3.7%) | +3.9% | +0.03 MiB (+0.1%) |
| `compound_fgbz_1240x1754` | -1.653 ms (-5.5%) | +5.8% | +0.00 MiB (+0.0%) |
| `photo_gray_1024x1024` | +0.389 ms (+0.9%) | -0.9% | -0.03 MiB (-0.3%) |
| `all_pages_5` | -12.268 ms (-3.9%) | +4.1% | +0.00 MiB (+0.0%) |
| `shared_djbz_10p` | -0.239 ms (-8.3%) | +9.0% | +0.00 MiB (+0.0%) |

Pion is behind in 6 of 7 cases. Not pinned, the same run gave 0.49x to 8.77x.

Pages: 1, 2480x3508 bilevel text at 300 dpi (`Sjbz`); 2, 1600x1200 colour picture in three wavelet chunks (`BG44`); 3, 1654x2339 text mask over a 1/3 wavelet background with a 1/12 wavelet foreground (`Sjbz` + `FG44` + `BG44`); 4, 1240x1754 text in six palette colours over a 1/12 background (`Sjbz` + `FGbz` + `BG44`); 5, 1024x1024 gray picture in three wavelet chunks (`BG44`).
<!-- docs:end:djvu -->

## Provenance

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the dual-room clean-room
provenance statement.
