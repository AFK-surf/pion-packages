# `mermaid` (Pure Pion Mermaid Parser + Sugiyama/Dagre Layout Engine)

Pure Pion, zero-JS, zero-DOM (`linkedom`-free), zero-`World` Mermaid diagram parser, Sugiyama/Dagre layered graph layout engine, Sequence 2D layout engine, unified `Scene` IR, SVG renderer, and canonical topology JSON serializer.

## Supported Diagrams

15 diagram kinds: 5 graph families laid out by the Sugiyama / sequence engines, and 10 chart kinds
laid out by their own engines and drawn with `SceneMark` primitives.

### Graph families

- **Flowchart (`flowchart` / `graph` `TD|TB|BT|LR|RL`)**: YAML frontmatter (`---...---`), Unicode IDs, all 14 node shapes (`[]`, `()`, `([])`, `[[]]`, `[()]`, `(())`, `((()))`, `{}`, `{{}}`, `>]`, `[/ /]`, `[\ \]`, `[/ \]`, `[\ /]`) plus v11 `@{ shape, label }` syntax, all edge styles & arrows (`-->`, `---`, `-.->`, `==>`, `~~~`, `<-->`, `o--o`, `x--x`, `--x`, `--o`), pipe & inline labels (with or without spaces, e.g. `A--text-->B`), edge IDs (`e1@-->`) and edge attributes (`e1@{...}`), chaining, `&` multi-source/multi-target, nested `subgraph ... end` with per-subgraph `direction` and cluster-to-cluster edges, `classDef`/`class`/`:::`/`style`, `accTitle`/`accDescr` (single & multi-line), `%%` comments, entity decoding (`#quot;`, `#amp;`, `#9829;`), markdown strings, and `<br/>` multi-line labels.
- **Sequence Diagram (`sequenceDiagram`)**: `participant`/`actor` aliases (incl. `create participant`, `@{ type }`, `box ... end`), all arrow kinds (incl. bidirectional `<<->>` / `<<-->>` and central connections `()`), activations (`+`/`-`, `activate`/`deactivate`), `Note left of / right of / over`, nested `loop`/`alt`/`else`/`opt`/`par`/`and`/`critical`/`option`/`break`/`rect` blocks (iterative layout, stack-safe on deep nesting), `autonumber` (`start step` / `off`), `link`/`links`, `accTitle`/`accDescr`, semicolon-separated statements, and full 2D coordinate layout.
- **State Diagram (`stateDiagram` / `stateDiagram-v2`)**: scoped `[*]` start/end nodes, transitions with labels, `state "Desc" as id`, `id : desc`, `:::class`, nested composite states `state Foo { ... }`, `--` concurrency regions, `<<choice>>`/`<<fork>>`/`<<join>>`, inline, multiline, and floating `note`, `hide empty description`, `direction`.
- **Class Diagram (`classDiagram`)**: class blocks, bracket labels `class A["Label"]`, fields/methods/visibility (`+`/`-`/`#`/`~`), generics `~T~`, annotations `<<interface>>`/`<<abstract>>`, namespaces (including backtick-quoted names), all single-way and two-way UML relation kinds and cardinalities, `classDef`/`:::`/`callback`.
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

### Chart scene primitives

Chart kinds put their geometry in `Scene.marks : Array[SceneMark]` (`rect`, `circle`, `path`, `text`;
layer 0 under nodes/edges, 1 over them). Paints are theme roles resolved at render time (`background`,
`card`, `border`, `text`, `line`, `accent`, `muted`, `brand`, `series:N` from a 12-colour light / dark
categorical palette, `series_text:N`) or literal CSS paints that pass `is_safe_paint`; path data is
built from numbers only (`PathBuilder`), class names and dash arrays are whitelisted, and all text is
XML-escaped. `marks` is empty for the five graph families, whose output is byte-identical to v0.3.0.

## Public API

v0.4.0 adds the `Diagram` variants `Pie`, `Gantt`, `Mindmap`, `GitGraph`, `Timeline`, `Quadrant`,
`Journey`, `XyChart`, `Block`, `Sankey` (with their AST types) and the `Scene.marks` field; code that
matches `Diagram` exhaustively or builds `Scene` literals needs a `_` arm / `marks: []`. Everything
else is unchanged.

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
  Latin), for all five diagram families; sequence diagrams also get dashed lifelines.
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

## Verification (v0.4.0)

- 383/383 unit tests (`pionc test --json packages/mermaid`): 155 from v0.3.0 plus 228 for the chart kinds (pie 17, gantt 30, timeline 16, mindmap 24, gitGraph 30, quadrant 21, journey 15, xychart 27, sankey 16, block 32), each written first and failing against a stub.
- Red-team audit (`sh packages/mermaid/audit/run_audit.sh`): 63/63 red-team tests pass; geometry audit against `@dagrejs/dagre` 3.1.3 on identical boxes: **0/17** layouts with geometry defects (v0.1.0: 14/17 worse than dagre); 12 DoS probes with 0 SIGSEGV.
- Wasm32: `pionc build --target wasm32 packages/mermaid/wasm_smoke`.

## Head-to-head vs Rust `merman` (v0.4.0 performance pass)

Reference: [`merman`](https://github.com/Latias94/merman) 0.12.3 (commit `e215ec6e6b1f`), built `--release`
(`lto = "thin"`, `codegen-units = 1`) through `bench/merman_rs`; Pion side `bench/bench_merman`
(`pionc build --release`, CI toolchain `PION_REV`). Run everything with
`sh packages/mermaid/bench/run_merman_bench.sh` (clones merman at the pinned commit, builds both, writes
nothing inside the repository).

- **Corpus**: merman's own `crates/merman/benches/fixtures`, every fixture of a diagram kind both libraries
  implement: 52 cases over 15 kinds (59,324 B). Not included: `class_nested_namespaces{,_large}` (nested
  `namespace` blocks, which packages/mermaid rejects with a parse error: a functional gap, not a speed result),
  `error_basic` (invalid on purpose) and the kinds packages/mermaid does not implement.
- **What is timed**: parse + layout + SVG render of every case, with packages/mermaid's
  `RenderTheme::default_light()` and unlimited input limits; merman with its headless SVG defaults and the
  deterministic render environment. **The two SVGs are not the same document**: merman reproduces
  mermaid's DOM (CSS, font metrics, mermaid's dagre ports) and does more work per diagram, packages/mermaid
  emits its own compact themed SVG. The numbers compare "Mermaid source to SVG" for each library as shipped,
  not two implementations of one algorithm.
- **SHA-256 check**: both CLIs print one `<case>\t<kind>\tok` line per case after rendering; the
  stdout hash (`28a21d672b170403…`, 1,738 B) is identical for merman, Pion before and Pion after in every
  round, i.e. both libraries accepted all 52 inputs as the same diagram kinds.
- **Host**: Linux x86_64, AMD Ryzen 7 PRO 8845HS, machine otherwise idle, every process pinned to one
  core (`taskset -c 5`, its SMT sibling idle); 5-run noise self-test 89–98 ms.

### Whole corpus (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved)

| Workload | Implementation | Median (ms) | Min (ms) | P95 (ms) | Peak RSS | vs merman |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Steady state, 20 x corpus per process | `merman-rs` | 713.411 | 705.182 | 729.570 | 28.21 MiB | 1.00x |
| | Pion before (v0.4.0, `2c34ac4`) | 129.044 | 127.167 | 131.790 | 4.20 MiB | 5.53x |
| | **Pion after** | **90.744** | 89.137 | 92.014 | 4.16 MiB | **7.86x** |
| Cold start, 1 x corpus (process start included) | `merman-rs` | 45.092 | 44.563 | 46.088 | 27.50 MiB | 1.00x |
| | Pion before | 18.782 | 18.161 | 19.176 | 5.41 MiB | 2.40x |
| | **Pion after** | **15.491** | 13.958 | 16.585 | 4.22 MiB | **2.91x** |

### Per case and stage (in-process, µs per render; median of 5 batches of 40, best of 3 runs)

`parse` = source to model, `layout` = model to geometry, `render` = geometry to SVG string, `e2e` = all
three in one call (merman `render` is timed on a freshly prepared artifact each iteration).

| Case | merman | Pion before | Pion after | after vs before | merman ÷ Pion after | parse merman / Pion | layout merman / Pion | render merman / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `flowchart_tiny` | 133.4 | 6.4 | 5.0 | -22% | **26.81x** | 5.1 / 1.2 | 39.8 / 2.0 | 53.2 / 1.1 |
| `flowchart_small` | 231.7 | 28.1 | 20.9 | -26% | **11.07x** | 18.9 / 8.1 | 90.8 / 7.5 | 82.3 / 4.3 |
| `flowchart_medium` | 968.8 | 135.0 | 96.8 | -28% | **10.01x** | 104.3 / 44.2 | 528.5 / 30.2 | 259.7 / 20.2 |
| `flowchart_large` | 3298.0 | 595.7 | 432.8 | -27% | **7.62x** | 537.3 / 192.9 | 1965.5 / 127.2 | 854.8 / 91.0 |
| `flowchart_asymmetric_components` | 482.3 | 51.0 | 35.5 | -30% | **13.57x** | 30.2 / 10.2 | 258.0 / 17.2 | 141.2 / 6.9 |
| `flowchart_backedges_subgraphs` | 816.2 | 81.2 | 56.8 | -30% | **14.38x** | 36.6 / 13.8 | 498.2 / 32.1 | 227.4 / 9.0 |
| `flowchart_component_packing` | 694.2 | 68.3 | 47.6 | -30% | **14.57x** | 39.4 / 15.0 | 374.2 / 22.1 | 202.9 / 8.8 |
| `flowchart_direction_conflict` | 730.9 | 74.5 | 53.1 | -29% | **13.77x** | 37.6 / 15.2 | 398.7 / 26.9 | 225.9 / 9.7 |
| `flowchart_fanout_returns` | 759.6 | 84.8 | 62.4 | -26% | **12.17x** | 38.4 / 15.9 | 373.3 / 33.2 | 289.7 / 10.6 |
| `flowchart_fanout_returns_dagre_classic` | 427.5 | 86.2 | 62.5 | -27% | **6.84x** | 51.4 / 16.3 | 174.6 / 33.4 | 126.8 / 10.7 |
| `flowchart_grid_feedback` | 1031.5 | 142.2 | 101.0 | -29% | **10.22x** | 36.9 / 13.4 | 616.6 / 67.6 | 341.5 / 16.2 |
| `flowchart_label_collision` | 458.1 | 48.4 | 34.5 | -29% | **13.26x** | 27.2 / 11.2 | 178.1 / 13.6 | 204.2 / 8.2 |
| `flowchart_lanes_crossfeed` | 765.0 | 64.7 | 47.0 | -27% | **16.28x** | 35.5 / 13.5 | 392.5 / 23.9 | 258.2 / 8.5 |
| `flowchart_long_edge_labels` | 1051.8 | 72.1 | 51.6 | -28% | **20.38x** | 39.6 / 18.9 | 665.8 / 20.9 | 297.6 / 10.4 |
| `flowchart_long_edge_labels_dagre_classic` | 723.4 | 73.1 | 52.8 | -28% | **13.71x** | 53.6 / 19.2 | 444.5 / 20.9 | 168.6 / 10.4 |
| `flowchart_medium_dagre_classic` | 1268.4 | 136.7 | 97.8 | -28% | **12.97x** | 121.0 / 45.0 | 857.0 / 31.0 | 227.9 / 20.3 |
| `flowchart_nested_clusters` | 784.1 | 81.5 | 55.6 | -32% | **14.09x** | 45.5 / 16.9 | 476.6 / 29.6 | 205.5 / 8.4 |
| `flowchart_nested_clusters_dagre_classic` | 847.4 | 82.4 | 57.3 | -30% | **14.78x** | 61.3 / 17.3 | 580.8 / 29.3 | 137.2 / 8.4 |
| `flowchart_parallel_label_stack` | 502.9 | 48.1 | 34.1 | -29% | **14.75x** | 26.8 / 11.8 | 240.6 / 13.7 | 189.5 / 7.4 |
| `flowchart_parallel_merges` | 602.7 | 76.2 | 54.3 | -29% | **11.10x** | 34.2 / 13.5 | 312.5 / 29.9 | 201.2 / 9.7 |
| `flowchart_ports_heavy` | 1027.0 | 124.3 | 88.9 | -29% | **11.56x** | 55.9 / 23.6 | 518.7 / 48.2 | 396.9 / 15.6 |
| `flowchart_ports_heavy_dagre_classic` | 570.9 | 125.3 | 89.2 | -29% | **6.40x** | 71.1 / 24.0 | 236.4 / 47.9 | 177.9 / 15.6 |
| `flowchart_selfloop_bidi` | 758.6 | 76.9 | 53.0 | -31% | **14.33x** | 30.9 / 11.9 | 379.4 / 28.1 | 303.1 / 10.8 |
| `flowchart_sparse_components` | 480.9 | 42.9 | 31.5 | -27% | **15.27x** | 29.5 / 11.1 | 268.4 / 12.7 | 140.5 / 6.3 |
| `flowchart_svg_label_reuse` | 1725.9 | 349.1 | 257.4 | -26% | **6.70x** | 155.0 / 104.8 | 1032.1 / 112.8 | 495.1 / 33.5 |
| `flowchart_weave` | 1593.1 | 100.7 | 73.1 | -27% | **21.79x** | 45.8 / 19.1 | 853.3 / 41.0 | 523.3 / 11.0 |
| `flowchart_weave_dagre_classic` | 700.2 | 102.7 | 72.6 | -29% | **9.65x** | 63.4 / 19.3 | 387.7 / 41.2 | 157.6 / 10.9 |
| `class_tiny` | 88.3 | 3.6 | 3.1 | -16% | **28.71x** | 4.6 / 0.7 | 23.8 / 1.1 | 34.4 / 0.8 |
| `class_medium` | 600.4 | 93.4 | 47.4 | -49% | **12.67x** | 66.2 / 15.7 | 185.7 / 17.8 | 303.6 / 12.7 |
| `class_large` | 3031.0 | 566.8 | 199.8 | -65% | **15.17x** | 241.2 / 65.1 | 1596.8 / 86.2 | 1158.2 / 41.7 |
| `state_tiny` | 131.8 | 5.3 | 4.4 | -18% | **30.13x** | 6.5 / 0.8 | 35.0 / 2.1 | 55.3 / 1.0 |
| `state_medium` | 475.4 | 41.1 | 28.7 | -30% | **16.57x** | 42.3 / 5.1 | 130.7 / 14.9 | 257.7 / 7.5 |
| `sequence_tiny` | 46.2 | 5.1 | 3.5 | -32% | **13.19x** | 3.0 / 0.8 | 15.1 / 0.7 | 24.5 / 1.6 |
| `sequence_medium` | 117.8 | 36.5 | 23.8 | -35% | **4.95x** | 18.1 / 9.4 | 42.0 / 4.6 | 52.1 / 8.5 |
| `sequence_actor_only_control` | 40.8 | 4.0 | 3.0 | -27% | **13.83x** | 2.6 / 0.8 | 13.5 / 0.5 | 21.7 / 1.2 |
| `sequence_block_repeat_low` | 73.6 | 6.8 | 4.8 | -30% | **15.26x** | 3.9 / 1.6 | 23.9 / 0.8 | 36.7 / 1.7 |
| `sequence_block_repeat_medium` | 171.7 | 50.9 | 33.1 | -35% | **5.18x** | 25.8 / 13.5 | 71.7 / 6.7 | 61.1 / 11.5 |
| `sequence_block_repeat_high` | 832.0 | 362.1 | 233.0 | -36% | **3.57x** | 181.5 / 98.1 | 391.3 / 50.4 | 230.3 / 83.0 |
| `sequence_block_unique_high` | 808.7 | 355.2 | 234.6 | -34% | **3.45x** | 178.0 / 98.0 | 398.6 / 51.1 | 242.9 / 83.5 |
| `er_medium` | 269.8 | 22.1 | 16.9 | -24% | **15.96x** | 12.9 / 5.2 | 99.1 / 6.1 | 122.0 / 4.6 |
| `er_large` | 2244.4 | 232.8 | 162.3 | -30% | **13.83x** | 98.3 / 44.5 | 1234.8 / 73.2 | 903.0 / 35.4 |
| `pie_medium` | 22.8 | 19.2 | 11.2 | -42% | **2.03x** | 3.1 / 2.3 | 6.3 / 3.6 | 12.2 / 4.6 |
| `mindmap_medium` | 173.0 | 26.5 | 15.4 | -42% | **11.22x** | 12.9 / 2.2 | 85.2 / 6.9 | 70.1 / 5.4 |
| `journey_medium` | 29.0 | 27.5 | 16.1 | -42% | **1.81x** | 3.3 / 2.7 | 10.5 / 5.3 | 13.8 / 7.1 |
| `timeline_medium` | 31.5 | 21.1 | 12.2 | -42% | **2.60x** | 3.2 / 1.8 | 12.4 / 4.4 | 14.6 / 5.1 |
| `gantt_medium` | 39.2 | 35.9 | 25.4 | -29% | **1.54x** | 8.3 / 8.4 | 11.8 / 10.7 | 14.6 / 5.0 |
| `gitgraph_medium` | 35.4 | 21.3 | 13.3 | -37% | **2.65x** | 6.4 / 4.0 | 10.6 / 4.5 | 16.5 / 4.3 |
| `sankey_medium` | 22.1 | 14.7 | 9.7 | -34% | **2.29x** | 4.1 / 1.9 | 7.5 / 4.9 | 10.0 / 2.2 |
| `quadrant_medium` | 21.0 | 20.4 | 13.8 | -32% | **1.52x** | 6.1 / 5.3 | 5.4 / 3.5 | 8.7 / 4.0 |
| `block_medium` | 44.4 | 7.7 | 6.1 | -21% | **7.24x** | 4.4 / 1.5 | 10.8 / 2.4 | 24.9 / 1.5 |
| `xychart_medium` | 80.0 | 52.4 | 30.9 | -41% | **2.59x** | 11.1 / 4.9 | 26.7 / 11.4 | 39.4 / 12.8 |
| `xychart_large` | 195.1 | 131.2 | 77.8 | -41% | **2.51x** | 31.0 / 17.8 | 51.0 / 24.2 | 111.0 / 32.8 |
| **sum of parse** | 2811.2 | 1535.5 | 1139.5 | -26% | **2.47x** | | | |
| **sum of layout** | 17642.6 | 1839.4 | 1342.1 | -27% | **13.15x** | | | |
| **sum of render** | 10729.1 | 1580.8 | 763.4 | -52% | **14.05x** | | | |
| **sum of e2e** | 33059.7 | 5122.7 | 3355.3 | -35% | **9.85x** | | | |

Reading the table:

- Every case is faster than merman end to end, before and after this pass. The closest are the small
  chart kinds, where a render takes 10–30 µs and fixed per-diagram costs dominate: `quadrant` 1.52x,
  `gantt` 1.54x, `journey` 1.81x, `pie` 2.03x, `sankey` 2.29x.
- The only stage at parity is `gantt_medium` parse (8.3 µs merman vs 8.4 µs Pion, 0.99x). It replays
  dayjs' strict date parsing (read, re-format, compare) for every date and resolves `after` references in
  up to 11 scheduling passes, as mermaid v12 does; the remaining cost is per-statement string and
  allocation work, not an algorithmic difference. Before this pass five stages were behind merman
  (`class_large` parse 0.72x, `gantt_medium` parse 0.85x and layout 0.86x, `journey_medium` render 0.86x,
  `quadrant_medium` layout 0.90x); all but the gantt parse are now ahead.
- No case got slower (smallest gain: `class_tiny` −16%).

### What changed (profile driven, output byte-identical)

`pionc run --profile=cpu,alloc` on the corpus showed allocation and reference counting (`pion_alloc_uninit`,
`pion_rc_dec`, `pion_destroy`) as the top self time, coming from short-lived strings: one `String` per SVG
number (`fmt_coord`) and per escaped attribute (`xml_escape`), `slice(i, i + k) == "tok"` token tests in the
parsers, six `replace` passes per label, per-call constant arrays (series palette, 30 class-relation
operators, 29 dayjs tokens, d3 tick tables), `"g:r"` string map keys and per-pair scratch arrays in the
Sugiyama crossing count. The pass writes numbers and escaped text straight into the pre-sized SVG
builder, compares tokens in place, makes the tables static, skips work that cannot match (no `<` in a
label, no `--`/`..` in a class line) and reuses scratch buffers.

| Stage (sum over 52 cases) | Before | After | Change |
| --- | ---: | ---: | ---: |
| parse | 1535.5 µs | 1139.5 µs | −25.8% |
| layout | 1839.4 µs | 1342.1 µs | −27.0% |
| render | 1580.8 µs | 763.4 µs | −51.7% |
| e2e | 5122.7 µs | 3355.3 µs | −34.5% |

Unchanged: 383/383 unit tests, 63/63 red-team tests and, byte for byte, 1,670 regression outputs: `render`,
`render_with_options` (light and dark themes), canonical JSON and layout metrics of 1,662 input files (the
audit corpora, the merman fixtures above, the `bench/gen_corpus.py` corpus and 1,600+ chart review and
mutation inputs) plus the stdout of `bench_parse`, `bench_layout` and the audit `probe`. Wasm32 output
equals Native output on the same inputs.
`wasm_smoke`: 504,642 B → 502,187 B (−2,455 B, −0.5%).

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
