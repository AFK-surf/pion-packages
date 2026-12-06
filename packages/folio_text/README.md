# folio_text

Text extraction for Folio, a pure Pion PDF engine: it interprets a page with a text device and returns its glyphs in content order, each with its optional Unicode text, its source position in the content stream, a quadrilateral in page coordinates and its advance. It depends only on [folio_interpret](../folio_interpret), so a text-only program links no image codec and no rasterizer; its tests also use [folio_syntax](../folio_syntax) to open documents. It follows the text events of the Rust crate `hayro-interpret 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
