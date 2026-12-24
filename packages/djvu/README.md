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

## Provenance

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the dual-room clean-room
provenance statement.
