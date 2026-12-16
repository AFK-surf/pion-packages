# `email` (`v0.1.7`)

Version 0.1.7 picks up the immutable MediaType API in `mime` 0.3.0. The email API is unchanged.

Pure Pion, zero-C-dependency, `World`-free, Native + Wasm32 email parsing, construction, MIME tree extraction, RFC 6376/8301/8463 DKIM signing/verification, and `mbox` engine.

Built directly on in-repo `packages/mime`, `packages/base64`, `packages/time`, and `packages/crypto`, designed alongside Rust `mail-parser`, Go `net/mail`, and `github.com/emersion/go-msgauth`.

## Features

- **RFC 5322 / 6532 / 2047 Headers (`src/header.pion`, `src/charset.pion`)**:
  - `parse_headers`, `unfold_header`, `fold_header_line`, `headers_get`, `headers_get_decoded`, `headers_get_all`.
  - CRLF/LF + WSP folding/unfolding, RFC 5322 §4.5.3 obsolete whitespace before `:`, graceful skipping of malformed header lines without `:`, multi-value headers, case-insensitive lookup, RFC 6532 UTF-8 headers, 78-column soft folding with strict RFC 5322 §2.1.1 `<= 998`-octet physical line enforcement, and strict CR/LF/NUL injection validation.
  - Pure-Pion multi-charset conversion (`decode_charset_to_utf8`) and RFC 2047 decoding (`email_decode_rfc2047`) supporting `UTF-8`, `US-ASCII`, `ISO-8859-1`, `ISO-8859-15`, `Windows-1252`, `KOI8-R`, `GB2312`/`GBK`/`GB18030`, and `Shift_JIS`, with adjacent encoded-word whitespace elision (§6.2) and cross-word multibyte sequence merging.
- **RFC 5322 / 6532 Address Lists (`src/address.pion`)**:
  - `parse_address`, `parse_address_list`, `flatten_addresses`, `format_address_list`, `Mailbox::new`, `Mailbox::format`.
  - Strict RFC 5322 §3.4.1 `addr-spec` validation (rejecting unquoted specials `<>,;:()[]\"`, consecutive dots `..`, and leading/trailing `.`), CFWS around `@` in dot-atoms, IPv4/IPv6 domain literals (`[IPv6:2001:db8::1]`), quoted display names with backslash escapes (protecting `=?...?=` literals), arbitrarily nested parentheses comments `(outer (nested))` (with depth guard), obsolete source routes `<@hop1,@hop2:user@domain>`, named and empty groups, automatic RFC 2047 display-name decoding/encoding, and CR/LF/NUL injection rejection.
- **RFC 5322 Date-Time (`src/date.pion`)**:
  - `parse_date`, `EmailDate::from_timestamp`, `EmailDate::format` (backed by `packages/time`).
  - Weekday consistency validation, optional seconds, leap-second handling, 2/3/4-digit years, numeric offsets (`±HHMM`), `-0000` unknown local offset preservation (`unknown_local_offset`), legacy timezones (`UT`, `GMT`, `UTC`, `EST`, `EDT`, `CST`, `CDT`, `MST`, `MDT`, `PST`, `PDT`), military zones, and CFWS comments.
- **MIME Email Tree & Fluent Builder (`src/message.pion`, `src/builder.pion`)**:
  - `parse_message`, `parse_message_with_limits`: fully iterative (explicit stack, 0 recursion, hard safety depth cap) zero-copy-slice MIME tree parser for `multipart/mixed`, `multipart/alternative`, `multipart/related`, `message/rfc822`, RFC 2045 §6.8 permissive `base64`, and `quoted-printable`, tolerating missing multipart close-delimiters.
  - One-call extractors: `text_body()`, `html_body()` (automatically transcoded to valid UTF-8 via declared `charset`), `attachments()` (including `message/rfc822` parts and RFC 2047-decoded filenames), `inline_parts()`, `part_by_cid()`, with `safe_filename` path-traversal/control/DOS-device sanitization.
  - `EmailBuilder`: injection-safe fluent builder with automatic RFC 2047 chunked folding (`<= 76` chars/line for non-ASCII subjects), RFC 2046 §5.1.1 boundary seed validation, attachment `content_type` validation (rejecting `multipart/*`), Base64 76-column wrapping, and deterministic boundary seeding (`World`-free).
- **RFC 6376 / 8301 / 8463 DKIM & `mbox` (`src/dkim.pion`, `src/rsa_verify.pion`, `src/mbox.pion`)**:
  - `canonicalize_header`, `canonicalize_body`, `parse_dkim_signature`, `dkim_sign_ed25519`, `dkim_sign_ed25519_with_keypair`, `dkim_verify_ed25519`, `dkim_sign_rsa`, `dkim_verify_rsa`, `dkim_verify_rsa_spki_der`.
  - For batches, derive one `crypto::Ed25519KeyPair::from_seed(seed)` per worker and pass it to `dkim_sign_ed25519_with_keypair(raw_email, cfg, kp)`. The caller must call `kp.wipe()` on every exit. A wiped key returns `InvalidDkim("ed25519 signing failed")` for valid input. The seed API wipes its temporary key internally.
  - All four RFC 6376 §3.4 canonicalization modes, constant-time `bh=` SHA-256 verification, bottom-up multi-header selection, multi-`DKIM-Signature` header traversal, duplicate `From:` smuggling rejection (`n_from > h_from`, while preserving valid oversigning `h=from:from`), mandatory `From` coverage in `h=` for both signing and verification, duplicate tag rejection (RFC 6376 §3.2), required tag (`v a b bh d s h`) and `l=`/`t=`/`x=` overflow enforcement.
  - `dkim_verify_rsa_spki_der(raw_email, spki_der)` verifies 1024–4096-bit RSA DKIM keys per RFC 8301 §3.2 (`>= 2048` bits delegated to `packages/crypto`; `1024..2047` bits verified via pure-Pion PKCS#1 v1.5 SHA-256; `< 1024` bits such as 512-bit strictly rejected).
  - `parse_mbox`, `parse_mbox_with_limits`, `format_mbox_entry`, `format_mbox`: `mboxo` and lossless `mboxrd` (`>*From ` escaping/unescaping, including empty messages and messages without trailing newlines) with `From ` line newline-injection rejection and decoupled message-count limits (`>= 1,000,000` messages by default).
- **Resource Limits & Security (`EmailLimits`)**:
  - `max_depth` (16, hard iterative safety cap 256), `max_parts` (1024), `max_headers` (1024), `max_header_bytes` (256 KiB), `max_body_bytes` (64 MiB).

## Quick Start

```pion
import "email"

let from_mb = match email::Mailbox::new("张三", "zs@example.com") { Ok(m) => m, Err(_) => ... }
let to_mb = match email::Mailbox::new("Bob", "bob@example.com") { Ok(m) => m, Err(_) => ... }
let raw = match email::EmailBuilder::new()
  .from(from_mb)
  .to(to_mb)
  .subject("季度报告")
  .text_body("Hello 世界")
  .html_body("<p>Hello <b>世界</b></p>")
  .attach("report.pdf", "application/pdf", "%PDF-1.4".to_bytes())
  .build() { Ok(b) => b, Err(_) => ... }

let msg = match email::parse_message(raw) { Ok(m) => m, Err(_) => ... }
let subject = msg.subject()
let text = msg.text_body()
let atts = msg.attachments()

// RFC 8301 §3.2 RSA DKIM verification (supports 1024..4096-bit SPKI DER keys, rejects < 1024-bit):
// let verified = email::dkim_verify_rsa_spki_der(signed_email_bytes, spki_der_bytes)
```

## Verification

Pion `eddb5a0e` passed 21/21 tests in Native and Wasm32 dev and release. All four `wasm_smoke` outputs have SHA-256 `91fcc77f98975ceb3bad38cfc72c046af51f0587fe8252bbcbec4bf5f29bb315`. Native dev and release `thread_smoke` both reported `wrong=0` across eight workers, each with 32 DKIM round trips and 1,000 MIME checks. The compiler rejects sharing a keypair across workers (`E_NOT_SEND`).

In the earlier release, the email audit passed 173 checks, including the RFC 8463 RSA vector through the DKIM-specific SPKI verifier and rejection of an altered message.

## Head-to-Head Benchmarks

Run `sh packages/email/bench/run_bench.sh`. W1 parses 250 distinct messages 20 times, hashes the decoded subject, both bodies and attachments, and compares with Rust `mail-parser 0.9.4`. W2 compares 100,000 address and date operations with Go `net/mail`. W3 compares 2,000 build, sign and verify cycles with Go `go-msgauth 0.7.0`.

See [the 0.1.6 report](BENCHMARKS.md) for the two W3 modes. `w3_dkim` reuses one keypair like Go. `w3_dkim_seed` derives a key for each signature. Both intentionally print the same workload identifier for byte comparison.

### Historical results for 0.1.4

Linux x86_64, Ryzen 7 PRO 8845HS, one pinned CPU on a shared host. Pion `1c9c44f7` release, Go 1.27.5 and Rust 1.100.0 release with locked dependencies. The comparison adds the previous release built from `cf08fcbb` to the standard drivers and rotates the order using `scripts/bench_compare.py` with one warmup and 25 measured rounds (61 for W1). Speeds are reference median divided by Pion median. All rounds use identical stdout. W1 varies with host load. The separate 21-round two-way run recorded 35.902 ms for Pion and 33.961 ms for Rust (0.946×). The 61-round comparison below also includes the previous Pion release. These runs do not establish a consistent W1 lead.

| Workload | Previous ms | Current ms | Time change | Reference | Reference ms | Previous speed | Current speed |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| W1 MIME tree | 64.916 | 48.138 | -25.8% | `rust_mail_parser` | 54.702 | 0.843× | 1.136× |
| W2 Addresses and dates | 124.318 | 124.593 | +0.2% | `go_net_mail` | 736.072 | 5.921× | 5.908× |
| W3 DKIM | 903.213 | 864.691 | -4.3% | `go_msgauth` | 284.342 | 0.315× | 0.329× |

| Workload | Implementation | Median ms | Min ms | p95 ms | Throughput | Peak RSS MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| W1 MIME tree | `previous` | 64.916 | 51.907 | 112.118 | 97.75 MB/s | 2.61 |
| W1 MIME tree | `pion` | 48.138 | 40.382 | 92.591 | 131.82 MB/s | 2.64 |
| W1 MIME tree | `rust_mail_parser` | 54.702 | 42.317 | 88.658 | 116.00 MB/s | 2.73 |
| W2 Addresses and dates | `previous` | 124.318 | 94.191 | 190.036 | 100.48 MB/s | 2.11 |
| W2 Addresses and dates | `pion` | 124.593 | 101.922 | 203.939 | 100.26 MB/s | 2.10 |
| W2 Addresses and dates | `go_net_mail` | 736.072 | 590.663 | 1045.055 | 16.97 MB/s | 12.31 |
| W3 DKIM | `previous` | 903.213 | 649.691 | 2822.834 | 451606.66 ns/op | 1.86 |
| W3 DKIM | `pion` | 864.691 | 662.054 | 2353.362 | 432345.45 ns/op | 1.86 |
| W3 DKIM | `go_msgauth` | 284.342 | 198.678 | 1171.928 | 142171.09 ns/op | 12.82 |

<details>
<summary>Verified stdout SHA-256 for each workload</summary>

- W1 MIME tree `38ce7a358e162dc3d24eac354cec116c69bb18e9285ee0bf01e87773ce8a59d4`
- W2 Addresses and dates `1d0df93f8a814b8bdecfc1a80825b48d26caeb67c3cbcdbbc9c5835608d786a6`
- W3 DKIM `22223d47651049b1e97bcb09f9a11326f3dc32ac91d74fb790a04d19fabe7eda`

</details>

W1 now builds the tree in document order while popping work from the stack. Header scanning uses bounded byte searches and exact wide reads. Pion owns message fields, while Rust can borrow slices. W3 uses the Pion builder and a supplied public key. Go writes equivalent bytes to a buffer and uses an in-memory TXT callback. The checksum covers the unsigned bytes, verified domain, header count and canonical body hash.

### DKIM cost breakdown

A separate diagnostic build timed the same W3 calls using Linux thread CPU time to exclude scheduler delays. Only this build redirected instrumentation calls to `clock_gettime(CLOCK_THREAD_CPUTIME_ID)` at link time. The main benchmark uses uninstrumented wall time. The two versions alternated for 25 rounds after one warmup. All 2,000 signatures verified per round and the original stdout digest matched after removing timer lines. Timings include measurement overhead. Independent medians of per-run times and shares need not sum exactly. The residual includes the builder's transfer encoding. The Base64 rows cover DKIM fields.

| W3 bucket | Previous ms | Current ms | Current share |
| --- | ---: | ---: | ---: |
| Total | 882.875 | 869.226 | 100.00% |
| Ed25519 sign | 371.822 | 371.593 | 42.61% |
| Ed25519 verify | 408.088 | 405.065 | 46.60% |
| SHA-256 | 16.428 | 16.402 | 1.84% |
| Base64 encode | 3.635 | 3.693 | 0.41% |
| Base64 decode | 3.866 | 3.924 | 0.44% |
| Body canonicalization | 3.856 | 3.869 | 0.43% |
| Header selection and canonicalization | 8.555 | 8.041 | 0.91% |
| Header parsing | 10.726 | 8.776 | 0.99% |
| Builder, tag handling, checksum and remaining work | 53.269 | 52.835 | 5.78% |
| Ed25519 subtotal | 780.198 | 776.050 | 89.17% |
| All other work | 102.677 | 98.073 | 10.83% |

A second 25-round diagnostic timed only the two Ed25519 calls and the full loop to reduce timer overhead. Their combined share was 93.48% before and 93.69% after the change. The median remaining CPU time fell from 56.039 to 50.447 ms per 2,000 messages (−10.0%). The fully instrumented table above includes substantially more clock reads.

Ed25519 dominates W3. The remaining time includes the full builder, DKIM processing and benchmark checksumming. The email changes preserve the constant-time crypto implementation.

## Formal Verification (Lean 4)

The RFC 5322 / 6532 limits, header-injection/folding guards, address character classes (`atext`/`dtext`/`qtext`), and date/timezone/Euclidean-epoch arithmetic kernels (`EmailLimits`, `hdr_ascii_lower`, `email_is_ftext`, `email_is_injection_byte`, `email_effective_fold_limit`, `addr_is_atext`, `addr_is_dtext`, `addr_is_qtext_char`, `dt_is_digit`, `dt_lower`, `dt_normalize_year`, `dt_is_valid_offset_seconds`, `dt_numeric_offset_seconds`, `dt_clamp_leap_second`, `dt_epoch_floor_day`, `dt_epoch_rem_sec`) are annotated with `#verify` and formally verified in Lean 4 under `proofs/` (24 `0-sorry` theorems, standard axioms only, 44-case native-vs-Lean differential cross-check):

```bash
bash packages/email/proofs/run_proofs.sh
```
