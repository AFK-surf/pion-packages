# ccitt

Pure Pion decoder for CCITT Group 3 and Group 4 fax images (ITU-T T.4 and T.6), the codec behind the PDF `CCITTFaxDecode` filter and the MMR regions of JBIG2. It takes the encoded bytes, the fax parameters and limits, and returns a packed bilevel bitmap. It does not depend on Folio or on any other package. It will be ported from the Rust crate `hayro-ccitt 0.5.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
