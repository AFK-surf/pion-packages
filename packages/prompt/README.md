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
                                       prompt.render(width, rows~) ──▶ Frame   (lines + cursor)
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
| `Theme` · `Theme::for_level(level)` · `Theme::default()` (`Ansi16`) · `Theme::plain()` (`NoColor`) | symbols (`? `, `✔ `, `✘ `, `> `, `[x] `, …), one `ansi::Style` per role and the `ansi::ColorLevel` to show them at; pick the level with `ansi::detect_level`. The escape sequences come from `ansi::Style::prefix` / `suffix`, worked out once per prompt | dialoguer `ColorfulTheme` / `SimpleTheme`, inquire `RenderConfig`, huh `Theme` |
| `LineEditor::new(history?, completer?, record_history~=true)` | single-line editor, usable alone; reusable line after line like x/term's `Terminal` | x/term `NewTerminal` + `ReadLine`, rustyline `Editor::readline` |
| `LineEditor::handle(ev) -> Outcome[String]` · `render(prompt, width)` · `text()` · `cursor()` · `set_text(text, cursor?)` · `history()` | | rustyline `LineBuffer::{as_str, pos, update}` |
| `max_line_bytes` | 16 MiB: longest line the editor keeps | x/term `maxLineLength` (4096 runes) |
| `Input::new(message, default?, placeholder?, initial?, validate?, history?, completer?, theme?)` → `Outcome[String]` | free text; empty answer takes `default`; `validate` returning `Err(msg)` keeps the prompt open with `msg` under it | dialoguer `Input`, inquire `Text`, huh `Input`, survey `Input` |
| `Password::new(message, mask?, reveal~=false, confirm?, validate?, theme?)` → `Outcome[String]` | hidden unless a non-empty `mask` (`"*"`) or `reveal`; `confirm` asks again with that message | dialoguer `Password`, inquire `Password` + `PasswordDisplayMode`, survey `Password` |
| `Confirm::new(message, default?, theme?)` → `Outcome[Bool]` | `[Y/n]`; `y` / `n` answer at once, Enter takes the default | dialoguer `Confirm`, inquire `Confirm`, huh `Confirm` |
| `Select::new(message, options, default?, height~=7, filter~=true, help?, theme?)` → `Outcome[Int]` | one option index | dialoguer `Select` / `FuzzySelect`, inquire `Select`, huh `Select` |
| `MultiSelect::new(message, options, defaults?, cursor~=0, height~=7, filter~=true, keep_filter~=true, min~=0, max?, help?, theme?)` → `Outcome[Array[Int]]` | sorted option indices | dialoguer `MultiSelect`, inquire `MultiSelect`, huh `MultiSelect` |
| `X::handle(ev)` · `X::render(width, rows~=0)` · `X::summary()` · `X::parse_line(line)` · `X::run(read, write, size, queue?)` | on every prompt | |
| `fuzzy_score(query, text) -> Option[Int]` | the filter's scorer: in-order subsequence, ASCII case-insensitive; `text` is matched as shown, without its SGR and OSC 8 sequences, the query as typed | inquire default scorer, dialoguer `FuzzySelect` |
| `parse_confirm(line, default?)` · `parse_select(line, options, default?)` · `parse_multi_select(line, options, defaults?, min~=0, max?)` | non-interactive answers | survey / huh accessible mode |
| `drive(handle, render : (Int, Int) -> Frame, summary, read, write, size, queue?)` | the generic read–handle–draw loop; `render` gets columns and rows | dialoguer `interact_on`, inquire `prompt_with_backend` |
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

`Confirm`: `y` / `Y` → yes, `n` / `N` → no, Enter / Ctrl+J → default (nothing without one), Esc / Ctrl+C → cancel, Ctrl+D → EOF; other keys are ignored.

## Layout

- **Long lines scroll horizontally.** The editor keeps one row and slides a window over the text so the cursor is always visible (one column stays free for it at the end of the line). The window does not jump while the cursor stays inside it, and moves back to show the whole line again when it fits. Chosen over wrapping because a frame then never wraps, so a terminal width change needs nothing but a redraw at the new width.
- **Every line fits the width.** Messages, options and help are cut at the last grapheme that fits; a wide character never straddles the edge; widths below 1 count as 1, above 65535 as 65535. The `? message ` header takes at most half the line (or all but 20 columns on lines wider than 40), so a long message never leaves the input without room.
- **Drawing work is bounded by the width.** A line stops at the first grapheme that does not fit; at most 64 bytes of one grapheme cluster are drawn (a base with thousands of combining marks shows as the base with the first marks) and at most 64 zero-width clusters per line. Finding where a cluster ends still reads the whole cluster.
- **Lists show a window, and fit the screen.** `Select` and `MultiSelect` show at most `height` options (1..10000) and scroll the window with the cursor. `render(width, rows=n)` (which `drive` calls with the terminal's rows) lays the frame out for `n` rows: the header first, then the highlighted option, then a pending `MultiSelect` error, then the help line, then the other options; the window shrinks to what is left. On a 2-row screen a pending error takes the place of the options; `Input` / `Password` drop their error line on a 1-row screen. The renderer still cuts any taller frame to the rows around its cursor.
- **Tabs in option labels** expand to 8-column stops; in the editor a tab is shown as `\x09`.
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

This is the whole terminal side for one `Select` (the same for every prompt type). Keys come from standard input and the prompt goes to standard error (as dialoguer and inquire do), so `prog | jq` keeps the prompt out of the data; the answer is the caller's to print. It is `ask_select` in [`example/src/main.pion`](example/src/main.pion) (`os` and `term` as `{ std = true }` dependencies; `os::stderr_write_str` needs `AFK-surf/pion` `main@d55096a` or later, CI pins `4dccb291`).

**How it is checked.** [`example/pty_check.sh`](example/pty_check.sh) builds the example and runs [`example/pty_check.py`](example/pty_check.py): standard input and standard error on a 50×12 pseudo-terminal, standard output on a pipe; it types keys (a bracketed paste with CJK, Backspace over it, a fuzzy filter, toggles, an ignored key, `n`), replays the captured terminal output through `vt100::Terminal` and compares the final screen, checks that only the answers reached standard output, that bracketed paste was switched off again, and then answers the same questions from piped input (including an invalid one). It needs a `pionc` with its standard library and POSIX `pty` and is not run by CI; CI compiles the example (and so the wiring above) with `pionc check --json packages/prompt/example` against the pinned toolchain's standard library.

```pion
import "prompt"
import "os"
import "term"

///| Live prompt on a terminal (keys from standard input, prompt on standard error),
///| one line of standard input otherwise.
fn ask_select(w : World, p : prompt::Select) -> Result[Int, String] {
  if !term::is_terminal(w, 0) || !term::is_terminal(w, 2) {
    return match io_read_line(w) {
      Some(line) => p.parse_line(line)
      None => Err("no answer on standard input")
    }
  }
  term::make_raw(w, 0)?
  let mut failed : Option[String] = None
  let read = fn() {
    match term::read_input(w, 4096, 50) {
      Ok(Data(b)) => Some(b)
      Ok(Timeout) => Some(Bytes::new(0))
      Ok(Eof) => None
      Err(e) => {
        failed = Some(e)
        None
      }
    }
  }
  let size = fn() { match term::size(w, 2) { Some(s) => (s.cols, s.rows), None => (80, 24) } }
  let out = p.run(read, fn(s) { let _ = os::stderr_write_str(w, s) }, size)
  let _ = term::restore(w, 0)
  if failed is Some(e) { return Err("reading the terminal: " + e) }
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
- A read error must not look like the end of input to the user: the wiring above keeps the error, ends the prompt, restores the terminal and then reports it.
- `size()` returns `(columns, rows)`; rows ≤ 0 means unknown.
- `queue`: pass the same `KeyQueue` to prompts asked one after another, so that keys arriving in the same read as an answer (typed ahead, or sent in one write by a script driving a pseudo-terminal) go to the next prompt instead of being dropped.

**Closures as the IO boundary.** Pion closures can capture `World` and outer `let mut` variables (a captured `let mut` becomes a shared heap cell), so `read` / `write` / `size` are plain lambdas over `std/term`. The cost is one indirect call per read, write and size query — next to the system calls behind them it does not show; the state machines themselves are called directly. The prompt objects hold closures (`validate`, `completer`) and mutable state, so they are not `Send`; keep a prompt on the thread that reads the terminal. `Frame` and `Theme` hold only strings and `ansi` values and are values.

**Who restores what.**

- In raw mode the terminal does not turn Ctrl+C into SIGINT: it arrives as a key and the prompt answers `Cancel`. The caller restores the terminal, then picks the exit code (130 is the usual one for an interrupted prompt).
- `drive` switches bracketed paste on (`CSI ?2004h`) when it starts and off again on every return path, and always leaves the cursor visible when it returns. It cannot run if the process is killed: a caller that installs a terminate handler (`os::install_terminate_handler`) can make `read` return `None` when `os::terminated_signal(w) != 0`, which ends the prompt with `Eof` and reaches the caller's `term::restore`.
- A panic inside a `validate` or `completer` closure aborts the process like any Pion panic, with the terminal still in raw mode. Write them so they cannot panic: no indexing or `slice` with unchecked positions, no `panic`; report a problem by returning `Err("message")` (validator) or `None` (completer).

## Safety

Everything a prompt shows that came from the caller (messages, option labels, defaults, placeholders, help, validator messages, history, completions) or from the user (typed and pasted text) goes through `ansi::sanitize` — the one set of rules `ansi`, `table` and `progress` use too:

- C0 controls and DEL, and every byte that is not valid UTF-8, are shown as `\xHH` (`ESC` → `\x1b`, `CR` → `\x0d`, a tab in the line editor → `\x09`); C1 controls, the bidirectional formatting characters (U+061C, U+200E/F, U+202A–U+202E, U+2066–U+2069), U+2028 / U+2029 and the invisible Default_Ignorable code points (U+00AD, U+034F, U+17B4–17B5, U+180E, U+200B, U+2060–U+206F, U+FEFF, U+FFF0–FFF8, U+1BCA0–1BCA3, U+1D173–1D17A, U+E0000–E0FFF) as `\u{h}`, so `admin` and `ad\u{200b}min` look different. Kept, because text needs them: ZWNJ / ZWJ, variation selectors, Hangul fillers, tag characters inside an emoji flag sequence.
- Option labels expand tabs to 8-column stops (they are made safe once, when the prompt is built, with their tabs kept); everywhere else a tab is shown as `\x09`.
- Option labels are plain text: an escape sequence in one is shown, never sent (to set apart an option, write it in the label, e.g. `v2.0.0 (current)`). The filter matches a label as shown, except that SGR and OSC 8 sequences are left out of the match (inquire's scorer does the same).
- Widths are measured on the sanitized text, grapheme by grapheme, the way `vt100::Terminal` draws it (`v020_test.pion` checks it on 3000 random texts).
- Text that becomes data — the line being edited, history, completions, pastes — is first made well-formed UTF-8 (ill-formed sequences become U+FFFD), and the line editor keeps every offset on a grapheme boundary (the seeded property test in `review_test.pion`).

Apart from the renderer's own cursor-movement, erase, cursor-visibility and bracketed-paste sequences and the theme's `ansi::Style` sequences, nothing that reaches the terminal is an escape sequence (`v020_test.pion` runs `Select` and `MultiSelect` over random labels full of escape sequences and controls and checks every sequence written). Bracketed paste is literal: a pasted CR, LF or escape sequence becomes text in the line, never a key.

## Limits

| Limit | Value | Where |
| --- | --- | --- |
| Paste | 4 MiB | `vt100::InputParser` keeps the first 4 MiB of a paste and drops the rest; it counts such pastes in `paste_truncated`, which `drive` does not report, so the editor receives the first 4 MiB without knowing it was cut |
| Line | 16 MiB (`max_line_bytes`) | every change of the line goes through one place that cuts it at a character boundary (typing, paste, yank and yank-pop, completion, history entries, `set_text`); kill-ring entries are capped the same way |
| List window | 1..10000 rows | `height` |
| Width | 1..65535 columns | every `render` |
| Kill ring | 16 entries | line editor |

Cost per key is linear in the line length for edits (the line is a `String`) and in the visible width for drawing (see Layout for the per-cluster bounds); filtering is linear in the total option text.

Every byte offset the editor keeps between events (cursor, window start, yank span) is put back on a grapheme boundary by one function after each change and before each draw; a seeded property test (`review_test.pion`) runs 6000 random edits, pastes, history recalls, completions and renders at random widths and checks that after every step.

## Differences from the upstream behaviour

- Ctrl+C gives `Cancel` (x/term: `io.EOF`).
- Bracketed paste never submits; a fully pasted line is not flagged (x/term: `ErrPasteIndicator`).
- The buffer is one logical line: `Ctrl+A/E/K/U` act on the whole line even when it contains pasted newlines (rustyline: per logical line).
- No numeric arguments, vi mode, undo, quoted insert, case changes, word transposition or incremental search (rustyline).
- `Confirm` answers on one key (dialoguer), not a typed word plus Enter (inquire).
- A tab in the editor shows as `\x09` (inquire expands it).
- Prompts return option indices; formatting the answer is the caller's.

## Tests

`pionc test packages/prompt` runs these files:

- `xterm_test.pion` — golang.org/x/term v0.48.0 `terminal_test.go`: all 56 `keyPressTests` at every bytes-per-read split through `InputParser`, `TestClose`, `TestReadLineProcessesDataWithEOF`, `TestCRLF`, `TestPasswordNotSaved`, `TestReadPasswordDisabledAutoCompleteCallback`, the line-ending cases of `TestReadPasswordLineEnd` (its backspace-in-line cases belong to x/term's cooked-mode password reader, which has no counterpart here). `TestRender` checks x/term's own incremental output bytes and is replaced by the screen tests.
- `rustyline_test.pion` — rustyline 19.0.0 `src/test/common.rs`, `emacs.rs`, `history.rs`, the `line_buffer.rs` unit tests and `layout.rs` `unicode_width`, for every binding this editor has.
- `inquire_test.pion` — inquire 0.9.5 `text`, `password`, `confirm`, `select` and `multiselect` tests (including the regressions #29, #30, #31, #195, #238, #294, #344).
- `screen_test.pion` — every prompt driven by bytes into `vt100::Terminal`, asserting screen text, cursor and cell styles after each step: CJK / emoji editing, horizontal scrolling, width changes between frames, `Select` window scrolling and filtering, `MultiSelect` limits, collapse to one line, styles, hostile labels / defaults / pastes, `drive` with split escape sequences, Esc on read timeout, `KeyQueue`, bracketed paste on / off, tall frames.
- `review_test.pion` — one test per finding of the independent review (scroll offsets after history / completion / edits, ESC before a multi-byte character in a label, line cap on every path, short terminals, empty frames, bounded drawing, Ctrl+J in `Confirm`, empty option lists, empty masks, long messages) and the seeded property test.
- `golden_test.pion` — ten sessions whose frames must equal 0.1.0 on `vt100` (text, cell styles, cursor).
- `v020_test.pion` — widths equal what `vt100` draws (3000 random texts), `safe_keep_tabs` = `ansi::sanitize` except tabs, only renderer and theme sequences reach the terminal, the query matched as typed and the filter equal to `fuzzy_score`, `Theme::for_level` at every level.
- `fallback_test.pion`, `edge_test.pion` — the line parsers; widths 0 / 1, height 0, zero options, a 3 MiB option, 50 000 options, a 3.5 MB paste, the 16 MiB cap, `Int` extremes, every control class and the Default_Ignorable rule through `sanitize` (with drawn width = computed width), ill-formed UTF-8 in every input, the grapheme fast paths against `unicode_segment` for every scalar followed by ASCII (Prepend included; that test fails when a Unicode update changes Prepend).

## From 0.1.0 to 0.2.0

0.2.0 draws through `ansi` (styles, sanitizing, measuring), so prompts, tables and progress bars show untrusted text by the same rules.

| 0.1.0 | 0.2.0 |
| --- | --- |
| `prompt::Style { on, off }`, `Style::sgr("1;32")` | `ansi::Style::new().fg(ansi::Color::Ansi(2)).bold()` |
| `Theme` fields of type `prompt::Style` | fields of type `ansi::Style`, plus `level : ansi::ColorLevel` |
| `Theme::default()` / `Theme::plain()` | unchanged; also `Theme::for_level(ansi::detect_level(env))` |
| `prompt::sanitize(s)` | `ansi::sanitize(s)` (controls now `\x1b` / `\u{202e}` instead of `^[` / `<U+202E>`; ill-formed bytes `\xff` instead of U+FFFD) |
| `prompt::display_width(s)` | `ansi::width(ansi::sanitize(s))` (the same per-grapheme widths `vt100` draws) |
| `prompt::clean_utf8(s)` | no longer exported |

Screens are otherwise the same: `golden_test.pion` replays ten sessions and compares every frame's text, cell styles and cursor on `vt100` with what 0.1.0 showed. The bytes differ only in how styles are closed (`ESC[22m ESC[39m` per attribute instead of one `ESC[0m`).

## Binary size

`size_confirm/`, `size_input/` and `size_lists/` run one `Confirm`, one `Input`, and a `Select` plus a `MultiSelect` through `run` with the default theme; `scripts/check_text_size.py` (run by CI) bounds their `.text` and fails if `size_confirm` links the line editor or the list widgets, `size_input` the list widgets, or any of them the 256-color / RGB quantization or `vt100`'s decoding of capability-probe replies.

| Probe | Platform | `.text` (0.1.0) | read-only data | file |
| --- | --- | ---: | ---: | ---: |
| `Confirm` | macOS arm64 | 37,748 (39,568) | 14,166 | 110,832 |
| `Input` | macOS arm64 | 52,720 (53,256) | 14,078 | 131,176 |
| `Select` + `MultiSelect` | macOS arm64 | 66,816 (65,940) | 14,638 | 150,920 |
| `Confirm` | Linux x86-64 | 42,227 | 14,592 | 79,664 |
| `Input` | Linux x86-64 | 56,691 | 14,528 | 97,128 |
| `Select` + `MultiSelect` | Linux x86-64 | 70,515 | 15,072 | 114,392 |

Release builds with the pinned compiler (`pion@4dccb291`; the 0.1.0 column is the same programs built with 0.1.0 and the same compiler). `.text` is code, read-only data is `__const` + `__cstring` (macOS) / `.rodata` (Linux), file is the whole executable; an empty `hello` program is 6,076 / 652 / 51,784 bytes on macOS arm64. The Linux numbers are from a Debian 13 x86-64 host; the GitHub runner links up to about 1.6 KB more.

Where it goes: the read-only data is almost all `unicode_segment` and `unicode_width` tables (every drawn line is measured and cut by grapheme). `vt100` contributes only its input decoder (`InputParser`): no `Terminal` symbol is linked, and the decoding of capability-probe replies comes in only with `InputParser::probe` (3.3 KB). Styles are `ansi::Style` values turned into escape sequences once per prompt by `Style::prefix` / `suffix` (about 3 KB with the theme). Against 0.1.0, `Confirm` and `Input` are smaller (−1.8 KB, −0.5 KB) and the list program is 0.9 KB larger (+876 B): the filter leaves SGR and OSC 8 sequences out of the match with `ansi::strip_styles` (about 1.7 KB with its scanner; 0.1.0 had its own, larger escape skipper), and labels keep their tabs (`safe_keep_tabs`, 0.8 KB).

## Benchmark

`sh packages/prompt/bench/run_bench.sh`: a deterministic key script (`bench/gen_keys.py`, typing including non-ASCII, cursor motion, kills, transposes, history) is replayed through `prompt::LineEditor` and through golang.org/x/term v0.48.0 `Terminal.ReadLine`. Both print every submitted line; stdout SHA-256 is identical for both (the same 20 000 / 100 000 lines), which doubles as a differential test of the editing rules. The Pion side decodes with `vt100::InputParser` and renders + diffs a full frame after every key (x/term echoes incrementally); `pion_no_render` is the state machine alone. See [`BENCHMARKS.md`](../../BENCHMARKS.md#prompt-v010-line-editor-vs-golangorgxterm) for the numbers.

There is no byte-comparable upstream for the rest: dialoguer / inquire / huh read a real terminal (no public way to replay keys), and their fuzzy scorers produce different rankings.

## Using it together with the other terminal packages

When a project depends on several of `cli`, `ansi`, `table`, `progress`, `prompt` (and `vt100`, `cellbuf`), declare `unicode_width` and `unicode_segment` in its root `pion.toml` as well (`pionc add unicode_width` and `pionc add unicode_segment`): a shared dependency that reaches the project through packages released on different commits is otherwise built and linked once per commit, and the root declaration makes it one copy. These packages are released together on one commit (`scripts/check_index_compat.py` checks it), so taking all of them from the index gives one copy already; the root declaration keeps it so when some of them come from elsewhere.

## Releases

- **0.2.1** (no API change): released on the same commit as the other terminal packages that share `unicode_width` / `unicode_segment` (`ansi`, `vt100`, `prompt`, `table`, `progress`, `cellbuf`, `cli`), so a project that takes them from the index gets one copy of each shared package.
