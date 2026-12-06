# jpeg

Pure Pion decoder for JPEG images (ITU-T T.81): baseline and progressive DCT, restart intervals, and one, three or four components, with the colour transform choice a PDF `DCTDecode` filter needs. It takes the encoded bytes, parameters and limits, and returns interleaved 8-bit samples. It does not depend on Folio or on any other package. It will be ported from the Rust crate `zune-jpeg 0.5.15`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
