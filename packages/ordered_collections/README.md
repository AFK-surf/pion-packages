# `ordered_collections` — Insertion-Order Preserving Collections, Queues, LRU Cache & Iterators

Zero-dependency, 100% pure-Pion, `World`-free collection and iterator package providing insertion-order preserving `OrderedMap[K, V]`, `OrderedSet[T]`, O(1) amortized access-order `LruCache[K, V]`, double-ended and FIFO queues, a FIFO eviction map, lazy `Iter[T]` / `Iter2[A, B]`, `Cell[T]`, `Hasher` / `xxh_string`, and sequence helpers (`arr_*`, `bytes_*`, `opt_map`, `result_map`).

## License

`MIT`

## Migration to 0.3.0

All 14 `LruCache` storage fields are now `priv mut`. All 25 public method signatures are unchanged. Code that read or wrote fields directly or constructed a struct literal must use `new` or `with_max_weight` and the accessors below.

## Public API

- **`Deque[T]`** uses a power-of-two ring. `push_front`, `push_back`, `pop_front`, `pop_back`, `peek_front`, `peek_back` and zero-based `get` take amortized O(1). Empty pops, empty peeks and out-of-range indices return `None`. Popping clears the slot immediately.
- **`FifoQueue[T]`** exposes `push`, `pop` and `peek` on its own power-of-two ring. Push appends at the back. Pop and peek read the front.
  - Both queues have `new()`, `with_capacity(n)` (rounds up to a power of two, minimum 8), `length()`, `is_empty()`, `clear()`, `each(f)`, stable in-place `retain(pred)` and `to_array()`. Reserving initializes O(capacity) slots. Clear keeps the allocation. Clear, traversal, filtering and snapshots take O(length). Callbacks run front to back and must not mutate the queue.
- **`BoundedFifoMap[K, V]`** shares the intrusive node pool and hash index with `LruCache`. Key operations use `K : MapKey`. `new(max_entries)` sets a count limit. `unbounded()` leaves eviction to the caller.
  - `put(k, v)` updates in place. `put_last(k, v)` moves an updated entry to the newest position. Both return only the evicted pair, or `None`. A nonpositive limit immediately returns the incoming pair and stores nothing.
  - `get` and `contains` preserve order. `remove` returns the removed value. `peek_oldest` and `pop_oldest` return an optional pair. These operations and writes take expected amortized O(1). `keys` and `to_array` snapshot oldest first. Also provides `length`, `is_empty` and `clear`.
  - Since 0.4.2, `each(f)` visits each live pair once, oldest first. `retain(pred)` calls `pred(key, value)` in the same order and removes rejected entries in place. Both use O(1) auxiliary space. Traversal takes O(length) time and filtering takes expected O(length) time, excluding callback costs. Callbacks may read the map but must not mutate it.
- **`OrderedMap[K, V]`**: Insertion-order preserving hash map with `MapKey` trait, `new`, `new_by(hash, eq)`, `set`, `get`, `remove`, `contains`, `each`, `keys`, `values`, `length`, cursor accessors (`slot_len`, `slot_live`, `slot_key`, `slot_val` — callers must verify `slot_live(i)` before reading key/value, as `remove` clears dead slots immediately to release RC references), and lazy iterators (`ordered_map_iter2`, `ordered_map_iter_lazy`, `ordered_map_keys_iter`, `ordered_map_values_iter`). Internal storage fields (`keys_tbl`, `evals`) are implementation details and not part of the stability contract; use `values()` / `slot_live(i)` instead.
- **`OrderedSet[T]`**: Insertion-order preserving hash set (`add`, `remove`, `contains`, `each`, `length`, set operations).
- **`LruCache[K, V]`**: O(1) amortized access-order LRU cache backed by an intrusive doubly-linked node pool, free-slot list, and chained hash index (`MapKey`).
  - **Storage in 0.3.0** — Each hit updates recency immediately. The pool stores key/value pairs together and links in adjacent integer slots. Full unit-weight caches reuse the tail on insertion. The first non-unit weight materializes the weight table. Use the documented methods to inspect entries as the backing fields have changed.
  - **Constructors**:
    - `LruCache::new(cap : Int) -> LruCache[K, V]`: entry-count bounded (`cap <= 0` safely disables caching without panicking; insertions are ignored).
    - `LruCache::with_max_weight(max_weight : Int64, max_entries~ : Int = 0) -> LruCache[K, V]`: weight/byte bounded with optional `max_entries > 0` ceiling (`max_weight <= 0L` disables caching; negative weights are clamped to `0L`; single entries with `weight > max_weight` are rejected and drop any stale existing entry for that key; updating an existing key's weight never evicts the updated key itself; across both modes, writes whose resulting total weight would exceed `Int64::MAX` are rejected so `current_weight()` never overflows).
  - **Inspection & Mutation**: `len`, `cap`, `max_weight`, `current_weight`, `is_empty`, `clear`, `get`, `peek`, `contains`, `put`, `put_weighted`, `push`, `push_weighted`, `pop`, `pop_lru`, `peek_lru`, `peek_mru`, `promote`, `demote`, `resize`, `resize_weight`, `keys` (MRU → LRU), `to_array` (MRU → LRU).
  - **Dead-code elimination**: completely self-contained; downstream binaries referencing only `OrderedMap` / `OrderedSet` link **0 `LruCache` symbols** and incur **`+0 B` `.text`** overhead.
- **`Iter[T]` / `Iter2[A, B]`**: Lazy pull iterators (`map`, `filter`, `filter_map`, `flat_map`, `take`, `drop`, `zip`, `fold`, `any`, `all`, `find_first`, `collect`, `join`).
- **Sequence & Utility Helpers**: `arr_map`, `arr_mapi`, `arr_filter`, `arr_retain`, `arr_fold`, `arr_sort_by`, `arr_sort_by_key`, `arr_concat`, `bytes_*`, `Cell[T]`, `Hasher`, `xxh_string`.

## Hashing & Security Note

Version 0.4.1 folds integer keys with a logical right shift and XOR before multiplying by an odd 64-bit constant and taking the upper word. This changes bucket placement, preserving insertion order and the separate xxHash32 API. With 4,096 keys and 16,384 buckets the stride test occupies 3,513–4,096 buckets across 21 powers of two and ten other strides.

Like `LruCache`, `BoundedFifoMap` uses deterministic 32-bit `MapKey` hashing. Neither protects against hash flooding. For untrusted keys use `OrderedMap::new_by(hash, eq)` with a keyed hash such as SipHash, or apply external flood protection.

## Verification

- **Unit & Differential Tests**: 45 / 45 test groups pass (`pionc test --only-pkg packages/ordered_collections`), including signed cursor rollover, wrapped growth, nested visits, 12,000 mixed deque operations against an array, 50,000 FIFO rotations, weak-reference release, same-key reinsertion, FIFO callback order, stable filtering and slot reuse, colliding FIFO keys, ported Rust `lru` test cases, edge capacities (`cap <= 0`, `cap == 1`), `Int64::MAX` total-weight overflow protection, bucket size saturation and power-of-two stride tests, weight growth self-preservation, 100% hash collision & 5k bucket churn tests, and a 12,000-op randomized differential fuzz test against a naive reference oracle with per-step structural invariant verification.
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`146 B`, `sha256: 3142e38382a6db9a0bc618de5502d852252d4d69b6b1df3b4332fa5eacaa3338`).
- **Concurrency & Globals**: 0 mutable globals in `.pionsig`; 8-thread `packages/ordered_collections/thread_smoke` passes (`wrong=0`).
- **ELF DCE Probe**: OrderedMap-only `--release` binary has no `LruCache`, `Deque`, `FifoQueue` or `BoundedFifoMap` symbols. The entire 38,792-byte ELF matches the 0.4.2 build byte for byte.

## Benchmarks

### FIFO and deque in 0.4.3

Both queues store optional values in a fixed array with wrapping head and tail cursors. They share growth and filtering logic. A full FIFO map reuses the oldest node on a miss and keeps its position in the hash chain if the bucket is unchanged.

In the [51-round comparison](../../BENCHMARKS.md#ordered_collections-043--fifo-deque-and-eviction), FIFO, deque and map CPU speedups over 0.4.2 were 1.054×, 1.072× and 1.753×. The corresponding ratios against Rust were 0.502×, 0.517× and 1.274×.

### FIFO and deque vs Rust (0.4.0)

Run `sh packages/ordered_collections/bench/run_fifo_bench.sh`. Linux x86_64, pinned to one CPU, Pion `1c9c44f7` (ABI v0.44) and Rust 1.100.0, both release builds. Each workload uses one warmup and five interleaved rounds with byte-identical stdout verified by `scripts/bench_compare.py`.

The queue cases push and pop one million integers each with up to 4,096 live items. FIFO pops from the front. The deque alternates insertion ends and changes removal ends every two operations. Rust uses `VecDeque`. The map runs one million writes (25% updates) at a limit of 4,096 against Rust `HashMap` plus `VecDeque`. Checksums include all removals and the final contents in order.

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup vs Rust |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| fifo | `rust` | 7.023 | 5.393 | 7.142 | 3.51 | 2.18 MiB | 1.00x (baseline) |
| fifo | `pion` | 10.195 | 9.889 | 10.278 | 5.10 | 1.73 MiB | 0.69x |
| fifo | `compact` | 8.888 | 8.629 | 12.417 | 4.44 | 1.73 MiB | 0.79x |
| deque | `rust` | 7.667 | 5.798 | 7.771 | 3.83 | 2.12 MiB | 1.00x (baseline) |
| deque | `pion` | 9.946 | 9.811 | 10.222 | 4.97 | 1.72 MiB | 0.77x |
| map | `rust` | 25.793 | 25.458 | 27.920 | 25.79 | 2.32 MiB | 1.00x (baseline) |
| map | `pion` | 41.611 | 39.486 | 43.680 | 41.61 | 1.73 MiB | 0.62x |

`compact` is a benchmark-only Pion FIFO that copies live slots when the dead prefix reaches half the array. It took 12.8% less median time than the ring FIFO here. The 0.4.0 FIFO used the deque ring to avoid periodic copies at steady capacity and share one implementation. Rust had lower medians across all three workloads. The Pion implementations used less peak RSS in this run.

Verified stdout SHA-256 digests

- fifo `692b9b329d2d11afb08af23ac05fba96d3a27b0c93613096184c32244cac6283`
- deque `f718b13e4df739d1385753638b45a0a3183fe9cf188bec40dde851167db6121e`
- map `03e6c57e6ab47463642b12c915b9ca16b40e06b9ad849910cdb1d21b4c1cbd33`

### `LruCache[Int, Int]` vs Rust `lru` 0.12.5

Linux x86-64, CPU 2, `pionc` at `1c9c44f7`, release builds, capacity 4,096. The three-way comparison used one warmup and 15 interleaved rounds. Hot hits trailed Rust in both runs. Zipf churn was close to parity.

| Workload | 0.2.0 median | 0.3.0 median | Rust median | 0.3.0 vs Rust (15 / 5 rounds) |
| --- | ---: | ---: | ---: | ---: |
| Hot hit, 2M gets | 42.141 ms | 19.325 ms | 14.340 ms | 0.74× / 0.83× |
| Zipf churn, 1M lookups | 76.182 ms | 26.381 ms | 26.959 ms | 1.02× / 0.93× |
| Put + evict, 1M writes | 65.160 ms | 18.911 ms | 24.730 ms | 1.31× / 1.17× |

The byte-identical OrderedMap-only executables took 28.886 ms before and 31.619 ms after the update. See [full benchmark results](../../BENCHMARKS.md#ordered_collections-v030-lrucache-vs-rust-lru) for timings, RSS, stride comparisons and output SHA-256 values.
