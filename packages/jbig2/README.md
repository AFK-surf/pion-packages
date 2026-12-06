# jbig2

Pure Pion ITU-T T.88 JBIG2 bilevel decoding, ported from [hayro-jbig2 0.4.0](https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/hayro-jbig2). Includes MQ and Huffman decoding, MMR, ordinary and refinement bitmaps, symbol dictionaries, text, pattern dictionaries, halftone, and embedded global dictionaries. The sole package dependency is `ccitt` for MMR.

`read_info` reads the first page's dimensions. `decode` decodes that page, and `decode_page` accepts a zero-based page index for standalone files. Both sequential and random-access file organizations are supported. For PDF use, set `Params.embedded` and supply the optional `JBIG2Globals` bytes in `Params.globals`. Rows are MSB-first and padded to whole bytes. One bits represent black.

The package uses Hayro's lenient baseline for PDF input. The limits bound output bitmap geometry, decoded symbol count, and newly decoded symbol pixel storage. Malformed immediate regions are recoverable when remaining segments can still be decoded.

## Verification

`bench/hayro-cases.json` lists the complete upstream integration fixture suite and expands multi-page cases into individual comparisons. Given the upstream fixture directory, the Rust and Pion benchmark drivers emit dimensions and the complete packed bitmap. Run `bench/compare.py` to compare every case.

```sh
pionc build --release -o /tmp/pion-jbig2 packages/jbig2/bench/pion
CARGO_TARGET_DIR=/tmp/jbig2-oracle cargo build --release --manifest-path packages/jbig2/bench/rust/Cargo.toml
python3 packages/jbig2/bench/compare.py /path/to/hayro/hayro-jbig2/tests/streams /tmp/pion-jbig2 /tmp/jbig2-oracle/release/jbig2-bench
```

The 184-case suite compared 400,845 packed bytes with zero differences. A separately split embedded page and its global stream compared another 2,289 bytes. In five alternating runs of the upstream `huffman_many_symbols.jbig2` input (12,780 bytes), Pion measured 29.086 ms median, 20.088 ms minimum, 61.963 ms p95, 0.44 MB/s and 17.89 MiB peak RSS. The Rust release decoder measured 25.284 ms median, 21.971 ms minimum, 27.665 ms p95, 0.51 MB/s and 13.47 MiB peak RSS. Stdout SHA-256 matched on every round.
