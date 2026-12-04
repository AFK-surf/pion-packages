# `shadowsocks` — Sans-IO Shadowsocks SIP004 & UoT v2 Codec

A native and Wasm32 compatible **Shadowsocks SIP004 AEAD stream & UDP datagram codec** plus **sing `udp-over-tcp` (UoT v2) Connect-mode framing**, with zero `World` dependencies.

Built on the in-repo `crypto` (legacy RFC 1321 MD5, RFC 2104 HMAC-SHA1, RFC 5869 HKDF-SHA1), `crypto_accel` (cached AEAD keys) and `proxy` (`SocksAddr`, `DecodeStatus`) packages. Supported native targets accelerate AES-GCM with CPU instructions. Wasm32 uses the pure Pion path.

## Features

- **Key Derivation (`src/kdf.pion`)**:
  - `CipherMethod::{ Aes128Gcm, Aes256Gcm, ChaCha20Poly1305 }` (`16` / `32` / `32`-byte master key and salt).
  - `evp_bytes_to_key` / `evp_bytes_to_key_str`: OpenSSL `EVP_BytesToKey` (MD5, no salt, iteration count 1).
  - `derive_subkey` / `derive_method_subkey`: SIP004 `HKDF_SHA1(ikm = master_key, salt = salt, info = "ss-subkey", len = key_len)`.
- **Address Wire Codec (`src/types.pion`)**:
  - Reuses `proxy::SocksAddr` (`ATYP = 0x01` IPv4, `0x03` Domain `1..255` bytes rejecting CR/LF/NUL, `0x04` IPv6) with streaming `DecodeStatus[(SocksAddr, Int)]` and exact `[ATYP][ADDR][PORT]` framing.
- **SIP004 AEAD Stream Codec (`src/stream.pion`)**:
  - Caches pre-expanded `Aes128GcmKey` / `Aes256GcmKey` / `ChaCha20Poly1305Key` per session (using allocation-free `*_fast` paths on ChaCha20).
  - 96-bit little-endian monotonic nonces with `#verify`-checked overflow guard (`nonce96_can_increment`, `nonce96_next`) rejecting wrap-around (`SsError::NonceOverflow`); public constructors always initialize nonces at 0.
  - **Coalesced first write (`StreamWriter::write_connect` / `StreamClientSession::write_connect`)**: encodes `tx_salt` + encrypted `[ATYP][ADDR][PORT] || initial_payload` into one contiguous `Bytes` buffer, avoiding split-write traffic fingerprints.
  - **Master-key-scoped bounded `SaltFilter` (`src/salt_filter.pion`) & incremental decoder (`StreamReader`, `StreamClientSession`, `StreamServerSession`)**:
    - Default 256-slot bounded FIFO ring buffer (`SaltFilter::new()` / `SaltFilter::with_capacity`) injectable across `UdpCodec`, `StreamClientSession`, `StreamServerSession`, `StreamWriter`, and `StreamReader` under one master key.
    - **Outbound admission**: `UdpCodec::seal` and `StreamWriter::with_salt_filter` / `StreamClientSession` reject reuse and record `tx_salt` at initialization/seal so self-reflected local packets are blocked immediately.
    - **Pre-AEAD check, post-AEAD admission**: inbound decoders check `SaltFilter::contains(rx_salt)` in constant time prior to KDF/AEAD, and record `rx_salt` strictly **after** AEAD authentication passes (for streams, after Chunk 0 passes authentication and before delivering plaintext/target address), so forged ciphertexts cannot evict legitimate entries or poison the filter.
    - **Ring eviction boundary**: replay and cross-session salt uniqueness are strictly guaranteed over the most recent `capacity` (default `256`) outbound + authenticated inbound salts per `SaltFilter`; once `capacity` newer distinct salts are admitted, older slots are evicted FIFO (within a single active TCP stream, `StreamReader` additionally pins its own `forbidden_salt` and monotonic nonce `0, 1, 2, ...` for the lifetime of the stream).
    - **Bounded cross-call framing (`<= 16,417 B`) & EOF checks**: consumes complete frames directly from caller slices and retains at most one trailing incomplete step (`< 16,417 B`); strictly enforces `1 <= payload_len <= 0x3FFF` (explicitly rejecting `0`-length chunks) and provides idempotent `is_at_frame_boundary()` / `finish_eof()` because SIP004 has no explicit authenticated end-of-stream alert, allowing hosts to distinguish clean chunk boundaries from truncated salts, length headers, SOCKS5 addresses, or payloads at TCP EOF.
- **SIP004 AEAD UDP Datagram Codec (`src/packet.pion`)**:
  - `seal_udp_packet` / `open_udp_packet_stateless` / `UdpCodec`: `[salt][AEAD(nonce=0, [ATYP][ADDR][PORT][payload])]`.
  - Validates minimum packet length (`>= salt_len + 21` bytes) before key derivation.
  - Uses `SaltFilter` for outbound self-reflection prevention (`UdpCodec::seal`) and pre-AEAD filtering / post-AEAD admission (`UdpCodec::open`).
- **sing `udp-over-tcp` (UoT v2) Connect-Mode Framing (`src/uot.pion`)**:
  - Exports `UOT_V2_MAGIC_HOST = "sp.v2.udp-over-tcp.arpa"`.
  - `encode_uot_connect_header` / `decode_uot_connect_header`: `[is_connect = 1][ATYP][ADDR][PORT]`.
  - `encode_uot_datagram` / `decode_uot_datagram`, `UotConnectWriter`, `UotConnectReader` (request stream), and `UotDatagramReader` (client return stream starting directly at `[len: u16 BE][payload]`), sharing bounded (`<= 65,537 B`) cross-call framing and idempotent `is_at_frame_boundary()` / `finish_eof()`.

## Quick Start

```pion
import "proxy"
import "shadowsocks"

let method = shadowsocks::CipherMethod::ChaCha20Poly1305
let mk = shadowsocks::evp_bytes_to_key_str("my-password", method.key_len())

// Client coalesced first write
let writer = match shadowsocks::StreamWriter::new(method, mk, tx_salt) {
  Ok(w) => w
  Err(e) => panic(e.message())
}
let wire = writer.write_connect(proxy::SocksAddr::Domain("example.com"), 443, "GET / HTTP/1.1\r\n\r\n".to_bytes())

// Server incremental decode
let srv = match shadowsocks::StreamServerSession::new(method, mk, Some(server_tx_salt)) {
  Ok(s) => s
  Err(e) => panic(e.message())
}
```

## Formal-Verification Surface

The length and 96-bit nonce overflow guards are `#verify`-annotated and extract cleanly with `pionc extract-lean packages/shadowsocks` (`0` errors):
- `stream_chunk_len_valid`
- `nonce96_can_increment`
- `nonce96_next`

## Verification

- `pionc fmt --check packages/shadowsocks`
- `pionc check --json packages/shadowsocks`
- `pionc test --only-pkg --json packages/shadowsocks`: `21 / 21` passing tests covering OpenSSL `EVP_BytesToKey`, HKDF-SHA1 `"ss-subkey"`, Go stdlib byte-exact AES-128-GCM / AES-256-GCM stream & UDP vectors, ChaCha20-Poly1305 roundtrips, coalesced first writes, 1-byte and header/payload-split fragmentation, bounded (`<= 16,417 B` stream / `<= 65,537 B` UoT) tail buffering, idempotent `is_at_frame_boundary()` / `finish_eof()` EOF truncation guards, master-key-scoped `SaltFilter` (outbound self-reflection rejection, cross-session duplicate salt rejection, pre-auth tamper non-poisoning, and FIFO ring eviction), zero-length & `> 0x3FFF` chunk rejection, 96-bit nonce overflow, and bidirectional UoT v2 over SIP004 stream (`UotConnectReader` + `UotDatagramReader`).
- `packages/shadowsocks/wasm_smoke`: compiles cleanly to `wasm32` (`pionc build --target wasm32`) and executes Native debug / `--release` smoke checks (`shadowsocks_wasm_smoke: OK checks=4`).

## Head-to-Head Benchmark

Measured on `Linux x86_64` (shared 8-core Xeon Platinum 8581C build host) with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.38)` `--release` and `go1.24.4` via `sh packages/shadowsocks/bench/run_bench.sh` (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 identical).

| Workload | Pion Median | Go `stdlib` Median | Pion vs Go |
| --- | ---: | ---: | ---: |
| `AES-128-GCM` Stream (`16 MiB` `write_connect` + `feed`) | 856.475 ms (19.59 MB/s) | 51.525 ms (325.62 MB/s) | 0.06x |
| `AES-256-GCM` UDP (`5,000` `seal` + `open` with replay guard) | 327.950 ms (65,590.01 ns/op) | 66.713 ms (13,342.60 ns/op) | 0.20x |

Honest note: both workloads trail Go stdlib because `crypto`'s portable constant-time scalar AES-GCM runs against x86_64 AES-NI + PCLMULQDQ hardware acceleration in Go's `crypto/aes` and `crypto/cipher`. Peak RSS was not recorded (`N/A`).
