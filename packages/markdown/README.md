# `markdown` — Pure Pion CommonMark 0.31.2 + GFM + CJK-Friendly Markdown Parser & HTML Renderer

Idiomatic pure Pion port of Rust [`pulldown-cmark`](https://github.com/pulldown-cmark/pulldown-cmark) (`v0.13.1`, MIT License), targeting both **Native** (`arm64_apple`, `amd64_*`, etc.) and **WebAssembly (`wasm32`)** with zero C glue and zero `World` dependency.

## Upstream Reference & License

- **Upstream**: [`pulldown-cmark/pulldown-cmark`](https://github.com/pulldown-cmark/pulldown-cmark) `v0.13.1` (MIT)
- **Specification**: [CommonMark 0.31.2](https://spec.commonmark.org/0.31.2/) + GitHub Flavored Markdown (GFM) Tables, Strikethrough, Task Lists, Autolink Literals + CommonMark CJK-friendly emphasis amendments (Unicode 17)

## Compliance & Test Coverage (`834 / 834` PASS, Native and Wasm32)

| Suite | Passed | Notes |
| --- | ---: | --- |
| CommonMark 0.31.2 official `spec.txt` | **652 / 652** | 100% byte-for-byte HTML parity |
| GFM Tables (`gfm_table.rs`) | **9 / 9** | Column alignment, escaped pipes, paragraph interruption |
| GFM Strikethrough (`gfm_strikethrough.rs`) | **3 / 3** | Single `~` and double `~~` delimiters with strict flanking rules |
| GFM Task Lists (`gfm_tasklist.rs`) | **2 / 2** | Checked/unchecked checkboxes, empty markers, nested lists |
| GFM Autolink Literals | **8 / 8** | `www.*`, `http(s)://*`, `ftp://*`, `mailto:*`, `xmpp:*`, emails, entity & punct trimming |
| Smart Punctuation (`smart_punct.rs`) | **16 / 16** | O(N) single-pass curly quotes, em/en dashes, ellipses |
| CJK-Friendly Emphasis (`cjk_friendly_emphasis.rs` + toggle) | **11 / 11** | Full Unicode 17 CJK ranges, IVS & variation selectors |
| Pathological & Extended Tests (`extensions_test.pion` + 10k stress) | **7 / 7** | Iterative block rendering (50k+ nesting, 0 SIGSEGV), O(N) inline parsing, `parse_with_offsets`, footnotes, YAML/Pluses frontmatter |
| Tree AST & Plain-Text Extraction (`ast_plain_text_test.pion`) | **17 / 17** | Full `Document`/`Block`/`Inline` AST, GFM tables/tasklists/footnotes/frontmatter, grapheme-safe `max_chars` (CJK, Emoji ZWJ, combining marks, flags), `<script>`/`<style>` & HTML entity stripping, O(N) text coalescing, 50k `>` & 32k `- ` stack safety, AST vs Event consistency |
| Custom Inline Rules (`inline_rules_test.pion` + `inline_rules_invariant_test.pion`, `v0.4.0`) | **26 / 26** | Rule priority over escapes / entities / delimiters / brackets, atomic nodes, rule order, `start` caching, footnotes keep rule text, `triggers`, structural rules over brackets, the content-rule contract (state and `end` against the final tree on 300 generated inputs with a fixed-seed rule that hits, and fixed cases), the `<a>` prefix state across paragraphs and into footnote definitions (same in every entry point), the GFM bare-link exception, and identical HTML + AST for all 700 CommonMark / GFM / CJK test inputs with no rules and with a never-matching rule tried at every byte |
| Direct plain text (`plain_text_direct_test.pion`, `v0.6.0`) | **4 / 4** | `to_plain_text` / `to_plain_text_extended` / `to_plain_text_extended_with_rules` byte-for-byte equal to `parse_document*(...).plain_text(...)` on the 700 CommonMark / GFM / CJK inputs, 28 fixed edge cases, 200 + 300 generated inputs, with `max_chars` 0/1/5/10/40/80/120, whitespace collapsed or kept, empty and non-empty placeholders, GFM + footnotes + frontmatter + math + CJK / smart punctuation, and an `in_html_anchor`-reading content rule plus a structural math rule |
| `StreamParser` and AST `==` (`stream_parser_test.pion`, `v0.6.0`) | **15 / 15** | Every prefix (byte by byte, never splitting UTF-8) of all 700 corpus inputs, the corpus joined into one stream, 228 generated / fixed inputs and 24 edge pairs (setext underline, a later link reference or footnote definition, frontmatter closing late or never, unclosed fences, growing lists and tables, a table delimiter row arriving after a sealed prefix, lazy continuation, HTML blocks, CRLF / CR, the footnote extractor's fence state), with rules (the `<a>` state across paragraphs, and rules whose output is the source offset they were given), non-append edits, `reset`, results whose `blocks` array or unsealed blocks the caller changes, and the same source parsed again (with rules: parsed again in full): each result `==` the full parse (and equal by the serializer tests' own walk); in the long-document streams, ≥ 85% of the blocks each call returned come back as the same objects (`physical_equal`) in the next call; `==` on 50k-deep nesting |
| Dollar-delimited math | **47 / 47 upstream examples** | pulldown-cmark 0.13.0 math fixtures, plus currency, events and AST regressions |
| AST serialization | **CommonMark + GFM corpus** | Structural round-trips across the spec examples, plus frontmatter, footnotes, math, escapes and deep nesting |
| Red-Team P0 / P1 Audit (`audit/tests/redteam_test.pion`) | **P0 6/6, P1 41/41, OK 8/8** | 0 SIGSEGV, 0 direct-vs-parse divergences across 85,152 differential cases |
| Red-Team v0.3.0 Audit (`audit_v030/run_audit.sh`) | **P1 7/7, P2 7/7, PRE 1/1, OK 10/10** | Full `FUZZ=20000` `exit 0`: 0 AST-vs-event mismatches, 0 `plain_text` invariant violations (`I1`–`I4`), 6/6 linear scaling probes, 19/19 4-mode SHA-256 parity |
| Upstream `pulldown-cmark 0.13.1` `table` / `strikethrough` / `regression` | **27/28, 14/15, 192/210** | 954 / 1,148 total across all upstream suites |
| Wasm32 & Native 4-Mode Smoke (`wasm_smoke`) | **PASS** | `native_dbg` / `native_rel` / `wasm_dbg` / `wasm_rel` all exit 0 with identical SHA-256 (incl. 50k `>` & 32k `- ` nesting, 0 Wasm32 `RangeError`) |

## Public API

```pion
import "markdown"

let html = markdown::to_html("# Hello **World**", markdown::Options::commonmark())

let gfm_html = markdown::to_html(
  "- [x] ~~old~~ **中文（测试）**文本",
  markdown::Options::{
    tables: true,
    strikethrough: true,
    tasklists: true,
    autolinks: true,
    smart_punctuation: false,
    cjk_friendly: true,
  },
)

// Flat event stream API
let events = markdown::parse(src, markdown::Options::gfm())
let rendered = markdown::render_html(events)

// v0.3.0 Structured Tree AST API (fully iterative, zero recursion)
let doc = markdown::parse_document(src, markdown::Options::gfm())
let ext_doc = markdown::parse_document_extended(src, markdown::ExtendedOptions::full())

// v0.3.0 Configurable Plain-Text Preview API (UTF-8 code-point safe truncation)
let preview = markdown::to_plain_text(
  src,
  markdown::Options::gfm(),
  markdown::PlainTextOptions::{
    image_placeholder: "[图片]",
    link_placeholder: "[链接]",
    code_block_placeholder: "[代码块]",
    math_placeholder: "[公式]",
    collapse_whitespace: true,
    max_chars: 120,
  },
)
let from_ast = doc.plain_text(markdown::PlainTextOptions::default())
```

- `Options` (`val struct`): `tables`, `strikethrough`, `tasklists`, `autolinks`, `smart_punctuation`, `cjk_friendly`, with `Options::commonmark()` and `Options::gfm()`.
- `ExtendedOptions` (`val struct`, `Send`): wraps `base : Options` plus optional `footnotes`, `yaml_frontmatter`, `pluses_frontmatter`, and `math`.
- **Custom inline rules (`v0.4.0`)**: content rules `InlineRule { start, scan : (String, Int, Int, InlineState) -> Option[(Int, Inline)], triggers }` with `InlineState { in_link, in_html_anchor }`, and structural rules `StructuralRule { start, scan : (String, Int, Int) -> Option[(Int, Inline)], triggers }`, passed to the `*_with_rules` entry points (see below).
- `Event`, `OffsetEvent`, `Tag`, `TagEnd`, `Alignment`, `CodeBlockKind`, `LinkType`, `MetadataBlockKind`
- **Tree AST (`v0.3.0`)**: `Document`, `FrontMatter`, `Block`, `Inline`, `ListItem`, `TableCell`
  - `v0.6.0`: all six implement `Eq` (`==`): structural equality that answers `true` at once for two references to the same node (`physical_equal`) and walks with an explicit stack (50k-deep nesting compares without native recursion).
  - `parse_document(src : String, opts : Options) -> Document`
  - `parse_document_extended(src : String, opts : ExtendedOptions) -> Document`
- **Markdown serialization (`v0.5.0`)**: `to_markdown(doc : Document) -> String` and `to_markdown_with_options(doc : Document, opts : StringifyOptions) -> String`. `StringifyOptions::default()` includes frontmatter. Set `include_front_matter` to `false` to serialize the document body.
- **Streaming (`v0.6.0`)**: `StreamParser` (see [Streaming and previews](#streaming-and-previews-v060))
  - `StreamParser::new(opts : Options)`, `StreamParser::new_extended(opts : ExtendedOptions)`, `StreamParser::new_extended_with_rules(opts, rules, structural~)`
  - `StreamParser::parse(self, src : String) -> Document`, `StreamParser::reset(self) -> Unit`
- **Plain-Text Extraction (`v0.3.0`)**: `PlainTextOptions` (`PlainTextOptions::default()`)
  - `Document::plain_text(self : Document, pt_opts : PlainTextOptions) -> String`
  - `to_plain_text(src : String, opts : Options, pt_opts : PlainTextOptions) -> String`
  - `to_plain_text_extended(src : String, opts : ExtendedOptions, pt_opts : PlainTextOptions) -> String`
- `parse(src : String, opts : Options) -> Array[Event]`
- `parse_with_offsets(src : String, opts : Options) -> Array[OffsetEvent]` (source byte ranges `[start, end)` per event; a fenced code block's `Start`/`End` span it from its opening fence through its closing fence's line, or through its last line if unclosed, and its `Text` spans the content lines)
- `parse_extended(src : String, opts : ExtendedOptions) -> Array[Event]`
- `render_html(events : Array[Event]) -> String` (strict CommonMark 0.31.2 HTML)
- `render_html_pulldown(events : Array[Event]) -> String` (`pulldown-cmark::html::push_html` byte-for-byte formatting)
- `to_html(src : String, opts : Options) -> String` (direct zero-Event streaming HTML renderer)
- `to_html_pulldown(src : String, opts : Options) -> String` (direct zero-Event streaming `pulldown-cmark` HTML renderer)
- `to_html_extended(src : String, opts : ExtendedOptions) -> String` / `to_html_pulldown_extended(src : String, opts : ExtendedOptions) -> String`

## Streaming and previews (`v0.6.0`)

```pion
import "markdown"

// A reply streamed in token by token: re-parse the growing text at every step.
let sp = markdown::StreamParser::new_extended(markdown::ExtendedOptions::full())
let a = sp.parse("# Title\n\nFirst paragraph.\n\nSecond\n")
let b = sp.parse("# Title\n\nFirst paragraph.\n\nSecond\n\nThird paragraph.\n")
// b == markdown::parse_document_extended(<the same text>, <the same options>), and the sealed blocks are the same objects:
// physical_equal(a.blocks[0], b.blocks[0]) && physical_equal(a.blocks[1], b.blocks[1])
// Sealed blocks are shared between results: read them, do not change their inner arrays in place.

// A 120-character list preview reads only the first blocks of the document.
let preview = markdown::to_plain_text(src, markdown::Options::gfm(), markdown::PlainTextOptions::{
  ..markdown::PlainTextOptions::default(),
  max_chars: 120,
})
```

**`StreamParser`** returns exactly what `parse_document` / `parse_document_extended` /
`parse_document_extended_with_rules` return for the same source (`==`), at every call, for any sequence of sources.
When a source extends the previous one, the top-level blocks before the *cut* are returned as the previous call's
objects and only the text after the cut (the unsealed tail) is parsed again at each step, and `==` compares each
shared block in O(1). Each call builds a new top-level `blocks` array and new unsealed blocks (the same source again
re-parses its unsealed tail), but the sealed blocks in it are shared, read only, with the other calls' results: do
not change their inner arrays (`Paragraph(xs)`, list items, table rows, ...) in place; copy a block first, or call
`reset()`.

With custom rules (`rules` or `structural` non-empty), `new_extended_with_rules` parses the whole source at every
call, so that every rule's `scan` is given the same source and offsets as in `parse_document_extended_with_rules`; it
still returns equal results, without the reuse.

The cut is the start of the last top-level block when its line is complete (its `\n` received) and the line before
it is blank (or an ATX heading line). Every earlier line was then read with all the lines that decide it, so no later
text can change how it was split into blocks (a setext underline, a lazy continuation line, a list item or a closing
fence can only affect the block after the cut). What crosses the cut is carried over: the sealed text's link
reference definitions and the footnote extractor's fence state and definitions. The whole source is parsed
instead whenever the tail could change a sealed block: a source that does not extend the previous one, a tail that
defines a link reference, a change in the set of footnote labels, a frontmatter whose closing line (or a first line
that cannot open one) is not complete yet. A tail the block parser normalizes (`\r`, NUL, invalid UTF-8) is still
parsed incrementally, but no cut is taken inside it.

The tail is the last top-level block plus what was appended, so a stream that is one growing block (one long list,
one long fenced code block) is re-parsed whole at each step, as before.

**`to_plain_text`**, **`to_plain_text_extended`** and **`to_plain_text_extended_with_rules`** write the same bytes
as `parse_document*(...).plain_text(pt_opts)` (kept unchanged), but straight from the block tree and each segment's
inline events: no `Document`, `Block`, `Inline`, `ListItem` or `TableCell` is built, and once `max_chars` is reached
nothing after it is parsed (inline text of the remaining blocks, table cells and footnote definitions). The block
structure of the whole document is still read first: a link reference definition anywhere decides what earlier text is.

## Markdown serialization and math

```pion
import "markdown"

let opts = markdown::ExtendedOptions::full().with_math()
let doc = markdown::parse_document_extended("Inline $x^2$.\n\n$$\na < b\n$$\n", opts)
let normalized = markdown::to_markdown(doc)
let reparsed = markdown::parse_document_extended(normalized, opts)
```

The serializer writes normalized Markdown from the AST using explicit stacks. Parse the result with the same extensions to recover the equivalent AST. Fence lengths, list markers, link syntax, and escapes may differ from the source.

`ExtendedOptions::from_options(...)` and `ExtendedOptions::full()` both leave math disabled. Call `with_math()` to recognize `$...$` and `$$...$$`, including `$$` on separate lines around a display equation. The event stream carries `InlineMath(tex)` and `DisplayMath(tex)`, the AST carries `Inline::Math(display, tex)`, and HTML rendering escapes TeX in `math-inline` and `math-display` spans. Plain-text extraction emits the TeX payload or the configured `math_placeholder`.

Code spans consume their dollar signs before math can read them, escaped dollars stay literal, and currency pairs such as `$5 and $10` stay text.

## Custom Inline Rules (`v0.4.0`)

The `*_with_rules` entry points add inline syntax without forking the parser. They take the same
`ExtendedOptions` as their plain forms, which are unchanged (`ExtendedOptions` stays a `Send` value), plus an
`Array[InlineRule]` (content rules) and `structural~ : Array[StructuralRule] = []`:

```pion
let bare_url = markdown::InlineRule::{
  // a conservative hint: the characters a match may start with ("" for any)
  triggers: "hw",
  // next position in s[from..end) where the rule may match, -1 for none
  start: fn(s : String, from : Int, end : Int) -> Int { find_http(s, from, end) },
  // try at position i: Some((end_pos, node)) consumes s[i..end_pos) as one node; no bare link in a link's text
  scan: fn(s : String, i : Int, end : Int, state : markdown::InlineState) -> Option[(Int, markdown::Inline)] {
    if state.in_link || state.in_html_anchor { None } else { match_url(s, i, end) }
  },
}
let math = markdown::StructuralRule::{
  triggers: "$",
  start: fn(s : String, from : Int, end : Int) -> Int { find_dollar(s, from, end) },
  scan: fn(s : String, i : Int, end : Int) -> Option[(Int, markdown::Inline)] { match_math(s, i, end) },
}
let doc = markdown::parse_document_extended_with_rules(src, markdown::ExtendedOptions::full(), [bare_url], structural=[math])
```

The entry points are `parse_extended_with_rules`, `to_html_extended_with_rules`,
`to_html_pulldown_extended_with_rules`, `parse_document_extended_with_rules` and
`to_plain_text_extended_with_rules`.

**Structure first, then content.** A segment's inline text is read in two steps where a content rule can start:

1. The parser commits the structure: links and images by CommonMark's bracket pairing, code spans, `<...>`
   autolinks, raw HTML, and the **structural rules'** hits. A structural rule is tried before every built-in inline
   rule, brackets included, so its hit can hold what would otherwise form a link (`$a[i](j)$` stays math). It reads
   no state. The first step records that structure.
2. The text is read again with that record fixed: each recorded token and structural hit is emitted from the record
   as the first step made it, and each recorded link takes its destination, title or reference and its end from the
   record (nothing is scanned or paired again, no structural rule is tried again); every bracket, backtick or `<` that
   is not part of the record is text. The **content
   rules** are tried at each position one's `start` returned, before emphasis delimiters, escapes and entities (a hit
   may take part of such a unit; the rest is read as text, and emphasis is resolved around the hit).

Elsewhere one pass with the structural rules is the output.

**The content rules' contract.** A hit consumes `s[i..end_pos)` as one atomic node. `end` is the start of the next
committed structure (a link's opener, its text's `]`, a code span, autolink, raw HTML or structural hit), so no content
rule changes which brackets form links; a returned end past it is ignored. For every call, `InlineState` is read from
the committed structure, before the call:

- `in_link`: the position lies in the label of a bracket link or image the first step committed (`[...](...)`,
  `[...][ref]`, `[ref]`, `![...]...`), i.e. under such a `Link` or `Image` node of the returned tree (a node the rule
  itself returns is not its own ancestor). **Exception:** a GFM extended autolink (`Options.autolinks`: a bare
  `www.` / `http(s)://` URL or e-mail address) is made from the text after the rules ran, so in `see https://x.test/a`
  a call at `x` reads `false` although the returned tree puts `x` in a link; a content rule's hit takes precedence over
  such a link (the bare-link pass does not read into it);
- `in_html_anchor`: a prefix state over the final inline nodes in document order, `false` when the document starts:
  set after a committed `HtmlInline` whose text matches `/^<a /i`, cleared after one matching `/^<\/a>/i` (an
  `HtmlInline` a rule returns counts, children included; code, math and block HTML do not); carried across
  paragraphs and on from the body into the footnote definitions, in output order, by every entry point. A call reads
  the value before the node that starts at its position.

`scan` may be called more than once for one position and must have no side effects. What a rule produced is final:
no later pass rescans it (footnote references included: `rewrite_footnote_refs` keeps the `Text` events rule hits
produced). Rule links are `LinkType::Inline` in the event stream; `Inline::Math` emits `Event::InlineMath(tex)` or `Event::DisplayMath(tex)` with its TeX payload.

`triggers` is a hint, never a decision: a rule none of whose characters appears in a document's source (or in a
string the block parser makes from it) is left out of that document, and a document no rule is left in is parsed
exactly as without rules. `""` keeps the rule everywhere.

**What this costs a bare-link rule.** A content rule cannot run across structure the parser owns: in
`https://x.test/a[b](v)` the address ends at `a`, where marked's `url` runs on to the space. Brackets that did not
form a link are text and a rule may take them (`https://x.test/?q[0]=1`).

The property test (`inline_rules_invariant_test.pion`) checks the contract on generated inputs (titles ending in
backslashes, escaped, nested and unbalanced brackets, references, `<a>`, code spans, math, emphasis) with a
fixed-seed rule that hits, ends at `end`, returns an end past it, returns a link or a node holding an `HtmlInline`,
and declines: each hit's state against the final tree (link ancestors and the `<a>` prefix state recomputed by the
test's own code), each declined or rejected call's against the same run with a one-character hit forced at that
position, and the committed links against a run whose rule never hits.

### Cost

Without rules nothing is allocated for them (`InlineCtx.rs` is `None`) and the plain entry points take the
rule-free path. Measured with cachegrind (`I refs`, `--release`, Linux x86_64) on the package's CommonMark / GFM /
CJK corpus (all inputs × 3 option sets, `to_html_extended` + `parse_document_extended`, or their `*_with_rules`
forms with the rules array built once):

| Rules passed | Small inputs (700 × 3 option sets, one call each) | One large document (the same inputs joined, × 4) |
| --- | ---: | ---: |
| `main` (no `InlineRule`) | 250,669,859 | 203,529,627 |
| none (the plain entry points) | 251,350,197 (+0.27%) | 205,407,462 (+0.92%) |
| `[]` (a `*_with_rules` entry point) | 251,706,882 (+0.41%) | — |
| one content rule whose `triggers` never occur (`start` always `-1`) | 252,879,982 (+0.88%) | 205,359,738 (+0.90%) |
| one content rule without `triggers` whose `start` answers every position and whose `scan` always gives `None` | 310,233,270 (+23.76%) | 381,204,240 (+87.30%) |
| one greedy bare-URL content rule (the tests' `url_rule`, `triggers: "h"`, which hits) | 256,460,317 (+2.31%) | 223,705,943 (+9.91%) |

Output is byte-identical to `main` in every row but the last on the small inputs, where the rule links the bare
addresses (in the large document an unclosed `<a ...>` early on keeps `in_html_anchor` set, so the rule declines
everywhere). The fifth row is the cost of a content rule tried at every position: the segment is read twice (the
committed structure, then the content rules) and the rule's `start` and `scan` are called once per position; a
rule pays it only where its `start` answers.

The package ships no rules of its own.

## HTML benchmarks for v0.5.1

On Linux x86-64, all three implementations produced byte-identical HTML in 31 interleaved rounds. Times are medians in ms. The [full results](../../BENCHMARKS.md#markdown) include min, p95, throughput, RSS and SHA-256.

| Corpus | 0.5.0 | 0.5.1 | Rust pulldown-cmark 0.13.6 | Rust time / 0.5.1 time | Pion peak RSS (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: |
| CommonMark 0.31.2 `spec.txt` × 12 | 15.296 | 14.656 | 15.994 | 1.09× | 13.40 → 13.46 |
| Mixed GFM | 24.174 | 23.374 | 27.216 | 1.16× | 24.21 → 19.78 |
| Math + GFM | 270.106 | 112.984 | 129.203 | 1.14× | 236.50 → 119.12 |

With math enabled and footnotes, both frontmatter formats and autolinks disabled, `to_html_pulldown_extended` writes directly from block and inline spans. Other extended configurations keep the event renderer. The scanner reuses a per-document index of math delimiters. Both renderers share the same math matching rules.

## Head-to-Head Benchmarks (`Darwin arm64`, `warmup=1`, `rounds=5`, SHA-256 Verified)

Run via `scripts/bench_compare.py` with mandatory stdout SHA-256 byte-for-byte verification against Rust `pulldown-cmark 0.13.6` (`cargo build --release`, `opt-level = 3`, `lto = "thin"`), built with `pionc` (`AFK-surf/pion@a62689d5`).

### 1. CommonMark 0.31.2 `spec.txt` × 12 (`2,458,295 B` input → `2,690,436 B` HTML)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_pulldown_cmark`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_pulldown_cmark` | 16.869 | 15.778 | 18.345 | 145.73 | 13.03 MiB | 1.00x (baseline) |
| `pion_markdown` (`to_html_pulldown`) | 20.201 | 18.211 | 21.171 | 121.69 | 12.30 MiB | 0.84x |
| `pion_events` (`parse` + `render_html_pulldown`) | 23.980 | 22.771 | 25.473 | 102.52 | 19.31 MiB | 0.70x |

- SHA-256 (identical across all implementations and rounds): `a72cc1c4e54ce0990a10f277818f85a5e87db112e86b0bc84844b3c0ec54620a`

### 2. Mixed GFM Corpus (`2,503,227 B` input → `4,976,832 B` HTML)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS | Speedup (vs `rust_pulldown_cmark`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `rust_pulldown_cmark` | 19.904 | 19.675 | 20.742 | 125.76 | 24.36 MiB | 1.00x (baseline) |
| `pion_markdown` (`to_html_pulldown`) | 23.326 | 22.677 | 23.943 | 107.31 | 18.44 MiB | 0.85x |
| `pion_events` (`parse` + `render_html_pulldown`) | 29.139 | 28.466 | 29.598 | 85.91 | 35.86 MiB | 0.68x |

- SHA-256 (identical across all implementations and rounds): `eb0ade9169dfd54fc25a08adb046413fa61bfb44182c6fd0a7310bb8aaf7eba3`

### 3. `v0.3.0` Tree AST & Plain-Text Throughput (Mixed GFM Corpus, `2,503,227 B`, `Darwin arm64`, `warmup=1`, `rounds=5`)

| Operation | Median (ms) | Min (ms) | P95 (ms) | Throughput (MB/s) | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| `to_html_pulldown` (regression check vs Rust `0.91x`, `21.543 ms`) | 23.704 | 21.792 | 24.299 | 105.60 | 18.44 MiB |
| `parse_document` (full tree `Document` AST) | 35.851 | 34.484 | 36.133 | 69.82 | 33.84 MiB |
| `to_plain_text` (full document, `collapse_whitespace: true`) | 41.174 | 39.394 | 43.375 | 60.80 | 34.88 MiB |
| `to_plain_text` (`max_chars: 120` preview with placeholders) | 34.076 | 30.610 | 36.293 | 73.46 | 33.86 MiB |

### `v0.6.0` Direct Plain Text and `StreamParser` (`Linux x86_64`, `warmup=1`, `rounds=21`, SHA-256 Verified)

`sh packages/markdown/bench/run_stream_bench.sh` on a generated `20,716 B` technical document (72 top-level blocks:
headings, mixed English / CJK paragraphs with links and code spans, Rust code blocks, aligned tables), one release
binary (`AFK-surf/pion@1c9c44f7`) in two modes per row pair, Intel Xeon Platinum 8581C pinned to one CPU on a lightly loaded host (load 3.4–3.9).
The baselines are what v0.5.1 did: `to_plain_text` was `parse_document(...).plain_text(...)` (still there,
unchanged), and a streamed reply was parsed whole at every step.

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | Per call | Peak RSS | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `to_plain_text`, `max_chars: 120` + placeholders, 200 calls | tree, then text | 64.145 | 58.312 | 72.818 | 320.7 µs | 3.84 MiB | 1.00x |
| | direct (no AST, stops at `max_chars`) | 15.409 | 14.190 | 19.560 | 77.0 µs | 3.86 MiB | **4.16x** |
| `to_plain_text`, whole document, 200 calls | tree, then text | 92.271 | 79.353 | 106.260 | 461.4 µs | 3.75 MiB | 1.00x |
| | direct (no AST) | 83.805 | 67.488 | 97.712 | 419.0 µs | 4.07 MiB | **1.10x** |
| a reply streamed in 150 steps (~138 B each), 20 times | `parse_document_extended` per step | 487.423 | 430.464 | 637.154 | 24.4 ms / stream | 4.12 MiB | 1.00x |
| | `StreamParser` | 50.558 | 42.783 | 60.215 | 2.5 ms / stream | 2.42 MiB | **9.64x** |

In one process, alternating A B B A for 9 rounds: one 150-step stream takes 19.474 ms parsed whole and 1.973 ms with
`StreamParser` (9.9x); each of the last 20 steps 221.75 µs and 12.30 µs (18.0x); of the 5,421 blocks the previous steps
returned, 5,220 (96.3%) came back as the same objects in the next step. The whole-document plain text still parses every segment's inline
text, so only the tree is saved there (1.10x). On a loaded shared AMD Ryzen 7 PRO 8845HS an earlier build of this change measured
3.58x / 3.65x (preview), 1.48x / 1.31x (whole text) and 13.50x / 12.20x (stream) in two runs.

### 4. O(N²) DoS Elimination (`sh packages/markdown/audit/run_audit.sh`)

| Pathological input | v0.1.0 | P49 (current) | Interleaved vs `pulldown-cmark` |
| --- | ---: | ---: | ---: |
| `nested_strong_emph` (224 KB) | 6,019 ms | **8.4 ms** | **1.01x** (56 KB) |
| `smart_quotes_nested` (64 KB) | 1,039 ms | **5.7 ms** | 1.1x |
| `unclosed_comments` (64 KB) | 280 ms | **3.5 ms** | **1.04x** (128 KB) |

50k nested `>` blockquotes and 32k nested lists run with 0 SIGSEGV; 3-way differential across 85,152 cases has `0` `direct != events` divergences.

### Historical Darwin arm64 bottleneck analysis

With `StringBuilder::with_capacity` + `StringBuilder::write_substring` (`pion_strbuf_push_slice`), 4×-unrolled 256-byte LUT HTML escaping, zero-allocation `val struct LinkInfo` span links, zero-tuple ref-def/fence scanners, top-level block & simple inline fast paths, and reduced RC traffic in `scan_inlines_to_ctx` / `process_emphasis`, `pion_markdown` reaches **84%–85%** of Rust `pulldown-cmark --release` end-to-end (**121.7 MB/s** CommonMark, **107.3 MB/s** Mixed GFM; in-process compute `9.16 ms` vs Rust `5.82 ms` on CommonMark and `12.11 ms` vs Rust `9.01 ms` on Mixed GFM) while using **6%–24% less Peak RSS than Rust** (`12.30 MiB vs 13.03 MiB` on CommonMark, `18.44 MiB vs 24.36 MiB` on Mixed GFM).

The remaining **~3.1–3.3 ms** compute gap is attributable to two `pionc` / QBE codegen limits verified via ARM64 disassembly:
1. **SIMD byte scanning (`v0.4.2`)**: Phase 1 line-end scanning (`simd_find_ascii_special2_str` / `simd_find_byte_str`), backslash/entity unescape scanning (`simd_find_any2_str`), and HTML escaping (`simd_find_any3_str` / `simd_find_any4_str` for spans `>= 16 B`) now use on-demand SIMD primitives (AVX2/SSE2/NEON on Native, `simd128` on Wasm32), improving Mixed GFM -> HTML throughput by ~5% on Linux x86_64 while preserving 100% CommonMark 0.31.2 + GFM compliance.
2. **`[0, 255]` LUT BCE does not propagate across function parameters**: `FixedArray::make(256, ...)` created locally triggers LUT BCE, but `Array[Byte]` / `FixedArray[Byte]` passed as a parameter (even with `if tbl.length() != 256`) still emits `cmp; b.hs _pion_panic_oob` on every byte lookup in `write_html_escaped_span_lut` and `skip_plain_inline`.
