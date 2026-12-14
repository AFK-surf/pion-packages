# `websocket` — Pure Pion RFC 6455 Sans-IO WebSocket Protocol Stack

A zero-dependency, pure Pion implementation of the RFC 6455 WebSocket protocol, modeled on Go's `coder/websocket` and Rust's `tungstenite-rs`.

Designed with a **Sans-IO** architecture: no `World` dependency, no OS socket or async runtime coupling, and `Send`-safe immutable value types (`Role`, `Opcode`, `CloseFrame`, `Message`, `Frame`). Works identically on **Native** and **Wasm32**.

## Features

- **RFC 6455 HTTP/1.1 Upgrade Handshake** (`src/handshake.pion`):
  - Built-in pure Pion FIPS 180-4 **SHA-1** (`sha1`) and RFC 4648 **Base64** (`base64_encode` / `base64_decode`) with zero external dependencies.
  - `compute_accept_key` verified against the RFC 6455 §1.3 golden vector (`dGhlIHNhbXBsZSBub25jZQ==` → `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`).
  - CRLF/CTL-injection-safe client & server builders (`try_build_client_handshake` / `try_build_server_handshake` returning `Result[String, WsError]`, plus legacy `build_client_handshake` / `build_server_handshake` returning `""` on invalid input).
  - Strict RFC 6455 / RFC 7230 parsers (`parse_client_handshake`, `verify_server_handshake`): rejects duplicate `Sec-WebSocket-Key` / `Sec-WebSocket-Accept` / `Sec-WebSocket-Version` / `Sec-WebSocket-Protocol`, whitespace before `:`, control characters in header values, and unoffered `Sec-WebSocket-Extensions` or `Sec-WebSocket-Protocol`.
- **Frame Encoding & 64-bit XOR Masking** (`src/frame.pion`, `src/kernel.pion`):
  - Single-allocation `encode_frame` / `encode_message` supporting 7-bit, 16-bit, and 64-bit payload lengths.
  - Word-at-a-time masking (`mask_bytes`, encoder and decoder share `xor_mask_into`): the 4-byte key is replicated into a little-endian 64-bit word, payloads are XORed 32 bytes per iteration (4 × 64-bit) then 8 bytes, with a byte tail; the key phase is rotated (`mask_advance`) when a payload continues in the next fed chunk.
- **Streaming Sans-IO Decoder** (`src/decoder.pion`):
  - Bounded O(1) compacting chunk queue (`Decoder::feed` + `Decoder::next_message`) with **direct cross-chunk unmasking** (zero `coalesce()` double-copy on large frames; ~2.0 MiB steady-state RSS over 20,000 × 64 KiB frames even when the producer stays ahead of the consumer).
  - 64-bit `Int64` frame-length and fragment-size arithmetic (prevents 32-bit `Int` overflow when `max_message_size` is near `Int` max).
  - Rejects reserved opcodes (`3..7`, `11..15`), non-zero RSV1/2/3 bits, non-minimal length encodings, and 64-bit lengths with MSB set.
  - Enforces `Role::Server` masked-client and `Role::Client` unmasked-server rules, plus early OOM protection (`max_message_size` checked immediately on frame headers).
  - Multi-frame fragmentation reassembly with interleaved `Ping`/`Pong`/`Close` control frame dispatch; rejects fragmented or >125-byte control frames, orphan continuations, and interrupted data frames.
  - **Incremental fail-fast RFC 3629 UTF-8 validation** (`validate_utf8_step`, Autobahn 6.4.x strict): invalid UTF-8 in any non-final text fragment fails immediately with `InvalidUtf8` (1007) without waiting for `FIN=1`, while still supporting valid multi-byte code points split across fragments.
  - **Fast text path**: unmasking ORs every 64-bit word into an accumulator, so pure-ASCII chunks skip UTF-8 validation entirely (`acc & 0x8080808080808080 == 0`). Other chunks go through a branch-free shift DFA whose 256-entry table is generated from the `#verify` byte DFA `utf8_dfa_step` (identical accept/reject decisions by construction), with whole 8-byte ASCII words skipped and long ranges validated as two independent halves split at a code point start (two dependency chains in flight, ~3.4 GB/s on mixed CJK/emoji text). Complete text messages are unmasked into a reusable scratch buffer and copied once into their `String`; scratch above 64 KiB is released as soon as the decoder has no buffered input.
  - Close state machine: once a valid `Close` frame is delivered, subsequent data frames and duplicate `Close` frames are not delivered until `Decoder::reset()` is called.
  - Strict RFC 6455 §7.4.1 / IANA close status code validation (`is_valid_close_code`).
- **Allocation-free receive** (`src/inbound.pion`): `Decoder::next_into(out : Inbound)` decodes the next message into a caller-owned, reusable `Inbound` buffer (`opcode()`, `length()`, `byte_at(i)`, `buffer()`, `text()`, `payload()`, `close_frame()`, `to_message()`). Single-chunk Text/Binary frames are unmasked straight into the buffer (no `Message`, payload or `Result` boxing per message); every other case goes through `next_message`, so accepted input, errors and close handling are exactly those of `next_message` (checked by differential tests over every chunk split).

## Scope & Known Limitations

- **Autobahn coverage**: Hand-ported subset of **Autobahn §1–§7** (115 `autobahn_*` cases across framing, masking, RSV/opcodes, fragmentation, strict UTF-8 including §6.4.x fail-fast, and close codes), plus SHA-1/Base64/handshake/streaming/red-team regression tests and kernel/`next_into` differential tests (**196 unit tests**). It does not run the full 517-case `wstest` harness, and does not include §9/§10 performance/misc suites.
- **Extensions**: **`permessage-deflate` (RFC 7692, Autobahn §12/§13) is not implemented**; there is no extension negotiation API, and unoffered `Sec-WebSocket-Extensions` responses are rejected per RFC 6455 §4.1.
- **Layer**: Sans-IO framing/handshake library only (no socket I/O, streaming chunked message reader, or fragmenting writer).

## Quick Start

```pion
import "websocket"

// 1. Handshake
let key = "dGhlIHNhbXBsZSBub25jZQ=="
let req = match websocket::try_build_client_handshake("example.com", "/ws", key, ["chat"]) {
  Ok(r) => r
  Err(_) => ""
}
let parsed = websocket::parse_client_handshake(req)
let resp = match websocket::try_build_server_handshake(key, Some("chat")) {
  Ok(r) => r
  Err(_) => ""
}
let verified = websocket::verify_server_handshake(resp, key, ["chat"])

// 2. Encode & stream-decode frames
let wire = websocket::encode_frame(
  websocket::Frame::text("Hello, WebSocket!", Some(0x37FA213DU)),
)
let decoder = websocket::Decoder::new(websocket::Role::Server, 65536)
decoder.feed(wire)
match decoder.next_message() {
  Ok(Some(websocket::Message::Text(msg))) => () // "Hello, WebSocket!"
  _ => ()
}

// 3. Allocation-free receive loop: one reusable buffer for every message
let inbound = websocket::Inbound::new()
decoder.feed(websocket::encode_frame(websocket::Frame::binary("abc".to_bytes(), Some(1U))))
while true {
  match decoder.next_into(inbound) {
    Ok(true) => {
      let _ = (inbound.opcode(), inbound.length(), inbound.byte_at(0))
    }
    Ok(false) => break // need more bytes
    Err(_) => break
  }
}
```

## Verification

- **Unit & Compliance Tests**: **196 / 196 passing** (`pionc test --json packages/websocket`, and the same 196 under `pionc test --target wasm32`, debug and `--release`), covering RFC 6455 handshake, SHA-1/Base64, hand-ported Autobahn §1–§7 framing/fragmentation/fail-fast UTF-8/close codes, streaming chunk boundaries, red-team regressions, the shift-DFA validator against a byte-by-byte fold of `utf8_dfa_step` (random inputs, every split point, long ranges, corruptions), 64-bit masking against a byte-wise reference for every length, mask phase and chunk split, and `next_into` against `next_message`.
- **Red-Team Audit Suite**: **22 / 23 passing** (`pionc test --json -p websocket_redteam_audit packages/websocket/audit`); all 18 P0/P1/P2 findings and 4 negative controls pass, with the single remaining item being the documented RFC 7692 `permessage-deflate` extension gap (`gap_rfc7692_permessage_deflate_hello`).
- **Differential audit**: frame (154 cases), handshake (23 cases) and 2,000-case mutation fuzz outputs are byte-identical to the previous release (`0` Pion crashes; same 66 / 698 verdict differences vs `tungstenite` / `coder/websocket`, all RFC-strictness cases documented in `audit/REPORT.md`).
- **Threads**: `thread_smoke` runs `next_message`, `next_into`, `validate_utf8` and `mask_bytes` on 8 threads against main-thread baselines (all lookup tables are immutable `Send` top-level values).
- **Wasm32 Target**: 4-mode `wasm_smoke` (Native debug/release + Wasm32 debug/release; masked round trips of every length 0..300 at 6 chunk sizes through both `next_message` and `next_into`, 64 KiB / 1 MiB frames, UTF-8 rejection) prints identical stdout, SHA-256 `70d4188acbeef5130d5cb0a115273edc6d428de989c0953091f44499c719315c`.

## Benchmarks

Same host for every implementation (`Linux x86_64`, 12-vCPU Intel Xeon @ 2.20 GHz), `scripts/bench_compare.py` with `--warmup 1 --rounds 5` strictly interleaved, byte-for-byte stdout SHA-256 verified across all implementations and rounds. `Pion v0.2.1` is the previous release built from the same compiler (`pionc` abi `pionc-v0.42`); Rust `tungstenite 0.26.2` (`--release`, LTO) and Go `coder/websocket v1.8.14` are the references. Medians.

### 1. Adversarial Streaming Benchmark (`sh packages/websocket/audit/run_audit.sh bench`)

The wire file is fed `chunk` bytes at a time (like socket reads) and drained after every feed; `next_into` runs the same driver through the allocation-free `Decoder::next_into` (same output, same SHA-256).

| Workload | Pion v0.2.1 (MB/s) | Pion v0.3.0 `next_message` (MB/s) | Pion v0.3.0 `next_into` (MB/s) | Rust `tungstenite` (MB/s) | v0.3.0 vs v0.2.1 | `next_message` vs Rust | `next_into` vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `big_64k` 64 KiB frames | 767.88 | 3,484.93 | 3,703.29 | 3,926.91 | 4.54x | 0.89x | 0.94x |
| `big_1m` 1 MiB frames | 742.41 | 2,969.47 | 3,366.06 | 981.73 | 4.00x | 3.02x | 3.43x |
| `big_16m` 16 MiB frames | 672.16 | 2,268.25 | 2,751.13 | 36.46 | 3.37x | 62.22x | 75.46x |
| `text_1m` UTF-8 1 MiB frames | 240.46 | 738.66 | 783.43 | 449.19 | 3.07x | 1.64x | 1.74x |
| `big_1m_c4k` 1 MiB, 4 KiB reads | 662.63 | 2,037.27 | 2,173.66 | 78.56 | 3.07x | 25.93x | 27.67x |
| `frag_storm` 1,000 × 10,000 × 10 B | 455.10 | 666.84 | 649.32 | 250.11 | 1.47x | 2.67x | 2.60x |
| `tiny_1m` 5M × 16 B frames | 193.23 | 239.60 | 381.52 | 312.74 | 1.24x | 0.77x | 1.22x |
| `drip_20k` 1-byte reads | 6.94 | 6.85 | 6.46 | 0.75 | 0.99x | 9.16x | 8.64x |

### 2. Mixed Small-Frame Benchmark (`sh packages/websocket/bench/run_bench.sh`)

Workload: **50,000 masked client frames** (~50.88 MB mixed Text + Binary + cross-fragment UTF-8 Text + interleaved Ping), encoded and stream-decoded.

| Implementation | Median (ms) | Min (ms) | P95 (ms) | MB/s | Peak RSS | vs rust_tungstenite |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion_before` | 267.6 | 266.0 | 268.6 | 190.13 | 2.00 MiB | 0.46x |
| `pion` | 127.6 | 127.5 | 127.9 | 398.90 | 1.88 MiB | 0.96x |
| `rust_tungstenite` | 121.8 | 121.8 | 122.3 | 417.62 | 2.12 MiB | 1.00x |
| `go_coder_ws` | 321.4 | 319.7 | 324.1 | 158.30 | 11.04 MiB | 0.38x |

_stdout SHA-256 identical across all implementations and rounds: `7830282bc43598507bfee624e7f55c3bbd01505b2f8e8e4674117ca67e349c92`._

**Performance notes**:
- **64-bit masking** (`xor_mask_into`): 32 bytes per iteration as four 64-bit XORs instead of 10 instructions per byte; it is shared by the decoder, `encode_frame` and `mask_bytes`, so `big_64k` / `big_1m` / `big_16m` gained 3.4–4.5× over v0.2.1.
- **Text**: the OR accumulator of the unmasked words skips UTF-8 validation for pure-ASCII chunks; the shift-DFA validator (two dependency chains in flight) handles the rest at ~3.4 GB/s on mixed CJK/emoji text, and complete text messages are unmasked into a reusable scratch buffer and copied once into their `String` (v0.2.1 allocated and filled a fresh `Bytes` first, then copied it again into the `String`): `text_1m` 3.07×, now **1.64×** `tungstenite`.
- **Remaining gaps**: `big_64k` (0.89×) and `tiny_1m` (0.77×) through `next_message`. Each message needs a fresh payload `Bytes` (allocated zero-filled, then written) and boxed `Message` / `Result` values, and each is freed through the RC runtime; `tungstenite` moves its read buffer into the message. `Decoder::next_into` removes those per-message allocations: **0.94×** on `big_64k` and **1.22×** on `tiny_1m`.
- `drip_20k` is unchanged (per-byte feed overhead, already 9× `tungstenite`).
