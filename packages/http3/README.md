# Sans-IO HTTP/3, Static QPACK, Extended CONNECT, and HTTP Datagrams

Pure Sans-IO RFC 9114 HTTP/3 client engine with RFC 9204 static-only QPACK (`0` dynamic table capacity, `0` blocked streams), RFC 9220 Extended CONNECT gate, and RFC 9297 Quarter Stream ID datagram + Capsule TLV framing.

- Zero `QuicClient` or `World` dependency: interacts strictly through `Http3Action` / `Http3Event` and depends only on `quic` (`varint`) and `huffman`.
- Enforces unique initial `SETTINGS` ordering, forbidden HTTP/2 frame/setting rejection, unified request lifecycle phases (`AwaitingFinalResponse` / `ReceivingBody` / `TunnelActive` / `RecvClosed`), bounded frame/field/header accounting (`#verify` `field_section_add_size`), single `ImmArray` 99-entry static QPACK table (`#verify` `static_index_valid` & `qpack_static_lookup`), monotonic client stream watermark (`O(1)` retired stream tracking), and losslessly round-tripped Quarter Stream ID mapping (`#verify` `request_quarter_id` / `stream_id_from_quarter_id`).
- Datagram/Capsule authorization requires a 2xx Extended CONNECT response before FIN (`TunnelActive`), rejects non-2xx CONNECT bodies without feeding `CapsuleDecoder`, and `datagrams_enabled()` requires both local `Http3Config.enable_datagrams` and peer `SETTINGS_H3_DATAGRAM = 1`. Host transports must additionally cross-check QUIC `max_datagram_frame_size > 0` on local and peer transport parameters (RFC 9297 §2.1.1).
- Verified by unit tests, Wasm32 builds, real `quic-go` UDP/TLS-1.3/ALPN `h3` interoperability, head-to-head Go benchmarks, and Lean 4 proofs (`Http3Proofs`).

[RFC 9114](https://www.rfc-editor.org/rfc/rfc9114) · [RFC 9204](https://www.rfc-editor.org/rfc/rfc9204) · [RFC 9220](https://www.rfc-editor.org/rfc/rfc9220) · [RFC 9297](https://www.rfc-editor.org/rfc/rfc9297)
