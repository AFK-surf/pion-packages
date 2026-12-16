# `charset_sniff`

Pure-Pion five-level character encoding detection and decoding pipeline built on top of `encoding` (WHATWG Encoding Standard). Zero `World` dependency, zero `extern "C"`, Wasm32-compatible, zero mutable module globals.

## Detection Pipeline

`detect_charset(data, explicit_hint, http_content_type)` evaluates candidate encodings in strict priority order:

1. **Explicit hint** (`CharsetSource::ExplicitHint`): caller-supplied encoding label resolved via `encoding::Encoding::for_label`.
2. **Byte Order Mark** (`CharsetSource::Bom`): UTF-8 (`EF BB BF`), UTF-16LE (`FF FE`), UTF-16BE (`FE FF`).
3. **HTTP `Content-Type` header** (`CharsetSource::HttpHeader`): case-insensitive `charset=...` parameter extraction (quoted or unquoted).
4. **Validated HTML `<meta>`** (`CharsetSource::HtmlMeta`): scans the first 4 KiB for `<meta charset="...">` and `<meta http-equiv="Content-Type" content="...charset=...">`, and validates structural legality (strict UTF-8 or double-byte GBK/GB18030/Big5/Shift_JIS lead/trail legality + UTF-8 mislabeling guard) before trusting the declaration.
5. **Byte-level fallback**:
   - **Strict RFC 3629 UTF-8** (`CharsetSource::Utf8Strict`)
   - **CJK frequency scoring** (`CharsetSource::HeuristicCjk`): disambiguates GB18030, Big5, and Shift_JIS via decoded codepoint quality and common character scoring.

## Quick Example

```pion
import "charset_sniff" as cs

let (text, detected) = cs::decode_with_detection(
  raw_bytes,
  None,
  Some("text/html; charset=gbk"),
)
```
