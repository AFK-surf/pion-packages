# folio_text

Text extraction for Folio, a pure Pion PDF engine. `page_text` interprets a page with a `TextDevice` and returns its glyphs in content order, each with its optional Unicode text, its source offset in the decoded page content, its em quad and selection box in default user space, its advance and whether it is invisible (text rendering modes 3 and 7, e.g. an OCR layer). The glyphs are exactly the glyph runs hayro 0.9.0 hands to `Device::draw_glyph_run` (checked glyph by glyph against hayro with [`bench/`](bench)).

`Doc` / `PageView` keep the API of `pdftext` (the reference package repository), which this package replaces as the product's text entry: glyph boxes as fractions of the page as shown, lines, reading order, `nearest`, `near`, `word_at`, `words`, `rects`, `readable`.

It depends on [folio_syntax](../folio_syntax) and [folio_interpret](../folio_interpret) only; its closure has no image codec, rasterizer, colour management, embedded CMaps or standard font programs (`scripts/check_folio_deps.py`).

- [`bench/hayro-text-oracle`](bench/hayro-text-oracle), [`bench/dump`](bench/dump), [`bench/compare_text.py`](bench/compare_text.py), [`bench/run_parity.sh`](bench/run_parity.sh): text-event parity with hayro.
- [`bench/gate`](bench/gate): the `pdftext` replacement gate (size, first-press latency, selection comparison); results in [`bench/GATE.md`](bench/GATE.md).

## 0.1.3

Ships with the Folio rendering update to keep shared path dependencies on one revision.
