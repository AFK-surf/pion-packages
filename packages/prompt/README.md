# `prompt`

Interactive terminal prompts for Pion command-line programs: a line editor, `Input`, `Password`, `Confirm`, `Select` and `MultiSelect`, plus a parser for each answer when standard input is not a terminal.

- **Sans-IO, no `World`.** Every prompt is a state machine: it takes key events (`vt100::InputEvent`, decoded by `vt100::InputParser`), returns an `Outcome`, and renders a `Frame` for a given width. Reading keys, writing to the terminal and raw mode stay with the caller (`std/term`), so the package is pure Pion, builds for Wasm32 and is tested without a terminal.
- **One small loop for the wiring.** `drive` (and each prompt's `run`) does read → decode → handle → draw over three closures; a program's terminal code is about ten lines (see [Wiring](#wiring)).
- **Grapheme-correct editing.** Cursor motion, deletion and widths work on extended grapheme clusters (`unicode_segment` / `unicode_width`): CJK, emoji ZWJ sequences, flags and combining marks move and delete as one unit and take the width the terminal gives them.
- **Untrusted text is never interpreted.** Labels, messages, defaults, validator messages and pasted text are shown with control characters in visible form (`^[`, `^M`, `<U+202E>`).
- **Non-interactive fallback.** `parse_confirm` / `parse_select` / `parse_multi_select` and each prompt's `parse_line` read the same answers from one line of text, for scripts and agents.

Counterparts: Rust `dialoguer`, `inquire`, `rustyline`; Go `charmbracelet/huh`, `AlecAivazis/survey`, `golang.org/x/term` (`Terminal.ReadLine`).

```sh
pionc add prompt --registry https://github.com/AFK-surf/pion-packages.git
```

## Model

```text
bytes ──InputParser──▶ InputEvent ──prompt.handle──▶ Outcome[T]   (Continue | Submit(T) | Cancel | Eof)
                                       prompt.render(width) ──▶ Frame   (lines + cursor)
                                       Renderer.draw(frame) ──▶ String  (escape sequences to write)
                                       Renderer.finish(prompt.summary()) ──▶ String
```

- `Continue`: keep going and redraw. `Submit(v)`: answered. `Cancel`: Ctrl+C or Esc. `Eof`: Ctrl+D with nothing typed, or the input ended.
- A `Frame` is a list of lines, each already sanitized, styled and cut to the width it was rendered for, plus the cursor row / column (0-based) and whether the cursor is shown.
- `Renderer` turns frames into output. The first frame is drawn at the cursor, which must be at the start of a line. Each later frame moves back to the top row of the previous one, erases with `CSI J` and draws, so a frame that got shorter leaves nothing behind. An unchanged frame writes nothing. `finish(summary)` erases the frame and leaves one line, `✔ Message · answer` (or `✘ Message`), like `dialoguer` after an answer.
- A prompt does not keep running after it ends: further events return `Continue` and change nothing.

## API

| Item | What it is | Go / Rust counterpart |
| --- | --- | --- |
| `Outcome[T]` | `Continue`, `Submit(T)`, `Cancel`, `Eof`; `is_continue()` | inquire `InquireError::{OperationCanceled, OperationInterrupted}`, x/term `io.EOF` |
| `Frame` | `lines : ImmArray[String]`, `cursor_row`, `cursor_col`, `cursor_visible` | inquire `Backend` frame, dialoguer `TermThemeRenderer` |
| `Renderer::new()` · `draw(frame, width, height~=0)` · `clear()` · `finish(summary)` | frame → escape sequences; `height > 0` cuts a taller frame to the rows around its cursor | dialoguer `TermThemeRenderer::clear_preserve_prompt`, inquire `Backend::frame_setup` / `frame_finish` |
| `Style::{on, off}` · `Style::plain()` · `Style::sgr("1;32")` | SGR open / close strings | `anstyle::Style`, lipgloss `Style` |
| `Theme` · `Theme::default()` · `Theme::plain()` | symbols (`? `, `✔ `, `✘ `, `> `, `[x] `, …) and styles; `plain()` has no escape sequences (use it when `term::color_enabled_for` is false) | dialoguer `ColorfulTheme` / `SimpleTheme`, inquire `RenderConfig`, huh `Theme` |
| `sanitize(s)` · `display_width(s)` | control characters to visible form; display width of the result | — (see [Safety](#safety)) |
| `LineEditor::new(history?, completer?, record_history~=true)` | single-line editor, usable alone; reusable line after line like x/term's `Terminal` | x/term `NewTerminal` + `ReadLine`, rustyline `Editor::readline` |
| `LineEditor::handle(ev) -> Outcome[String]` · `render(prompt, width)` · `text()` · `cursor()` · `set_text(text, cursor?)` · `history()` | | rustyline `LineBuffer::{as_str, pos, update}` |
| `max_line_bytes` | 16 MiB: longest line the editor keeps | x/term `maxLineLength` (4096 runes) |
| `Input::new(message, default?, placeholder?, initial?, validate?, history?, completer?, theme?)` → `Outcome[String]` | free text; empty answer takes `default`; `validate` returning `Err(msg)` keeps the prompt open with `msg` under it | dialoguer `Input`, inquire `Text`, huh `Input`, survey `Input` |
| `Password::new(message, mask?, reveal~=false, confirm?, validate?, theme?)` → `Outcome[String]` | hidden unless `mask` (`"*"`) or `reveal`; `confirm` asks again with that message | dialoguer `Password`, inquire `Password` + `PasswordDisplayMode`, survey `Password` |
| `Confirm::new(message, default?, theme?)` → `Outcome[Bool]` | `[Y/n]`; `y` / `n` answer at once, Enter takes the default | dialoguer `Confirm`, inquire `Confirm`, huh `Confirm` |
| `Select::new(message, options, default?, height~=7, filter~=true, help?, theme?)` → `Outcome[Int]` | one option index | dialoguer `Select` / `FuzzySelect`, inquire `Select`, huh `Select` |
| `MultiSelect::new(message, options, defaults?, cursor~=0, height~=7, filter~=true, keep_filter~=true, min~=0, max?, help?, theme?)` → `Outcome[Array[Int]]` | sorted option indices | dialoguer `MultiSelect`, inquire `MultiSelect`, huh `MultiSelect` |
| `X::handle(ev)` · `X::render(width)` · `X::summary()` · `X::parse_line(line)` · `X::run(read, write, size, queue?)` | on every prompt | |
| `fuzzy_score(query, text) -> Option[Int]` | the filter's scorer: in-order subsequence, ASCII case-insensitive, escape sequences in `text` ignored | inquire default scorer, dialoguer `FuzzySelect` |
| `parse_confirm(line, default?)` · `parse_select(line, options, default?)` · `parse_multi_select(line, options, defaults?, min~=0, max?)` | non-interactive answers | survey / huh accessible mode |
| `drive(handle, render, summary, read, write, size, queue?)` | the generic read–handle–draw loop | dialoguer `interact_on`, inquire `prompt_with_backend` |
| `KeyQueue::new()` · `pending()` | decoded keys not used yet; share one between prompts that run back to back | — |

## Keys

| Key | Line editor (`Input`, `Password`, filter fields) |
| --- | --- |
| Enter, Ctrl+J | submit (a LF right after the CR that ended the previous line is ignored, as x/term does) |
| Alt+Enter | insert a newline |
| ← / → · Ctrl+B / Ctrl+F | one grapheme |
| Alt+← / Alt+→ · Ctrl+← / Ctrl+→ · Alt+B / Alt+F | one word (letters and digits, rustyline `Word::Emacs`) |
| Home / End · Ctrl+A / Ctrl+E | start / end of line |
| Backspace / Ctrl+H · Delete | delete one grapheme back / forward |
| Ctrl+D | EOF on an empty line, otherwise delete forward |
| Ctrl+W | kill back to whitespace (`unix-word-rubout`) |
| Alt+Backspace · Ctrl+Backspace · Alt+D · Ctrl+Delete | kill one word back / forward |
| Ctrl+U · Ctrl+K | kill to start / end of line |
| Ctrl+Y · Alt+Y | yank the last kill · replace it with the one before (kill ring of 16; consecutive kills join) |
| Ctrl+T | transpose graphemes |
| ↑ / ↓ · Ctrl+P / Ctrl+N | history (the line being typed comes back after the newest entry) |
| Tab | completer, or a tab character when there is none |
| Ctrl+C · Esc | cancel (Esc in prompts; the bare `LineEditor` ignores Esc) |
| Ctrl+L, other control keys, mouse, focus, key releases | ignored |

| Key | `Select` / `MultiSelect` |
| --- | --- |
| ↑ / ↓ · Ctrl+P / Ctrl+N | move (wraps around) |
| `k` / `j` · Home / End | move / first / last, only with `filter=false` (with filtering on, letters go to the filter) |
| PageUp / PageDown | one page |
| typing, paste | filter (best match first, ties in option order); the filter field has the line-editor keys |
| Enter | answer (nothing happens while no option matches, or while `min` / `max` are not met) |
| Space | `MultiSelect`: toggle (refused with a message above `max`) |
| → · ← · Ctrl+A · Ctrl+R | `MultiSelect`: check all shown · clear all shown · toggle all shown · invert shown |
| Esc · Ctrl+C · Ctrl+D (empty filter) | cancel · cancel · EOF |

`Confirm`: `y` / `Y` → yes, `n` / `N` → no, Enter → default (nothing without one), Esc / Ctrl+C → cancel, Ctrl+D → EOF; other keys are ignored.

## Layout

- **Long lines scroll horizontally.** The editor keeps one row and slides a window over the text so the cursor is always visible (one column stays free for it at the end of the line). The window does not jump while the cursor stays inside it, and moves back to show the whole line again when it fits. Chosen over wrapping because a frame then never wraps, so a terminal width change needs nothing but a redraw at the new width.
- **Every line fits the width.** Messages, options and help are cut at the last grapheme that fits; a wide character never straddles the edge; widths below 1 count as 1, above 65535 as 65535.
- **Lists show a window.** `Select` and `MultiSelect` show at most `height` options (1..10000) and scroll the window with the cursor. `drive` also passes the terminal's row count to the renderer, so a frame taller than the screen shows the rows around the cursor instead of scrolling the prompt away.
- **Tabs in option labels** expand to 8-column stops; in the editor a tab is shown as `^I`.
- **Width changes.** `drive` asks `size()` before every frame. Frames are drawn on the assumption that the terminal does not reflow old lines on resize (xterm, `vt100::Terminal`); since no frame line is wider than the old width, a terminal that does reflow only differs when the window gets narrower than a line already on screen.

## Non-interactive use

Command-line programs are often run by agents and scripts. When standard input (or the output) is not a terminal, read one line per question and parse it with the same rules:

| Prompt | Accepted line | Empty line |
| --- | --- | --- |
| `Confirm` / `parse_confirm` | `y`, `yes`, `n`, `no` (ASCII case-insensitive, spaces trimmed) | `default`, else an error |
| `Select` / `parse_select` | an exact label, else a 1-based number, else a unique ASCII case-insensitive label | `default`, else an error |
| `MultiSelect` / `parse_multi_select` | comma-separated items as above; repeats collapse; result sorted | `defaults` |
| `Input` / `Password` `parse_line` | the line without its line ending, through the same `validate` | `Input`: `default` |

Errors say why (`no option "Kiwi": pick 1..4 or an option name`, `select at least 2`), with any echoed input sanitized and quoted, so the caller can print them and exit non-zero. `Password::parse_line` does not ask for confirmation.

## Wiring

This is the whole terminal side for one `Select` (the same for every prompt type): 11 lines from `make_raw` to `restore`, 22 with the non-interactive branch and the mapping of the answer. It is compiled and run as `ask_select` in [`example/src/main.pion`](example/src/main.pion): `pionc check` passes against `AFK-surf/pion` `std/term` (`PION_SRC` pointing at a pion checkout, `term = { std = true }`), and the example was run in a pseudo-terminal (keys in, screen checked through `vt100::Terminal`) and with piped input. It is not in this repository's CI, whose toolchain cache carries no `std/` tree.

```pion
import "prompt"
import "term"

///| Live prompt on a terminal; one line of standard input otherwise.
fn ask_select(w : World, p : prompt::Select) -> Result[Int, String] {
  if !term::is_terminal(w, 0) || !term::is_terminal(w, 1) {
    return match io_read_line(w) {
      Some(line) => p.parse_line(line)
      None => Err("no answer on standard input")
    }
  }
  term::make_raw(w, 0)?
  let read = fn() {
    match term::read_input(w, 4096, 50) {
      Ok(Data(b)) => Some(b)
      Ok(Timeout) => Some(Bytes::new(0))
      _ => None
    }
  }
  let size = fn() { match term::size(w, 1) { Some(s) => (s.cols, s.rows), None => (80, 24) } }
  let out = p.run(read, fn(s) { io_print(w, s) }, size)
  let _ = term::restore(w, 0)
  match out {
    Submit(i) => Ok(i)
    Cancel => Err("cancelled")
    _ => Err("end of input")
  }
}
```

The contract of `drive` / `run`:

- `read()` returns the next chunk of input bytes; `Some(empty)` means the read timed out (a lone Esc pending in the decoder is then taken as the Esc key — without a timeout Esc only resolves when the next key arrives); `None` means end of input.
- `write(s)` must write `s` unchanged (raw mode: no `\n` → `\r\n`).
- `size()` returns `(columns, rows)`; rows ≤ 0 means unknown.
- `queue`: pass the same `KeyQueue` to prompts asked one after another, so that keys arriving in the same read as an answer (typed ahead, or sent in one write by a script driving a pseudo-terminal) go to the next prompt instead of being dropped.

**Closures as the IO boundary.** Pion closures can capture `World` and outer `let mut` variables (a captured `let mut` becomes a shared heap cell), so `read` / `write` / `size` are plain lambdas over `std/term`. The cost is one indirect call per read, write and size query — next to the system calls behind them it does not show; the state machines themselves are called directly. The prompt objects hold closures (`validate`, `completer`) and mutable state, so they are not `Send`; keep a prompt on the thread that reads the terminal. `Frame`, `Theme` and `Style` hold only strings and are values.

**Who restores what.**

- In raw mode the terminal does not turn Ctrl+C into SIGINT: it arrives as a key and the prompt answers `Cancel`. The caller restores the terminal, then picks the exit code (130 is the usual one for an interrupted prompt).
- `drive` switches bracketed paste on (`CSI ?2004h`) when it starts and off again on every return path, and always leaves the cursor visible when it returns. It cannot run if the process is killed: a caller that installs a terminate handler (`os::install_terminate_handler`) can make `read` return `None` when `os::terminated_signal(w) != 0`, which ends the prompt with `Eof` and reaches the caller's `term::restore`.
- A panic inside a `validate` or `completer` closure aborts the process like any Pion panic, with the terminal still in raw mode; keep those closures total.
- Prompts write to standard output (`io_print`): the runtime has no unbuffered stderr print without a newline. The wiring above therefore only prompts when standard output is a terminal too.

## Safety

Everything a prompt draws comes from `LineBuf`, which runs untrusted text through `sanitize`: C0 controls and DEL become caret notation (`ESC` → `^[`, `CR` → `^M`, `BEL` → `^G`), C1 controls, the bidirectional formatting characters (U+061C, U+200E/F, U+202A–U+202E, U+2066–U+2069) and U+2028/U+2029 become `<U+XXXX>`. That covers option labels, messages, defaults, placeholders, help text, validator messages, typed and pasted text, summaries and the echoed input in fallback errors. Apart from the renderer's own cursor-movement and erase sequences, theme strings are the only escape sequences that reach the terminal. Bracketed paste is literal: a pasted CR, LF or escape sequence becomes text in the line, never a key. The filter matches what a label says: escape sequences inside a label are skipped for matching but still shown visibly.

`sanitize` is a local implementation; once the shared `ansi` package lands, the two will be merged.

## Limits

| Limit | Value | Where |
| --- | --- | --- |
| Paste | 4 MiB | `vt100::InputParser` (bytes beyond are dropped by the decoder) |
| Line | 16 MiB (`max_line_bytes`) | inserts, completions and `set_text` are cut at a character boundary |
| List window | 1..10000 rows | `height` |
| Width | 1..65535 columns | every `render` |
| Kill ring | 16 entries | line editor |

Cost per key is linear in the line length for edits (the line is a `String`) and in the visible width for drawing; filtering is linear in the total option text.

## Differences from the upstream behaviour

- Ctrl+C gives `Cancel` (x/term: `io.EOF`).
- Bracketed paste never submits; a fully pasted line is not flagged (x/term: `ErrPasteIndicator`).
- The buffer is one logical line: `Ctrl+A/E/K/U` act on the whole line even when it contains pasted newlines (rustyline: per logical line).
- No numeric arguments, vi mode, undo, quoted insert, case changes, word transposition or incremental search (rustyline).
- `Confirm` answers on one key (dialoguer), not a typed word plus Enter (inquire).
- A tab in the editor shows as `^I` (inquire expands it).
- Prompts return option indices; formatting the answer is the caller's.

## Tests

`pionc test packages/prompt`: 66 tests.

- `xterm_test.pion` — golang.org/x/term v0.48.0 `terminal_test.go`: all 56 `keyPressTests` at every bytes-per-read split through `InputParser`, `TestClose`, `TestReadLineProcessesDataWithEOF`, `TestCRLF`, `TestPasswordNotSaved`, `TestReadPasswordDisabledAutoCompleteCallback`, the line-ending cases of `TestReadPasswordLineEnd` (its backspace-in-line cases belong to x/term's cooked-mode password reader, which has no counterpart here). `TestRender` checks x/term's own incremental output bytes and is replaced by the screen tests.
- `rustyline_test.pion` — rustyline 19.0.0 `src/test/common.rs`, `emacs.rs`, `history.rs`, the `line_buffer.rs` unit tests and `layout.rs` `unicode_width`, for every binding this editor has.
- `inquire_test.pion` — inquire 0.9.5 `text`, `password`, `confirm`, `select` and `multiselect` tests (including the regressions #29, #30, #31, #195, #238, #294, #344).
- `screen_test.pion` — every prompt driven by bytes into `vt100::Terminal`, asserting screen text, cursor and cell styles after each step: CJK / emoji editing, horizontal scrolling, width changes between frames, `Select` window scrolling and filtering, `MultiSelect` limits, collapse to one line, styles, hostile labels / defaults / pastes, `drive` with split escape sequences, Esc on read timeout, `KeyQueue`, bracketed paste on / off, tall frames.
- `fallback_test.pion`, `edge_test.pion` — the line parsers; widths 0 / 1, height 0, zero options, a 3 MiB option, 50 000 options, a 3.5 MB paste, the 16 MiB cap, `Int` extremes, every control class through `sanitize`, the grapheme fast paths against `unicode_segment` for every scalar.

## Benchmark

`sh packages/prompt/bench/run_bench.sh`: a deterministic key script (`bench/gen_keys.py`, typing including non-ASCII, cursor motion, kills, transposes, history) is replayed through `prompt::LineEditor` and through golang.org/x/term v0.48.0 `Terminal.ReadLine`. Both print every submitted line; stdout SHA-256 is identical for both (the same 20 000 / 100 000 lines), which doubles as a differential test of the editing rules. The Pion side decodes with `vt100::InputParser` and renders + diffs a full frame after every key (x/term echoes incrementally); `pion_no_render` is the state machine alone. See [`BENCHMARKS.md`](../../BENCHMARKS.md#prompt-v010-line-editor-vs-golangorgxterm) for the numbers.

There is no byte-comparable upstream for the rest: dialoguer / inquire / huh read a real terminal (no public way to replay keys), and their fuzzy scorers produce different rankings.
