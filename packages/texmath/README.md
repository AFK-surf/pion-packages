# `texmath`

Pure Pion TeX math parser, MathML serializer, and TeXbook Box Metrics Layout IR engine, ported from upstream [`KaTeX/KaTeX`](https://github.com/KaTeX/KaTeX) (MIT).

Zero JavaScript, zero C glue, zero `World` dependency, `Send`-safe value types, and dual-target verified on **Native (`arm64_apple`)** and **WebAssembly (`wasm32`)**.

## Architecture

1. **Lexer & MacroExpander (`src/lexer.pion`, `src/macros.pion`)**
   - Pure byte-scanning TeX tokenizer (no regex overhead) with UTF-8 support, `%` comment stripping, control words/symbols, and lexically scoped macro namespaces (`\def`, `\gdef`, `\edef`, `\xdef`, `\global`, `\let`, `\newcommand`, `\renewcommand`, `\providecommand`, `\begingroup...\endgroup`) guarded by `max_expand` and token-stack limits (`65,536` tokens) to prevent exponential memory-exhaustion bombs.
2. **Parser (`src/parser.pion`, `src/symbols.pion`)**
   - Recursive-descent parser with explicit nesting-depth guard (`max_depth = 128`) preventing stack-overflow crashes on deeply nested inputs (including Wasm32's 1 MiB shadow stack), backed by KaTeX's full symbol tables (1,488 math symbols + 750 text symbols, O(1) ASCII + first-character bucketed dispatch).
   - Supports groups, super/subscripts, primes, fractions (`\frac`, `\dfrac`, `\tfrac`, `\cfrac`, `\binom`, `\genfrac`, infix `\over`/`\choose`/`\atop`/`\brace`/`\brack`/`\above`), roots (`\sqrt[n]{x}`), large operators (`\sum`, `\int`, `\prod`, `\lim`, `\limsup`, `\injlim`, `\varliminf`, `\operatorname`, `\operatornamewithlimits`, `\argmax`, `\limits`/`\nolimits`), delimiters (`\left...\right`, `\middle`, `\big`..`\Bigg`), non-stretchy & stretchy over/under accents, `\overline`/`\underline`/`\underbar`/`\overbrace`/`\underbrace`/`\overset`/`\underset`/`\stackrel`, extensible arrows (`\xrightarrow`..`\xmapsto`..`\xlongequal`), matrices & alignment environments (`matrix`, `pmatrix`, `bmatrix`, `Bmatrix`, `vmatrix`, `Vmatrix`, `*`-variants with alignment, `smallmatrix`, `cases`, `rcases`, `dcases`, `aligned`, `align`, `alignat`, `alignedat`, `gathered`, `gather`, `split`, `equation`, `array`, `darray`, `subarray`, `\substack`, `CD`, `\tag`/`\notag`), boxes & annotations (`\colorbox`, `\fcolorbox`, `\boxed`, `\cancel`/`\bcancel`/`\xcancel`/`\sout`, `\phase`, `\angl`, `\smash`, `\rlap`/`\llap`/`\clap`/`\mathrlap`, `\raisebox`, `\pmb`), bra-ket (`\bra`, `\ket`, `\braket`, `\set`, `\Set`, `\Braket`), `\mathchoice`, `\verb`, `\char`, fonts, sizing switches (`\tiny`..`\Huge`), text mode (with accents, combining marks, nested braces, and `$...$`), colors, spacing, phantoms, rules, and `ParseOptions.throw_on_error`.
3. **TeX Box Metrics Layout IR (`src/layout.pion`, `src/metrics_data.pion`)**
   - Real CM/KaTeX font metrics across 13 font tables (`Main-Regular`, `Math-Italic`, `Math-BoldItalic`, `Main-Bold`, `Size1..4-Regular`, `AMS-Regular`, `Caligraphic-Regular`, `Fraktur-Regular`, `SansSerif-Regular`, `Typewriter-Regular`) plus TeXbook `sigmasAndXis`.
   - Implements TeXbook Rules 11 (roots with Size1–Size4 surd depths), 12 (accents), 13 (large operators & display limits), 15 (fractions), 18 (scripts with character-box & script-style drop rules), 19 (axis-centered delimiters), and p. 170 inter-atom spacing with binary-operator cancellation. Verified against KaTeX `__renderToHTMLTree` across 60 formulas (0 / 60 mismatches within 0.005em).
   - Emits positioned `LayoutBox` trees (`Glyph`, `HBox`, `VBox`, `Rule`, `Kern`, `Delim`, `Radical`, `ColorBox`, `ShiftBox`) with `(x, y, width, height, depth, font_style, scale)` ready for native GPU UI rendering.
   - Since 0.3.5, stretchy accents never fall back to their command text: `\widehat` / `\widetilde` / `\utilde` pick the widest `Main`/`Size1..4-Regular` variant that fits the base (TeX Rule 12 successor chain), arrow and harpoon accents stack a 0.522em arrow box and extend wide shafts with an axis rule, `\overgroup` / `\undergroup` / `\overlinesegment` / `\underlinesegment` draw rules, and the `\under*` / `\utilde` family hangs below the base. An accent over a single character keeps that character's script anchors (KaTeX `supsub` delegation) and its `shifty` skew. Text-mode accents (including `\c` and `\textcircled`, now text accents as in KaTeX), text symbols such as `\textemdash`, KaTeX's next-token `\dots` rule (`\dotsb` / `\dotsi` / `\dotso` plus the thin space before closing tokens, shared by MathML and layout) and the zero-width KaTeX `\not` slash (U+E020) also resolve to real glyphs.
4. **KaTeX-Compatible MathML Serializer (`src/mathml.pion`, `src/stream_mathml.pion`)**
   - Since 0.3.4, `to_mathml` can emit short formulas directly from byte ranges. It looks ahead over arguments and scripts to choose the opening tag, then writes children in MathML order. This path is bounded to 512 input bytes and 12 recursive levels. Unsupported constructs, ambiguous grouping and incomplete input discard the tentative output and use the full parser, preserving its expansion limits and diagnostics. Parsing and layout APIs are unchanged.
   - Byte-for-byte compatible with `katex.renderToString(tex, { output: "mathml", displayMode })` across 55 unit vectors, 100/100 red-team differential cases, 500 benchmark formulas (SHA-256 verified), and all 126 valid cases in the KaTeX v0.19.1 screenshotter corpus. Both parsers reject the intentional error case and return their own diagnostic text.

## Public API

```pion
pub val struct ParseOptions { pub display_mode : Bool, pub throw_on_error : Bool, pub max_expand : Int }
pub val struct TexError { pub message : String, pub position : Int }
pub val struct Metrics { pub width : Double, pub height : Double, pub depth : Double, pub italic : Double }
pub val struct BoxGeom { pub x : Double, pub y : Double, pub width : Double, pub height : Double, pub depth : Double, pub font_style : String, pub scale : Double }

pub fn parse(tex : String, opts : ParseOptions) -> Result[Array[MathNode], TexError]
pub fn layout(nodes : Array[MathNode], display_mode : Bool) -> LayoutBox
pub fn to_mathml(tex : String, display_mode : Bool) -> Result[String, TexError]
pub fn render_layout(tex : String, display_mode : Bool) -> Result[LayoutBox, TexError]
pub fn box_geom(b : LayoutBox) -> BoxGeom
pub fn box_metrics(b : LayoutBox) -> Metrics
```

## Verification & Benchmark

> **Independent re-measure (2026-12-10)**: against KaTeX on Node.js, which is JavaScript and not a native implementation, **5.44×** (583.33 ms vs 3,173.15 ms for 50,000 formulas, byte-identical MathML); against native Rust `math-core =0.9.0` on the 61 common formulas **0.56×** (545.50 ms vs 303.46 ms). Method: the packages' own `bench/` programs run from `AFK-surf/pion` `scripts/bench-packages.sh` on an idle Linux x86_64 host, 9 interleaved rounds, runs scaled to at least 100 ms; see the root [`BENCHMARKS.md`](../../BENCHMARKS.md), 「独立复测」.

- **Tests**: 258 tests including two release-active checks against the AST writer for direct rendering and fallback.
- **Red-Team Audit (`packages/texmath/audit`)**. All 168 audit tests pass, including all 60 reference layouts within 0.005 em. The screenshotter MathML differential has 126/127 byte-identical cases (99.2%). Reproduce with `KATEX_VERSION=0.19.1 sh packages/texmath/audit/run_audit.sh`.
- **Wasm32**: `pionc build --target wasm32 packages/texmath/wasm_smoke -o /tmp/texmath_smoke.wasm`

### Rust MathML comparison

`bench/run_rust_bench.py` compares Pion and [math-core 0.9.0](https://docs.rs/math-core/0.9.0/math_core/) on Native and Wasm32. The Rust Native and `wasm32-wasip1` builds use the same source and `cargo build --release --locked`. Both Wasm32 binaries run under Node.js, using the host interface provided by each toolchain. Each run renders 61 shared formulas from the original corpus 1,000 times. The subset contains 52 distinct formulas, and 54 of the 61 rows use variants of the same fraction-and-square-root template. Both libraries render all 500 original rows, but other rows can differ in operator spacing, accents, matrix attributes or how function application is represented.

The timed commands emit each first-pass MathML document and the total number of renders and bytes. The runner validates each implementation's raw SHA-256 across all rounds. Outside the timing window, a shared XML normalizer checks the output counts and canonicalizes the documents, removing the KaTeX outer HTML span and a redundant single-child root `mrow`. It preserves the presentation tree's remaining structure and attributes, display mode and LaTeX annotation. The resulting stdout must pass the same SHA-256 comparison across all implementations. The 500-formula KaTeX benchmark in `bench/run_bench.sh` compares original stdout byte for byte.

The Wasm32 comparison requires the Rust `wasm32-wasip1` target. For the Node reference, set `KATEX_PATH` to the installed KaTeX 0.19.1 package directory.

```sh
rustup target add wasm32-wasip1
python3 packages/texmath/bench/run_rust_bench.py \
  --wasm-runtime /path/to/pion/runtime/pion_wasm_rt.mjs \
  --base /path/to/baseline/pion-packages --rounds 7
```

The `--full-corpus` option measures Native throughput on all 500 rows. Add `--wasm-runtime` for both targets and `--katex` for the Node reference. This mode interleaves the implementations using the repository timing helper, verifying raw bytes separately for Rust and for the KaTeX-compatible renderers. Each renderer must reproduce its own raw SHA-256 across all rounds, since the renderers produce different MathML bytes for some inputs. The [benchmark results](../../BENCHMARKS.md#texmath) include both the matching-target comparison and the full-corpus throughput reference.

```sh
python3 packages/texmath/bench/run_rust_bench.py \
  --full-corpus --base /path/to/baseline/pion-packages \
  --wasm-runtime /path/to/pion/runtime/pion_wasm_rt.mjs \
  --katex --rounds 25 --json-out /tmp/texmath-full.json
```

### v0.2.1 Head-to-Head (after Wasm32 + Native performance & size optimization)

Measured on Linux x86_64 (`Node.js v24.22.1`, `KaTeX v0.19.1`) with `bench/corpus.txt` × 20 = 10,000 ops, `scripts/bench_compare.py` (`--warmup 1 --rounds 5`, strictly interleaved), stdout SHA-256 identical across all implementations:

| Implementation | Median (ms) | Min (ms) | Peak RSS | `.wasm` Size (`--release`) | Speedup (vs `node-katex`) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `node-katex` (v0.19.1) | 872.20 | 739.42 | 76.91 MiB | — | 1.00x (baseline) |
| `pion-texmath` Native (baseline) | 422.86 | 312.97 | 11.25 MiB | — | 2.06x |
| `pion-texmath` Native (optimized) | **182.05** | **153.59** | **11.25 MiB** | — | **4.79x** |
| `pion-texmath` Wasm32 (baseline) | 929.22 | 870.79 | 298.05 MiB | 650.7 KB (`wasm_smoke`: 850.8 KB) | 0.94x |
| `pion-texmath` Wasm32 (optimized) | **521.01** | **436.24** | **88.84 MiB** | **411.1 KB** (`wasm_smoke`: **455.7 KB**) | **1.67x** |

Key optimizations: compact packed byte-table symbol lookup & O(1) U+1D400–U+1D7FF decoder (`symbols.pion`), compact base-85 sorted binary-search font metrics (`metrics_data.pion`), zero-intermediate-DOM direct `StringBuilder` MathML serializer (`mathml.pion`), zero-allocation static ASCII tokens (`lexer.pion`), lazy macro scopes (`macros.pion`), and hot/cold parser dispatch (`parser.pion`) — cutting `.wasm` full-library size by **46.4%**, Wasm32 peak RSS by **70.2%**, and lifting Wasm32 to **1.67x** and Native to **4.79x** of Node.js KaTeX.

### v0.2.0 Head-to-Head (historical, after red-team remediation)

Measured on Apple M5 Max (Darwin arm64) with `bench/corpus.txt` × 20, `scripts/bench_compare.py` strictly interleaved, stdout SHA-256 identical across implementations:

| Target | `pion-texmath` Median | `pion-texmath` Peak RSS | `node-katex` Median | `node-katex` Peak RSS | Speedup (vs `node-katex`) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native (`--release`) | 122.69 ms | 3.44 MiB | 282.46 ms | 68.86 MiB | **2.30x** |
| Wasm32 (`AFK-surf/pion@69a0189d`) | 343.3 ms | 274.8 MiB | — | — | 0.78x |

Lagging item: Wasm32 is still 0.78x of Node.js KaTeX. Re-measured on `AFK-surf/pion@69a0189d`: median 343.3 ms and 274.8 MiB peak RSS, down from 654.94 ms / 837.92 MiB / 0.43x on the earlier `pionc 0.1.0` Wasm runtime (−67% peak RSS). Piped stdout is the full 314,336 B with no truncation and its SHA-256 matches Native and Node.js KaTeX.

### v0.1.0 Head-to-Head (historical, before red-team remediation)

Apple M5 Max (`Darwin arm64`), 500 diverse formulas × 20 = 10,000 ops, `--warmup 1 --rounds 5`:

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `node-katex`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `node-katex` (v0.19.1, Node v24.22.2) | 227.652 | 209.684 | 385.077 | 22765.18 | 68.84 MiB | 1.00x (baseline) |
| `pion-texmath` (Native `--release`) | 101.844 | 87.906 | 103.650 | 10184.45 | 3.27 MiB | **2.24x** |

_SHA-256 verified identical across all implementations and rounds: `7c3c83901ff427fecac643e702c47cb71e546e8ef1641c429a7b11a57db2e9fa` (314,336 B)._
