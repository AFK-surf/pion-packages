# folio_cmaps

The predefined CMaps of PDF (Adobe cmap-resources) packed as hayro-cmap 0.1.1 embeds them (`assets/cmaps.brotli`), for `folio_font::FontOptions::cmaps`. `bundle()` decodes them (base64, then [brotli](../brotli)); callers keep the result. Separate from [folio_font](../folio_font) so that builds that do not need predefined CMaps stay small.

From the repository root, run `python3 scripts/gen_folio_data.py --check` to
verify the embedded assets. To regenerate from Hayro's published crate assets,
pass the two assets directories with `--cmap-assets` and `--std14-assets`.

## 0.1.1

Ships with the Folio rendering update to keep shared path dependencies on one revision.
