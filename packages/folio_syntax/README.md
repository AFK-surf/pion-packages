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

The Standard Security Handler reads V1/V2/V4/V5 (R2–R6). Pass `None` to `open` to try the empty user
password, or pass password bytes to `Document::open_with_password`. Incorrect passwords and unsupported
encryption return `ErrorKind::Decryption`. String and stream decryption follows the file's crypt filters,
including explicit `/Crypt` and `/Identity`, and leaves metadata streams clear when `/EncryptMetadata false`.

To compare text events byte for byte against Hayro and verify all three encryption fixtures in the Folio
corpus manifest, run from the repository root with `pionc` and Cargo installed:

```sh
python3 packages/folio_syntax/bench/verify_decryption.py /tmp/folio-decryption-parity
```

The command pins Hayro, checks the manifest's fixture hashes, and writes `decryption-parity.json` with
per-input PDF and text hashes. The passwordless pass compares the 353 inputs the two readers can open.
Each of the seven remaining inputs is compared with its public fixture password.

Entry points: `open`, `Document` (`page_count`, `page_render_dimensions`, `page_initial_transform`,
`page_intersected_crop_box`, `page_info`, `page_dict`, `page_resources`, `page_content`, `page_operations`,
`catalog`, `object`, `stream_data`, `encoded_image`), `Dict` / `PdfArray` / `Stream` / `Object` / `Number`,
`Resources`, `ContentParser` + `TypedOp`.
