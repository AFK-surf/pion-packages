# roaring

A pure Pion Roaring bitmap for unsigned 32-bit integers. The library has no
package dependencies and needs no `World`. It supports Native and Wasm32.

```pion
import "roaring"

let bitmap = roaring::RoaringBitmap::new()
let _ = bitmap.insert(42U)
let _ = bitmap.insert_range(65_536U, 130_000U)
let portable = bitmap.serialize()
let decoded = roaring::RoaringBitmap::deserialize(portable)
```

Values are partitioned by their high 16 bits. A container stores low values in
a sorted array, a 1,024-word bitmap, or a run-length encoded array of ranges.
Point edits switch array and bitmap representations at 4,096 values.
`run_optimize` compresses runs when they reduce serialized size.
`remove_run_compression` converts run containers to arrays or bitmaps.

- `from_sorted` builds from strictly increasing values. `from_array` also accepts arbitrary order and duplicates.
- Ranges are inclusive. `rank(value)` counts entries less than or equal to
  `value`. `select(index)` uses zero-based indexes.
- `to_array` materializes the sorted contents. `each` walks those values
  without materializing the set.
- `union`, `intersection`, `difference` and `symmetric_difference` return
  independent bitmaps. Their `_len` forms count without allocating output
  containers. Use `copy` to make an independent copy before mutating.
- To work in parallel, share serialized `ImmBytes` and deserialize a separate
  bitmap per thread.

The codec follows the [Roaring portable format](https://github.com/RoaringBitmap/RoaringFormatSpec)
and supports both cookies, including mixed container types.
`deserialize` checks keys, offsets, cardinalities, payload bounds and
trailing bytes, returning `RoaringError` on malformed data.

Run `sh packages/roaring/bench/run_bench.sh` from the repository root for the
Rust roaring 0.11.5 comparison. The script first compares full serialized
payloads and round-trips them through both implementations. Set
`ROARING_FIXTURES` to the upstream crate's `tests` directory to also
verify `bitmapwithruns.bin` and `bitmapwithoutruns.bin`.
Pass `--wire-only` to run just the format checks.
