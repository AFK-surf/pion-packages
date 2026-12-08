# `vt100`

Pure-Pion VT100/xterm/ANSI streaming terminal emulator (`Terminal`, `Cell`, `Style`, `Color`, `Cursor`, `Modes`) and terminal input decoder (`InputParser`, `InputEvent`).

- **100% Pure Pion**, zero `World` dependency, zero C sources, Wasm32 compatible.
- **Paul Williams VT streaming state machine**: handles CSI, OSC, DCS/APC/PM/SOS, SGR (16-color, 256-color, TrueColor RGB with `;` and `:` subparameters), cursor movement, DECSTBM scroll regions, primary/alternate screens (`?47`/`?1049`), scrollback ring buffer, DEC Special Graphics, UTF-8 streaming across arbitrary byte boundaries, and dirty-row bitset tracking.
- **Terminal Input Decoder (`InputParser`)**: decodes legacy keys, xterm modifiers, Kitty keyboard protocol (`CSI u`), SGR mouse (`CSI < ... M/m`), focus events, Bracketed Paste (`CSI 200~ ... 201~`), and XTGETTCAP/DA1/OSC 11 capability probes.
- **Query responses (`take_responses`)**: answers DSR `CSI 5 n` (`CSI 0 n`), DSR `CSI 6 n` (1-based `CSI row ; col R`, relative to the scroll region under DECOM), DA1 `CSI c` / `CSI 0 c` (`CSI ? 1 ; 2 c`) and OSC `10;?` / `11;?` color queries (also chained `10;?;?`), queued in order for the host to write back. Private (`CSI ?`), DA2 (`CSI >`), multi-parameter and OSC set forms make no reply.
- **Unicode 16.0 aware**: uses `unicode_width` and `unicode_segment` for wide CJK/emoji cells, combining marks, and wide-cell overwrite protection.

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
