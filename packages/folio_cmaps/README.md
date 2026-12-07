# folio_cmaps

The predefined CMaps of PDF (Adobe cmap-resources) packed as hayro-cmap 0.1.1 embeds them (`assets/cmaps.brotli`), for `folio_font::FontOptions::cmaps`. `bundle()` decodes them (base64, then [brotli](../brotli)); callers keep the result. Separate from [folio_font](../folio_font) so that builds that do not need predefined CMaps stay small.
