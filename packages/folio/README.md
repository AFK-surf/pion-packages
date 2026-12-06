# folio

The facade of Folio, a pure Pion PDF engine: `open`, `page_info`, `render`, `page_text` and `close` over [folio_syntax](../folio_syntax), [folio_text](../folio_text) and [folio_render](../folio_render). It takes bytes and limits and returns values; it does not touch files, the network, system fonts or a system PDF renderer. The existing [pdf](../pdf) package stays the PDF writer. Folio will be ported from the Rust crate `hayro 0.9.0` and its component crates.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
