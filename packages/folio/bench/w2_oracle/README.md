# Folio W2 Wasm review

With the CI-pinned Pion compiler and its `pion_wasm_rt.mjs`, Node, and
Rust with the `wasm32-unknown-unknown` target, run from the repository root:

```sh
PION_WASM_RT=/path/to/pion/runtime/pion_wasm_rt.mjs \
  python3 -B packages/folio/bench/w2_review.py --out /tmp/folio-w2-review
```

Use the cache populated by [corpus/fetch.py](../corpus/fetch.py).
`--cache` selects an alternate cache, `--pionc` selects the compiler,
and `--offline` uses the existing Cargo cache. All build products go in
the output directory. The Rust probe uses the existing worker's pinned
Cargo lock and build profile with `+simd128`.

- `corpus.tsv` checks every bucket in the corpus manifest at
  256, 1024 and 4096 pixels against the frozen page golden. It includes
  a per-bucket summary. A partial render has an output hash and counts
  toward `partial:unsupported`, with zero golden matches for that row.
- `folio-stage.tsv` compares direct image paint events in the six W2
  buckets, including decoded RGB and alpha before resampling. The
  comparison uses dimensions and SHA-256 of each plane. Stencils compare
  alpha, since their color comes from the paint state. Gray samples from
  Hayro expand to RGB. Pages with no image events and pages with
  unequal event counts appear in the report.

The command writes both reports and exits nonzero if any page reported
as `ok` differs from the frozen golden. The summaries retain partial
renders and document-open errors.
