# `table`

Tables for terminal output: comfy-table's column fitting, border presets
from `kubectl get`-style plain columns to Unicode boxes and Markdown, cells
with CJK, emoji, styles and untrusted text, and a `text/tabwriter`-compatible
`align_columns`.

- Sans-IO, no `World`: the caller passes the color level (and, to fit, the
  total width from `std/term::size`) and gets a string back.
- Pure Pion, Wasm32 output byte-identical to native. Depends on `ansi` (and
  `unicode_width` / `unicode_segment` for word splitting).

```pion
import "ansi"
import "table"

let ok = ansi::Style::new().fg(ansi::Color::Ansi(2))
let t = table::Table::new([
  table::Column::new("NAME"),
  table::Column::new("SIZE").align(table::Right),
  table::Column::new("NOTE").max_width(30),
])
  .border(table::Border::rounded())
  .header_style(ansi::Style::new().bold())
  .add_row(["core", "1.2 MiB", "main package"])                    // plain text
  .add_cells([table::Cell::new("data"), table::Cell::new("70 MiB"), table::Cell::new("ok").style(ok)])
io_println(w, t.render_fit(level, cols))                           // or t.render(level): natural width
```

`render` / `render_fit` return the lines joined by `\n` without a trailing newline, so
print them with `io_println` (or add the `\n` yourself). `add_row` takes plain text: a
pre-colored string shows its escape sequences as text (`\x1b[34m`); color a cell with
`Cell::new(text).style(s)`, or keep its own SGR / OSC 8 with `Cell::styled_text`.

## API

| Item | What it does | Counterpart |
| --- | --- | --- |
| `Column::new(header)`, `.align(Left \| Right \| Center)`, `.overflow(Wrap \| Truncate)`, `.style(s)` | A column; `style` paints its cells | comfy-table `Column`, `CellAlignment` |
| `.min_width(n)`, `.max_width(n)`, `.width(n)`, `.min_percent(p)`, `.max_percent(p)`, `.width_percent(p)`, `.content_width()` | Width constraints, padding included | comfy-table `ColumnConstraint` (`LowerBoundary`, `UpperBoundary`, `Boundaries`, `Absolute`, `ContentWidth`) |
| `Cell::new(text)`, `Cell::styled_text(text)`, `.align(a)`, `.style(s)` | A plain cell / a cell whose text carries escape sequences; its alignment and style override the column's | comfy-table `Cell`, `fg` / `bg` / `add_attribute` |
| `Table::new(columns)`, `.add_row(Array[String])` (plain cells), `.add_cells(Array[Cell])` | Build a table; rows may be shorter or longer than the column list | comfy-table `Table` |
| `.border(Border::plain() \| nothing() \| ascii() \| ascii_condensed() \| unicode() \| unicode_condensed() \| rounded() \| markdown())` | Border preset (default `ascii()`, as comfy-table) | comfy-table presets, tablewriter |
| `.layout(Natural \| Fit \| FitFull)`, `.show_header(b)`, `.header_style(s)`, `.ellipsis(e)`, `.gap(n)` | Layout and look; `gap` is the space between `plain()` columns (3, `ls -l` uses 2) | comfy-table `ContentArrangement` |
| `Table::render(level)` | The table at its natural width (lines joined by `\n`) | comfy-table `to_string` without a width, tablewriter `Render` |
| `Table::render_fit(level, width)` | The table fitted to `width` columns | comfy-table `to_string` with `set_width` |
| `Table::column_widths()`, `Table::column_widths_fit(width)` | The arranged column widths of either | comfy-table `column_max_content_widths` + arrangement |
| `align_columns(rows, gap)` | Tab-stop alignment of plain rows | Go `text/tabwriter` |

`render` and `render_fit` differ in what they link: `render` only measures
and pads (each column as wide as its widest line, capped by `max_*` / exact
constraints, which then wrap or truncate); `render_fit` adds the width
arrangement and line splitting for every column. A program that never fits
to a width should call `render` (see *Size*).

Borders: `plain()` is the `kubectl get` / `docker ps` look (columns separated
by `gap` spaces, no padding, no trailing whitespace on any line — `grep` and
`diff` friendly). `nothing()`, `ascii()`, `ascii_condensed()`, `unicode()`,
`unicode_condensed()` and `markdown()` are comfy-table's `NOTHING`,
`ASCII_FULL`, `ASCII_FULL_CONDENSED`, `UTF8_FULL`, `UTF8_FULL_CONDENSED` and
`ASCII_MARKDOWN`; `rounded()` is `UTF8_FULL` with rounded corners. Each
constructor carries only its own characters. `markdown()` doubles every
backslash, escapes `|` as `\|` and line breaks as `<br>` in every cell
(in styled cells only between the escape sequences, so a hyperlink's `ESC \`
terminator stays intact), and
marks right and centered columns with `--:` / `:-:` in the separator row;
use it with `render`, as a wrapped row is no longer one Markdown row.

## Cell text

- **Plain by default.** `Cell::new`, `add_row` and headers take plain text
  and make it safe when the cell is built: `\r\n` and a lone `\r` are line
  breaks; a tab becomes spaces up to the next multiple of 8 columns within
  its line, as on a terminal (`a\tb` → `a` + 7 spaces + `b`); every other
  control character, ESC included, is shown the way `ansi::sanitize` shows
  it (`\x1b`, `\u{202e}`). File names and server strings can go in as they
  are. Widths are `unicode_width` widths.
- **Styles as properties.** `Cell::style`, `Column::style` and
  `header_style` paint each line of the cell's content on its own; padding,
  borders and gaps stay unstyled. The header row is painted only by
  `header_style` (a column's `style` applies to its data cells). Plain cells
  are painted with `ansi::paint`; a styled cell with `ansi::paint_styled`,
  which only programs using `Cell::styled_text` link.
- **Styled text, explicitly.** `Cell::styled_text(text)` keeps escape
  sequences (colors, OSC 8 links): they are measured as zero width, lines
  are split and truncated escape-aware, tabs and controls are handled only
  between the sequences (`ansi::map_text`: only SGR and OSC 8 sequences are
  kept; a cursor movement, a title or a sequence holding a raw line break
  is shown as text), lines are split with `ansi::split_lines`, and
  every line is made self-contained, so a style opened in a cell is closed before the border
  and reopened on the cell's next line. Text you did not write should not
  go through it (or go through `ansi::sanitize` first).

## Column widths

`render`, and `render_fit` with `layout(Natural)`, make every column as wide
as its widest line (a `max_*` constraint still caps it; percentages resolve
against the `render_fit` width). `render_fit` with `Fit` (the default) uses
comfy-table's dynamic arrangement:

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
the table's ellipsis (`…`; dropped when wider than the column). Plain and
styled cells are cut only between grapheme clusters (`ansi::split_at_width`
for styled text): a cluster wider than the whole column gets a line of its
own and the row is wider, never a broken emoji or a half CJK glyph.
`table_test.pion` renders CJK, emoji, styled and hyperlinked cells on a
`vt100::Terminal` and checks that every border character sits in the same
column on every row and is drawn with the default pen (no style or link
bleeds into a border, a neighbor or the next row).

`align_columns(rows, gap)` is Go's `tabwriter.NewWriter(w, 0, 8, gap, ' ',
0)` fed the cells joined by tabs: a column's width is taken over each run
of consecutive rows that have a cell in that column, and a row's last cell
is never padded. Each line ends in `\n`. Widths are display columns (Go
counts runes, so it misaligns CJK and styled text).

## Tests

`pionc test packages/table`: 22 tests. Red → Green: tests first against
stubs (0 of 10 passing), then the implementation; each review finding got
its failing test before the fix.

| File | Source | What |
| --- | --- | --- |
| `src/vectors_comfy_test.pion` | comfy-table (rev `e8e1b89`) `tests/all/{simple,alignment,content_arrangement,constraints,utf_8_characters,presets}_test.rs` transcribed in `tools/comfy_scenarios.py`, plus 100 seeded random tables | 202 cases, compared byte for byte with comfy-table's output (rendered by `tools/comfy_harness`; random cases with more than 2,500 bytes of output are dropped to keep the file small) |
| `src/vectors_tabwriter_test.pion` | Go `text/tabwriter` | 305 cases (5 hand-picked, 300 random), byte for byte |
| `src/table_test.pion` | — | `plain()` and `markdown()` output (pipes, CR, backslashes), CJK / emoji / styled / linked cells on a `vt100::Terminal` (borders aligned and drawn with the default pen), cluster-safe splitting in 1–4-column columns, CR LF / lone CR / tabs in cells, `Cell::style` / `Column::style` / `header_style` paint content only, `gap`, `Truncate`, extremes (0 columns, 0 rows, widths 0 / 1 / 2 / negative / `Int` max, a 2 MB cell, 20,000 columns, 200,000-column `align_columns`) |
| `src/table_test.pion` | second review, properties | Markdown over styled cells (link terminators intact), header painted only by `header_style`, column style over styled cells (`paint_styled`), a sequence holding a line break; properties: random tables with plain / styled / linked cells keep borders aligned and unstyled at natural and fitted widths and every grapheme cluster whole, and every text transformation keeps escape sequences byte for byte |

`wasm_smoke/` prints every border preset and is byte-identical in Native
debug, Native release, Wasm32 debug and Wasm32 release (`3613 B`, `sha256
df09a3e3ab1c557a2870d06c057b4ccf20a6038c89d158726366ea0c738c4500`).

## Differences from comfy-table

Not in this version (on purpose, can be added later):

- per-row `max_height` truncation — lines are cut per column with
  `Overflow::Truncate` instead;
- hidden columns;
- custom padding and custom word delimiters (padding is always one space,
  `plain()` none; words split at spaces);
- the `ASCII_NO_BORDERS`, `ASCII_BORDERS_ONLY[_CONDENSED]`,
  `ASCII_HORIZONTAL_ONLY`, `UTF8_NO_BORDERS`, `UTF8_BORDERS_ONLY` and
  `UTF8_HORIZONTAL_ONLY` presets.

Different on purpose: cell text is plain by default (comfy-table prints it
as given), tabs are expanded to the next multiple of 8, and styles are cell
/ column properties painted per line instead of comfy-table's per-cell
`fg` / `bg` / attributes on the whole padded cell.

Additions: the `plain()` (kubectl) preset with `gap`, `rounded()`, Markdown
escaping and alignment row, `Cell::styled_text` with escape-aware splitting,
and `align_columns`.

## Size

`size/` renders a three-column plain table with `render` (natural width).

| Probe | Platform | `.text` | read-only data | file |
| --- | --- | ---: | ---: | ---: |
| plain `Table`, `render` | macOS arm64 | 32,032 | 8,477 | 90,256 |
| plain `Table`, `render` | Linux x86-64 | 38,067 | 9,120 | 66,592 |

Release builds with the pinned compiler (`pion@4dccb291`); `.text` is code,
read-only data is `__const` + `__cstring` (macOS) / `.rodata` (Linux), file
is the whole executable. An empty `hello` program is 6,076 / 652 / 51,784
bytes on macOS arm64. The Linux numbers are from a Debian 13 x86-64 host;
the GitHub `ubuntu-latest` runner, where CI builds the probes and fails
when `.text` exceeds its bound, links 0.5–1.6 KB more (its sizes are in
the CI log; bounds and where they were measured are in
`scripts/check_text_size.py`).

What stays out unless used: `render_fit`'s arrangement and line splitting,
the escape-aware text functions and `ansi::map_text` (only
`Cell::styled_text` links them), `ansi::paint` (only `style` /
`header_style` / `Column::style`), and the characters of borders that are
not used. The read-only data is mostly the `unicode_width` tables (multi-level
tries since #186).

## Benchmarks

`sh packages/table/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, shared
machine under heavy load (1-minute load average about 48–65 on 18 cores), so absolute times are noisy; Rust comfy-table rev `e8e1b89` `--release` LTO, Go 1.27.3;
2,000 × 6 ASCII cells from `bench/gen_rows.py`; 1 warm-up, 5 interleaved
rounds; stdout SHA-256 identical):

| Workload | Baseline (ms) | Pion (ms) | Pion vs baseline | Peak RSS baseline / Pion |
| --- | ---: | ---: | ---: | --- |
| `render_fit`: `Border::unicode()` fitted to 100 columns, ×20 (vs Rust comfy-table) | **96.4** | 168.8 | 0.57× | 12.8 / 9.1 MiB |
| `align_columns` ×50 (vs Go `text/tabwriter`) | 61.2 | **46.8** | **1.31×** | 12.0 / 4.3 MiB |

`render_fit` builds every cell as plain text (control characters made
visible, tabs expanded), measures lines with `unicode_width` and rewraps
cells for each arrangement pass; comfy-table prints cell text as given.

## Using it together with the other terminal packages

When a project depends on several of `cli`, `ansi`, `table`, `progress`, `prompt` (and `vt100`, `cellbuf`), declare `unicode_width` and `unicode_segment` in its root `pion.toml` as well (`pionc add unicode_width` and `pionc add unicode_segment`): a shared dependency that reaches the project through packages released on different commits is otherwise built and linked once per commit, and the root declaration makes it one copy. These packages are released together on one commit (`scripts/check_index_compat.py` checks it), so taking all of them from the index gives one copy already; the root declaration keeps it so when some of them come from elsewhere.

## Releases

- **0.2.1** (no API change): released on the same commit as the other terminal packages that share `unicode_width` / `unicode_segment` (`ansi`, `vt100`, `prompt`, `table`, `progress`, `cellbuf`, `cli`), so a project that takes them from the index gets one copy of each.
- **0.2.0** (exposes the dependency's types in its own API, so a minor release): released against ansi 0.2.0, the versions the index serves (the previous release was built against older ones and no longer resolves together with them).
