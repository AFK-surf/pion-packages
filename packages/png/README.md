# `png`

Pure-Pion RFC 2083 PNG codec built on `flate` (reusing its Slice-by-16 CRC-32 and RFC 1950 zlib codec with zero duplicated deflate code).

- **100% pure Pion**, zero `World`, zero C sources, Wasm32-compatible.
- **Full RFC 2083 Decoder**:
  - All 5 color types & legal bit depths: Grayscale (`1/2/4/8/16`), RGB (`8/16`), Indexed Palette (`1/2/4/8`), Grayscale+Alpha (`8/16`), RGBA (`8/16`).
  - All 5 scanline filters (`None`, `Sub`, `Up`, `Average`, `Paeth`) with zero-copy direct RGBA8888 unfiltering.
  - Adam7 interlacing, multi-`IDAT` assembly, `PLTE`, `tRNS`, `gAMA`, `sRGB`, `pHYs`, and `iCCP` chunks.
  - Verified against all 176 official Willem van Schaik PngSuite images (`162` valid byte-for-byte RGBA SHA-256 parity with Go `image/png` + `14` corrupt images strictly rejected).
  - Strict security & DoS defenses: per-chunk CRC-32 verification, critical-chunk rejection, `Int64` stride overflow guards, `DecodeLimits` (`max_width`, `max_height`, `max_pixels`, `max_decompressed_bytes`, `max_iccp_bytes`), and exact-sized zlib bomb bounds.
- **Encoder Scope**:
  - 8-bit Grayscale (`encode_grayscale`), 8-bit RGB (`encode_rgb`), 8-bit RGBA (`encode_rgba` / `encode_rgba_with_options`, all 5 filters + adaptive per-row selection), and `1/2/4/8`-bit Indexed Palette with `PLTE` + optional `tRNS` (`encode_indexed`, with strict palette size `<= 2^bit_depth` and per-pixel index bounds validation).

## Public API

- `probe_header(data : Bytes) -> Result[PngInfo, PngError]`
- `decode(data : Bytes) -> Result[DecodedPng, PngError]`
- `decode_with_limits(data : Bytes, limits : DecodeLimits) -> Result[DecodedPng, PngError]`
- `decode_raw(data : Bytes, limits : DecodeLimits) -> Result[RawPng, PngError]`
- `encode_rgba(width : Int, height : Int, rgba : Bytes) -> Result[Bytes, PngError]`
- `encode_rgba_with_options(width : Int, height : Int, rgba : Bytes, opts : EncodeOptions) -> Result[Bytes, PngError]`
- `encode_rgb(width : Int, height : Int, rgb : Bytes) -> Result[Bytes, PngError]`
- `encode_grayscale(width : Int, height : Int, gray : Bytes) -> Result[Bytes, PngError]`
- `encode_indexed(width : Int, height : Int, bit_depth : Int, palette : Bytes, trns : Bytes, indices : Bytes) -> Result[Bytes, PngError]`

## Head-to-Head Benchmark (`Linux x86_64`)

Measured with `sh packages/png/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 verified identical across all rounds and implementations):

| Workload | Input | Pion Median | Reference Median (`go_image_png`) | Speedup | Pion Peak RSS | Ref Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Decode 512×512 RGBA8888 (×50) | 52.43 MB | **349.725 ms** (`149.91 MB/s`) | 643.223 ms (`81.51 MB/s`) | **1.84x** | **4.86 MiB** | 9.91 MiB |
| Decode 512×512 Indexed 8-bit Palette (×50) | 52.43 MB | **169.883 ms** (`308.62 MB/s`) | 241.209 ms (`217.36 MB/s`) | **1.42x** | **4.21 MiB** | 8.34 MiB |
| Decode 512×512 16-bit RGBA64 → RGBA8 (×30) | 31.46 MB | **582.029 ms** (`54.05 MB/s`) | 1449.898 ms (`21.70 MB/s`) | **2.49x** | **5.30 MiB** | 14.67 MiB |
| Decode 512×512 Adam7 Interlaced RGBA8 (×30) | 31.46 MB | **426.536 ms** (`73.75 MB/s`) | 746.772 ms (`42.12 MB/s`) | **1.75x** | **5.93 MiB** | 11.42 MiB |
| Decode 512×512 Grayscale 8-bit → RGBA8 (×50) | 52.43 MB | **352.804 ms** (`148.61 MB/s`) | 553.704 ms (`94.69 MB/s`) | **1.57x** | **4.18 MiB** | 11.19 MiB |
| Encode 512×512 RGBA8888 (×10) | 10.49 MB | 685.041 ms (`15.31 MB/s`) | **482.753 ms** (`21.72 MB/s`) | 0.70x | **5.67 MiB** | 8.22 MiB |

- **Encoded output size (`512×512` RGBA8888)**: Pion `19,963 B` (`19.5 KiB`) vs Go `image/png` `15,463 B` (`15.1 KiB`, `+29.1%`). Pion leads all 5 decode workloads (`1.42x–2.49x`, ~2× lower RSS) and trails Go on RGBA8 encode speed (`0.70x`) and compressed size due to `flate` level-6 deflate ratio and adaptive 5-filter evaluation.
