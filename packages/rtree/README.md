# `rtree`

Pure-Pion, zero-`World`, Wasm32-compatible dynamic 2D spatial R-tree index (`v0.1.0`, MIT).

## Features

- `Rect`: 2D axis-aligned bounding box (`new`, `from_xywh`, `is_valid`, `intersects`, `contains_point`, `contains_rect`, `union`, `area`, `perimeter`, `min_distance_sq`, `center_x`, `center_y`) with NaN/Inf, inverted-bound, and `±1e100` overflow-safe coordinate validation.
- `RTree`: height-balanced binary R-tree stored in a cycle-free arena (`insert`, `remove`, `update`, `bulk_load` via Sort-Tile-Recursive packing, `visit_rect`, `query_rect`, `query_rect_unsorted`, `hit_test`, `nearest`, `k_nearest`, `root_bounds`, `len`, `is_empty`, `contains`, `bounds_of`, `clear`).
- Deterministic tie-breaking: `query_rect` and `hit_test` return ids in lexicographic order; `nearest` and `k_nearest` break equal-distance ties lexicographically by id.

## Usage

```pion
import "rtree"

let tree = rtree::RTree::bulk_load([
  ("a", rtree::Rect::from_xywh(0.0, 0.0, 20.0, 10.0)),
  ("b", rtree::Rect::from_xywh(15.0, 5.0, 30.0, 20.0)),
])
let hits = tree.query_rect(rtree::Rect::from_xywh(10.0, 0.0, 10.0, 10.0))
let closest = tree.k_nearest(12.0, 4.0, 2)
```

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` vs upstream npm `rbush@4.0.1` (Node.js `v24.22.1`) via `sh packages/rtree/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `30641de69f4de9eb...` verified identical including FNV-1a over all sorted hit IDs).

| Implementation | Workload | Median | Min | P95 | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `npm_rbush` (`rbush@4.0.1`) | STR `bulk_load(10k)` + 2,000 sorted `query_rect` | 77.160 ms | 72.975 ms | 109.495 ms | 6,430.02 | 64.29 MiB | 1.00x |
| `pion_native` | STR `bulk_load(10k)` + 2,000 sorted `query_rect` | **26.563 ms** | 24.534 ms | 35.139 ms | **2,213.60** | **6.54 MiB** | **2.90x** |
