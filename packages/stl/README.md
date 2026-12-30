# stl

Pure Pion reader and writer for binary and ASCII STL meshes. No C code, no
`World`, zero external package dependencies, works on Native and Wasm32.

```toml
[dependencies]
stl = { path = "../stl" }   # or: pionc add stl --registry https://github.com/AFK-surf/pion-packages.git
```

```pion
import "stl"

fn load(bytes : Bytes) -> Result[Unit, stl::StlError] {
  let mesh = stl::parse_stl(bytes)?
  let buffers = mesh.to_buffers(true)    // compute unit face normals when stored normal is zero
  let _positions : Array[Float] = buffers.positions
  let _normals : Array[Float] = buffers.normals
  let _roundtrip : Bytes = stl::encode_stl_binary(mesh)
  Ok(())
}
```

## API

| Function | What it does |
| --- | --- |
| `parse_stl(bytes)` | Auto-detects binary vs ASCII STL and parses into an `StlMesh`. |
| `detect(bytes)` | Reports `StlFormat::Binary` or `StlFormat::Ascii` using the same rule as `parse_stl`. |
| `parse_stl_binary(bytes)` | Strictly parses an 80-byte header + `u32` count + 50-byte triangles. |
| `parse_stl_ascii(text)` | Parses one or more `solid ... endsolid` ASCII STL blocks. |
| `encode_stl_binary(mesh)` | Encodes an `StlMesh` into binary STL bytes (80-byte header, LE floats, u16 attributes). |
| `encode_stl_ascii(mesh)` | Encodes an `StlMesh` into ASCII STL text. |
| `StlMesh::to_buffers(compute_missing_normals)` | Expands vertices and per-vertex normals (9 floats per triangle) into `StlBuffers`, optionally computing unit face normals from winding when stored normals are zero or non-finite. |

## Binary vs ASCII detection

Many valid binary STL files begin with `"solid "` in their 80-byte header.
`detect` and `parse_stl` check `len >= 84` and `84 + triangle_count * 50 == len`
in 64-bit arithmetic first: an exact binary size match is parsed as binary even
when the header starts with `"solid "`, unless the entire input is printable
text and parses cleanly as ASCII STL.

## Validation and safety

Every malformed input returns an `StlError`; nothing panics.

- Binary: rejects inputs shorter than 84 bytes, declared counts whose
  `84 + count * 50` overflows or does not match the input length, and counts
  exceeding the triangle cap.
- ASCII: rejects missing or mismatched keywords (`solid`, `facet normal`,
  `outer loop`, `vertex` x 3, `endloop`, `endfacet`, `endsolid`), invalid or
  non-finite floats, and truncated solids.

## Verification

- `src/stl_test.pion`: binary and ASCII parsing, binary files whose 80-byte
  header starts with `"solid "`, scientific notation, multi-solid ASCII files,
  binary and ASCII encode round-trips, `to_buffers` normal computation, and
  truncated / overflowing / corrupted inputs that never panic.
- `wasm_smoke`: identical stdout in native debug, native `--release`,
  `--target wasm32`, and `--target wasm32 --release`.
- `bench/run_bench.sh`: head-to-head against the Rust `stl_io` crate (`0.8.6`,
  `--release`) on both binary and ASCII grids; see
  [BENCHMARKS.md](../../BENCHMARKS.md#stl).
