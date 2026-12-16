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

## 0.1.1 performance

Group 4 alternates two change buffers by row parity. Packing writes
only set spans in a zeroed row, retaining zero padding in either polarity.
The original decoder with the new hex formatter took 9.968 ms on the codes
workload. The timings below include formatting.

Median process time from 21 interleaved rounds on one Linux x86-64 core
([full comparison and hashes](../../BENCHMARKS.md)), 0.1.0 → 0.1.1.

- Group 4 codes ×200 11.592 → 7.259 ms (-37.38%), 1.172× vs Rust native.
- PDF 3 ×100 103.209 → 95.983 ms (-7.00%), 1.070× vs Rust native.
- PDF 4 ×100 111.735 → 100.213 ms (-10.31%), 1.111× vs Rust native.
