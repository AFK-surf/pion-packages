# `mermaid` (Pure Pion Mermaid Parser + Sugiyama/Dagre Layout Engine)

Pure Pion, zero-JS, zero-DOM (`linkedom`-free), zero-`World` Mermaid diagram parser, Sugiyama/Dagre layered graph layout engine, Sequence 2D layout engine, unified `Scene` IR, SVG renderer, and canonical topology JSON serializer.

## Supported Diagrams

21 diagram kinds cover both graphs and charts. Graph families use the Sugiyama or sequence layout engines. Chart families lay out their own drawing primitives.

### Graph families

- **Flowchart (`flowchart` / `graph` `TD|TB|BT|LR|RL`)**: YAML frontmatter (`---...---`), Unicode IDs, all 14 node shapes (`[]`, `()`, `([])`, `[[]]`, `[()]`, `(())`, `((()))`, `{}`, `{{}}`, `>]`, `[/ /]`, `[\ \]`, `[/ \]`, `[\ /]`) plus v11 `@{ shape, label }` syntax, all edge styles & arrows (`-->`, `---`, `-.->`, `==>`, `~~~`, `<-->`, `o--o`, `x--x`, `--x`, `--o`), pipe & inline labels (with or without spaces, e.g. `A--text-->B`), edge IDs (`e1@-->`) and edge attributes (`e1@{...}`), chaining, `&` multi-source/multi-target, nested `subgraph ... end` with per-subgraph `direction` and cluster-to-cluster edges, `classDef`/`class`/`:::`/`style`, `accTitle`/`accDescr` (single & multi-line), `%%` comments, entity decoding (`#quot;`, `#amp;`, `#9829;`), markdown strings, and `<br/>` multi-line labels.
- **Sequence Diagram (`sequenceDiagram`)**: `participant`/`actor` aliases (incl. `create participant`, `@{ type }`, `box ... end`), all arrow kinds (incl. bidirectional `<<->>` / `<<-->>` and central connections `()`), activations (`+`/`-`, `activate`/`deactivate`), `Note left of / right of / over`, nested `loop`/`alt`/`else`/`opt`/`par`/`and`/`critical`/`option`/`break`/`rect` blocks (iterative layout, stack-safe on deep nesting), `autonumber` (`start step` / `off`), `link`/`links`, `accTitle`/`accDescr`, semicolon-separated statements, and full 2D coordinate layout.
- **State Diagram (`stateDiagram` / `stateDiagram-v2`)**: scoped `[*]` start/end nodes, transitions with labels, `state "Desc" as id`, `id : desc`, `:::class`, nested composite states `state Foo { ... }`, `--` concurrency regions, `<<choice>>`/`<<fork>>`/`<<join>>`, inline, multiline, and floating `note`, `hide empty description`, `direction`.
- **Class Diagram (`classDiagram`)**: class blocks, bracket labels `class A["Label"]`, fields/methods/visibility (`+`/`-`/`#`/`~`), generics `~T~`, annotations `<<interface>>`/`<<abstract>>`, nested namespaces (block notation, dotted notation, labels, and backtick-quoted names), all single-way and two-way UML relation kinds and cardinalities, `classDef`/`:::`/`callback`.
- **ER Diagram (`erDiagram`)**: Unicode & quoted entities, aliases, attributes (`type name PK/FK/UK "comment"`), symbolic (`||`, `|o`, `o|`, `}|`, `|{`, `}o`, `o{`) and word cardinalities (`one or more to zero or more`, etc.), identifying (`--`) and non-identifying (`..`) relationships, `style`/`classDef`/`class`.

### Chart kinds (v0.4.0)

Syntax follows mermaid v12 (the ported v12 parser/DB specs are the unit tests); every kind accepts
`title` (where v12 does), `accTitle:`, `accDescr:` / `accDescr { ... }` and `%%` comments, reports
`ParseError` with line numbers, and is counted by `check_limits` (nodes, edges, depth).

- **Pie (`pie [showData] [title ...]`)**: `"label" : value` slices (negative values rejected with
  mermaid's message, duplicates ignored), slices clockwise in input order, percentage labels, legend
  (with values under `showData`).
- **Gantt (`gantt`)**: `dateFormat` (strict dayjs tokens incl. `HH:mm`, `x`/`X`), `axisFormat` (d3 `%`
  formats), `tickInterval`, `weekday`, `excludes` / `includes` / `weekend`, `inclusiveEndDates`,
  `topAxis`, sections, tasks with ids, `after` / `until` (several ids), durations `ms`..`y`, tags
  `active` / `done` / `crit` / `milestone` / `vert`, compact display mode (front matter / `%%{init}%%`);
  `click` lines are accepted and ignored. Pure integer civil-date maths: there is no clock, so
  `todayMarker` draws nothing and an unknown `after` id falls back to the chart's first date.
- **Mindmap (`mindmap`)**: indentation tree (explicit stack, no recursion), all 7 node shapes, ids vs
  labels, markdown / quoted strings, `::icon()` and `:::class` (kept as data), one root only (v12's
  message); two-sided tidy tree with curved branches coloured per top-level branch.
- **GitGraph (`gitGraph [LR|TB|BT]:`)**: `mainBranchName` from front matter / `%%{init}%%`, `commit` (id, msg, type, tag), `branch` (order),
  `checkout` / `switch`, `merge` (id, type, tag), `cherry-pick` (id, parent, tag) with v12's error rules
  and messages; lanes per branch, commit symbols per type, rounded connectors. Generated commit ids are
  deterministic (`<seq>-<7 hex>`).
- **Timeline (`timeline [LR|TD]`)**: sections, periods with `: event` lists and `:` continuation lines;
  columns (LR) or rows (TD) with an arrowed axis, colours per section (or per period).
- **Quadrant chart (`quadrantChart`)**: axes with `-->` labels, `quadrant-1..4`, points `Name: [x, y]`
  (0..1), point styles (`radius`, `color`, `stroke-color`, `stroke-width`) inline and via `classDef` /
  `:::class`.
- **User journey (`journey`)**: sections, `Task: score: actors`; actor legend, section bands, faces by
  score, activity arrow.
- **XY chart (`xychart-beta` / `xychart`, `horizontal`)**: category or numeric `x-axis`, `y-axis` title
  and range, several `bar` / `line` series with titles; nice ticks and gridlines, grouped bars, legend.
- **Block diagram (`block-beta` / `block`)**: `columns N|auto`, all flowchart shapes, spans `id:N`,
  `space[:N]`, nested `block:id:N ... end` (explicit stack), block arrows `<["label"]>(dir)`, links with
  labels, `classDef` / `class` / `style` (safe paints only); mermaid's uniform-cell grid.
- **Sankey (`sankey-beta` / `sankey`)**: CSV `source,target,value` (quoted fields, `""`), cycles
  rejected; d3-sankey 0.12.3 layout (justify, 6 relaxation passes), bezier bands coloured by source.

In chart bodies a `%%` glued to text (`100%% done`, `axisFormat %d%%`) stays text; `%%` at the start
of a line or after a blank starts a comment. Deliberate differences from v12 are listed at the top of each `src/chart_<kind>.pion`.

### Additional diagrams in v0.5.0

- [**Packet**](https://mermaid.js.org/syntax/packet.html) accepts `packet` and `packet-beta`,
  inclusive bit ranges, single bits and relative bit counts. Fields crossing a 32-bit row
  boundary are split into separate boxes. The node limit covers rows and field fragments.
- [**Kanban**](https://mermaid.js.org/syntax/kanban.html) uses indentation to associate cards
  with columns. Card metadata displays the assignee, priority and ticket as text.
- [**Radar**](https://mermaid.js.org/syntax/radar.html) accepts `radar` and `radar-beta`, axes,
  positional and named series values, `min`, `max`, `ticks`, and polygon or circular graticules.
  The node budget includes plotted points and grid marks.
- [**Treemap**](https://mermaid.js.org/syntax/treemap.html) accepts `treemap` and `treemap-beta`,
  indented sections, nonnegative leaf weights and safe `classDef` paints. The squarified
  layout allocates leaf area by weight.
- [**Requirement**](https://mermaid.js.org/syntax/requirementDiagram.html) uses
  `requirementDiagram` for requirements, elements, and directed `satisfies`, `verifies`,
  `refines`, `traces`, `contains`, `copies`, and `derives` relations.
- [**C4**](https://mermaid.js.org/syntax/c4.html) accepts `C4Context`, `C4Container`,
  `C4Component`, `C4Dynamic`, and `C4Deployment`. It supports people, systems, containers,
  components, nested boundary and deployment boxes, relationship macros, and element paints.
  Directional relationship and layout hints use the package's layered placement. Links and
  sprites are kept out of the SVG.

### Chart scene primitives

Chart kinds put their geometry in `Scene.marks : Array[SceneMark]` (`rect`, `circle`, `path`, `text`;
layer 0 under nodes/edges, 1 over them). Paints are theme roles resolved at render time (`background`,
`card`, `border`, `text`, `line`, `accent`, `muted`, `brand`, `series:N` from a 12-colour light / dark
categorical palette, `series_text:N`) or literal CSS paints that pass `is_safe_paint`; path data is
built from numbers only (`PathBuilder`), class names and dash arrays are whitelisted, and all text is
XML-escaped. `marks` is empty for the five graph families, whose output is byte-identical to v0.3.0.

## Public API

v0.5.0 adds `Packet`, `Kanban`, `Radar`, `Treemap`, `Requirement`, and `C4` to
`Diagram`. Update exhaustive matches when adopting the new variants. `ClassDiagram.namespaces`
lists namespace IDs, display labels and parents. Include `namespaces: []` in class diagram
literals that have no namespace. Class namespace depth is capped at 64, including dotted
segments. A lower value in `ParseLimits` takes precedence.

- `parse(src : String) -> Result[Diagram, ParseError]`
- `layout(diagram : Diagram) -> Scene`
- `layout_sugiyama(input : GraphInput) -> Scene`
- `measure_layout(scene : Scene) -> LayoutMetrics`
- `render_svg(scene : Scene) -> String`
- `render(src : String) -> Result[String, ParseError]`
- `canonical_graph_json(d : Diagram) -> String`

### Themed rendering (v0.3.0)

All of the above keep their exact v0.2.0 output (bench SHA-256s unchanged), except that class and ER
edges now carry real UML / crow's-foot markers. The options API adds:

- `RenderTheme` (`dark`, `background`, `card`, `border`, `text`, `line`, `accent`, `muted`, `brand`,
  `font_family`, `font_size`) with `RenderTheme::default_light()` / `default_dark()`. Every colour is
  checked against a plain-CSS-colour whitelist (`is_safe_paint`): `url(...)`, quotes or markup fall
  back to the default theme's value.
- `RenderOptions` (`theme`, `fill_background`, `width_hint`, `measure_text`, `limits`) with
  `RenderOptions::default()`; `ParseLimits` (`max_text_size` 50 000 B, `max_edges` 500,
  `max_nodes` 2 000, `max_depth` 64 by default, `ParseLimits::unlimited()`).
- `render_with_options(src, opts) -> Result[RenderedChart, ParseError]`: `RenderedChart { svg, width, height }`,
  `width`/`height` > 0 and equal to the `viewBox`; with `fill_background` the first child of `<svg>` is
  `<rect x="0" y="0" width=".." height=".." fill="<background>"/>`. Never emits `<foreignObject>`.
- `layout_with_options(diagram, opts) -> Scene`: text measured per line with
  `opts.measure_text(line, font_size_px, bold)` or the built-in `measure_text_width` (UTF-8
  codepoints: CJK / Hangul / fullwidth / emoji 1 em, combining and zero-width marks 0, proportional
  Latin), for every diagram family; sequence diagrams also get dashed lifelines.
- `render_svg_with_options(scene, node_styles, opts)`, `render_scene(scene, opts)`,
  `diagram_node_styles(d)`, `parse_with_limits(src, limits)`, `check_limits(d, limits)`.

Theme roles: nodes and actors `card` / `border` / `text`; edges, signals and markers `line`
(hollow markers filled `card`); edge labels and titles `text`, on a `background` box; subgraphs,
namespaces and composite states `muted`; notes `accent` with a `brand` border; activations `accent`;
sequence blocks are outlines. Font sizes: nodes `font_size`, edge labels 11/13 of it, group titles 12/13.

Class relations map to `start_arrow` / `end_arrow` `triangle` (`<|--`, `..|>`), `diamond_filled`
(`*--`), `diamond_open` (`o--`), `arrow` (`-->`, `..>`) and `lollipop` (`()--`); ER cardinalities to
`er_one`, `er_zero_or_one`, `er_one_or_more`, `er_zero_or_more`. `ClassRelation` gains
`start_marker` / `end_marker : ClassMarker`.

## Architecture

- `src/ast.pion` — Immutable AST & `ParseError` definitions
- `src/lex.pion` — Byte-level scanning, quote unescaping, JSON/XML escaping
- `src/parser.pion` + `src/parser_{flow,seq,state,class,er}.pion` — Five graph-family parsers
- `src/chart_<kind>.pion` — Parser, layout, canonical JSON and limits of each chart kind; `src/chart_common.pion` shared helpers
- `src/marks.pion` — `SceneMark` primitives, `PathBuilder`, colour roles and their SVG writer
- `src/sugiyama.pion` — Pure Pion cluster-aware Sugiyama/Dagre layered graph layout (iterative stack-safe DFS cycle breaking, longest-path + source tightening + rank-doubling for edge labels & parallel edges, O(N+G) post-order group hierarchy, cluster-preserving barycenter multi-sweep crossing minimization with Fenwick-tree crossing counter, O(V+E) constraint-DAG X compaction & vertical cluster-padded Y spacing, band-safe polyline routing, `TB`/`BT`/`LR`/`RL` transforms)
- `src/layout_seq.pion` — Iterative, stack-safe Sequence Diagram 2D layout engine
- `src/scene.pion` — Unified `Scene` IR + `measure_layout` quality metrics
- `src/svg.pion` — Deterministic, XML/UTF-8-safe SVG emitter with multi-shape geometry, inline styles, multi-line `<tspan>` labels, and class/ER member rendering
- `src/canon.pion` — Deterministic canonical topology JSON serializer
- `src/theme.pion` — `RenderTheme` / `RenderOptions` / `ParseLimits`, UTF-8 text measurement, colour whitelist
- `wasm_smoke/` — Wasm32 compilation verification target
- `bench/` — Head-to-head benchmarks vs official Node.js `mermaid` + `@dagrejs/dagre` and vs Rust `merman` (`run_merman_bench.sh`)

## Verification (v0.5.0)

Phase 1 verification uses compiler revision `974cc451558060e28affaa6d83adeececbb50a2f` on Native and Wasm32. The smoke program emits the full
SVG for all 21 diagram kinds. Native dev, Native release, Wasm32 dev, and Wasm32 release can
be compared by SHA-256. The native thread smoke renders the namespace regression and all six
new diagram kinds concurrently on eight threads.

```sh
pionc test --json packages/mermaid
pionc test --target wasm32 --json packages/mermaid
BASE_REF=06c15528 sh packages/mermaid/bench/run_merman_bench.sh
```

The benchmark checks AST counts, finite geometry, closed SVG and safe Pion paints for 65 Merman
fixtures before timing. It includes both restored namespace cases and all six additional
diagram kinds. `BASE_REF` also runs the 57-fixture legacy workload against that revision. See
[BENCHMARKS.md](../../BENCHMARKS.md#mermaid) for measurements.

## Verification (v0.4.0)

- 383/383 unit tests (`pionc test --json packages/mermaid`): 155 from v0.3.0 plus 228 for the chart kinds (pie 17, gantt 30, timeline 16, mindmap 24, gitGraph 30, quadrant 21, journey 15, xychart 27, sankey 16, block 32), each written first and failing against a stub.
- Red-team audit (`sh packages/mermaid/audit/run_audit.sh`): 63/63 red-team tests pass; geometry audit against `@dagrejs/dagre` 3.1.3 on identical boxes: **0/17** layouts with geometry defects (v0.1.0: 14/17 worse than dagre); 12 DoS probes with 0 SIGSEGV.
- Wasm32: `pionc build --target wasm32 packages/mermaid/wasm_smoke`.

## Head-to-head vs Rust `merman` (v0.4.0 performance pass)

Reference: [`merman`](https://github.com/Latias94/merman) 0.12.3 (commit `e215ec6e6b1f`), built `--release`
(`lto = "thin"`, `codegen-units = 1`) through `bench/merman_rs`; Pion side `bench/bench_merman`
(`pionc build --release`, CI toolchain `PION_REV`).

Reproduce (clones merman at the pinned commit, builds everything, writes nothing inside the repository):

```sh
BASE_REF=2c34ac4 CORE=5 sh packages/mermaid/bench/run_merman_bench.sh
```

It prints (1) the steady-state table (whole corpus x `E2E_ITERS`=20 per process), (2) the cold-start
table (1 x corpus, process start included), both through `scripts/bench_compare.py --warmup 1 --rounds 5`
with the SHA-256 check, and (3) the per-case / per-stage table (best of `STAGE_RUNS`=3). `BASE_REF`
(optional) builds the same harness against packages/mermaid at that ref for the before column; `CORE`
(optional) pins every timed process to one core.

- **Corpus**: merman's own `crates/merman/benches/fixtures`, every fixture both libraries render as the
  same diagram kind: 57 cases over 15 kinds (93,550 B), front matter and stress fixtures included.
  Left out: `class_nested_namespaces{,_large}` (nested `namespace` blocks: packages/mermaid reports a
  parse error, a functional gap), `frontmatter_indented` (indented `---` front matter: merman's strict
  parse rejects it, packages/mermaid accepts it), `error_basic` (invalid on purpose) and the kinds
  packages/mermaid does not implement.
- **What is timed**: parse + layout + SVG render of every case, with `RenderTheme::default_light()` and
  unlimited input limits (the calls `render_with_options` makes); merman with its headless SVG defaults
  and the deterministic render environment. Each process does exactly that work: the kind printed per
  case comes from the first iteration's own render. **The two SVGs are not the same document**: merman
  reproduces mermaid's DOM (CSS, font metrics, mermaid's dagre ports, front-matter config such as themes)
  and does more work per diagram; packages/mermaid emits its own compact themed SVG and only reads the
  front-matter keys it uses (`frontmatter_deep_config`'s 60x is mostly that). The numbers compare
  "Mermaid source to SVG" for each library as shipped, not two implementations of one algorithm.
- **SHA-256 check**: both CLIs print one `<case>\t<kind>\tok` line per case; the stdout hash
  (`1133826ebf7a07c8…`, 1,930 B) is identical for merman, Pion before and Pion after in every round.
- **Host**: Linux x86_64, AMD Ryzen 7 PRO 8845HS, no other workload scheduled, every process pinned to
  one core (`taskset -c 5`, its SMT sibling idle); 5-run noise self-test (Pion after, 20 x corpus)
  122–137 ms.

### Whole corpus

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | Peak RSS | vs merman |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Steady state, 20 x corpus per process | `merman-rs` | 1004.426 | 976.147 | 1052.817 | 28.81 MiB | 1.00x |
| | Pion before (v0.4.0, `2c34ac4`) | 175.016 | 166.501 | 211.599 | 5.23 MiB | 5.74x |
| | **Pion after** | **118.785** | 117.623 | 145.688 | 5.04 MiB | **8.46x** |
| Cold start, 1 x corpus (process start included) | `merman-rs` | 58.963 | 57.117 | 65.419 | 28.92 MiB | 1.00x |
| | Pion before | 13.051 | 12.304 | 14.050 | 5.20 MiB | 4.52x |
| | **Pion after** | **10.492** | 9.281 | 11.055 | 4.93 MiB | **5.62x** |

### Per case and stage (in-process, µs per render; median of 5 batches of 40, best of 3 runs)

`parse` = source to model, `layout` = model to geometry, `render` = geometry to SVG string, `e2e` = all
three in one call (merman `render` is timed on a freshly prepared artifact each iteration).

| Case | merman | Pion before | Pion after | after vs before | merman ÷ Pion after | parse merman / Pion | layout merman / Pion | render merman / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `flowchart_tiny` | 145.4 | 6.3 | 5.1 | -20% | **28.51x** | 5.0 / 1.2 | 41.3 / 2.1 | 58.7 / 1.1 |
| `flowchart_small` | 253.4 | 30.4 | 23.4 | -23% | **10.83x** | 19.6 / 8.2 | 97.0 / 7.7 | 89.5 / 4.6 |
| `flowchart_medium` | 1079.4 | 149.6 | 112.3 | -25% | **9.61x** | 114.4 / 45.5 | 574.5 / 31.5 | 298.2 / 21.9 |
| `flowchart_large` | 3774.5 | 700.5 | 509.3 | -27% | **7.41x** | 613.3 / 216.9 | 2234.1 / 146.0 | 1007.5 / 99.0 |
| `flowchart_asymmetric_components` | 545.1 | 56.4 | 37.9 | -33% | **14.37x** | 31.1 / 9.9 | 294.0 / 17.1 | 164.3 / 7.0 |
| `flowchart_backedges_subgraphs` | 1010.0 | 88.4 | 59.2 | -33% | **17.05x** | 42.7 / 13.8 | 521.3 / 35.3 | 241.3 / 9.6 |
| `flowchart_component_packing` | 781.8 | 74.5 | 52.6 | -29% | **14.87x** | 46.1 / 15.2 | 436.9 / 23.5 | 235.4 / 9.1 |
| `flowchart_direction_conflict` | 872.1 | 85.3 | 59.0 | -31% | **14.77x** | 41.6 / 15.2 | 460.2 / 28.6 | 259.8 / 10.0 |
| `flowchart_fanout_returns` | 871.8 | 95.1 | 73.6 | -23% | **11.85x** | 50.0 / 15.8 | 401.6 / 36.7 | 323.3 / 10.8 |
| `flowchart_fanout_returns_dagre_classic` | 522.9 | 92.2 | 68.3 | -26% | **7.66x** | 65.7 / 16.3 | 195.4 / 35.9 | 144.1 / 10.8 |
| `flowchart_grid_feedback` | 1267.5 | 155.2 | 108.9 | -30% | **11.64x** | 40.3 / 13.4 | 700.7 / 74.4 | 426.7 / 17.1 |
| `flowchart_label_collision` | 581.4 | 51.2 | 37.5 | -27% | **15.53x** | 29.1 / 11.6 | 213.8 / 14.3 | 245.7 / 8.5 |
| `flowchart_lanes_crossfeed` | 951.6 | 71.5 | 56.8 | -21% | **16.75x** | 37.7 / 13.9 | 485.5 / 26.2 | 301.8 / 9.0 |
| `flowchart_long_edge_labels` | 1463.4 | 80.0 | 55.4 | -31% | **26.41x** | 47.4 / 19.4 | 817.0 / 21.0 | 373.9 / 11.1 |
| `flowchart_long_edge_labels_dagre_classic` | 819.9 | 77.5 | 56.9 | -27% | **14.40x** | 70.9 / 20.6 | 566.3 / 22.8 | 207.8 / 13.0 |
| `flowchart_medium_dagre_classic` | 1528.9 | 157.3 | 116.5 | -26% | **13.13x** | 138.3 / 48.1 | 979.2 / 34.0 | 276.5 / 22.2 |
| `flowchart_nested_clusters` | 913.1 | 97.7 | 59.0 | -40% | **15.48x** | 53.8 / 17.7 | 583.7 / 32.9 | 252.3 / 8.9 |
| `flowchart_nested_clusters_dagre_classic` | 1010.9 | 95.2 | 62.5 | -34% | **16.18x** | 81.2 / 17.8 | 666.2 / 30.9 | 187.5 / 9.1 |
| `flowchart_parallel_label_stack` | 620.7 | 51.9 | 36.6 | -30% | **16.97x** | 29.6 / 12.4 | 282.4 / 14.6 | 229.4 / 7.7 |
| `flowchart_parallel_merges` | 772.1 | 85.1 | 59.8 | -30% | **12.91x** | 40.9 / 14.0 | 349.7 / 31.6 | 237.8 / 10.0 |
| `flowchart_ports_heavy` | 1176.9 | 140.2 | 95.0 | -32% | **12.38x** | 65.2 / 26.0 | 629.0 / 54.7 | 468.4 / 16.3 |
| `flowchart_ports_heavy_dagre_classic` | 652.5 | 136.6 | 96.0 | -30% | **6.80x** | 80.3 / 26.1 | 270.8 / 57.4 | 195.6 / 16.4 |
| `flowchart_selfloop_bidi` | 902.6 | 81.7 | 56.9 | -30% | **15.87x** | 33.2 / 11.8 | 445.5 / 29.5 | 349.4 / 11.2 |
| `flowchart_sparse_components` | 590.5 | 46.0 | 33.8 | -26% | **17.46x** | 34.3 / 11.2 | 314.2 / 13.1 | 160.7 / 6.8 |
| `flowchart_svg_label_reuse` | 2054.7 | 394.6 | 278.8 | -29% | **7.37x** | 183.1 / 111.8 | 1262.5 / 117.0 | 581.4 / 35.1 |
| `flowchart_weave` | 1883.5 | 110.2 | 75.5 | -31% | **24.95x** | 52.2 / 18.8 | 995.1 / 43.2 | 617.0 / 11.4 |
| `flowchart_weave_dagre_classic` | 940.0 | 110.0 | 76.9 | -30% | **12.22x** | 68.7 / 19.2 | 448.0 / 42.7 | 189.4 / 11.3 |
| `class_tiny` | 117.9 | 3.7 | 3.4 | -10% | **35.20x** | 4.7 / 0.7 | 30.1 / 1.2 | 42.7 / 0.8 |
| `class_medium` | 687.6 | 104.7 | 55.6 | -47% | **12.36x** | 74.0 / 16.2 | 229.0 / 18.3 | 341.2 / 12.8 |
| `class_large` | 3740.0 | 616.3 | 225.1 | -63% | **16.62x** | 256.6 / 68.0 | 1975.1 / 94.2 | 1352.2 / 43.8 |
| `state_tiny` | 162.9 | 5.4 | 4.5 | -16% | **36.00x** | 6.9 / 0.8 | 40.1 / 2.2 | 60.5 / 1.1 |
| `state_medium` | 581.2 | 43.1 | 29.8 | -31% | **19.50x** | 46.2 / 5.2 | 147.0 / 15.8 | 292.7 / 7.7 |
| `sequence_tiny` | 52.0 | 5.0 | 3.7 | -27% | **14.16x** | 3.1 / 0.8 | 17.5 / 0.8 | 26.9 / 1.6 |
| `sequence_medium` | 142.2 | 37.2 | 25.0 | -33% | **5.69x** | 19.7 / 9.8 | 46.6 / 4.7 | 59.7 / 8.8 |
| `sequence_actor_only_control` | 44.7 | 4.0 | 3.0 | -25% | **14.66x** | 2.7 / 0.8 | 13.7 / 0.6 | 22.9 / 1.3 |
| `sequence_block_repeat_low` | 82.6 | 6.9 | 5.0 | -27% | **16.44x** | 4.0 / 1.6 | 25.7 / 0.8 | 41.6 / 1.8 |
| `sequence_block_repeat_medium` | 194.0 | 51.7 | 34.7 | -33% | **5.59x** | 26.8 / 13.9 | 77.9 / 7.0 | 76.2 / 12.0 |
| `sequence_block_repeat_high` | 941.3 | 393.0 | 246.7 | -37% | **3.82x** | 196.1 / 102.5 | 434.9 / 52.8 | 261.5 / 87.0 |
| `sequence_block_unique_high` | 937.7 | 380.5 | 261.4 | -31% | **3.59x** | 198.0 / 111.1 | 429.0 / 53.5 | 257.6 / 87.8 |
| `er_medium` | 302.0 | 23.1 | 17.6 | -24% | **17.19x** | 13.8 / 5.3 | 121.5 / 6.3 | 146.8 / 4.9 |
| `er_large` | 2489.0 | 280.1 | 187.1 | -33% | **13.31x** | 104.4 / 46.8 | 1343.7 / 79.7 | 986.0 / 37.7 |
| `pie_medium` | 24.1 | 20.1 | 11.4 | -43% | **2.11x** | 3.1 / 2.3 | 6.7 / 3.8 | 13.1 / 4.8 |
| `mindmap_medium` | 206.1 | 27.5 | 16.1 | -42% | **12.84x** | 13.3 / 2.3 | 93.1 / 7.1 | 76.7 / 5.5 |
| `journey_medium` | 31.8 | 28.1 | 19.0 | -32% | **1.67x** | 3.4 / 2.8 | 10.9 / 5.6 | 14.2 / 7.3 |
| `timeline_medium` | 35.6 | 22.6 | 12.6 | -44% | **2.82x** | 3.3 / 1.9 | 13.2 / 4.6 | 16.5 / 5.5 |
| `gantt_medium` | 47.8 | 39.1 | 26.2 | -33% | **1.82x** | 8.6 / 8.6 | 12.2 / 11.0 | 15.8 / 5.0 |
| `gitgraph_medium` | 41.0 | 23.0 | 14.1 | -39% | **2.91x** | 6.6 / 4.1 | 11.4 / 4.6 | 17.4 / 4.4 |
| `sankey_medium` | 24.6 | 14.9 | 10.3 | -31% | **2.39x** | 4.2 / 1.9 | 7.8 / 5.0 | 10.5 / 2.2 |
| `quadrant_medium` | 22.8 | 22.2 | 14.4 | -35% | **1.58x** | 6.2 / 5.4 | 5.8 / 3.8 | 9.0 / 4.1 |
| `block_medium` | 52.0 | 8.0 | 6.5 | -19% | **8.03x** | 4.5 / 1.6 | 10.9 / 2.5 | 27.2 / 1.6 |
| `xychart_medium` | 95.0 | 54.4 | 32.2 | -41% | **2.94x** | 11.1 / 5.0 | 29.3 / 11.7 | 44.5 / 13.0 |
| `xychart_large` | 227.0 | 141.1 | 80.5 | -43% | **2.82x** | 31.7 / 18.0 | 59.3 / 26.2 | 123.9 / 34.1 |
| `frontmatter_basic` | 166.0 | 6.8 | 5.6 | -18% | **29.52x** | 15.6 / 1.5 | 41.6 / 2.1 | 42.3 / 1.2 |
| `frontmatter_deep_config` | 571.3 | 11.2 | 9.6 | -15% | **59.82x** | 341.1 / 5.6 | 51.1 / 2.1 | 46.2 / 1.2 |
| `frontmatter_large_body` | 7463.1 | 1791.2 | 1272.3 | -29% | **5.87x** | 1121.3 / 581.4 | 4705.3 / 464.5 | 1461.7 / 199.1 |
| `stress_balanced_tree_009` | 224.3 | 33.2 | 20.4 | -39% | **10.98x** | 17.8 / 3.9 | 123.8 / 8.6 | 80.6 / 6.8 |
| `stress_class_dense_namespaces_generics_001` | 566.1 | 62.7 | 21.8 | -65% | **26.03x** | 30.5 / 7.4 | 282.8 / 7.8 | 207.3 / 5.2 |
| **sum of parse** | 4695.1 | 2423.9 | 1809.2 | -25% | **2.60x** | | | |
| **sum of layout** | 25663.0 | 2527.8 | 1933.7 | -24% | **13.27x** | | | |
| **sum of render** | 14298.4 | 2126.7 | 1019.2 | -52% | **14.03x** | | | |
| **sum of e2e** | 48260.5 | 7581.3 | 5039.1 | -34% | **9.58x** | | | |

Reading the table:

- Every case is faster than merman end to end, and every stage of every case is too. The closest are
  the small chart kinds, where a render takes 10–30 µs and fixed per-diagram costs dominate: `quadrant`
  1.58x, `journey` 1.67x, `gantt` 1.82x, `pie` 2.11x, `sankey` 2.39x.
- The tightest stage is `gantt_medium` parse, at parity (8.6 µs both): it replays dayjs' strict
  date parsing (read, re-format, compare) for every date and resolves `after` references in up to 11
  scheduling passes, as mermaid v12 does; what is left is per-statement string and allocation work, not
  an algorithmic difference. Before this pass six stages were behind merman (`class_large` parse 0.73x,
  `stress_class_dense_namespaces_generics_001` parse 0.81x, `gantt_medium` parse 0.87x and layout 0.85x,
  `journey_medium` render 0.89x, `quadrant_medium` layout 0.99x).
- No case got slower (smallest gain: `class_tiny` −10%).

### What changed (profile driven, output byte-identical)

`pionc run --profile=cpu,alloc` on the corpus showed allocation and reference counting (`pion_alloc_uninit`,
`pion_rc_dec`, `pion_destroy`) as the top self time, coming from short-lived strings: one `String` per SVG
number (`fmt_coord`) and per escaped attribute (`xml_escape`), `slice(i, i + k) == "tok"` token tests in the
parsers, six `replace` passes per label, per-call constant arrays (series palette, 30 class-relation
operators, 29 dayjs tokens, d3 tick tables), `"g:r"` string map keys and per-pair scratch arrays in the
Sugiyama crossing count. The pass writes numbers and escaped text straight into the pre-sized SVG
builder, compares tokens in place, makes the tables static, skips work that cannot match (no `<` in a
label, no `--`/`..` in a class line) and reuses scratch buffers: crossing positions of a high out-degree
node are sorted (O(d log d)) instead of insertion-sorted, and the cluster-aware layer sort shares one
per-group accumulator across layers, resetting only the groups a layer touched.

| Stage (sum over 57 cases) | Before | After | Change |
| --- | ---: | ---: | ---: |
| parse | 2423.9 µs | 1809.2 µs | −25.4% |
| layout | 2527.8 µs | 1933.7 µs | −23.5% |
| render | 2126.7 µs | 1019.2 µs | −52.1% |
| e2e | 7581.3 µs | 5039.1 µs | −33.5% |

Unchanged: 383/383 unit tests, 63/63 red-team tests and, byte for byte, 1,670 regression outputs: `render`,
`render_with_options` (light and dark themes), canonical JSON and layout metrics of 1,662 input files (the
audit corpora, the merman fixtures above, the `bench/gen_corpus.py` corpus and 1,600+ chart review and
mutation inputs) plus the stdout of `bench_parse`, `bench_layout` and the audit `probe`; also a
high-degree stress file (hubs of out-degree 20–400, 30 clusters fed by one node). Wasm32 output equals
Native output on the same inputs. `wasm_smoke`: 504,642 B → 503,722 B (−920 B, −0.2%).

## Benchmarks (`Darwin arm64`, `scripts/bench_compare.py --warmup 1 --rounds 5`, SHA-256 verified)

### v0.2.0 Adversarial Head-to-Head (`run_audit.sh`, full cluster / label / parallel-edge layout, vs official `mermaid` 12.3.0 + `dagre`)

| Workload | Pion speedup |
| --- | ---: |
| `subgraphs 300` | **217.2x** |
| `dense 40` | **110.1x** |
| `wide 2000` | **87.3x** |
| `scc 200` | **82.3x** |

### Original `bench/` workloads (as recorded in v0.1.0)

#### Steady-State Pure Compute (amortizes process startup)

1. **Parse + Canonical Topology JSON (`--iters 50`, 6 diagrams incl. 320-node flowchart, 1,120,750 B total input, `sha256:2f819d7bc0dd394d...`)**:
   - `node-mermaid` (official `mermaid` + `linkedom`): **13,376.880 ms** median (~267.5 ms/pass), **252.36 MiB** Peak RSS
   - `pion-mermaid` (Pion Native `--release`): **45.997 ms** median (~0.92 ms/pass), **2.72 MiB** Peak RSS (**290.82x faster**)
   - *Methodology note*: CPU profiling (`node --cpu-prof`) shows ~78–84% of `node-mermaid`'s time in this benchmark is spent in `assignWithDepth` (mermaid's config deep-merge invoked per vertex/class/state), while the jison parser itself is ~2–3%. The 290x figure therefore reflects end-to-end "Pion vs official `mermaid` as shipped", not raw parser-vs-parser throughput alone.
2. **Layered Graph Layout (`--iters 20`, 50 / 200 / 500 nodes, 1,088 edges incl. cycles & long edges, 442,380 B total input, `sha256:477f544c81534122...`)**:
   - `node-dagre` (official `@dagrejs/dagre`): **8,041.165 ms** median (~402.1 ms/pass), **318.91 MiB** Peak RSS
   - `pion-sugiyama` (Pion Native `--release`): **27.840 ms** median (~1.39 ms/pass), **2.88 MiB** Peak RSS (**288.84x faster**)
   - *Methodology note*: `@dagrejs/dagre` defaults to `ranker: "network-simplex"` (~55% of its runtime), whereas `pion-sugiyama` uses longest-path + source tightening. Even against `ranker: "longest-path"`, Pion remains ~100x+ faster.

#### Cold-Start CLI (1x process startup + execution, for reference)

1. **Parse + Canonical Topology JSON (`--iters 1`, `sha256:12ff4e02e48548c4...`)**:
   - `node-mermaid`: **381.285 ms** median, **108.47 MiB** Peak RSS
   - `pion-mermaid`: **8.518 ms** median, **2.64 MiB** Peak RSS (**44.76x faster**)
2. **Layered Graph Layout (`--iters 1`, `sha256:a61c633038f51153...`)**:
   - `node-dagre`: **572.356 ms** median, **234.11 MiB** Peak RSS
   - `pion-sugiyama`: **9.809 ms** median, **2.88 MiB** Peak RSS (**58.35x faster**)
