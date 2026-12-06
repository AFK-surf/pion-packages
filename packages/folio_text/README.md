# folio_text

Text extraction for Folio, a pure Pion PDF engine: it interprets a page with a text device and returns its glyphs in content order, each with its optional Unicode text, its source position in the content stream, a quadrilateral in page coordinates and its advance. It depends on [folio_syntax](../folio_syntax) and [folio_interpret](../folio_interpret) only, and its text device ignores image events, so a text-only program links no image codec, no rasterizer and no colour management. It follows the text events of the Rust crate `hayro-interpret 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
