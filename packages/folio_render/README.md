# folio_render

Page rendering for Folio uses [sparse_strip](../sparse_strip) to produce premultiplied RGBA8 with a top-left origin.

`render_page` returns a pixmap and an ordered list of unsupported features with counts. A partial render retains
pixels from supported drawing events. The list identifies what the renderer skipped.

`prepare_image` takes an image event from [folio_interpret](../folio_interpret) and produces straight RGB with a
separate opacity plane where the PDF supplies one. It receives image dictionaries and resources for both `Do`
and inline images. [folio_syntax](../folio_syntax) applies byte filters such as Flate. The adapter delegates
terminal image filters to [jpeg](../jpeg), [jpeg2000](../jpeg2000), [ccitt](../ccitt), and [jbig2](../jbig2),
and applies Gray and RGB ICC profiles through [icc](../icc). It also resolves Indexed palettes and evaluates
Separation and DeviceN tint functions.

This slice exposes the prepared image data and reports image, shading, and pattern events as partial when
rendering a page. Visible text is also reported while glyph painting is pending. The raster paint and
compositing paths are tracked in the follow-up slice. The full stage-by-stage sample comparison against
the Rust Wasm oracle is scheduled before that slice connects the raster painter. Complete RGB ICC
byte parity depends on the W2-ICC port of moxcms 0.8.1.
