# `rough`

Pure-Pion, zero-`World`, Wasm32-compatible deterministic hand-drawn sketch geometry generator (`v0.1.0`, MIT), inspired by Rough.js and decoupled from any renderer.

## Features

- Pure geometric generators returning `RoughGeometry { fills, strokes }` (flat `[x0, y0, ...]` contours with closed flags):
  - `line`, `rectangle`, `diamond`, `ellipse`, `circle`, `arc`, `polygon`, `polyline`, `arrow`, `freedraw`.
- Fill styles (`None`, `Solid`, `Hachure`, `CrossHatch` supporting both convex and concave polygons), curve styles (`Straight`, `Elbow`, `Curved`), arrowhead styles (`None`, `Arrow`, `Bar`, `Dot`, `Triangle`), rounded corners, and simplified LOD mode (`detailed: false`).
- Polyline utilities: `simplify_polyline` (Douglas-Peucker), `smooth_polyline` (Catmull-Rom, `steps` clamped to `[1, 64]`), `linear_path`, `linear_midpoints`, `hachure_gap`.
- Cross-target bit-identical output across Native and Wasm32 (zero `libm` trig dependency, seeded LCG PRNG, NaN/Inf/huge-coordinate/huge-angle safe).

## Usage

```pion
import "rough"

let opts = rough::RoughOptions::{
  ..rough::RoughOptions::artist(42U, 2.5),
  fill_style: rough::FillStyle::CrossHatch,
}
let geom = rough::rectangle(0.0, 0.0, 120.0, 80.0, opts)
let all_contours = geom.contours()
```

## Benchmarks

Measured on `Linux x86_64` with `pionc 0.1.0 (amd64_sysv, abi pionc-v0.41)` `--release` vs a **same-algorithm JS port baseline** (`bench/ref.mjs`, Node.js `v24.22.1`; not upstream `rough.js`, which uses a different PRNG and curve formulation) via `sh packages/rough/bench/run_bench.sh` (`--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 `fc7b5c5cfb640f5c...` verified identical).

| Implementation | Workload | Median | Min | P95 | ns/op | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node_ref` (同算法 JS 移植基线) | 3,000 shapes (1k CrossHatch rect + 1k Hachure ellipse + 1k curved arrow) | 108.374 ms | 94.133 ms | 149.423 ms | 36,124.50 | 65.37 MiB | 1.00x |
| `pion_native` | 3,000 shapes (1k CrossHatch rect + 1k Hachure ellipse + 1k curved arrow) | **10.258 ms** | 9.366 ms | 15.430 ms | **3,419.45** | **1.96 MiB** | **10.56x** |
