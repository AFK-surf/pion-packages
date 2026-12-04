# VLESS v0 wire codec

Pure Pion codecs for Xray-compatible VLESS v0 request and response headers and UDP framing. The wire APIs accept and return bytes. Use `parse_uuid` for text, `parse_uuid_bytes` for ASCII bytes, and `uuid_matches` to compare two 16-octet identifiers.

- `encode_request` and `decode_request` handle TCP and UDP with port before address type and Mux with no destination. The domain field accepts 1–253 octets. Names can contain ASCII letters, digits, dots, hyphens and underscores. It also accepts textual IP literals in the forms recognized by Xray's domain parser and preserves their wire representation. Decoding returns the byte offset of the payload.
- `encode_response` and `decode_response` handle version and the length-prefixed protobuf addons. Flow accepts printable ASCII. Unknown varint, fixed-width and length-delimited protobuf fields are skipped.
- `ResponseDecoder.feed` consumes a header across chunks. The offset in its completed result is relative to the last supplied chunk, so the caller retains the following payload.
- `UdpDecoder.feed` returns each complete UDP frame in order and buffers at most one incomplete frame under the configured payload limit. A limit of zero permits empty payloads only. Call `finish` to check for a partial frame at end of stream.

The byte-level codecs and stream state machines use `#verify`. The string UUID parser converts text to bytes before calling the verified byte parser. XTLS Vision traffic processing and Mux substreams belong to callers.

[Xray-core encoding reference](https://github.com/XTLS/Xray-core/tree/v25.3.6/proxy/vless/encoding) · [Go comparison](../../BENCHMARKS.md#vless-wire-roundtrips)
