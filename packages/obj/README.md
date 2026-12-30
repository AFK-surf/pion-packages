# obj

Pure Pion reader for Wavefront OBJ geometry and MTL material libraries. No C
code, no `World`, zero external package dependencies, works on Native and
Wasm32.

```toml
[dependencies]
obj = { path = "../obj" }   # or: pionc add obj --registry https://github.com/AFK-surf/pion-packages.git
```

```pion
import "obj"

fn load(bytes : Bytes, mtl_text : String) -> Result[Unit, obj::ObjError] {
  let scene = obj::parse_obj_bytes(bytes)?
  let meshes = scene.to_meshes()
  let lib = obj::parse_mtl(mtl_text)?
  for i in 0..<meshes.length() {
    let m = meshes[i]
    let _positions : Array[Float] = m.positions
    let _normals : Array[Float] = m.normals
    let _uvs : Array[Float] = m.uvs
    match m.material {
      Some(name) => {
        let _mat = lib.get(name)
      }
      None => ()
    }
  }
  Ok(())
}
```

## API

| Function | What it does |
| --- | --- |
| `parse_obj(text)` | Parses a Wavefront OBJ document into an `ObjScene`. |
| `parse_obj_bytes(bytes)` | Strips an optional UTF-8 BOM and parses the OBJ bytes. |
| `ObjScene::to_meshes()` | Expands each `ObjGroup` into non-indexed `ObjMesh` buffers (`positions`, `normals`, `uvs`, `colors`, `line_positions`, `line_colors`) ready for a renderer. |
| `parse_mtl(text)` | Parses a Wavefront MTL material library into an `MtlLibrary`. |
| `parse_mtl_bytes(bytes)` | Strips an optional UTF-8 BOM and parses the MTL bytes. |
| `MtlLibrary::get(name)` | Looks up a material by name (last definition wins). |
| `MtlTexture::option(name)` / `bump_multiplier()` | Reads map options such as `-bm`, `-o`, `-s`, `-clamp`. |

### Supported statements

- **OBJ**: `v` (`x y z`, `x y z w`, `x y z r g b`, `x y z w r g b`), `vt` (`u [v [w]]`),
  `vn` (`nx ny nz`), `f` (`v`, `v/vt`, `v//vn`, `v/vt/vn`, positive and negative
  relative indices, fan triangulation for N-gons), `l` (polylines with optional
  `v/vt`), `o`, `g`, `usemtl`, `mtllib`, `s` (smoothing groups), `#` comments,
  CRLF, UTF-8 BOM, and trailing `\` line continuations.
- **MTL**: `newmtl`, `Ka`, `Kd`, `Ks`, `Ke`, `Tf`, `Ns`, `Ni`, `d`, `Tr`,
  `illum`, `map_Ka`, `map_Kd`, `map_Ks`, `map_Ke`, `map_Ns`, `map_d`,
  `map_Bump` / `map_bump` / `bump`, `norm`, `disp`, and standard texture map
  options (`-bm`, `-o`, `-s`, `-t`, `-mm`, `-clamp`, `-blendu`, `-blendv`,
  `-boost`, `-imfchan`, `-texres`).

## Validation and safety

Every malformed input returns an `ObjError` with the 1-based line number;
nothing panics.

- Rejects index `0` and any positive or negative out-of-range vertex, texture
  coordinate, or normal index.
- Rejects faces with fewer than 3 corners, lines with fewer than 2 vertices,
  malformed numbers or non-finite floats, and MTL properties outside a `newmtl`.
- Enforces bounded element counts to prevent OOM on hostile inputs.

## Verification

- `src/obj_test.pion`: positive and negative indices, all four `f` corner
  forms, N-gon fan triangulation, line continuations, CRLF and UTF-8 BOM,
  vertex weights and vertex colors, multiple objects/groups/materials/smoothing
  groups, `l` polylines, and `to_meshes()` flattening with computed face normals
  for mixed-normal faces.
- `src/mtl_test.pion`: all scalar, color, and texture map directives, `d` / `Tr`
  precedence, `-bm` and multi-value map options, and paths with spaces.
- `src/robust_test.pion`: zero and out-of-range indices, truncated and
  corrupted lines, bad numbers, invalid syntax, and hostile inputs that never
  panic.
- `wasm_smoke`: identical stdout in native debug, native `--release`,
  `--target wasm32`, and `--target wasm32 --release`.
- `bench/run_bench.sh`: head-to-head against the Rust `tobj` crate (`4.0.3`,
  `--release`, `use_f64`); see [BENCHMARKS.md](../../BENCHMARKS.md#obj).
