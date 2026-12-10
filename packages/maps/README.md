# maps

Helpers for the built-in `Map[K, V]`, modelled on Go's `maps`. Pure Pion, no
`World`, Wasm32-compatible; depends only on [`slices`](../slices) (for
`slices::Ord`).

```sh
pionc add maps --registry https://github.com/AFK-surf/pion-packages.git
```

## Rules that hold for every function

- **Deterministic order.** The built-in `Map::keys()` order is unspecified and
  changes between runs of the same program. `sorted_keys` and `entries` sort by
  key with `slices::Ord`; `invert` resolves value collisions by keeping the
  **smallest** key. `values` keeps the built-in order and says so.
- **Three functions mutate their first argument**: `extend` and `retain` (Go
  `Copy` / `DeleteFunc`, Rust `extend` / `retain`), and `get_or_insert_with`,
  which inserts the key when it is absent (Rust `entry().or_insert_with`).
  Every other function leaves its inputs alone; those returning a map return a
  new one.
- **Overwrite order.** `merge(a, b)`: `b` wins; `from_entries`: the later pair
  wins (Go `maps.Collect`, Rust `collect`); `merge_with` calls `f(k, a[k], b[k])`
  for shared keys.
- `get_or` never inserts; `get_or_insert_with` calls its factory at most once.

## API

| Function | Go / Rust equivalent |
| --- | --- |
| `values(m)` | Go `maps.Values` |
| `sorted_keys(m)` | Go `slices.Sorted(maps.Keys(m))`; Rust `BTreeMap::keys` |
| `entries(m) -> Array[(K, V)]` (by key) | Go `slices.Sorted` + `maps.All`; Rust `BTreeMap::iter` |
| `get_or(m, k, default)` | Rust `get(k).copied().unwrap_or(default)` |
| `get_or_insert_with(m, k, f)` | Rust `entry(k).or_insert_with(f)` |
| `map_values(m, f)` | — |
| `filter(m, p)` / `retain(m, p)` | Go `DeleteFunc` (negated); Rust `retain` |
| `merge(a, b)`, `merge_with(a, b, f)`, `extend(dst, src)` | Go `maps.Copy`; Rust `extend` |
| `invert(m)` | — |
| `from_entries(pairs)` | Go `maps.Collect`; Rust `collect` |
| `equal(a, b)`, `equal_by(a, b, eq)` | Go `maps.Equal` / `EqualFunc` |

## Built-in or `maps`?

| To do this | Use |
| --- | --- |
| Get, set, remove, contains, length, keys, copy, clear | built-in `Map` methods (`get` returns `Option`) |
| Keys or entries in a stable order | `maps::sorted_keys`, `maps::entries` |
| Value or a default; insert-if-absent | `maps::get_or`, `maps::get_or_insert_with` |
| Combine, select, transform, invert | `maps::merge` / `merge_with` / `extend`, `filter` / `retain`, `map_values`, `invert` |
| Build from pairs, compare | `maps::from_entries`, `maps::equal` / `equal_by` |

## Tests

`pionc test packages/maps`: 11 tests, all passing on Native and on Wasm32.
`src/go_maps_test.pion` ports Go 1.27.3 `src/maps/maps_test.go` (`TestEqual`,
`TestEqualFunc` including the NaN and `equalIntStr` cases, `TestClone`, `TestCopy`,
`TestDeleteFunc`); `src/maps_test.pion` covers the functions Go lacks, the
deterministic order of `entries` over 500 keys, the factory being called once,
collisions in `invert`, overwrite order in `from_entries` / `merge`, and (`mutation_contract`) that exactly `extend`, `retain` and `get_or_insert_with` change their argument.
Red → Green: committed first against stub bodies (0 / 10 passing), then
implemented.

`wasm_smoke/` also compiles and runs the CLI example from the
[`strs` README](../strs/README.md#example-the-helpers-a-real-cli-used-to-hand-write);
its output is byte-identical in Native debug / release and Wasm32 debug /
release (`216 B`, `sha256 2f855a71a3a45d39d602c2d744fca80ffb532bf0c2175df8a69e6bea2bd3c783`).

## Benchmarks

`sh packages/maps/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, Go 1.27.3,
Rust 1.100.0 `--release` LTO, `pionc` from `AFK-surf/pion@c741962` `--release`;
same LCG inputs, 1 warm-up, 5 interleaved rounds, stdout SHA-256 identical):

| Workload | Go (ms) | Rust (ms) | Pion (ms) | Pion vs Go | Pion vs Rust | Peak RSS Go / Rust / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `entries` of a 100k `String`-keyed map (build + sort by key), ×5 | 134.8 | **62.8** | 278.3 | 0.48× | 0.23× | 29.11 / 16.03 / 27.98 MiB |
| word count with `get_or` + `set`, 1M words over 5k keys, ×5 | 174.5 | 208.0 | **164.1** | **1.06×** | **1.27×** | 11.19 / 3.25 / 2.67 MiB |

`entries` is behind both: the generic merge sort moves `String` references and
the profile shows reference-count increments and decrements as the largest
cost; Go and Rust sort without reference counting. The built-in
`Array[String]::sort()` avoids that, but a generic function cannot pick it.
