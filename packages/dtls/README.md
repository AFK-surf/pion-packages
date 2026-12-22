# dtls

DTLS 1.2 for WebRTC transports, written in the Pion language. 「Pion 语言实现，与 Go 社区的 `pion/dtls` / Pion WebRTC 项目无关」: Pion here is the programming language; this package is not related to the Go `pion/dtls` library or the Pion WebRTC project.

It is a Sans-IO client and server ([RFC 6347](https://www.rfc-editor.org/rfc/rfc6347)) with
`use_srtp` key export ([RFC 5764](https://www.rfc-editor.org/rfc/rfc5764)). It opens no socket, reads
no clock and draws no randomness: datagrams, a millisecond clock and entropy go in, `Output`s come out.
No `World`, no C sources of its own; Native and Wasm32. Cryptography is that of
[`crypto`](../crypto), [`crypto_accel`](../crypto_accel), [`asn1`](../asn1) and [`tls13`](../tls13).

```pion
import "dtls"

// secret, serial, random and ecdhe_secret: fresh bytes from the operating system's CSPRNG.
let me = dtls::Identity::self_signed_p256(secret, serial, "WebRTC", not_before, not_after)?
// Publish "a=fingerprint:" + me.fingerprint().to_string() and an `a=setup` value, then:
let role = dtls::role_from_setup(my_setup, dtls::Setup::parse(their_setup)?)?
let peer = dtls::PeerAuth::Fingerprints([dtls::Fingerprint::parse(their_fingerprint)?])
let conn = dtls::DtlsConn::new(
  dtls::DtlsConfig::new(role, me, peer),
  dtls::DtlsEntropy::{ random, ecdhe_secret },
)?

let mut todo = conn.start(now_ms)
// Host loop: act on `todo`, wait for a datagram or for poll_timeout(), then
//   todo = conn.handle_datagram(now_ms, datagram)   or   todo = conn.handle_timeout(now_ms)
for o in todo {
  match o {
    dtls::Output::Send(datagram) => socket_send(datagram)
    dtls::Output::Connected(info) => start_srtp(info.srtp_profile, conn.srtp_keys()?)
    dtls::Output::AppData(data) => sctp_input(data)
    dtls::Output::PeerClosed => stop()
    dtls::Output::Failed(e) => log(e.to_string())
  }
}
```

## API

- `DtlsConn`: `new`, `start`, `handle_datagram`, `poll_timeout`, `handle_timeout`, `send`,
  `max_payload`, `close`, `is_connected`, `info`, `confirm_peer`, `export_keying_material` (RFC 5705)
  and `srtp_keys`.
- `DtlsConfig::new(role, identity, peer_auth)` has WebRTC defaults; override fields with
  `DtlsConfig::{ ..config, mtu: 1100 }`.
- `Identity::self_signed_p256`, `from_p256_secret`, `from_pkcs8`; `Fingerprint::parse`, `to_string`,
  `of_certificate`, `matches`.
- `PeerAuth::Deferred` is for an offerer that receives the handshake before the answer's fingerprint:
  the handshake completes, but data and keys stay locked until `confirm_peer` accepts the certificate.
- `Setup::parse`, `Setup::answer`, `role_from_setup` for `a=setup`; `is_dtls_packet` for RFC 7983.
- `CookieSecret::check_datagram` answers unknown addresses without state; `DtlsConfig.cookie` does the
  same inside one association.

## What is implemented

| | |
| --- | --- |
| Version | DTLS 1.2 only. A ClientHello that also offers DTLS 1.3 is answered with 1.2 |
| Cipher suites | `TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256`, `TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256` |
| Key exchange | X25519, P-256 |
| Own certificates | P-256, RSA (2048 bits and more, PKCS#1 v1.5 SHA-256 signatures) |
| Peer certificates | P-256, P-384, Ed25519, RSA; authenticated by SHA-256 fingerprint, both sides. The client does not offer the P-384 group, so OpenSSL servers with a P-384 certificate refuse it |
| SRTP | `SRTP_AEAD_AES_128_GCM`, `SRTP_AES128_CM_HMAC_SHA1_80`, empty MKI |
| Extended master secret (RFC 7627) | required by default; without it there is no key export |
| HelloVerifyRequest | client follows; server cookie is an HMAC over address and hello, with key rotation |
| Fragmentation | both directions, any order, overlap allowed; 64 KiB per message by default |
| ChangeCipherSpec | the peer's must arrive before its Finished or data count |
| Retransmission | per flight, 1 s doubling to 60 s, 8 times; smaller datagrams after the second loss |
| Replay | 64-record window on authenticated sequence numbers |
| Close | `close_notify` sent and answered; alerts reported as errors |

Not implemented: DTLS 1.3, renegotiation (refused), session resumption, connection IDs, PSK, CBC and
ChaCha20-Poly1305 suites, ALPN, other fingerprint hashes, X.509 chain validation. The peer's
certificate is trusted by fingerprint alone; its names and dates are not looked at.

## Behaviour worth knowing

- **Large ClientHellos.** Browsers with post-quantum key shares send ClientHellos beyond one datagram.
  They are reassembled in any order. A cookie is earned by the first fragment alone, so the server
  keeps no state for the others.
- **Junk.** Malformed, unauthenticated and replayed records are dropped silently. Until the
  handshake is done its plaintext messages and alerts are believed, as in any DTLS 1.2 endpoint: run
  the handshake on an ICE-validated path, or demand a cookie.
- **Amplification.** Without a cookie or a validated path, one spoofed ClientHello draws a full
  server flight and its retransmissions. The cookie answer is 60 bytes, less than any ClientHello
  this package accepts.
- **Secrets.** The ephemeral key and the premaster secret are zeroed right after the key agreement;
  the master secret, record keys and undelivered data by `close`, a failure or the peer's close. Expanded
  hash and HMAC states inside the cryptography packages, and copies the host makes, are not covered.
  `Identity::wipe` and `SrtpKeys::wipe` erase what the host holds.
- **Limits.** `send` takes at most `max_payload()` bytes, 1,163 with the default MTU. Records never
  exceed the MTU, and sequence numbers never wrap.

## Tests

`pionc test packages/dtls`: the message, PRF, key schedule, Finished, fingerprint and signature vectors
of Go `pion/dtls` (MIT, listed in `THIRD_PARTY_NOTICES.md`), exporter vectors computed independently, a
ClientHello captured from Chrome 159, and whole associations over a simulated network with a virtual
clock: every single lost datagram, duplication, reordering, random loss, wrong fingerprints, stolen
certificates, damaged datagrams, a missing, late, repeated or malformed ChangeCipherSpec.
`wasm_smoke` prints the same bytes in Native and Wasm32; `thread_smoke` runs 8 threads of associations.

Interoperability, by hand:

- `sh packages/dtls/interop/run.sh`: 29 cases against OpenSSL `s_server` and `s_client -dtls1_2`, both
  directions. 24 complete and compare the exported SRTP keying material: client certificates, cookies,
  fragmentation, both SRTP profiles, a 2 KB ClientHello, handshake datagrams dropped with 25% probability. 5 are refusals that must happen.
- `python3 -B packages/dtls/interop/chrome.py`: a WebRTC handshake with headless Chrome in both
  `setup` roles.

## Performance

`python3 -B packages/dtls/bench/bench_compare.py`: client and server in one process on one core. A
handshake is mutually authenticated with P-256 certificates over X25519, and both sides export their SRTP
keys. A record fills a 1,200-byte datagram and is sealed, opened and read once.

<!-- docs:begin:dtls -->
AMD Ryzen 7 7745HX, Debian 13. Pion is `pionc build --release` at `062d379d`; OpenSSL 3.5.10, called from C (GCC 14.2.0 `-O3`); webrtc-rs `dtls` 0.17.4 (Rust 1.100.1).
1 warmup and 15 interleaved rounds; process start is included, and all three print the same bytes. A run fails unless both sides of every handshake export the same 56 bytes. Time is relative to OpenSSL, lower is better.

| Work | | Median (ms) | Min (ms) | P95 (ms) | Mean (ms), 95% CI | Each | Peak RSS (MiB) | Time vs OpenSSL, 95% CI |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 400 handshakes | Pion | 474.9 | 471.7 | 478.7 | 475.1 (473.8 to 476.4) | 1187 µs | 2.10 | 2.75x (2.73 to 2.76) |
| 400 handshakes | OpenSSL | 172.8 | 171.2 | 175.6 | 173.0 (172.3 to 173.8) | 432 µs | 9.07 | 1.00x |
| 400 handshakes | webrtc-rs | 325.1 | 322.6 | 327.9 | 325.1 (324.1 to 326.1) | 813 µs | 4.64 | 1.88x (1.87 to 1.89) |
| 250,000 records | Pion | 138.5 | 131.2 | 149.0 | 138.8 (135.3 to 142.3) | 2100 MB/s | 2.10 | 0.59x (0.57 to 0.60) |
| 250,000 records | OpenSSL | 237.0 | 222.4 | 250.0 | 236.5 (231.1 to 241.8) | 1227 MB/s | 9.21 | 1.00x |
| 250,000 records | webrtc-rs | 791.2 | 763.3 | 844.6 | 799.4 (780.7 to 818.1) | 368 MB/s | 4.52 | 3.38x (3.29 to 3.47) |
<!-- docs:end:dtls -->
