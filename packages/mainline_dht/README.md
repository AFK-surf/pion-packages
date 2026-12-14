# mainline_dht

Sans-IO BitTorrent Mainline DHT in pure Pion: a port of Rust
[`n0-mainline`](https://crates.io/crates/n0-mainline) `0.6.0`
(`common/`, `core/` and the actor loop) with BEP 5 (KRPC, Kademlia), BEP 42
(secure node ids), BEP 43 (read-only nodes), BEP 44 (immutable and mutable
items) and the signed-peers proposal. No sockets, clocks or `World`: the host
owns the UDP socket and the clocks and seeds the randomness once. Uses
`crypto` (SHA-1, ChaCha20 DRBG) and `crypto_accel` (Ed25519: native
radix-2^51 kernels, the pure-Pion `crypto` path on Wasm32; byte-identical).
No C in this package.

## Node

```pion
import "mainline_dht" as dht

let cfg = dht::DhtConfig::new([dht::Addr::new(67, 215, 246, 10, 6881)], local_port)
let mut node = dht::Dht::new(cfg, seed32, now_ms, 1)?        // `.server()` for server mode

node.handle_datagram(now_ms, now_unix_us, from, bytes)   // only while node.can_read(now_ms)
node.on_read_error(now_ms, "NotConnected", errno)        // a read that failed at once
node.tick(now_ms)                                        // after inputs and at node.poll_timeout(now_ms)
while true {
  match node.poll_transmit() { Some((bytes, to)) => send(to, bytes); None => break }
}
match node.poll_action() {
  Some(dht::SocketAction::Rebind(port)) => {             // close, bind anew (any port, then `port`)
    node.on_rebound(now_ms, Some(bound_port))
  }
  None => ()
}

let (h, now) = node.get_mutable(now_ms, public_key, salt, None)   // DhtEvent::GetResponse(h, _), GetDone(h, _)
let p = node.put_mutable(now_ms, dht::MutableItem::new(signer, value, seq, salt), cas)  // PutDone(p, _)
```

Also `find_node`, `get_peers` / `announce_peer`, `get_immutable` /
`put_immutable`, `get_signed_peers` / `announce_signed_peer`, `put` with extra
nodes, `to_bootstrap`, `dht_size_estimate`.

## Verifying one key many times

`ItemVerifier::new(key)` decodes a mutable-item public key once
(`crypto_accel::Ed25519VerifyingKey`) for a node that follows one key: the same
item answered by many nodes of a `get`, or successive `seq` updates.
`verify(target, v, seq, signature, salt)` gives exactly the results of
`MutableItem::from_dht_message` with that key; `new` rejects a key that cannot
verify anything (`InvalidMutablePublicKey` for a wrong length,
`InvalidMutableSignature` for a point that fails strict decoding).

## Layers

- `bencode`: strict BEP 3 decoder (no leading zeros or `-0`, lengths without
  leading zeros, strictly sorted unique keys, nesting ≤ 64, no trailing
  bytes) and canonical encoder.
- `messages`: every KRPC request, response and error (`ping`, `find_node`,
  `get_peers`, `announce_peer`, `get`, `put`, signed peers), compact nodes
  (26 bytes IPv4, 38 bytes IPv6) and peers (6 bytes). The encoding is
  byte-identical to n0-mainline's `serde_bencode` output (checked by the
  benchmark's stdout hash over 100,000 messages); responses decode in
  upstream's untagged order.
- `items`: BEP 44 targets (SHA-1), the signable `4:salt…3:seqi…e1:v…`,
  Ed25519 sign / strict verify, the 1000-byte value and 64-byte salt limits;
  signed announcements with the 45 s clock tolerance.
- `node`, `routing_table`: 160-bit XOR distance, k-buckets (k = 20 as
  n0-mainline; BEP 5 says 8) that only evict a stale head, BEP 42 secure
  nodes first, one non-secure node or eight secure ones per IP, the
  sybil-resistant `take_until_secure` and the DHT size estimate.
- `server`: write tokens (the first 8 bytes of HMAC-SHA256 of the
  requester's IP under a 32-byte secret rotated every 5 minutes, the
  previous one still valid, compared in constant time; n0-mainline's
  CRC-32C token is linear and forgeable for any IP from one observed
  token), LRU peer / signed peer / item stores, and the BEP 44 checks (a
  mutable item must be signed by the key its target is `SHA-1(k || salt)`
  of, checked before CAS and sequence: 203 bad token or target, 205 too
  big, 206 bad signature, 207 salt too big, 301 CAS mismatch, 302 older
  seq).
- `query`, `dht`: iterative lookups (k closest, visit until nothing is in
  flight), put queries with majority-301/302 early failure and client-side
  concurrency checks, cached lookups, table refresh / ping maintenance,
  adaptive server mode, public address votes.
- `socket`: transaction ids, in-flight requests with the adaptive timeout
  (RTT α = 1/8, β = 1/4, at least 500 ms), response source validation.

### Socket failure fix (carried over)

A read that fails at once leaves a socket readable; upstream's actor asked
again straight away and kept a core busy for as long as the error lasted.
Here a failed read backs off (`read_backoff_ms`: 50 ms, doubling, at most
2 s), the next read's time is kept in the state machine (a dropped select
branch cannot cut the wait short), and from the third failure in a row the
node asks the host to bind the socket anew (`SocketAction::Rebind`: the old
socket closed first so its port can be taken again, else another). What
happens is kept in a bounded log (`said(keep)`: at most 64 lines between
takes, the first three failures and then each power of two, lookups of
named items), off unless taken. `read_backoff_ms`, `should_rebind` and
`says_failure` are `#verify` and extract to Lean 4.

Deliberate differences from upstream, all hardening: mutable items are
bound to their target (upstream accepts any key under any target), write
tokens are keyed (above), a mutable `put` without `seq` or `sig` is
rejected instead of panicking, a response from the wrong address no longer
cancels the real request, a find_node request adds its requester's id (not
its target), cached lookup statistics are removed as they were added, every
queue and table the network can grow is bounded, and a changed public
address from lookup votes is confirmed by pinging it (upstream assigns
before comparing, so its confirmation ping never goes out).

## Tests

67 tests (`pionc test packages/mainline_dht`), Native and
`--target wasm32`: upstream `id.rs` (distances, BEP 42 vectors),
`immutable.rs`, `mutable.rs` plus the BEP 44 specification vectors
(with and without salt, tampering), `signed_announce.rs`, all
`messages.rs` round trips plus wire-exact BEP 5 frames and hostile input,
`routing_table.rs` (including the 100-id `closest` vectors),
`closest_nodes.rs` (including the size-estimate simulation), the token and
peer store tests, the server's BEP 44 error codes, `socket.rs` (tid,
request / response, wrong address, timeout, and the failing-read backoff,
dropped-read wait, 2 s cap and rebind tests), the diagnostic log, and the
`dht.rs` tests on an in-memory 10-node testnet (announce/get peers,
immutable and mutable get/put, no more recent value, concurrent puts with
CAS, 301/302 conflicts, bootstrapping, signed peers at full and low
adoption, and a failing socket that neither spins nor loses lookups).
`security_test.pion` holds the review's adversarial regressions: a mutable
item stored or answered under someone else's target, token linearity and
forgery, signed-announce timestamps that overflowed the 45 s window,
spoofed responses cancelling real requests, find_node adding the target
instead of the requester, bounded outbox / in-flight / closest sets, a
size estimate of an exact hit, cache statistics, and bencode's Int64 range.
Red phase (before those): 40 of 55 failed against stubbed decoding,
distance, security, signable, tick, backoff, ordering and token code.

`wasm_smoke` runs identically in all four modes (stdout SHA-256
`cbaf7bdb418c4cd60addabdaa3576852a7899e8c5071b801f5674e928b932941`).

## Benchmark

`sh packages/mainline_dht/bench/run_bench.sh` against n0-mainline 0.6.0
(`--release`, LTO; its KRPC codec copied into the bench since the crate does
not export it): `krpc` 100,000 encodes + decodes of 10 message kinds,
`routing` 10,000 closest-20 lookups over 256 nodes, `bep44` 1,000 signs +
verifies. Stdout SHA-256 identical; on an idle AMD EPYC 9B45 Colab VM (0.1.2,
one pinned core): KRPC 1.13×, routing 1.63×, BEP 44 0.91× of Rust (0.1.1 in the
same rounds: 0.80×; the gain is `crypto_accel` 0.1.5's strict verification, the
bench still decodes the key per item). Results: see
[`BENCHMARKS.md`](../../BENCHMARKS.md#mainline_dht-012) and, for 0.1.1,
[`BENCHMARKS.md`](../../BENCHMARKS.md#mainline_dht-011).
