# `http1` — Pure Pion Sans-IO RFC 9112 HTTP/1.1 & WHATWG SSE Engine

A zero-dependency, pure Pion implementation of **RFC 9110 / RFC 9112 HTTP/1.1** (request/response incremental parsing & encoding, chunked transfer coding) and **WHATWG HTML §9.2.6 Server-Sent Events (EventSource / SSE)** streaming decoding, modeled on Rust's `httparse` and Go's `net/http`.

Designed with a **Sans-IO** architecture: no `World` dependency, no socket or runtime coupling, explicit `Result[T, HttpError]` error handling, and dual-target verified on **Native (`arm64_apple`)** and **WebAssembly (`wasm32`)**.

## Features

- **Incremental HTTP/1.1 Request & Response Parser** (`src/parser.pion`):
  - `parse_request` / `parse_request_with_limits` / `parse_request_at` and `parse_response` / `parse_response_with_limits` / `parse_response_at` returning `Result[ParseStatus[T], HttpError]` (`Complete(val, consumed)` or `Partial`) for arbitrary TCP fragmentation.
  - Strict RFC 9110 `tchar` token validation, HTTP/1.0 & HTTP/1.x (`>= 1.1` treated as HTTP/1.1 per RFC 9110 §2.5) version checks, bounded leading CRLF tolerance before request-line (RFC 9112 §2.2), 3-digit status codes, optional reason phrases, header OWS trimming, RFC 9110 `obs-text` preservation, and ASCII case-insensitive header lookup (`header(name)` / `headers_named(name)`).
  - 64-bit SWAR scanning (`src/scan.pion`): header values skip 8-byte words containing no CTL and no DEL (`has_less(x, 0x20) | has_byte(x, 0x7F)`), request-targets skip words with no byte outside `0x21..0x7E`, and the first stop byte of a word is located from the SWAR mask (`trailing_zeros`; these tests only raise false flags above a true one, so the lowest flag is exact). Every stop byte is then classified by the same predicates as before (HTAB and `obs-text` are still accepted in values, CR/LF/NUL/C0/DEL still stop), so no byte class changed. Field names use a `tchar` table read through a raw pointer.
  - **Zero-copy span API** (`src/spans.pion`): `parse_request_spans` / `parse_response_spans(buf, start, end, limits, out : HeadSpans)` fill a reusable `HeadSpans` with byte ranges into `buf` (`method_range`, `path_range`, `reason_range`, `status`, `version`, `framing`, `header_count`, `header_name_range(i)`, `header_value_range(i)`, `find_header(buf, lower_name)`), allocating nothing once warmed up, like `httparse`. The owned and span APIs run the same parser core, so validation, smuggling defenses and errors are identical (checked on every prefix of the test corpus).
- **Day-1 HTTP Request Smuggling & CRLF Injection Defenses**:
  - **Mandatory `Host` validation (RFC 9112 §3.2)**: HTTP/1.1 requests missing `Host`, containing duplicate `Host` headers (case-insensitive), or carrying malformed `Host` authority values return `Err(HttpError::InvalidHost)`.
  - **1xx / 204 / 304 zero-body framing (RFC 9112 §6.3 rule 1)**: Responses with `1xx`, `204`, or `304` status codes always report `Framing::None` regardless of `Content-Length` or `Transfer-Encoding` headers (preventing keep-alive response desync). Note: callers parsing responses to `HEAD` requests should similarly treat the response as having no body.
  - **CL + TE conflict rejection**: Simultaneous `Content-Length` and `Transfer-Encoding` immediately returns `Err(HttpError::AmbiguousFraming)`.
  - **Duplicate / malformed `Content-Length` rejection**: Multiple `Content-Length` headers (even with identical values), comma-separated lists (`"10, 20"`), signs (`+10`, `-5`), whitespace, or `Int64` overflow return `Err(HttpError::InvalidContentLength)`.
  - **`Transfer-Encoding` obfuscation rejection**: Non-final `chunked` (requests), duplicate `chunked`, unknown/parameterized codings (`xchunked`, `chunked; q=1`), empty elements, and HTTP/1.0 `Transfer-Encoding` (both requests and responses, RFC 9112 §6.1) return `Err(HttpError::InvalidTransferEncoding)`.
  - **`obs-fold`, whitespace-before-colon, bare CR/LF, and CTL rejection**: `Host : evil`, continuation lines starting with SP/HTAB (`ObsFold`), bare `\r`/`\n` (`BareCrOrLf`), and NUL/C0/DEL bytes (`InvalidHeaderValue`) are strictly rejected.
  - **Explicit `Int64` `Limits`**: `max_headers`, `max_header_bytes` (enforced even on partial buffers to prevent OOM DoS), `max_uri_bytes`, `max_chunk_size` (streaming-friendly default `0x3FFFFFFFFFFFFFFF`), `max_chunk_ext_bytes`, `max_trailers`, `max_sse_line_bytes`, and `max_sse_event_bytes`.
- **Incremental Chunked Transfer Coding Decoder** (`src/chunked.pion`):
  - `ChunkedDecoder` with O(1) compacting chunk queue, strict hex `chunk-size` capped at 16 hex digits (deterministic across arbitrary TCP segmentation, matching Go `net/http` and `httparse`) with `Int64` overflow checks, RFC 9112 §7.1.1 chunk extension (token & quoted-string) validation, strict `\r\n` terminators, trailer header parsing, pipelined trailing-byte preservation (`remaining_bytes()` / `take_remaining()`), zero-copy full-buffer passthrough, and 1-byte drip equivalence.
- **Smuggling- & CRLF-Safe HTTP/1.1 & Chunked Encoder** (`src/encoder.pion`):
  - `encode_request`, `encode_response`, `encode_chunk`, and `encode_final_chunk` strictly reject CR, LF, and NUL (`Err(HttpError::CrlfInjection)`), untrimmed leading/trailing OWS in header values (RFC 9110 §5.5), CL+TE smuggling, duplicate/malformed `Content-Length`, invalid `Transfer-Encoding`, HTTP/1.0 `Transfer-Encoding`, duplicate/invalid `Host`, and RFC 9110 §6.5.1 forbidden trailer fields (`Content-Length`, `Transfer-Encoding`, `Host`, `Trailer`, etc.).
- **WHATWG HTML §9.2.6 SSE / EventSource Streaming Decoder** (`src/sse.pion`):
  - `SseDecoder::feed(chunk)` & `SseDecoder::finish()` with zero-copy fast-path line scanning (64-bit SWAR CR/LF search, SWAR ASCII and NUL checks, a repeated `event:` value reuses the previous `String`), ASCII fast-path + WHATWG maximal-subpart UTF-8 `U+FFFD` replacement for invalid byte sequences, and single-line `data:` fast path (avoiding `StringBuilder` allocation on 90%+ of LLM token events).
  - Full `\r\n`, `\n`, `\r`, and cross-chunk `\r`+`\n` merging; start-of-stream UTF-8 BOM stripping (including 1-byte split BOM); comment lines; single leading space removal after `:`; WHATWG-compliant `last_event_id` (buffered on `id:` and committed only on blank-line dispatch, with NUL rejection); strict ASCII decimal `retry:`; empty-data event suppression; and 1-byte drip equivalence.

## Quick Start

```pion
import "http1"

// 1. Parse an HTTP/1.1 request
let raw = "POST /v1/chat HTTP/1.1\r\nHost: api.example.com\r\nTransfer-Encoding: chunked\r\n\r\n".to_bytes()
match http1::parse_request(raw) {
  Ok(http1::ParseStatus::Complete(req, consumed)) => {
    let _ = (req.method, req.path, req.is_chunked(), consumed)
  }
  Ok(http1::ParseStatus::Partial) => ()
  Err(err) => {
    let _ = http1::http_error_string(err)
  }
}

// 2. Incrementally decode a chunked body
let cdec = http1::ChunkedDecoder::new()
cdec.feed("5\r\nhello\r\n0\r\n\r\n".to_bytes())
match cdec.next() {
  Ok(http1::ChunkStep::Data(chunk)) => {
    let _ = chunk.to_string() // "hello"
  }
  _ => ()
}

// 3. Stream-decode WHATWG Server-Sent Events (LLM token stream)
let sse = http1::SseDecoder::new()
match sse.feed("event: content_block_delta\ndata: {\"text\":\"hi\"}\n\n".to_bytes()) {
  Ok(events) => {
    let _ = events.length() // 1
  }
  Err(_) => ()
}
```

## Verification

- **Native Compliance & Red-Team Suite**: **54 / 54 passing** (`pionc test --json packages/http1`, and the same 54 under `pionc test --target wasm32`), covering ported Rust `httparse` request/response/partial/chunk-size tests, RFC 9112 §7.1 chunked + 1-byte drip tests, WHATWG HTML §9.2.6 / WPT EventSource SSE tests, Day-1 HTTP Request Smuggling & CRLF injection tests, the SWAR scanners against the byte-wise RFC predicates (random buffers, every start/end pair), and the span API against the owned API.
- **Red-Team Audit Suite**: **33 / 33 passing** (`pionc test --json -p http1_redteam_audit packages/http1/audit`) + 200,000-case mutation fuzz (`0` divergences); the 101-case differential output (`audit/diff`) is byte-identical to the previous release.
- **Formatting & Typecheck**: `pionc fmt --check packages/http1` and `pionc check --json packages/http1` pass with 0 diagnostics.
- **Threads**: `thread_smoke` (8 threads, owned + span parsing, chunked, SSE) matches main-thread baselines.
- **WebAssembly (`wasm32`)**: 4-mode `wasm_smoke` (Native debug/release + Wasm32 debug/release; span parsing of 200 requests with HTAB / `obs-text` values, owned request / chunked / SSE checks and an SSE digest over 5-byte chunks) prints identical stdout, SHA-256 `7653f8c96d14ed55425652eca35bc0c5cfde590a3d272f6ed3ad88c7e592b01a`.

## Benchmarks

Head-to-head steady-state benchmarks via `sh packages/http1/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, mandatory byte-for-byte stdout SHA-256 verification), all implementations on the same `Linux x86_64` host (12-vCPU Intel Xeon @ 2.20 GHz), against **Rust `httparse 1.10.1` (`--release`)** and **Go `net/http`**. `pion_before` is v0.1.1 built with the same compiler (`pionc` abi `pionc-v0.42`); `pion` is the owned API (`parse_request_at` / `parse_response_at` + `ChunkedDecoder` / `SseDecoder`); `pion_span` is the zero-copy span API.

### 1. HTTP/1.1 Request Parse (200,000 mixed requests, 68.12 MB)

`pion_span` uses `parse_request_spans` with one reused `HeadSpans` and hashes method, path, `Host` and `X-Request-Id` straight from the buffer, like the `httparse` harness.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_httparse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 396.4 | 395.0 | 398.1 | 171.84 | 18.00 MiB | 0.41x |
| `pion` | 329.4 | 327.9 | 330.9 | 206.83 | 17.88 MiB | 0.49x |
| `pion_span` | 234.7 | 233.4 | 237.0 | 290.26 | 17.88 MiB | 0.69x |
| `rust_httparse` | 160.8 | 159.0 | 162.3 | 423.53 | 18.25 MiB | 1.00x |
| `go_net_http` | 853.6 | 852.3 | 864.9 | 79.81 | 39.75 MiB | 0.19x |

_stdout SHA-256 identical across all implementations and rounds: `22105653148191566895982242188d0a4099257942497e496744d4fdd6386da6`._

### 2. HTTP/1.1 Response + Chunked Decode (100,000 chunked responses, 40.77 MB)

`pion` runs the streaming `ChunkedDecoder` over 512-byte feeds (comparable to Go `net/http`'s `ReadResponse` + `Body.Read`); `pion_span` walks the body in place with `parse_chunk_size_with_limits` exactly as the `httparse` harness does with `httparse::parse_chunk_size`.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_httparse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 294.9 | 294.0 | 298.4 | 138.25 | 11.50 MiB | 0.51x |
| `pion` | 277.5 | 276.6 | 280.7 | 146.91 | 11.50 MiB | 0.54x |
| `pion_span` | 202.5 | 201.8 | 203.5 | 201.27 | 11.38 MiB | 0.74x |
| `rust_httparse` | 149.8 | 148.8 | 149.9 | 272.17 | 11.75 MiB | 1.00x |
| `go_net_http` | 543.8 | 538.6 | 551.5 | 74.96 | 27.00 MiB | 0.28x |

_stdout SHA-256 identical across all implementations and rounds: `013527f1383bbe4530655961b0a38850948e52cc635f27671c7c4d65c00da36c`._

### 3. WHATWG SSE Streaming Decode (400,000 LLM token events, 44.21 MB, 4 KiB chunks)

> **Fairness note**: `rust_sse` and `go_sse` in `bench/` are hand-ported reference implementations of the same line-scanning algorithm (without `retry:` parsing or WHATWG `U+FFFD` UTF-8 replacement, and hashing straight from their line buffer) rather than third-party SSE libraries; Pion runs its full WHATWG-compliant `SseDecoder` and materializes an owned `SseEvent` per event.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_sse |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 420.7 | 419.6 | 422.7 | 105.10 | 44.25 MiB | 0.68x |
| `pion` | 359.3 | 358.4 | 370.0 | 123.07 | 44.38 MiB | 0.80x |
| `rust_sse` | 287.7 | 287.2 | 288.6 | 153.68 | 23.00 MiB | 1.00x |
| `go_sse` | 323.9 | 322.4 | 325.0 | 136.51 | 48.25 MiB | 0.89x |

_stdout SHA-256 identical across all implementations and rounds: `cfa251a98ea173c40138cf1f424b54fd6b0df67cddf2b41dc9eff50cde928cb0`._

**Performance notes**:
- v0.2.0 vs v0.1.1 on the same host: request parse **1.20×** (owned) / **1.69×** (span), response + chunked **1.06×** (owned) / **1.46×** (span, in-place chunk walk), SSE **1.17×**.
- Still behind Rust: requests **0.69×** with the span API (0.49× owned), responses + chunked **0.74×** (0.54× owned), SSE **0.80×**. The owned API allocates two `String`s per header field (one allocation + copy each; v0.1.1 needed two each) plus the `Request` / `Response` and header array, and frees them through the RC runtime; `httparse` writes borrowed slices into a caller-provided array. With the span API the remaining gap is per-header parser overhead (about 200 instructions per header for the framing / smuggling / `Host` checks and bookkeeping, against `httparse`'s SIMD scanning without those checks).
- Go `net/http` stays behind on every row (0.19× / 0.28× / 0.89× of Rust).
