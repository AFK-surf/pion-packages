# slices

Generic helpers for the built-in `Array[T]`, modelled on Go's `slices` and Rust's
slice and iterator methods. Pure Pion, no dependencies, no `World`,
Wasm32-compatible.

```sh
pionc add slices --registry https://github.com/AFK-surf/pion-packages.git
```

## Rules that hold for every function

- **Ranges and sizes are clamped, never panic.** `from` / `to` are clamped to
  `[0, length()]`; `from >= to`, `take(a, n <= 0)`, `chunks(a, n <= 0)` and
  `windows(a, n <= 0 or > length())` give `[]`; `get(a, i)` out of range is
  `None`. Go panics in these cases.
- **Lookups return `Option`** (like the built-in `Array::index_of`); `min` / `max`
  of `[]` is `None` (Go panics). `binary_search` returns `Ok(index)` or
  `Err(insertion point)` (Rust); Go's `(pos, found)` is the same index.
- **Only reordering functions mutate.** `sort`, `sort_by`, `sort_by_key`,
  `sort_unstable`, `sort_unstable_by`, `dedup`, and `dedup_by` work in place,
  like the built-in `sort` / `reverse`, Rust's `sort*` / `dedup*` and Go's
  `Sort*` / `Compact*`. Other functions leave their arguments alone. The pieces
  returned by `slice`, `chunks`, `windows` and `group_by` are copies.
- **Ties pick the first element**: `min*`, `max*`, `find`, `position` and
  `binary_search` (leftmost match) return the earliest candidate, as Go does.
  Rust's `max_by` / `max_by_key` return the last; Rust's `binary_search` may
  return any match.
- **Comparators** return a negative number, 0 or a positive number.
  `sort`, `sort_by`, and `sort_by_key` preserve the order of ties and take
  O(n log n) comparisons and O(n) scratch in the worst case. `sort` partitions
  into a single reusable buffer and falls back to merge sort at its depth
  limit. For already sorted and strictly descending inputs, `sort` needs
  no scratch.
- **Sizes that could overflow `Int`** are checked: `sum(Array[Int])` returns
  `Int64` and cannot overflow; `sum_int64` wraps (Go); `repeat` panics with a
  message when the result would exceed 2^31 - 1 elements (Go panics too), and
  so do `concat` and `flat_map`; sort and search index arithmetic is written so
  it cannot wrap even for arrays near 2^31 elements.

## Ordering: `slices::Ord`

Pion has a built-in `Eq` bound but no ordering bound, so this package declares
one:

```pion
pub trait Ord {
  cmp(self : Self, other : Self) -> Int   // -1, 0 or 1
}
```

It is implemented for `Int`, `Int64`, `UInt`, `UInt64` (unsigned), `Byte`,
`Char`, `Bool` (`false < true`), `String` (byte-wise, like `<`), and for `Double` /
`Float` as IEEE 754 `totalOrder` (Rust `total_cmp`: `-NaN < -inf < … < -0.0 <
+0.0 < … < +inf < +NaN`), so `NaN` has a place and sorting floats is sound. Go's
`slices.Min` / `Max` propagate `NaN` instead. Your own types opt in with
`impl slices::Ord for T { fn cmp(self : T, other : T) -> Int { ... } }`.

## API

| Function | Go / Rust equivalent |
| --- | --- |
| `slice(a, from, to)` | Go `a[from:to]`; Rust `a.get(from..to)` |
| `take(a, n)`, `skip(a, n)`, `tail(a)`, `take_last(a, n)`, `skip_last(a, n)` | Rust `iter().take/skip`, `split_first().1`; `tail(a) == skip(a, 1)` |
| `first(a)`, `last(a)`, `get(a, i)` | Rust `first` / `last` / `get` |
| `map(a, f)`, `map_indexed(a, f)` | Rust `iter().map`, `enumerate().map` |
| `filter(a, p)`, `filter_map(a, f)`, `flat_map(a, f)` | Rust `filter` / `filter_map` / `flat_map` |
| `fold(a, init, f)` | Rust `fold` |
| `any(a, p)`, `all(a, p)`, `count_by(a, p)` | Rust `any` / `all` / `filter().count()` |
| `find(a, p)`, `position(a, p)`, `rposition(a, p)`, `contains_by(a, p)` | Rust `find` / `position` / `rposition`; Go `IndexFunc` / `ContainsFunc` |
| `sort(a)`, `sort_by(a, cmp)`, `sort_by_key(a, key)` | Go `SortStableFunc`; Rust `sort` / `sort_by` / `sort_by_key` |
| `sort_unstable(a)`, `sort_unstable_by(a, cmp)` | Go `Sort` / `SortFunc`; Rust `sort_unstable` / `sort_unstable_by` |
| `is_sorted(a)`, `is_sorted_by(a, cmp)` | Go `IsSorted` / `IsSortedFunc`; Rust `is_sorted` / `is_sorted_by` |
| `binary_search(a, x)`, `binary_search_by(a, f)` | Rust `binary_search` / `binary_search_by`; Go `BinarySearch` / `BinarySearchFunc` |
| `dedup(a)`, `dedup_by(a, same)` | Rust `dedup` / `dedup_by`; Go `Compact` / `CompactFunc` |
| `chunks(a, n)`, `windows(a, n)` | Rust `chunks` / `windows`; Go `Chunk` |
| `zip(a, b)`, `unzip(pairs)` | Rust `zip` / `unzip` |
| `partition(a, p)` | Rust `partition` |
| `group_by(a, same)` | Rust `chunk_by` (adjacent runs, not SQL `GROUP BY`) |
| `min(a)`, `max(a)`, `min_by(a, cmp)`, `max_by(a, cmp)`, `min_by_key(a, key)`, `max_by_key(a, key)` | Go `Min` / `Max` / `MinFunc` / `MaxFunc`; Rust `min*` / `max*` |
| `sum(a : Array[Int]) -> Int64`, `sum_int64(a)`, `sum_double(a)` | Rust `sum` |
| `concat(aa)` | Go `Concat`; Rust `concat` |
| `equal(a, b)`, `equal_by(a, b, eq)` | Go `Equal` / `EqualFunc` |
| `repeat(a, n)` | Go `Repeat`; Rust `repeat` |

## Built-in or `slices`?

| To do this | Use |
| --- | --- |
| Length, push, pop, insert, remove, swap, truncate, clear | built-in `Array` methods |
| Membership / first index of a value | built-in `contains` / `index_of`; by predicate: `slices::contains_by` / `position` |
| Join strings, reverse in place, copy, append another array | built-in `join`, `reverse`, `copy`, `extend` |
| Sort `Array[Int]` / `Array[String]` ascending | built-in `sort()`; other element types, a comparator or a key: `slices::sort` / `sort_by` / `sort_by_key` |
| Compare two arrays | `a == b` (built-in, `Eq` elements); with a custom equality: `slices::equal_by` |
| Sub-range, the arguments from the n-th on | `slices::slice`, `slices::skip(args, n)` |
| Transform, select, reduce | `slices::map` / `filter` / `filter_map` / `flat_map` / `fold` |
| Sorted lookup, de-duplicate, group, chunk | `slices::binary_search`, `dedup`, `group_by`, `chunks` / `windows` |

See [`strs`](../strs/README.md#example-the-helpers-a-real-cli-used-to-hand-write)
for a CLI rewritten with `strs`, `slices` and `maps`.

## Tests

Run `pionc test packages/slices` and `pionc test --target wasm32 packages/slices`.

| File | Source | What |
| --- | --- | --- |
| `src/go_slices_test.pion` | Go 1.27.3 `src/slices/slices_test.go` (`equalIntTests`, `TestEqualFunc`, `equalFloatTests`, `indexTests` via `IndexFunc`, `TestContainsFunc`, `compactTests`, `TestConcat`, `TestRepeat`), `sort_test.go` (`ints` / `float64s` / `strs`, `TestSortLarge_Random`, `TestStability` with n = 100,000, `TestMinMax`, `TestMinMaxNaNs`, `TestMinMaxPanics`, `TestBinarySearch`, `TestBinarySearchInts`) and `iter_test.go` (`TestChunk`, `TestChunkPanics`) | Go's panics become `None` / `[]`; NaN `Min`/`Max` follow the total order (noted in the test) |
| `src/rust_doc_test.pion` | Rust standard library documentation for `chunks`, `windows`, `dedup`, `dedup_by`, `partition`, `chunk_by`, `binary_search`, `binary_search_by`, `sort_by_key`, `sort_by`, `sort`, `is_sorted`, `map`, `filter`, `filter_map`, `flat_map`, `fold`, `any`, `all`, `position`, `rposition`, `find`, `zip`, `unzip`, `concat`, `sum`, `repeat`, `take`, `skip`, `first`, `last`, `get`, `max_by_key`, `min_by_key`, `max_by`, `min_by` | |
| `src/sort_stable_test.pion` | Local | Key-only records, object identity, exhaustive small inputs and forced fallback on subranges |
| `src/edge_test.pion` | — | `Int` minimum/maximum for every range and size argument, `sum` across the `Int` limit, `sum_int64` wrap-around, total order including both NaN signs and `-0.0`, unsigned `cmp`, inputs left unchanged, stability of `sort_by_key`, an exhaustive `binary_search` check of all 120 sorted arrays of length 0–7 over three values against a linear lower bound, and every `Int` parameter fed `Int` minimum, maximum and -1 |

Red → Green: the tests were committed first against stub bodies, where all 26
then-existing tests failed; the implementation then made them pass.

`wasm_smoke/` output is byte-identical in Native debug / release and Wasm32
debug / release (`309 B`, `sha256 27f3bc60067cbbec3d99702331eda4e724a9c0fbc7ec65162b1ca8935cb1e427`).

## Benchmarks

`sh packages/slices/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, Go 1.27.3,
Rust 1.100.0 `--release` LTO, `pionc` from `AFK-surf/pion@c741962` `--release`, re-run after the review fixes with a 1-minute load average of 9–13 on 18 cores;
inputs from the same LCG in every language, 1 warm-up, 5 interleaved rounds,
stdout SHA-256 identical across all three):

| Workload | Go (ms) | Rust (ms) | Pion (ms) | Pion vs Go | Pion vs Rust | Peak RSS Go / Rust / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `sort_by` 200k `(key, idx)` records with a closure, ×5 | 183.3 | **22.8** | 89.3 | **2.05×** | 0.26× | 16.80 / 5.12 / 7.09 MiB |
| `map` then `filter` over 1M `Int`, ×10 | 42.5 | **14.3** | 93.9 | 0.45× | 0.15× | 66.20 / 9.59 / 13.69 MiB |
| `dedup` 1M sorted `Int` with runs, ×10 | 70.3 | **53.0** | 71.0 | 0.99× | 0.75× | 32.73 / 7.95 / 9.88 MiB |
| `binary_search` 1M lookups in 250k `Int`, ×10 | 951.9 | **174.9** | 616.0 | **1.55×** | 0.28× | 15.52 / 2.89 / 4.00 MiB |

Pion is behind Rust on every workload and behind Go on `map` + `filter` (and on
`dedup` by 0.99×). The `map` + `filter` profile shows two allocations per round
and the time in the per-element loop (`map` 31.5 % of samples) and in the
closures (23 %), which Pion calls indirectly where Go and Rust inline them.
