# `seep_quic` — Sans-IO peer-to-peer QUIC endpoint with a relay

A pure Pion, I/O-free endpoint that connects two peers by public key and keeps the connection up while either of them changes networks: Multipath QUIC over a relay and over direct UDP addresses, NAT traversal, address probes, and both ends of a small relay protocol. No `World`, no sockets, no clocks: the owner moves datagrams and passes the time in microseconds. Works identically on Native and Wasm32. It is built on `quic` and `tls13`.

## What is in it

- **Identity.** A peer is its 32-byte Ed25519 public key (`EndpointId`). Both ends present it as an RFC 7250 raw public key and prove it in the TLS handshake; X.509 is not accepted. The only key exchange is X25519MLKEM768 (`0x11EC`). `remote_id` returns the key the peer proved, `export_keying_material` a secret bound to the connection (RFC 9266 style).
- **Paths.** The relay and every direct address are paths of one QUIC connection. The best validated path carries the data, the others are backups. A direct path that goes silent for 3 s is given up and its data sent again elsewhere.
- **Network changes.** The side that changes networks (`on_network_change`) puts its old direct paths behind the relay at once and closes them there, so the peer stops using them without waiting for silence, and both look for a new direct path. Paths opened on a guess can use up only half of the path IDs, so repeated changes never leave a connection without one.
- **Transfers.** BBRv3 controls congestion (`bbr3: None` selects CUBIC), up to 2 MiB of unacknowledged stream bytes are buffered, and every path searches for packets of up to 1452 bytes (`mtu_discovery_limit: 0` keeps 1200), going back to 1200 when larger ones stop arriving. These are the defaults since 0.1.3; both ends choose for what they send.
- **NAT traversal.** Peers tell each other their addresses over the connection and punch at the same time, in rounds that follow quickly at first and then every 5 s. The accepting side is followed when its NAT assigns it another port, once it has answered a small challenge there.
- **Address probes.** `probe_reply` is a stateless responder: 35 bytes in, at most 35 out. An endpoint asks at its start, after a network change, when the last direct path is gone, and every 10 s at most while there is only the relay.
- **Double dial.** When both dial each other at once, both keep the connection dialed by the lesser key; the other one ends with `Superseded`.
- **Restart.** `close_all` ends every connection; send what it queues before closing the sockets, and the peers know at once. A peer that crashed instead is let in at its second dial at the latest, if its old connection receives no new authenticated packet in between; forged and replayed ones do not count.
- **Relay.** `RelayServer` and `RelayClient` exchange binary messages over any ordered message channel (a WebSocket, say). The client signs `BLAKE3.derive_key("seep/4 relay challenge", challenge)`, never the challenge itself. 512 datagrams are queued for a client, for 200 ms at most; more are dropped, for that client only. A Ping every 15 s must be answered in 5 s, and `PeerGone` tells who heard from a client that it left.

The wire formats are in the headers of `src/relay.pion` and `src/probe.pion`.
Deterministic relay wire-format conformance vectors (challenge authentication,
forwarding frames, Ping/Pong/PeerGone, and rejection cases; hosts typically mount
this binary frame protocol at WebSocket path `/v1/pkt`) live in
`relay_vectors.json` and are verified byte-for-byte by `relay_vectors_test.pion`
for cross-language implementations.

When a `/v1/pkt` relay closes an old session with `RelayError::Replaced`, the
WebSocket host sends a Close frame with code `4009` (`relay_close_replaced`) and
reason `"replaced"`. On receiving code `4009`, the client host should call
`RelayClient::close_with_reason(RelayError::Replaced)` and avoid immediately
reconnecting automatically, so two clients with the same key do not keep
replacing each other.

## Quick start

```pion
import "seep_quic"

let config = seep_quic::EndpointConfig::{ ..seep_quic::EndpointConfig::new(secret, ["app/1"]), relay_url: Some(relay_url), probe_servers: servers }
let ep = match seep_quic::Endpoint::new(config, csprng) {
  Ok(e) => e
  Err(_) => return 1
}
ep.set_local_addrs(now_us, bound_addresses)
let _ = ep.connect(now_us, seep_quic::EndpointAddr::new(peer).with_relay(peer_relay_url), "app/1")

// After every call: send and handle what is there.
while ep.poll_output() is Some(o) {
  match o {
    seep_quic::Output::Udp(dst, ecn, data) => send_udp(dst, ecn, data)
    seep_quic::Output::Relay(url, dst, data) => { let _ = relay_client(url).send(now_us, dst, data) }
    seep_quic::Output::Event(e) => on_event(e)
  }
}
// ep.handle_udp(now_us, src, ecn, datagram)       a datagram of the UDP socket
// ep.handle_relay(now_us, url, src, datagram)     RelayClientEvent::Received
// ep.on_network_change(now_us)                    after binding a new socket
// ep.handle_timeout(now_us)                       at next_timeout_us()
```

A relay: `accept` a channel, write what `poll_transmit` returns while the channel takes it, pass messages to `handle_message` and disconnects to `close`, and run `handle_timeout` at `next_timeout_us`. `RelayServerEvent::Admitted` names the key a client proved; closing the connection is how an owner refuses it.

## Host Requirements and Memory-Constrained Profiles

- **UDP Socket Buffers (for default BBRv3).** The default endpoint enables BBRv3 and sets `mtu_discovery_limit = 1452`. On paths with a high bandwidth-delay product, set the unicast socket's `SO_RCVBUF` to 1-4 MiB and `SO_SNDBUF` to 0.5-2 MiB. Start at 4 MiB receive and 2 MiB send, then step down through 2/1 MiB to 1/0.5 MiB if needed. Linux silently caps `setsockopt` requests at `net.core.rmem_max` and `net.core.wmem_max` (commonly 212,992 B each). Check the effective sizes, accounting for Linux doubling the reported values. On hosts with low defaults, raise `net.core.rmem_max` to reduce kernel receive drops, or select CUBIC with `bbr3: None` if tuning is unavailable.
- **Timer Precision, Drain, and Post-Write Flush.** Use event-driven wakeups (for example, kqueue, epoll, or IOCP) or poll at the endpoint's deadline. Drain the UDP socket in batches on each wakeup (for example, up to 512 packets, then wake again if more are queued). Call `flush(now_us)` promptly after stream writes and drain the endpoint's output. Hosts driven by a coarse loop (for example, a 33 ms frame interval) require `quic >= 0.3.32`.
- **Memory-Constrained Environments (e.g., Mobile / Network Extensions).** Since `quic 0.3.31`, the default cap for buffered stream sends is 2 MiB per connection, shared by its streams. Idle connections allocate 0 B for stream payloads. The buffer grows as writes queue and retains sent bytes until they are acknowledged. For multiple concurrent connections in a process with a tight budget (for example, a network extension with a 50 MB hard limit), set `EndpointConfig.send_buffer_limit` explicitly (for example, to `262144` for 256 KiB) and cap the unicast socket buffers to fit the process budget.

## Tests

`pionc test packages/seep_quic`, in debug and `--release`:

- `nat_test.pion`: two or three peers in a simulated internet, with NATs that map and filter (full cone, port restricted, symmetric), the relay of this package, a probe responder, delays and a virtual clock. Blocks of 8 KiB run both ways all the time; every case checks that none is lost and none that was confirmed is sent again. The cases: the dialing or the accepting side changes networks 25 times; both dial at once; a NAT assigns another port, with and without a filter on the other side; a known network change; the direct path dies and comes back; both NATs symmetric; a full relay queue; and at most three times the bytes to an address nobody proved, on either side, for forged packets and for real ones sent on from elsewhere, after which no path ID is missing.
- `relay_test.pion`: admission (raw challenge, wrong label, wrong key, wrong length, replay), forwarding, the queue's length and age, Ping timeouts, `PeerGone`, replaced clients, limits.
- `probe_test.pion`, `identity_test.pion`, `security_test.pion`: the probe codec and when an endpoint asks; raw keys, the key exchange and exporters; caps, garbage and forged input.
- `endpoint_test.pion`, `multipath_test.pion`, `transfer_test.pion`: endpoints end to end, path selection and transfers.

`sh wasm_smoke/four_modes.sh` runs a session (relay, direct path, stream, network change, DATAGRAM, exporter, close) and checks that native/wasm32 × debug/release print the same bytes.

## Limits to know

- A NAT that assigns another port while both sides filter, unnoticed by either, stops the data for the 3 s of the path idle timeout; then the relay carries on.
- With symmetric NATs on both sides (or one, and a port filter on the other) the relay carries the connection for good.
- The relay sees who talks to whom, when and how much, but no content. A client does not authenticate the relay beyond what its channel (TLS) does.
- A relay admits every key that proves itself; its owner decides whom it serves.
- Undecryptable Initial packets leave no server state; valid Initial packets decryptable under the public DCID (e.g. PADDING-only) occupy a handshake slot until idle timeout since `seep_quic` does not use Retry.
- An `Endpoint` belongs to one thread.
