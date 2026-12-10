# `table`

Tables for terminal output: comfy-table's column fitting, border presets
from `kubectl get`-style plain columns to Unicode boxes and Markdown, cells
with CJK, emoji and colored text, and a `text/tabwriter`-compatible
`align_columns`.

- Sans-IO, no `World`: the caller passes the total width (from
  `std/term::size`) and the color level, and gets a string back.
- Pure Pion, Wasm32 output byte-identical to native. Depends on `ansi` (and
  `unicode_width` / `unicode_segment` for word splitting).

```pion
import "ansi"
import "table"

let t = table::Table::new([
  table::Column::new("NAME"),
  table::Column::new("SIZE").align(table::Right),
  table::Column::new("NOTE").max_width(30),
])
  .border(table::Rounded)
  .header_style(ansi::Style::new().bold())
  .add_row(["core", "1.2 MiB", "main package"])
io_println(w, t.render(level, width=cols))
```

## API

| Item | What it does | Counterpart |
| --- | --- | --- |
| `Column::new(header)`, `.align(Left \| Right \| Center)`, `.overflow(Wrap \| Truncate)` | A column | comfy-table `Column`, `CellAlignment` |
| `.min_width(n)`, `.max_width(n)`, `.width(n)`, `.min_percent(p)`, `.max_percent(p)`, `.width_percent(p)`, `.content_width()` | Width constraints, padding included | comfy-table `ColumnConstraint` (`LowerBoundary`, `UpperBoundary`, `Boundaries`, `Absolute`, `ContentWidth`) |
| `Cell::new(text)`, `.align(a)` | A cell; its alignment overrides the column's | comfy-table `Cell` |
| `Table::new(columns)`, `.add_row(Array[String])`, `.add_cells(Array[Cell])` | Build a table; rows may be shorter or longer than the column list | comfy-table `Table` |
| `.border(Plain \| Nothing \| Ascii \| AsciiCondensed \| Unicode \| UnicodeCondensed \| Rounded \| Markdown)` | Border preset | comfy-table presets, tablewriter |
| `.layout(Natural \| Fit \| FitFull)`, `.show_header(b)`, `.header_style(s)`, `.ellipsis(e)` | Layout and look | comfy-table `ContentArrangement` |
| `Table::render(level, width?)` | The table as text (lines joined by `\n`) | comfy-table `to_string`, tablewriter `Render` |
| `Table::column_widths(width?)` | The arranged column widths | comfy-table `column_max_content_widths` + arrangement |
| `align_columns(rows, gap)` | Tab-stop alignment of plain rows | Go `text/tabwriter` |

Borders: `Plain` is the `kubectl get` / `docker ps` look (columns separated by
three spaces, no padding, no trailing whitespace on any line — `grep` and
`diff` friendly). `Nothing`, `Ascii`, `AsciiCondensed`, `Unicode`,
`UnicodeCondensed` and `Markdown` are comfy-table's `NOTHING`, `ASCII_FULL`,
`ASCII_FULL_CONDENSED`, `UTF8_FULL`, `UTF8_FULL_CONDENSED` and
`ASCII_MARKDOWN`; `Rounded` is `UTF8_FULL` with rounded corners. `Markdown`
escapes `|` as `\|` and line breaks as `<br>` in every cell, and marks right
and centered columns with `--:` / `:-:` in the separator row; give it no
width, as a wrapped row is no longer one Markdown row.

## Column widths

Without a width, or with `layout(Natural)`, every column is as wide as its
widest line (a `max_*` constraint still caps it). With a width and `Fit`
(the default), comfy-table's dynamic arrangement:

1. Border characters and each column's padding (one space each side) are
   taken off the total.
2. Columns whose `min_*` constraint the average space per remaining column
   cannot honor get that minimum.
3. Repeatedly, every column whose widest line (or `max_*` constraint) fits
   in the average space gets exactly that, which raises the average for the
   rest.
4. Each remaining column whose content, wrapped at the average space, would
   leave 3 or more columns unused gets its wrapped width.
5. What is left is split evenly over the remaining columns, the left ones
   getting the odd columns; `FitFull` spreads any space still unused over
   all columns.

Every column keeps at least one column of content, so a width smaller than
the borders and padding (0, 1, fewer columns than there are table columns)
gives a wider table, never a crash. Widths are clamped to
`0..ansi::MAX_COLUMNS`. Lines wider than their column wrap at spaces (at
least two columns stay free before a word may start a line; long words are
cut between grapheme clusters) or, with `overflow(Truncate)`, are cut with
the table's ellipsis (`…`; dropped when wider than the column). Styled cells
are split escape-aware and every resulting line is self-contained
(`ansi::reopen_lines`), so a style never leaks into a border or a neighbor.
Cell text is printed as given: `ansi::sanitize` untrusted text first.

`align_columns(rows, gap)` is Go's `tabwriter.NewWriter(w, 0, 8, gap, ' ',
0)` fed the cells joined by tabs: a column's width is taken over each run
of consecutive rows that have a cell in that column, and a row's last cell
is never padded. Each line ends in `\n`. Widths are display columns (Go
counts runes, so it misaligns CJK and styled text).

## Tests

`pionc test packages/table`: 12 tests. Red → Green: tests first against
stubs (0 of 10 passing), then the implementation.

| File | Source | What |
| --- | --- | --- |
| `src/vectors_comfy_test.pion` | comfy-table (rev `e8e1b89`) `tests/all/{simple,alignment,content_arrangement,constraints,utf_8_characters,presets}_test.rs` transcribed in `tools/comfy_scenarios.py`, plus 100 seeded random tables | 202 cases, compared byte for byte with comfy-table's output (rendered by `tools/comfy_harness`; random cases with more than 2,500 bytes of output are dropped to keep the file small) |
| `src/vectors_tabwriter_test.pion` | Go `text/tabwriter` | 305 cases (5 hand-picked, 300 random), byte for byte |
| `src/table_test.pion` | — | `Plain` and `Markdown` output, CJK / emoji / styled cells checked on a `vt100::Terminal` (right border in the same column on every row, no style bleeding into borders), `Truncate`, extremes (0 columns, 0 rows, widths 0 / 1 / 2 / negative / `Int` max, a 2 MB cell, 20,000 columns) |


`wasm_smoke/` prints every border preset and is byte-identical in Native
debug, Native release, Wasm32 debug and Wasm32 release (`3613 B`, `sha256
df09a3e3ab1c557a2870d06c057b4ccf20a6038c89d158726366ea0c738c4500`).

## Differences from comfy-table

Not in this version (on purpose, can be added later):

- per-row `max_height` truncation — lines are cut per column with
  `Overflow::Truncate` instead;
- hidden columns;
- custom padding and custom word delimiters (padding is always one space,
  `Plain` none; words split at spaces);
- cell colors and attributes as cell properties — cells carry styled text
  (`ansi::paint`) instead, and the header has `header_style`;
- the `ASCII_NO_BORDERS`, `ASCII_BORDERS_ONLY[_CONDENSED]`,
  `ASCII_HORIZONTAL_ONLY`, `UTF8_NO_BORDERS`, `UTF8_BORDERS_ONLY` and
  `UTF8_HORIZONTAL_ONLY` presets.

Additions: the `Plain` (kubectl) preset, `Rounded`, Markdown escaping and
alignment row, escape-aware splitting of styled cells, and
`align_columns`.

## Benchmarks

`sh packages/table/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, shared
machine under load; Rust comfy-table rev `e8e1b89` `--release` LTO, Go
1.27.3; 2,000 × 6 ASCII cells from `bench/gen_rows.py`; 1 warm-up, 5
interleaved rounds; stdout SHA-256 identical):

| Workload | Baseline (ms) | Pion (ms) | Pion vs baseline | Peak RSS baseline / Pion |
| --- | ---: | ---: | ---: | --- |
| `render`: UTF8_FULL fitted to 100 columns, ×20 (vs Rust comfy-table) | **78.9** | 143.7 | 0.55× | 14.9 / 8.3 MiB |
| `align_columns` ×50 (vs Go `text/tabwriter`) | 49.6 | **37.4** | **1.33×** | 12.0 / 4.3 MiB |

`render` measures widths through `ansi::width` (escape scan + grapheme
widths) on every line, and rewraps cells for each arrangement pass;
comfy-table without `custom_styling` measures plain text.
