# jpeg2000

Pure Pion JPEG 2000 decoder for raw J2K codestreams and JP2 files. It implements
MQ and raw coding passes, EBCOT packet assembly, reversible 5/3 and irreversible
9/7 synthesis, RCT and ICT, and JP2 component, palette and color mappings. It has
no library dependencies.

`read_info` reads SIZ geometry and component precision. `decode` returns
interleaved unsigned 8-bit samples in row order. `decode_at_resolution` can
select a smaller wavelet resolution. Set `Params.resolve_color` to false to
return stored color components or palette indices. The codestream's MCT is
always part of reconstruction.

The decoder follows [hayro-jpeg2000 0.5.0](https://crates.io/crates/hayro-jpeg2000)
and its lenient decode behavior. The 9/7 lifting and ICT operations use separate
f32 multiplication and addition, matching the canonical Wasm32 behavior of
`fearless_simd 1.3.0`. JP2 color conversions follow Hayro's sample conversion
rules. ICC transforms are left to the caller. Vertical lifting runs on whole rows
through Pion's exact f32 batch built-ins (`simd_add_scaled_sum_f32`,
`simd_floor_sum_update_f32`: every step rounded on its own, no FMA), so Native
and Wasm32 give the same samples as the scalar formulas. As in Hayro, palette
indices returned with `resolve_color = false` never report alpha.

## Upstream comparison

The regression fixtures come from
[Hayro's `hayro-v0.9.0` test suite](https://github.com/LaurenzV/hayro/tree/hayro-v0.9.0/hayro-jpeg2000/tests).
`bench/compare.py` compares the upstream streams and non-default palette and
resolution cases against the pinned Rust oracle. It checks return status,
output dimensions, component count and every decoded byte.

```sh
pionc build --release -o /tmp/jpeg2000-pion packages/jpeg2000/bench/pion
RUSTFLAGS="-C target-feature=+simd128" CARGO_TARGET_DIR=/tmp/jpeg2000-rust \
  cargo build --locked --release --target wasm32-wasip1 \
  --manifest-path packages/jpeg2000/bench/rust/Cargo.toml
python3 packages/jpeg2000/bench/compare.py /path/to/hayro-jpeg2000/tests/streams \
  /tmp/jpeg2000-pion \
  "node --no-warnings packages/jpeg2000/bench/wasm-oracle.mjs /tmp/jpeg2000-rust/wasm32-wasip1/release/jpeg2000-bench.wasm"
```

## 0.1.1 performance

The arithmetic decoder batches ordinary input bytes and uses a transition
table local to each decode. Each four-row column shares a word of significance,
visit and refinement flags. The [input generator](bench/generate.py) produces
the two 2,048 × 1,536 codestreams with Pillow 13.0.0. All 224 upstream cases
matched the Rust wasm32 oracle (5,172,196 bytes).

Median process time from 21 interleaved rounds on one Linux x86-64 core
([full comparison and hashes](../../BENCHMARKS.md)), 0.1.0 → 0.1.1.

- 5/3 1299.910 → 674.656 ms (-48.10%), 1.004× vs Rust native.
- 9/7 157.560 → 122.808 ms (-22.06%), 1.880× vs Rust wasm32.

A further 21 alternating native-only 5/3 rounds (load 8.21 → 5.95) gave
0.999× with the same hash. Pooling all 42 measured samples for each
native build gives 654.705 ms for 0.1.1 and 655.526 ms for Rust (1.001×).
