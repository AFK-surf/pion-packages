# `charset_sniff`

Pure-Pion five-level character encoding detection and decoding pipeline built on top of `encoding` (WHATWG Encoding Standard). Zero `World` dependency, zero `extern "C"`, Wasm32-compatible, zero mutable module globals.

## Detection Pipeline

`detect_charset(data, explicit_hint, http_content_type)` evaluates candidate encodings in strict priority order:

1. **Explicit hint** (`CharsetSource::ExplicitHint`): caller-supplied encoding label resolved via `encoding::Encoding::for_label_no_replacement` (replacement encodings such as `iso-2022-kr` are never silently applied).
2. **Byte Order Mark** (`CharsetSource::Bom`): delegates to `encoding::sniff_bom` (UTF-8 `EF BB BF`, UTF-16LE `FF FE`, UTF-16BE `FE FF`). Note: WHATWG Encoding Standard does not define UTF-32/UCS-4; `FF FE 00 00` matches UTF-16LE and sets `bom_ambiguous_utf32le = true` with `Confidence::Ambiguous`.
3. **HTTP `Content-Type` header** (`CharsetSource::HttpHeader`): quote-aware `;`-separated parameter scanner matching exact parameter name `charset` (case-insensitive), ignoring unrelated parameters such as `x-charset` or `charset=` inside quoted values.
4. **Validated HTML `<meta>`** (`CharsetSource::HtmlMeta`): scans the first 4096 bytes for `<meta charset="...">` and paired `<meta http-equiv="Content-Type" content="...charset=...">` (in any attribute order). Skips `<!-- ... -->` comments, enforces exact `<meta` tag-name boundaries (ignoring `<metadata>` etc.), and handles quoted `>` inside attribute values. Before trusting a declaration, `validate_declared_encoding` verifies full-input losslessness directly via `encoding::Decoder` (fatal mode) and guards against non-UTF-8 `<meta>` labels on valid non-ASCII UTF-8 bytes.
5. **Full-input byte fallback**:
   - **Strict RFC 3629 UTF-8** (`CharsetSource::Utf8Strict`): validates the **entire** input (never truncated at a 16 KiB prefix).
   - **CJK lossless filter + frequency scoring** (`CharsetSource::HeuristicCjk`): evaluates GB18030, Big5, and Shift_JIS via `encoding::Decoder` (lossless candidates prioritized; scoring bounded to a 16 KiB decoded window) and reports `Confidence` (`Definitive` / `Strong` / `Weak` / `Ambiguous` / `Lossy`) plus ranked `candidates`.

## APIs

- `detect_charset(data, explicit_hint, http_content_type) -> DetectedCharset`
- `decode_with_report(data, explicit_hint, http_content_type) -> DecodeResult` (exposes `had_errors : Bool` directly from `encoding::Decoder`)
- `decode_strict(data, explicit_hint, http_content_type) -> Result[(String, DetectedCharset), SniffDecodeError]`
- `decode_with_detection(data, explicit_hint, http_content_type) -> (String, DetectedCharset)`
- `can_decode_losslessly(encoding, data) -> Bool`

## Scope & Limitations

- The HTML `<meta>` scanner is a lightweight pre-scanner (comments, exact `<meta` tag boundary, quoted attribute values within the first 4 KiB), not a full HTML5 parser.
- Short headerless CJK byte sequences can be legally decodable under multiple CJK encodings; inspect `detected.confidence` (`Weak` / `Ambiguous` / `Lossy`) and `detected.candidates` when certainty is required.
