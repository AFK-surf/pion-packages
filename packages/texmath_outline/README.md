# `texmath_outline`

Pure-Pion thin glue package that lowers `texmath::LayoutBox` trees into caller-supplied TrueType/OpenType glyph vector outlines (`DisplayList`) and standalone pure-outline SVGs (`<path>` + `<rect>` only — zero `<text>`, zero MathML, zero system-font dependency).

- **Zero bundled fonts**: Callers bind their own TrueType (`glyf`/`loca`) `opentype::Face` instances or TTF `Bytes` to `texmath`'s 13 font families via `FontRegistry` with cross-font codepoint fallback (e.g. `Main-Regular` → `AMS-Regular` → remaining registered faces → fallback), keeping `texmath_outline` MIT-licensed and lightweight. OpenType CFF (`OTTO`) fonts lacking `glyf`/`loca` are explicitly rejected with `OutlineError::UnsupportedFont`.
- **Zero `World`, zero `@pion-mut-global`**: Pure functional lowering and serialization, Native + Wasm32 compatible, safe under concurrent multi-threaded execution.
- **Hardened against untrusted input**:
  - Iterative `LayoutBox` traversal (zero native recursion) with configurable `max_depth` (default `256`) and `max_paths` (default `65536`; bounds vector glyph/symbol outline path count in `DisplayList.paths`).
  - Strict CSS color allowlist (`#RGB`/`#RGBA`/`#RRGGBB`/`#RRGGBBAA`, ASCII named colors, numeric `rgb()`/`rgba()`) + XML attribute escaping to prevent SVG XSS injection.
  - Finite-coordinate validation (no `NaN` or `Inf` in `DisplayList`, `RuleRect`, radical geometry, or SVG output) and safe `Int64` range guards during SVG number formatting.

## Quick Start

```pion
import "texmath_outline"

let reg = texmath_outline::FontRegistry::new()
let _ = reg.set_fallback_bytes(ttf_bytes)
let svg = texmath_outline::tex_to_svg(
  "x = \\frac{-b + \\sqrt{b^2 - 4ac}}{2a}",
  true,
  reg,
)?
```

## Public API

- `FontRegistry`: `new`, `with_fallback`, `register`, `register_bytes`, `set_fallback`, `set_fallback_bytes`, `resolve`, `resolve_for_codepoint`, `has_family`, `len`, plus `font_family_names()` (the 13 `texmath` families).
- `DisplayList`, `OutlinePath`, `PathCmd` (`MoveTo`/`LineTo`/`QuadTo`/`CubicTo`/`Close`), `FillRule`, `RuleRect`, `MissingGlyph`, `BBox`, `DisplayList::bounding_box()` (exact extrema for TrueType `QuadTo`, conservative control-point hull for `CubicTo`).
- `OutlineOptions`, `SvgOptions`, `OutlineError` (with `#into pub fn OutlineError::to_string`).
- `layout_to_display_list(box, fonts, opts~)`
- `render_svg(dl, opts~)`
- `tex_to_display_list(tex, display, fonts, opts~)`
- `tex_to_svg(tex, display, fonts, opts~, svg_opts~)`

## Verification

- **Unit tests**: 18 / 18 pass on both Native and Wasm32 (`pionc test --json packages/texmath_outline`, `pionc test --target wasm32 --json packages/texmath_outline`), using an in-memory synthesized TrueType font (zero binary fixtures committed).
- **Wasm32 4-mode smoke**: `packages/texmath_outline/wasm_smoke` produces byte-identical stdout SHA-256 (`e345c0dd203d476cb1085677aebfc188a5dc701ee9e0eb549c31c233dc5b24b2`) across Native dev/release and Wasm32 dev/release (exits non-zero on any font/render error).
- **8-thread smoke**: `packages/texmath_outline/thread_smoke` (`threads=8 rounds=40 wrong=0`, exits non-zero on any error).
- **Globals**: `pionc emit-sig packages/texmath_outline` reports `0` `@pion-mut-global`.

## Benchmark (`scripts/bench_compare.py`, `--warmup 1 --rounds 5`, Linux x86_64)

### Head-to-Head: Pion `texmath_outline` vs Rust `ttf-parser 0.25.1` (`--release`, LTO)

Same synthesized TrueType font + same 10 positioned math layouts × 500 iterations (5,000 full outline + SVG renders); full canonical SVG stdout (`8,665 B`) verified byte-for-byte identical:

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs rust) | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Rust `ttf-parser 0.25.1` | 51.385 | 36.226 | 59.356 | 10,276.95 | 2.19 MiB | 1.00x (baseline) | `f962baa145ad3d55bda25d5e11e337a3ae8df9c13b3c07b47ad9c3dac84b2449` |
| Pion `texmath_outline` | 41.563 | 39.818 | 47.898 | 8,312.61 | 2.12 MiB | **1.24x** | `f962baa145ad3d55bda25d5e11e337a3ae8df9c13b3c07b47ad9c3dac84b2449` |

### End-to-End Pion `tex_to_svg` (parse + layout + outline + SVG, 10 formulas × 500)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Stdout SHA-256 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Pion `tex_to_svg` | 97.093 | 80.999 | 103.805 | 19,418.66 | 2.11 MiB | `f244d43f89822768658ce39cd176119f30601485799bb299e07dbde96dc68a24` |

## KaTeX Fonts (`katex_fonts`) SIL OFL-1.1 / RFN & Size Budget Audit

Upstream `KaTeX/katex-fonts` (`fonts/*.ttf`, 20 files) was audited against both SIL OFL-1.1 / Reserved Font Name (RFN) terms and this repository's size gates:

1. **License & RFN**:
   - Every `.ttf` file's `name` table (nameID 0 & 13) declares `Copyright (c) 2009-2010 Design Science, Inc.` and `Copyright (c) 2014-2018 Khan Academy`, licensed under **SIL Open Font License, Version 1.1 (OFL-1.1)** with **Reserved Font Name** `KaTeX_<Family>` (12 unique family RFNs across all 20 faces; 11 family RFNs across the 13 `texmath` faces). The upstream repository's top-level `LICENSE` is MIT for build scripts only.
   - Under SIL OFL-1.1 Conditions 2, 3, and 5, **unmodified** redistribution (including bundling with software) is permitted as long as the font binaries are **not modified** (no subsetting or destructive format conversion without renaming), the full copyright notice + RFN list + full SIL OFL-1.1 license text are distributed alongside, and the font software remains licensed under SIL OFL-1.1 (not relicensed to MIT).
   - Per **SIL OFL FAQ §2.2**, lossless web-font container wrapping (WOFF / WOFF2) of an unmodified TTF/OTF without altering font data is treated as an acceptable transmission wrapper and does not trigger RFN renaming, whereas subsetting or modifying glyph/table data does require renaming. Per **SIL OFL FAQ §2.2.1**, WOFF-specific metadata may be omitted, but if provided it must preserve the corresponding metadata from the original font verbatim.
2. **Size & Gate Budget**:
   - All 20 `.ttf` files total **643,384 bytes (628.3 KiB)**; the 13 core faces matching `texmath`'s 13 metric tables total **428,700 bytes (418.7 KiB)**.
   - Largest single file: `KaTeX_AMS-Regular.ttf` = **70,936 bytes (69.3 KiB)** (`< 256 KiB` per-file cap in `scripts/check_fixture_budget.py`).
   - Total package size: **628.3 KiB** for all 20 faces / **418.7 KiB** for the 13 core faces (`< 1,024 KiB` per-package cap in `scripts/check_fixture_budget.py`).
   - If packaged separately as an optional `katex_fonts` pure data package (`license = "OFL-1.1"`, kept separate from MIT `texmath_outline`), it must meet the repo's pure-data-package gates (`AGENTS.md` §1.3): per-file `.pion` tables `<= 256 KiB` or registered in `scripts/check_data_packages.py`, reproducible generator `--check` in CI, `.rodata`/Wasm32 size probe, lookup microbenchmark, and full SIL OFL-1.1 + RFN notices in `THIRD_PARTY_NOTICES.md`.
