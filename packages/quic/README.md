# quic

A pure-Pion, Sans-IO QUIC v1 client for a single UDP path. The package implements
packet protection and TLS 1.3 integration (RFC 9001), client connection and stream
state (RFC 9000), loss recovery (RFC 9002), CUBIC congestion control (RFC 9438,
the default; RFC 9002 NewReno and integer BBRv1 with batch delivery-rate sampling
are also available), and unreliable datagrams
(RFC 9221). Loss-based controllers grow the window only while it limits sending
(RFC 9002 §7.8), BBRv1 paces directly from its bottleneck-bandwidth estimate,
and the sender paces 1-RTT packets with at most ten sent back to back after idle.

## Driving the connection

- Construct `QuicClient` with a TLS configuration, fresh entropy, local transport
  parameters, and independently generated connection IDs. Use `with_bbr` to enable
  the BBRv1 controller with batch delivery-rate sampling (defaulting the stream
  send buffer to 2 MiB; `set_send_buffer_limit` adjusts it for any controller),
  or pass a fresh `dyn CongestionControl` to `with_congestion_control`.
- Call `start(now_ms)` and send each `SendDatagram` over the existing UDP path.
  Pass each received UDP payload to `receive(data, now_ms)`. Answer
  `VerifyChain` via `resume_verify` when the TLS configuration delegates
  certificate verification to the host. Pass the same optional TLS
  `HandshakeOptions` used by `TlsClient`. Answer `SignClientVerify` through
  `resume_client_signature` after the configured host signer responds.
  The transport sends the client authentication flight at the Handshake level.
  A Version Negotiation packet with
  matching connection IDs and no supported version can end the attempt with
  `VersionNegotiationFailed` before the server handshake starts.
- Use one timer. `next_timeout_ms(now_ms)` gives an **absolute** deadline on the
  same monotonic clock, or `None` when no timer is needed. Call `poll` when it
  expires and after queuing application work. Recompute the deadline after each
  call. The core owns packet pacing, delayed ACKs, loss timers, and PTO probes.
- After `HandshakeComplete`, open streams or send on a stream the peer opened.
  Call `export_keying_material(label, context, length)` after that event and
  before closing to derive application keying material from the TLS handshake
  (RFC 8446 §7.5). See the [TLS exporter API](../tls13/README.md#exporting-keying-material)
  for argument limits and context semantics. `write_stream` returns the accepted prefix length and queues FIN only if it
  accepted all supplied bytes. Retry an unaccepted suffix after `Writable`.
  `write_stream_slice(id, data, start, length, fin)` does the same for
  `data[start, start + length)` and copies only the accepted bytes.
  Receiving `StreamData` releases receive credit as the bytes are handed to the
  application, unless `defer_receive_credit` was called before `start`: then the
  stream and connection windows reopen only as `release_stream_credit` returns
  delivered bytes, so a slow reader bounds what the peer may send (release every
  delivered byte, also those discarded after a reset). Set nonzero initial receive windows and stream counts in the
  local transport parameters to accept application data and peer streams.
- `send_datagram` queues one message within the negotiated frame limit and the
  current `max_datagram_size()` packet budget (`None` until the handshake
  completes or when the peer does not enable DATAGRAM). DATAGRAM delivery is
  independent of stream flow control. At most 64 datagrams wait in the send
  queue; `datagram_room()` reports how many more `send_datagram` calls would be
  accepted now (0 when DATAGRAM is unavailable), so a tunnel can apply
  backpressure before taking packets from its source.
  `HandshakeConfirmed` marks the end of Handshake key use. `update_keys` is
  available after a packet from the current 1-RTT transmit phase is acknowledged.
- Process the output of `close` to send an application CONNECTION_CLOSE.
  `abort` disposes of TLS and packet keys immediately.

Applications supply socket I/O, path selection and certificate policy. The
client uses QUIC v1 with Initial, Handshake and 1-RTT keys, 1200-byte Initial
packets, and a configurable 1-RTT send UDP payload budget via
`set_max_send_udp_payload_size` (called before `start`; default `1200`, allowed
`1200..=1500`, clamped to the peer's `max_udp_payload_size`). 0-RTT, active path migration, ECN
processing, and MTU discovery are outside this client API. Packet AEAD uses `crypto_accel` for AES-GCM acceleration on
supported x86-64 and AArch64 CPUs, with a pure Pion fallback on Wasm32 and CPUs
without the required instructions. Header protection and the connection engine
use Pion.

## Verification

The wire and recovery arithmetic marked `#verify` is extracted with
`pionc extract-lean --pkg quic`, and `proofs/QuicProofs` proves properties of the
extracted definitions without extra axioms (`sh proofs/run_proofs.sh`): varint
round trip, minimal width and injectivity; packet-number reconstruction inside the
RFC 9000 Appendix A window and the encode/decode round trip; the RFC 9000 Table 3
frame allowlist for each packet level and its enforcement by
`decode_frames_for_level`; in-bounds header-protection removal and the reserved-bit
checks; and exact flow-control credit with bounded RTT, loss-delay and PTO
arithmetic. The Wasm smoke package builds and exercises client Initial construction
and key disposal.

Two independent QUIC implementations serve as interoperability peers over real
localhost UDP on Linux, with `pionc` on PATH:

- `sh packages/quic/interop/run.sh` runs against quic-go v0.54.1, built with the Go
  1.24.4 toolchain (selected through `GOTOOLCHAIN`). It also compares exporter
  output byte for byte with `ConnectionState().TLS.ExportKeyingMaterial`
  for absent, empty and nonempty contexts at lengths 0, 32 and 64 bytes.
- `sh packages/quic/interop/run_aioquic.sh` (Python 3.10+) runs against aioquic
  1.9.2. Set `PYTHON` to an interpreter that already has `aioquic` installed to
  skip the temporary virtual environment.

Both harnesses drive the same Pion client and check X25519 and X25519MLKEM768 with
ALPN, concurrent byte-exact echoes of 1 MiB per stream, flow control,
unidirectional streams, DATAGRAM, seeded UDP loss in both directions, Retry, a
peer-observed Key Update followed by more data, and graceful close. Pass `-scenario` (quic-go) or `--scenario` (aioquic) with
`classic`, `hybrid`, `loss` or `retry` for a single run (plus `datagram_mtu` on
quic-go). CI runs the quic-go `classic` scenario on every change.

## Benchmarks

`sh packages/quic/bench/run_bench.sh` compares the Pion package with quic-go's
`quicvarint` and with the Go standard library AES-GCM and AES header-protection
primitives that quic-go's packet sealer uses. Results are in
[`BENCHMARKS.md`](../../BENCHMARKS.md#quic-v011).
