# cjk_typeset

Pure Pion paragraph layout for Chinese text at print quality, following the
W3C *Requirements for Chinese Text Layout* (CLREQ). The package needs no
`World` and has no native code. It runs on Native and Wasm32.

```pion
import "cjk_typeset"

let em = 20L * 64L // 20 pt in 1/64 pt units
let opts = cjk_typeset::TypesetOptions::new(em)
// 1. cut clusters, 2. measure each with the host shaper, 3. lay out.
let metrics : Array[cjk_typeset::ClusterMetric] = []
for s in cjk_typeset::segment("“不过，明早再说。”她说。") {
  metrics.push(cjk_typeset::ClusterMetric::plain(s.text, s.raw_start, s.raw_end, host_advance(s.text)))
}
let prep = cjk_typeset::prepare(metrics, opts) // width independent, reusable
let para = cjk_typeset::layout(prep, 320L * 64L) // per container width
for line in para.lines {
  for span in line.spans {
    host_draw(span.text, span.x_fp64, span.tracking_fp64, span.width_mode)
  }
}
```

`typeset_m0(text, opts, width)` lays text out under the deterministic metric
model M0. Tests and benchmarks use it: ideographs and full-width marks are
1 em, ASCII is 0.5 em and an ASCII space is 0.25 em.

## Model

- **Fixed point.** Every horizontal quantity is an `Int64` in 1/64 pt
  (`*_fp64`). Layout uses no floating point, so results are bit-identical on
  every target.
- **Grid.** `N = max(1, floor(width / em))` and the measure is `M = N * em`. A
  line of ideographs fills the measure exactly. The remainder is split between
  the two margins (`center_block`). Breaks depend only on `N`, so widths with
  the same `N` reuse the same breaks.
- **Punctuation boxes.** Each CJK mark is a face plus space on each side. The
  package keeps an account of every side: its natural space and how much has
  been consumed. The face comes from the strongest evidence available. Explicit
  `halt` offsets come first. Next is an ink box, using the narrowest of three
  candidate faces (front, centred, back). Without either, the mark's class
  decides. A proportional curly quote narrower than 0.75 em sits in a 1 em
  cell: the opening quote's glyph is in the right part of the cell and the
  closing quote's in the left.
- **Adjacent marks.** The space between two adjacent marks shrinks by a fixed
  half em, so `。”`, `，“` and `），` take 1.5 em. A mark at the start of a line
  loses its leading space and a mark at the end loses its trailing space. This
  applies to the first line too: an opening quote's face starts exactly on the
  indent, at the same x as the first character of a narrative paragraph.
- **Indent.** 2 em, or 1 em when `N < 14`. Headings and figures get none.
  Dialogue paragraphs use the same indent as other paragraphs.
- **Compression** goes through the stages Q1–Q7 in order and uses each stage
  up before the next. Within a stage, marks give space in proportion to what
  they can give.
- **Stretching** widens Western word spaces first, then inter-script spacing
  (1/8 em, up to 1/3 em), then gaps between CJK characters. It never stretches
  between Western letters, inside `——`, `……` or number groups, or next to
  them. Lines without ideographs stay ragged. The last line is never stretched.
- **Inter-script spacing** goes where wide and narrow text meet (UTR #59
  style), except next to CJK punctuation. A single author space on such a
  boundary takes the spacing's width. Its source bytes stay where they are.
- **Line breaking** uses one solver. For each line it considers the greedy end,
  the two legal breaks before it and the farthest end reachable by
  compression. It simulates the next two lines for each and keeps the cheapest.
  The result is compared with the plain legal greedy chain, and one relaxation
  pass follows. Costs are integer milli-points:
  `round(1_600_000 * (d / em)^2)` per line for the per-gap density `d`, plus
  hanging 20, a run of visibly stretched lines 15 × (k − 1), and a final line
  of one ideograph 30.
- **Line-break prohibitions** tighten as lines get wider: basic for `N <= 24`,
  GB for `N <= 32`, strict beyond that. Hanging `、，。` is allowed when
  `N < 14`. A conflict is resolved by squeezing, then hanging, then pushing a
  character to the next line, and only then by keeping the violation. Very
  narrow measures and long URLs always end: each line holds at least one
  cluster.

## Output

Each `LineBox` has merged render `spans` (`PlacedSpan`: text, glyph x,
tracking, `WidthMode`, source range) and monotonic caret `stops`
(`ClusterStop`, one per grapheme). The stops tile the line. Use them for
selection boxes and for `Paragraph::x_of_offset` /
`Paragraph::offset_at`, which run in O(log C).
`Paragraph::clusters` holds the account of each cluster: ink box, natural and
consumed side space, inter-script spacing and stretch increment.
Display never rewrites the source. `U+2026 ……` is drawn as itself.

The cases T01–T20 are in `src/spec_test.pion`. `src/robust_test.pion` covers
consecutive-paragraph left-edge alignment, fuzzing and degenerate measures.
`bench/run_bench.sh` compares the package with a Python port of the same
algorithm (`bench/ref/`); the two must print identical stdout.

Not yet covered: vertical text, ruby, emphasis marks, hyphenation of Western
words, the U+2E3A / U+22EF display substitutions, and emergency S4 stretching
inside technical strings (their letters never receive increments).
