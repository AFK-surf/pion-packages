# disco

Tailscale Disco in pure Pion: the envelope and message codec from
[`tailscale/tailscale` `disco/disco.go`](https://github.com/tailscale/tailscale/blob/ec75c026e4129e5f90be882f9851b9d1e5877055/disco/disco.go)
and a per-peer direct-path discovery state machine modelled on
`wgengine/magicsock/endpoint.go`. No sockets, clocks, randomness, `World` or C.
Depends only on `crypto` (NaCl box) and `netaddr`.

## Codec

```pion
import "disco"

disco::looks_like_disco(pkt)          // upstream LooksLikeDiscoWrapper: >= 62 bytes and the TS💬 magic
disco::envelope_source(pkt)           // sender's 32-byte disco key: look it up before opening
disco::open_envelope(box_key, pkt)    // Result[(sender, Message), DiscoError]
disco::seal_envelope(box_key, self_pub, nonce24, msg)
disco::parse_message(body)            // plaintext codec, total on every input
disco::encode_message(msg)
```

`box_key` is a `crypto::NaclBoxKey` precomputed for the peer (it rejects
small-order points). The envelope is `magic(6) || sender(32) || nonce(24) ||
tag(16) || ciphertext`, byte-identical to Go `nacl/box`.

| `Message` | type | notes |
|---|---|---|
| `Ping(tx_id, node_key, padding)` | `0x01` | body `< 12` bytes is `Short`; 32 trailing nonzero bytes are the node key, everything else padding |
| `Pong(tx_id, src)` | `0x02` | body `< 30` bytes is `Short`; `::ffff:a.b.c.d` decodes to IPv4 |
| `CallMeMaybe(endpoints)` | `0x03` | wrong length, version or empty body decode to no endpoints |
| `Unknown(type, version)` | other | relay messages `0x04..0x09` and unknown types; ignore them |

Ping and Pong ignore the version byte and trailing bytes, as upstream does.

## Path selection

```pion
let mut peer = disco::PeerPathState::new(disco::Timings::tailscale_default(), seed32)?  // 32 bytes from the OS CSPRNG
let actions = peer.step(now_ms, disco::PathEvent::TxActivity)
for a in actions {
  match a {
    disco::PathAction::SendPing(dst, tx_id) => ...            // seal a Ping and send it
    disco::PathAction::SendPong(dst, tx_id, observed_src) => ...
    disco::PathAction::SendCallMeMaybe(derp_region) => ...
    disco::PathAction::SetBestPath(status) => ...             // route WireGuard traffic
  }
}
```

The caller supplies a 32-byte seed once and the monotonic clock. Transaction
IDs come from a `crypto::ChaCha20Drbg` seeded with it, so they are not
predictable from earlier pings. The caller feeds
`Tick` at least once a second while traffic flows, and performs the actions.
Probe rounds start where the previous capped round stopped, so with more
endpoints than `max_in_flight()` every endpoint is reached in turn.
`status()` returns `PeerPathStatus` telemetry: `rtt_ms` is `-1` and
`last_pong_ms` is `-1L` until measured.

`PeerPathState` is a thin wrapper: the verified state machine is
`PeerPathCore`, whose `step` also takes the fresh transaction IDs, for callers
that bring their own randomness. All codec and `PeerPathCore` functions are
`#verify` and extract to Lean 4 with
`pionc extract-lean packages/disco` (no axioms). The tests pin these
invariants:

1. `looks_like_disco` / `parse_message` are total on arbitrary bytes.
2. `parse_message(encode_message(m))` returns `m` for Ping (with and without a
   node key and padding), Pong (IPv4 and IPv6) and CallMeMaybe.
3. A pong is accepted only for a live in-flight ping with the same 12-byte
   transaction ID, once; a network generation change drops all in-flight
   pings; the in-flight table is capped at `max_in_flight()`.
4. Only the address the matching ping was sent to is promoted, and only for a
   pong received over UDP. `Pong.src` (our reflexive address) and DERP pongs
   never promote.
5. A CallMeMaybe is honoured only over DERP and only adds candidates and
   triggers pings; it never promotes a path. Withdrawing the only source of
   the direct endpoint (network map or CallMeMaybe) clears it, as upstream
   does.
6. `better_addr(a, a)` is false; a switch needs more than 1% lower latency or a
   class bonus (loopback, link-local, private, IPv6); identical inputs never
   repeat a `SetBestPath`.
7. A direct path not re-validated by a UDP pong within `trust_udp_for_ms` falls
   back to DERP (or no path) and re-probes.
8. One `step` returns at most `max_actions_per_step()` actions, and an endpoint
   is pinged at most once per `min_ping_interval_ms`. The one exception is a
   DERP CallMeMaybe, which re-arms every endpoint (as upstream does) but is
   honoured at most once per `call_me_maybe_min_interval_ms` (1 s by
   default). Every newly advertised endpoint is marked and pinged as soon as
   the window and the in-flight table allow, by `Tick` if need be, even when
   the local session is idle.
9. Every valid ping gets exactly one pong on the channel it arrived on, echoing
   its transaction ID and observed source.

Differences from upstream magicsock: no path-MTU probing, Geneve/peer-relay
paths, WireGuard-only peers or UDP-lifetime probing; CallMeMaybe re-arming is
rate limited per peer; a lapsed trust window clears the direct path instead
of sending on both paths.

`Ping.node_key` is decoded but not interpreted. When several nodes share one
disco key, mapping a ping to the right node with it is the caller's job, as in
upstream `unambiguousNodeKeyOfPingLocked`.

## Verification

`wire_test.pion` ports the `TestMarshalAndParse` vectors and the round-trip
fuzz target, `path_test.pion` ports `TestBetterAddr` (without the MTU and
Geneve cases) and tests each invariant, and `envelope_test.pion` opens and
reproduces envelopes sealed by the upstream Go stack. `bench/` runs a
200,000-case differential corpus through upstream `disco.Parse` /
`AppendMarshal` and `betterAddr`, and an envelope seal/open loop; both outputs
must be byte-identical to the Go reference (see `BENCHMARKS.md`).
