# `charset_sniff`

Pure-Pion five-level character encoding detection and decoding pipeline built on top of `encoding` (WHATWG Encoding Standard). Zero `World` dependency, zero `extern "C"`, Wasm32-compatible, zero mutable module globals.

## Detection Pipeline

`detect_charset(data, explicit_hint, http_content_type)` evaluates candidate encodings in strict priority order:

1. **Explicit hint** (`CharsetSource::ExplicitHint`): caller-supplied encoding label resolved via `encoding::Encoding::for_label_no_replacement` (replacement encodings such as `iso-2022-kr` are never silently applied).
2. **Byte Order Mark** (`CharsetSource::Bom`): delegates to `encoding::sniff_bom` (UTF-8 `EF BB BF`, UTF-16LE `FF FE`, UTF-16BE `FE FF`). Note: WHATWG Encoding Standard does not define UTF-32/UCS-4; `FF FE 00 00` matches UTF-16LE and sets `bom_ambiguous_utf32le = true` with `Confidence::Ambiguous`.
3. **HTTP `Content-Type` header** (`CharsetSource::HttpHeader`): `;`-separated parameter scanner matching exact parameter name `charset` (case-insensitive), recognizing `"` / `'` quoted-string delimiters only at parameter value start (so apostrophes inside unquoted values like `foo=it's; charset=windows-1251` never swallow subsequent parameters) and ignoring unrelated parameters such as `x-charset`.
4. **Validated HTML `<meta>`** (`CharsetSource::HtmlMeta`): scans the first 4096 bytes for `<meta charset="...">` and paired `<meta http-equiv="Content-Type" content="...charset=...">` (in any attribute order). Skips `<!-- ... -->` comments and non-`<meta>` start/end tags (respecting quoted attribute values so `<link title='<meta charset=...>'>` is ignored), reads full attribute names up to whitespace/`/`/`=`/`>` (so `data-x.charset` never matches `charset`), discards attribute values truncated at the 4096-byte boundary without a terminator, and verifies full-input losslessness via `encoding::Decoder` (fatal mode).
5. **Full-input byte fallback**:
   - **Strict RFC 3629 UTF-8** (`CharsetSource::Utf8Strict`): validates the **entire** input (never truncated at a 16 KiB prefix).
   - **CJK lossless filter + frequency scoring** (`CharsetSource::HeuristicCjk`): evaluates GB18030, Big5, and Shift_JIS via `encoding::Decoder` (lossless candidates prioritized; scoring bounded to a 16 KiB decoded window) and reports `Confidence` (`Definitive` / `Strong` / `Weak` / `Ambiguous` / `Lossy`) plus ranked `candidates`.

## APIs

- `detect_charset(data, explicit_hint, http_content_type) -> DetectedCharset`
- `decode_with_report(data, explicit_hint, http_content_type) -> DecodeResult` (exposes `had_errors : Bool` directly from `encoding::Decoder`)
- `decode_strict(data, explicit_hint, http_content_type) -> Result[(String, DetectedCharset), SniffDecodeError]`
- `decode_with_detection(data, explicit_hint, http_content_type) -> (String, DetectedCharset)`
- `can_decode_losslessly(encoding, data) -> Bool`

## Optional declaration verification

Use `detect_charset_verified(data, explicit_hint, http_content_type)` to verify source hints,
HTTP headers and HTML meta declarations against the bytes. A BOM takes priority, including
the UTF-32LE ambiguity flag. Verification locates the first non-ASCII byte within 64 KiB
and scores a window of up to 16 KiB near it. Decoders handle sample boundaries without
reporting a partial character as malformed.

Strong UTF-8 evidence can override mislabeled CJK or Windows-1252, including the WHATWG
Latin1 aliases. Strong CJK evidence can correct a UTF-8 declaration. If a lossy HTML
declaration is GBK, GB18030, Big5 or Shift_JIS, detection falls back to scoring. Other
lossy HTML declarations retain their encoding and report decoding errors.
When no declaration applies and strict UTF-8 validation fails, UTF-8 competes with
GB18030, Big5 and Shift_JIS, so a few malformed bytes need not change the encoding of
otherwise UTF-8 text. The chosen encoding is checked against the full input for confidence.

Use `decode_with_report_verified(data, explicit_hint, http_content_type)` to decode the
full input and get `had_errors` and the detection report. The original APIs keep the
priority order above.

## Scope & Limitations

- The HTML `<meta>` scanner is a lightweight pre-scanner (comments, non-`<meta>` tag skipping with quoted values, exact `<meta` tag and full attribute name boundaries, 4 KiB truncation guard), not a full HTML5 parser.
- Short headerless CJK byte sequences can be legally decodable under multiple CJK encodings; inspect `detected.confidence` (`Weak` / `Ambiguous` / `Lossy`) and `detected.candidates` when certainty is required.

## Benchmarks (`Linux x86_64`, `scripts/bench_compare.py`, `--warmup 1 --rounds 5`)

Head-to-head comparison against Node.js WHATWG `TextDecoder` (V8/ICU native decoders) on deterministic synthetic corpora (`bench/run_bench.sh`), with byte-identical stdout SHA-256 verified across all implementations and rounds:

| Workload | Input | Pion Median | Node `TextDecoder` Median | Speedup (Pion vs Node) | Pion Throughput | Pion Peak RSS | Node Peak RSS | SHA-256 (prefix) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| W1: UTF-8 HTML (`<meta charset=utf-8>`) ×5 | 10,898,000 B | **44.521 ms** (min 42.248 / p95 45.406) | 125.637 ms (min 116.593 / p95 140.466) | **2.82x** | 244.79 MB/s | **6.42 MiB** | 60.07 MiB | `dede7dacc86d6773` |
| W2: Headerless GB18030 CJK Heuristic ×5 | 4,470,000 B | 290.460 ms (min 287.422 / p95 292.347) | **147.258 ms** (min 138.188 / p95 150.092) | 0.51x | 15.39 MB/s | **3.80 MiB** | 59.98 MiB | `7fd1b00fb143b669` |
| W3: Mixed 5-Level Pipeline ×5 | 5,931,750 B | 237.087 ms (min 236.368 / p95 237.502) | **152.141 ms** (min 143.058 / p95 160.226) | 0.64x | 25.02 MB/s | **4.45 MiB** | 60.32 MiB | `b1e90fda94b8dab7` |

Honest note: on headerless CJK heuristic workloads (W2/W3), pure-Pion full-input lossless probing across CJK candidates runs at 0.51x–0.64x of V8's native ICU `TextDecoder` while using 13.6x–15.8x less peak RSS. On UTF-8 HTML with `<meta>` declaration (W1), Pion is 2.82x faster at 244.79 MB/s.
