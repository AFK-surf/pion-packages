# `ordered_collections` — Insertion-Order Preserving Collections, LRU Cache & Iterators

Zero-dependency, 100% pure-Pion, `World`-free collection and iterator package providing insertion-order preserving `OrderedMap[K, V]`, `OrderedSet[T]`, O(1) amortized access-order `LruCache[K, V]`, lazy `Iter[T]` / `Iter2[A, B]`, `Cell[T]`, `Hasher` / `xxh_string`, and sequence helpers (`arr_*`, `bytes_*`, `opt_map`, `result_map`).

## License

`MIT`

## Migration to 0.3.0

All 14 `LruCache` storage fields are now `priv mut`. All 25 public method signatures are unchanged. Code that read or wrote fields directly or constructed a struct literal must use `new` or `with_max_weight` and the accessors below.

## Public API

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

Integer keys retain the lowbias32 bucket hash. For strides 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048 and 4096, the 4,096-key test used 3,629, 3,645, 3,639, 3,609, 3,596, 3,620, 3,630, 3,642, 3,627, 3,622, 3,624, 3,619 and 3,634 buckets respectively. All exceeded the 3,200 minimum.

By default, `OrderedMap::new()` and `LruCache::new()` use deterministic 32-bit hashing (`MapKey`) so iteration order and bucket layout are reproducible for trusted keys. **It is not hash-flooding resistant**: when storing untrusted / attacker-controlled keys in `OrderedMap`, construct the map via `OrderedMap::new_by(hash, eq)` and supply a keyed hash function (e.g., SipHash or a secret-keyed PRF).

## Verification

- **Unit & Differential Tests**: 30 / 30 test groups pass (`pionc test --only-pkg packages/ordered_collections`), including ported Rust `lru` test cases, edge capacities (`cap <= 0`, `cap == 1`), `Int64::MAX` total-weight overflow protection, bucket size saturation and power-of-two stride tests, weight growth self-preservation, 100% hash collision & 5k bucket churn tests, and a 12,000-op randomized differential fuzz test against a naive reference oracle with per-step structural invariant verification.
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`110 B`, `sha256: f45a1c593b13dff846416f7eae5be9cc48af929bf41987b393f493d6e80d5aa3`).
- **Concurrency & Globals**: 0 mutable globals in `.pionsig`; 8-thread `packages/ordered_collections/thread_smoke` passes (`wrong=0`).
- **ELF DCE Probe**: OrderedMap-only `--release` binary has 0 `LruCache` symbols (`nm`) and `+0 B` `.text` (`17521 B` vs `17521 B`).

## Benchmarks

### `LruCache[Int, Int]` vs Rust `lru` 0.12.5

Linux x86-64, CPU 2, `pionc` at `1c9c44f7`, release builds, capacity 4,096. The three-way comparison used one warmup and 15 interleaved rounds. Hot hits trailed Rust in both runs. Zipf churn was close to parity.

| Workload | 0.2.0 median | 0.3.0 median | Rust median | 0.3.0 vs Rust (15 / 5 rounds) |
| --- | ---: | ---: | ---: | ---: |
| Hot hit, 2M gets | 42.141 ms | 19.325 ms | 14.340 ms | 0.74× / 0.83× |
| Zipf churn, 1M lookups | 76.182 ms | 26.381 ms | 26.959 ms | 1.02× / 0.93× |
| Put + evict, 1M writes | 65.160 ms | 18.911 ms | 24.730 ms | 1.31× / 1.17× |

The byte-identical OrderedMap-only executables took 28.886 ms before and 31.619 ms after the update. See [full benchmark results](../../BENCHMARKS.md#ordered_collections-v030-lrucache-vs-rust-lru) for timings, RSS, stride comparisons and output SHA-256 values.
