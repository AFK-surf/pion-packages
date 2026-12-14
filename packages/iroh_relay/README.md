# `iroh_relay` — Sans-IO iroh relay protocol (iroh-relay 1.3.0)

A pure Pion, I/O-free implementation of the protocol spoken between iroh endpoints and an iroh relay server, wire-compatible with the Rust [`iroh-relay`](https://crates.io/crates/iroh-relay) crate 1.3.0. No `World`, no sockets, no clocks: the caller moves bytes and passes a millisecond clock. Works identically on Native and Wasm32.

## What is in it

- **Frames** (`protos/relay.rs`): the QUIC-varint frame type and every frame of the send/recv protocol, `ClientToRelayMsg` (`ClientToRelayDatagram` 4, `ClientToRelayDatagramBatch` 5, `Ping` 9, `Pong` 10) and `RelayToClientMsg` (`RelayToClientDatagram` 6, `RelayToClientDatagramBatch` 7, `EndpointGone` 8, `Ping`, `Pong`, `Health` 11 (v1 only), `Restarting` 12, `Status` 13 (v2 only)). `Datagrams` carries ECN bits, the GSO segment size and the contents; `take_segments` / `segment` split batches. `MAX_PACKET_SIZE` (64 KiB) is enforced, wrong lengths, unknown types, frames of the other direction, truncated varints, invalid UTF-8 and frames not allowed in the negotiated version are rejected exactly as upstream (`RelayError`).
- **Endpoint ids**: `EndpointId` is the 32-byte Ed25519 key as four words plus a zero-copy view (cheap equality, `Map` keys, one-copy writes). `KeyCache` validates keys like `PublicKey::from_bytes` (curve25519-dalek decompression: the point must exist; small order is not rejected) and caches valid ones.
- **Handshake** (`protos/handshake.rs`): `ServerChallenge` (16 bytes) → `ClientAuth` (endpoint id + Ed25519 signature of `blake3::derive_key("iroh-relay handshake v1 challenge signature", challenge)`, `verify_strict`) → `ServerConfirmsAuth` / `ServerDeniesAuth { reason }`, with the exact `postcard` bodies. `KeyMaterialClientAuth` (the `x-iroh-relay-client-auth-v1` header: base64url of public key, signature over the first 16 bytes of 32 bytes of TLS exported keying material, and the last 16 bytes) saves the round trip; a mismatched export falls back to the challenge, a malformed header fails the connection, as upstream does.
- **HTTP upgrade** (`http.rs`, `client.rs`, `http_server.rs`): `GET /relay` with `Upgrade: websocket`, `Sec-WebSocket-Key`/`Version: 13`, `Sec-WebSocket-Protocol: iroh-relay-v2, iroh-relay-v1`, optional `Authorization: Bearer`, the client auth header and `x-iroh-relay-udp: 1`; the relay picks the newest version, answers `101` with the accept key and optionally offers the UDP way (`x-iroh-relay-udp: <port> <token hex>`). Built on the `http1` and `websocket` packages.
- **UDP relay** (`protos/udp.rs` of the 1.3.0 tree with the UDP way): `irU1` packets `HELLO` (token, flags), `HELLO_ACK` and `DATA` (token + destination + ECN + datagram to the relay, source + ECN + datagram from it), the offer header, the 1,390-byte datagram limit and the 10 s hello interval.
- **`RelayClient`**: handshake, keep-alive ping after 15 s idle with an RTT-based pong timeout (`PingTracker`, 3 × RTT clamped to 0.5–5 s), the home ("preferred") relay mark, a bounded send queue (`QueueFull`), events (`Received`, `PeerGone`, `Health`, `HealthText`, `Restarting`, `PongReceived`, `Closed`), and the UDP way (hellos, per-segment datagrams, incoming datagrams).
- **`RelayServer`**: challenge or key-material authentication, access control (`restrict_to`), routing between endpoints with a bounded queue per client (drops counted when full), datagrams older than `MAX_PACKET_WAIT` (200 ms) dropped, pings to idle clients and closing on a missed pong, `EndpointGone` to every peer a disconnected endpoint sent to, several connections of one endpoint (the older one hears `Status::SameEndpointIdConnected` or the v1 `Health` text and is promoted back with `Healthy`), `Restarting` announcements and the UDP way (address learning by hello or datagram, UDP-only delivery for clients that took it). Datagram frames for connected endpoints are relayed by rewriting the received frame (type and id) instead of decoding and re-encoding it.

### About the frame names of the DERP protocol

iroh-relay 1.3.0 has no `SendPacket`, `RecvPacket`, `KeepAlive`, `NotePreferred` or `PeerGone` frames (those are the DERP names of older iroh versions). Their 1.3.0 counterparts are `ClientToRelayDatagram(Batch)`, `RelayToClientDatagram(Batch)`, the ping tracker, the client-side home relay mark (no frame) and `EndpointGone`.

## Quick start

```pion
import "iroh_relay"

// Client side, after the upgrade answered with `version`.
let client = match iroh_relay::RelayClient::new(secret_seed, version, iroh_relay::ClientConfig::default(), now, seed) {
  Ok(c) => c
  Err(_) => return 1
}
let _ = client.handle_message(now, websocket_binary_message) // ServerChallenge, ...
while true {
  match client.poll_transmit() {
    Some(frame) => send_binary(frame)
    None => break
  }
}
let _ = client.send_datagrams(now, peer, iroh_relay::Datagrams::from_bytes(payload))
match client.poll_event() {
  Some(iroh_relay::ClientEvent::Received(src, d)) => deliver(src, d.contents)
  _ => ()
}
```

## Tests

73 tests (`pionc test packages/iroh_relay`):

- `frames_test.pion`: the upstream snapshot vectors (`test_relay_client_frames_snapshot`, `test_client_relay_frames_snapshot`), `regression_client_to_relay_undersized_datagram_rejected`, `v1health_rejected_in_v2`, `status_rejected_in_v1`, and the proptests (round trip, encoded length, no panic on arbitrary / bit-flipped / truncated input) as deterministic pseudo-random loops.
- `handshake_test.pion`: the `simulate_handshake` matrix (shared keying material, challenge, mismatched material, fallback, authorization positive and negative, keying material with authorization negative) between `RelayClient` and `RelayServer`, with the upstream `TestKeyingMaterial` exporter, plus the round trip and verification tests.
- `udp_http_test.pion`: `offer_round_trip`, `packets_round_trip`, `segments_split`, version identifiers and negotiation, upgrade request/response validation.
- `state_test.pion`: client ↔ server in memory: relay, ping/pong, endpoint gone, duplicate endpoint (v1 and v2), full queue and expired packet drops, bursts, backpressure, server and client ping timeouts, malformed frames, denied authentication, restarts, the UDP way.
- `security_test.pion`: negative LEB128 lengths, oversized handshake frames, upgrade smuggling and header checks (HTTP/1.1, no body, `Connection: upgrade`, valid key), UDP amplification (at most 64 packets per batch), ping and hello floods, handshake timeouts, connection limits, duplicate ids, ECN masking and short buffers handed to public functions.
- `vectors_test.pion`: vectors produced by the Rust crate itself (frame encodings, the decode outcome of 25 malformed and edge frames in both versions and directions, handshake frames, a deterministic Ed25519 `ClientAuth` and the client auth header), all byte-for-byte equal.

`wasm_smoke` runs a full session (upgrade, handshake, datagrams over the WebSocket and the UDP way, ping, endpoint gone) and prints the SHA-256 of every frame; `sh wasm_smoke/four_modes.sh` checks native/wasm32 × debug/release print the same bytes. `thread_smoke` shares decoded messages (immutable `Send` values) with 8 threads and sends them over a `Channel`.

## Benchmark

`python3 bench/bench_compare.py` (Pion `--release` vs Rust `--release`, 1 warmup + 9 alternating rounds, identical stdout SHA-256): 100,000 relayed 1,200-byte datagrams between 4 endpoints through the whole path (client queues the frame, the server parses and routes it, the destination parses the relayed frame), a Ping/Pong round trip every 10 datagrams and a UDP relay packet every 4. The Rust side is the iroh-relay 1.3.0 frame codec, key cache and UDP code (copied in `bench/rust/src/wire.rs` because they are crate-private) with the server's `DashMap` routing structures.

Linux x86_64 (Intel Xeon @ 2.20 GHz, idle VM), `rustc 1.100.0`, `pionc` at `AFK-surf/pion@835e38ca`:

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | vs Rust |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pion | 105.876 | 105.283 | 108.316 | 1058.76 | 2.00 MiB | 0.93x |
| Rust | 98.218 | 97.760 | 99.224 | 982.18 | 4.25 MiB | 1.00x |

Pion is 7% slower: zeroed frame buffers (`Bytes::new`) and the per-frame view and event objects cost more than Rust's `BytesMut`. It uses half the memory.

## Hardening

- Upgrade requests must be `HTTP/1.1` without `Content-Length` / `Transfer-Encoding`, with `Connection: upgrade`, a case-insensitive `Upgrade: websocket` and a canonical 16-byte `Sec-WebSocket-Key`; responses need `HTTP/1.1`, `Upgrade: websocket` and `Connection: upgrade`.
- `RelayServer` caps connections (`max_connections`), closes connections that do not authenticate within `handshake_timeout_ms` (10 s), bounds control frames (pongs) per client to `queue_depth`, turns one relayed batch into at most 64 UDP packets with a 4,096-packet UDP queue, remembers at most 4,096 destinations per sender, and rejects duplicate connection ids and wrongly sized challenges and tokens. A denied connection stays until the owner has sent the denial and calls `disconnect`.
- Handshake frames are capped at `MAX_FRAME_SIZE`; postcard lengths can never be negative; the client auth header is capped at 1 KiB.
- Public functions never read or write out of bounds: short buffers give `-1`, `Err`, `None` or zero-padded values.

## Scope

- No TLS, no WebSocket framing of the byte stream (use the `websocket` package), no rate limiting (`Limits::client_rx`), no metrics endpoint, no QUIC address discovery (`quic.rs`).
- Ping payloads come from a caller-seeded SplitMix64 generator; challenges and UDP tokens are passed in by the caller and must come from a cryptographic RNG.
