# `vt100`

Pure-Pion VT100/xterm/ANSI streaming terminal emulator (`Terminal`, `Cell`, `Style`, `Color`, `Cursor`, `Modes`) and terminal input decoder (`InputParser`, `InputEvent`).

- **100% Pure Pion**, zero `World` dependency, zero C sources, Wasm32 compatible.
- **Paul Williams VT streaming state machine**: handles CSI, OSC, DCS/APC/PM/SOS, SGR (16-color, 256-color, TrueColor RGB with `;` and `:` subparameters), cursor movement, DECSTBM scroll regions, primary/alternate screens (`?47`/`?1049`), scrollback ring buffer, DEC Special Graphics, UTF-8 streaming across arbitrary byte boundaries, and dirty-row bitset tracking.
- **Terminal Input Decoder (`InputParser`)**: decodes legacy keys, xterm modifiers, Kitty keyboard protocol (`CSI u`), SGR mouse (`CSI < ... M/m`), focus events, Bracketed Paste (`CSI 200~ ... 201~`), and XTGETTCAP/DA1/OSC 11 capability probes.
- **Unicode 16.0 aware**: uses `unicode_width` and `unicode_segment` for wide CJK/emoji cells, combining marks, and wide-cell overwrite protection.

## Usage

```pion
import "vt100"

let term = vt100::Terminal::new(24, 80, 1000)
term.write("\x1b[1;38;2;255;128;0mHello, terminal!\x1b[0m\r\n")
let text = term.contents()
let dirty = term.take_dirty_rows()

let parser = vt100::InputParser::new()
let events : Array[vt100::InputEvent] = []
parser.feed("\x1b[A\x1b[<0;10;5M".to_bytes(), events)
```
