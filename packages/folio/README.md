# folio

The facade of Folio, a pure Pion PDF engine: `open`, `page_info`, `render`, `page_text` and `close` over [folio_syntax](../folio_syntax), [folio_text](../folio_text) and [folio_render](../folio_render). It takes bytes and limits and returns values; it does not touch files, the network, system fonts or a system PDF renderer. The existing [pdf](../pdf) package stays the PDF writer. Folio is based on the Rust crate `hayro 0.9.0` and its component crates.

**Status:** opens plain and encrypted documents, renders pages (vector content, images, shadings, patterns, transparency and text, including Type 3 fonts) with the pixels of hayro 0.9.0 built for wasm32, and extracts page text. Registered in [the package index](../../index/folio.toml).

## 0.1.8

The interpreter streamlines path bounds and the rasterizer reuses cubic
offset scratch. The [native rendering report](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-018.md)
compares 77 complete PDF records and separates cache hits from changing geometry.

## 0.1.3

All 77 [native rendering scenarios](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-013.md) retain their
previous geometry and pixel digests. The report includes direct paired checks
of four timing changes from the preceding release.

## 0.1.2

The renderer processes RGB masks and image filters in blocks and the JBIG2
decoder packs probability transitions into each context. The [77-scenario comparison](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-012.md)
separates exact-output wins from timings for different pixels.

## 0.1.1

Ships with the Folio rendering update to keep shared path dependencies on one revision.
