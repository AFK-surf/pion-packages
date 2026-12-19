# `tls13` — Sans-IO TLS 1.3 client and server

A native and Wasm32 compatible **TLS 1.3 client and server core (RFC 8446)**, also over QUIC v1 (RFC 9001), with no `World` dependency. The host owns the socket, the clock and the randomness; the core turns bytes in into bytes out. It can suspend for system trust verification or a client signature.

Built on the in-repo `crypto` (P-256/P-384 ECDH/ECDSA, RSA-PSS and PKCS#1 v1.5 verification, SHA-384), `asn1` (X.509 and hostname matching) and `crypto_accel` (AES-GCM and ChaCha20-Poly1305 record protection, X25519, Ed25519, SHA-256/HMAC) packages. Supported native targets run those on native kernels (AES-NI/VAES, SHA extensions, radix-2^51 Curve25519). Wasm32 uses the pure Pion path with the same results.

## Features

- **Cipher suites**: `TLS_AES_128_GCM_SHA256`, `TLS_AES_256_GCM_SHA384`, `TLS_CHACHA20_POLY1305_SHA256`.
- **Key exchange**: hybrid `X25519MLKEM768` (`0x11EC`, RFC 10024; ML-KEM-768 through `crypto_accel`'s native kernel, the `mlkem768` package on Wasm32, byte-identical), `x25519` and `secp256r1`, including **HelloRetryRequest** (group switch, cookie echo, `message_hash` transcript folding, one retry at most, suite/group consistency checks).
- **Post-quantum by default**: `ClientConfig::new` advertises `supported_groups` `[0x11EC, 0x001D, 0x0017]` and sends one 1,216-byte `X25519MLKEM768` key share built from `ClientEntropy.mlkem_seed` (64 bytes) and `x25519_secret`. A server that selects `0x11EC` answers with a 1,120-byte share and the 64-byte combined secret feeds the key schedule. A classic server answers with a HelloRetryRequest for `x25519` and the client retries with an X25519 share. The hybrid private key is zeroized once the ServerHello or HelloRetryRequest has been processed and on any failure. Set `supported_groups` and `key_share_groups` to `[group_x25519]` for a classic-only client, which needs no `mlkem_seed`. `interop/run.sh` checks the default, HelloRetryRequest and classic-only paths against a Go 1.24+ `crypto/tls` server, plus P-384 chains ("P-384 root -> P-384 intermediate -> P-384 or P-256 leaf", "RSA root -> P-384 intermediate -> P-384 leaf") verified in pure Pion against a single CA anchor and their rejections.
- **Full handshake**: ClientHello (SNI, ALPN, `supported_versions`, `signature_algorithms`, `key_share`, …) → ServerHello → handshake secrets → EncryptedExtensions (ALPN, `record_size_limit`, unsolicited-extension rejection) → Certificate → **certificate verification effect** → CertificateVerify → server Finished → application secrets → client Finished.
- **CertificateVerify**: `ed25519`, `ecdsa_secp256r1_sha256`, `ecdsa_secp384r1_sha384` (v0.2.1, advertised by `ClientConfig::new`), `rsa_pss_rsae_sha256/384/512` (the signature proves possession of the leaf key; scheme/key mismatches are `illegal_parameter`).
- **Configurable ClientHello layout**: `ClientConfig.extension_order` is a list of `ClientExt` slots emitted in order (`Padding`, `Raw` for GREASE, …), so a profile can reproduce a ClientHello byte for byte — the RFC 8448 traces are reproduced exactly.
- **Records**: TLSInnerPlaintext padding, per-direction 64-bit sequence numbers with overflow guard, fragment/coalesce tolerant reassembly, RFC 8449 `record_size_limit` enforced on send (peer's limit) and on receive (our advertised limit, counting the content type and padding; records decrypted before EncryptedExtensions are checked retroactively), middlebox compatibility mode (32-byte `legacy_session_id` + dummy `change_cipher_spec`).
- **Post-handshake & PSK**: NewSessionTicket consumed and dropped, KeyUpdate in both directions (answering `update_requested`), `close_notify`, fatal alert classification (`TlsError::PeerAlert(code)` + `alert_name`). Supports RFC 8446 §4.2.11 External PSK with mandatory `psk_dhe_ke` (`HandshakeOptions.psk`, `ServerConfig.psks`, `VerifyMode::Psk`); 0-RTT and session tickets are not offered. When a PSK is selected, both client certificate requirements and client-side certificate pinning are satisfied by the PSK identity.
- **Client authentication**: optional host-owned ML-DSA-87, ECDSA P-256 or Ed25519 credentials (Ed25519 since 0.6.1, for peer-to-peer stacks whose self-signed certificates carry the endpoint key). Without an identity, CertificateRequest is answered with an empty Certificate.

## Certificate verification

Keep the existing `VerifyPolicy { anchor, pin_sha256 }` literal. Pass
`HandshakeOptions` as the final constructor argument to configure new
pins, a post-quantum algorithm policy, or a client identity.

| Trust anchor | Required checks | Reported mode |
| --- | --- | --- |
| `System` | Platform path, server identity and dates, plus every configured pin list | `HostSystem` |
| `SingleCaDer(ca)` | Path to that configured CA, server identity and dates, plus every configured pin list | `PrivateCa` |
| `PinnedLeaf` | Matching leaf pin, SAN, dates, server KeyUsage and EKU where present | `LeafPin` |

All three modes require CertificateVerify and Finished. Set `now_unix` whenever
using pins or a private CA. `System` emits `VerifyChain` and waits for
`resume_verify`. The host must verify the selected path, including the
algorithm restriction if the effect carries `required_cert_algorithm`.

`pin_sha3_384([...])` hashes the complete leaf certificate DER.
`pin_spki_sha3_384([...])` hashes the full, original SPKI DER TLV preserved by
`asn1`. Each supplied list accepts any entry for rotation. When both lists
are set, both must match. These SHA3-384 values are application pins. TLS
transcript and key schedule hashing use the negotiated suite.

The legacy 32-byte `pin_sha256` field matches leaf DER or the DER of an explicit
`SingleCaDer`. To migrate a previously pinned private CA, supply its trusted
DER as `SingleCaDer`. For a previously pinned leaf that intentionally uses direct
trust, select `PinnedLeaf` and supply its name and time. The peer's certificate
list is available as path material only.

`verify_chain_with_anchor` checks: every link signature (RSA PKCS#1 v1.5 SHA-256/384/512, ECDSA P-256 / P-384 with SHA-256 / SHA-384 / SHA-512 (RFC 5758 §3.2: the signature OID selects the hash and the issuer key the curve; `secp384r1` SPKI validated on the curve), Ed25519 and ML-DSA-87; P-521 and RSA-PSS-signed certificates are not supported yet), so WebPKI-shaped chains "RSA or P-384 root -> P-384 intermediate -> P-384 or P-256 leaf" verify in pure Pion, every validity period at `ClientConfig.now_unix` (anchor included), `cA` / `keyCertSign` / `pathLenConstraint`, the leaf's `serverAuth` EKU when an EKU is present, the leaf's KeyUsage allowing `digitalSignature` when present (also enforced for leaf pins and the host path), CA EKUs allowing `serverAuth` or `anyExtendedKeyUsage` when present, including on the trust anchor, the `server_name` identity against SAN dNSName / iPAddress only (`[v6]` brackets accepted; a leaf without subjectAltName is rejected, no CN fallback), rejection of unknown critical extensions, and every CA's `NameConstraints` (dNSName, IPv4 / IPv6 permitted / excluded subtrees) applied to every certificate below it in the path; critical constraints on other name forms are rejected. `TlsClient::peer_certificates` returns the presented chain, also after a rejection, for diagnostics.

## Raw public keys (RFC 7250)

`ClientConfig.server_certificate_types` / `client_certificate_types` and the same fields of
`ServerConfig` enable RFC 7250 raw public keys. Each is a preference list of `cert_type_raw_public_key`
(2) and `cert_type_x509` (0); empty (the default) sends and accepts nothing new, so existing
configurations behave and serialize exactly as before.

```pion
let cfg = tls13::ClientConfig::{
  ..tls13::ClientConfig::new("peer.example"),
  server_certificate_types: [tls13::cert_type_raw_public_key],   // the server must send a raw key
  client_certificate_types: [tls13::cert_type_raw_public_key],   // we authenticate with one
}
let options = tls13::HandshakeOptions::{
  ..tls13::HandshakeOptions::default(),
  client_identity: Some(tls13::ClientIdentity::{
    generation: g, credential_id: 1UL, certificate_chain: [spki_der], signature_schemes: [tls13::sig_ed25519], required: true,
  }),
}
// The host gets VerifyChain with certificate_type == cert_type_raw_public_key and
// der_certs == [server SubjectPublicKeyInfo DER]: authenticate the key, never as an X.509 chain.
```

- **ClientHello**: `client_certificate_type` (19) and `server_certificate_type` (20) carry the
  configured lists. A server parses them strictly (`decode_error` for an empty or mis-sized list)
  and a second ClientHello must repeat them.
- **Negotiation** (server): the first configured type the client offers, where a missing extension
  means X.509 only. No type in common is `unsupported_certificate`; for a client certificate that
  happens only when client authentication is required (optional authentication then sends no
  CertificateRequest). A server with empty lists ignores the extensions. EncryptedExtensions carries
  the single selected type only in reply to the client's extension (and `client_certificate_type`
  only with a CertificateRequest).
- **EncryptedExtensions** (client): exactly one byte that the client offered (`decode_error` /
  `illegal_parameter`), unsolicited extensions are `unsupported_extension`. A missing
  `server_certificate_type` means X.509: when the client did not offer X.509 the handshake fails with
  `unsupported_certificate`, never falling back. The same rule applies to a CertificateRequest
  without `client_certificate_type`.
- **Certificate**: exactly one `CertificateEntry` whose `cert_data` is a canonical DER
  `SubjectPublicKeyInfo` (`parse_raw_public_key`: no trailing bytes, `unused_bits == 0`, no
  parameters for Ed25519 / ML-DSA-87, no small-order Ed25519 point, Ed25519 / P-256 / P-384 /
  ML-DSA-87 / RSA). An X.509 certificate, two entries or a malformed key is `bad_certificate`.
  CertificateVerify uses the same transcript and must verify with that key.
- **Authentication**: client side `TrustAnchor::System` (host, `VerifyChainEffect.certificate_type`),
  `PinnedSpki` or `PinnedLeaf` (every pin list is over the `SubjectPublicKeyInfo` DER); server side
  `ClientAuth.anchor` `System` or `PinnedLeaf` (SHA-256 of the key). Configurations that cannot
  authenticate a raw key (a CA anchor) are refused by `TlsClient::new` / `TlsServer::new`.
  `HandshakeInfo.peer_certificate_type` reports what the peer sent.
- **Credentials**: a server credential whose leaf is an X.509 certificate serves both types (its
  `SubjectPublicKeyInfo` for raw keys); a credential whose only entry is a bare
  `SubjectPublicKeyInfo` serves raw keys only. A client identity that is a bare
  `SubjectPublicKeyInfo` needs `client_certificate_types == [cert_type_raw_public_key]`.

## Post-quantum policies and client identity

Set `HandshakeOptions.algorithms` to `AlgorithmPolicy::Cnsa2` to require
standalone ML-KEM-1024 (`0x0202`), AES-256-GCM/SHA-384 (`0x1302`), and ML-DSA-87
(`0x0906`) for the handshake and certificate path. Set `HybridPq` for explicit
RFC 10024 P-384/ML-KEM-1024 interop (`0x11ED`, P-384 first). Both profiles use
full handshakes without early data. For P-384 alone, select `group_secp384r1`
in the configured group lists.

The server supports standalone ML-KEM-1024 with `ServerConfig.supported_groups`
set to `[group_mlkem1024]`. Use `suite_aes_256_gcm_sha384` and an ML-DSA-87
credential for a `Cnsa2` client. Supply 32 fresh bytes in `ServerEntropy.mlkem_m`.
The server uses that randomness once for the negotiated ML-KEM group and wipes
its copy after encapsulation or on handshake failure.

```pion
let options = tls13::HandshakeOptions::{
  ..tls13::HandshakeOptions::default(),
  algorithms: tls13::AlgorithmPolicy::Cnsa2,
  pins: tls13::pin_spki_sha3_384([server_spki_digest]),
  key_share_entropy: tls13::KeyShareEntropy::{
    p384_secret: Bytes::new(0), mlkem1024_seed: fresh_seed_64,
  },
}
```

Use independent entropy for every connection and every KEM and a separate
48-byte P-384 scalar when offering P-384. The client wipes its private copies.

For mTLS, configure `client_identity: Some(ClientIdentity { ... })` with its
certificate chain, allowed signature schemes, host credential ID and fresh
nonzero connection generation. Use `required: true` to fail when the server
does not request a compatible identity. ECDSA P-256 and Ed25519 (`sig_ed25519`)
are available with explicit interop configuration. The host owns the private key. Certificate selection
requires the leaf to match recognized KeyUsage and ExtendedKeyUsage filters in
the server's request. For an RSA-PSS-signed leaf sent alone, the server must
offer both RSA-PSS signature scheme families for the leaf's digest. Including
its issuer lets selection use the scheme that matches the issuer's key.

After the server chain, pins, CertificateVerify and Finished succeed, the core
emits `SignClientVerifyEffect`. Sign its `content` and resume with
`ClientVerifySignature`, echoing the generation, credential, scheme and token.
The core verifies the signature before sending the client Certificate,
CertificateVerify and Finished. Stale results have no transport effect. Close
cancels a pending signature. The application traffic keys and exporter are
derived at the server Finished transcript boundary.

## Encrypted ClientHello

`HandshakeOptions.ech` offers Encrypted ClientHello ([RFC 9849](https://www.rfc-editor.org/rfc/rfc9849)) on `TlsClient`. The server name is encrypted to the server's ECH key, and the visible ClientHello names only the public name of the configuration.

```pion
let options = tls13::HandshakeOptions::{
  ..tls13::HandshakeOptions::default(),
  ech: Some(tls13::EchOptions::{
    config_list: ech_config_list,       // `ech` of the HTTPS record, see packages/dns
    ech_inner_random: fresh_random_32,
    ech_hpke_sk: fresh_x25519_key_32,
  }),
}
```

Both random values must be fresh and independent of everything in `ClientEntropy`. `TlsClient::new` fails with `InvalidState` when they repeat a value from there, and when the list has no configuration the client supports. It never falls back to a plain ClientHello.

- **Hello**: the visible ClientHelloOuter holds the public name and the standard slots that do not depend on the server, such as `key_share`, `supported_groups`, `signature_algorithms`, `supported_versions` and `psk_key_exchange_modes`. The inner hello references them through `ech_outer_extensions`, so the 1.2 KB hybrid key share is sent once. `server_name`, ALPN and every `Raw` extension are only in the encrypted ClientHelloInner. A `Raw` extension type has to be a 16-bit value that no other slot or ECH itself manages. Otherwise `TlsClient::new` fails.
- **Padding**: the inner hello is padded as §6.1.3 recommends, which hides the length of the server name. The lengths of ALPN and `Raw` extensions are hidden only by rounding the whole message up to 32 bytes.
- **HelloRetryRequest**: the second hello is sealed in the same HPKE context with an empty `enc`. The ServerHello has to confirm ECH again.
- **Accepted**: `HandshakeInfo.ech_accepted` is true and the certificate is checked for `server_name`.
- **Rejected**: the client completes the outer handshake for the *public name*. `VerifyChainEffect.server_name` holds that name, so verify the name in the effect rather than the one you configured. Only after the chain, host name, pins, CertificateVerify and Finished have all been verified does the call fail with `TlsError::EchRejected(configs)`. Write the bytes in `TlsFailure.alert`, which are the client's Finished and an `ech_required` alert, and close the connection.
  - `Some(list)`: connect again to the same address with this `config_list`, with new entropy, once. A second rejection is an error.
  - `None`: the server has securely disabled ECH for this name.
- **Any other failure** discards the retry configurations. Do not retry without ECH, because an attacker can cause such a failure.

A rejected connection sends no application data, answers a CertificateRequest with an empty Certificate without calling the signer, reads no session ticket and has no exporter. Pins of the configured server also apply to the public name, so a pinned client cannot use retry configurations unless the certificate of the public name matches too.

`AlgorithmPolicy::Cnsa2` refuses ECH, because its HPKE suites use X25519 and SHA-256. `QuicTlsClient` refuses it as well. PSK and early data cannot be combined with ECH.

## Truncation and end of stream

Once the server's traffic is protected (from ServerHello on), only AEAD-authenticated alerts are accepted: a plaintext alert record is `unexpected_message`. When the transport reports end of stream, call `TlsClient::transport_closed()`: it returns `Ok(())` only after the handshake completed and an authenticated `close_notify` arrived (`Output::PeerClosed`), and `Err(TlsError::UnexpectedEof)` otherwise. A `close_notify` before the handshake completes aborts it with `UnexpectedEof`.

## Server

`TlsServer::new(cfg, entropy)` is the server side over TLS records; `QuicTlsServer` is the
same handshake over QUIC CRYPTO streams. Both share one state machine.

```pion
let cred = tls13::ServerCredential::{ chain: [leaf_der, intermediate_der], key: tls13::ServerKey::Ed25519(seed), names: [] }
let cfg = tls13::ServerConfig::{ ..tls13::ServerConfig::new([cred]), alpn: ["h2", "http/1.1"], now_unix: now }
let ent = tls13::ServerEntropy::{
  random: r32, x25519_secret: k32, p256_secret: d32, p384_secret: d48, mlkem_m: m32, signature_rnd: Bytes::new(0),
}
let s = match tls13::TlsServer::new(cfg, ent) { Ok(s) => s; Err(e) => return Err(tls13::tls_error_message(e)) }
// s.feed(bytes) -> [Send(ServerHello + flight)], later [Connected(info)], [AppData(..)], ...
// s.write(data), s.key_update(request_peer), s.close(), s.transport_closed(), s.server_name(), s.alpn(),
// s.peer_certificates(), s.export_keying_material(label, context, length)
```

- **ClientHello checks**: `legacy_version` 0x0303 and `supported_versions` with 0x0304 (else
  `protocol_version`), only the null compression method, no duplicate extension,
  `pre_shared_key` last, key shares only for groups in `supported_groups` and at most one
  per group (`illegal_parameter`), `signature_algorithms`, `supported_groups` and `key_share`
  present (`missing_extension`), a valid host name in `server_name`, a session ID of at most
  32 bytes, and no QUIC transport parameters over TCP (`unsupported_extension`).
- **Negotiation** follows the server's preference lists: the first configured suite the
  client offers; the first configured group the client sent a share for, otherwise a
  **HelloRetryRequest** for the first configured group in the client's `supported_groups`
  (the second ClientHello must repeat the first, with exactly the requested share); the
  first configured ALPN protocol the client offers (`no_application_protocol` when there is
  none in common); and the first credential whose `names` match SNI (exact or one-label
  `*.` wildcard, without case) and whose scheme the client accepts, falling back to
  credentials without names (`unrecognized_name` when none serves the name).
- **Groups**: `x25519_mlkem768`, `x25519`, `secp256r1`, `secp384r1`, and opt-in
  `mlkem1024`. **Credentials**:
  Ed25519, ECDSA P-256 and P-384 (DER signatures) and ML-DSA-87 (hedged with
  `signature_rnd`, deterministic when it is empty).
- **Client authentication** (`client_auth: Some(ClientAuth { .. })`): CertificateRequest with
  the configured schemes; the client chain is verified against a `SingleCaDer` or `Roots`
  anchor in pure Pion (`clientAuth` EKU when present, KeyUsage, validity, CA rules), against
  a SHA-256 pin (`PinnedLeaf`), or by the host through `Output::VerifyChain` and
  `resume_verify` (`System`). `required: true` fails an empty Certificate with
  `certificate_required`; then CertificateVerify and Finished are checked.
- **Records**: the flight is fragmented at the client's `record_size_limit`; a configured
  `record_size_limit` is answered when the client offers one. Middlebox compatibility mode
  gets a dummy `change_cipher_spec` after the first handshake message, and one from the
  client is accepted until its Finished. Offered 0-RTT data is skipped by trial decryption
  (up to 64 KiB) and never accepted. The server sends with application keys right after its
  Finished, but `write` waits for the client Finished. KeyUpdate both ways, `close_notify`,
  truncation detection and exporters behave as on the client.
- Ephemeral secrets are zeroized once the key exchange used them, handshake secrets after
  the client Finished, and everything on failure or `close`.

### QUIC server

`QuicTlsServer::new(cfg, ent, local_transport_params, client_initial_dcid)` requires
`cfg.alpn`. `start()` returns the Initial secrets; feed CRYPTO data with
`feed_crypto(level, bytes)`. After the ClientHello it emits, in order,
`SendCrypto(Initial, ServerHello)`, `InstallSecrets(Handshake, ..)`,
`SendCrypto(Handshake, flight)`, `InstallSecrets(OneRtt, ..)` (send 1-RTT data, but process
received 1-RTT packets only after `HandshakeComplete`) and `PeerTransportParams`;
`HandshakeComplete(info)` follows the client Finished. A non-empty `legacy_session_id` or
CRYPTO data at the wrong level is `PROTOCOL_VIOLATION` (0x0a); missing transport parameters
are `missing_extension` and a missing or unmatched ALPN `no_application_protocol`
(`quic_tls_close_code`). EndOfEarlyData and any post-handshake message are
`unexpected_message`.

## WebPKI roots

`TrustAnchor::Roots(store)` verifies the server chain in pure Pion against every anchor of
a `RootStore`, indexed by subject name. Fill it with the Mozilla set of the
`webpki_roots` package (`store.add_constrained(r.der, r.permitted_dns)` for each root) or
with private CAs (`RootStore::from_der`). `verify_server_chain` and `verify_client_chain`
run the same checks directly. `HandshakeInfo.verify_mode` is then `RootStore`.

## Quick start

```pion
import "tls13"

let cfg = tls13::ClientConfig::{ ..tls13::ClientConfig::new("example.com"), alpn: ["h2", "http/1.1"] }
let ent = tls13::ClientEntropy::{ random: r32, session_id: sid32, x25519_secret: k32, p256_secret: d32, mlkem_seed: s64 }
let c = match tls13::TlsClient::new(cfg, ent) { Ok(c) => c; Err(e) => return Err(tls13::tls_error_message(e)) }
// c.start() -> [Send(ClientHello)]; c.feed(bytes) -> outputs; c.resume_verify(verdict) after VerifyChain;
// c.write(data) -> records; c.key_update(request_peer); c.close() -> close_notify record;
// c.transport_closed() at end of stream (Ok only after an authenticated close_notify).
```

Every call returns `Result[Array[Output], TlsFailure]`; a `TlsFailure` carries the `TlsError` and the (possibly empty) records to write before closing the transport.

## QUIC v1 handshake

Use `QuicTlsClient::new(cfg, entropy, local_transport_params, initial_dcid)` with an ALPN
offer such as `["h3"]`. The adapter supplies an empty TLS session ID and adds the
serialized transport parameters to ClientHello. The transport owns packet protection,
CRYPTO offsets, reassembly, and retransmission. Pass newly contiguous CRYPTO bytes
to `feed_crypto(level, bytes)` once that level's receive keys are installed, and reply
to `VerifyChain` with `resume_verify(verdict)`.

Process outputs in order. `InstallSecrets(level, suite, rx, tx)` hands ownership of the
directional secrets to the transport. Use `quic_hkdf_expand_label` with `"quic key"`,
`"quic iv"`, `"quic hp"`, or `"quic ku"` and the suite's hash. After a QUIC Retry,
`quic_v1_initial_secrets(retry_source_cid)` derives the replacement Initial secrets.
`SendCrypto` gives the bytes and the encryption level to send them at.

`PeerTransportParams` passes the extension body to the transport for parsing and
validation. Treat it as authenticated after `HandshakeComplete(info)`, which carries the negotiated parameters and signals TLS
completion. QUIC handshake confirmation arrives separately through `HANDSHAKE_DONE`.
`quic_tls_close_code(error)` supplies the CONNECTION_CLOSE error code for a protocol
failure. Use `close()` to erase private handshake material and discard buffered CRYPTO
when the transport ends or rejects peer transport parameters. The client also exposes
`is_connected()` and `peer_certificates()` for diagnostics.

## Exporting keying material

Call `export_keying_material(label, context, length)` on `TlsClient` after
`Connected` or on `QuicTlsClient` after `HandshakeComplete`. The RFC 8446
§7.5 exporter uses the transcript through the authenticated server Finished.
Use an application-specific label of 1–249 bytes. Both `None` and an empty
context hash the empty string. The output length can be 0–8160 bytes for
SHA-256 or 0–12240 bytes for SHA-384. Calls fail before handshake completion
and after `close()`, which erases the exporter master secret.

## Changes in 0.6.6

Single-block HKDF expansion returns a full digest directly or copies the requested prefix
and erases the temporary digest. For ASCII labels the encoded label and counter share one
buffer. UTF-8 labels and multi-block expansion retain their existing wire encoding.
No API changes.

## Migrating to 0.6.5

No API change. The handshake transcript is a running hash (`crypto_accel::Sha256Accel` or
`crypto::Sha384`, needs `crypto_accel` 0.1.7 and `crypto` 0.8.3): each handshake message is hashed
once, and `Hash(transcript)` for Derive-Secret, CertificateVerify and Finished is the digest of the
running state instead of a hash of every message so far. Messages written before the suite is
known (the first ClientHello) are kept until the first digest fixes the hash, then absorbed and
dropped. A HelloRetryRequest still restarts the transcript with
`message_hash(Hash(ClientHello1))` on both sides. The ECH acceptance check forks the running inner
transcript (`clone`) instead of copying it with the ServerHello appended.

## Migrating to 0.6.4

No API change. Handshake messages, the encrypted flight and the transcript are built in a growing
byte buffer with block copies (a `StringBuilder` copied `Bytes` one byte at a time with Pion
`974cc451`), the transcript hash is taken over that buffer in place, and leaf pins and other
SHA-256 digests use `crypto_accel::sha256`. Fewer instructions per handshake, most with
X25519MLKEM768, whose 1,184- and 1,088-byte key shares were copied byte by byte several times.

## Migrating to 0.6.3

No API change. The X25519MLKEM768 key share uses `crypto_accel::mlkem768_*` (same bytes as
`mlkem768`), which needs `crypto_accel` 0.1.5.

## Migrating to 0.6.2

`ClientConfig`, `ServerConfig`, `VerifyChainEffect` and `HandshakeInfo` gained fields
(`server_certificate_types`, `client_certificate_types`, `certificate_type`,
`peer_certificate_type`). Configurations built with `..ClientConfig::new(..)` /
`..ServerConfig::new(..)` keep compiling and behaving as before; a struct literal listing every
field needs the new ones. A host that answers `VerifyChain` must treat
`certificate_type == cert_type_raw_public_key` as a bare key, never as an X.509 chain; it only
occurs when raw public keys were configured.

## Migrating to 0.6.0

`TrustAnchor` has the new case `Roots` and `VerifyMode` the case `RootStore`; exhaustive
matches on them need a new arm. Everything else is additive (`TlsServer`, `QuicTlsServer`,
`RootStore`, `verify_server_chain`, `verify_client_chain`).

## Migrating to 0.5.0

`HandshakeOptions` has the new field `ech`, `HandshakeInfo` has `ech_accepted`, `ServerHello` has `ech_offset`, and `TlsError` has the case `EchRejected`. Code that builds its options from `HandshakeOptions::default()` and its entropy from a `ClientEntropy` literal compiles unchanged.

## Migrating to 0.3.0

The TCP client's negotiated ALPN is available through both `client.alpn` and
`client.alpn()`. Handshake state fields are encapsulated. Use `pending_verify()`,
`peer_certificates()`, `is_connected()`, and the `HandshakeInfo` in `Output::Connected`
to observe progress and negotiated parameters. Exhaustive `TlsError` matches
can handle the new `LocalAlert(code, diagnostic)` case.

`build_client_hello` returns `Result[Bytes, TlsError]`. An extension vector that exceeds
the 16-bit length field fails with `InvalidState`, including during HelloRetryRequest.

## Formal-verification surface

The framing kernels are `#verify` and extract with `pionc extract-lean --pkg tls13` (zero errors): `record_header_alert`, `record_total_len`, `u24_value`, `handshake_frame_len`, `seq_next`, `inner_type_index`, `send_fragment_limit`, `quic_crypto_error_code`, the ECHConfigList layout (`ech_config_list_ok`, `ech_layout`), the ECH transitions (`ech_after_hello`, `ech_outcome`) and `ech_padding_len`. `proofs/TlsProofs` proves the parser bounds, that only an authenticated rejection reports retry configurations, that a rejected handshake never reaches application data, and that the padded length does not depend on the server name.

## Verification

- `pionc test --only-pkg --json packages/tls13`: RFC 8448 §3 (simple 1-RTT: ClientHello, client Finished, application data and `close_notify` records byte-identical; NewSessionTicket consumed) and §5 (HelloRetryRequest to P-256 with cookie and padding: ClientHello1, ClientHello2 and client Finished byte-identical); tampered CertificateVerify / Finished (`decrypt_error`), corrupted tags (`bad_record_mac`), one-octet-at-a-time feeding, single-chunk delivery of flight + ticket + data + close; a scripted server covering leaf / CA / forged / non-CA / missed pins, expired leaves, wrong and empty hostnames, P-256 chains, AES-256-GCM-SHA384 and ChaCha20-Poly1305, ALPN, unsolicited extensions, 7-byte handshake records, `101 Switching Protocols` plus the first WebSocket frame coalesced with the server flight, KeyUpdate both ways, compatibility mode, peer alerts, TLS 1.2 downgrade answers and declined client authentication.
- `transcript_test.pion`: the running transcript hash against `Hash(every byte so far)` after each message for SHA-256 and SHA-384 across the 64- and 128-byte block boundaries, `hash_with` forks, and the HelloRetryRequest `message_hash` restart; client/server handshakes over X25519, X25519MLKEM768, AES-256-GCM-SHA384 and HelloRetryRequest (also with SHA-384 and compatibility mode) with matching exporters.
- `sh packages/tls13/interop/rustls/run.sh`: Pion against rustls 0.23 (aws-lc-rs) in both
  directions, 22 scenarios: X25519, X25519MLKEM768, HelloRetryRequest to P-256,
  AES-256-GCM, ChaCha20-Poly1305, a P-384 chain, mutual TLS and ALPN over TLS records, and
  X25519, X25519MLKEM768 and HelloRetryRequest over QUIC. Each compares the negotiated
  parameters and exporter values and runs data both ways, a KeyUpdate and `close_notify`
  (QUIC: transport parameters).
- `sh packages/tls13/interop/run.sh`: checks RFC 8446 exporter bytes against Go
  `crypto/tls` for all three suites, including HelloRetryRequest with AES-128-GCM.
  Tests cover absent, empty and nonempty contexts and lengths of 0, 32, 64 and
  the negotiated hash's HKDF limit.
- `sh packages/tls13/interop/run.sh -ech`: Encrypted ClientHello against a real Go `crypto/tls` server. It covers acceptance with all three HPKE AEADs, acceptance after HelloRetryRequest, an authenticated rejection (with and without a CertificateRequest) followed by a successful retry, and rejections by servers that cannot authenticate as the public name.
- `packages/tls13/wasm_smoke`: rebuilds the RFC 8448 §3 ClientHello, checks the key schedule and round-trips records on all three suites (Native + `wasm32`).
- Host names may be DNS names or IP literals (`192.0.2.7`, `2001:db8::1`, `[2001:db8::1]`); IP literals send no SNI and match IP SANs.

Run the post-quantum TCP and UDP reference matrix on Linux with OpenSSL
3.5.10, Go 1.27.3, quic-go 0.63.0 and Node.js using
`sh packages/tls13/interop/pq/check.sh /path/to/openssl /path/to/pion_wasm_rt.mjs`.
It builds one executable containing both clients and replays their live
commands through the same combined Wasm32 entry point.

## Head-to-head benchmark

`sh packages/tls13/bench/run_bench.sh` (`CPU=<n>` pins every run) compares Pion
(`TlsClient` <-> `TlsServer`, `QuicTlsClient` <-> `QuicTlsServer`) with rustls 0.23.49
(aws-lc-rs) and Go `crypto/tls`, all `--release`, client and server in one process over
memory, Ed25519 leaf pinned by SHA-256. 0.6.5 on an idle Xeon VM without SHA extensions
(pinned core, 1 warmup + 9 rounds, 0.6.4 in the same rounds): X25519 handshake 0.67× of rustls
(0.63×), X25519MLKEM768 0.65× (0.53×), QUIC handshake 0.80× (0.75×), AES-128-GCM records 1.24×
(1.23×), ChaCha20-Poly1305 records 1.64× (1.64×); the running transcript hash makes handshakes
5–18 % faster there (1.3–4.1 % fewer instructions on Apple M5 Max, which has SHA-256 instructions); see
[BENCHMARKS.md](../../BENCHMARKS.md#tls13-v065-running-transcript-hash).
Previous run (0.6.4), same VM type, 0.6.3 in the same rounds:
X25519 handshake 0.63× of rustls (0.62×), X25519MLKEM768 0.53× (0.50×), QUIC handshake 0.75×
(0.74×), AES-128-GCM records 1.23×, ChaCha20-Poly1305 records 1.64× (this host has no VAES); see
[BENCHMARKS.md](../../BENCHMARKS.md#tls13-v064-block-copies-for-handshake-encoding-and-the-transcript).
Previous run (0.6.3), 2026-12-14, one pinned core of an idle
AMD EPYC 9B45 VM, Rust with fat LTO, 1 warmup + 9 interleaved rounds, identical stdout
SHA-256, 0.6.2 in the same rounds:

| Workload | Pion 0.6.3 | Pion 0.6.2 | rustls | 0.6.3 vs rustls |
| --- | ---: | ---: | ---: | ---: |
| Full handshake X25519 + Ed25519 + 4 B ping | 185 µs | 194 µs | 112 µs | 0.61× |
| Full handshake X25519MLKEM768 | 273 µs | 519 µs | 158 µs | 0.58× |
| QUIC v1 TLS handshake | 175 µs | 183 µs | 120 µs | 0.68× |
| 256 MiB as 16 KiB records, AES-128-GCM | 2,603 MB/s | 2,601 MB/s | 4,245 MB/s | 0.61× |
| 256 MiB as 16 KiB records, ChaCha20-Poly1305 | 1,265 MB/s | 788 MB/s | 1,126 MB/s | 1.12× |

ChaCha20-Poly1305 records are now ahead of rustls; the other rows are behind. Details and
history: [BENCHMARKS.md](../../BENCHMARKS.md#tls13-v063-ml-kem-768-and-chacha20-poly1305-on-crypto_accel-015)
and the profile breakdown in [BENCHMARKS.md](BENCHMARKS.md).

## Limits

- No P-521 or RSA-PSS-only (`id-RSASSA-PSS`) certificate keys in CertificateVerify yet; such servers fail with `unsupported_certificate`. A P-384 key must sign with `ecdsa_secp384r1_sha384` and a P-256 key with `ecdsa_secp256r1_sha256` (RFC 8446 §4.2.3); any other pairing is `illegal_parameter`.
- RSA keys below `min_rsa_bits` (default 2048, never below 1024) are refused; the RFC 8448 tests opt into 1024 for the trace key.
- No session tickets, 0-RTT, post-handshake client authentication or TLS 1.2 fallback. External PSK requires `psk_dhe_ke` with a fresh key share (bare `psk_ke` is never negotiated).
- The server signs with Ed25519, ECDSA P-256/P-384 or ML-DSA-87 keys held in the configuration; there are no RSA server keys and no host-owned server signer yet. It issues no session tickets and does not accept 0-RTT (offered early data is skipped), while accepting configured external PSKs under `psk_dhe_ke` (`ServerConfig.psks`, falling back 1-RTT to full certificate/RPK authentication for unknown identities). The P-384 + ML-KEM-1024 group is client-only.
- `webpki_roots` roots are checked like any configured anchor: no revocation (CRL/OCSP), no CT and no per-root distrust dates beyond the ones applied when the set was generated.
