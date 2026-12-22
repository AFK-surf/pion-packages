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

## 0.1.2

MQ contexts carry the probability estimate, transitions and most probable symbol
in one word. The nominal template 0 loop decodes 32 white pixels together only
when both prior rows, the label and the interval guarantee that no state changes.
The [rendering report](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-012.md) covers four scanned pages.
The standalone upstream comparison still has 183 exact cases and one tolerance check.

## 0.1.1 performance

Symbol Huffman tables keep IDs grouped by code length. Unused codes
still advance the ID. The 184 upstream cases include 183 exact comparisons
(401,109 bytes) and one malformed-input tolerance check.

Median process time from 21 interleaved rounds on one Linux x86-64 core
([full comparison and hashes](../../BENCHMARKS.md)), 0.1.0 → 0.1.1.

- JBIG2 20.188 → 15.962 ms (-20.94%), 1.199× vs Rust native.
