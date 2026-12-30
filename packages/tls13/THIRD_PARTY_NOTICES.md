# Provenance and Third-Party Notices

`packages/tls13` is an original pure-Pion implementation licensed under MIT.

## Public Specifications

The TLS 1.3 handshake, record layer, ECH, and modern browser ClientHello
fingerprint engine are implemented from scratch in pure Pion based on public
specifications and standards:

- **RFC 8446**: The Transport Layer Security (TLS) Protocol Version 1.3
- **RFC 8448**: Example Handshake Traces for TLS 1.3
- **RFC 8449**: Record Size Limit Extension for TLS
- **RFC 8701**: Applying Generate Random Extensions And Sustain Extensibility (GREASE) to TLS Extensibility
- **RFC 8879**: TLS Certificate Compression (`compress_certificate` / `CompressedCertificate`)
- **RFC 9001**: Using TLS to Secure QUIC
- **RFC 9849**: TLS Encrypted Client Hello (ECH, including §6.2 GREASE ECH)
- **RFC 10024**: Hybrid key exchange in TLS 1.3 (`X25519MLKEM768`)
- **draft-vvv-tls-alps**: TLS Application-Layer Protocol Settings (ALPS, `0x4469` and `0x44CD`)

## Browser ClientHello Profile Parameters

Modern browser ClientHello wire layouts (`Chrome`, `Firefox`, `Safari`, `Ios`)
reference public browser TLS parameters documented in the BSD-3-Clause
`refraction-networking/utls` project (`a13c59ffe98b`, `u_parrots.go`) and
public RFC specifications. No copyleft or proprietary source code was consulted
or copied.

### Intentional Differences from Upstream Browser Wire Captures

- **Strict TLS 1.3 / SHA-1 fail-closed execution**: TCP browser profiles
  advertise wire-accurate cipher suite lists (including Safari's 3 wire-only
  3DES placeholders `0xC008`, `0xC012`, `0x000A`), `[GREASE?, 0x0304, 0x0303]`
  in `supported_versions`, and legacy wire signature scheme code points
  (`0x0201` RSA-PKCS1-SHA1, `0x0203` ECDSA-SHA1, `0x0603` ECDSA-P521-SHA512),
  but `packages/tls13` contains zero TLS 1.2, 3DES, RC4, CBC, or SHA-1
  protocol implementation and strictly rejects any server selecting a version
  other than `0x0304`, a cipher suite outside `{0x1301, 0x1302, 0x1303}`, or
  an unsupported `CertificateVerify` signature scheme (`signature_scheme_supported`).
  Over QUIC (`quic_client_config`), all TLS 1.2 cipher suites, `0x0303`, and
  TCP-only extensions are stripped per RFC 9001 §4.2.
- **`Chrome` signature algorithms and extensions**: Based on uTLS
  `HelloChrome_155` cipher/version/extension layout while retaining Chrome 133+'s
  8 classical TLS 1.3 signature schemes (producing JA4
  `t13d1516h2_8daaf6152771_d8a2da3f94cd`) and intentionally omitting
  unimplemented `trust_anchors` and ML-DSA signature algorithms.
- **`Firefox` supported groups and `delegated_credentials`**: Only groups that
  `packages/tls13` can complete key exchange / HRR for with standard
  `ClientEntropy` (`X25519MLKEM768`, `X25519`, `secp256r1`) are advertised;
  unimplemented classical groups (`secp521r1`, `ffdhe2048`, `ffdhe3072`) and
  extra-entropy groups (`secp384r1`) are omitted so HRR never selects an
  unimplemented group. RFC 9345 `delegated_credentials` is omitted because
  `HandshakeCore` does not verify delegated credentials in `CertificateEntry`.
  `psk_key_exchange_modes` is omitted when PSK is not configured (matching
  `HelloFirefox_148`).
- **`Ios` modern modeling**: Upstream uTLS `a13c59ffe98b` (`u_common.go:653-657`)
  only includes legacy iOS 14 profiles. `BrowserFingerprint::Ios` models modern
  PQ iOS Safari as `Safari` (26.3 layout with 10 signature schemes) plus
  `session_ticket`, rather than reproducing legacy iOS 14.
- **GREASE ECH `enc` field**: `grease_ech_payload` generates a deterministic
  32-byte pseudorandom placeholder for `enc` rather than a fresh X25519 KEM
  encapsulation output (RFC 9849 §6.2.1).
- **QUIC golden JA4 values**: The QUIC JA4 assertions in
  `packages/tls13/browser_fingerprint_test.pion` serve as deterministic
  self-consistent regression baselines for `quic_client_config` normalization
  rather than third-party browser QUIC captures.

## Workspace Dependencies

All compression and cryptographic dependencies (`brotli`, `flate`, `zstd`,
`crypto`, `crypto_accel`, `mlkem768`, `mlkem1024`, `x509`) are MIT-licensed
packages within this repository.
