# folio_std14

The Foxit (PDFium) bare CFF fonts hayro-font 0.5.0 uses in place of the 14 standard PDF fonts, for `folio_font::FontOptions::standard_fonts` (`Std14::new()`). Text extraction does not need them (glyph IDs and outlines do); separate from [folio_font](../folio_font) so that text-only builds stay small.

From the repository root, run `python3 scripts/gen_folio_data.py --check` to
verify the embedded assets. To regenerate from Hayro's published crate assets,
pass the two assets directories with `--cmap-assets` and `--std14-assets`.

## 0.1.1

Ships with the Folio rendering update to keep shared path dependencies on one revision.
