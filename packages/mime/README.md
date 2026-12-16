# `mime` (`v0.2.4`)

Pure Pion, zero-dependency, Native + Wasm32 MIME Media-Type, Content-Disposition, HTTP `Accept` negotiation, `multipart/*` streaming codec, Quoted-Printable / RFC 2047 Encoded-Words, and magic-byte MIME sniffing engine (no `World` dependency).

Designed alongside Go 1.27 `mime` / `mime/multipart` / `mime/quotedprintable` and Rust `mime` / `infer`, covering RFC 2045, 2046, 2047, 2231, 5987, 6266, 7578, 9110, and WHATWG MIME Sniffing.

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

Pion `eddb5a0e` passed 47/47 package tests in Native and Wasm32 debug and release. The four `wasm_smoke` outputs have SHA-256 `0039111fe564045e7ee4c4705f6d65657acae8cebcd0b02aa809cb531be6612d`. Native `thread_smoke` reported `wrong=0` with eight workers over 1,000 rounds each. Lean extraction is byte-identical to the previous release.
The media-type differential test checks 76,320 parameter combinations against the full parser in each mode, including extended keys, duplicate names, escapes, non-ASCII values and token boundaries. See the [benchmark report](../../BENCHMARKS.md#mime) for separate original and zero-copy hash measurements.

## Formal Verification (Lean 4)

Run `sh packages/mime/proofs/run_proofs.sh` (or `sh scripts/verify-lean.sh mime`) to extract `packages/mime/src/*.pion` via `pionc extract-lean` and machine-check **22 production theorems** (`0 sorry`, `0 admit`, `0 native_decide`, `0 bv_decide`, only `{propext, Classical.choice, Quot.sound}`):

- **Hex, Case Normalization & Quoted-Printable Codec (`MimeProofs/Codec.lean`, 11 theorems)**: `hex_upper_digit` / `hex_nibble_val` 4-bit roundtrip bijection, bounds (`-1` or `0..15`) & case-insensitivity; `ascii_lower_byte` idempotence & uppercase elimination; RFC 2045 §6.7 Quoted-Printable nibble bounds & full 8-bit byte pack/unpack bijection, literal encoder exclusion of `=`/CTLs/DEL/non-ASCII & trailing whitespace before EOL, decoder NUL/C0/DEL rejection, and 76-column soft-wrap bound (`col + width ≤ 75`).
- **RFC Grammars & Filename Security (`MimeProofs/GrammarSecurity.lean`, 11 theorems)**: RFC 5987 `attr-char ⊂ tchar` strict inclusion & exclusion of `'`, `*`, `%`; RFC 9110 `tchar` rejection of CTLs/SP/non-ASCII/`/`/`;`/`=`/`"`; RFC 2046 `bcharsnospace` rejection of CTLs/SP/non-ASCII/`"`/`\`; alphanumeric acceptance across all three grammars; RFC 6266 `safe_filename` path separator, C0/DEL stripping (preserving printable ASCII), UTF-8 C1 (`C2 80..9F`) exact characterization, and detection of 3-byte UTF-8 bidirectional formatting controls (`U+202E`, `U+202D`, `U+2066`, `U+2069`).
- **Native vs Lean Differential**: `45/45` cases byte-identical (`diff -u` exit `0`).

## Head-to-Head Benchmarks

Run `sh packages/mime/bench/run_bench.sh` and `sh packages/mime/bench/run_sniff_type.sh <output-directory>`. References are Go stdlib, Rust `mime 0.3.18`, `infer 0.16.0` for magic bytes and `infer 0.22.0` for structured files.

Linux x86_64, Ryzen 7 PRO 8845HS, one pinned CPU on a shared host. Pion `1c9c44f7` release, Go 1.27.5 and Rust 1.100.0 release with locked dependencies. The comparison adds the previous release built from `cf08fcbb` to the standard drivers and rotates the order using `scripts/bench_compare.py` with one warmup and 25 measured rounds. Speeds are reference median divided by Pion median. All rounds use identical stdout. Small differences are sensitive to host load.

| Workload | Previous ms | Current ms | Time change | Reference | Reference ms | Previous speed | Current speed |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| 50 MiB multipart | 80.413 | 79.865 | -0.7% | `go_stdlib` | 135.413 | 1.684× | 1.696× |
| Mixed headers | 86.959 | 79.404 | -8.7% | `go_stdlib` | 88.899 | 1.022× | 1.120× |
| Media type | 52.396 | 35.194 | -32.8% | `go_stdlib` | 56.618 | 1.081× | 1.609× |
| Media type | 52.396 | 35.194 | -32.8% | `rust_mime` | 25.488 | 0.486× | 0.724× |
| Quoted-printable | 69.843 | 63.969 | -8.4% | `go_stdlib` | 100.410 | 1.438× | 1.570× |
| Magic bytes | 8.800 | 8.832 | +0.4% | `rust_infer` | 13.544 | 1.539× | 1.534× |
| Media / binary | 21.129 | 20.107 | -4.8% | `rust_infer` | 28.321 | 1.340× | 1.409× |
| Documents | 7.011 | 7.187 | +2.5% | `rust_infer` | 190.752 | 27.208× | 26.542× |

| Workload | Implementation | Median ms | Min ms | p95 ms | Throughput | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 50 MiB multipart | `previous` | 80.413 | 47.420 | 218.852 | 652.31 MB/s | 56.57 |
| 50 MiB multipart | `pion` | 79.865 | 48.203 | 212.243 | 656.78 MB/s | 56.52 |
| 50 MiB multipart | `go_stdlib` | 135.413 | 82.375 | 357.458 | 387.36 MB/s | 120.65 |
| Mixed headers | `previous` | 86.959 | 72.628 | 141.721 | 136.85 MB/s | 1.81 |
| Mixed headers | `pion` | 79.404 | 68.652 | 124.846 | 149.87 MB/s | 1.80 |
| Mixed headers | `go_stdlib` | 88.899 | 67.937 | 152.469 | 133.86 MB/s | 10.88 |
| Media type | `previous` | 52.396 | 41.774 | 66.005 | 115.66 MB/s | 1.74 |
| Media type | `pion` | 35.194 | 30.005 | 46.873 | 172.19 MB/s | 3.41 |
| Media type | `go_stdlib` | 56.618 | 45.870 | 71.293 | 107.03 MB/s | 11.14 |
| Media type | `rust_mime` | 25.488 | 21.469 | 30.269 | 237.76 MB/s | 2.18 |
| Quoted-printable | `previous` | 69.843 | 40.304 | 117.978 | 240.21 MB/s | 47.20 |
| Quoted-printable | `pion` | 63.969 | 33.089 | 101.028 | 262.27 MB/s | 47.14 |
| Quoted-printable | `go_stdlib` | 100.410 | 65.201 | 147.383 | 167.09 MB/s | 56.39 |
| Magic bytes | `previous` | 8.800 | 8.187 | 10.838 | 542.03 MB/s | 1.74 |
| Magic bytes | `pion` | 8.832 | 8.314 | 10.164 | 540.10 MB/s | 1.73 |
| Magic bytes | `rust_infer` | 13.544 | 13.053 | 17.318 | 352.19 MB/s | 2.18 |
| Media / binary | `previous` | 21.129 | 18.184 | 28.439 | 132.27 ns/op | 26.71 |
| Media / binary | `pion` | 20.107 | 19.134 | 23.056 | 125.87 ns/op | 26.75 |
| Media / binary | `rust_infer` | 28.321 | 24.150 | 30.555 | 177.29 ns/op | 14.59 |
| Documents | `previous` | 7.011 | 4.846 | 10.382 | 171.16 ns/op | 2.18 |
| Documents | `pion` | 7.187 | 4.907 | 10.675 | 175.46 ns/op | 2.18 |
| Documents | `rust_infer` | 190.752 | 172.096 | 221.572 | 4657.02 ns/op | 2.32 |

<details>
<summary>Verified stdout SHA-256 for each workload</summary>

- 50 MiB multipart `792007fefaba0ec5c328a7a9142c02d667d6ddd0dc58658935440ecc48101e39`
- Mixed headers `549e031f7958ce5eb731bb7517877082c7bc83ba1a3de8b1eea76fe6b0f5e55c`
- Media type `b8e823b81e6f5cca03be4d98c61a840d24916cdf331841e2cf064cffbc7a7bb6`
- Quoted-printable `7680fc8584f4cf31ba330eeed449ffca494efff3c06efee79d148707bd1862bd`
- Magic bytes `58428bd96f4707549477eb91fc02e793a497fabf19415d34b2c81cabdd3d7526`
- Media / binary `445a1f52a1b8a6bd98cb1741c5a114d08e4f64e75cbb6781af7794f89fb1e6a7`
- Documents `71b73c3593b31d8d95a715c80dc14b76d04f400dd567ab9a313cd6e39aa9b40a`

</details>

The common parser scans lowercase tokens on the original string. Escapes, duplicate keys, long parameter lists and RFC 2231 still use the general parser. The 10 media-type templates exercise simple parameters. Rust `mime` stores offsets into one string and borrows the essence. Pion still materializes separate type, subtype and parameter strings and joins the essence on demand. This workload remains slower than Rust.

Go multipart reads through a streaming reader while Pion parses a memory buffer. The structured benchmark runs 4,096 passes over 39 media/binary files and 10 documents. Both drivers report extensions and MIME types, with aliases normalized in the Rust driver. Neither sniffer nor the multipart search changed in this patch.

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
