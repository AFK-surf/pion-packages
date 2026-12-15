# `y_protocols`

Pure Pion, Sans-IO implementation of the official [`y-protocols`](https://github.com/yjs/y-protocols) wire protocol (`sync`, `awareness`, and `y-websocket` top-level framing), built on top of `crdt`.

- **Zero `World` dependency** — works identically on Native and `wasm32`, with `0` `@pion-mut-global` symbols.
- **100% wire-compatible** with official JavaScript `y-protocols` + `yjs` + `lib0` (`varUint` / `varBytes` / `varString`).
- **Sans-IO Awareness** — driven purely by an external monotonic clock (`now_ms : Int64`) with configurable 15s local renew and 30s remote expiration.
- **Hardened against hostile peers** — `ProtocolLimits` and `AwarenessLimits` enforce frame size, varint width, client count, and JSON state size bounds *before* allocating memory, with atomic validation on `Awareness::apply_update`.

## Quick Start

### Sync Handshake (Two-Way) & Live Updates

```pion
import "crdt"
import "y_protocols"

let doc1 = crdt::Doc::new(1UL)
let doc2 = crdt::Doc::new(2UL)
doc1.get_text("body").insert(doc1, 0, "Hello ")
doc2.get_text("body").insert(doc2, 0, "World!")

// 1. doc1 -> doc2 -> doc1 (doc1 learns doc2's edits)
let step1_from_1 = y_protocols::write_sync_step1(doc1)
match y_protocols::read_sync_message(step1_from_1, doc2, "peer-1") {
  Ok(y_protocols::SyncReply::Reply(step2_from_2)) => {
    let _ = y_protocols::read_sync_message(step2_from_2, doc1, "peer-2")
  }
  _ => ()
}

// 2. doc2 -> doc1 -> doc2 (doc2 learns doc1's edits; both docs now converged)
let step1_from_2 = y_protocols::write_sync_step1(doc2)
match y_protocols::read_sync_message(step1_from_2, doc1, "peer-2") {
  Ok(y_protocols::SyncReply::Reply(step2_from_1)) => {
    let _ = y_protocols::read_sync_message(step2_from_1, doc2, "peer-1")
  }
  _ => ()
}

// 3. Live incremental update
let (_, commit) = doc1.transact("local", true, fn(d : crdt::Doc) {
  d.get_text("body").push(d, "!")
})
let frame = y_protocols::write_update(commit.update_v1)
let _ = y_protocols::read_sync_message(frame, doc2, "peer-1")
```

### Sans-IO Awareness & Host Forwarding

```pion
import "y_protocols"

let aw1 = y_protocols::Awareness::new(10UL)
let aw2 = y_protocols::Awareness::new(20UL)

let u1 = aw1.set_local_state(Some("{\"user\":\"Alice\"}"), 1000L)
match aw2.apply_update(u1, 1000L) {
  Ok(change) => {
    // UI / app observers subscribe to `change.has_change()` (`added` / `updated` / `removed`).
    // Relay / mesh hosts forward `aw2.encode_update(change.update_clients())` whenever `change.has_update()` is true
    // (which includes clock-only renews where `change.updated` is empty).
    // If a remote peer sent `"null"` for our live local client, immediately broadcast `change.local_rebroadcast`.
    match change.local_rebroadcast {
      Some(keepalive) => { let _ = keepalive }
      None => ()
    }
  }
  Err(_) => ()
}

// Drive 15s renew / 30s remote expiry with your own monotonic clock
let tick = aw2.tick(31000L)
// tick.removed == [10UL], tick.broadcast == Some(removal_frame)
```

### JavaScript `y-protocols` Interop Notes

- **Initial offline state**: `Awareness::new(client_id)` starts offline (`get_local_state() == None`) until `set_local_state` is called (first call sets `clock = 1`). Official JS `new Awareness(doc)` initializes `{}` at `clock = 0` and bumps to `clock = 1` on the first `setLocalState`. Following upstream `awareness.js`, `apply_update` treats unknown clients as `prev_clock = 0` and ignores incoming `clock == 0` frames until `clock >= 1`, keeping online rosters identical across Pion and JS peers.
- **Integer range**: Pion `y_protocols` supports full 64-bit `UInt64` client IDs and clocks. When interoperating with JavaScript `y-protocols` peers (IEEE 754 `Number`), keep client IDs and clocks within JS safe integers (`0..=2^53 - 1`, and 32-bit unsigned client IDs for standard Yjs).

## Verification & Benchmarks

- Native unit tests: `pionc test --only-pkg packages/y_protocols` (23 tests: official `y-protocols/sync` & `awareness.test.js` parity, JS `{}@0 -> clock=1`, canonical JSON `change` vs `update`, 3-peer offline relay forwarding & local keep-alive rebroadcast, Sans-IO 15s/30s clock + rollback/extreme `Int64`/`UInt64::MAX`, truncation/varint/mass-client DoS)
- 4-mode parity smoke: `packages/y_protocols/wasm_smoke` (Native debug/release + Wasm32 debug/release, identical stdout SHA-256)
- 8-thread concurrency smoke: `packages/y_protocols/thread_smoke` (`wrong=0`)
- Head-to-head benchmark vs Node.js `y-protocols`: `sh packages/y_protocols/bench/run_bench.sh`
