# folio_render

Page rendering for Folio uses [sparse_strip](../sparse_strip) to produce premultiplied RGBA8 with a top-left origin.

`render_page` returns a pixmap and an ordered list of unsupported features with counts. A partial render retains
pixels from supported drawing events. The list identifies what the renderer skipped.

`prepare_image` takes an image event from [folio_interpret](../folio_interpret) and produces straight RGB with a
separate opacity plane where the PDF supplies one. It receives image dictionaries and resources for both `Do`
and inline images. [folio_syntax](../folio_syntax) applies byte filters such as Flate. The adapter delegates
terminal image filters to [jpeg](../jpeg), [jpeg2000](../jpeg2000), [ccitt](../ccitt), and [jbig2](../jbig2),
and applies Gray, RGB, CMYK and Lab ICC profiles through the moxcms-compatible transform in [icc](../icc).
It also resolves Indexed palettes and evaluates Separation and DeviceN tint functions.

The page renderer draws image XObjects and inline images, image masks, transparency groups, and graphics soft
masks. It supports the sixteen PDF blend modes, shading types 1–7, and tiling patterns. Downscaled JPEG 2000
images use the wavelet resolution appropriate for the device transform.

Text is painted from the glyph outlines of [folio_font](../folio_font) (embedded programs, the standard 14 fonts of
[folio_std14](../folio_std14)) and from the glyph procedures of Type 3 fonts; a visible glyph without a font program
is reported as `text-font-program`. The frozen-corpus page and intermediate image comparisons against Hayro can be
reproduced with
[`w2_review.py`](../folio/bench/w2_review.py).

## 0.1.1

The renderer checks eight-output Hermite windows for uniform grayscale input and reuses exact RGB
conversions within an 8-bit ICC image. The local table checks all three input bytes on each hit.
Image fixtures now interpret the page in release tests as well as debug tests.
See the [measurements](../../BENCHMARKS.md#folio-rendering-and-sparse-strip-011).
