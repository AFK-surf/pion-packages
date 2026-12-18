# gltf

Pure Pion reader for [glTF 2.0](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html)
assets: `.gltf` JSON and `.glb` binary containers, the full core data model, and
typed accessor decoding for renderers and loaders. No C code, no `World`, works
on Native and Wasm32. JSON and base64 come from the sibling `json` and `base64`
packages.

```toml
[dependencies]
gltf = { path = "../gltf" }   # or: pionc add gltf --registry https://github.com/AFK-surf/pion-packages.git
```

```pion
import "gltf"

fn load(bytes : Bytes) -> Result[Unit, gltf::GltfError] {
  let asset = gltf::parse(bytes)?                      // .glb or .gltf, data: URIs decoded
  let prim = asset.document.meshes[0].primitives[0]
  match prim.attribute("POSITION") {
    Some(a) => {
      let xyz : Array[Float] = gltf::read_accessor_f32(asset, a)?
      ...
    }
    None => ()
  }
  match prim.indices {
    Some(i) => {
      let idx : Array[Int] = gltf::read_accessor_u32(asset, i)?
      ...
    }
    None => ()
  }
  let (png, mime) = gltf::resolve_image_bytes(asset, 0)?
  Ok(())
}
```

## API

| Function | What it does |
| --- | --- |
| `parse(bytes)` | Detects GLB by its magic (otherwise UTF-8 JSON, BOM skipped), validates the document, rejects unsupported `extensionsRequired`, attaches the GLB `BIN` chunk and decodes `data:` buffers. External buffer URIs stay `None`. |
| `parse_glb(bytes)` | Splits a GLB into `GlbContainer { version, length, json, bin }`. |
| `parse_gltf_json(text)` / `parse_gltf_json_bytes(bytes)` | JSON to a validated `GltfDocument`, without loading any buffer. |
| `resolve(doc, bin)` | Attaches buffers to a document (what `parse` does after parsing). |
| `GltfAsset::with_buffer(i, bytes)` | Supplies an external buffer the caller loaded. |
| `read_accessor_f32(asset, i)` | `count * components` floats: any component type, `byteStride`, `normalized` integers, matrix column padding, sparse substitution. |
| `read_accessor_u32(asset, i)` | Raw unsigned integers (UNSIGNED_BYTE / SHORT / INT) for indices and `JOINTS_n`. |
| `resolve_image_bytes(asset, i)` | `(bytes, mime)` from a buffer view or `data:` URI; `Err(ExternalUri(uri))` otherwise. |
| `decode_data_uri(uri)` | `(media type, bytes)` of a base64 `data:` URI. |

`GltfDocument` holds `asset`, `scene`, `scenes`, `nodes` (TRS with defaults or a
16-value `matrix`, children, mesh, skin, camera, weights), `meshes` and
`primitives` (attributes, indices, material, `mode`, morph `targets`),
`accessors` (with `sparse`, `min` / `max`), `buffer_views`, `buffers`,
`materials` (metallic-roughness, normal / occlusion / emissive textures,
`alphaMode`, `alphaCutoff`, `doubleSided`, `KHR_texture_transform` on every
texture reference, `KHR_materials_unlit`), `textures`, `images`, `samplers`,
`cameras`, `skins`, `animations`, `extensions_used` / `extensions_required`,
and `raw`, the whole JSON tree for `extras` and other extensions.

Draco, meshopt and KTX2 / Basis compression are not decoded; a document that
requires them is rejected by `parse` (`parse_gltf_json` still reads it).
`KHR_mesh_quantization` is accepted: it only allows the integer attribute
types that `read_accessor_f32` decodes anyway.

## Validation and safety

Every malformed input returns a `GltfError`; nothing panics.

- GLB: 12-byte header with magic `glTF`, version 2 and a length equal to the
  input; every chunk inside the file with a length that is a multiple of 4; JSON
  first, at most one `BIN` chunk and only as the second chunk; unknown chunk
  types skipped.
- Properties are type-checked (a present property of the wrong JSON type is an
  error, never silently defaulted); enumerations (`componentType`, `type`,
  `mode`, `alphaMode`, `interpolation`, camera type) are checked; integers must
  be in `[0, 2^31 - 1]`.
- Every index (scene, node, mesh, accessor, buffer view, buffer, material,
  texture, image, sampler, camera, skin, animation sampler) is range-checked
  when the document is parsed, and the node hierarchy must be a forest (no node
  with two parents, no cycles).
- Buffer views must end inside their buffer; attached buffers must hold their
  declared `byteLength`. Accessor reads check
  `byteOffset + stride * (count - 1) + elementSize <= byteLength` in 64-bit
  arithmetic before reading or allocating, reject a stride below the element
  size, and check sparse indices (strictly increasing, below `count`) and value
  ranges. Accessors without a buffer view are capped at 64 Mi components.

## Verification

- `src/conformance_test.pion`: ten Khronos sample models (Triangle,
  TriangleWithoutIndices, Box, BoxInterleaved, SimpleSparseAccessor, SimpleSkin,
  AnimatedTriangle, SimpleMorph, Cameras, UnlitTest); every accessor's decoded
  floats match an independent Python reader (FNV-1a digest).
- `src/synthetic_test.pion`: a PBR GLB with every material slot and
  `KHR_texture_transform`, normalized UNSIGNED_BYTE / UNSIGNED_SHORT colors and
  UVs, normalized BYTE / SHORT clamping, interleaved mixed-type vertices, MAT2 /
  MAT3 column padding, UNSIGNED_INT range, sparse accessors without a buffer
  view, images from buffer views / `data:` URIs / external URIs, external
  buffers supplied later, and defaults.
- `src/robust_test.pion`: bad magic and versions, header and chunk length
  errors, every truncation of `Box.glb`, five single-byte corruptions per byte
  of five files, invalid JSON and UTF-8, missing required properties, invalid
  values, dangling indices, node cycles, out-of-range and overflowing accessor
  ranges, sparse errors and bad base64.
- `wasm_smoke`: the same stdout in native debug, native `--release`,
  `--target wasm32` and `--target wasm32 --release`.
- `bench/run_bench.sh`: head-to-head against the Rust `gltf` crate; see
  [BENCHMARKS.md](../../BENCHMARKS.md#gltf).

The sample models in `testdata/` are from
[KhronosGroup/glTF-Sample-Assets](https://github.com/KhronosGroup/glTF-Sample-Assets)
under CC0-1.0 or CC-BY-4.0; see [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md).
