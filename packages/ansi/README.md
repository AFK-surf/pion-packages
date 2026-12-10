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

`paint` takes plain text: an escape sequence in it is shown (`\x1b[0m`), not
executed. To paint text that is already colored — another painted string, a
tool's colored output — use `paint_styled`, which keeps the inner styles
and reopens the outer one after them. For plain text both give the same
bytes; only `paint_styled` links the escape-sequence state machine.

## API

| Function | What it does | Counterpart |
| --- | --- | --- |
| `Color` = `Default`, `Ansi(0..15)`, `Color::indexed(0..255)`, `Color::rgb(r, g, b)`; `Indexed(p)` / `Rgb(c)` match with `p.index()`, `c.r()` `c.g()` `c.b()` | A color. `indexed` and `rgb` work out the nearer palette and basic color when the color is made, so only programs that build one link the quantization | anstyle `Color`, lipgloss `Color` |
| `ColorLevel` = `NoColor`, `Ansi16`, `Ansi256`, `TrueColor`; `.enabled()` | What a stream can show | supports-color levels 0..3, termenv `Profile` |
| `Style::new()`, `.fg(c)` `.bg(c)` `.underline_color(c)` `.bold()` `.dim()` `.italic()` `.underline()` `.blink()` `.reverse()` `.hidden()` `.strike()`, `.is_plain()` | Build a style | anstyle `Style`, lipgloss `NewStyle()` |
| `Style::prefix(level)`, `Style::suffix(level)` | The bytes that switch the style on / off | anstyle `render()` / `render_reset()` |
| `paint(style, text, level)` | Plain `text` in `style`; controls other than `\n` / `\r\n` / `\t` shown as `sanitize` shows them | chalk `chalk.red(text)`, lipgloss `Render` |
| `paint_styled(style, text, level)` | `text` that may contain SGR / OSC 8 sequences in `style` (see *Nesting*) | chalk `chalk.red(text)` around colored text |
| `Color::downgrade(level)`, `rgb_to_256`, `rgb_to_16`, `index256_to_16`, `index256_to_rgb` | Color quantization (shared with `cellbuf`); `downgrade` only reads what `indexed` / `rgb` worked out | termenv `Profile.Convert`, anstyle-lossy |
| `ColorEnv::from_lookup(is_tty, argv, lookup)`, `ColorEnv::new(is_tty)`, `.var(name, value)`, `.args(argv)`, `.windows(build, vt_enabled)`, `.windows_version(os_version, vt_enabled)`; `color_env_vars()` | What color detection reads: `lookup` is called for the variables in `color_env_vars()` (e.g. `fn(k) { env_get(w, k) }`); `windows_version` takes `std/os`'s `os::os_version` string (`"10.0.19045"`) | — |
| `detect_level(env)` | The color level to use (see *Color detection*) | supports-color `supportsColor`, termenv `EnvColorProfile` |
| `strip(s)`, `tokens(s)`, `has_escapes(s)`, `sequence_end(s, i)` | Remove / split out escape sequences | strip-ansi, ansi-regex, console `AnsiCodeIterator` |
| `strip_styles(s)` | Remove only the style sequences — SGR and OSC 8 without a line break inside, exactly what `map_text` / `paint_styled` keep (one shared test) — other sequences stay as text; lighter than `strip`, which links the whole escape grammar | — |
| `split_lines(s)` | The lines of styled text: breaks at `\n` / `\r\n` outside escape sequences only; a sequence holding a raw line break is shown as text | — |
| `map_text(s, f)` | Apply `f` to the text between style sequences, keeping each SGR / OSC 8 sequence byte for byte; any other sequence, or one holding a line break, goes to `f` as text | — |
| `width(s, cjk?)` | Display width, escapes ignored, per grapheme cluster (what a terminal draws) | string-width, console `measure_text_width` |
| `slice(s, start, end?)` | Columns `start..end`, styles reopened and closed | slice-ansi |
| `truncate(s, max, ellipsis, position?, space?, prefer_space?)` | Cut to `max` columns | cli-truncate, console `truncate_str` |
| `wrap(s, width, hard?, trim?, word_wrap?)` | Wrap to `width` columns | wrap-ansi, reflow `wordwrap` |
| `reopen_lines(s)` | Make every line of styled text self-contained | wrap-ansi's row handling |
| `split_at_width(s, cols, at_least_one?)` | Split at a column, between grapheme clusters; both halves self-contained | comfy-table `split_long_word` (escape-aware) |
| `terminal_rows(line, cols)` | Rows a line takes on a `cols`-wide terminal (auto-wrap, wide glyphs that do not fit move to the next row) | — |
| `pad_end(s, w)`, `pad_start(s, w)`, `pad_center(s, w)` | Pad to `w` display columns | console `pad_str`, lipgloss `PlaceHorizontal` |
| `link(url, text)` | OSC 8 hyperlink, `Err(LinkError)` for an unsafe URL (`#into` `to_string`, so `?` works in a `Result[_, String]` function) | terminal-link, termenv `Hyperlink` |
| `sanitize(s)` | Make untrusted text printable | Rust `escape_debug`, git `quote_path` |
| `MAX_COLUMNS` (65535) | Widths above this count as this | — |

`strs::pad_end` pads by scalar values; terminal-column padding lives here.

### Nesting and self-contained lines

`paint` and `paint_styled` write one SGR sequence per style component
(foreground, background, underline color, then attributes) and close each
with its own reset code (39, 49, 59, 22, 23, 24, 25, 27, 28, 29), never with
a full reset, so painted text can sit inside other painted text.

`paint` treats its text as plain: ESC, a lone CR, C1 controls, bidi
overrides and invisible format characters are shown the way `sanitize`
shows them, so nothing in the text can switch a style on or off; line
breaks close and reopen the style; tabs are kept (a tab cannot change a
style, and only the terminal knows the column it starts at). `paint_styled`
runs text that already contains SGR or OSC 8 sequences through the same
state machine as `slice`, `truncate` and `wrap`: each SGR sequence is applied
parameter by parameter (`ESC[0;32m` is "everything off, then green"), and
after it every outer component that is no longer active — switched off by
its own close code, a shared one (22 ends both bold and dim), a full reset
(`ESC[0m`, `ESC[m`) or a new color of the same kind — is reopened. chalk does
this for its own close codes only.

Invariant shared by `paint`, `paint_styled`, `slice`, `truncate`, `wrap`, `reopen_lines` and
`split_at_width`: **every line of the result is self-contained**. At each
line break (`\n`, `\r\n`) and at the end, everything still open — the outer
style, styles the text opened and did not close, a hyperlink — is closed,
and after a break reopened. A line printed on its own, or next to a table
border, never inherits or leaks a style. A property test over random styled
text checks this on a `vt100::Terminal` for all seven functions, and a
second one that `paint` and `paint_styled` give the same bytes for random
plain text at every level (`review_test.pion`). At `NoColor`, or with a
plain style, no style is emitted (like chalk at level 0): `paint_styled`
returns the text with only `split_lines`' line-safety applied (a sequence
holding a raw line break shown as text, everything else unchanged), `paint`
the text with its controls made visible.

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
6. From here the result is at least the forced level (the minimum; 0 when
   nothing forced). `TERM=dumb`: the minimum.
   Windows: VT not enabled: the minimum; build ≥ 14931 `TrueColor`, ≥ 10586
   `Ansi256`, else `Ansi16`. `CI`: GitHub / Gitea Actions, CircleCI
   `TrueColor`; Travis, AppVeyor, GitLab, Buildkite, Drone, Codeship
   `Ansi16`; other CI the minimum. `TEAMCITY_VERSION` ≥ 9.1: `Ansi16`, else
   the minimum. `COLORTERM=truecolor|24bit`, `TERM` `xterm-kitty`,
   `xterm-ghostty`, `wezterm`: `TrueColor`. iTerm ≥ 3: `TrueColor`; older
   iTerm, Apple Terminal: `Ansi256`. `TERM` ending in `-256` / `-256color`:
   `Ansi256`. `TERM` starting with `screen`, `xterm`, `vt100`, `vt220`, `rxvt`
   or containing `color`, `ansi`, `cygwin`, `linux`, or `COLORTERM` set:
   `Ansi16`.
7. `TERM` unset or empty: the minimum (on POSIX no `TERM` means no color —
   cron, `env -i`). Any other `TERM` on a terminal: at least `Ansi16`.

This is supports-color 11.0.0 plus NO_COLOR (no-color.org), CLICOLOR and
CLICOLOR_FORCE (bixense.com/clicolors), `COLORTERM=24bit` (termenv) and the
Windows VT status. For the three variables `std/term::color_enabled` also
reads, `detect_level(...).enabled()` follows this rule: `NO_COLOR` non-empty
off; `CLICOLOR_FORCE` non-empty and not `0` on; not a terminal or
`TERM=dumb` off; `TERM` unset or empty on only on a Windows console with VT
output on (POSIX: no `TERM` means no color); any other `TERM` on (table in
`src/detect_test.pion`). Differences from supports-color: a non-empty `TERM`
it does not know gives `Ansi16` (supports-color: 0); NO_COLOR, CLICOLOR,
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
run in `text_test.pion`). `paint_styled` needs only SGR and OSC 8 and finds them
with a small scanner instead of the full grammar; a differential test checks
it finds exactly the SGR / OSC 8 sequences `tokens` finds on every
ansi-regex vector.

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
  `LINK_MAX_URL_BYTES`, not valid UTF-8 (`InvalidUtf8`), or contains a
  control code point (C0, DEL, or C1 U+0080..U+009F, raw or as the two
  UTF-8 bytes `C2 80`..`C2 9F`): such a character could end the sequence
  early and start another. `text` is printed as given.
- `paint` makes controls visible like `sanitize` (keeping line breaks and
  tabs). `paint_styled`, `slice`, `truncate`, `wrap` and `pad_*` print text
  as given: escape sequences in it are kept (that is how styled text passes
  through them); run untrusted text through `sanitize` first. The `table`
  and `progress` packages follow `paint`: cell text, messages and prefixes
  are plain by default, and styled text needs the explicit
  `Cell::styled_text` / `message_styled` / `prefix_styled`.
- Any transformation that changes characters of text that may carry styles
  (Markdown escaping, making controls visible, expanding tabs) goes through
  `map_text`, which applies it between the style sequences only. A property
  test checks that SGR and OSC 8 sequences come out byte for byte. Any
  other sequence — a cursor movement or erase, a title or clipboard OSC —
  and a sequence holding a raw line break (which line-oriented output would
  cut in two) go to the transformation as text, so the styled entry points
  of `table` and `progress` show them instead of sending them.
- Likewise, where styled text breaks into lines is decided in one place,
  one line iterator inside `ansi` (only it compares bytes with LF / CR), on
  which `split_lines`, `reopen_lines` / `wrap`, `paint` and `paint_styled`
  are built: breaks only at `\n` / `\r\n` outside escape sequences, with a
  sequence that holds a raw LF or CR (an OSC string may) shown as text, so
  no line ends inside a sequence and swallows what follows. `wrap`,
  `reopen_lines`, `paint_styled`, `table` cells and `progress` frames go
  through it. A property test with such sequences checks every resulting
  line on `vt100`: it holds no CR / LF, draws exactly its own visible text
  (nothing overwritten, nothing swallowed) and ends at the default pen.

### Width, slicing, truncation, wrapping

Widths are `unicode_width`'s (Unicode 16, East Asian Ambiguous narrow unless
`cjk=true`, control characters 0). `slice`, `truncate` and `wrap` never cut
inside a grapheme cluster or a wide glyph: a glyph that would straddle an
edge is left out. They reopen the styles and hyperlink active where the kept
part starts and close what is still open where it ends, each style with its
own reset code. `truncate`'s result is never wider than `max`: an ellipsis
as wide as `max` or wider is itself cut to `max` (and a space is added
before it only when that still fits). Widths given as `Int` maximum, negative or zero are defined:
negative counts as 0, anything above `MAX_COLUMNS` as `MAX_COLUMNS`, so no
call can allocate gigabytes of padding.

`wrap` follows wrap-ansi 10.0.2 (words split at ASCII spaces; `hard` breaks
long words; `trim=false` keeps spaces; `word_wrap=false` fills rows). It does
not NFC-normalize (no normalization tables here). `cli`'s help wrapper
follows clap's rules and is not escape-aware, and `unicode_linebreak`'s UAX
#14 opportunities would change where wrap-ansi breaks, so neither is reused.

## Tests

`pionc test packages/ansi` runs them. Red → Green: the tests were committed
first against stubs (45 of the first 49 failing), then the implementation;
each review finding below got its failing test before the fix.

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
| `src/review_test.pion` | review findings of PR #183 | self-contained lines (property test over seeded random styled text for `paint`, `paint_styled`, `wrap`, `reopen_lines`, `slice`, `truncate`, `split_at_width` on `vt100`), `paint` = `paint_styled` on random plain text at every level, `paint` showing escapes as text, `map_text` keeping every sequence (property), `split_lines` never ending a line inside a sequence and every line of `paint` / `paint_styled` / `wrap` / `reopen_lines` drawing what follows it (property), `truncate` / `slice` width bounds (property), `sanitize` width = drawn width over random controls and clusters (property), `paint_styled` scanner vs `tokens` on every strip vector, `link` with raw C1 / invalid UTF-8, TEAMCITY minimum, `truncate` width bound, `terminal_rows` vs `vt100`, `from_lookup` / `windows_version` |

The vector files are produced by `tools/regen.sh`: each upstream suite runs
with its entry point wrapped by a recorder, and every call the tests make is
saved with upstream's result (calls with lone surrogates, which UTF-8 cannot
hold, and inputs over 4 KiB, which the stress tests above cover, are left
out). Byte-for-byte: `strip`. Screen-level: for `slice`, `truncate` and
`wrap` the output and upstream's must give the same visible text and render
the same on a `vt100::Terminal` (every cell's text and style, the cursor, the
pen left afterwards) with the same hyperlink targets; escape bytes may
differ; our output must also leave the default pen (every line closes what
it opened). Pinned lists in `src/upstream_test.pion` name the vectors that are
not compared, so neither list can grow:

- **Width policy** (string-width 64 / 539, slice 24 skipped + 12 compared
  and pinned, wrap 1, truncate 0): `width` counts each extended grapheme
  cluster at its `unicode_width::grapheme_width` (at most 2), the way a
  terminal and `vt100` draw it; string-width sums inside some clusters
  (Devanagari conjuncts, an emoji modifier after a non-emoji base, prepended
  concatenation marks) and measures others differently (Unicode 17 vs 16
  tables — Kirat Rai —, lone regional indicators as 2). slice-ansi also cuts
  a Hangul jamo sequence (`ᄀ가`) between its code points, which UAX #29
  keeps together. Until 0.2.0 `width` summed per scalar
  (`unicode_width::str_width`) and could disagree with what it draws, e.g.
  a flag followed by ZWJ and an emoji measured 2 where 4 columns are drawn.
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
Native release, Wasm32 debug and Wasm32 release (`752 B`, `sha256
615efe72c85c03a1533fc70d4a95d49c7f6fb0f75cbc37e0c803f8b44caba51e`).

## Size

`size/` is the smallest real use: `detect_level` plus one `paint`; `size_paint16/` is one
`paint` with a 16-color style at a fixed level (no detection).

| Probe | Platform | `.text` | read-only data | file |
| --- | --- | ---: | ---: | ---: |
| `paint` + `detect_level` | macOS arm64 | 25,088 (0.1.0: 27,280) | 4,086 | 73,088 |
| `paint` + `detect_level` | Linux x86-64 | 36,996 (0.1.0: 39,412) | 4,640 | 68,208 |
| `paint`, 16 colors | macOS arm64 | 18,272 (0.1.0: 20,456) | 1,446 | 71,656 |
| `paint`, 16 colors | Linux x86-64 | 23,603 (0.1.0: 25,955) | 1,888 | 42,616 |

Release builds with the pinned compiler (`pion@4dccb291`); `.text` is code,
read-only data is `__const` + `__cstring` (macOS) / `.rodata` (Linux), file
is the whole executable. An empty `hello` program is 6,076 / 652 / 51,784
bytes on macOS arm64. The Linux numbers are from a Debian 13 x86-64 host;
the GitHub `ubuntu-latest` runner, where CI builds the probes and fails
when `.text` exceeds its bound, links 0.5–1.6 KB more (its sizes are in
the CI log; bounds and where they were measured are in
`scripts/check_text_size.py`). The gate also fails if `size_paint16` links
any of the quantization functions. The 0.1.0 numbers are with `pion@38caa7f`;
that compiler links 0.2.0 to 24,960 / 36,916 (`paint` + `detect_level`) and
18,136 / 23,459 (16 colors) bytes of `.text` (macOS / Linux).

`paint` takes plain text, so it links no escape parser: on macOS the
`paint` + `detect_level` probe is 1,332 bytes of `sanitize` (plus 850 for
its UTF-8 and Default_Ignorable checks), about 5.6 KB of color detection,
about 3.0 KB of style rendering (`Style::prefix` / `suffix`, which write the
escape bytes directly, and `paint`), 0.6 KB for the shared line iterator, and the runtime
and `main` (6,076 bytes for `hello`). Color quantization (about 1.8 KB) is
linked only by `Color::indexed` / `Color::rgb`. `paint_styled` brings in the
SGR / OSC 8 state machine (about 10 KB) only for programs that call it;
`wrap`, `slice`, `truncate`, `link` and the full escape grammar are likewise
linked only when used.

## From 0.1.0 to 0.2.0

0.2.0 makes the 256-color / RGB quantization cost nothing in programs that only use the
16 basic colors: a 256-color or RGB color is now made by a constructor, which works out
its lower-level forms once.

| 0.1.0 | 0.2.0 |
| --- | --- |
| `Color::Indexed(i)` | `Color::indexed(i)` (`i` clamped to `0..255`) |
| `Color::Rgb(r, g, b)` | `Color::rgb(r, g, b)` (channels clamped to `0..255`) |
| `match c { Indexed(i) => ... }` | `Indexed(p) => p.index()` |
| `match c { Rgb(r, g, b) => ... }` | `Rgb(c) => c.r(), c.g(), c.b()` |

`Color::Indexed(...)` / `Color::Rgb(...)` written by hand no longer compile (`Palette` and
`Rgb24` have private fields), so no color can skip the work and silently show unconverted
at a lower level. Two colors built from out-of-range channels that clamp to the same value
are now equal (0.1.0 kept the raw numbers and clamped when rendering). Output is byte for
byte the same as 0.1.0 at every level (`strip_styles_test.pion` checks every palette index
and an RGB grid against the 0.1.0 formulas). New: `strip_styles`. `width` now counts per grapheme cluster (it summed per scalar), so it
gives the columns the text takes on a terminal; text whose clusters join across scalars
(ZWJ after a flag, conjuncts, an emoji modifier after a letter) measures differently.

## Benchmarks

`sh packages/ansi/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, shared
machine under heavy load (1-minute load average about 48–65 on 18 cores), so absolute times are noisy; Node v24.22.2, Rust `console` 0.16.1 `--release` LTO; 1 MiB
colored-log corpus from `bench/gen_corpus.py`, SGR only because `console`
does not recognize OSC; 1 warm-up, 5 interleaved rounds; stdout SHA-256
identical):

| Workload | Node (ms) | Rust (ms) | Pion (ms) | Pion vs Node | Pion vs Rust | Peak RSS Node / Rust / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `strip` ×20 | 4160.4 | 693.9 | **328.9** | **12.65×** | **2.11×** | 62.5 / 3.7 / 4.7 MiB |
| `width` ×20 | 23998.1 | **648.7** | 678.8 | **35.36×** | 0.96× | 72.3 / 3.2 / 4.8 MiB |
| `truncate` to 40 ×10 | 10889.9 | **290.1** | 692.7 | **15.72×** | 0.42× | 84.1 / 3.7 / 4.8 MiB |
| `wrap` hard to 32 ×5 | 2504.7 | — | **218.3** | **11.47×** | — | 80.3 / — / 4.8 MiB |

An earlier run on the same machine under lighter load (load average about
24–30) gave `strip` 1.99×, `width` 1.09× and `truncate` 0.48× vs Rust: the
`width` row is within noise of parity. `truncate` builds the grapheme /
escape pieces of the whole line before cutting it; `console` stops at the
cut. `console` has no wrapper.

## Using it together with the other terminal packages

When a project depends on several of `cli`, `ansi`, `table`, `progress`, `prompt` (and `vt100`, `cellbuf`), declare `unicode_width` and `unicode_segment` in its root `pion.toml` as well (`pionc add unicode_width` and `pionc add unicode_segment`): a shared dependency that reaches the project through packages released on different commits is otherwise built and linked once per commit, and the root declaration makes it one copy. These packages are released together on one commit (`scripts/check_index_compat.py` checks it), so taking all of them from the index gives one copy already; the root declaration keeps it so when some of them come from elsewhere.

## Releases

- **0.2.1** (no API change): released on the same commit as the other terminal packages that share `unicode_width` / `unicode_segment` (`ansi`, `vt100`, `prompt`, `table`, `progress`, `cellbuf`, `cli`), so a project that takes them from the index gets one copy of each shared package.
