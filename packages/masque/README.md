# MASQUE HTTP Datagrams and CONNECT-IP

Pure Pion wire codecs for QUIC varints, HTTP Datagrams and CONNECT-IP capsules. Encoders use minimum-width QUIC varints. Decoders accept all valid widths.

- `encode_ip_datagram` and `decode_ip_datagram` handle the CONNECT-IP context and payload. Context zero checks the IP version and minimum header length. Other contexts carry opaque bytes. The HTTP/3 helpers also wrap or unwrap the quarter stream ID.
- `encode_capsule` and `CapsuleDecoder.feed` handle DATAGRAM, ADDRESS_ASSIGN, ADDRESS_REQUEST and ROUTE_ADVERTISEMENT. The decoder skips unknown capsules and DATAGRAM payloads above the configured limit without allocating their payloads. Control capsules above the limit return an error. Call `finish` to check for incomplete headers or payloads at end of stream.
- Addresses use network-order octets and carry a prefix length in bits. The codec rejects nonzero host bits, zero or duplicate request IDs within a request capsule, and unordered or overlapping route ranges as specified by CONNECT-IP. Request ID reuse across capsules is a session-level concern.
- `expand_ip_path` expands the default CONNECT-IP path, taking unescaped target and protocol values. A standalone wildcard stays as `*`. IPv6 colons, the CIDR slash and other reserved characters are percent-encoded.

The byte-level codecs and the capsule stream state machine use `#verify`. The URI helper uses `netaddr` to validate IP literals before expanding the path.

[RFC 9000 §16](https://www.rfc-editor.org/rfc/rfc9000.html#section-16) · [RFC 9297](https://www.rfc-editor.org/rfc/rfc9297) · [RFC 9484](https://www.rfc-editor.org/rfc/rfc9484) · [Go comparison](../../BENCHMARKS.md#masque-wire-roundtrips)
