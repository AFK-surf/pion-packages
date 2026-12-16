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
Arrays store little-endian 16-bit values and shift contiguous bytes on edits.
In 0.1.3 each array container owns its byte buffer and lookup caches
directly. Union merges from both ends into a fresh buffer, so either input
and the result can be edited independently.
Appending in order keeps an array through 4,096 entries. Inserting before
the end of an array with at least 512 entries can switch it to an 8 KiB
bitmap early to limit shifting. The portable format still uses an array
for non-run containers with at most 4,096 entries.
`run_optimize` compresses runs when they reduce serialized size. It also
compacts early promotions back into arrays when appropriate. This internal
compaction alone leaves the portable kind and return value unchanged.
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

Each `serialize()` computes the layout, allocates a fresh buffer and writes
all headers and payloads. It copies packed arrays directly and enumerates
set bits for small containers promoted early. It leaves the bitmap unchanged.
The [benchmark report](../../BENCHMARKS.md#roaring-bitmap) includes dataset
construction, peak memory and separate allocation counts for construction and union.

Run `sh packages/roaring/bench/run_bench.sh` from the repository root for the
Rust roaring 0.11.5 comparison. The script first compares full serialized
payloads and round-trips them through both implementations. Set
`ROARING_FIXTURES` to the upstream crate's `tests` directory to also
verify `bitmapwithruns.bin` and `bitmapwithoutruns.bin`.
Pass `--wire-only` to run just the format checks.
