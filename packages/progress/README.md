# `progress`

Progress bars and spinners for command-line programs, as plain data:
indicatif's templates, rate and ETA estimator and human-readable formats,
plus the pieces around them that indicatif keeps inside its draw target —
redrawing several bars in place, limiting redraws to 20 Hz, and printing
whole lines instead when the output is not a terminal.

- **Sans-IO, no `World`.** Every change and every render takes the current
  time in milliseconds; rendering returns text. The program reads the clock,
  the terminal size and writes the bytes (see *Putting it together*).
- Pure Pion, Wasm32 output byte-identical to native (the estimator's powers
  come from a table of 23 correctly rounded constants, so no `pow` is
  linked; a test checks them against `dmath::pow`). Depends on `ansi`,
  `unicode_width`, `unicode_segment`.

## API

| Item | What it does | Counterpart |
| --- | --- | --- |
| `Bar::new(total, now_ms)`, `Bar::spinner(now_ms)`, `Bar::bytes(Option[total], now_ms)` | A bar (`{wide_bar} {pos}/{len}`), a spinner (`{spinner} {msg}`), a download bar (with a total: bar, bytes, rate, ETA; without: bytes and rate) | indicatif `ProgressBar::new`, `new_spinner`, `ProgressStyle::default_bar` / `default_spinner` |
| `.template(Template)`, `.progress_chars(s)`, `.tick_chars(s)`, `.key(name, value)`, `.message(s)`, `.prefix(s)`, `.message_styled(s)`, `.prefix_styled(s)` | Look and content (`message` / `prefix` / `key` take plain text, the `_styled` forms text with escape sequences) | `ProgressStyle::template`, `progress_chars`, `tick_chars`, `with_key`; `set_message`, `set_prefix` |
| `.set_position(pos, now)`, `.inc(n, now)`, `.set_total(Option)`, `.tick(now)`, `.finish(now)`, `.abandon(now)`, `.reset(now)` | State changes | same names |
| `.position()`, `.total()`, `.is_finished()`, `.fraction()`, `.elapsed_ms(now)`, `.per_sec(now)`, `.eta_ms(now)` | Queries | `position`, `length`, `is_finished`, `ProgressState::fraction`, `elapsed`, `per_sec`, `eta` |
| `.lines(now, width, level)`, `.render(now, width, level)` | The bar as text for a `width`-column terminal | `ProgressStyle::format_state` |
| `Template::parse(s)` → `Result[Template, TemplateError]`; `Template::must(s)`; `TemplateError::message()` (also its `#into` `to_string`) | indicatif template syntax; `must` panics on an invalid template and is meant only for string literals in the program (use `parse` for templates from configuration or users) | `ProgressStyle::with_template`, `TemplateError` |
| `Estimator::new(now)`, `.record(steps, now)`, `.reset(now)`, `.steps_per_second(now)` | The rate estimator on its own | indicatif `Estimator` |
| `Frame::new()`, `.redraw_bars(bars, now, cols, level, max_rows?)`, `.finish_bars(...)`, `.redraw(lines, cols, max_rows?)`, `.finish(lines, cols, max_rows?)`, `.clear()`, `.rows()` | Replace the previous frame in place: bars as they render, or any text (split with `ansi::split_lines`) | indicatif `MultiProgress` / draw target |
| `Throttle::new(hz, now, burst?)`, `.should_draw(now)` | Redraw limiter (typically 20 Hz; burst 1 by default) | indicatif `RateLimiter` |
| `draw_mode(is_tty, term)` → `Live` / `Log` | Redraw in place or print lines | — |
| `LogPolicy::new(interval_ms)`, `.line(bar, now, width)` | When a non-terminal output gets a line | tqdm `mininterval`, cargo's non-TTY output |
| `format_bytes(n)`, `format_decimal_bytes(n)`, `format_count(n)`, `format_float(x, precision)`, `format_duration(ms)`, `format_duration_short(ms)`, `format_clock(ms)` | Human-readable values (`12.30 MiB`, `1.00 MB`, `1,234`, `7,654.321`, `3 minutes`, `3m`, `01:02:03`) | `HumanBytes`, `DecimalBytes`, `HumanCount`, `HumanFloatCount`, `HumanDuration` (`{}` / `{:#}`), `FormattedDuration` |

### Templates

`{key[:[<^>][width][!][.precision][.style][/alt_style]]}`, with `{{` / `}}`
for braces and `\n` for a second line, parsed by a port of indicatif's state
machine (same errors). Keys: `bar` (`width` columns, default 20),
`wide_bar` (the rest of the line), `spinner`, `msg`, `wide_msg`, `prefix`,
`pos`, `len`, `human_pos`, `human_len`, `percent`, `percent_precise`,
`bytes`, `total_bytes`, `decimal_bytes`, `decimal_total_bytes`,
`binary_bytes`, `binary_total_bytes`, `elapsed`, `elapsed_precise`,
`per_sec`, `bytes_per_sec`, `decimal_bytes_per_sec`, `binary_bytes_per_sec`,
`eta`, `eta_precise`, `duration`, `duration_precise`, and keys set with
`Bar::key` (a custom key shadows a built-in one of the same name, as in
indicatif). Styles are console's dotted names (`red`, `on_blue`, `bright`,
`bold`, `0`..`255`, `#rrggbb` ...), painted with `ansi` at the given level.
Custom keys take a value instead of a callback (Sans-IO: set it before
rendering).

A template is compiled into a list of segments when it is parsed: literal
text, and placeholders that carry the functions they need (the value, and
only when asked for, padding, the `!` cut and the style). The line is put
together from that list, so a message containing `{pos}` or `\x00` is just
text, and a program links only what its templates use: the presets link no
template parser, no style painter and no cluster slicer. Values are cut
(`{msg:10!}`, `{wide_msg}`) only between grapheme clusters, never inside an
emoji or a wide glyph.

Each line of a template is at most `width` columns wide. The columns the
fixed parts leave are split evenly between the line's `{wide_bar}` /
`{wide_msg}` placeholders, the leftmost getting the remainder; when the
fixed parts alone are wider than `width`, the line is cut there between
grapheme clusters, as if the terminal clipped it (indicatif lets such a
line wrap). A property test renders random templates at random widths,
including widths below the fixed parts, and checks the bound.

Messages, prefixes, custom key values, template literals and progress
characters are plain text by default: a tab
becomes spaces up to the next multiple of 8 columns of the value (as in a
`table` cell), and every other control character, ESC and line breaks
included, is shown the way `ansi::sanitize` shows it, so a file name or a
server message cannot move the cursor or break the frame. `message_styled` /
`prefix_styled` keep SGR and OSC 8 sequences (making other controls and
other sequences visible and expanding tabs only between them, through
`ansi::map_text`) and close
whatever the text leaves open; under a template style such a value is
painted with `ansi::paint_styled`, which they register.

### Estimate, edges and time

The rate is indicatif's double exponentially weighted average: a sample of
age `t` seconds keeps weight `0.1^(t/15)`, normalized for the time since the
first sample, and the time since the last update counts as a pause. The ETA
is what is left divided by that rate (0 while the rate is 0, when finished or
for a spinner). An ETA too large for Int64 milliseconds is Int64 max, and
`{eta}`, `{eta_precise}`, `{duration}` and `{duration_precise}` show it as
`-`; `format_duration*` and `format_clock` never overflow for any Int64.
`finish` and `abandon` freeze the elapsed time and the rate (the average
over the whole run), so the last frame does not keep counting. Positions
and the clock are the caller's: a position that goes backwards restarts the
estimate, a clock that goes backwards or stands still is ignored, so elapsed
time, rates and ETAs are never negative. A total of 0 counts as complete, a
position past the total shows 100%, negative totals, positions and
increments count as 0, positions and tick counts saturate at Int64 max, and
any width (also 0) renders.

### Frames, throttling and logs

`Frame::redraw_bars` draws the bars' lines as they are: a bar's lines are
single lines that close what they open, because every value a bar shows
was made plain or line-safe when it was set (a property test over random
templates, messages, prefixes and keys — including OSC strings holding line
breaks and unterminated sequences — pins this, and that `redraw_bars` gives
the same bytes as `redraw` of the same lines). `Frame::redraw` takes any
text and splits it with `ansi::split_lines` (no line ends inside an escape
sequence). Both return `CR`, `CSI n A` (up to the first row of the previous
frame), `CSI J` (erase to the end of the screen) and the new lines joined by
`CR LF`; the cursor stays at the end of the last line. Line heights are
counted the way the terminal wraps (`ansi::terminal_rows`: a line wider
than `cols` takes several rows, and a wide glyph that does not fit at the
end of a row moves whole to the next one, as `vt100` and xterm do), so a
frame that shrinks or wraps leaves nothing behind (checked on
`vt100::Terminal`: `terminal_rows` against the drawn rows, and frames whose
wide glyphs land on the right edge). With `max_rows` (the
terminal height) lines that would not fit are dropped, as indicatif does,
because rows that scrolled off cannot be erased. `finish` draws the last
frame followed by `CR LF`; `clear` erases the frame.

`Throttle` is indicatif's leaky bucket: one redraw per `1000 / hz` ms on
average with bursts of up to `burst`. The default burst is 1 (the first
frame at once, then at most one per interval); indicatif's 20 lets a fast
start draw 20 frames within a few milliseconds, so pass `burst=20` only to
match it. `draw_mode` picks `Log` for pipes, files, CI logs and `TERM=dumb`;
`LogPolicy` then gives the bar's lines at once, every `interval_ms` after
that, and once more when the bar is finished: escape sequences removed,
every other control character (a `CR` in a styled message, say) made
visible, each line ending in `\n`.

## Putting it together

`example/` is the program below: a colored table on stdout and a download
bar on stderr (data and progress on separate streams, each with its own
color level and width), redrawn in place on a terminal and logged as lines
when stderr is a pipe or a file. It uses `std/term` (terminal detection and
size, Windows VT) and `std/os` (`stderr_write_str`, `os_version` for the
Windows build) plus the `World` built-ins for the clock, the arguments and
the environment (`ColorEnv::from_lookup`), so it lives outside the package
(packages here cannot take `World`) and outside the workspace. CI
type-checks it in the main job (`pionc check --json packages/progress/example`,
with the pinned toolchain's standard library); it was also built and run on a
terminal and with stderr redirected.

```pion
///| README example: wire `ansi`, `table` and `progress` to a real terminal
///| with `std/term` and `std/os`. Data (the table) goes to stdout, progress
///| to stderr, each with the color level and width of its own stream.

import "ansi"
import "os"
import "progress"
import "table"
import "term"

///| Everything `ansi::detect_level` looks at for stream `fd`.
fn color_env(w : World, fd : Int) -> ansi::ColorEnv {
  let env = ansi::ColorEnv::from_lookup(term::is_terminal(w, fd), world_args(w), fn(k : String) -> Option[String] { env_get(w, k) })
  if !term::is_windows() {
    return env
  }
  match os::os_version(w) {
    Ok(v) => env.windows_version(v, term::enable_vt_output(w, fd))
    Err(_) => env.windows(0, term::enable_vt_output(w, fd))
  }
}

fn cols_of(w : World, fd : Int) -> Int {
  match term::size(w, fd) {
    Some(s) => s.cols
    None => 80
  }
}

fn err(w : World, s : String) -> Unit {
  let _ = os::stderr_write_str(w, s)
}

pub fn main(w : World) -> Int {
  // stdout: the data.
  let out_level = ansi::detect_level(color_env(w, 1))
  let ok = ansi::Style::new().fg(ansi::Color::Ansi(2))
  let t = table::Table::new([table::Column::new("NAME"), table::Column::new("SIZE").align(table::Right), table::Column::new("STATUS")])
  .border(table::Border::rounded())
  .header_style(ansi::Style::new().bold())
  .add_cells([table::Cell::new("core"), table::Cell::new(progress::format_bytes(1288490L)), table::Cell::new("ok").style(ok)])
  .add_cells([table::Cell::new("数据"), table::Cell::new(progress::format_bytes(73400320L)), table::Cell::new("ok").style(ok)])
  io_println(w, t.render_fit(out_level, cols_of(w, 1)))

  // stderr: the progress.
  let level = ansi::detect_level(color_env(w, 2))
  let cols = cols_of(w, 2)
  let total = 73400320L
  let live = progress::draw_mode(term::is_terminal(w, 2), env_get(w, "TERM")) == progress::Live
  let start = clock_now_ms(w)
  let bar = progress::Bar::bytes(Some(total), start)
  let frame = progress::Frame::new()
  let throttle = progress::Throttle::new(20, start)
  let log = progress::LogPolicy::new(1000L)
  let mut done = 0L
  while done < total {
    sleep_ms(w, 5) // stands in for real work
    done = done + 524288L
    let now = clock_now_ms(w)
    bar.set_position(done, now)
    if live && throttle.should_draw(now) {
      err(w, frame.redraw_bars([bar], now, cols, level))
    } else if !live {
      match log.line(bar, now, cols) {
        Some(line) => err(w, line)
        None => ()
      }
    }
  }
  let now = clock_now_ms(w)
  bar.finish(now)
  if live {
    err(w, frame.finish_bars([bar], now, cols, level))
  } else {
    match log.line(bar, now, cols) {
      Some(line) => err(w, line)
      None => ()
    }
  }
  0
}
```

## Tests

`pionc test packages/progress`: 54 tests. Red → Green: tests first against
stubs (36 of 37 failing), then the implementation; each review finding got
its failing test before the fix.

| File | Source | What |
| --- | --- | --- |
| `src/progress_test.pion` | indicatif (rev `e946637`) `src/format.rs` tests | every `HumanDuration`, `HumanCount`, bytes rounding and `HumanFloatCount` test (u64 maximum replaced by Int64 maximum) |
| `src/progress_test.pion` | indicatif `src/state.rs` tests | `test_steps_per_second`, `test_double_exponential_ave` (within 1e-12: upstream asserts exact equality with its libm `pow`), `test_estimator_rewind_position`, `test_reset_eta` |
| `src/progress_test.pion` | indicatif `src/style.rs` tests | `test_expand_template*` (keys, braces, unclosed templates, out-of-range numbers, trailing braces, width / alignment / style flags; colors checked on a `vt100::Terminal`) |
| `src/vectors_indicatif_test.pion` | indicatif rendering | 400 seeded states (12 templates, 6 bar character sets, totals up to Int64 max, positions past the total, spinners, finished bars, widths 10..120, CJK and emoji messages) drawn by indicatif into its in-memory terminal (`tools/indicatif_harness`) and by `Frame` + `Bar` into `vt100::Terminal`; the screens must match for indicatif's layout (lines wider than the terminal wrap), and our width-bounded line must be indicatif's line cut at the width |
| `src/progress_test.pion` | — | frames on `vt100::Terminal`: growing / shrinking multi-bar frames, wrapped lines, a 1,000-frame animation, the final frame; throttle; log mode; edge cases |
| `src/progress_test.pion` | review findings of PR #183 | wide glyphs at the right edge (P0-2), Int64-max durations and `-` ETAs (P0-3), a NUL or `{pos}` inside a message (P1-5), frozen elapsed / rate after `finish` (P1-6), cluster-safe `!` cuts with styles closed (P1-7), `TemplateError` with non-ASCII characters, `LogPolicy` with `CR` in a styled message, plain / styled messages and tab stops, `Bar::bytes(None)`, `Template::must`, the weight table against `dmath::pow` (and `tools/check_weights.py`: every entry correctly rounded); second review: wide placeholders sharing the space, styled values under template styles, plain template literals and progress characters; properties: no line wider than `width` over random templates and widths, styled values keep their escape sequences and every line ends at the default pen |

The formatters are also checked against indicatif on 200,000 pseudo-random
values by the benchmark (identical output).

`wasm_smoke/` is byte-identical in Native debug, Native release, Wasm32
debug and Wasm32 release (`1935 B`, `sha256
20eafbe0d7a533ac79192fb12a6fc64e8fb7b0efaa5e49851b1f4b452da33525`).

## Size

`size_bar/` redraws a default `Bar::new` in a `Frame`, `size_spinner/` a
default `Bar::spinner`.

| Probe | Platform | `.text` | read-only data | file |
| --- | --- | ---: | ---: | ---: |
| default bar + `Frame` | macOS arm64 | 37,736 | 14,158 | 109,704 |
| default spinner + `Frame` | macOS arm64 | 41,896 | 14,382 | 110,176 |
| default bar + `Frame` | Linux x86-64 | 51,268 | 14,784 | 97,496 |
| default spinner + `Frame` | Linux x86-64 | 54,148 | 15,040 | 100,984 |

Release builds with the pinned compiler (`pion@4dccb291`); `.text` is code,
read-only data is `__const` + `__cstring` (macOS) / `.rodata` (Linux), file
is the whole executable. An empty `hello` program is 6,076 / 652 / 51,784
bytes on macOS arm64. The Linux numbers are from a Debian 13 x86-64 host;
the GitHub `ubuntu-latest` runner, where CI builds the probes and fails
when `.text` exceeds its bound, links 0.5–1.6 KB more (its sizes are in
the CI log; bounds and where they were measured are in
`scripts/check_text_size.py`).

A preset template links only its own value functions; the template parser,
style painting, `!` cuts and `{wide_msg}` fitting come in with
`Template::parse` / `must`, the escape-aware painter and slicer with
`message_styled` / `prefix_styled`. The probes draw with
`Frame::redraw_bars` / `finish_bars`, which take the bars' own lines as
they are; `Frame::redraw` / `finish` on arbitrary text add the line
splitter (`ansi::split_lines`, with `sanitize`: about 3.6 KB). Keeping every
line within `width` (cutting between grapheme clusters) costs about 3.6 KB
of the macOS `.text`. The read-only data is mostly the `unicode_segment`
and `unicode_width` tables for grapheme clusters and widths of messages and
frame rows (multi-level tries since #186; about 87 KB before).

## Benchmarks

`sh packages/progress/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`,
shared machine under heavy load (1-minute load average about 48–65 on 18 cores), so absolute times are noisy; Rust indicatif rev `e946637` `--release` LTO;
200,000 pseudo-random values × 7 formatters; 1 warm-up, 5 interleaved
rounds; stdout SHA-256 identical):

| Workload | Rust (ms) | Pion (ms) | ns/op Rust / Pion | Pion vs Rust | Peak RSS Rust / Pion |
| --- | ---: | ---: | ---: | ---: | --- |
| 7 formatters × 200,000 values | **206.7** | 240.0 | 147.6 / 171.5 | 0.86× | 2.14 / 1.95 MiB |

Pion formats `{:.N}` exactly with a small big integer (`src/fixed.pion`);
Rust uses its own float formatting. indicatif renders bars only through its
clock-driven draw target, so bar rendering is compared by the 400 rendered
states above rather than timed.

## Using it together with the other terminal packages

When a project depends on several of `cli`, `ansi`, `table`, `progress`, `prompt` (and `vt100`, `cellbuf`), declare `unicode_width` and `unicode_segment` in its root `pion.toml` as well (`pionc add unicode_width` and `pionc add unicode_segment`): a shared dependency that reaches the project through packages released on different commits is otherwise built and linked once per commit, and the root declaration makes it one copy. These packages are released together on one commit (`scripts/check_index_compat.py` checks it), so taking all of them from the index gives one copy already; the root declaration keeps it so when some of them come from elsewhere.

## Releases

- **0.2.0** (exposes the dependency's types in its own API, so a minor release): released against ansi 0.2.0, the versions the index serves (the previous release was built against older ones and no longer resolves together with them).
