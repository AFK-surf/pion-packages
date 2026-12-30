# Red-team audit: `packages/csv` (Pion) vs Rust `csv =1.4.0` / Go `encoding/csv`

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/csv/audit/REPORT.md) · Audited revision: `dab6e75`

- Findings by severity: p1: 4, p2: 5, unspecified: 7. Recorded status: unspecified: 16.
- Disposition: no later disposition recorded for 16 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

Target: `AFK-surf/pion-packages` `origin/feat/pkg-csv` @ `dab6e75`, branch `audit/redteam-csv`.
Nothing outside `packages/csv/audit/` was changed.

| reference | version | used for |
| --- | --- | --- |
| Rust `csv` | **1.4.0** (resolves `csv-core` **0.1.13**, pinned in `tools/rust_ref/Cargo.lock`) | every behaviour claim (reader + writer), benchmarks |
| Go `encoding/csv` | go 1.27.3 stdlib | benchmarks |

node 24.22. The machine is shared (load average 14-17 during the runs). Benchmarks are interleaved
`scripts/bench_compare.py` runs (warmup 1, 5 rounds, stdout SHA-256 identical across all implementations);
conclusions only rely on gaps far larger than the run-to-run spread (~5-10 %).

## Summary

| id | sev | finding | evidence |
| --- | --- | --- | --- |
| F1 | **P1** | `has_headers=false`: if `headers()` fails on row 1 (bad UTF-8), `read_record` silently skips row 1 | `f1_*`, probe F1, fuzz (60 minimized groups) |
| F2 | **P1** | `RecordTooLarge` / `TooManyFields` do not consume the record: an error-skipping loop never terminates | `f2_*`, `f2b_*` |
| F3 | **P1** | default `Limits` reject ordinary files: 10,000,001 rows or 65,537 columns fail with `CsvConfig::default()` | `f3_*`, `f3b_*`, `run_audit.sh bench` (20 MB file) |
| F4 | **P1** | writer: a zero-field record is written as a blank line and vanishes on read-back (Rust writes `""`) | `f4_*`, probe F4 |
| P1-perf | **P1** | README's "Pion ~ Go, Rust 1.22x" holds only for its 15 MB, 2-pass, default-config corpus; on 7 of 9 other workloads Pion is 1.8-2.7x slower than like-for-like Rust, and slower than Go in 8 of 9 | bench tables below |
| F5 | P2 | `Position.line` differs between `from_string` and `from_bytes` (custom terminator + newline in quoted field; Rust is wrong here too) | `f5_*`, fuzz (43 groups, all position-only) |
| F6 | P2 | `Trim` is ASCII-only; Rust `StringRecord::trim` strips Unicode White_Space (`\x0B`, U+00A0, U+0085, U+2028, U+3000) | `f6_*`, probe F6 |
| F7 | P2 | `QuoteStyle::NonNumeric` quotes `NaN` / `inf` / `-inf` / `Infinity`; Rust writes them bare | `f7_*`, fuzz (505 cases) |
| F8 | P2 | `QuoteStyle::Never` + single empty field writes a blank line (row lost); Rust writes `""` | `f8_*`, fuzz (174 cases) |
| F9 | P2 | `has_headers=true`: a header with bad UTF-8 loses its field count; data rows are length-checked against row 2 instead | `f9_*`, fuzz residual (127 cases) |
| P2-perf | P2 | fast path is skipped until the last 16 MiB of any input > 16 MiB (1.14-1.22x); slow path 2x slower than Rust on `;`, escapes, wide rows, `from_bytes`; 1.65x Rust's memory in `read_all` | bench tables below |
| D1-D7 | - | divergences where Pion is at least as good as Rust (positions, comment termination, LF terminator, ...) | `d1_*`, `d3_*`, probes D1-D7 |

What held up (no finding): the quote/escape state machine (mid-field quotes, text after a closing quote,
`""`, `\"`, escape outside quotes, escaped newline, `quoting=false`, `double_quote=false`, trim vs quotes),
comment detection position, BOM stripping, strict UTF-8 validation (`F4 90 80 80`, overlong, surrogates,
lone continuation, truncation, 4-byte window edge, exact `field` / `valid_up_to`), `Record` reuse after
errors (no stale spans), the writer's quoting rules (comment char, custom escape, `Terminator::Any`),
round trip (6,400 written outputs re-read by both libraries: 0 lossy), wasm32 (133,816 differential runs
byte-identical to native), and DoS scaling (every adversarial pattern linear).

---

## P1

### F1 — `has_headers = false`: row 1 silently dropped after a `headers()` error

`src/reader.pion:1915-1918` caches the header error (`headers_err`) but never sets `pending_first`, and
`read_record` only re-reads the header for `has_headers = true` (`:1935`). So with `has_headers = false`
(row 1 is data) and invalid UTF-8 in row 1, the caller that does `headers()` then loops `read_record`
never sees row 1 nor its error.

```
probe F1  cfg: has_headers=false  input: b'\xff,b\na,b\n'
  rust        HE U8 0 0 @ 0 1 0 | E U8 0 0 @ 4 2 1 | R ['a','b']
  pion bytes  HE U8 0 0 @ 0 1 0 |                     R ['a','b']        <- row 1 vanished, no error
```

Fix direction: on header error with `has_headers = false`, keep the error pending for the first
`read_record` call (Rust: `read_byte_record` re-yields the cached first row).

### F2 — limit errors never advance: error-skipping loops spin forever

`TooManyFields` (`src/reader.pion:614-622`) and `RecordTooLarge` (`:784-794`, `:847-855`, `:901-911`, and
the bytes path `:1121`, `:1209`, `:1326`) `return Err(..)` before `self.offset = i` (`:960`), so the next
`read_record` re-scans the same record and returns the same error at the same byte. The package's own
suite documents "error + continue" as the recovery pattern (`rust_csv_unequal_lengths_and_continue`); with
these two errors that pattern is an infinite loop — a DoS for any service that skips bad rows and sets a
limit (which is what the limits are for). Rust and Go consume the offending record on every error.

`f2_*`: `max_record_bytes = 8`, input `0123456789abcdef\nok\n` → 5 calls, 5 x `RecordTooLarge @ byte 0`,
`ok` never reached. `f2b_*`: same with `max_fields_per_record = 3`.

Fix direction: skip to the end of the offending record (or at least past `scan_limit`) before returning.

### F3 — default `Limits` reject legitimate files

`Limits::default()` (`src/types.pion:36-42`) is applied by `CsvConfig::default()`: `max_records =
10,000,000`, `max_fields_per_record = 65,536`, `max_record_bytes = 16 MiB`. A 20 MB file of
10,000,001 one-column rows fails:

```
run_audit.sh bench:  pion_adv default many_rows.csv  -> parse error: csv: record count exceeded limit 10000000
                     rust_bench default byte many_rows.csv -> records=10000000 (+ header)
```

`f3b_*`: a 70,000-column row (genomics / sensor matrices) → `TooManyFields(65536)`. Neither Rust nor Go has
any such limit. `max_records` in particular protects nothing a streaming reader needs (memory per record
is already bounded by `max_record_bytes`), it only breaks large exports. Fix direction: limits opt-in
(`Limits::unlimited()` default, `Limits::strict()` preset), or at least `max_records = 0`.

### F4 — writer drops zero-field records

`Writer::write_record([])` (`src/writer.pion:361`, the `if n > 0` hot paths at `:391` / `:463`) writes only
the terminator. Every CSV reader, Pion's included, skips blank lines, so the record disappears and all
following row numbers shift. csv-core's `Writer::terminator` writes `""` when `record_bytes == 0`.

```
probe F4  records=[[a], [], [b]]
  rust  W b'a\r\n""\r\nb\r\n'
  pion  W b'a\r\n\r\nb\r\n'        -> read back: 2 records instead of 3
```

### P1-perf — the published benchmark is the best case

`packages/csv/README.md` reports Pion 1.01x Go and Rust 1.22x Pion on one 15.4 MB corpus read twice.
That reproduces (`bench/run_bench.sh`: Pion 87.4 ms, Rust 72.9, Go 88.6), but it is the single most
favourable setup:

1. the corpus is just under `max_record_bytes` (16 MiB), the only size where the fast path covers the
   whole input (P2-perf a);
2. Pion `from_string` does **no** UTF-8 validation while the Rust side uses `StringRecord` (validates
   every record): the like-for-like pairs are Pion `from_string` vs Rust `ByteRecord`, and Pion
   `from_bytes` vs Rust `StringRecord`;
3. only the default config (`,` `"` no trim/comment/escape) is measured: every other config takes the
   slow path.

Adversarial and like-for-like results (`run_audit.sh bench`, median ms, peak RSS; baseline `rust_byte`):

| corpus (size) / mode | Pion | Rust `StringRecord` | Rust `ByteRecord` | Go | Pion vs Rust (like-for-like) | Pion vs Go |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| mixed 15 MB, default (README corpus, 1 pass) | 51.7 / 31 MiB | 39.7 | 35.5 / 17 MiB | 48.4 | 1.45x slower | 1.07x slower |
| mixed 77 MB, default | 256.5 / 149 MiB | 164.8 | 141.2 / 76 MiB | 202.8 | 1.82x slower | 1.26x slower |
| mixed 77 MB, `from_bytes` (validated) | 377.1 | 164.0 | 141.5 | 201.0 | **2.30x** slower (vs `StringRecord`) | 1.88x slower |
| mixed 77 MB, every field as `String` (`Record::fields()`) | 344.0 | 359.2 | - | 203.9 | 0.96x (Pion faster) | 1.69x slower |
| heavy `""` quoting 52 MB | 210.5 / 101 MiB | 102.2 | 104.9 / 51 MiB | 177.0 | **2.01x** slower | 1.19x slower |
| 1,000 columns x 20k rows, 58 MB | 258.4 / 112 MiB | 121.5 | 119.7 / 57 MiB | 267.9 | **2.16x** slower | 0.96x (Pion faster) |
| `;` delimiter 55 MB | 206.4 / 107 MiB | 115.9 | 97.8 / 54 MiB | 155.5 | **2.11x** slower | 1.33x slower |
| `Trim::All` + `#` comment 64 MB | 145.0 / 124 MiB | 282.8 | 193.3 / 63 MiB | 111.2 | 0.75x (Pion faster) | 1.30x slower |
| escape `\` + `double_quote=false` 22 MB | 114.9 / 44 MiB | 45.4 | 42.7 / 23 MiB | n/a | **2.69x** slower | - |
| `read_all` 2M x 10 one-byte fields, 40 MB | 475.6 / **852 MiB** | 271.4 | 265.4 / 518 MiB | 397.6 / 520 MiB | 1.79x slower, **1.65x memory** | 1.20x slower |
| 1M one-byte records (dos probe, 4N) | 120.4 | - | 34.1 | - | **3.5x** slower | - |

All rows: stdout SHA-256 identical across implementations. Pion's peak RSS is ~2x the input in every
streaming row; the Go driver has the same ~2x (it converts the file to a `string`), Rust reads once. That
part is the runner's `fs_read` copy, not `packages/csv` — but `read_all` (1.65x Rust) is the package's own
per-record overhead (`Record` struct + `Array[Int]` spans of 16 bytes per field).

Where Pion wins: `Trim::All` + comment (1.33x faster than Rust `ByteRecord`, 1.95x faster than
`StringRecord`, whose Unicode `trim` reallocates every record) and field materialization vs Rust
`StringRecord` + `String::from`.

## P2

### F5 — line numbers depend on the input type

With `Terminator::Any(b)`, `build_read_lut` (`src/reader.pion:107-110`) sets no `cls_lf` / `cls_cr`, so the
4-byte window of the String path (`quote_stop_mask`, `:606`, loop at `:633-643`) skips newlines inside
quoted fields without counting them, while the Bytes path (`:1193-1201`) checks every byte. The same
document gets different `Position.line` values from `from_string` and `from_bytes`:

```
probe F5  cfg: term=Any(0x1E)  input: b'"abc\ndefghijk"\x1ec\x1e'   (position line of record 2)
  pion from_bytes 2      pion from_string 1      rust 1
```

Rust is no reference here: csv-core's `scan_and_copy` fast scan (`csv-core-0.1.13/src/reader.rs:679`)
skips the `\n` without counting it too (its byte-by-byte path at `:665` counts). Pion's own convention
(count every line break, used by `from_bytes` and by `d1_*`) gives 2; `f5_*` asserts both paths say 2.
Fuzz: 43 minimized groups, all position-only. Unquoted fields with `Terminator::Any` and an embedded `\n`
are counted by neither Pion path.

### F6 — `Trim` is ASCII-only

`ascii_ws_lut` (`src/reader.pion:62-72`) trims ` \t\n\x0C\r`. Pion returns `String` fields, and Rust's
`StringRecord::trim` (`csv-1.4.0/src/string_record.rs:428-441`) uses `str::trim`, i.e. Unicode
White_Space, which also includes `\x0B`, U+0085, U+00A0, U+2028, U+3000 (common in CJK / spreadsheet
exports). Probe F6: Rust `['a','b','c','d']`, Pion `['\x0ba\x0b', '\xa0b\xa0', '　c　', '\x85d ']`.
(Rust's `ByteRecord::trim` is ASCII-only, so either answer exists upstream; the `String` API should match
`StringRecord`, or the README should say ASCII.)

### F7 — `NonNumeric` disagrees with Rust on `NaN` / `inf`

`span_is_numeric` (`src/writer.pion:103`) is a decimal grammar; csv-core's `is_non_numeric` is
`s.parse::<f64>().is_err() && s.parse::<i128>().is_err()`, which accepts `NaN`, `inf`, `-inf`, `Infinity`
(case-insensitive). Pion quotes them; output differs from Rust byte-for-byte (505 of 10,000 writer fuzz
cases). Everything else matched: `1e5 -0.5 .5 5. +7` bare, `0x10 "" " 123" 1_000` quoted, and both write
`1.5` bare with delimiter `.` (shared, lossy in both).

### F8 — `QuoteStyle::Never` + single empty field loses the row

`src/writer.pion:378-383` (and `:567`) skip the `""` for `Never`. csv-core writes `""` whenever
`record_bytes == 0`, regardless of style (its doc comment says otherwise, the code does this). Pion's
output `x\n\n` reads back as one record. 174 of 10,000 writer fuzz cases.

### F9 — header UTF-8 error drops the header's field count

Same spot as F1 (`src/reader.pion:1915-1918`): on a header error `expected_len` is never set, so with
`has_headers = true, flexible = false` the first *data* row defines the expected length. Probe F9 input
`\xff,b\nx\n`: Rust `HE U8 | E UL 2 1`, Pion `HE U8 | R ['x']`. 127 residual fuzz cases.

### P2-perf

a. **16 MiB fast-path cliff.** `read_record_fast` hands every record to the slow
   `read_raw_record_string` while more than `max_record_bytes` of input remain (`src/reader.pion:1492`),
   so on a 77 MB file only the last 16 MiB are parsed by the fast path:
   `max_record_bytes = 0` makes the same file 1.14-1.22x faster (`fast-path cliff` table in
   `logs/bench.md`; 15 MB corpus: 1.02x, i.e. no cliff). The bound check could be done per record instead.
b. **Non-default configs are 2.0-2.7x slower than Rust** (`;`, escape, heavy `""`, 1,000 columns): they
   all run the generic LUT path with per-field `StringBuilder` promotion.
c. **`from_bytes` costs 1.47x `from_string`** (377 vs 257 ms): the Bytes path copies quoted fields byte by
   byte (`write_bytes_slice`, `:983-990`) and copies every record (`raw.slice(..).to_string()`, `:1426`)
   before validating.
d. **Per-record overhead**: 1M one-byte records take 3.5x Rust (dos probe), `read_all` uses 1.65x Rust's
   memory.

### Not attributed to `packages/csv`

- `Reader::from_string` trusts its `String` to be UTF-8, but `Bytes::to_string()` does not validate
  (`pion_cli` feeding `b'a,"b\xff"'` through `from_string` yields a field containing a raw `0xFF`). That is
  a String invariant of the language/runtime; `from_bytes` validates correctly.
- Peak RSS ~2x input in streaming benchmarks: the `fs_read` copy in the drivers (Go's driver does the same).

## Divergences where Pion is at least as good (no fix needed; pinned by `d1_*`, `d3_*`, probes)

| id | Pion | Rust csv 1.4.0 |
| --- | --- | --- |
| D1 | record `Position` = first byte of the record itself; `\r`, `\n`, `\r\n` each count one line; BOM counted in `byte` | position = where the previous record ended (before skipped blank / comment lines and the BOM); only `\n` counts (`a\n\n\nb`: Pion `b@4:4`, Rust `b@2:2`) |
| D2 | `Terminator::LF` in the reader behaves exactly like `CRLF` (`\r` alone ends a record) | has no LF; `Any(b'\n')` keeps `\r` as data |
| D3 | a comment line ends at the record terminator (`\r`, `\r\n`, `\n` or `Any(b)`) | ends only at `\n`: `#` at EOF yields a phantom `[""]` record; `comment` + `Any(0x1E)` returns `[""]` for `#x\x1ea\nb\x1ec\x1e` (Pion: `[a\nb]`, `[c]`) |
| D4 | `has_headers=false, Trim::Fields`: `headers()` is trimmed like the record it is | `headers()` untrimmed, the same row via `read_record` trimmed |
| D5 | unclosed quote is an error by default (`allow_unclosed_quotes` to opt out), like Go | always lenient |
| D6 | writer checks `UnequalLengths` before writing anything | writes the fields, then errors in `write_terminator` |
| D7 | a record with both wrong length and bad UTF-8 reports `InvalidUtf8` | reports `UnequalLengths` (checked on bytes first) |

(D6 is from reading `csv-1.4.0/src/writer.rs:918-927, 1128-1129`; the differential driver stops at the first writer error so it
does not compare partial output.)
