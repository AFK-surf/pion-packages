# sparse_strip

Pure Pion CPU rasterizer for 2D vector paths that uses the sparse-strip method: paths are flattened, cut into tiles, merged into strips of anti-aliased coverage and composited into premultiplied RGBA8 with the origin at the top-left corner and rows stored top to bottom. It does not depend on Folio or on any other package. It will be ported from the Rust crates `vello_cpu 0.3.0` and `vello_common 0.3.0`.

**Status: W0 stub.** The package holds the API shape only: nothing is implemented, every entry point returns its `Unimplemented` error, and the package is not registered in `index/`. The implementing wave will revise the API. The tests that the implementation must turn green are in [`red/`](red); they fail today and are not part of the workspace test run.
