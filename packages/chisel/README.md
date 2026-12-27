# `chisel`

Pure-Pion, zero-`World`, Native + Wasm32 compatible 3D hard-surface modeling engine converged from MIT-licensed `zzj3720/chisel`.

## Capabilities

- **Geometry kernel** (`vec.pion`, `mesh.pion`, `bvh.pion`, `prim.pion`, `ops.pion`, `csg.pion`, `simplify.pion`, `uv.pion`): double-precision SoA triangle meshes, BVH acceleration, watertight primitives (`box`, `cyl`, `cone`, `sphere`, `torus`, `prism`, `extrude`, `revolve`), strict manifold CSG booleans (union/cut/intersect & batch slicing), polyhedral bevel/fillet, constant-thickness shell, crease-aware normals, box UVs, and coplanar Link-Condition simplification.
- **Topology & assembly inspection** (`inspect.pion`): watertightness, manifoldness, genus, signed volume/area, pairwise assembly contact graph (`INTERSECTING`, `CONTACT`, `NEAR_GAP`, `DISJOINT`), 3D clearance, and horizontal Z-section area.
- **Exporters** (`binbuf.pion`, `glb.pion`, `obj_stl.pion`): glTF 2.0 `.glb` (right-handed Y-up conversion preserving CCW winding, named multi-part nodes, local pivots, PBR metallic-roughness + emissive factors, UVs), Wavefront `.obj`, binary `.stl`, and 3D convex hull collider JSON.
- **Pure-CPU studio preview** (`raster.pion`): 4-view (`Quad`) and single-view (`Iso`/`Front`/`Back`/`Right`/`Left`/`Top`) software rasterizer encoded via sibling `png` (`{ path = "../png" }`, reusing `flate`). Rejects non-positive, overflowing, or oversized dimensions (`MAX_PREVIEW_DIM = 8192`, `MAX_PREVIEW_PIXELS = 16777216`, `Quad` requires `>= 2x2`) with `Err` rather than clamping, and clips corner labels to each viewport.
- **Chisel-Pipe DSL** (`lexer.pion`, `parser.pion`, `eval.pion`): declarative pipe syntax, list comprehensions, semantic edge/face selectors, queries, strict argument validation, isolated tool pivots, and transactional evaluation with snapshot rollback, checkpoints, and undo.

## Topology & Input Safety

- `Mesh::audit_topology()` detects boundary edges, non-manifold edges, non-manifold pinch vertices (`non_manifold_verts`), degenerate triangles, and out-of-bounds indices.
- `Mesh::add_tri()` ignores invalid indices; `Mesh::try_add_tri()` returns `Result[Unit, String]` for explicit error reporting.
- Strict CSG entries (`csg_bool`, `csg_bool_fast`, `csg_union`, `csg_cut`, `csg_intersect`, `csg_bool_batch`) compact unused vertices and enforce non-empty `is_watertight && is_manifold && is_positive_volume`.

## Dependencies

- `png = { path = "../png" }` (reuses the workspace RFC 2083 PNG + `flate` DEFLATE encoder; no duplicated Deflate implementation).
- `json = { path = "../json" }` (`dev-dependencies` only, used by strict GLB/collider JSON tests).

## Verification & Benchmarks

```sh
pionc fmt --check packages/chisel
pionc check --json packages/chisel
pionc test --json packages/chisel
pionc build --target wasm32 packages/chisel/wasm_smoke
PIONC=/path/to/pionc PYTHON=python3 sh packages/chisel/bench/run_bench.sh
```

See [`BENCHMARKS.md`](BENCHMARKS.md) for reproducible pure-Pion self-benchmark results (verified stdout SHA-256 across every round).

## License

MIT — see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
