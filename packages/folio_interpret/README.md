# folio_interpret

The content stream interpreter of Folio, a pure Pion PDF engine: it runs the operators of a page, keeps the graphics and text state, resolves resources and form XObjects, and sends paths, glyph runs, deferred images, clips, groups and marked content to a device in painting order. It depends on [folio_syntax](../folio_syntax) and [folio_font](../folio_font) and decodes no image. An image event carries the still-encoded image, for image XObjects and inline images alike. It will be ported from the Rust crate `hayro-interpret 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
