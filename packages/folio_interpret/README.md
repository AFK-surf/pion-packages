# folio_interpret

The content stream interpreter of Folio, a pure Pion PDF engine: it runs the operators of a page, keeps the graphics and text state, resolves resources and form XObjects, and sends paths, glyph runs, deferred images, clips, groups and marked content to a device in painting order. It depends on [folio_syntax](../folio_syntax) and [folio_font](../folio_font) and decodes no image. An image event carries the still-encoded image, for image XObjects and inline images alike. It is based on the Rust crate `hayro-interpret 0.9.0`.

**Status:** W1 vector content and W2 text: the text operators (`BT`/`ET`/`Tf`/`Td`/`TD`/`Tm`/`T*`/`Tj`/`TJ`/`'`/`"`/`Tc`/`Tw`/`Tz`/`TL`/`Tr`/`Ts`), glyph runs per hayro `draw_glyph_run` call with hayro's per-glyph transforms and the byte offsets of the shown string bytes in the page content, and the clip of text rendering modes 4 to 7.

## 0.1.2

Ships with the Folio rendering update to keep shared path dependencies on one revision. Type 3 fixture interpretation also runs in release tests.
