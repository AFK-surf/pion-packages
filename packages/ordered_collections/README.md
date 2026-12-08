# `ordered_collections` — Insertion-Order Preserving Collections & Iterators

Zero-dependency, 100% pure-Pion, `World`-free collection and iterator package providing insertion-order preserving `OrderedMap[K, V]`, `OrderedSet[T]`, lazy `Iter[T]` / `Iter2[A, B]`, `Cell[T]`, `Hasher` / `xxh_string`, and sequence helpers (`arr_*`, `bytes_*`, `opt_map`, `result_map`).

## License

`MIT`

## Public API

- **`OrderedMap[K, V]`**: Insertion-order preserving hash map with `MapKey` trait, `new`, `new_by(hash, eq)`, `set`, `get`, `remove`, `contains`, `each`, `keys`, `values`, `length`, cursor accessors (`slot_len`, `slot_live`, `slot_key`, `slot_val` — callers must verify `slot_live(i)` before reading key/value, as `remove` clears dead slots immediately to release RC references), and lazy iterators (`ordered_map_iter2`, `ordered_map_iter_lazy`, `ordered_map_keys_iter`, `ordered_map_values_iter`). Internal storage fields (`keys_tbl`, `evals`) are implementation details and not part of the stability contract; use `values()` / `slot_live(i)` instead.
- **`OrderedSet[T]`**: Insertion-order preserving hash set (`add`, `remove`, `contains`, `each`, `length`, set operations).
- **`Iter[T]` / `Iter2[A, B]`**: Lazy pull iterators (`map`, `filter`, `filter_map`, `flat_map`, `take`, `drop`, `zip`, `fold`, `any`, `all`, `find_first`, `collect`, `join`).
- **Sequence & Utility Helpers**: `arr_map`, `arr_mapi`, `arr_filter`, `arr_retain`, `arr_fold`, `arr_sort_by`, `arr_sort_by_key`, `arr_concat`, `bytes_*`, `Cell[T]`, `Hasher`, `xxh_string`.

## Hashing & Security Note

By default, `OrderedMap::new()` uses deterministic 32-bit FNV-1a (with finalizer mixing for `String::key_hash`) so iteration order and bucket layout are reproducible for trusted keys. **It is not hash-flooding resistant**: when storing untrusted / attacker-controlled keys, construct the map via `OrderedMap::new_by(hash, eq)` and supply a keyed hash function (e.g., SipHash or a secret-keyed PRF).

## Verification

- **Unit tests**: 14 / 14 test groups pass (`pionc test --only-pkg packages/ordered_collections`).
- **4-Mode `wasm_smoke`**: Native debug, Native release, Wasm32 debug (Node + `pion_wasm_rt.mjs`), and Wasm32 release produce byte-identical stdout (`78 B`, `sha256: 4e47d545b233eb9cec462ab23ff0b7eee4766642f015798f3239d3fc781ae158`).

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41, self-hosted)` (`--release`, `AFK-surf/pion@7a164387`), Node.js, and Python 3 via `sh packages/ordered_collections/bench/run_bench.sh` (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, 32-bit unsigned checksum with zero JS `BigInt`, mandatory stdout SHA-256 verification).

### Workload: `OrderedMap` 100k insert + 100k lookup + 25k update + 25k remove + 10k reinsert + ordered iterate (260,000 ops)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `node_map`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_map` (V8 `Map`) | 1220.883 | 735.514 | 1658.507 | 4695.71 | 81.95 MiB | 1.00x (baseline) |
| `python_dict` (`dict`) | 673.992 | 529.080 | 1493.351 | 2592.28 | 23.87 MiB | 1.81x |
| `pion_ordered_map` | 320.557 | 216.937 | 453.953 | 1232.91 | 12.66 MiB | **3.81x** |

- Verified stdout SHA-256 (`72 B`): `7672f8f6c80e2db4276f103bc796007252ddd71558ebf3c20cb1eb86f4b665a1`
