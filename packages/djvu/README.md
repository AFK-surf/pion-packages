# `djvu`

Pure-Pion MIT clean-room DjVu v3 decoder (M1: container, bundled/indirect directory,
`INCL`/`FORM:DJVI` shared dictionaries, `INFO`, Z'-Coder, BZZ block-sorting decompressor,
JB2 bilevel masks, orientation rotation, and bilevel/blank RGBA rendering).

## Features (M1)

- Zero external dependencies and zero `World` usage; input `Bytes` are snapshotted on `Document::open` and `Document::open_indirect` so caller buffer mutations cannot affect deferred decoding.
- Pure integer deterministic arithmetic — byte-identical output on native and Wasm32 targets.
- Pre-allocation resource bounds (`Limits`) with 64-bit pixel-area overflow protection and zero panics.
- Container (`AT&T` preamble + IFF85 chunks) and multi-page directory (`DIRM` bundled & indirect,
  `INCL` / `FORM:DJVI` with cycle rejection and depth limit).
- Adaptive binary arithmetic decoder (Z'-Coder) with deterministic generated state table
  (`tools/gen_zp_table.py --check`), both pass-through variants (`BZZ` and `WAVELET`), and
  21-byte `0xFF` tail-padding enforcement.
- General-purpose block-sorting decompressor (`BZZ`).
- JB2 mask and shape dictionary decoder (`Sjbz` / `Djbz`) with optional per-blit pixel index
  output prepared for M2 `FGbz` palette composition.
- M1/M2 boundary: `decode_page_rgba` returns `Err(DjvuError::Unsupported)` on pages containing
  colour layers (`BG44`, `FG44`, `FGbz`).

## Provenance

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the dual-room clean-room
provenance statement.
