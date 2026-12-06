# folio_syntax

The object layer of Folio, a pure Pion PDF engine: it opens a file from bytes with an optional password and limits, reads cross-reference tables and streams, object streams and the page tree, decrypts, and applies the byte filters (ASCIIHex, ASCII85, Flate, LZW, RunLength and predictors). It answers the page count, page boxes and rotation. A stream that ends in an image filter (DCT, JPX, CCITT or JBIG2) is returned still encoded, with its parameters, so this package depends only on [flate](../flate) and [crypto](../crypto) and on no image codec. It will be ported from the Rust crate `hayro-syntax 0.9.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
