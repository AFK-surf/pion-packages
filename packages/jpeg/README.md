# jpeg

Pure Pion, dependency-free ITU-T T.81 JPEG decoding for 8-bit baseline, extended sequential and progressive Huffman DCT. Scans can be interleaved or component-by-component. The decoder accepts restart markers, AVI1 abbreviated Huffman tables and Adobe APP14 color transforms.

`read_info` returns dimensions, component count and precision from the frame header without allocating sample buffers. `decode` returns tightly packed 8-bit component samples in top-to-bottom row order. The default transform produces grayscale, RGB or CMYK from the frame and Adobe marker. A transform of zero preserves the stored components, including YCbCr and YCCK. A transform of one applies the YCbCr or YCCK conversion explicitly. The YCCK-to-CMYK conversion follows the Hayro PDF adapter.

The entropy, IDCT and interpolation routines draw from the MIT-licensed [Invar JPEG decoder](https://github.com/AFK-surf/invar/blob/bdb60540ebff37474fdce898aa0b9a1d3c5cac9b/packages/pixels/src/jpeg_decode.pion). Expected sample bytes come from [zune-jpeg 0.5.15](https://github.com/etemesi254/zune-image/tree/31d81fed7551c8ccea456d9d8e2b1fd8bebb6995/crates/zune-jpeg) with scalar features. See `LICENSE` and `LICENSE-INVAR`.

## Verification

`upstream_test.pion` checks the exact packed bytes of small sequential, progressive, restart and CMYK fixtures. The external comparator in `bench/compare.py` runs every case from the upstream 0.5.15 fixture manifest, plus extra PDF component cases, without adding the multi-megabyte images to this repository.

```sh
pionc build --release -o /tmp/pion-jpeg packages/jpeg/bench/pion
CARGO_TARGET_DIR=/tmp/jpeg-oracle cargo build --release --manifest-path packages/jpeg/bench/rust/Cargo.toml
python3 packages/jpeg/bench/compare.py /path/to/zune-image/test-images/jpeg /tmp/pion-jpeg /tmp/jpeg-oracle/release/jpeg-bench
```

The Linux x86-64 byte-verified benchmark used five alternating runs and one warmup. Each invocation decoded one image and emitted its complete pixels.

| Fixture | Decoder | Median (ms) | Min (ms) | p95 (ms) | MB/s | Peak RSS | Speed vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2029.jpg, sequential | Pion | 13.698 | 12.892 | 15.072 | 6.37 | 5.14 MiB | 0.48× |
| 2029.jpg, sequential | zune-jpeg | 6.508 | 6.340 | 9.149 | 13.40 | 2.77 MiB | 1.00× |
| synthetic_image.jpg, progressive | Pion | 22.199 | 20.040 | 35.247 | 1.37 | 12.27 MiB | 0.48× |
| synthetic_image.jpg, progressive | zune-jpeg | 10.564 | 8.571 | 15.485 | 2.87 | 5.00 MiB | 1.00× |
