# `vt100`

Pure-Pion VT100/xterm/ANSI streaming terminal emulator (`Terminal`, `Cell`, `Style`, `Color`, `Cursor`, `Modes`) and terminal input decoder (`InputParser`, `InputEvent`).

- **100% Pure Pion**, zero `World` dependency, zero C sources, Wasm32 compatible.
- **Paul Williams VT streaming state machine**: handles CSI, OSC, DCS/APC/PM/SOS, SGR (16-color, 256-color, TrueColor RGB with `;` and `:` subparameters), cursor movement, DECSTBM scroll regions, primary/alternate screens (`?47`/`?1049`), scrollback ring buffer, DEC Special Graphics, UTF-8 streaming across arbitrary byte boundaries, and dirty-row bitset tracking.
- **Rows as text (`row`, `scrollback_row`)**: a row of the screen or of the scrollback as text, with a mark when its line was too long for it and goes on in the next row, so that a reader can put the lines a program wrote back together.
- **Terminal Input Decoder (`InputParser`)**: decodes legacy keys, xterm modifiers, Kitty keyboard protocol (`CSI u`), SGR mouse (`CSI < ... M/m`), focus events, Bracketed Paste (`CSI 200~ ... 201~`, at most 4 MiB per paste; `paste_truncated` counts the pastes cut short), and XTGETTCAP/DA1/OSC 11 capability probes. Replies to a probe are decoded by code that only `probe()` installs, so a program that only reads keys does not link it (about 3.3 KB of `.text`); they count between `probe()` and `finish_probe()` and are consumed without effect before and after.
- **Query responses (`take_responses`)**: answers DSR `CSI 5 n` (`CSI 0 n`), DSR `CSI 6 n` (1-based `CSI row ; col R`, relative to the scroll region under DECOM), DA1 `CSI c` / `CSI 0 c` (`CSI ? 1 ; 2 c`) and OSC `10;?` / `11;?` color queries (also chained `10;?;?`), queued in order for the host to write back. Private (`CSI ?`), DA2 (`CSI >`), multi-parameter and OSC set forms make no reply.
- **Unicode 16.0 aware**: uses `unicode_width` and `unicode_segment` for wide CJK/emoji cells, combining marks, and wide-cell overwrite protection. A cell holds one grapheme cluster (UAX #29) and is as wide as `ansi::width` measures that cluster, zero-width clusters (e.g. U+3164 alone) included.

## Usage

```pion
import "vt100"

let term = vt100::Terminal::new(24, 80, 1000)
term.write("\x1b[1;38;2;255;128;0mHello, terminal!\x1b[0m\r\n")
let text = term.contents()
let dirty = term.take_dirty_rows()

// Query replies: write them back to the program's input.
term.set_default_colors((0, 0, 0), (255, 255, 255))
term.write("\x1b[6n\x1b]11;?\x1b\\")
let replies = term.take_responses() // ["\x1b[2;1R", "\x1b]11;rgb:ffff/ffff/ffff\x1b\\"]

let parser = vt100::InputParser::new()
let events : Array[vt100::InputEvent] = []
parser.feed("\x1b[A\x1b[<0;10;5M".to_bytes(), events)
```

## Lines longer than a row

A line that is too long for the terminal goes on in the next row. `row(i)` (the screen) and `scrollback_row(i)` (0 is the oldest row kept) give a row as a `Row`, its `text` and whether it is `wrapped`: then its line goes on in the row after it, and the newest row of the scrollback in the first row of the primary screen. Joining the rows gives the lines as they were written, however narrow the terminal is:

```pion
fn lines(term : vt100::Terminal) -> Array[String] {
  let kept = term.scrollback_len()
  let (rows, _) = term.dimensions()
  let out : Array[String] = []
  let line = StringBuilder::new()
  for i in 0..<(kept + rows) {
    if (if i < kept { term.scrollback_row(i) } else { term.row(i - kept) }) is Some(row) {
      line.write_string(row.text)
      if !row.wrapped {
        out.push(line.to_string())
        line.reset()
      }
    }
  }
  out
}
```

- Only the terminal's own wrapping counts: a line feed or a cursor movement never makes a row `wrapped`, however full it is.
- The `text` of a `wrapped` row has every blank up to the break; that of any other row ends with its last glyph, as `row_text(i)` does. The column that a wide glyph did not fit in is left out. A tab has only moved the cursor, so it reads as blanks.
- Scrolling keeps the two rows together, also into the scrollback. They stop being one line when the glyph on either side of the break is erased, written over or shifted, when a row comes between them, or when a resize cuts off the end of the first. A program that comes back to the start of the second row and writes there, such as a status line that is longer than the terminal is wide, begins a new line.
- Shells and pagers force the wrap: at the right edge they write a blank, which wraps, and go back to the start of that row. Until the cursor leaves the row, whatever they write and clear there is the rest of the line: a command as it is typed and corrected, or the next part of a line that `less` stopped in at the end of a page (while its prompt stands there, that reads as part of the line). `bash` can write the next glyph in place of the blank, and then once more with the rest of the row. Clearing the screen (`CSI J`), as zsh does before its prompt, ends this, and so does switching the cursor keys (`CSI ? 1 l`), as `less` does when it quits. A status line that is a single blank too long for the row looks the same, and reads as one line with the next.
- While `using_alternate()` is true, `row(i)` reads the alternate screen, and `scrollback_row(i)` still the history of the primary one: its newest row then goes on in nothing.
- Whether a row is `wrapped` also depends on the row after it, so a reader that follows `take_dirty_rows()` reads the row above a changed one again; above row 0 of the primary screen that is the newest row of the scrollback.
- `scrolled_rows()` counts the rows that have gone from the top of the primary screen to the scrollback so far, also those it had no room for. It only grows, so `scrolled_rows() - scrollback_len() + i` numbers the row `scrollback_row(i)` for good: a reader that remembers the count knows which rows are new, and how many it has missed, when a full scrollback stays the same length.

## Query responses

| Query | Reply |
| --- | --- |
| `CSI 5 n` (DSR status) | `CSI 0 n` |
| `CSI 6 n` (DSR cursor position) | `CSI <row> ; <col> R`, 1-based; with DECOM (`CSI ? 6 h`) the row counts from the scroll region top |
| `CSI c`, `CSI 0 c` (DA1) | `CSI ? 1 ; 2 c` (VT100 with Advanced Video Option) |
| `OSC 10 ; ? ST` / `OSC 11 ; ? ST` | `OSC 10 ; rgb:rrrr/gggg/bbbb ST` / `OSC 11 ; ... ST` |

- An OSC reply ends with the same terminator as its query: BEL (`\x07`) or ST (`ESC \\`), as xterm does. `OSC 10 ; ? ; ?` answers foreground then background; `OSC 10 ; rgb:... ; ?` answers only the background. Color set forms are accepted silently and do not change the reported colors.
- `set_default_colors(fg, bg)` takes 8-bit `(red, green, blue)` triples (clamped to 0..255) and reports them in xterm's 16-bit form (`0xab` → `abab`). The defaults are black foreground `rgb:0000/0000/0000` and white background `rgb:ffff/ffff/ffff`; they survive `reset()`.
- Replies queue in the order their queries arrive, across any `feed`/`write` boundaries. At most `max_pending_responses` (256) wait for `take_responses()`; replies to later queries are dropped until the queue is drained, so a stream flooding `CSI 6 n` cannot grow memory.
- `reset()` drops replies not yet taken. `ESC c` (RIS) inside the stream resets the screen but keeps replies to queries that came before it, as a terminal would already have sent them.

## Changes in 0.1.2

- Grapheme clusters: a zero-width character (U+3164 HANGUL FILLER, a lone ZWJ or variation selector) joins the cluster that follows it when segmentation says so, and a Prepend character joins a following ASCII character, so the cells match `ansi::width` / `unicode_segment` on every input.
- `InputParser::paste_truncated`: the number of bracketed pastes delivered shorter than sent (each `Paste` keeps its first 4 MiB, as before).
- Capability-probe replies are decoded only after `probe()`: before it, an `OSC 11` color reply no longer sets `bg_rgb`; after `finish_probe()`, a late one no longer does either (DCS and `CSI ?` replies were already ignored outside a probe). Key-only programs no longer link that decoding.

## Releases

- **0.1.4**: new `row`, `scrollback_row` and `scrolled_rows` (see "Lines longer than a row"). Fixed: after a glyph is written in the last column the cursor waits past it to wrap, but HT, CHT, EL 0, ED 0, ECH, ICH and DCH still took that glyph for the one under the cursor and erased or overwrote it, so output coloured by `grep --color`, which sends EL after every change of colour, lost a letter at the right edge. Released on the same commit as the other terminal packages, as 0.1.3 was.
- **0.1.3** (no API change): released on the same commit as the other terminal packages that share `unicode_width` / `unicode_segment` (`ansi`, `vt100`, `prompt`, `table`, `progress`, `cellbuf`, `cli`), so a project that takes them from the index gets one copy of each shared package.
