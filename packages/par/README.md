# `par`

Structured concurrency, cancellation, bounded backpressure, weighted permits, and parallel pipelines for Pion. 100% pure Pion (zero `extern "C"`, zero mutable globals, Wasm32-compatible).

```sh
pionc add par --registry https://github.com/AFK-surf/pion-packages.git
```

## Modules & Public API

- **Cancellation (`cancel.pion`)**: `CancelToken` (`new`, `child`, `any`, `cancel`, `is_cancelled`, `attach_gate`) + `CancelGuard` (`unregister`). Zero OS handles, zero threads, diamond-DAG deduplicated, identical on Native and Wasm32.
- **Zero-polling channels (`wait.pion`)**:
  - `WaitChan[T]` (`new` clamping `cap <= 0` to `1`, `unbounded`, `send`, `try_send`, `close`, `recv`, `try_recv`, `recv_until`) returning `RecvStatus[T]` (`Got(v)` / `Closed` / `TimedOut` / `Cancelled`).
  - `BoundedChan[T]` (`new` clamping `cap <= 0` to `1`, `cap`, `len`, `is_closed`, `close`, `send`, `try_send`, `send_until`, `recv`, `try_recv`, `recv_until`) returning `SendStatus` (`Sent` / `Closed` / `TimedOut` / `Cancelled`). Cancelled or timed-out sends never deliver late and never disturb other senders.
- **Weighted permits (`permits.pion`)**: `Permits` (`new(slots, bytes)`, `used`, `with_permit`, `try_with_permit`) + `PermitError` (`ExceedsLimit` / `Busy` / `Cancelled` / `TimedOut`). Priority-ordered, releases on every return, and arbitrates grant/cancel races under one lock without leaking permits.
- **Parallel map & ordered pipeline (`map.pion`, `pipe.pion`)**:
  - `par::map(w, items, move f, cfg~)` — order-preserving parallel map.
  - `par::try_map(w, items, move f, cfg~)` — deterministic lowest-failing-index fallible map.
  - `par::ordered_pipeline(w, items, move produce, consume, cfg~, queue_cap~)` — parallel producers with sliding-window backpressure and in-order `consume` on the calling thread (may mutate non-`Send` state without locks). Falls back to serial execution when `workers <= 1` or on Wasm32.

## Verification

```sh
sh scripts/verify.sh packages/par
pionc build --target wasm32 packages/par/wasm_smoke
pionc run --release packages/par/thread_smoke
```
