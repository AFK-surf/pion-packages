# quic

A pure-Pion, Sans-IO QUIC v1 implementation for clients and servers. The package implements
packet protection and TLS 1.3 integration (RFC 9001), connection and stream state (RFC 9000),
loss recovery (RFC 9002), CUBIC congestion control (RFC 9438, the default; RFC 9002 NewReno and
integer BBRv1 and opt-in BBRv3 are also available), unreliable datagrams
(RFC 9221), path validation, connection migration and NAT rebinding (RFC 9000 §8–§9), ECN
(RFC 9000 §13.4) and packetization-layer path MTU discovery (RFC 8899, RFC 9000 §14.3).
Loss-based controllers grow the window only while it limits sending (RFC 9002 §7.8), BBRv1
paces directly from its bottleneck-bandwidth estimate, and the sender paces 1-RTT packets with a
token bucket (RFC 9002 §7.7) that charges each packet's bytes: ten packets back to back after
idle, then a byte budget of one 1 ms quantum of the pacing rate, between 10 and 256 full-MTU
packets' worth, capped at 10 ms of the rate but always room for one full packet, so smaller packets
burst more (about 511 of 600 B with no rate) and very slow paths fewer than ten full ones; it waits
only when the bucket is empty (no pacing on paths whose RTT is below the 1 µs clock).

Multipath QUIC (draft-ietf-quic-multipath-17), QUIC address discovery and the NAT traversal
extension of iroh 1.x are available since 0.3.2 and off by default (see below).

`QuicConnection` is the connection engine; `QuicClient` and `QuicServer` wrap it for each role
with the same methods (`connection()` returns the engine). `QuicEndpoint` routes a server's
datagrams to its connections.

## Driving the connection

- Construct `QuicClient` with a TLS configuration, fresh entropy, local transport
  parameters, and independently generated connection IDs. Use `with_bbr` to enable
  the BBRv1 controller with batch delivery-rate sampling (defaulting the stream
  send buffer to 2 MiB; `set_send_buffer_limit` adjusts it for any controller),
  or pass a fresh `dyn CongestionControl` to `with_congestion_control`.
- Since 0.3.21, `QuicClient::with_bbr3`, `QuicServer::with_bbr3` and
  `QuicEndpoint::with_bbr3` opt in to BBRv3. Use `Bbr3Config::default()` for a
  2% loss threshold or `Bbr3Config::new(loss_threshold_bps, gate_lower_bounds_on_loss_thresh)`
  to choose a threshold from 0 to 10,000 basis points and whether it also gates
  the short-term bandwidth and in-flight bounds. Read the settings with
  `loss_threshold_bps()` and `gate_lower_bounds_on_loss_thresh()`. The endpoint
  constructor takes precedence over `EndpointConfig.use_bbr` and applies the
  other endpoint settings to each accepted connection.
- Since 0.3.24, `set_max_transmit_datagrams(n)` (`EndpointConfig.max_transmit_datagrams` for accepted
  connections) makes at most `n` 1-RTT packets for each path in one call. While more may leave,
  `next_timeout_us` is now: send what one call made, then `poll_us` again. The default 0 sets no limit.
- Call `start(now_ms)` and send each `SendDatagram` over the existing UDP path.
  Pass each received UDP payload to `receive(data, now_ms)`. Answer
  `VerifyChain` via `resume_verify` when the TLS configuration delegates
  certificate verification to the host. Pass the same optional TLS
  `HandshakeOptions` used by `TlsClient`. Answer `SignClientVerify` through
  `resume_client_signature` after the configured host signer responds.
  The transport sends the client authentication flight at the Handshake level.
  While that signature is pending, `resume_verify` sends nothing: the ACKs leave with
  the client's flight, or at the next `poll`, which is due at once.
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
  application, unless `defer_receive_credit` was called before the first datagram
  arrived (accepted connections: `EndpointConfig.defer_receive_credit`): then the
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
`1200..=1500`, clamped to the peer's `max_udp_payload_size`). 0-RTT is not supported. Packet AEAD and AES header protection use `crypto_accel` (AES-NI/VAES, ARMv8 AES) with
key schedules expanded once per key, and packets are assembled and protected in one buffer;
Wasm32 and CPUs without the instructions use the pure Pion fallback. Key derivation uses the
accelerated HMAC-SHA-256.

## Servers and the endpoint

`QuicEndpoint::new(EndpointConfig::new(tls, transport, secret), entropy)` serves one UDP
socket. Pass every datagram with the path it arrived on (`PathAddr::new(local, remote)`, any
host encoding of the socket addresses) to `receive(datagram, path, ecn, now_ms)` and send each
`EndpointEvent::Transmit` to its path. The endpoint:

- routes datagrams by destination connection ID (SipHash-2-4 keyed by `secret`, each hit
  checked against the connection's full ID; short-header datagrams without the QUIC fixed bit
  are ignored) and accepts a client Initial (≥ 1200 bytes,
  DCID ≥ 8 bytes) as a new `QuicServer`, reported as `Accepted(handle)`; per-connection events
  arrive as `Connection(handle, event)` and `Drained(handle)` ends a handle;
- sends Retry when `require_retry` is set and the Initial carries no valid token. Retry and
  NEW_TOKEN tokens are AES-128-GCM sealed under a key derived from `secret`, bound to the
  client's remote address and an issue time (`retry_token_lifetime_ms`,
  `new_token_lifetime_ms`; NEW_TOKEN tokens bind the IP address only when `remote` is a 6- or
  18-byte IP address + port). Each token is good for one connection: a replayed Retry token is
  dropped, a replayed NEW_TOKEN proves nothing; a forged, expired or foreign Retry token gets
  CONNECTION_CLOSE INVALID_TOKEN (RFC 9000 §8.1.2–§8.1.4). A valid token skips the
  anti-amplification limit;
- answers unknown versions with Version Negotiation and unroutable short-header packets with
  a Stateless Reset derived from `secret` and the connection ID, always smaller than the packet
  that triggered it (RFC 9000 §10.3);
- issues spare connection IDs (up to the client's `active_connection_id_limit`, at most 4) and a
  NEW_TOKEN after the handshake, and replaces each ID the client retires, within a lifetime
  budget of 4 × the limit; retired IDs are dropped from the connection's tables, and a peer that
  forces more unacknowledged RETIRE_CONNECTION_ID frames than that is closed with
  CONNECTION_ID_LIMIT_ERROR.

Use `connection(handle)` for stream and datagram calls, then `poll_connection(handle,
now_ms)`; drive timers with `poll` and `next_timeout_ms`. When `tls13::ServerConfig.client_auth` uses the `System` anchor, a
connection reports the client chain as `VerifyChain`: answer it with
`QuicEndpoint::resume_verify_us(handle, verdict, now_us)` (since 0.3.1), not the connection's own
`resume_verify_us`, so that the completed handshake goes through the endpoint, which then issues
the spare connection IDs and the NEW_TOKEN. `QuicServer::new` builds a server
connection directly from a `ServerHandshake` for hosts with their own routing.
`connection_of(datagram)` tells which connection a received datagram is routed to, without
processing or authenticating it (since 0.3.22).

Before the client's address is validated (a Handshake packet, a token, or PATH_RESPONSE) a
server sends at most three times the bytes it received on that path (RFC 9000 §8.1). It
confirms the handshake on completion, sends HANDSHAKE_DONE, opens streams with IDs 1, 3, 5…,
and supports mutual TLS through `tls13::ServerConfig.client_auth`.

## Paths, migration and NAT rebinding

Hosts that name paths call `receive_with_meta(datagram, path, ecn, now_ms)` and send
`QuicEvent::Transmit` payloads to `Transmit.path` with `Transmit.ecn`; plain `receive` and
`SendDatagram` keep working for single-path clients.

- A server that receives a non-probing packet with the highest packet number from a new
  address migrates to it, restarts congestion control and RTT estimation (RFC 9000 §9.4),
  validates the address with PATH_CHALLENGE, and limits sending there to 3× until it does
  (`PathMigrated`, `PathValidated`). A changed destination CID switches to a fresh peer CID
  too; a NAT rebinding keeps both. When validation times out it returns to the last validated
  path (`PathFailed`) and restarts congestion control, so a spoofed source address cannot
  capture the connection.
- When only the peer's port changed (a NAT rebinding: same local address, same destination CID
  and a remote of the same IP address) the server keeps its congestion window and RTT estimate,
  as RFC 9000 §9.4 allows, and still validates the new port with PATH_CHALLENGE under the 3×
  limit. A remote of 6 or 18 bytes is read as an IPv4 or IPv6 address followed by a 2-byte port
  (the same convention that binds NEW_TOKEN tokens to the address); remotes of any other length,
  a new IP address, a new local address, a changed destination CID (on any path) and every client
  migration restart congestion control and RTT estimation.
- A client probes a path with `probe_path(path, now_ms)` and moves with
  `migrate_path(path, now_ms)`; both use an unused peer connection ID and retire the old one
  (`WouldBlock` without a spare ID, `InvalidState` when the server sent
  `disable_active_migration`). PATH_RESPONSE data is checked in constant time; challenges are
  derived from the TLS exporter.

## Multipath QUIC, address discovery and NAT traversal

Since 0.3.2 a connection can negotiate three extensions through `TransportExtensions` (the last
argument of `QuicClient::new` / `QuicServer::new`, or `EndpointConfig.extensions`). The default
enables none of them and puts no extra byte on the wire: single-path connections, `http3` and
`masque` behave exactly as before. `TransportExtensions::peer_to_peer(max_path_id)` enables all
three as iroh 1.x does. Codepoints are those of noq-proto 1.7, the QUIC core of iroh 1.0.3:

- **Multipath QUIC** (draft-ietf-quic-multipath-17): `initial_max_path_id` (0x3e); PATH_ACK /
  PATH_ACK_ECN (0x3e/0x3f), PATH_ABANDON (0x3e75), PATH_STATUS_BACKUP / _AVAILABLE
  (0x3e76/0x3e77), PATH_NEW_CONNECTION_ID / PATH_RETIRE_CONNECTION_ID (0x3e78/0x3e79), MAX_PATH_ID
  (0x3e7a), PATHS_BLOCKED (0x3e7b) and PATH_CIDS_BLOCKED (0x3e7c). Every path has its own packet
  number space, ACK history, loss recovery, RTT, congestion controller, pacing, ECN and PMTUD
  state and path validation; the 1-RTT nonce XORs the path ID into the first four IV bytes
  (`multipath_nonce`). `open_path_us(path, status, now_us)` opens and validates a path
  (`PathEvent::Opened`); a path the peer opens is created by its first packet and validated with
  PATH_CHALLENGE (3× anti-amplification on the server). `set_path_status`, `close_path`,
  `paths()`, `primary_path()`: data goes on the best validated path (our status first, the peer's
  breaks ties) and moves to another as soon as it fails (two unanswered PTOs and 200 ms of
  silence); frames in flight on an abandoned path are retransmitted on the others, so streams and
  DATAGRAMs continue. Connection IDs per path are requested with `PathEvent::IdsNeeded` and
  issued with `add_path_connection_id` (`QuicEndpoint` does both itself). Abandoning a path
  raises MAX_PATH_ID by one; path IDs are never reused; peer CIDs per path are bounded by
  `active_connection_id_limit`, the CID tables and the abandoned-path list are bounded.
- **Path timers** (local, not on the wire): `path_keep_alive_us` sends a PING on a path that sent
  nothing for that long; `path_idle_timeout_us` abandons a silent path while another path works
  (five times longer for a path both sides mark backup, which a peer may acknowledge on another
  path; the freshest path is never dropped). The connection idle timeout stays
  `TransportParams.max_idle_timeout`.
- **QUIC address discovery** (draft-ietf-quic-address-discovery, parameter 0x9f81a176, roles
  send-only / receive-only / both): OBSERVED_ADDRESS (0x9f81a6 / 0x9f81a7) is sent on a path when
  the handshake completes and whenever the path is validated, only towards a peer that asked
  for it; reports arrive as `PathEvent::ObservedAddress(path_id, remote)` once per new address
  (IPv4-mapped IPv6 addresses canonicalised), and `observed_address()` keeps the latest.
- **NAT traversal** (noq/iroh, parameter 0x3d7f91120401 = number of peer addresses accepted):
  a server advertises its addresses with `add_nat_address` (ADD_ADDRESS 0x3d7f90/91,
  REMOVE_ADDRESS 0x3d7f94); the client receives them as `PathEvent::NatAddressAdded` and starts
  a round with `initiate_nat_traversal_us(local, now_us)`: REACH_OUT (0x3d7f92/93) with its own
  addresses and off-path PATH_CHALLENGE probes on path 0 (nine attempts with capped exponential
  backoff); the server probes the client's addresses; an answered probe opens a path. Probing
  packets from addresses being probed are accepted on both sides.

The verified RFC 9000 frame and transport-parameter codecs are unchanged (the `extract-lean`
output is byte for byte that of 0.3.1): extension parameters are appended after the RFC 9000
block (`encode_transport_extensions` / `decode_transport_extensions`, duplicates and illegal
values refused as noq does) and extension frames are decoded before `decode_frame`
(`decode_extension_frame`), only when the extension was negotiated, in 1-RTT packets.

## ECN and path MTU discovery

`enable_ecn()` marks 1-RTT packets ECT(0) and validates the path (RFC 9000 §13.4.2): ACK_ECN
counts that cover the marked packets make it `Capable`; missing, decreasing or remarked counts
make it `Failed`, after which packets go unmarked. Growth of the CE count is a congestion event
without loss. Received codepoints are counted and reported in ACK frames.

`enable_mtu_discovery(max)` starts 1-RTT packets at 1200 bytes and probes 1280, 1360, 1400,
1452, 1472 and 1500 (and a peer limit in between) up to `min(max, peer max_udp_payload_size)`
with PING + PADDING packets kept out of congestion control. Three lost probes end the search at
that size, which is retried after 600 s; persistent congestion or three PTOs above 1200 bytes
fall back to 1200 (RFC 8899 §4.3). `path_mtu()`, `max_datagram_size()` and stream chunks follow
the current value; queued STREAM data is re-split when the MTU shrinks.

## Batching

Use `QuicConnection::receive_owned_with_meta_us`, `QuicClient::receive_owned_with_meta_us`
or `QuicEndpoint::receive_owned_us` when the caller can give up the entire UDP buffer.
These methods return immediate output like their borrowed counterparts. The receiver
may decrypt the datagram in place. Do not read, reuse or modify the buffer through
any alias after the call, even on failure. Keep using `receive_with_meta_us` or
`QuicEndpoint::receive_us` if the caller needs to retain the original wire bytes.

`ingest_us` (connection) and `QuicEndpoint::ingest_us` process a datagram without sending;
call `poll_us` after a batch (recvmmsg, GRO) so one ACK covers it, as other stacks do. An
ingested datagram may be decrypted in place. `stats()` returns packet, byte and loss counters,
the congestion window, smoothed RTT and the current path MTU.

## Verification

The wire and recovery arithmetic marked `#verify` is extracted with
`pionc extract-lean --pkg quic`, and `proofs/QuicProofs` proves properties of the
extracted definitions without extra axioms (`sh proofs/run_proofs.sh`): varint
round trip, minimal width and injectivity; packet-number reconstruction inside the
RFC 9000 Appendix A window and the encode/decode round trip; the RFC 9000 Table 3
frame allowlist for each packet level and its enforcement by
`decode_frames_for_level`; in-bounds header-protection removal and the reserved-bit
checks; and exact flow-control credit with bounded RTT, loss-delay and PTO
arithmetic. The per-packet fast paths (`fastpath.pion`) mirror those verified codecs and
are differential-tested against them. The Wasm smoke runs a deterministic in-memory client and
server (handshake, 64 KiB stream, DATAGRAM, close) and prints a SHA-256 of every datagram on the
wire, identical for native and Wasm32 in debug and release builds.

The package tests run client and server against each other in memory: X25519,
X25519MLKEM768, HelloRetryRequest, mutual TLS, concurrent bidirectional and unidirectional
4 MiB streams both ways, DATAGRAM, flow-control backpressure, key updates from both sides,
graceful close and draining, Stateless Reset, Retry with forged, expired and foreign tokens,
the Retry integrity tag, the 3× anti-amplification limit, NAT rebinding, active migration with
CID rotation, probing, forged PATH_RESPONSE, a spoofed source address, `disable_active_migration`,
ECN capable / bleached / CE paths, and PMTU discovery with a black hole.
`noq_proto_port_test.pion` (31 tests) ports the multipath, address-discovery and NAT-traversal
tests of noq-proto 1.7 (`src/frame.rs`, `src/transport_parameters.rs`, `src/tests/multipath.rs`,
each test named after its upstream counterpart): frame and parameter coding and their malformed
forms, the per-path nonce, negotiation and the single-path fallback, CID issuance per path,
opening, acknowledging, statuses and scheduling of paths, closing, the last path, validation
failure, a black-holed path failing over mid-transfer in both directions, remote abandon,
MAX_PATH_ID after an abandon, per-path observed addresses and their deduplication and roles,
NAT traversal rounds that open a path or not, keep-alives and the path idle timeout,
anti-amplification on a new path, bounds of `open_path`, DATAGRAM and streams across a path
switch, and a key update with two paths. `multipath_hardening_test.pion` (19 tests) adds
adversarial regressions: forged packets on new paths (no path, no reply, no 60× amplification),
3× anti-amplification on paths the peer opens, forged packets that must not keep a dead path
alive, PTO probes on a backup path, per-path CID retirement, key update across paths,
path-bound address reports, NAT round limits, path status order and 64+ path IDs.
`migration_test.pion` checks which rebindings keep congestion and RTT state (IPv4 and IPv6 port
changes) and which restart it (a new IP, a new CID on path 0 or on a multipath path, a new local
address, opaque remotes of other lengths), consecutive rebindings that fall back, a spoofed port
on the client's IP, and a DATAGRAM echo on a 200 µs virtual-clock loopback that rebinds halfway
without stalling. `transfer_limits_test.pion` checks the transfer limits. 250 tests in all.

Interoperability peers over real localhost UDP on Linux, with `pionc` on PATH:

- `sh packages/quic/interop/noq/run.sh` (needs `cargo`) runs both directions against Rust
  noq 1.7: the Pion client against a noq echo server (1 MiB stream echo, eight DATAGRAM echoes,
  noq's own key update and a Pion-initiated one followed by a 256 KiB echo, exporter output
  compared byte for byte, close 42), and a noq client against the Pion endpoint (the same plus
  a NAT rebinding of the client's socket, `MIGRATED` + `VALIDATED` on the server, then another
  256 KiB echo), also with mandatory Retry. `--scenario pion-client|pion-server|retry` runs one.
- `sh packages/quic/interop/run.sh` runs against quic-go v0.54.1, built with the Go
  1.24.4 toolchain (selected through `GOTOOLCHAIN`), and compares exporter output
  for absent, empty and nonempty contexts at lengths 0, 32 and 64 bytes.
- `sh packages/quic/interop/run_aioquic.sh` (Python 3.10+) runs against aioquic
  1.9.2, in a temporary virtual environment unless `PYTHON` already has it.

The quic-go and aioquic harnesses drive the same Pion client and check X25519 and X25519MLKEM768 with
ALPN, concurrent byte-exact echoes of 1 MiB per stream, flow control,
unidirectional streams, DATAGRAM, seeded UDP loss in both directions, Retry, a
peer-observed Key Update followed by more data, and graceful close. Pass `-scenario` (quic-go) or `--scenario` (aioquic) with
`classic`, `hybrid`, `loss` or `retry` for a single run (plus `datagram_mtu` on
quic-go). CI runs the quic-go `classic` scenario on every change.

## Benchmarks

Run `sh packages/quic/bench/run_bench.sh` for the comparisons documented in
[the package benchmark report](BENCHMARKS.md).

## Changes in 0.3.14

`OutputBatch.path_dirty` tells the consumer when to recheck the primary
path for the flat event array. It stays true while selection depends on
time after repeated PTOs. Process server `endpoint` events independently.
`clear()` resets the flag. Use `OutputBatch::new()` to initialize a batch.

See the [transport measurements](BENCHMARKS.md#quic-v0314).

## Changes in 0.3.13

Packet protection borrows immutable engine fields. Wiping a key clears the
engines and scratch buffers in place and disables subsequent use.

For a `QuicClient` or `QuicEndpoint`, create one `OutputBatch::new()` and pass
it as the final argument to `ingest_into` or `poll_into`. The other arguments
match `ingest_us` and `poll_us`. Ingest takes exclusive ownership of the datagram.
After **each** call, send `packets[i]` on `paths[i]` with ECN bits `ecns[i]`,
then process `events` in order. For server ingest these are data or writable
events for one connection named by `handle`. Finally process `endpoint`
(server only), including acceptance, control and draining. Later transmits
stay in the event stream. Call `clear()` before reuse. Use a separate batch for
nested calls. The existing array-returning methods still own their results.
See the [measurements](BENCHMARKS.md#quic-v0313).

## Transport behavior

When a `Writable` event returns stream credit, resume writing until the stream
blocks or the application runs out of data. A STREAM reset cancels outstanding
chunks on inactive paths. Sent DATAGRAM records keep recovery metadata without
retaining payloads for retransmission.

Peers can update 1-RTT keys. Failed authentication leaves the active generation
in place. Reordered packets can use previous keys. Rotation and teardown erase
the replaced secrets.

For server NAT rebinding that changes only the remote port, QUIC preserves RTT
and congestion state for the same local address, remote IP and destination CID.
It validates the new port with PATH_CHALLENGE under the 3× amplification limit.
Failed validation returns to the last validated path and restarts congestion
control. A new destination CID restarts congestion control on that path.

See the [package benchmark report](BENCHMARKS.md), the
[notes on 0.3.15 and earlier](https://github.com/AFK-surf/pion-packages/blob/fda4fa7441b0b7949fc4cb8fd784f6617b744865/packages/quic/README.md#migrating-to-032) and the
[prior transport notes](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/quic/README.md#changes-in-0312)
for historical results and profiling details.

## Transfer limits (0.3.16)

One round trip carries at most the smaller of the congestion window, the send
buffer and the peer's receive windows. Defaults are unchanged; `EndpointConfig`
sets accepted connections, the methods a dialed one before `start`.

| `EndpointConfig` | Method | Default |
| --- | --- | --- |
| `initial_cwnd` | `set_initial_cwnd(bytes)` | `0`: RFC 9002, about ten packets |
| `send_buffer_limit` | `set_send_buffer_limit(bytes)` | `0`: 256 KiB, BBR 2 MiB |
| `defer_receive_credit` | `defer_receive_credit()` | off |

The starting window (at least two datagrams; also
`Cubic::with_initial_window` and `Bbr::with_initial_window`) applies to every
migrated or additional path. It is sent before any feedback, so raise it only
where the network can carry it. Fixed: accepted
connections honour deferred credit, and with MTU discovery each additional path
searches from 1200 bytes.
