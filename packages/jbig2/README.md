# jbig2

Pure Pion decoder for JBIG2 bilevel images (ITU-T T.88), as standalone files or as the embedded segment streams of the PDF `JBIG2Decode` filter with optional global segments. It returns a packed bilevel bitmap. MMR-coded regions use the [ccitt](../ccitt) package, its only dependency; it does not depend on Folio. It will be ported from the Rust crate `hayro-jbig2 0.4.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
