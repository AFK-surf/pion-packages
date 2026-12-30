# jpeg

Pure Pion, dependency-free ITU-T T.81 JPEG. The decoder reads 8-bit baseline, extended sequential and progressive Huffman DCT. Scans can be interleaved or component-by-component. The decoder accepts restart markers, AVI1 abbreviated Huffman tables and Adobe APP14 color transforms. The encoder writes baseline JPEG with the Annex K tables (see [Encoding](#encoding)).

```sh
pionc add jpeg --registry https://github.com/AFK-surf/pion-packages.git
```

## Decoding

`read_info` returns dimensions, component count and precision from the frame header without allocating sample buffers. `decode` returns tightly packed 8-bit component samples in top-to-bottom row order. The default transform produces grayscale, RGB or CMYK from the frame and Adobe marker. A transform of zero preserves the stored components, including YCbCr and YCCK. A transform of one applies the YCbCr or YCCK conversion explicitly. The YCCK-to-CMYK conversion follows the Hayro PDF adapter.

Samples are bytes. A sequential scan that holds every component is upsampled and converted while it is decoded, from a buffer of two MCU rows. Progressive frames keep 16-bit coefficients and are transformed one MCU row at a time. Sequential frames with one scan per component need their whole sample planes. So does a frame whose later segments change rows already written (a second scan, or an Adobe marker after the scan); it is decoded a second time.

The entropy, IDCT and interpolation routines draw from the MIT-licensed [Invar JPEG decoder](https://github.com/AFK-surf/invar/blob/bdb60540ebff37474fdce898aa0b9a1d3c5cac9b/packages/pixels/src/jpeg_decode.pion). Expected sample bytes come from [zune-jpeg 0.5.15](https://github.com/etemesi254/zune-image/tree/31d81fed7551c8ccea456d9d8e2b1fd8bebb6995/crates/zune-jpeg) with scalar features. See `LICENSE` and `LICENSE-INVAR`.

## Encoding

```pion
pub fn encode_rgba(width : Int, height : Int, rgba : Bytes, quality? : Int) -> Result[Bytes, JpegError]
pub fn encode_rgb(width : Int, height : Int, rgb : Bytes, quality? : Int) -> Result[Bytes, JpegError]
```

Both take tightly packed rows, top to bottom: four bytes a pixel for `encode_rgba`, three for `encode_rgb`. Alpha is ignored, so every pixel is written as opaque. `quality` defaults to 90 and is clamped to `1..=100`. The output is a JFIF 1.01 baseline stream (SOF0). It holds YCbCr with all three components at full resolution (4:4:4). The quantization tables are the Annex K.1 tables scaled by libjpeg's `jpeg_quality_scaling`, so quality 50 keeps them and 100 makes every entry 1. The Huffman tables are the Annex K.3 tables. A partial block at the right or bottom edge repeats the edge pixel.

The encoder follows the MIT-licensed [Invar encoder](https://github.com/AFK-surf/invar/blob/6aa7e28928c10c0419a7d086050cfef0cc17114f/packages/pixels/src/jpeg.pion) and writes the same bytes. Each 8×8 block goes through a direct floating-point DCT: rows, then columns, with every sum adding its eight products in index order. The result is divided by the quantizer and rounded half away from zero. The 64 cosines and the color weights are IEEE 754 bit patterns in the source. The cosines are the values that the `dmath` package's `cos` returns. Two of them are one ulp above what glibc's `cos` gives. There is no `dmath` dependency, so `[dependencies]` stays empty. The same input gives the same bytes on every target.

Invalid input returns `Err(JpegError::InvalidParams)` and never panics. Each dimension must be in `1..=65535`. The buffer length must equal `width * height * channels`, computed in `Int64`, so that `65535 × 65535 × 4` cannot wrap around. The encoder clamps quantized DC to `-1024..=1023` and AC to `-1023..=1023`. This keeps every category within the 8-bit baseline limits (11 for DC differences, 10 for AC), so the Huffman lookups stay in range. 8-bit samples never reach these limits; the clamps are defensive. The encoder keeps no module-level mutable state, and `thread_smoke` runs 8 threads that encode and decode at the same time.

### Encoder verification

`encode_test.pion` checks input validation, the 32-bit overflow guards, the default quality and its clamps, RGB against RGBA, that alpha does not change the stream, `0xFF` byte stuffing, the bounds on categories, and round trips through `decode`. It also compares FNV-1a hashes of ten streams with the bytes from Invar. `bench/encode/parity.py` builds a copy of the Invar encoder (inlining its two `collections` helpers and using this repository's `dmath`, which is the source that Invar's `dmath` re-exports). It compares all 344 cases from `bench/encode/pion/src/cases.pion`: six images (gradient, checkerboard, black, white, noise, noise with random alpha), sizes from 1×1, 7×9 and 13×17 up to 256×256, and qualities 0, 1, 50, 75, 90, 100, 101 and the default. It then decodes every stream with Pillow (libjpeg-turbo) and with `jpeg::decode`:

```sh
python3 packages/jpeg/bench/encode/parity.py /path/to/invar [--release] [--target wasm32]  # wasm32 needs PION_WASM_RT
```

On Linux x86-64 the Invar copy and `encode_rgba` print the same 344 streams in all four modes (native debug and release, wasm32 debug and release; stdout SHA-256 `9cc0c402e05f1993ed53bc9f8bee8f29a9a1cc235189cc8287e464ec98703813`). Pillow 13.0.0 with libjpeg-turbo 3.2.0 decodes every stream at the right size. Its samples differ from `jpeg::decode` by at most 3, because the two decoders use different IDCTs. The worst error against the source image, measured on Pillow's decode, is:

| Image | q1 | q50 | q75 | q90 | q100 |
| --- | ---: | ---: | ---: | ---: | ---: |
| gradient | 85 (19.75 dB) | 14 (34.72 dB) | 14 (37.45 dB) | 8 (42.03 dB) | 2 (52.25 dB) |
| checkerboard (1-pixel magenta/green) | 163 (15.92 dB) | 78 (22.39 dB) | 48 (27.60 dB) | 14 (36.69 dB) | 1 (52.90 dB) |
| black / white | 1 / 0 | 0 / 1 | 0 / 0 | 0 / 0 | 0 / 0 |
| uniform noise | 254 (10.48 dB) | 196 (16.46 dB) | 95 (21.77 dB) | 44 (29.93 dB) | 3 (49.89 dB) |

Each cell gives the maximum absolute error per channel and, in parentheses, the lowest PSNR over all sizes.

`wasm_smoke` round-trips `encode_rgba` and `encode_rgb` through `decode` and checks the rejection paths. Native debug, native release, wasm32 debug and wasm32 release print the same 479 bytes, SHA-256 `648c8b6a77aea043f00a448f9c0fc0eef9230fb297042a23be78b4d56af8cea8`.

### Encoder benchmark

`bench/encode/run_bench.sh` compares `encode_rgba` with Rust [`jpeg-encoder`](https://crates.io/crates/jpeg-encoder) `=0.7.1` (the baseline) and Go `image/jpeg`. The Rust build is `--release` with LTO and without the `simd` feature, and it is set to 4:4:4. It uses the same Annex K tables and libjpeg quality scaling but an integer DCT. Go always writes 4:2:0, so it transforms half as many blocks; it is listed for reference. The inputs are two zune-image test photos, pinned by commit and SHA-256, decoded to RGBA with Pillow. Every program prints the same summary line, which `scripts/bench_compare.py` checks by SHA-256. The encoded size and PSNR (Pillow decode against the source) are printed separately.

These numbers come from Linux x86-64 (AMD Ryzen 7 PRO 8845HS) with `pionc` a2532568 `--release`, rustc 1.100, Go 1.24.4 and `PIN_CPU=11`. The run used nine interleaved rounds and one warmup. The host was shared, with a load average near 30 on 16 threads, so the absolute times are noisy. The ratio to Rust held at 0.28× to 0.30× across the three workloads.

| Workload | Encoder | Median (ms) | Min (ms) | p95 (ms) | MB/s (RGBA in) | Peak RSS | Size | PSNR | vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `2029.jpg` 388×477, q90, ×20 | Pion | 322.817 | 257.193 | 524.409 | 45.87 | 3.12 MiB | 76,959 B | 39.35 dB | 0.30× |
| | Rust `jpeg-encoder` 4:4:4 | 96.281 | 67.454 | 148.640 | 153.78 | 2.93 MiB | 77,838 B | 39.33 dB | 1.00× |
| | Go `image/jpeg` 4:2:0 | 160.226 | 104.903 | 233.177 | 92.41 | 7.57 MiB | 65,289 B | 37.60 dB | 0.60× |
| `medium_horiz_samp` 2500×1786, q90, ×2 | Pion | 760.303 | 611.207 | 1075.744 | 46.98 | 35.74 MiB | 962,353 B | 52.61 dB | 0.30× |
| | Rust `jpeg-encoder` 4:4:4 | 229.660 | 162.244 | 370.006 | 155.53 | 20.99 MiB | 962,549 B | 53.90 dB | 1.00× |
| | Go `image/jpeg` 4:2:0 | 269.479 | 254.155 | 324.997 | 132.55 | 29.88 MiB | 856,473 B | 51.63 dB | 0.85× |
| `medium_horiz_samp` 2500×1786, q75, ×2 | Pion | 895.523 | 633.396 | 2004.089 | 39.89 | 35.74 MiB | 391,978 B | 38.47 dB | 0.28× |
| | Rust `jpeg-encoder` 4:4:4 | 246.433 | 182.784 | 601.708 | 144.95 | 19.80 MiB | 390,833 B | 38.45 dB | 1.00× |
| | Go `image/jpeg` 4:2:0 | 329.287 | 229.117 | 883.193 | 108.48 | 29.87 MiB | 312,847 B | 38.06 dB | 0.75× |

Pion is about 3.3 to 3.6 times slower than Rust here. Profiling puts about 70% of Pion's time in the DCT. The direct transform does 1,024 multiply-adds per block and a floating-point division per coefficient, while `jpeg-encoder` runs an integer AAN-style transform. The direct transform is kept so that the output matches Invar byte for byte on every target. At the same quality the sizes are within 0.3% of Rust's and PSNR is within 1.3 dB. On the large photo the Pion harness already peaks at 35.7 MiB with zero iterations, because `fs_read_bytes` holds the 17.9 MB RGBA file twice. Nearly all of its 35.74 MiB therefore comes from reading the input, not from the encoder. The encoder's own output buffer starts at a quarter of a byte per pixel and doubles when that is not enough.

```sh
PIONC=/path/to/pionc PIN_CPU=3 sh packages/jpeg/bench/encode/run_bench.sh /tmp/jpeg-encode-bench
```

## Decoder verification

`upstream_test.pion` checks the exact packed bytes of small sequential, progressive, restart and CMYK fixtures. The external comparator in `bench/compare.py` runs every case from the upstream 0.5.15 fixture manifest, plus extra PDF component cases, without adding the multi-megabyte images to this repository.

```sh
pionc build --release -o /tmp/pion-jpeg packages/jpeg/bench/pion
CARGO_TARGET_DIR=/tmp/jpeg-oracle cargo build --release --manifest-path packages/jpeg/bench/rust/Cargo.toml
python3 packages/jpeg/bench/compare.py /path/to/zune-image/test-images/jpeg /tmp/pion-jpeg /tmp/jpeg-oracle/release/jpeg-bench
```

The Linux x86-64 byte-verified benchmark used nine alternating runs and one warmup on one pinned core. Each invocation decoded one image and emitted its complete pixels. The host ran other work at the same time.

| Fixture | Decoder | Median (ms) | Min (ms) | p95 (ms) | MB/s | Peak RSS | Speed vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2029.jpg, sequential | Pion | 8.701 | 7.664 | 10.475 | 10.03 | 2.53 MiB | 0.83× |
| 2029.jpg, sequential | zune-jpeg | 7.219 | 6.668 | 8.629 | 12.09 | 2.83 MiB | 1.00× |
| synthetic_image.jpg, progressive | Pion | 11.826 | 11.003 | 16.511 | 2.57 | 4.46 MiB | 0.77× |
| synthetic_image.jpg, progressive | zune-jpeg | 9.063 | 7.866 | 15.983 | 3.35 | 4.89 MiB | 1.00× |
| medium_horiz_samp_2500x1786.jpg, sequential | Pion | 76.555 | 68.627 | 88.893 | 11.32 | 15.55 MiB | 0.51× |
| medium_horiz_samp_2500x1786.jpg, sequential | zune-jpeg | 38.849 | 33.931 | 46.751 | 22.31 | 16.12 MiB | 1.00× |

The directory comparison exercises every top-level `.jpg` and `.jpeg` file
in PDF and raw modes, as well as the official output-color modes. The two
non-interleaved baseline 64×64 vectors with 4:2:0 or 4:4:0 sampling use an
independently verified layout. In zune-jpeg 0.5.15, the non-interleaved
baseline path writes one block row per iteration but multiplies its row
offset by the component's vertical sampling factor. This leaves alternate
luma rows empty. On the two fixtures, libjpeg RGB output differs from Pion by
at most 2 per channel and has mean absolute error 0.250 and 0.229. The zune
reference differs by up to 253 on both, with mean absolute errors 140.828 and
140.849. Package tests compare the gradient rows against libjpeg, and
`bench/compare.py` reports the independently checked vectors separately.
