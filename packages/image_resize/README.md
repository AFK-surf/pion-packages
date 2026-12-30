# image_resize

Pure Pion separable resampling for tightly packed, top-to-bottom RGBA8 buffers.
Filters are `Nearest`, `Triangle` (bilinear), `CatmullRom`, `Mitchell` (B=C=1/3),
`Lanczos3`, and `Gaussian` (sigma 0.5, truncated at radius 3). The filter
support grows with the shrink ratio and is renormalized at image edges.

- `resize_rgba(src, src_w, src_h, dst_w, dst_h, filter)` accepts and returns
  straight RGBA8. It weights RGB by alpha during filtering and unpremultiplies
  at the end to prevent colors under transparent pixels from creating halos.
- `resize_rgba_straight` filters all four channels independently. This is the
  comparison mode for Rust `image::imageops::resize` applied to an RGBA8 buffer.
  That reference exposes the other five filters but has no Mitchell variant.
- `resize_rgba_with_limits` selects alpha handling explicitly and applies
  caller-specified pixel and working-memory budgets.

RGB is processed directly in the input color space. Nearest and identity copies
preserve all four channel bytes. The default limits are 16,777,216 pixels for
either image and the vertical pass, and 256 MiB for the output and scratch
buffers. Dimensions and exact source length are validated before allocating.

See the [benchmarks and pixel parity results](../../BENCHMARKS.md#bmp-ico-and-image_resize).

Version 0.1.1 uses image-rs Float coordinates for straight filtering on axes
shorter than 2²³ pixels at both ends. This can move a nearest sample at an
exact tie (80 → 133 at x=66 selects 39). The default alpha-aware path keeps
Double coordinates and selects 40 there. Large axes retain Double precision
in both modes. Straight filtering caches up to 1 MiB of converted rows within
the working budget and accumulates channels with portable SIMD. When space
is tight the scalar path uses one row and the same tap order.
