# folio_syntax

The object layer of Folio, a pure Pion PDF engine, ported from the Rust crate `hayro-syntax 0.9.0` (with the
`unsafe` feature set the product build uses). It opens a file from bytes and limits, reads cross-reference tables
and streams (hybrid files, `/Prev` chains, object streams), repairs a broken xref with hayro's scan, walks the page
tree (inherited `MediaBox`, `CropBox`, `Rotate`, `Resources`; brute-force page search when the tree is unusable),
applies the byte filters (ASCIIHex, ASCII85, Flate with zlib's truncation rules and the pdf.js fallback, LZW,
RunLength, PNG/TIFF predictors) and parses content streams into typed operators with hayro's operand rules.
Page geometry (`render_dimensions` in `f32`, `initial_transform`, `intersected_crop_box`) is computed with the
same floating-point operations as hayro.

An image whose filter chain ends in an image filter (DCT, JPX, CCITT or JBIG2) is returned still encoded, with
the parameters of that filter, so this package depends only on [flate](../flate) and [crypto](../crypto) and on no
image codec.

Not yet supported: encrypted documents (they fail `open` with `ErrorKind::UnsupportedEncryption`).

Entry points: `open`, `Document` (`page_count`, `page_render_dimensions`, `page_initial_transform`,
`page_intersected_crop_box`, `page_info`, `page_dict`, `page_resources`, `page_content`, `page_operations`,
`catalog`, `object`, `stream_data`, `encoded_image`), `Dict` / `PdfArray` / `Stream` / `Object` / `Number`,
`Resources`, `ContentParser` + `TypedOp`.
