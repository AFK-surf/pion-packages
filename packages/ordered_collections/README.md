# `ordered_collections` — Insertion-Order Preserving Collections, LRU Cache & Iterators

Zero-dependency, 100% pure-Pion, `World`-free collection and iterator package providing insertion-order preserving `OrderedMap[K, V]`, `OrderedSet[T]`, O(1) amortized access-order `LruCache[K, V]`, lazy `Iter[T]` / `Iter2[A, B]`, `Cell[T]`, `Hasher` / `xxh_string`, and sequence helpers (`arr_*`, `bytes_*`, `opt_map`, `result_map`).

## License

`MIT`

## Public API

- **`OrderedMap[K, V]`**: Insertion-order preserving hash map with `MapKey` trait, `new`, `new_by(hash, eq)`, `set`, `get`, `remove`, `contains`, `each`, `keys`, `values`, `length`, cursor accessors (`slot_len`, `slot_live`, `slot_key`, `slot_val` — callers must verify `slot_live(i)` before reading key/value, as `remove` clears dead slots immediately to release RC references), and lazy iterators (`ordered_map_iter2`, `ordered_map_iter_lazy`, `ordered_map_keys_iter`, `ordered_map_values_iter`). Internal storage fields (`keys_tbl`, `evals`) are implementation details and not part of the stability contract; use `values()` / `slot_live(i)` instead.
- **`OrderedSet[T]`**: Insertion-order preserving hash set (`add`, `remove`, `contains`, `each`, `length`, set operations).
- **`LruCache[K, V]`**: O(1) amortized access-order LRU cache backed by an intrusive doubly-linked node pool, free-slot list, and open-addressing hash index (`MapKey`).
  - **Constructors**:
    - `LruCache::new(cap : Int) -> LruCache[K, V]`: entry-count bounded (`cap <= 0` safely disables caching without panicking; insertions are ignored).
    - `LruCache::with_max_weight(max_weight : Int64, max_entries~ : Int = 0) -> LruCache[K, V]`: weight/byte bounded with optional `max_entries > 0` ceiling (`max_weight <= 0L` disables caching; negative weights are clamped to `0L`; single entries with `weight > max_weight` are rejected and drop any stale existing entry for that key; updating an existing key's weight never evicts the updated key itself; across both modes, writes whose resulting total weight would exceed `Int64::MAX` are rejected so `current_weight()` never overflows).
  - **Inspection & Mutation**: `len`, `cap`, `max_weight`, `current_weight`, `is_empty`, `clear`, `get`, `peek`, `contains`, `put`, `put_weighted`, `push`, `push_weighted`, `pop`, `pop_lru`, `peek_lru`, `peek_mru`, `promote`, `demote`, `resize`, `resize_weight`, `keys` (MRU → LRU), `to_array` (MRU → LRU).
  - **Dead-code elimination**: completely self-contained; downstream binaries referencing only `OrderedMap` / `OrderedSet` link **0 `LruCache` symbols** and incur **`+0 B` `.text`** overhead.
- **`Iter[T]` / `Iter2[A, B]`**: Lazy pull iterators (`map`, `filter`, `filter_map`, `flat_map`, `take`, `drop`, `zip`, `fold`, `any`, `all`, `find_first`, `collect`, `join`).
- **Sequence & Utility Helpers**: `arr_map`, `arr_mapi`, `arr_filter`, `arr_retain`, `arr_fold`, `arr_sort_by`, `arr_sort_by_key`, `arr_concat`, `bytes_*`, `Cell[T]`, `Hasher`, `xxh_string`.

## Hashing & Security Note

By default, `OrderedMap::new()` and `LruCache::new()` use deterministic 32-bit hashing (`MapKey`) so iteration order and bucket layout are reproducible for trusted keys. **It is not hash-flooding resistant**: when storing untrusted / attacker-controlled keys in `OrderedMap`, construct the map via `OrderedMap::new_by(hash, eq)` and supply a keyed hash function (e.g., SipHash or a secret-keyed PRF).

## Verification

- **Unit & Differential Tests**: 26 / 26 test groups pass (`pionc test --only-pkg packages/ordered_collections`), including ported Rust `lru` test cases, edge capacities (`cap <= 0`, `cap == 1`), `Int64::MAX` total-weight overflow protection, hash slot threshold overflow arithmetic tests, weight growth self-preservation, 100% hash collision & 5k tombstone churn tests, and a 12,000-op randomized differential fuzz test against a naive reference oracle with per-step structural invariant verification.
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`110 B`, `sha256: f45a1c593b13dff846416f7eae5be9cc48af929bf41987b393f493d6e80d5aa3`).
- **Concurrency & Globals**: 0 mutable globals in `.pionsig`; 8-thread `packages/ordered_collections/thread_smoke` passes (`wrong=0`).
- **ELF DCE Probe**: OrderedMap-only `--release` binary has 0 `LruCache` symbols (`nm`) and `+0 B` `.text` (`17156 B` vs `17156 B`).

## Benchmarks

### `LruCache[Int, Int]` vs Rust `lru` (`v0.12.5`, `--release`)

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.42, self-hosted)` (`--release`, `AFK-surf/pion@974cc451`) via `sh packages/ordered_collections/bench/run_lru_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, mandatory stdout SHA-256 verification):

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_lru`) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hot hit (`cap=4096`, 2M `get`) | `rust_lru` | **25.040** | 17.709 | 27.123 | 12.52 | 2.26 MiB | 1.00x (baseline) |
| Hot hit (`cap=4096`, 2M `get`) | `pion_lru` | 59.797 | 52.930 | 71.333 | 29.90 | **2.04 MiB** | 0.42x |
| Zipf churn (`cap=4096`, 1M `get`/`put`) | `rust_lru` | **31.800** | 28.319 | 34.642 | 31.80 | 2.57 MiB | 1.00x (baseline) |
| Zipf churn (`cap=4096`, 1M `get`/`put`) | `pion_lru` | 90.138 | 83.446 | 99.268 | 90.14 | **2.21 MiB** | 0.35x |
| `put`+evict (`cap=4096`, 1M `put`) | `rust_lru` | **27.488** | 21.934 | 39.533 | 27.49 | 2.52 MiB | 1.00x (baseline) |
| `put`+evict (`cap=4096`, 1M `put`) | `pion_lru` | 68.006 | 66.544 | 94.632 | 68.01 | **2.16 MiB** | 0.40x |

- Verified stdout SHA-256: Hot hit `23564bbbf89946f5...`, Zipf churn `728a85f39527b484...`, `put`+evict `4e7a19abb9f9eb2a...`.

### `OrderedMap` 100k insert + 100k lookup + 25k update + 25k remove + 10k reinsert + ordered iterate (260,000 ops)

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`), Node.js, and Python 3 via `sh packages/ordered_collections/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, 32-bit unsigned checksum with zero JS `BigInt`, mandatory stdout SHA-256 verification).

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `node_map`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_map` (V8 `Map`) | 1220.883 | 735.514 | 1658.507 | 4695.71 | 81.95 MiB | 1.00x (baseline) |
| `python_dict` (`dict`) | 673.992 | 529.080 | 1493.351 | 2592.28 | 23.87 MiB | 1.81x |
| `pion_ordered_map` | 320.557 | 216.937 | 453.953 | 1232.91 | 12.66 MiB | **3.81x** |

- Verified stdout SHA-256 (`72 B`): `7672f8f6c80e2db4276f103bc796007252ddd71558ebf3c20cb1eb86f4b665a1`
