# `progress`

Progress bars and spinners for command-line programs, as plain data:
indicatif's templates, rate and ETA estimator and human-readable formats,
plus the pieces around them that indicatif keeps inside its draw target —
redrawing several bars in place, limiting redraws to 20 Hz, and printing
whole lines instead when the output is not a terminal.

- **Sans-IO, no `World`.** Every change and every render takes the current
  time in milliseconds; rendering returns text. The program reads the clock,
  the terminal size and writes the bytes (see *Putting it together*).
- Pure Pion, Wasm32 output byte-identical to native (powers come from
  `dmath`'s fdlibm `pow`). Depends on `ansi`, `dmath`, `unicode_width`,
  `unicode_segment`.

## API

| Item | What it does | Counterpart |
| --- | --- | --- |
| `Bar::new(total, now_ms)`, `Bar::spinner(now_ms)`, `Bar::bytes(total, now_ms)` | A bar (`{wide_bar} {pos}/{len}`), a spinner (`{spinner} {msg}`), a download bar | indicatif `ProgressBar::new`, `new_spinner`, `ProgressStyle::default_bar` / `default_spinner` |
| `.template(Template)`, `.progress_chars(s)`, `.tick_chars(s)`, `.key(name, value)`, `.message(s)`, `.prefix(s)` | Look and content | `ProgressStyle::template`, `progress_chars`, `tick_chars`, `with_key`; `set_message`, `set_prefix` |
| `.set_position(pos, now)`, `.inc(n, now)`, `.set_total(Option)`, `.tick(now)`, `.finish(now)`, `.abandon(now)`, `.reset(now)` | State changes | same names |
| `.position()`, `.total()`, `.is_finished()`, `.fraction()`, `.elapsed_ms(now)`, `.per_sec(now)`, `.eta_ms(now)` | Queries | `position`, `length`, `is_finished`, `ProgressState::fraction`, `elapsed`, `per_sec`, `eta` |
| `.lines(now, width, level)`, `.render(now, width, level)` | The bar as text for a `width`-column terminal | `ProgressStyle::format_state` |
| `Template::parse(s)` → `Result[Template, TemplateError]`; `TemplateError::message()` | indicatif template syntax | `ProgressStyle::with_template`, `TemplateError` |
| `Estimator::new(now)`, `.record(steps, now)`, `.reset(now)`, `.steps_per_second(now)` | The rate estimator on its own | indicatif `Estimator` |
| `Frame::new()`, `.redraw(lines, cols, max_rows?)`, `.finish(lines, cols, max_rows?)`, `.clear()`, `.rows()` | Replace the previous frame in place | indicatif `MultiProgress` / draw target |
| `Throttle::new(hz, now)`, `.should_draw(now)` | Redraw limiter, default use 20 Hz | indicatif `RateLimiter` |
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
`Bar::key`. Styles are console's dotted names (`red`, `on_blue`, `bright`,
`bold`, `0`..`255`, `#rrggbb` ...), painted with `ansi` at the given level.
Custom keys take a value instead of a callback (Sans-IO: set it before
rendering).

### Estimate, edges and time

The rate is indicatif's double exponentially weighted average: a sample of
age `t` seconds keeps weight `0.1^(t/15)`, normalized for the time since the
first sample, and the time since the last update counts as a pause. The ETA
is what is left divided by that rate (0 while the rate is 0, when finished or
for a spinner). Positions and the clock are the caller's: a position that
goes backwards restarts the estimate, a clock that goes backwards or stands
still is ignored, so elapsed time, rates and ETAs are never negative. A total
of 0 counts as complete, a position past the total shows 100%, negative
totals, positions and increments count as 0, positions saturate at Int64
max, and any width (also 0) renders.

### Frames, throttling and logs

`Frame::redraw` returns `CR`, `CSI n A` (up to the first row of the previous
frame), `CSI J` (erase to the end of the screen) and the new lines joined by
`CR LF`; the cursor stays at the end of the last line. Line heights are
counted in terminal rows (a line wider than `cols` takes several), so a
frame that shrinks or wraps leaves nothing behind. With `max_rows` (the
terminal height) lines that would not fit are dropped, as indicatif does,
because rows that scrolled off cannot be erased. `finish` draws the last
frame followed by `CR LF`; `clear` erases the frame.

`Throttle` is indicatif's leaky bucket: one redraw per `1000 / hz` ms on
average with bursts of up to 20. `draw_mode` picks `Log` for pipes, files,
CI logs and `TERM=dumb`; `LogPolicy` then gives a plain line (escape
sequences stripped, no `CR`, ending in `\n`) at once, every `interval_ms`
after that, and once more when the bar is finished.

## Putting it together

`example/` is the program below: a colored table on stdout and a download
bar on stderr (data and progress on separate streams, each with its own
color level and width), redrawn in place on a terminal and logged as lines
when stderr is a pipe or a file. It uses `std/term` (terminal detection and
size, Windows VT) and `std/os` (`stderr_write_str`) plus the `World`
built-ins for the clock and the environment, so it lives outside the package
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
  let mut env = ansi::ColorEnv::new(term::is_terminal(w, fd)).args(world_args(w))
  if term::is_windows() {
    env = env.windows(0, term::enable_vt_output(w, fd))
  }
  for name in ansi::color_env_vars() {
    match env_get(w, name) {
      Some(v) => env = env.var(name, v)
      None => ()
    }
  }
  env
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
  .border(table::Rounded)
  .header_style(ansi::Style::new().bold())
  .add_row(["core", progress::format_bytes(1288490L), ansi::paint(ok, "ok", out_level)])
  .add_row(["数据", progress::format_bytes(73400320L), ansi::paint(ok, "ok", out_level)])
  io_println(w, t.render(out_level, width=cols_of(w, 1)))

  // stderr: the progress.
  let level = ansi::detect_level(color_env(w, 2))
  let cols = cols_of(w, 2)
  let total = 73400320L
  let live = progress::draw_mode(term::is_terminal(w, 2), env_get(w, "TERM")) == progress::Live
  let start = clock_now_ms(w)
  let bar = progress::Bar::bytes(total, start)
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
      err(w, frame.redraw([bar.render(now, cols, level)], cols))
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
    err(w, frame.finish([bar.render(now, cols, level)], cols))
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

`pionc test packages/progress`: 38 tests. Red → Green: tests first against
stubs (36 of 37 failing), then the implementation.

| File | Source | What |
| --- | --- | --- |
| `src/progress_test.pion` | indicatif (rev `e946637`) `src/format.rs` tests | every `HumanDuration`, `HumanCount`, bytes rounding and `HumanFloatCount` test (u64 maximum replaced by Int64 maximum) |
| `src/progress_test.pion` | indicatif `src/state.rs` tests | `test_steps_per_second`, `test_double_exponential_ave` (within 1e-12: upstream asserts exact equality with its libm `pow`), `test_estimator_rewind_position`, `test_reset_eta` |
| `src/progress_test.pion` | indicatif `src/style.rs` tests | `test_expand_template*` (keys, braces, unclosed templates, out-of-range numbers, trailing braces, width / alignment / style flags; colors checked on a `vt100::Terminal`) |
| `src/vectors_indicatif_test.pion` | indicatif rendering | 400 seeded states (12 templates, 6 bar character sets, totals up to Int64 max, positions past the total, spinners, finished bars, widths 10..120, CJK and emoji messages) drawn by indicatif into its in-memory terminal (`tools/indicatif_harness`) and by `Frame` + `Bar` into `vt100::Terminal`; the screens must match |
| `src/progress_test.pion` | — | frames on `vt100::Terminal`: growing / shrinking multi-bar frames, wrapped lines, a 1,000-frame animation, the final frame; throttle; log mode; edge cases |

The formatters are also checked against indicatif on 200,000 pseudo-random
values by the benchmark (identical output).

`wasm_smoke/` is byte-identical in Native debug, Native release, Wasm32
debug and Wasm32 release (`1935 B`, `sha256
944230d5fc0dcc29f9f92f513246b06e65c56daab5dcf346a9f8f4601d13fc16`).

## Benchmarks

`sh packages/progress/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`,
shared machine under load; Rust indicatif rev `e946637` `--release` LTO;
200,000 pseudo-random values × 7 formatters; 1 warm-up, 5 interleaved
rounds; stdout SHA-256 identical):

| Workload | Rust (ms) | Pion (ms) | ns/op Rust / Pion | Pion vs Rust | Peak RSS Rust / Pion |
| --- | ---: | ---: | ---: | ---: | --- |
| 7 formatters × 200,000 values | **144.4** | 168.6 | 103.2 / 120.4 | 0.86× | 2.11 / 1.98 MiB |

Pion formats `{:.N}` exactly with a small big integer (`src/fixed.pion`);
Rust uses its own float formatting. indicatif renders bars only through its
clock-driven draw target, so bar rendering is compared by the 400 rendered
states above rather than timed.
