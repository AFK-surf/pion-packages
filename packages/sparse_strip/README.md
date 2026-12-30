# sparse_strip

Pure Pion CPU rasterizer for 2D vector paths: a bit-exact port of the single-threaded
`vello_cpu 0.3.0` / `vello_common 0.3.0` pipeline in `RenderMode::OptimizeSpeed` (u8/u16 fine
rasterization), reproducing what the Rust crates compute when built for `wasm32-unknown-unknown`
with `+simd128` (fearless_simd `Level::WasmSimd128` lane semantics: non-fused `mul_add`,
NaN-propagating `f32x4.min/max`, `max_precise`, saturating float-to-int conversions, wrapping
`u16` arithmetic). Native and Wasm32 builds produce the same bytes.

Paths are flattened (with viewport culling and NaN rejection), tiled, turned into sparse strips of
anti-aliased coverage, bucketed into strip-row commands (with vello's coarse depth buffer) and
composited into premultiplied RGBA8 with the origin at the top-left corner, rows top to bottom.
Compositing uses the W1-B `simd_*_rgba8` kernels (v128 on Wasm32).

Supported: solid paints (`AlphaColor::<Srgb>::from_rgba8` semantics), the default blend mode,
non-zero and even-odd fills, strokes (kurbo `stroke_with`, including dashes), transforms, the
pixel-aligned rectangle fast path, clip paths and clip rectangles (non-isolated clipping), layers
with an optional clip path and opacity, the aliasing threshold and `TargetInit::Clear(bg)`.
Sampled paints follow vello's low-precision pipeline: axial and two-point radial gradients
(`GradientPaint`, `set_gradient_paint`) and premultiplied RGBA8 images with `Pad`/`Repeat` extends
and nearest, bilinear or bicubic filtering (`ImagePaint`, `set_image_paint`, optional alpha-mask
tint). Compositing covers the PDF/SVG blend modes (`MixMode`), draw and layer alpha masks
(`set_draw_composite`, `push_composite_layer`, `LayerMask`) and cached glyph rasters
(`fill_glyph_raster`). Not ported: filters, vello's glyph atlases and multi-threading.

The kurbo geometry (`KPoint`, `KVec2`, `KAffine`, `KRect`, `KPathEl`, `KBezPath`, `KStroke`, ...)
and the `libm` ports live in `src/kurbo_*.pion` and `src/libm_*.pion`.

## API

- `RasterError` (`Unimplemented`, `InvalidSize`, `LimitExceeded`, `LayersNotPopped`), `Limits`
  (`Limits::default()`: 64 Mi pixels), `FillRule` (`NonZero`, `EvenOdd`).
- `RenderContext::new(width, height, limits)`: sides `1..=65532` (larger sides overflow vello's
  tile snapping) and `width * height <= limits.max_pixels`.
- State: `width`, `height`, `set_paint_rgba8(UInt)` / `paint_rgba8` (non-premultiplied
  `R | G << 8 | B << 16 | A << 24`), `set_transform(KAffine)` / `transform` / `reset_transform`,
  `set_fill_rule` / `fill_rule`, `set_stroke(KStroke)` / `stroke`,
  `set_aliasing_threshold(Option[Int])`, `reset`.
- Drawing: `fill_path(KBezPath)`, `stroke_path(KBezPath)`, `fill_krect(KRect)`,
  `fill_rect(x0, y0, x1, y1)`.
- Clipping and layers: `push_clip_path(KBezPath)`, `push_clip_rect(KRect)`, `pop_clip`,
  `push_layer(clip : Option[KBezPath], opacity : Option[Float])`, `push_clip_layer`,
  `push_opacity_layer(Float)`, `pop_layer`.
- Output: `render_to_rgba8()` (transparent background) and
  `render_to_rgba8_with_background(bg : UInt)` (non-premultiplied background colour), both
  returning `width * height * 4` bytes of premultiplied RGBA8.

## Exactness

Random scene programs (polygons and curves incl. self-intersecting ones, both fill rules,
hairlines, huge and off-canvas coordinates, NaN paths, fractional rectangles, nested clips,
opacity and clip layers, strokes with dashes, translucent colours, canvases such as 1x1, 255x7 and
1024x1325) are rendered by `vello_cpu 0.3.0` compiled for wasm32 `+simd128` under Node and by this
package on native and on Wasm32; the RGBA hashes are compared scene by scene. `golden_test.pion`
holds a few of those scenes with the Rust hashes.

## 0.1.7

The frame cache admits snapshots by payload size. Up to 128 slots share
433,152 bytes for path data, strip keys and coverage. A path with more
than 4,096 elements can now qualify. Reuse still requires a full match.
The [measurements](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-018.md) include
moving paths, three competing draws and a run with caching disabled.

## 0.1.3

Consecutive line segments share one output reservation. Single-row tiles use
the original segment endpoints, and single-strip intersections bypass the gap
iterator. The [measurements](https://github.com/AFK-surf/pion-packages/blob/d2b2ce33593b9c8884b9c0f1fb563e88930afbf9/packages/folio/bench/reports/native-render-013.md#sparse-strip)
include cold paths, changing transforms and a 4,096-point path.

## 0.1.2

Cubic subdivision sums estimates as it writes them and avoids evaluating unused
tail positions. Tiling checks row boundaries directly. Clip intersections handle
fully opaque and transparent pairs of columns together. The [benchmark controls](../../BENCHMARKS.md#sparse-strip-controls)
exercise fresh geometry, a changing affine transform and a 4,096-point path.

## 0.1.1

Repeated frames can reuse up to 128 small path masks after `reset`. Each slot compares the path contents,
transform bits, culling bounds, fill rule, antialiasing and undashed stroke style.
Clipping and paint are applied on every draw. Small flat scenes retain bucketed commands between renders.
Disjoint opaque black spans over transparency can write coverage directly into the new RGBA buffer.
No returned pixel buffer is retained. See the [measurements](../../BENCHMARKS.md#folio-rendering-and-sparse-strip-011).
