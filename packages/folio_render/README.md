# folio_render

Page rendering for Folio, a pure Pion PDF engine: it interprets a page, rasterizes it with [sparse_strip](../sparse_strip) into premultiplied RGBA8 (top-left origin, rows top to bottom), and decodes images only when their pixels are needed, with [jpeg](../jpeg), [jpeg2000](../jpeg2000), [ccitt](../ccitt) and [jbig2](../jbig2), converting colours with [icc](../icc). It also depends on [folio_interpret](../folio_interpret); its tests use [folio_syntax](../folio_syntax) to open documents. It will be ported from the Rust crate `hayro 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
