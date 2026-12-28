# `cellbuf`

Pure-Pion 2D terminal character grid (`Grid`, `Cell`, `Style`, `Rect`, `Clip`) and double-buffered minimal ANSI diff renderer (`ScreenBuf::diff`).

- **100% Pure Pion**, zero `World` dependency, zero C sources, Wasm32 compatible.
- **Wide-character & grapheme safety**: uses `unicode_width::grapheme_width` and `unicode_segment` to segment extended grapheme clusters and protect wide-glyph leading/trailing cell invariants on overwrite or clipping. Spacing-mark graphemes (e.g., Devanagari `"कि"`, Thai `"กำ"`) occupy the full `unicode_width::grapheme_width` cell count (clamped to `<= 2`) with a trailing continuation cell (`width = 0`).
- **Minimal ANSI diffing**: double-buffered `prev`/`next` grids emitting minimal cursor moves (`CUP`), Synchronized Output (`\x1b[?2026h`/`l`), ECH (`\x1b[nX`) blank run compression (including explicit blank-cell clearing on fresh/invalidated `row_offset` inline frames), OSC 8 hyperlinks, and TrueColor / xterm-256 / ANSI-16 color quantization with fg/bg contrast collision guards. Since 0.1.1 the RGB → 256 → 16 quantizers are `ansi::rgb_to_256` / `ansi::rgb_to_16` (one copy of the algorithm for both packages; `color256_index` / `color16_index` remain and return the same values, pinned over all 2^24 colors in `packages/ansi/src/style_test.pion`, and diff output is byte-identical).
- **Nested clipping**: `Clip` stack integrated into `ScreenBuf` (`push_clip`, `pop_clip`, `clip_rect`) enforced across `draw`, `fill`, and `draw_box`.

## Usage

```pion
import "cellbuf"

let buf = cellbuf::ScreenBuf::new(80, 24)
let style = cellbuf::Style::{ fg: 0xAAB9FF, bg: 0x131721, attrs: cellbuf::attr_bold, link_id: 0 }
let inner = buf.draw_box(cellbuf::Rect::new(0, 0, 80, 24), "Demo", cellbuf::Style::plain(), style)
let _ = buf.draw(inner.x, inner.y, inner.right(), "Hello 中文 👩‍💻", style)
let ansi_frame = buf.diff(true, 3)
```

## Releases

- **0.1.3** (no API change): released on the same commit as the other terminal packages that share `unicode_width` / `unicode_segment` (`ansi`, `vt100`, `prompt`, `table`, `progress`, `cellbuf`, `cli`), so a project that takes them from the index gets one copy of each.
- **0.1.2** (no API change): released against ansi 0.2.0, the versions the index serves (the previous release was built against older ones and no longer resolves together with them).
