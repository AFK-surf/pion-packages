# `thumbhash`

Pure-Pion implementation of Evan Wallace's [ThumbHash](https://evanw.github.io/thumbhash/) compact image placeholder algorithm (`evanw/thumbhash`).

- **Zero external dependencies**, zero `World`, 100% pure Pion (Native + Wasm32 deterministic).
- Full encode, decode, average RGBA color extraction, and approximate aspect ratio extraction.
- Precomputed cosine tables + pure-Pion Cody-Waite `cos` for deterministic cross-target output.
- **Reference parity**:
  - **Decode**: byte-for-byte identical to `evanw/thumbhash` (verified across 3,000+ differential cases and official npm vector `1QcSHQRnh493V4dIh4eXh1h4kJUI`).
  - **Encode**: summation order aligned with `evanw/thumbhash`; byte-for-byte identical on general textured/non-separable images. On mathematically symmetric or linear-gradient inputs whose exact-zero cross-term AC coefficients sit on the `7.5/15` quantization boundary, floating-point `cos` rounding may produce a ±1 nibble difference (`≤ 1/15` normalized AC).

## Public API

- `rgba_to_thumb_hash(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, ThumbHashError]`
- `thumb_hash_to_rgba(hash : Bytes) -> Result[RgbaImage, ThumbHashError]`
- `thumb_hash_to_average_rgba(hash : Bytes) -> Result[AverageRgba, ThumbHashError]`
- `thumb_hash_to_approximate_aspect_ratio(hash : Bytes) -> Result[Double, ThumbHashError]`
- `AverageRgba::to_rgba8(self : AverageRgba) -> (Int, Int, Int, Int)`

## Head-to-Head Benchmark (`Linux x86_64`)

Measured with `sh packages/thumbhash/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, non-canceling streaming FNV-1a 64-bit digest + stdout SHA-256 verified identical across all rounds and implementations):

| Workload | Input | Pion Median | Reference Median (`node_thumbhash`) | Speedup | Pion Peak RSS | Ref Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| ThumbHash Encode 32×24 RGBA (`fnv64=6759641124689005477`) | 500 ops | **36.776 ms** (`73.6 µs/op`) | 242.667 ms (`485.3 µs/op`) | **6.60x** | **1.76 MiB** | 65.96 MiB |
| ThumbHash Decode → 32×24 RGBA (`fnv64=15849388897459713061`) | 1,000 ops | **85.181 ms** (`85.2 µs/op`) | 654.654 ms (`654.7 µs/op`) | **7.69x** | **1.64 MiB** | 59.26 MiB |
