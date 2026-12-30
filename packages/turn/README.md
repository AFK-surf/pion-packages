# TURN 0.1.0

Sans-IO client for the UDP relay in [RFC 5766] and [RFC 8656]. The package
reuses `stun` for STUN framing, fingerprints, message integrity, and
long-term key derivation. It builds for Native and Wasm32 in pure Pion.

## Driving a client

1. Construct a `TurnClient` for one server transport. Pass the prepared username
   and password, using the credential preparation required by your server.
2. Call `start` with `TurnRequest::Allocate`, a fresh unpredictable 12-byte
   transaction ID, and the caller's monotonic time in milliseconds. Write the
   bytes returned by `TurnAction::Send` to the selected TURN server.
3. Feed complete frames from that server into `receive`. An authentication
   challenge can produce a new `Send` action using the attempt's supplied
   `retry_tx`. Use a fresh unpredictable ID for each such retry. A successful
   Allocate returns the relay and mapped addresses, lifetime, and an optional
   reservation token.
4. Schedule `tick` from `deadline`. For UDP, retransmissions use the original
   transaction ID and encoded bytes. For TCP/TLS, `tick` reports expiry.
5. Use `CreatePermission` or `ChannelBind` before sending application data.
   Use `encode_send` for a Send indication or `encode_channel_data` for an
   established channel. Incoming Data indications and bound ChannelData are
   surfaced as `TurnEvent::PeerData`. Before accepting a Data indication, the
   caller must check that the peer still has a valid permission.
6. Schedule allocation refresh and permission/channel renewal in the caller.
   `Refresh(0U)` asks the server to delete the allocation.

A client has one in-flight control transaction. The caller owns socket and
TLS/DTLS I/O, server address checks, and dispatch of actions. For TCP/TLS,
use `stream_frame_length` to split a receive buffer into individual frames.
UDP ChannelData accepts optional four-byte alignment padding, and stream
ChannelData requires it. The codec accepts the RFC 5766 legacy channel range
`0x4000..=0x7FFF`. Use `0x4000..=0x4FFF` for RFC 8656 multiplexing.

The client handles 401 and 438 challenges with a bounded retry budget. It
supports legacy MD5-derived credentials with HMAC-SHA1, RFC 8489 password
algorithm negotiation and HMAC-SHA256, and USERHASH. IPv6 addresses and event
payloads are immutable so callers can pass them between threads.

## Verification

```sh
pionc fmt --check packages/turn
pionc check --json packages/turn
pionc test --json packages/turn
work=$(mktemp -d)
pionc build --target wasm32 -o "$work/turn-smoke.wasm" packages/turn/wasm_smoke
```

The [benchmark harness](bench/README.md) compares wire bytes and throughput
against Go Pion TURN.

[RFC 5766]: https://www.rfc-editor.org/rfc/rfc5766.html
[RFC 8656]: https://www.rfc-editor.org/rfc/rfc8656.html
