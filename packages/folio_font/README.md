# folio_font

The font layer of Folio, a pure Pion PDF engine: it turns the bytes of a shown string into character codes, CIDs, glyph indices, Unicode text and advances for simple and composite PDF fonts, and gives access to glyph outlines. It depends on [folio_syntax](../folio_syntax) for font dictionaries and on [opentype](../opentype) for SFNT font programs. It will be ported from the Rust crate `hayro-font 0.5.0` and the font code of `hayro-interpret 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
