# `xlsx` — Pure-Pion Read-Only OOXML XLSX / XLSM Spreadsheet Parser

A 100% pure-Pion, zero-C-dependency, zero-`World`, `ZERO_UNSAFE`, Native + Wasm32 compatible read-only parser for OOXML SpreadsheetML (`.xlsx` / `.xlsm`, ECMA-376 Part 1 & Part 2) workbooks, built directly on sibling packages [`zip`](../zip) and [`xml`](../xml).

## Features

- **Core API**:
  - `parse(data : Bytes) -> Result[XlsxWorkbook, XlsxError]`
  - `parse_with_limits(data : Bytes, limits : ParseLimits) -> Result[XlsxWorkbook, XlsxError]`
  - `col_to_letters(col : Int) -> String` / `parse_cell_ref(ref_str : String) -> Option[(Int, Int)]`
  - `cell_display_text(cell : XlsxCell) -> String`
  - `sheet_to_csv(sheet : XlsxSheet) -> String` (RFC 4180)
  - `to_plain_text(wb : XlsxWorkbook) -> String`
  - `#into pub fn XlsxError::to_string(self : XlsxError) -> String`
- **Structured SpreadsheetML Extraction**:
  - **Streaming XML Parsing**: parses `xl/sharedStrings.xml` and `xl/worksheets/sheetN.xml` with streaming `xml::Reader` to keep peak memory low on large workbooks; stores non-empty rows and cells sparsely and ignores spoofed `<dimension>` bounds.
  - **Workbook & Metadata (`XlsxWorkbook`, `XlsxMetadata`)**: resolves OPC relationships (`_rels/.rels`, `xl/_rels/workbook.xml.rels`) across both Transitional and Strict OOXML namespaces with case-insensitive part lookup (ECMA-376 Part 2 §A.3), extracts `docProps/core.xml` metadata, preserves sheet order and `Visible` / `Hidden` / `VeryHidden` states, skips chartsheets/dialogsheets cleanly, and safely ignores `xl/vbaProject.bin` in `.xlsm` archives.
  - **Cells, Shared Strings & Formulas (`XlsxCell`, `CellValue`)**: supports `s` (shared strings with rich-text `<r><t>` concatenation, phonetic `<rPh>` filtering, and `_xHHHH_` escape decoding), `inlineStr`, `str`, `n` (numeric), `b` (boolean), `e` (error), `d` (ISO-8601 date), omitted `r` sequential row/column attributes, out-of-order row/cell sorting, cached formula values, uncached formulas, and shared formula master definitions.
  - **Styles, Dates & Number Formatting (`CellStyle`)**: parses `xl/styles.xml` (`<numFmts>`, `<fonts>`, `<fills>`, `<cellXfs>`, `<alignment>`) and formats ECMA-376 built-in (`numFmtId` 0..49) and custom multi-section formats (1900 date system including Lotus 1-2-3 serial 60 leap bug, 1904 date system, `AM/PM`, elapsed `[h]:mm:ss`, weekdays, currency symbols including `[$¥-804]`, thousands grouping, percentages, scientific notation, and negative/zero sections).
  - **Layout Metadata**: extracts `<mergeCells>` (`CellRange`), `<pane>` frozen rows/columns (`FreezePane`), `<cols>` column widths & hidden flags (`ColumnInfo`), and row heights & hidden flags.
- **Day-1 Security & Resource Hardening (`ParseLimits`)**:
  - Explicit fail-closed budgets: `max_archive_bytes`, `max_entries`, `max_xml_bytes`, `max_total_uncompressed_bytes`, `max_sheets`, `max_shared_strings`, `max_cells_total`, `max_rows_per_sheet`, `max_cols_per_sheet`, `max_merge_cells`, `max_text_bytes`, and `max_nesting_depth`.
  - Optional preview truncation caps (`truncate_rows`, `truncate_cols`) that stop parsing past preview bounds and set `sheet.truncated_rows` / `sheet.truncated_cols` cleanly without failing the workbook.
  - Distinguishes OLE2 password-protected OOXML (`EncryptedPackage` / `EncryptionInfo`) and ZIP-level encrypted entries (`XlsxError::Encrypted`) from legacy binary `.xls` workbooks (`XlsxError::UnsupportedFormat`).
  - Strict OPC path sanitization rejecting `..` root escape, backslashes, drive colons, `?`/`#`, and control characters (`XlsxError::InvalidPath`), plus XML DTD/XXE disabled (`allow_dtd = false`).

## Provenance

Clean-room Pion implementation written from the public ECMA-376 (ISO/IEC 29500) Part 1 (SpreadsheetML) and Part 2 (Open Packaging Conventions) specifications, built on sibling packages `zip` and `xml`. No third-party source code was ported.

## Verification

- **Unit & Security Suite**: `pionc test --json packages/xlsx` and `pionc test --release --json packages/xlsx` — **18 / 18** passing (multi-sheet extraction, styles, 1900/1904 dates, custom formats, strict OOXML & `.xlsm`, out-of-order rows/cells, RFC 4180 sparse CSV, chartsheet skipping, OLE2 encrypted vs legacy `.xls`, ZIP bit-0 encryption, zip bomb / `max_xml_bytes`, all `ParseLimits` budgets, preview truncation, malformed XML & XXE/DTD, OPC path traversal, spoofed `<dimension>` / pane splits).
- **Static Audit & Lint**: `pionc audit --json packages/xlsx` reports `ZERO_UNSAFE` (`unsafe_fns: 0`, `extern_decls: 0`, `ambient_io_ops: []`); `pionc lint --json packages/xlsx` reports `0` diagnostics; `pionc emit-sig packages/xlsx` reports **0** `@pion-mut-global`.
- **Wasm32 + Native 4-Mode Smoke**: `packages/xlsx/wasm_smoke` passes in Native debug/release and Wasm32 debug/release with byte-identical stdout SHA-256 (`28e08aec8eb613481bc8f4cb0b28fe02ca43b2b426dcb1499ab0f8690b07cedd`).
- **8-Thread Concurrency Smoke**: `packages/xlsx/thread_smoke` passes (`threads=8 rounds=100 wrong=0`).

## Head-to-Head Benchmark

Benchmarked on macOS `Darwin arm64` via `sh packages/xlsx/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, purely synthetic 4-sheet × 500-row × 8-column workbook with shared strings, serial dates, currency formats, formulas, freeze panes, and merged cells, mandatory stdout SHA-256 identity `38806e35717be5ef75285f09d21b89815bcfc42a06501adc6f65c7bc3d77e9ee` over sheet/row/cell/merge counts and FNV-1a 64-bit value/date digest) against Python `openpyxl 3.1.5` (MIT):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `python_openpyxl`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `python_openpyxl` (`3.1.5`) | 503.801 | 501.141 | 510.639 | 1.03 | 66.39 MiB | 1.00x (baseline) |
| `pion` (`packages/xlsx`) | 57.329 | 57.148 | 57.487 | 9.02 | 5.59 MiB | **8.79x** |
