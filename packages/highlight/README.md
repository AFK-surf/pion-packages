# `highlight`

Pure Pion zero-allocation, line-state incremental syntax highlighting engine (35 languages, preserving v0.2.0 IDs `0..23` and adding GraphQL, LaTeX, Typst, Lua, Zig, Elixir, Dart, Scala, R, Mermaid, and INI in v0.3.0), designed to replace JavaScript `shiki` / `prismjs` for native and WebAssembly editors and code viewers.

Zero regex backtracking, zero JavaScript, zero C glue, zero `World` dependency, 0 `@pion-mut-global`, `Send`-safe immutable value types, and dual-target verified on **Native** and **WebAssembly (`wasm32`)**.

## Supported Languages (35 Languages & Aliases)

| Language | Canonical & Aliases | Highlights & Incremental State |
| --- | --- | --- |
| `Pion` | `pion`, `mbt`, `moonbit` | Nested `/* /* */ */` comments, `#|` multiline raw strings, `\{expr}` interpolation, `#verify` attributes, `pub val struct` |
| `Rust` | `rust`, `rs` | Nested `/* /* */ */` comments, `r#"..."#` / `r##"..."##` raw strings, `b'x'` / `c"..."` literals, lifetimes `'a` vs chars `'x'`, `#[derive]` / `#![no_std]`, `println!` macros, `fn parse<T>`, `std::` namespaces |
| `Go` | `go`, `golang` | Backtick `` `...` `` multiline raw strings, runes, `:=` / `<-` channel ops, `/* */` comments |
| `TypeScript` | `typescript`, `ts`, `tsx`, `mts`, `cts` | Regex literals `/pat/flags`, multi-level nested template literals `` `a ${`b ${1}`}` ``, JSX/TSX tags & text, `@Decorator`, generic `function comp<T>`, CR line terminators |
| `JavaScript` | `javascript`, `js`, `jsx`, `mjs`, `cjs` | Regex literals `/pat/flags`, multi-level nested template literals, JSX tags & text, `/* */` comments, ES operators (`===`, `??`, `?.`, `...`) |
| `Python` | `python`, `py`, `py3`, `pyi` | Multiline `"""..."""` / `'''...'''` strings, prefixed `f"`/`r"`/`b"`/`rb'''` strings, `@decorator`, `#` comments, `:=`/`//`/`**` |
| `C` | `c`, `h` | Preprocessor `#include <header>`, `#define` `\` continuations, `\` string line splicing, `/* */` comments, numeric suffixes |
| `Cpp` | `cpp`, `c++`, `cc`, `cxx`, `hpp`, `hh`, `hxx` | Multiline `R"delim(...)delim"` raw strings, `template`/`constexpr`/`noexcept`/`nullptr`, `std::` namespaces, `[[nodiscard]]` attributes, `1'000'000ULL` |
| `Java` | `java` | `@Override` annotations, classes/records/sealed types, `/* */` comments, strings & numbers |
| `Kotlin` | `kotlin`, `kt`, `kts` | Nested `/* */` comments, `data class`, `fun`, `suspend`, `@Annotation` |
| `Swift` | `swift` | Nested `/* */` comments, `struct`/`actor`/`guard`/`async`/`await`, `@MainActor` |
| `CSharp` | `csharp`, `cs`, `c#` | `namespace`/`using`/`record`/`async`, `#region` directives, primitive types |
| `Php` | `php` | `<?php`/`?>` tags, `$variable`, `#`/`//`/`/* */` comments, case-insensitive keywords |
| `Ruby` | `ruby`, `rb` | `def`/`class`/`module`/`end`, `:symbol`, `@ivar`/`@@cvar`/`$gvar`, `#` comments |
| `Dockerfile` | `dockerfile`, `docker` | `FROM`/`RUN`/`COPY`/`ENV`/`CMD`/`WORKDIR` instructions, `$VAR`/`${VAR}`, strings & `#` comments |
| `Json` | `json`, `jsonc`, `jsonl` | Property keys `"k":` vs string values `"v"`, JSONC comments, scientific numbers, `true`/`false`/`null` |
| `Toml` | `toml` | `[table]` & `[[array]]` headers, dotted & inline table keys `{ a = 1 }`, ISO-8601 offset datetimes, multiline `"""..."""` / `'''...'''` |
| `Yaml` | `yaml`, `yml` | Mapping keys, `|`/`>` multiline block scalars (indentation-tracked), `&anchor`/`*alias`, `---` separators |
| `Sql` | `sql`, `postgres`, `postgresql`, `mysql`, `sqlite` | Case-insensitive keywords & DDL (`FUNCTION`/`RETURNS`/`LANGUAGE`), `--` and `/* */` comments, `'O''Brien'`, `E'...'`, multiline `$$...$$` / `$tag$...$tag$` |
| `Shell` | `shell`, `sh`, `bash`, `zsh`, `shellscript` | Heredoc `<<EOF`/`<<-EOF`/`<<'EOF'`, multiline `'...'` & `"..."` with nested `$(...)`, `$((...))` arithmetic, `\'` escapes, `#!` shebang & `#` comments |
| `Html` | `html`, `htm`, `xml`, `svg`, `xhtml`, `markup` | Tags, unquoted/quoted attributes, `&amp;` entities, `<?xml ?>` prologs, `<!-- -->`, `<!DOCTYPE>`, stateful multiline `<script>` (JS) & `<style>` (CSS) |
| `Css` | `css`, `scss` | Selectors (`.cls`, `#id`, nested `@media` & SCSS), `//` & `/* */` comments, `$var` variables, negative numbers (`-1.5em`), `#hex` colors, `!important` |
| `Diff` | `diff`, `patch` | `diff --git`, `---`/`+++`, `@@ ... @@` headers, `+` added lines, `-` deleted lines |
| `Markdown` | `markdown`, `md` | Headings, fenced code blocks ```` ``` ```` / `~~~`, inline `` `code` ``, `**bold**`, `_italic_`, list markers, blockquotes, `[label](url)` links |
| `Graphql` | `graphql`, `gql` | Schema & query keywords, multiline `"""..."""` block strings (with `\"""`), `$variables`, `@directives`, `#` comments, `...` spread |
| `Latex` | `latex`, `tex` | `\begin{env}`/`\end{env}` environments, structural commands, `%` comments & `\%` escapes, inline `$...$` & multiline display `$$...$$` math |
| `Typst` | `typst`, `typ` | Nested `/* /* */ */` & `//` comments, `#let`/`#set`/`#show`, multiline strings, raw blocks ```` ``` ````, multiline `$...$` math, `<label>`, `@ref`, length units (`12pt`, `2cm`) |
| `Lua` | `lua` | Arbitrary-level multiline `--[=[...]=]` long comments & `[=[...]=]` long strings, `::label::`, hex floats, `~=`/`..`/`...` |
| `Zig` | `zig` | `@import`/`@as` builtins, `\\` multiline string literals, arbitrary bit-width integer types (`u7`, `i128`), `///`/`//!` doc comments |
| `Elixir` | `elixir`, `ex`, `exs` | Multiline `"""` / `'''` heredocs, `~s`/`~r`/`~w` sigils & sigil heredocs, `@doc`/`@moduledoc` attributes, `:atoms`, keyword list keys, `\|>` pipe |
| `Dart` | `dart` | Nested `/* /* */ */` comments, `r"..."`/`r"""..."""` raw & triple-quoted strings, `@override` annotations, `??`/`?.`/`?..`/`..` null-aware & cascade ops |
| `Scala` | `scala`, `sc` | Nested `/* /* */ */` comments, multiline raw `"""..."""` & interpolated `s"..."`/`raw"..."` strings, `@tailrec` annotations, Scala 3 `given`/`using`/`enum` |
| `R` | `r` | `<-`/`<<-`/`\|>` operators, `%in%`/`%>%` infix operators, `#` comments, `TRUE`/`FALSE`/`NA`/`Inf`, `42L` suffixes, `pkg::fn` |
| `Mermaid` | `mermaid`, `mmd` | Diagram keywords (`flowchart`, `sequenceDiagram`, `classDiagram`, `stateDiagram-v2`, `subgraph`), `-->`/`-.->`/`->>`/`==>` arrows, `%%` comments |
| `Ini` | `ini`, `cfg`, `conf`, `properties` | `[section]` headers, `key = val` & `key: val` properties, `;` & `#` full-line/inline comments, booleans & numbers |

## Architecture

1. **Zero-Allocation Byte Scanner (`src/scanner_util.pion`, `src/keywords.pion`)**:
   - Single-pass O(n) byte scanner (`src[i]`) with zero intermediate substring allocations in the hot path.
   - First-byte-dispatched keyword/type/constant classifiers (`eq_word` / `eq_word_ci`) — no hash-table or regex overhead.
2. **Compact `val struct` Spans & Incremental `LineState` (`src/types.pion`, `src/api.pion`)**:
   - `Span { start, end, kind }` slices directly into the original `String` by byte offset.
   - `LineState { mode, depth, delim }` packs cross-line state (nested block comment depth, Rust raw string `#` count, JS/TS template `${...}` brace depth, Python/TOML triple-quotes, HTML comment/tag/`<script>`/`<style>`, YAML block scalar indent, Markdown fence) into three integers.
   - `highlight(lang, src)` runs the exact same line scanner as `highlight_line(lang, state, line)` without splitting into substrings, guaranteeing **100% span-for-span equivalence** between full-file and line-by-line incremental highlighting.
3. **HTML Serializer (`highlight_html`)**:
   - Emits `<span class="hl-...">...</span>` with full HTML entity escaping (`&`, `<`, `>`, `"`, `'`), leaving `Plain` text unwrapped and newlines outside spans.

## Public API

```pion
pub enum Language { Pion, Rust, Go, TypeScript, JavaScript, Python, C, Cpp, Json, Toml, Yaml, Sql, Shell, Html, Css, Diff, Markdown, Java, Kotlin, Swift, CSharp, Php, Ruby, Dockerfile, Graphql, Latex, Typst, Lua, Zig, Elixir, Dart, Scala, R, Mermaid, Ini }
pub enum TokenKind { Plain, Keyword, Type, Function, String, Number, Comment, Operator, Punctuation, Constant, Attribute, Property, Tag, Variable, Namespace, DiffAdd, DiffDel, DiffHeader }
pub val struct Span { pub start : Int, pub end : Int, pub kind : TokenKind }
pub val struct LineState { pub mode : Int, pub depth : Int, pub delim : Int, pub sub_mode : Int, pub sub_depth : Int, pub sub_delim : Int, pub tag : String }

pub fn LineState::initial() -> LineState
pub fn resolve_language(name : String) -> Option[Language]
pub fn token_kind_class(k : TokenKind) -> String
pub fn token_kind_ansi(k : TokenKind) -> String
pub fn highlight(lang : Language, src : String) -> Array[Span]
pub fn highlight_line(lang : Language, state : LineState, line : String) -> (Array[Span], LineState)
pub fn highlight_html(lang : Language, src : String) -> String
pub fn highlight_line_html(lang : Language, state : LineState, line : String) -> (String, LineState)
pub fn highlight_html_lines(lang : Language, src : String, line_numbers : Bool) -> String
pub fn highlight_ansi(lang : Language, src : String) -> String
```

## Verification & Head-to-Head Benchmark

- **Tests**: **288 tests** across `languages_test.pion` (35), `systems_lang_test.pion` (48), `scripting_lang_test.pion` (40), `data_web_lang_test.pion` (48), `extra_lang_test.pion` (55), `invariants_test.pion` (50 — including all 35 languages incremental `highlight_line` == `highlight` exact span equivalence, full byte coverage, UTF-8 CJK/Emoji, unclosed multiline delimiters, deep nested comment overflow guards, and 10 KB adversarial O(n) stress tests), and `redteam_coverage_test.pion` (12 — including all 35 languages UTF-8 hostile boundary matrix).
- **Concurrency & Wasm32**: `packages/highlight/thread_smoke` passes 8 threads × 200 rounds (`wrong=0`), `.pionsig` verified 0 `@pion-mut-global`; `packages/highlight/wasm_smoke` passes all 4 modes (Native debug/release, Wasm32 debug/release) with non-empty span/HTML assertions and identical stdout SHA-256 (`c8e127f0f2292a4aff24990f3f40780a7e5b1303ae1f727b72947e03cdbbb86c`).
- **Red-Team Audit (`packages/highlight/audit`, v0.2.0 suite)**: 35/35 red-team tests pass; tricky-case byte classification accuracy 98.9–100% vs `shiki` / `prismjs` on the audited corpus; 19 pathological 1 MiB scans all linear at 9–75 ms (`prismjs` times out on 4). Reproduce with `sh packages/highlight/audit/run_audit.sh`.
- **v0.3.0 Head-to-Head Token-Stream Benchmark (9 languages)** (`Linux x86_64`, `sh packages/highlight/bench/run_bench.sh`, `8,316,000 B`, `--warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 verified identical `1fec95f5f26869f0...`):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node-prismjs` | 724.529 | 719.102 | 758.632 | 11.48 | 98.93 MiB | 1.00x (baseline) |
| `pion-highlight` (v0.3.0) | 99.759 | 96.093 | 114.540 | 83.36 | 2.42 MiB | **7.26x** |

- **v0.3.0 Standalone Throughput Benchmark (11 Wave-2 languages)** (`Linux x86_64`, `sh packages/highlight/bench/run_bench.sh --extra`, `corpus_extra.txt` × 2000 = `3,812,000 B`, `--warmup 1 --rounds 5`, stdout SHA-256 `398783fd0c304c32...`):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| `pion-highlight-w2` (v0.3.0) | 63.684 | 53.694 | 68.386 | 59.86 | 2.07 MiB |

- **v0.2.0 HTML End-to-End Benchmark** (`run_audit.sh` §5a/§5b, `highlight_html` vs `prismjs` HTML, stdout SHA-256 identical):

| Workload | `pion-highlight` Median | Throughput | Peak RSS | Speedup (vs `prismjs`) |
| --- | ---: | ---: | ---: | ---: |
| §5a corpus × 20 (756 KB) | 23.08 ms | 32.76 MB/s | 2.52 MiB | **6.67x** |
| §5b 1 MiB minified JS | 48.33 ms | 21.69 MB/s | 33.42 MiB | **15.55x** |

- **v0.1.0 Token-Stream Benchmark (historical, before red-team remediation)** (`Darwin arm64`, 9 languages: Rust, TypeScript, Go, Python, JSON, YAML, C, CSS, HTML; 37,800 B × 220 = **8,316,000 B**, `--warmup 1 --rounds 5`, strictly interleaved, mandatory SHA-256 verification of lossless reconstructed source bytes):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `node-prismjs`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node-prismjs` (Node v24.22.2) | 1354.656 | 1230.325 | 1715.957 | 6.14 | 87.48 MiB | 1.00x (baseline) |
| `pion-highlight` (Native `--release`) | 112.973 | 110.089 | 125.756 | 73.61 | 2.31 MiB | **11.99x** |

_SHA-256 verified identical across all implementations and rounds: `1fec95f5f26869f0e95b351d3f462b36a883947e103e513529b074855eceeb80` (428 B)._

### Token Granularity Comparison (1 iteration = 9 files, 37,800 B)

| Language | Source Bytes | `pion-highlight` Spans | `node-prismjs` Leaves |
| --- | ---: | ---: | ---: |
| `rust` | 7,451 | 2,071 | 1,975 |
| `typescript` | 5,799 | 1,703 | 1,643 |
| `go` | 4,363 | 1,363 | 1,231 |
| `python` | 5,107 | 1,167 | 1,111 |
| `json` | 2,639 | 859 | 803 |
| `yaml` | 2,943 | 559 | 463 |
| `c` | 4,039 | 1,403 | 1,311 |
| `css` | 2,607 | 871 | 667 |
| `html` | 2,852 | 836 | 804 |
| **Total** | **37,800** | **10,832** (5,876 non-plain, 18 `TokenKind`s) | **10,008** (6,424 typed tokens) |
