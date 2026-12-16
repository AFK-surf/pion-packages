# html_to_markdown

Convert HTML documents and fragments into CommonMark and GFM Markdown. Version 0.1.2
is 0.1.1 rebuilt against `markdown` 0.6.0 (no change of its own). Version 0.1.1
streams balanced paragraphs, headings, simple formatting, lists, quotations
and code directly into Markdown when the default depth limit is in effect.
The writer accepts a restricted grammar with at most 16 nested containers
and 49,000 tags. It discards partial output on any mismatch. Links, images,
entities in visible text, tables, nested lists, HTML error recovery and lower
depth limits use the full [HTML parser](../html) and [Markdown AST](../markdown).
`convert_to_document` always builds the AST. Both paths produce the same bytes.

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
names and decoded values are limited to 8 KiB each. The DOM path checks final tree depth
before walking it. The streaming grammar bounds depth and node count by
construction and accepts only a short language attribute on the HTML root. The library performs no I/O and uses no
mutable global state.

## Benchmark

Run `PIONC=/path/to/pionc sh packages/html_to_markdown/bench/run_bench.sh`
from the repository root. Each release binary performs 20 conversions per
sample. The repository harness interleaves both implementations for one
warmup and five measured rounds and checks the complete Markdown output on
every run. The generated manuals cover prose, headings, quotes, emphasis,
lists, and code. Links, images, and tables are covered by the conversion tests.

For the three-way comparison below, build the same Pion driver at
`2ae076cd` and at 0.1.1. Add the older executable as another `--impl`
between htmd and the new binary in the harness invocation and use
`--rounds 21`. All three ran on CPU 4 under the same benchmark lock on
Linux x86_64, AMD Ryzen 7 PRO 8845HS, Pion `4dead7c2`, Rust 1.100.1,
[`htmd` 0.7.0](https://crates.io/crates/htmd/0.7.0).

| Workload | Implementation | Median / min / p95 (ms) | MB/s | Peak RSS (MiB) | Speed vs htmd |
| --- | --- | ---: | ---: | ---: | ---: |
| Prose (186,589 B × 20) | htmd | 66.606 / 62.306 / 77.790 | 56.03 | 5.12 | 1.00× |
| Prose (186,589 B × 20) | Pion 0.1.0 | 111.653 / 106.861 / 127.546 | 33.42 | 4.00 | 0.60× |
| Prose (186,589 B × 20) | Pion 0.1.1 | 25.149 / 21.945 / 31.229 | 148.39 | 2.57 | 2.65× |
| Mixed (177,845 B × 20) | htmd | 148.345 / 119.610 / 186.396 | 23.98 | 5.95 | 1.00× |
| Mixed (177,845 B × 20) | Pion 0.1.0 | 264.497 / 227.999 / 290.705 | 13.45 | 5.76 | 0.56× |
| Mixed (177,845 B × 20) | Pion 0.1.1 | 25.643 / 18.389 / 28.568 | 138.71 | 4.36 | 5.79× |

Both manuals fit the streaming grammar. These results do not measure the
fallback path, which may scan a prefix twice. All three binaries produced
identical stdout in every round.

- Prose SHA-256 `6367c19eb6469940e48f618e0705ebeb3390feac4c8fcb6a7c8e05a716acd73c`
- Mixed SHA-256 `0ad7512fb594e9ef810ff7464206d4a393a2a8f4e16c1571546adf8579e013e9`
