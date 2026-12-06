# quic

A pure-Pion, Sans-IO QUIC v1 client for a single UDP path. The package implements
packet protection and TLS 1.3 integration (RFC 9001), client connection and stream
state (RFC 9000), loss recovery and NewReno (RFC 9002), and unreliable datagrams
(RFC 9221).

## Driving the connection

- Construct `QuicClient` with a TLS configuration, fresh entropy, local transport
  parameters, and independently generated connection IDs. For custom congestion
  control, pass a fresh `dyn CongestionControl` to `with_congestion_control`.
- Call `start(now_ms)` and send each `SendDatagram` over the existing UDP path.
  Pass each received UDP payload to `receive(data, now_ms)`. Answer
  `VerifyChain` via `resume_verify` when the TLS configuration delegates
  certificate verification to the host. A Version Negotiation packet with
  matching connection IDs and no supported version can end the attempt with
  `VersionNegotiationFailed` before the server handshake starts.
- Use one timer. `next_timeout_ms(now_ms)` gives an **absolute** deadline on the
  same monotonic clock, or `None` when no timer is needed. Call `poll` when it
  expires and after queuing application work. Recompute the deadline after each
  call. The core owns packet pacing, delayed ACKs, loss timers, and PTO probes.
- After `HandshakeComplete`, open streams or send on a stream the peer opened.
  `write_stream` returns the accepted prefix length and queues FIN only if it
  accepted all supplied bytes. Retry an unaccepted suffix after `Writable`.
  Receiving `StreamData` releases receive credit as the bytes are handed to the
  application. Set nonzero initial receive windows and stream counts in the
  local transport parameters to accept application data and peer streams.
- `send_datagram` queues one message within the negotiated frame limit and the
  packet budget. DATAGRAM delivery is independent of stream flow control.
  `HandshakeConfirmed` marks the end of Handshake key use. `update_keys` is
  available after a packet from the current 1-RTT transmit phase is acknowledged.
- Process the output of `close` to send an application CONNECTION_CLOSE.
  `abort` disposes of TLS and packet keys immediately.

Applications supply socket I/O, path selection and certificate policy. The
client uses QUIC v1 with Initial, Handshake and 1-RTT keys and a 1200-byte send
budget. 0-RTT, active path migration, ECN processing, and MTU discovery are outside
this client API. Packet protection and the connection engine use Pion. The
existing TLS dependency selects the pure-Pion crypto path on Wasm32.

## Verification

The wire and recovery arithmetic marked `#verify` can be extracted with
`pionc extract-lean --pkg quic`. The Wasm smoke package builds and exercises
client Initial construction and key disposal.

On Linux with Go 1.24+ and `pionc` on PATH, run
`sh packages/quic/interop/run.sh`. The harness uses real localhost UDP and
quic-go v0.54.1. It checks X25519 and X25519MLKEM768 with ALPN, concurrent
byte-exact echoes, flow control, unidirectional streams, DATAGRAM, seeded UDP
loss in both directions, Retry, a peer-observed Key Update followed by more
data, and graceful close. Use `-scenario classic|hybrid|loss|retry` for a
single run.
