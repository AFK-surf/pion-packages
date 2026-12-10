# `ansi`

Terminal styles and text that contains escape sequences, for command-line
programs: colors and attributes with correct nesting, the color level a
stream supports, and display-width-aware `strip`, `width`, `slice`,
`truncate`, `wrap` and `pad`, plus OSC 8 hyperlinks and `sanitize` for text
you did not write.

- **Sans-IO, no `World`.** Every input is data (text, widths, environment
  values, whether a stream is a terminal). The program reads those with
  `std/term` and `std/os` and writes the result itself; see
  [`progress`'s README](../progress/README.md#putting-it-together) for the
  wiring.
- Pure Pion, `Send`-safe values, Wasm32 output byte-identical to native.
- Depends on `unicode_width` (display width) and `unicode_segment`
  (grapheme clusters).

```pion
import "ansi"

let level = ansi::detect_level(env)          // NoColor / Ansi16 / Ansi256 / TrueColor
let ok = ansi::Style::new().fg(ansi::Color::Ansi(2)).bold()
io_println(w, ansi::paint(ok, "done", level) + " " + ansi::truncate(name, 30, "…"))
```

## API

| Function | What it does | Counterpart |
| --- | --- | --- |
| `Color` = `Default`, `Ansi(0..15)`, `Indexed(0..255)`, `Rgb(r, g, b)` | A color | anstyle `Color`, lipgloss `Color` |
| `ColorLevel` = `NoColor`, `Ansi16`, `Ansi256`, `TrueColor`; `.enabled()` | What a stream can show | supports-color levels 0..3, termenv `Profile` |
| `Style::new()`, `.fg(c)` `.bg(c)` `.underline_color(c)` `.bold()` `.dim()` `.italic()` `.underline()` `.blink()` `.reverse()` `.hidden()` `.strike()`, `.is_plain()` | Build a style | anstyle `Style`, lipgloss `NewStyle()` |
| `Style::prefix(level)`, `Style::suffix(level)` | The bytes that switch the style on / off | anstyle `render()` / `render_reset()` |
| `paint(style, text, level)` | `text` in `style` (see *Nesting*) | chalk `chalk.red(text)`, lipgloss `Render` |
| `Color::downgrade(level)`, `rgb_to_256`, `rgb_to_16`, `index256_to_16`, `index256_to_rgb` | Color quantization (shared with `cellbuf`) | termenv `Profile.Convert`, anstyle-lossy |
| `ColorEnv::new(is_tty)`, `.var(name, value)`, `.args(argv)`, `.windows(build, vt_enabled)`; `color_env_vars()` | What color detection reads | — |
| `detect_level(env)` | The color level to use (see *Color detection*) | supports-color `supportsColor`, termenv `EnvColorProfile` |
| `strip(s)`, `tokens(s)`, `has_escapes(s)`, `sequence_end(s, i)` | Remove / split out escape sequences | strip-ansi, ansi-regex, console `AnsiCodeIterator` |
| `width(s, cjk?)` | Display width, escapes ignored | string-width, console `measure_text_width` |
| `slice(s, start, end?)` | Columns `start..end`, styles reopened and closed | slice-ansi |
| `truncate(s, max, ellipsis, position?, space?, prefer_space?)` | Cut to `max` columns | cli-truncate, console `truncate_str` |
| `wrap(s, width, hard?, trim?, word_wrap?)` | Wrap to `width` columns | wrap-ansi, reflow `wordwrap` |
| `reopen_lines(s)` | Make every line of styled text self-contained | wrap-ansi's row handling |
| `pad_end(s, w)`, `pad_start(s, w)`, `pad_center(s, w)` | Pad to `w` display columns | console `pad_str`, lipgloss `PlaceHorizontal` |
| `link(url, text)` | OSC 8 hyperlink, `Err` for an unsafe URL | terminal-link, termenv `Hyperlink` |
| `sanitize(s)` | Make untrusted text printable | Rust `escape_debug`, git `quote_path` |
| `MAX_COLUMNS` (65535) | Widths above this count as this | — |

`strs::pad_end` pads by scalar values; terminal-column padding lives here.

### Nesting

`paint` writes one SGR sequence per style component (foreground, background,
underline color, then attributes) and closes each with its own reset code
(39, 49, 59, 22, 23, 24, 25, 27, 28, 29), never with a full reset, so painted
text can sit inside other painted text. When the text already contains SGR
sequences, every outer component that such a sequence switches off — its
own close code, a shared one (22 ends both bold and dim) or a full reset
(`ESC[0m`, `ESC[m`) — is reopened right after it. chalk does the same for its
own close codes only; the full and combined resets are the addition. Line
breaks (`\n`, `\r\n`) close the style before and reopen it after, so each
line stands alone. At `NoColor`, or with a plain style, the text is returned
unchanged (attributes are not emitted either, like chalk at level 0).

### Color detection

`detect_level` is a pure function of `ColorEnv`. In order:

1. `NO_COLOR` set and not empty: `NoColor`. It beats every force.
2. Force: `FORCE_COLOR` (`true` or empty: 1, `false`: 0, digits: that exact
   level, capped at 3); otherwise the flags `--no-color`, `--no-colors`,
   `--color=false|never` (0) and `--color`, `--colors`, `--color=true|always`
   (1) before any `--`; otherwise `CLICOLOR_FORCE` set, not empty, not `0`
   (1). Force 0: `NoColor`.
3. `--color=16m|full|truecolor`: `TrueColor`; `--color=256`: `Ansi256`; a
   numeric `FORCE_COLOR`: exactly that level.
4. Azure Pipelines (`TF_BUILD` and `AGENT_NAME`): `Ansi16`.
5. Not forced and not a terminal, or `CLICOLOR=0`: `NoColor`.
6. From here the forced level is a minimum. `TERM=dumb`: the minimum.
   Windows: VT not enabled: the minimum; build ≥ 14931 `TrueColor`, ≥ 10586
   `Ansi256`, else `Ansi16`. `CI`: GitHub / Gitea Actions, CircleCI
   `TrueColor`; Travis, AppVeyor, GitLab, Buildkite, Drone, Codeship
   `Ansi16`; other CI the minimum. `TEAMCITY_VERSION` ≥ 9.1: `Ansi16`, else
   `NoColor`. `COLORTERM=truecolor|24bit`, `TERM` `xterm-kitty`,
   `xterm-ghostty`, `wezterm`: `TrueColor`. iTerm ≥ 3: `TrueColor`; older
   iTerm, Apple Terminal: `Ansi256`. `TERM` ending in `-256` / `-256color`:
   `Ansi256`. `TERM` starting with `screen`, `xterm`, `vt100`, `vt220`, `rxvt`
   or containing `color`, `ansi`, `cygwin`, `linux`, or `COLORTERM` set:
   `Ansi16`.
7. `TERM` unset or empty: the minimum (on POSIX no `TERM` means no color —
   cron, `env -i`). Any other `TERM` on a terminal: at least `Ansi16`.

This is supports-color 11.0.0 plus NO_COLOR (no-color.org), CLICOLOR and
CLICOLOR_FORCE (bixense.com/clicolors), `COLORTERM=24bit` (termenv) and the
Windows VT status. On a terminal, with only `NO_COLOR`, `CLICOLOR_FORCE` and
`TERM` set, `detect_level(...).enabled()` equals `std/term::color_enabled`
under its corrected rule (an unset `TERM` means color only on a Windows
console with VT on); the agreement table is in `src/detect_test.pion`.
Differences from supports-color: a non-empty `TERM` it does not know gives
`Ansi16` (supports-color: 0), to agree with `std/term`; NO_COLOR, CLICOLOR,
CLICOLOR_FORCE, `24bit` and the VT check are additions.

### Escape sequences

`strip`, `tokens`, `width` and everything else use one recognizer, a
linear-time port of ansi-regex 6.6.0: CSI (`ESC [` or C1 `U+009B`), OSC
(`ESC ]` or `U+009D`, ended by BEL or ST), DCS / SOS / PM / APC (ended by ST),
the Linux palette sequences and two-byte `ESC` sequences. A string payload
stops at CAN, SUB, ESC or any C1 control, so an unterminated sequence is
left as text and never swallows a later one; a sequence is removed whole or
not at all. Every attempt scans forward only to the next ESC / C1 byte, so a
string of any shape is processed in linear time (the ansi-regex ReDoS inputs
run in `text_test.pion`).

### What is escaped where

- `sanitize(s)` is the only function that makes untrusted text safe. It
  replaces every C0 control (ESC, BEL, BS, CR, LF, TAB ...), DEL, every C1
  control (U+0080..U+009F), the bidirectional formatting characters (U+061C,
  U+200E, U+200F, U+202A..U+202E, U+2066..U+2069), the line and paragraph
  separators U+2028 / U+2029, the invisible Default_Ignorable code points
  (U+00AD, U+034F, U+17B4..U+17B5, U+180E, U+200B, U+2060..U+206F, U+FEFF,
  U+FFF0..U+FFF8, U+1BCA0..U+1BCA3, U+1D173..U+1D17A, U+E0000..U+E0FFF
  except the variation selectors U+E0100..U+E01EF) and every byte that is
  not valid UTF-8 with a visible escape (`\x1b`, `\x0d`, `\u{9b}`,
  `\u{202e}`, `\u{200b}`, `\xff`). Kept, because text needs them to render:
  ZWNJ / ZWJ, variation selectors, Hangul fillers and tag characters inside
  an emoji tag sequence (a subdivision flag). Without it a file name or a
  server message can retitle the window, move the cursor to fake output,
  write the clipboard (OSC 52), or hide characters (`ad\u{200b}min` looks
  like `admin`). For every escaped and kept case a test checks that `width`
  equals the width `vt100::Terminal` draws.
- `link(url, text)` refuses a URL that is empty, longer than
  `LINK_MAX_URL_BYTES` or contains any control character (C0, DEL, C1): such
  a character could end the sequence early and start another. `text` is
  printed as given.
- `paint`, `slice`, `truncate`, `wrap`, `pad_*` and the `table` / `progress`
  packages print text as given: escape sequences in it are kept (that is how
  styled text passes through them). Run untrusted text through `sanitize`
  first.

### Width, slicing, truncation, wrapping

Widths are `unicode_width`'s (Unicode 16, East Asian Ambiguous narrow unless
`cjk=true`, control characters 0). `slice`, `truncate` and `wrap` never cut
inside a grapheme cluster or a wide glyph: a glyph that would straddle an
edge is left out. They reopen the styles and hyperlink active where the kept
part starts and close what is still open where it ends, each style with its
own reset code. Widths given as `Int` maximum, negative or zero are defined:
negative counts as 0, anything above `MAX_COLUMNS` as `MAX_COLUMNS`, so no
call can allocate gigabytes of padding.

`wrap` follows wrap-ansi 10.0.2 (words split at ASCII spaces; `hard` breaks
long words; `trim=false` keeps spaces; `word_wrap=false` fills rows). It does
not NFC-normalize (no normalization tables here). `cli`'s help wrapper
follows clap's rules and is not escape-aware, and `unicode_linebreak`'s UAX
#14 opportunities would change where wrap-ansi breaks, so neither is reused.

## Tests

`pionc test packages/ansi`: 50 tests. Red → Green: the tests were committed
first against stubs (45 of the first 49 failing), then the implementation.

| File | Source | What |
| --- | --- | --- |
| `src/vectors_strip_test.pion` | ansi-regex 6.6.0 `test.js` (strip-ansi 7.2.0 uses it) | Every string the suite feeds the regex, with its `replace(regex, '')` result: 2,362 cases plus 203 escape prefixes × 90 trailing characters; and every code point U+0000..U+10FFFF stays untouched |
| `src/vectors_width_test.pion` | string-width 9.0.0 `test.js` | 539 calls with upstream's result |
| `src/vectors_slice_test.pion` | slice-ansi 10.0.1 `test.js` | 2,469 calls |
| `src/vectors_truncate_test.pion` | cli-truncate 6.2.0 `test.js` | 1,446 calls |
| `src/vectors_wrap_test.pion` | wrap-ansi 10.0.2 `test.js` | 146 calls |
| `src/style_test.pion` | chalk 6.0.1 `test/chalk.js` | styles, nesting, line breaks, 16 / 256 / true color, underline colors; `cellbuf` quantizer checksums over all 2^24 colors |
| `src/detect_test.pion` | supports-color 11.0.0 `test.js` | every test (flags, FORCE_COLOR, CI, TERM, iTerm, Windows builds) + `std/term::color_enabled` agreement table |
| `src/text_test.pion` | ansi-regex `fixtures/redos.js`, the `prompt` package's sanitize cases, hand-written | hostile inputs, malformed sequences, sanitize (incl. Default_Ignorable, width = drawn width), link, pad, extremes |

The vector files are produced by `tools/regen.sh`: each upstream suite runs
with its entry point wrapped by a recorder, and every call the tests make is
saved with upstream's result (calls with lone surrogates, which UTF-8 cannot
hold, and inputs over 4 KiB, which the stress tests above cover, are left
out). Byte-for-byte: `strip`. Screen-level: for `slice`, `truncate` and
`wrap` the output and upstream's must give the same visible text and render
the same on a `vt100::Terminal` (every cell's text and style, the cursor, the
pen left afterwards) with the same hyperlink targets; escape bytes may
differ. Pinned lists in `src/upstream_test.pion` name the vectors that are
not compared, so neither list can grow:

- **Width policy** (string-width 73 / 539, slice 46, wrap 1, truncate 0):
  string-width measures some clusters differently from `unicode_width`
  (Unicode 17 vs 16 tables — Kirat Rai —, its Hangul syllable-block rule,
  stray emoji modifiers as swatches, lone regional indicators as 2,
  prepended concatenation marks). The width policy belongs to
  `unicode_width`; see the report.
- **Escape grammar** (slice 10, wrap 9): slice-ansi swallows malformed
  sequences (an unterminated OSC 8, a CSI without its final byte) that
  ansi-regex leaves as text; wrap-ansi knows only CSI and 7-bit OSC, so for
  it `ESC P ...`, `ESC _ ...` and `ESC # 8` are visible text, and it also
  NFC-normalizes. We follow ansi-regex everywhere so `strip`, `width` and
  the slicing functions agree.
- chalk maps palette color 255 (`#eeeeee`) to 37 at 16 colors; the shared
  nearest-VGA quantizer gives 97 (the closer color). Pinned in
  `style_test.pion`.

`wasm_smoke/` prints a digest that is byte-identical in Native debug,
Native release, Wasm32 debug and Wasm32 release (`694 B`, `sha256
82d1cbdcf014ee2615894a35588a98f56fddf4b0bc2e952f053382b9e519e4aa`).

## Benchmarks

`sh packages/ansi/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, shared
machine with a 1-minute load average of about 24–30 during the run; Node
v24.22.2, Rust `console` 0.16.1 `--release` LTO; 1 MiB colored-log corpus from
`bench/gen_corpus.py`, SGR only because `console` does not recognize OSC;
1 warm-up, 5 interleaved rounds; stdout SHA-256 identical):

| Workload | Node (ms) | Rust (ms) | Pion (ms) | Pion vs Node | Pion vs Rust | Peak RSS Node / Rust / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `strip` ×20 | 220.3 | 103.8 | **52.2** | **4.22×** | **1.99×** | 62.4 / 3.7 / 4.7 MiB |
| `width` ×20 | 1094.2 | 76.5 | **70.0** | **15.64×** | **1.09×** | 71.2 / 3.3 / 4.7 MiB |
| `truncate` to 40 ×10 | 2533.0 | **105.8** | 220.9 | **11.47×** | 0.48× | 82.4 / 3.7 / 4.8 MiB |
| `wrap` hard to 32 ×5 | 1269.9 | — | **156.7** | **8.10×** | — | 78.7 / — / 4.8 MiB |

`truncate` builds the grapheme/escape pieces of the whole line before
cutting it; `console` stops at the cut. `console` has no wrapper.
