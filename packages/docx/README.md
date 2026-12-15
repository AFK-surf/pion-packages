# `docx` — Pure-Pion Read-Only OOXML DOCX Document Structure Extractor

A 100% pure-Pion, zero-C-dependency, zero-`World`, Native + Wasm32 compatible read-only extractor for OOXML WordprocessingML (`.docx` / ECMA-376) archives, built directly on sibling packages [`zip`](../zip) and [`xml`](../xml).

## Features

- **Core API**:
  - `parse(data : Bytes) -> Result[DocxDocument, DocxError]`
  - `parse_with_limits(data : Bytes, limits : ParseLimits) -> Result[DocxDocument, DocxError]`
  - `to_plain_text(doc : DocxDocument) -> String`
  - `#into pub fn DocxError::to_string(self : DocxError) -> String`
- **Structured Extraction**:
  - **Metadata (`DocxMetadata`)**: extracts `title`, `creator`, `subject`, `description`, `created`, `modified` from `docProps/core.xml` (or custom core-properties target resolved via `_rels/.rels`).
  - **Paragraphs & Styles (`DocxParagraph`, `DocxRun`, `DocxRunStyle`)**:
    - Heading levels (`heading_level : Option[Int]`, 1-based: `1..6` via `Heading1..6` name/ID fallback, `1..9` via `w:outlineLvl` `0..8`, or `None` when `outlineLvl >= 9`) resolved via direct `w:outlineLvl`, cycle-safe `styles.xml` `basedOn` inheritance chains, and `Heading1..6` style ID/name fallbacks.
    - Multi-level bullet and ordered lists (`ListInfo`, `ListKind`) resolved via `word/numbering.xml` (`numId`, `ilvl`, `abstractNum`, `numFmt`, `w:lvlOverride`, and abstract-level `w:pStyle`), including `numId="0"` disabling and style-inherited `numPr`.
    - Inline runs with bold (`w:b`), italic (`w:i`), underline (`w:u`), strikethrough (`w:strike`/`w:dstrike`), monospace/code style hints (`rStyle` / `rFonts`), line breaks (`w:br`/`w:cr`), tabs (`w:tab`), external hyperlinks (`w:hyperlink r:id` resolved via `word/_rels/document.xml.rels`), and embedded image references (`a:blip r:embed` / `v:imagedata r:id`).
  - **Tables (`DocxTable`, `DocxTableRow`, `DocxTableCell`)**: header rows (`w:tblHeader`), horizontal merges (`grid_span`), vertical merges (`VMerge::None | Restart | Continue`), and arbitrarily nested cell blocks (`Array[DocxBlock]`, depth-bounded).
  - **Media (`DocxMedia`)**: extracts embedded binary media parts with `rel_id`, normalized OPC `target`, MIME `content_type` (via `[Content_Types].xml`), and raw `Bytes`.
- **Day-1 Security & Resource Hardening (`ParseLimits`)**:
  - Hard budgets for `max_archive_bytes`, `max_xml_bytes`, `max_total_uncompressed_bytes`, `max_entries`, `max_media_items`, `max_media_bytes`, `max_paragraphs`, `max_table_cells`, `max_nesting_depth`, and `max_text_bytes`.
  - Strict OPC path normalization rejecting `..` root traversal, backslashes, drive letters/colons, control characters, and unsafe extract paths (`DocxError::InvalidPath`).
  - Cycle-safe `styles.xml` `basedOn` traversal, XML DTD/XXE disabled by default (`allow_dtd = false`), and graceful handling of dangling `r:id` references.

## Verification

- **Unit & Security Suite**: `pionc test --json packages/docx` — **21 / 21** passing (functional OOXML extraction, inline `w:sdt` content controls, mixed text/image run order, XML comment filtering, `outlineLvl=9`, `w:lvlOverride` & `pStyle` numbering, plus adversarial zip bomb, limit, truncation, XXE, cyclic style, path traversal, and dangling `r:id` tests).
- **Wasm32 + Native 4-Mode Smoke**: `packages/docx/wasm_smoke` passes in Native debug/release and Wasm32 debug/release with byte-identical stdout SHA-256 (`5ada877d5e1b12d4e22f75a3c8ac48e60720eefc323844b3a0234b0d268f2d0e`).
- **8-Thread Concurrency Smoke**: `packages/docx/thread_smoke` passes (`threads=8 rounds=100 wrong=0`); `.pionsig` contains **0** `@pion-mut-global`.

## Head-to-Head Benchmark

Benchmarked on Linux x86-64 (Ryzen 7 PRO 8845HS) via `sh packages/docx/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, synthetic 80-section corpus with placeholder PNG bytes, mandatory stdout SHA-256 identity `5a86f0559cf03793b5c8d8909c69bc0f87142c5c7a50c2814804b22eb0472de6` over top-level block/paragraph/table counts, plain-text byte length, and FNV-1a 64-bit digest) against Rust `docx-rs 0.4.22` (`--release`, thin LTO):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_docx_rs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_docx_rs` (`0.4.22`) | 56.571 | 54.372 | 83.916 | 2.35 | 8.39 MiB | 1.00x (baseline) |
| `pion` (`packages/docx`) | 31.593 | 30.006 | 39.485 | 4.20 | 4.09 MiB | **1.79x** |
