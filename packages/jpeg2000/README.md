# jpeg2000

Pure Pion decoder for JPEG 2000 images (ITU-T T.800), as raw codestreams or JP2 files, the codec behind the PDF `JPXDecode` filter. It takes the encoded bytes, parameters and limits, and returns interleaved samples with an optional alpha component. It does not depend on Folio or on any other package. It will be ported from the Rust crate `hayro-jpeg2000 0.5.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
