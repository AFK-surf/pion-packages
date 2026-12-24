# mdns

Sans-IO mDNS swarm discovery in pure Pion: a port of Rust
[`swarm-discovery`](https://crates.io/crates/swarm-discovery) `0.6.3`
(sender, receiver, updater and socket logic folded into one state machine)
and of [`iroh-mdns-address-lookup`](https://crates.io/crates/iroh-mdns-address-lookup)
`0.4.0` on top of it. No sockets, clocks, randomness or `World`: the host
owns the sockets and the monotonic clock. Builds on `dns` (message encoding,
strict reference decoding), `netaddr` and `base64` (iroh's base32 names).

## Discoverer

```pion
import "mdns"

let cfg = mdns::MdnsConfig::interactive("swarm", "peer42")   // τ 0.7 s, φ 2.5
  .with_interfaces_v4([if1, if2])                            // IPv4 interface addresses
  .with_interfaces_v6([3, 7])                                // IPv6 interface indices
let mut d = mdns::Discoverer::new(cfg, seed32, now_ms)?      // seed: timing jitter only
d.add_addrs(1234, [ip_a, ip_b])
d.set_txt_attribute("name", Some("peer=42"))?

d.handle_datagram(now_ms, from_ip, payload)   // every datagram on an mDNS socket
d.handle_timeout(now_ms)                      // at d.poll_timeout()
while true {
  match d.poll_transmit() {                   // to 224.0.0.251:5353 / [ff02::fb]:5353
    Some(t) => send(t.egress, t.payload)      // V4Default | V4Interface(ip) | V6Default | V6Interface(id)
    None => break
  }
}
d.on_send_result(transmit, ok)                // optional: IPv4 interface failure diagnostics
match d.poll_event() {
  Some(mdns::MdnsEvent::Discovered(id, peer)) => ...   // new, or addresses / TXT changed
  Some(mdns::MdnsEvent::Expired(id)) => ...
  Some(mdns::MdnsEvent::Diagnostic(d)) => ...          // ReachesNoInterface / ReachesAgain, once each
  None => ()
}
```

The wire format is byte-compatible with `swarm-discovery`: a PTR query for
`_service._udp.local.` (or `_tcp`), answered by an SRV per port (target
`peer-port.local.`), a TXT with the attributes and A/AAAA additionals, all
with TTL 0. Peers are forgotten after three per-peer cadences without an
announcement (`3·n·τ / min(⌈τφ⌉, n)`). `TtlMode::Rfc6762(ttl)` instead sends
real TTLs, treats a TTL 0 record set as a goodbye, expires peers whose TTL
lapses and sends a goodbye on `remove_all`.

For `V6Interface(id)`, the host uses `id` to join and send to the IPv6 group
on that interface. Only positive, distinct indices are kept. An empty list
uses `V6Default`. Interface selection leaves the DNS payload unchanged.

### Production fixes carried over

| Fix | Where | Test |
|---|---|---|
| Peer addresses are read from the answers as well as the additionals (an mDNS reflector between subnets forwards them as answers) | `parse_inbound` | `fix: addresses in the answers section`, `fix: a cross-subnet reflector …` |
| Records with the cache-flush bit (`class & 0x7FFF == IN`) count as class IN | `is_class_in` | `fix: the cache-flush bit …` |
| The first query goes out 20–120 ms after start (RFC 6762 §5.2), not a whole cadence later | `Discoverer::new` | `fix: first query 20–120 ms after start` |
| Multicast on every configured IPv4 interface; one interface refusing does not stop the others; failing on all is said once (and its recovery once) | `send`, `on_send_result` | `fix: multi-interface …`, `fix: one interface failing …` |
| Interfaces are joined even without advertising | `MdnsAddressLookup::publish` | `iroh fix: interfaces joined without advertising` |
| A republish (same addresses and TXT) is not a new discovery | `Discoverer::observe`, lookup | `fix: republish dedup`, `iroh fix: a republish …` |

### Limits

Everything the network can grow is bounded: `max_known_peers` (2,048; the
peer heard from longest ago makes room), `max_outbox`, `max_events`,
`max_records` per datagram (512), the grace period (60 cadences), and the
lookup's outputs, resolves and subscribers. Peer ids are at most 57 bytes
(`peer-65535` must stay one DNS label); cadence, rate and RFC 6762 TTL must
be positive; TXT keys may not contain `=`. A query goes out on IPv4 and
IPv6; a response on the family of the query.

## Address lookup (iroh)

`MdnsAddressLookup::new(endpoint_id32, advertise, "irohv1", seed32, now)`
announces `base32(endpoint id)._irohv1._udp.local.` with `relay` and
`user-data` TXT attributes. `publish(EndpointData)` sets the A and AAAA records
and chooses IPv4 interfaces, including when advertising is disabled. Use
`set_interfaces_v6([3, 7])` for IPv6 interface selection. Publishing leaves
these indices in place. `subscribe()`
returns a subscriber id for passive `Discovered` / `Expired` events,
`resolve(now, id)` returns what is known and reports updates as `Resolved`
for 10 s. Endpoints resolved explicitly are not also reported to subscribers,
as upstream.

## Parsing

`parse_inbound` reads a datagram without building a record tree: names are
walked in place (compression pointers only backwards and past the header,
at most 255 bytes and 128 jumps) and flattened into a scratch buffer only
where compared. `parse_inbound_reference` does the same over a strict
`dns::decode_message`; the tests check both agree on valid and mutated
packets, and that compression loops, truncation, oversized labels and random
bytes are rejected without panicking.

## Tests

42 tests (`pionc test packages/mdns`), Native and `--target wasm32`:
upstream `tests/discovery.rs` (`discover_udp`, `discover_tcp` with 100 peers
and a newcomer under the forwarded-packet bound, `gc`, `simple`) and
`lib.rs` `test_change_addresses` on a virtual multicast network
(`sim_test.pion`), all six `iroh-mdns-address-lookup` tests, the fix tests
above, the adversarial ones, and `security_test.pion` from the security
review (2,500 fake peers stay within `max_known_peers` and the capped
grace period, 57-byte peer ids with port 65535, configuration and TXT key
validation, RFC 6762 goodbye without addresses, record-count cap,
interleaved send batches, IPv6 queries). Red phase: 26 of 29 failed against stubbed
parsing / response / timer / publish code.

`wasm_smoke` runs identically in all four modes (Native and Wasm32, debug and
`--release`, stdout SHA-256 `c34117064a0d65f80e73b2a7d561c1b3cb372464c4b896f994f124618320e091`).

## Benchmark

`sh packages/mdns/bench/run_bench.sh`: 100,000 datagrams
(`bench/gen_packets.py`: 98,000 announcements of 980 peers with compressed
names, one in seven with addresses in the answers, one in three with the
cache-flush bit, every 5,000 packets the IPv4 addresses move; 2,000 PTR
queries) parsed and run through the discoverer's dedup, against the same
`handle_msg` + updater logic of `swarm-discovery` 0.6.3 on `hickory-proto`
0.26.4 (`--release`, LTO). Stdout (counts and an order-independent hash of
the `Discovered` events) is SHA-256 identical; on an idle 2-vCPU Colab VM Pion
runs at 1.06× of Rust. Results: see
[`BENCHMARKS.md`](../../BENCHMARKS.md#mdns-010).
