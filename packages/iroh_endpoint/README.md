# `iroh_endpoint` — Sans-IO iroh-style P2P endpoint

A pure Pion, I/O-free peer-to-peer endpoint in the shape of [iroh](https://github.com/n0-computer/iroh)'s
`Endpoint` and magicsock: an Ed25519 endpoint id, QUIC connections authenticated in both
directions by RFC 7250 raw public keys (iroh 1.x) or self-signed Ed25519 certificates, one UDP socket shared by QUIC, Disco and STUN, any number
of relays, multipath QUIC (iroh 1.x) that keeps relay, direct UDP and custom transport paths in one
connection with NAT traversal and QUIC address discovery inside it, Disco hole punching and QUIC
connection migration with peers without multipath, NAT rebinding and network-change recovery,
address discovery glue (mDNS, a Mainline DHT announcement, port mapping) and a source-routed circuit
mesh router. No `World`, no
sockets, no clocks: the caller moves datagrams and passes a monotonic microsecond clock. Native and
Wasm32 give byte-identical results.

Built on the in-repo `quic` (connections and the accepting `QuicEndpoint`), `tls13` (X25519MLKEM768
first, X25519 as fallback; Ed25519 certificates and client identities), `crypto_accel` (Ed25519,
AES-GCM), `disco` (envelopes and per-peer path selection), `stun`, `iroh_relay` (relay client
events), `netaddr`, `asn1`, `mdns`, `mainline_dht` and `portmapper`.

## About the TLS identity

Two identity modes, chosen per endpoint with `EndpointConfig.identity_mode` for the connections it
dials:

- `IdentityMode::RawPublicKey` (iroh 1.x): `tls13` offers `client_certificate_type` and
  `server_certificate_type` `[RawPublicKey]` (RFC 7250) and both sides send the bare 44-byte
  Ed25519 `SubjectPublicKeyInfo` as the only `CertificateEntry`. The dialer refuses a server that
  does not select a raw public key (no fallback to X.509). This interoperates with an unmodified
  Rust `iroh` 1.0.3 `Endpoint` in both directions (see the interop below).
- `IdentityMode::X509SelfSigned` (the default, as in 0.1.0): a self-signed X.509 v3 Ed25519
  certificate whose key is the endpoint id, as the earlier iroh design (0.2x / 0.3x) and any QUIC
  stack with a matching verifier (Rust `noq` in the interop) use.

Accepting connections takes both: the server offers raw public keys to a client that asks for them
and its certificate to the others, so a client without the RFC 7250 extensions gets byte for byte
the 0.1.0 handshake. Either way the peer's key must be the expected endpoint id (`verify_raw_public_key`
or `verify_certificate`) and CertificateVerify must verify with it (strict Ed25519).
`peer_identity_mode(handle)` reports which one the peer used.

iroh 1.x moved NAT traversal into multipath QUIC and no longer speaks Disco. Since 0.3.0 the
endpoint does the same (see "Multipath"), so an unmodified iroh 1.0.3 peer reached through a relay
gets a direct path and falls back to the relay; Disco keeps working between endpoints of this
package and with peers that do not negotiate multipath.

## Endpoint

```pion
import "iroh_endpoint"

let key = iroh_endpoint::SecretKey::from_seed(seed32)?            // 32 bytes from the OS CSPRNG
let cfg = iroh_endpoint::EndpointConfig::{
  ..iroh_endpoint::EndpointConfig::new(key, ["my-alpn/1"]),
  relay_url: Some("https://relay.example./"),
}
let ep = iroh_endpoint::IrohEndpoint::new(cfg, entropy)?          // entropy: dyn quic::EntropySource
ep.set_local_addrs(now_us, [bound_addr])

let h = ep.connect(now_us, peer_addr, "my-alpn/1")?               // EndpointAddr: id, relay, addrs
ep.handle_udp(now_us, src, ecn_bits, datagram)                    // every datagram on the socket
ep.handle_relay(now_us, relay_url, relay_client_event)            // iroh_relay::ClientEvent
ep.handle_timeout(now_us)                                         // at ep.next_timeout_us()
while true {
  match ep.poll_output() {
    Some(iroh_endpoint::Output::Udp(dst, ecn, data)) => udp_send(dst, ecn, data)
    Some(iroh_endpoint::Output::Relay(url, dst, ecn, data)) => relay_client(url).send_datagrams(...)
    Some(iroh_endpoint::Output::Event(e)) => handle(e)            // Connected, StreamData, Datagram, ...
    None => break
  }
}
let s = ep.open_stream(h, true)?
let _ = ep.write_stream(h, s, data, true)?
ep.flush(now_us)                                                  // after queuing application data
```

- **Identity**: `SecretKey` (seed, public key, strict Ed25519 signatures through `crypto_accel`,
  the X25519 scalar Disco uses), `endpoint_id_to_x25519` (`VerifyingKey::to_montgomery`) and the
  `<base32-dnssec>.iroh.invalid` name iroh gives an endpoint id in TLS.
- **Certificates**: `self_signed_certificate` (X.509 v3, Ed25519 key and signature, SAN with the
  endpoint name, critical KeyUsage `digitalSignature`, deterministic per key) and
  `verify_certificate`: exactly one certificate, Ed25519 key and both signature algorithms without
  parameters, a valid point, a self-signature that verifies with that key, the dialed endpoint id,
  and the validity period when a clock is configured. Every other certificate is refused
  (`Empty`, `Intermediates`, `Malformed`, `NotEd25519`, `InvalidKey`, `BadSignature`,
  `WrongEndpoint`, `Expired`). Both sides check: a dialing client verifies the server, and the
  accepting side requires and verifies a client certificate (mutual TLS).
- **Raw public keys**: `verify_raw_public_key`: exactly one entry, the 44-byte Ed25519
  `SubjectPublicKeyInfo` (`spki_der`: RFC 8410 prefix, no parameters, no unused bits), a valid
  point and the dialed endpoint id; `tls13` has already refused non-canonical DER and small-order
  points.
- **Key exchange**: `X25519MLKEM768` first, `X25519` available; `post_quantum: false` offers
  X25519 only. `handshake_group(handle)` reports the result.
- **One socket**: `classify` sorts a datagram without allocating — Disco (the `TS💬` magic and a
  full envelope header) first, because its `T` has the QUIC fixed bit; QUIC by its first byte;
  STUN by RFC 8489 (zero top bits, magic cookie `0x2112A442`, exact 4-aligned length). QUIC
  datagrams for our dialed connections are routed by their 8-byte destination connection ID, all
  others go to the accepting `quic::QuicEndpoint`. Source address and ECN bits reach QUIC.
  `classify_at(buf, off, len)` classifies one datagram of a receive slab in place, and
  `classify_batch(buf, offsets, first, count, kinds)` classifies a run of them (datagram `d` is
  `buf[offsets[d], offsets[d + 1])`), for hosts that receive many datagrams into one buffer
  (`recvmmsg`, UDP GRO); both compare the magics as single little-endian loads.
- **Paths**: QUIC sees real transport paths. A UDP path is the socket generation and the remote IP
  and port (so QUIC address tokens bind to the IP); a relay path is the relay and the peer id.
  A dial starts on the peer's Disco-validated direct address, else on its first registered custom
  transport, its relay or its first direct address (see `custom_before_relay`).
- **Disco**: one `disco::PeerPathState` per peer. Envelopes are NaCl boxes between the X25519
  forms of the two endpoint ids, so an envelope authenticates its claimed sender; relayed
  envelopes must also come from that sender. Pings, pongs and CallMeMaybe (honoured only through
  a relay) validate direct addresses. When Disco selects a direct path the dialing side migrates
  its connections (RFC 9000 §9; the accepting side follows); when the direct path stops answering
  Disco selects the relay again and the client migrates back.
- **Network changes**: `on_network_change` starts a new socket generation, resets Disco probing
  (dropping in-flight pings), runs a STUN round and moves dialed connections on a direct path to
  the new local path. A connection whose handshake goes on, or that has no spare connection ID yet,
  keeps the generation it has: packets from the same remote address still reach it on that path,
  and it moves once it can. The dialing side of a multipath connection opens each of its direct
  paths anew, also while the relay is the selected one; the accepting side opens none. Until such a
  path can open, packets from its remote address reach the connection on the old one. A direct
  path of an older generation ranks behind the relay and custom transports, and the dialing side
  closes it as soon as another validated path can carry the data (one never validated: once a new
  direct path is validated). The NAT
  probes of both leave from the new generation. NAT rebinding needs nothing: the accepting side
  follows the new source.
- **Discovery**: `add_peer_addr(addr, source)` keeps each source's addresses apart (an mDNS expiry,
  `remove_peer_addrs`, keeps the addresses the application gave). `endpoint_addr_from_mdns` /
  `endpoint_addr_to_mdns` convert `mdns` records; `announcement_item` signs a BEP 44 mutable
  item (salt `iroh`, the endpoint key) for `mainline_dht` and `endpoint_addr_from_item` verifies
  one; `handle_portmap` turns a `portmapper` external address into a local candidate. STUN servers
  in the configuration give the reflexive address. `addr()` and `Event::LocalAddrs` give what to
  announce.

## Multipath

`EndpointConfig` enables Multipath QUIC, QUIC address discovery and NAT traversal by default
(`multipath`, `max_paths` 16, `address_discovery`; `quic::TransportExtensions` from
`EndpointConfig::extensions()`), and checks its timers: `path_keep_alive_ms` (default 1000,
100..=60000), `path_idle_timeout_ms` (3000, above the keep-alive and at most 600000) and
`connection_idle_timeout_ms` (30000, 1000..=3600000 and at least the path idle timeout; for
example 600000 for long-lived connections). With a peer that negotiates multipath
(`is_multipath(handle)`):

- The dialing side opens paths next to the one it dialed on: to every direct address it knows,
  to the peer's relay and to its custom transport addresses, and runs NAT traversal rounds
  (REACH_OUT with our candidates and probes of the addresses the peer advertised) when the
  connection starts, when the peer advertises an address, when our candidates change and every
  `holepunch_interval_ms` (5000) while no direct path works. The accepting side advertises its
  candidates (bound, STUN, port-mapped and QUIC-observed addresses) with ADD_ADDRESS.
- Both sides mark the best validated path available — the lowest-RTT direct path, else a custom
  transport, else the relay (`custom_before_relay: false` swaps the last two) — and the others
  backup; QUIC moves to a backup path as soon as the available one fails, so streams and
  DATAGRAMs continue across the switch.
  `Event::ConnectionPath` reports the path data goes on, `connection_path(handle)` returns it and
  `connection_paths(handle)` lists every path (kind, validated, status, RTT). A dead path is
  abandoned after the path idle timeout; the relay stays as the fallback.
- QUIC address discovery reports (`OBSERVED_ADDRESS`, UDP paths only) become local candidates
  (`AddrSource::Qad`, at most 4, never replacing manual addresses): `observed_addrs()`,
  `local_candidates()` and `Event::LocalAddrs`. Addresses the peer advertises in the connection
  are kept per peer as `AddrSource::Nat`.
- `disco: false` turns Disco off entirely (the behaviour of iroh 1.x).

### Custom transports

A host can carry QUIC over any datagram transport it provides (a mesh link, Bluetooth, an
in-process channel): `add_custom_transport(transport_id)` registers it (at most
`Limits.max_custom_transports`, 8), `EndpointAddr::with_custom_addrs([CustomAddr::new(id, addr)])`
names a peer on it (opaque addresses of at most `max_custom_addr_len` = 255 bytes),
`Output::Custom(addr, ecn, payload)` sends on it and `on_custom_datagram(now_us, src, ecn,
payload)` receives from it; `PathKind::Custom(addr)` is such a path. A dial may start on a custom
path, and on a multipath connection custom paths run next to relay and direct paths
(`add_connection_custom_path` adds one later): a connection dialed over a custom transport moves
to a direct UDP path once NAT traversal finds one and back to the custom transport when it dies.
Datagrams from unregistered transports or with oversized addresses are counted as invalid.

`custom_before_relay` (0.3.10) sets the order while no direct path is validated. `true` (default): a dial
starts on custom, relay, then an unvalidated direct address, and custom outranks the relay. `false`:
relay, unvalidated direct address, then custom (the dial order of 0.3.9), and the relay outranks
custom. Set both peers alike.

### Transfer settings (0.3.9)

These `EndpointConfig` fields apply to dialed and accepted connections alike. The
defaults keep the behaviour of 0.3.8. They came with `quic` 0.3.19; `bbr3` needs `quic` 0.3.22.

| Field | Default | Effect |
| --- | --- | --- |
| `initial_cwnd` | `0`: RFC 9002, about ten packets | starting congestion window of every path, in bytes |
| `send_buffer_limit` | `0`: 256 KiB | unacknowledged stream bytes a connection may buffer, 1100..=67108864; it bounds throughput to that many bytes per round trip |
| `mtu_discovery_limit` | `0`: off, 1200-byte packets | largest UDP payload path MTU discovery tries, 1200..=1500 |
| `defer_receive_credit` | `false` | the peer may send more only as the application releases what it read |
| `max_transmit_datagrams` (0.3.13) | `0`: no limit | most 1-RTT packets one call makes for each path; `next_timeout_us` is now while more may leave, so send a call's outputs, then `flush` again; also `with_max_transmit_datagrams`; needs `quic` 0.3.24 |
| `bbr3` (0.3.11) | `None`: CUBIC | congestion control by BBRv3 with these `quic::Bbr3Config` settings; also `with_bbr3` |

With `defer_receive_credit`, call `release_stream_credit(handle, stream, count)` for
every delivered byte once the application is done with it, also for bytes it
discards, then `flush`. A reader that stops then holds at most the receive
windows of `transport`, and the sender blocks. `set_send_buffer_limit` changes the
limit of one connection. `reset_stream` and `stop_sending` abandon one direction of
a stream; the other side gets `Event::StreamReset` or `Event::StopSending`.

## Circuit mesh router

`CircuitRouter` is a sans-IO source-routed mesh over authenticated neighbor links: a bounded
discovery flood (each `(origin, request)` is forwarded once per shorter prefix, a target answers at
most twice), offers that walk the path back, data that follows the source route in each frame,
`Broken` reports, once-a-second probes of active routes, a primary and a backup route per target,
promotion of a verified faster backup only after three slow probe replies of the primary, unreachable
backoff from 3 s doubling to 60 s, idle expiry and transit roles. `circuit_id` names a path
independently of its direction; the empty path names the bootstrap circuit. `CircuitTable` is the
address table of a QUIC custom transport over the router (`scope || peer || circuit`, 96 bytes): the
preferred circuit or, while a peer has no route, the bootstrap address is selectable; a backup stays
valid; only a circuit dropped from the routes is withdrawn, and a withdrawn circuit is never selectable
again. `encode_route_frame` / `decode_route_frame` is the wire codec; it refuses oversized paths and
packets before allocating them.

## Limits

Every table a remote peer can grow is bounded (`Limits`): peers (1024) and peers known only from
unsolicited Disco messages (64, expired after 60 s of silence), direct addresses per peer (16),
connections (1024), accepted handshakes in progress (128; more are closed with `CONNECTION_CLOSE`),
relays (16) and their URL length (512), STUN transactions (8), queued outputs (65536; extra sends
are dropped and counted, events never are) and Disco messages from senders we did not add (64 per second, every message,
also after the first ping created state: each costs a box open and may cost a pong), custom transports (8)
with addresses of at most 255 bytes, QUIC-observed addresses (4) and paths a dial waits to open (16);
QUIC bounds paths, connection IDs per path and NAT traversal addresses itself. Malformed input of any kind is counted and dropped,
never a panic. No top-level state is mutable: every value is `Send` (`thread_smoke`).

## Batched UDP and output (0.3.5)

With `quic` 0.3.11 or later, transfer each exclusive UDP buffer to
`ingest_udp_owned(now_us, src, ecn_bits, datagram)`. Never reuse the buffer or any alias.
Call `flush(now_us)` once after the batch, even when the application has no writes.
QUIC can then acknowledge several packets together. Disco, STUN and stateless QUIC
responses are processed immediately. As with QUIC `ingest_us`, this defers the
normal send poll. Protocol effects such as certificate verification, path
maintenance and connection close can still produce output before `flush`.
Use `handle_udp_owned` for immediate per-packet
processing or `handle_udp` to keep the input bytes.

`drain_outputs()` returns all pending sends and events in FIFO order. It detaches
the queue in constant time when no prefix has been polled. After a partial
`poll_output()`, it copies just the remaining entries. The returned array belongs
to the caller. Process it in order, then drain again if callbacks queued more output.

## Receive buffer ownership (0.3.4)

With `quic` 0.3.10 or later, `handle_udp_owned(now_us, src, ecn_bits, datagram)` can decrypt
QUIC short packets in place. Give it an exclusive buffer. Never read, write or recycle the
datagram or any alias after the call, even if the packet is dropped. Use `handle_udp` for shared
or reusable buffers. It leaves their bytes intact. Both methods dispatch Disco and STUN the same
way and produce the same events. Relay input still materializes each segment as a fresh buffer
and now gives that buffer to QUIC for in-place decryption. Custom transports keep borrowing.

## Tests

126 tests (`pionc test packages/iroh_endpoint`, also under `--target wasm32`):

- `key_test.pion`: public keys, X25519 scalars, Montgomery forms and signatures of three seeds
  produced by `ed25519-dalek` 2.2; the `iroh::tls::name` snapshot and round trip; refused names,
  ids and seeds; malleated and non-canonical signatures.
- `cert_test.pion`: certificate structure and determinism, and every refusal (wrong endpoint,
  chains, every prefix, tampered TBS and signature, a signature of another key, Ed448 key and
  algorithms, mismatched algorithms, an off-curve key, validity).
- `demux_test.pion`: the three protocols, their edge cases, and agreement with `disco` / `stun`
  predicates on 3,000 random and planted datagrams, slab offsets and UDP address cache comparisons.
- `discovery_test.pion`: announcements (round trip, every prefix and bit flip, size limits), DHT
  items (signature, tampered value, swapped key), mDNS records and port-mapping events.
- `routing_test.pion`: the reference suite of the circuit router (neighbor replay
  and revocation, detaching, transit roles, requested circuits, chain discovery, circuit identity,
  wire limits, scope and sender checks, cycles, broken links, idle expiry and list snapshots, sustained-slow
  promotion, candidate validation without backoff, latency spikes, delayed probes, probe cadence,
  idle routers, clique discovery, offer caps, exponential backoff, link flapping, cold bridges,
  bridge wake-up, dead direct routes), the circuit table (selectable / routed / withdrawn, backups,
  bootstrap) and its address checks.
- `endpoint_test.pion`: a simulated network (relay by endpoint id, UDP with NAT mappings and
  blackholes, virtual clock): relay-only and direct-only dials, post-quantum and classic groups,
  Relay -> Direct upgrade with QUIC migration, relay-only Disco, fallback to the relay and back,
  NAT rebinding, network change, wrong certificate, unknown ALPN, close, announcements, discovery
  sources, port mapping, two concurrent dials, dialing by id with registered addresses, borrowed
  ciphertext preservation and event parity for owned UDP on both sides in both path modes.
- `multipath_test.pion`: multipath between two endpoints with Disco off (as iroh 1.x): negotiation;
  relay first, then NAT traversal opens a direct path that takes the data while the relay only
  keeps alive; the direct path dies mid-transfer (both directions intact, no reconnect) and comes
  back; known direct addresses opening a path once UDP works; a direct dial keeping the relay as
  a validated backup and failing over to it; QUIC address discovery reporting the NAT mapping as
  a candidate; a custom transport dial upgraded to direct UDP and falling back; both
  `custom_before_relay` orders (first packets, backup, failover, late relay); custom transport limits
  and encoding (a custom remote never parses as an IP address, a 9-byte address never leaves as
  UDP, empty addresses are refused); the timer settings and their bounds; a peer without multipath
  (Disco migration, relay fallback); a short path idle timeout.
- `transfer_test.pion`: the transfer settings and their bounds on both sides, a stopped reader in
  each direction (blocked at the window, resumed by released credit), stream resets and stops.
- `security_test.pion`: forged and invalid Disco senders, unknown-sender caps and rate limits
  (also for a sender that already has state from its own pings: no pong per flooded ping),
  addresses shared by two sources and repeated addresses against the per-peer cap,
  CallMeMaybe only through the relay and bounded, relay source mismatch, address / relay / peer /
  connection / pending-handshake caps, STUN transaction, source and replay checks, 2,000 garbage
  datagrams on the socket and the relay, the output queue bound.

`wasm_smoke` runs two full sessions (one with certificates, one with raw public keys) and a router chain, then a
WS-relay multipath session, and prints their transcripts; `sh wasm_smoke/four_modes.sh` checks native/wasm32 ×
debug/release print the same bytes. The WS-relay session is a `wasm32` Sans-IO WS-relay frame and path codec
smoke (the browser WebSocket I/O is provided by a host adapter): every relay frame of two `iroh_relay::RelayClient`s
and an in-memory `iroh_relay::RelayServer` travels in RFC 6455 binary frames (`websocket`, masked from the clients);
the connection dials by id and relay URL only, runs on the relay path, opens a direct path through NAT traversal,
falls back to the relay and opens a custom transport path, with streams checked byte for byte at each step. It is
not a browser end-to-end test.
`thread_smoke` shares ids, certificates and route frames with 8 threads that each run their own
sessions and must reproduce the main thread's transcripts.

The [0.3.8 README](https://github.com/AFK-surf/pion-packages/blob/fda4fa7441b0b7949fc4cb8fd784f6617b744865/packages/iroh_endpoint/README.md#quic-output-reuse-036)
also has the notes on 0.2.0 (the new `identity_mode` field), 0.3.1, 0.3.2, 0.3.6 to 0.3.8.

## Migrating to 0.3.0

- Multipath is on by default; with an endpoint of this package or iroh 1.x the connection keeps
  several paths instead of migrating (`multipath: false` restores the 0.2 behaviour).
  `connection_path` reports the path data goes on.
- `EndpointConfig` has new fields (`multipath`, `max_paths`, `address_discovery`,
  `path_keep_alive_ms`, `path_idle_timeout_ms`, `connection_idle_timeout_ms` — which now sets the
  QUIC idle timeout instead of `transport.max_idle_timeout` —, `holepunch_interval_ms`, `disco`);
  literals built with `..EndpointConfig::new(..)` are unchanged.
- `EndpointAddr` has the new field `custom_addrs` (`EndpointAddr::new` and the builders are
  unchanged); `PathKind::Custom`, `Output::Custom`, `AddrSource::Qad` / `Nat`, `Limits.max_custom_transports`
  and `Stats.custom_rx` / `custom_tx` are new: exhaustive matches on `PathKind`, `Output` and
  `AddrSource` need arms for them.

## Real-network interop

`sh interop/run.sh` (needs `pionc` and `cargo`) runs each Pion endpoint as a process driven over
stdin/stdout by a Rust harness that owns its real UDP socket on 127.0.0.1 and its WebSocket to a
real `iroh-relay` 1.5.0 server started in-process:

- `pion-pion`: both endpoints authenticate to the relay (challenge and `ClientAuth`), dial through
  the relay with UDP blocked, echo a stream and DATAGRAMs; UDP opens and Disco upgrades the
  connection to the direct path (8 MiB echoed, no bulk data through the relay); the dialing
  socket moves without telling the endpoint (NAT rebinding: the accepting side follows); a network
  change; UDP dies (fallback to the relay) and returns (direct again).
- `pion-noq` / `noq-pion`: a Pion endpoint dials Rust `noq` 1.7 and `noq` dials a Pion endpoint,
  with rcgen Ed25519 certificates verified by a custom verifier on the Rust side, mutual
  authentication and X25519MLKEM768 (noq's `ring-ml-kem`); 4 MiB stream and DATAGRAM echoes.
- `pion-iroh` / `iroh-pion`: a Pion endpoint in `RawPublicKey` mode dials an unmodified Rust `iroh`
  1.0.3 `Endpoint` (crates.io, relay and address lookup disabled, 127.0.0.1 only) and that
  endpoint dials a Pion endpoint; RFC 7250 raw public keys in both directions (iroh's
  `remote_id()` and Pion's `Connected` id are the other side's key), once with X25519MLKEM768 and
  once with X25519 only; 4 MiB stream echoes and DATAGRAM echoes checked by SHA-256.
- `pion-iroh-relay` / `iroh-pion-relay`: multipath QUIC with an unmodified iroh 1.0.3 `Endpoint`
  whose home relay is the local `iroh-relay` 1.5.0 server, in both dial directions: (1) dial with
  only the endpoint id and the relay URL while UDP is blocked — RFC 7250 keys, multipath
  negotiated, 1 MiB stream and DATAGRAM echoes through the relay; (2) UDP opens — NAT traversal
  inside the connection opens a direct path, both iroh (`Connection::paths()`) and Pion select
  it, 4 MiB echoed with the relay carrying only keep-alives, and iroh's QUIC address discovery
  report reaches Pion; (3) UDP is black-holed in the middle of an 8 MiB echo — the connection
  finishes on the relay without losing a byte (SHA-256 both ways), both sides select the relay
  and DATAGRAMs keep flowing.

## Benchmarks

Run `python3 packages/iroh_endpoint/bench/bench_compare.py` for the endpoint
and mesh router comparisons against Rust. See the [benchmark ledger](../../BENCHMARKS.md#iroh_endpoint-v037)
and [recorded measurements](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/iroh_endpoint/README.md#benchmark) for workload, version and allocation details.

## Scope

- RFC 7250 raw public keys are supported in both directions (`identity_mode: RawPublicKey`), and
  relay, direct and relay-to-direct-and-back multipath connections interoperate with an unmodified
  Rust `iroh` 1.0.3 endpoint (see "Real-network interop"). Not yet: 0-RTT, the relay's own QUIC
  address discovery endpoint (QAD here runs between the two peers), and custom transports with
  iroh peers (only between endpoints of this package).
- Disco only, no Tailscale peer relays (Geneve) or path MTU probing.
- The relay connection itself (HTTP upgrade, WebSocket, `RelayClient`) is the host's: the endpoint
  consumes `iroh_relay::ClientEvent`s and asks for sends.
- STUN is a client for reflexive addresses; the endpoint answers no STUN requests.
