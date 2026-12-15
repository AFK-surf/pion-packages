# html_to_markdown

Convert HTML documents and fragments into CommonMark and GFM Markdown. The
converter parses with [`html`](../html), builds a [`markdown`](../markdown)
document, and uses `markdown::to_markdown` to serialize it.

```sh
pionc add html_to_markdown --registry https://github.com/AFK-surf/pion-packages.git
```

```pion
import "html_to_markdown"

fn notes() -> String {
  html_to_markdown::convert("<h2>Notes</h2><p>Save the <strong>draft</strong>.</p>")
}
```

`convert` uses `Options::default()` and returns an empty string on a limit
error. Use `convert_with_options` for a structured `ConvertError` or
`convert_to_document` to edit the `markdown::Document` before serialization.

## Conversion

- Headings, paragraphs, horizontal rules, interior hard breaks, block quotes,
  ordered and unordered lists, and GFM task lists retain their structure.
  Ordered starts outside the CommonMark marker range use 1.
- Emphasis, strong text, strikethrough, inline code, links, and images retain
  their semantics. HTML entities are decoded by the parser. Ordinary HTML
  whitespace collapses across inline boundaries. Fenced code preserves preformatted
  text and reads `language-*` or `lang-*` classes. The AST and string output
  both follow CommonMark's conversion of code span line endings to spaces.
- Rectangular tables with a header become GFM tables. The header's `align`
  and inline `text-align` set column alignment. Cell and heading line breaks
  fold to spaces. Headerless, uneven, and spanning tables become one paragraph
  per nonempty row to retain cell content. Block markup within cells is flattened.
- Comments and non-content elements such as `head`, `script`, `style`,
  `noscript`, and `template` are omitted. Other unsupported tags expose their
  children. Relative destinations are preserved. Explicit link schemes are
  limited to HTTP, HTTPS, `mailto`, and `tel`. Explicit image schemes are
  limited to HTTP and HTTPS. Blocked links retain their labels and blocked
  images retain their alt text. Nested foreign anchors retain their label under
  the outer link.

## Limits

The default input limit is 1 MiB and the maximum DOM depth is 64, including
implicit document elements. Callers can lower either limit. The parser accepts
at most 100,000 DOM nodes and 128 distinct attributes per start tag. Attribute
names and decoded values are limited to 8 KiB each. Conversion checks the
final tree depth before walking it. The library performs no I/O and uses no
mutable global state.

## Benchmark

Run `PIONC=/path/to/pionc sh packages/html_to_markdown/bench/run_bench.sh`
from the repository root. Each release binary performs 20 conversions per
sample. The repository harness interleaves both implementations for one
warmup and five measured rounds and checks the complete Markdown output on
every run. The generated manuals cover prose, headings, quotes, emphasis,
lists, and code. Links, images, and tables are covered by the conversion tests.

Linux x86_64, AMD Ryzen 7 PRO 8845HS, Pion `974cc451`, Rust 1.100.0,
[`htmd` 0.7.0](https://crates.io/crates/htmd/0.7.0).

| Workload | Implementation | Median / min / p95 (ms) | MB/s | Peak RSS (MiB) | Speed vs htmd |
| --- | --- | ---: | ---: | ---: | ---: |
| Prose (186,589 bytes × 20) | htmd | 56.002 / 52.864 / 64.165 | 66.64 | 5.12 | 1.00× |
| Prose (186,589 bytes × 20) | Pion | 99.030 / 91.871 / 108.301 | 37.68 | 4.09 | 0.57× |
| Mixed (177,845 bytes × 20) | htmd | 124.923 / 108.685 / 152.195 | 28.47 | 5.81 | 1.00× |
| Mixed (177,845 bytes × 20) | Pion | 209.304 / 194.058 / 228.862 | 16.99 | 5.28 | 0.60× |

Pion took 1.77× as long on prose and 1.68× as long on the mixed manual.
Peak RSS was 1.03 MiB lower on prose and 0.53 MiB lower on the mixed manual.
Both implementations produced identical stdout in all rounds.

- Prose SHA-256 `6367c19eb6469940e48f618e0705ebeb3390feac4c8fcb6a7c8e05a716acd73c`
- Mixed SHA-256 `0ad7512fb594e9ef810ff7464206d4a393a2a8f4e16c1571546adf8579e013e9`
