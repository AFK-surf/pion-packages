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
