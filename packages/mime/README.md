# `mime` (`v0.3.0`)

Pure Pion, zero-dependency, Native + Wasm32 MIME Media-Type, Content-Disposition, HTTP `Accept` negotiation, `multipart/*` streaming codec, Quoted-Printable / RFC 2047 Encoded-Words, and magic-byte MIME sniffing engine (no `World` dependency).

Designed alongside Go 1.27 `mime` / `mime/multipart` / `mime/quotedprintable` and Rust `mime` / `infer`, covering RFC 2045, 2046, 2047, 2231, 5987, 6266, 7578, 9110, and WHATWG MIME Sniffing.

## Migrating from 0.2.4

`MediaType` is now an immutable, shareable value. Use the following replacements.

| 0.2.4 | 0.3.0 |
| --- | --- |
| `mt.type_name`, `mt.subtype` | `mt.type_name()`, `mt.subtype()` |
| `mt.params.length()` | `mt.param_count()` |
| `mt.params` | `mt.params()` returns a fresh array in input order |
| Public field construction | `mime::MediaType::new("text", "plain", ps)` |

To edit parameters, change the snapshot and construct a new value. The constructor copies the input, lowercases the type, subtype and names, and preserves value case. Use it with trusted tokens. Invalid tokens and parameter names containing `*` panic. For untrusted input, use `parse_media_type` and handle its `Result`. Pass an unfolded value without raw CR or LF. The parser rejects conflicting duplicates and coalesces equal duplicates. The constructor retains duplicates in order, so lookup returns the first match. As before, `to_string()` falls back to the essence if canonical formatting fails.

```pion
let ps = mt.params()
ps.push(mime::Param::new("version", "2"))
let updated = mime::MediaType::new(mt.type_name(), mt.subtype(), ps)
```

`essence()` returns the stored lowercase string. `param(name)` still ignores ASCII case. A single unescaped terminal value may retain the original header and allocate a slice on lookup. Two parameters fit inline, with an immutable array for any further entries. The 18 registered spellings share immutable results for a bare essence and the exact UTF-8 charset suffixes described in the [measurements](BENCHMARKS.md).

## Features

- **Media-Type & Parameter Codec (RFC 2045 / 9110 / 2231 / 5987)**:
  - `parse_media_type` / `format_media_type`: ASCII case normalization (`type/subtype` and parameter names lowercased), O(n) hash-indexed parameter & RFC 2231 continuation parsing (lazy `StrIndexMap` / `IntIndexMap`), MSIE backslash path preservation (unescaping `\` only before RFC 2045 `tspecials`), RFC 2231 continuations (`name*0=...; name*1=...`, mixed `*N*` / `*N`, empty charset `a*=''...`), RFC 5987/2231 charset-tagged extended parameters (`UTF-8`, `ISO-8859-1`, `US-ASCII`), RFC 6266 §4.3 fault-tolerant fallback (undecodable `filename*` / invalid RFC 2231 sections are skipped without failing the header), benign equal-value duplicate acceptance (`a*` wins over `a*0`), conflicting duplicate rejection, and canonical sorted formatting (rejecting `*` in parameter names so all output round-trips cleanly).
- **Content-Disposition (RFC 6266 / 5987)**:
  - `parse_content_disposition` / `format_content_disposition`: `inline`, `attachment`, `form-data`, with `filename*` taking precedence over plain `filename` per RFC 6266 §4.3 (and preserving `filename` fallback when `filename*` is undecodable).
  - `ContentDisposition::safe_filename()`: strips Unix/Windows path separators (`/` / `\`), C0/DEL/C1 controls (including U+0085 NEL), Unicode bidi override controls (`U+061C`, `U+200E..U+200F`, `U+202A..U+202E`, `U+2066..U+2069`), trailing dots/spaces, rejects NTFS ADS / drive-relative `:`, dotfiles (`.`, `..`, `.htaccess`), whitespace-only names, and Windows reserved DOS device names (`CON`, `PRN`, `AUX`, `NUL`, `COM1`–`COM9`, `LPT1`–`LPT9`, with any extension), and safely truncates to <= 255 bytes on a UTF-8 character boundary.
- **HTTP `Accept` Content Negotiation (RFC 9110 §12.5.1)**:
  - `parse_accept` / `negotiate_media_type`: deterministic integer thousandths quality weights (`q=0..=1000`), strict `q` validation, RFC 9110 specificity ordering (`type/sub;param > type/sub > type/* > */*`), explicit `q=0` exclusion, `accept-ext` handling after `q`, and fault-tolerant skipping of malformed items when other valid media ranges are present.
- **Multipart Streaming Reader & Writer (RFC 7578 / 2046)**:
  - `MultipartReader`: Two-Way (Crochemore-Perrin) + Horspool bad-character fast-skip strictly $O(N)$ worst-case boundary search, zero-copy `Bytes::slice` part bodies, RFC 2046 §5.1.1 EOL mode locking from the first boundary line (CRLF messages ignore bare `\n--boundary` inside bodies), strict closing delimiter validation (rejects `--boundary--garbage`), strict part header NUL/CTL rejection, transport padding, preamble/epilogue accessors, nested multipart support, and configurable `MultipartLimits { max_parts, max_headers_per_part, max_header_bytes, max_part_bytes, max_params_per_header }`.
  - `MultipartWriter`: RFC 2046 §5.1.1 boundary validation (1..=70 chars, valid `bchars`, no trailing space/CR/LF/quotes), `MultipartWriter::from_random_bytes` entropy-based boundary constructor (`World`-free), CRLF/NUL injection defense on all part headers, and body delimiter-injection rejection on `write_part` / `write_field` / `write_file`.
- **Quoted-Printable (RFC 2045 §6.7) & RFC 2047 Encoded-Words**:
  - `qp_decode` / `qp_decode_str` / `qp_encode` / `qp_encode_binary`: 256-entry LUT decoding, soft line breaks (`=\r\n`, `=\n`, trailing `=` at EOF), RFC 2045 §6.7 literal passthrough for malformed `=` sequences, NUL/CTL rejection, trailing whitespace stripping/encoding, 76-column soft wrapping.
  - `decode_rfc2047` / `decode_rfc2047_word` / `encode_rfc2047_q` / `encode_rfc2047_b`: `=?charset?B/Q?...?=` with built-in zero-dependency Base64, RFC 2047 §6.2 adjacent encoded-word whitespace folding, cross-word multi-byte UTF-8 joining for adjacent same-charset words, and UTF-8 character-safe <=75-column splitting.
- **Extension Mapping & Magic-Byte Sniffing**:
  - `mime_from_extension` / `extension_from_mime` / `sniff_mime`: first-byte dispatched magic detection for 40+ formats (PNG, JPEG, GIF, WebP, BMP, ICO, AVIF, HEIF, TIFF, PSD, JXL, PDF, PostScript, RTF, ZIP, GZIP, ZSTD, BZIP2, XZ, 7z, RAR, LZ4, CAB, DEB, TAR, WASM, ELF, Mach-O, Java `.class`, PE, CRX, DICOM, SWF, MP4/ISO-BMFF, M4A, QuickTime, 3GP, WebM, Matroska, AVI, MP3, AAC, OGG, FLAC, WAV, MIDI, WOFF, WOFF2, TTF, OTF, SQLite), WHATWG tag-terminating HTML/XML/JSON, UTF-8/UTF-16 BOM text, and `application/octet-stream` fallback. The WHATWG sniffer never returns `image/svg+xml`.
  - `sniff_type(data : Bytes) -> Option[FileType]` returns the detected format's `mime`, `extension` (without the dot), and `matcher_type`. Use it to identify files from bytes, including SVG root tags, Ogg Opus and Vorbis, JPEG 2000, and the document and archive formats below. An unrecognized signature returns `None`. The category helpers are `is_image`, `is_video`, `is_audio`, `is_archive`, `is_document` (including ebooks), and `is_font`. Generic Ogg is in the audio family and returns `application/ogg`.
  - For ZIP, `sniff_type` follows at most 32 local headers within the first 64 KiB and reads only filenames and a stored `mimetype` when it is the first entry. It identifies DOCX, XLSX, PPTX, ODT, ODS, ODP, EPUB, and JAR. It stops when a data descriptor, ZIP64 size, or out-of-window member prevents locating the next local header. Recognition falls back to ZIP when no subtype is established within the scan. No entry is decompressed.
  - Legacy Word, Excel, and PowerPoint are identified from the first compound-file directory sector within the first 64 KiB. Other recognized compound-file containers return `application/x-ole-storage`.
  - All three original APIs retain their existing behavior and mappings. The extension lookups also cover the added formats. Some aliases share a mapping, including `.oga` and `.ogg`.

## Security & Red-Team Defenses

The MIME parsers report malformed headers and bodies through `Err(MimeError)`. Both file sniffers check bounds before reading signatures or metadata.

- **Periodic & Near-Miss Boundary DoS ($O(N)$ worst case)**: Two-Way (Crochemore-Perrin) + Horspool skip guarantees linear-time scanning on both 10 MB near-miss payloads and 8 MiB periodic `a`×70 worst-case boundaries (**16.8 ms vs Go 20.4 ms**).
- **Quadratic Parameter Bomb Defense ($O(n)$)**: Hash-indexed parameter & RFC 2231 continuation assembly eliminates $O(n^2)$ CPU DoS (64 × 60 KiB RFC 2231 headers: **136.4 ms vs Go 184.0 ms**), reinforced by `MultipartLimits::max_params_per_header`.
- **Multipart Smuggling & Writer Injection**: First-boundary EOL mode locking prevents bare-LF part smuggling in CRLF messages; `--boundary--garbage` and part-header NUL/CTLs are rejected; `MultipartWriter` rejects body boundary injection and offers `from_random_bytes`.
- **XSS & Filename Spoofing**: `sniff_mime` applies WHATWG HTML tag-terminating bytes. `sniff_type` is for file identification, including scriptable formats such as SVG. `safe_filename()` neutralizes path traversal, Windows DOS devices, trailing dots/spaces, NTFS ADS `:`, bidi overrides, C0/C1 controls, dotfiles, and >255-byte names.
- **Resource Exhaustion Defense**: 100,000 empty parts bomb immediately fails with `MimeError::TooManyParts`; oversized part headers/bodies fail with `HeaderTooLarge`, `TooManyHeaders`, or `PartTooLarge` without OOM.
- **Total Sniffer**: Empty, 1-byte, truncated magic prefixes, and all-zero buffers are bounds-checked with zero panics.

## Quick Start

```pion
import "mime"

// 1. Parse Media-Type & RFC 2231 parameters
let mt = mime::parse_media_type("TEXT/HTML; charset=UTF-8; title*=UTF-8''%E4%B8%AD%E6%96%87")

// 2. Content-Disposition with safe filename extraction
let cd = mime::parse_content_disposition("attachment; filename=\"../../etc/passwd\"; filename*=UTF-8''report.pdf")

// 3. HTTP Accept negotiation
let chosen = mime::negotiate_media_type("text/plain;q=0.5, application/json;q=0.9", ["text/plain", "application/json"])

// 4. Multipart write & zero-copy read
let w = match mime::MultipartWriter::new("my-boundary") { Ok(x) => x, Err(_) => ... }
let _ = w.write_field("user", "alice")
let payload = w.finish()
let r = match mime::MultipartReader::new(payload, "my-boundary") { Ok(x) => x, Err(_) => ... }
let parts = r.read_all()

// 5. Magic-byte sniffing
let content_type = mime::sniff_mime(raw_bytes)
let format = mime::sniff_type(raw_bytes)
```

## Verification

Pion `eddb5a0e` passed 49/49 package tests in Native and Wasm32 debug and release. The four `wasm_smoke` outputs have SHA-256 `0039111fe564045e7ee4c4705f6d65657acae8cebcd0b02aa809cb531be6612d`. Native `thread_smoke` reported `wrong=0` with eight workers over 1,000 rounds each. Lean extraction is byte-identical to the previous release.
The media-type differential test checks 76,320 parameter combinations against the full parser in each mode, including extended keys, duplicate names, escapes, non-ASCII values and token boundaries. See the [benchmark report](../../BENCHMARKS.md#mime) for separate original and zero-copy hash measurements.

The audit ran 40,500 cases across 11 groups, with identical outputs in all four Pion modes. Against 0.2.4, all 83 changed outputs contained raw CR or LF. Fourteen previously accepted inputs now fail and 69 failures report a different error. On 5,000 media-type cases, Go agreed on 4,369 normalized results and Rust agreed on 3,769 accept/reject decisions. The libraries differ on extended parameters, invalid input and duplicate handling.

## Formal Verification (Lean 4)

Run `sh packages/mime/proofs/run_proofs.sh` (or `sh scripts/verify-lean.sh mime`) to extract `packages/mime/src/*.pion` via `pionc extract-lean` and machine-check **22 production theorems** (`0 sorry`, `0 admit`, `0 native_decide`, `0 bv_decide`, only `{propext, Classical.choice, Quot.sound}`):

- **Hex, Case Normalization & Quoted-Printable Codec (`MimeProofs/Codec.lean`, 11 theorems)**: `hex_upper_digit` / `hex_nibble_val` 4-bit roundtrip bijection, bounds (`-1` or `0..15`) & case-insensitivity; `ascii_lower_byte` idempotence & uppercase elimination; RFC 2045 §6.7 Quoted-Printable nibble bounds & full 8-bit byte pack/unpack bijection, literal encoder exclusion of `=`/CTLs/DEL/non-ASCII & trailing whitespace before EOL, decoder NUL/C0/DEL rejection, and 76-column soft-wrap bound (`col + width ≤ 75`).
- **RFC Grammars & Filename Security (`MimeProofs/GrammarSecurity.lean`, 11 theorems)**: RFC 5987 `attr-char ⊂ tchar` strict inclusion & exclusion of `'`, `*`, `%`; RFC 9110 `tchar` rejection of CTLs/SP/non-ASCII/`/`/`;`/`=`/`"`; RFC 2046 `bcharsnospace` rejection of CTLs/SP/non-ASCII/`"`/`\`; alphanumeric acceptance across all three grammars; RFC 6266 `safe_filename` path separator, C0/DEL stripping (preserving printable ASCII), UTF-8 C1 (`C2 80..9F`) exact characterization, and detection of 3-byte UTF-8 bidirectional formatting controls (`U+202E`, `U+202D`, `U+2066`, `U+2069`).
- **Native vs Lean Differential**: `45/45` cases byte-identical (`diff -u` exit `0`).

## Head-to-Head Benchmarks

Run `sh packages/mime/bench/run_bench.sh` and `sh packages/mime/bench/run_sniff_type.sh <output-directory>`. References are Go stdlib, Rust `mime 0.3.18`, `infer 0.16.0` for magic bytes and `infer 0.22.0` for structured files.

[0.3.0 measurements](BENCHMARKS.md) cover both hash drivers. On 200,000 media types the original driver measured 0.974× Rust and 3.913× Go by paired wall time. Hashing directly from strings measured 1.056× Rust and 4.242× Go. The original Rust comparison includes parity in its 95% interval. Direct-hash managed allocation fell from 27.109 MB to 4.874 MB.

### Historical v0.1.0 Red-Team Adversarial Performance Probes (`sh packages/mime/audit/run_audit.sh perf`)

All probes verified with identical stdout SHA-256 against Go 1.27 (`--warmup 1 --rounds 5`):

| Adversarial Probe | Pion Before | Pion After | Go 1.27 | Pion/Go (After) |
| --- | ---: | ---: | ---: | ---: |
| 8 MiB random body (typical) | 19.7 ms | **13.2 ms** | 19.1 ms | **0.7x** (faster) |
| 8 MiB near-miss (`--boundary1234567890`) | 19.6 ms | **14.5 ms** | 17.1 ms | **0.9x** (faster) |
| **P1-4**: 8 MiB periodic worst case (`a`×70) | 576.7 ms | **16.8 ms** | 20.4 ms | **0.8x** (faster, **34× speedup**) |
| 1000 tiny parts fan-out | — | **10.8 ms** | 14.4 ms | **0.7x** (faster) |
| **P0-1**: 64 × 60 KiB plain-param bomb | 4,646 ms | **75.8 ms** | 50.5 ms | **1.5x** (**61× speedup**) |
| **P0-1**: 64 × 60 KiB RFC 2231 param bomb | 13,171 ms | **136.4 ms** | 184.0 ms | **0.7x** (faster, **96× speedup**) |
| Wasm32 release: `bmh_worst_8.bin` | 2.43 s | **0.09 s** | — | **27× speedup** |
| Wasm32 release: `mp_cont_bomb.bin` | 12.02 s | **0.31 s** | — | **39× speedup** |
