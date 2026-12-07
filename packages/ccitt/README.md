# ccitt

Pure Pion CCITT Group 3 (1D and mixed 2D) and Group 4 bilevel fax decoder. The decoding path and vectors are ported from [hayro-ccitt 0.5.0](https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def/hayro-ccitt) under the MIT license. There are no package dependencies.

`decode(data, params, limits)` returns a bitmap with MSB-first, byte-aligned rows. `black_is_1` selects polarity and the unused bits at the end of a row are zero. A positive `rows` is an upper bound, so an earlier end-of-block can yield fewer rows. A zero `rows` uses the pixel budget to bound output that terminates at end-of-block or EOF.

`decode_with_recovery(data, params, limits, damaged_rows_before_error)` also reports how many encoded bytes were consumed. Group 3 recovery uses EOL markers to resynchronize, preserving the decoded prefix of a damaged line and filling the remainder white. `decode` uses a zero recovery budget. Group 4 MMR decoding never resynchronizes at an EOL. The budget is an argument to preserve the W0 `Params` record used by downstream callers.

## Verification

`upstream_test.pion` ports all 55 upstream tests, including the packed pixels and consumed-byte checks. Its input vectors are unchanged and its PNG references are represented as packed bilevel bytes. Some packed references use byte-run compression in the test data.

The benchmark executables under `bench/` take the same arguments:

```text
<input> <columns> <rows> <k> <byte-align 0|1> <end-of-line 0|1> <end-of-block 0|1> <iterations>
```

They report decoded rows, bytes consumed and the entire packed bitmap in hex. For a guaranteed byte comparison during timing, run both through `scripts/bench_compare.py`.

Use `decode_with_pdf_recovery` for ISO 32000 `DamagedRowsBeforeError` substitution. For Group 3 with `end_of_line` enabled and `end_of_block` disabled, it copies the previous intact row or emits white if the damaged row is first or follows another damaged row.

Pion and the hayro-ccitt 0.5.0 release build emitted identical stdout across nine alternating rounds on one pinned Linux x86-64 core. The host ran other work at the same time.

| Group 4 stream | Decoder | Median (ms) | Min (ms) | p95 (ms) | Peak RSS | Speed vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| upstream `codes_g4.bin`, 5,200 × 400, 200 decodes | Pion | 23.007 | 21.279 | 35.167 | 3.51 MiB | 0.51× |
| | hayro-ccitt | 11.703 | 10.272 | 17.710 | 2.84 MiB | 1.00× |
| hayro `image_ccit_3.pdf`, 1,451 × 2,528, 100 decodes | Pion | 127.466 | 119.797 | 143.969 | 4.71 MiB | 0.97× |
| | hayro-ccitt | 123.738 | 106.856 | 134.314 | 3.76 MiB | 1.00× |
| hayro `image_ccit_4.pdf`, 2,336 × 2,857, 100 decodes | Pion | 147.452 | 143.334 | 173.711 | 7.07 MiB | 0.80× |
| | hayro-ccitt | 117.265 | 113.482 | 120.914 | 4.60 MiB | 1.00× |
