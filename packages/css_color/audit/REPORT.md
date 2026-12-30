# Red-team audit: `packages/css_color` v0.1.0

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/css_color/audit/REPORT.md) · Audited revision: `7e78a4b8ba71cb7c2170877559dbc59daa5d5e01`

- Findings by severity: p1: 2, p2: 14. Recorded status: fixed: 16.
- Open: 0
- Recorded review rounds: 1 (verified at `576f406`)
<!-- docs:end:audit_reports -->

- **Target**: `origin/feat/pkg-css-color` @ `7e78a4b8ba71cb7c2170877559dbc59daa5d5e01`. Read in full: `src/{types,named,math,space,parser,mix,format,css_color_test}.pion`, `bench/`, `wasm_smoke/`, `README.md`, `pion.toml`.
- **Deliverable**: `packages/css_color/audit/` only (branch `audit/pkg-css-color`). No file outside `audit/` was changed.
- **Reproduce**: `sh packages/css_color/audit/run_audit.sh` (about 25 s warm, offline once the cargo registry holds `color 0.3.3`). Sections: `build cases unit determinism oracles gamut dos api portability smoke bench harness docs`.
- **Exit status**: `1` while any P0 condition reproduces, `0` otherwise. Open P1/P2 findings are printed as `OPEN` and fail the run only with `STRICT=1`.
  - P0 conditions: a crash, trap or timeout on any input; a native-vs-wasm32 or debug-vs-release byte difference; a divergence from WPT, Chrome, `color 0.3.3` or `spec_ref.py` that no open finding explains; software math error > 1e-9 of the range; a failing `control_*` case; a DoS budget breach; a gamut-mapping invariant violation; a `wasm_smoke` output or SHA-256 that differs from `README.md`; bench output that is not byte-identical; a gate that misses an injected bug.
  - `README.md` numbers (smoke SHA-256 and output line, wasm sizes, differential case counts, bench medians and speed-ups) are parsed from `README.md` at run time by `diff/readme.py`; `run_audit.sh` contains none of them. A fix branch can therefore make `STRICT=1` pass **without editing `audit/`**.

## Verdict

| Severity | # | Summary |
|---|---|---|
| **P0** | **0** | No crash, trap, hang or nondeterminism. **33 151 corpus inputs** (named, hex, syntax matrix, `none`/powerless, `color-mix()`, relative/`calc()`, 6 000 numeric, **10 000 fuzz**, **11 654 WPT vectors**) + 1 424 gamut mappings + 228 DoS bombs + a 32 368-call API sweep with NaN/±Inf/subnormals give **byte-identical results in native debug/release and wasm32 debug/release**. Parsing is linear: a 16 KiB full binary `color-mix()` tree (depth 9, 512 leaves) takes 0.27 ms; 32/33-level guards hold for `color-mix`, `from` and `calc()`. Software `pow/cbrt/sin/cos/atan2/exp/ln/sqrt` match libm float64 to **≤ 1e-12** of the range on every conversion path. Every remaining divergence from WPT is reproduced and removed by a working candidate fix (fix model, below): **0 unexplained**. |
| **P1** | 2 | **P1-1**: HSL/HWB of near-white / near-black colors lacks the ED epsilon guard. `lab(100 0 0)` converts to `hsl(91.76 848.95% 100%)`, and `color-mix(in hsl, lab(100 0 0), blue)` gives `hsl(165.9 474.5% 75%)`, a saturated cyan far outside sRGB. The WPT answer is `hsl(240 50% 75%)`. **P1-2**: relative-color channel keywords turn `none` and powerless hues into `0`. `oklch(from #808080 l c h)` gets hue 0° instead of `none`, so `color-mix(in oklch, oklch(from #808080 l c h), oklch(0.7 0.2 140))` gives hue **70°** (orange) instead of 140° (Chrome and WPT). This accounts for 335 WPT vectors. |
| P2 | 14 | P2-1 `to_css()` corrupts \|v\| ≥ 9.2e12 and writes NaN/Inf as `0`. P2-2 Bradford/ProPhoto constants are pre-2023 values. P2-3 hash/`from` token boundaries. P2-4 `calc()` is too lax. P2-5 `calc()`/literals are too strict. P2-6 CSS Color 5 ED `color-mix()` forms and `display-p3-linear` are rejected. P2-7 x/y/z analogs and analogous sets are not carried. P2-8 powerless epsilons. P2-9 `hsl()` clamps S > 100% and L. P2-10 `to_gamut` early exit. P2-11 `color-mix()` missing hue and zero-alpha rules. P2-12 hues ≥ 2^52·360 normalise to 0. P2-13 README/process claims. P2-14 WCAG helpers ignore alpha. |

`run_audit.sh` exits **0** on the baseline (`AUDIT PASS (0 P0)`, with OPEN lines for P1-1, P1-2 and P2-1…P2-14). `STRICT=1 sh packages/css_color/audit/run_audit.sh` exits **1**.

**Contradiction with the brief.** The brief says `0% + 0%` "必须报错". The CSS Color 5 ED changes list says *"Remove the 'invalid if sum to zero' wording for color-mix(), per WG resolution"* and *"if the percentages sum to zero, return transparent"*. The pinned WPT vectors expect, for example, `color-mix(in srgb, color(srgb .1 .2 .3) 0%, color(srgb .5 .6 .7) 0%)` → `color(srgb 0.3 0.4 0.5 / 0)`, and Chrome 159 accepts it. css_color still rejects it, as its own test `src/css_color_test.pion:473` requires. The audit therefore reports the rejection as non-conformant (P2-6) rather than as a control. The brief's other syntax expectations all match the package and WPT: comma/space mixing, `rgb(255, 50%, 0)` rejected, `rgb(255 50% 0)` accepted, non-ASCII whitespace, `>100%` / negative mix percentages, and invalid channel names.

## Findings

Severity follows the trigger: P1 = wrong visible output for ordinary, valid input; P2 = spec edge cases, newer-ED features, doc claims. Each has a `redteam_*` case that fails while it is open (`src/cases.pion`, also run by `pionc test` through `redteam_test.pion`).

### P1-1 — HSL/HWB conversion of near-white / near-black colors explodes (`space.pion:428-463`, `:497`)

- **Cause**: `srgb_to_hsl` computes `s = d / (1 - |2l - 1|)` and treats only `denom == 0.0` as achromatic. The hue is powerless only when `|s| < 1e-7`.
  - White or black reached through a conversion (`lab(100 0 0)`, `lch(100% 0 0)`, `oklab(1 0 0)`, `color(display-p3 1 1 1)` → sRGB ≈ 0.99999999…) gives `denom ≈ 1e-9`, so the saturation is in the hundreds of percent and the hue is noise.
  - The ED `rgbToHsl` sets `sat = 0` when `|L| ≤ 1e-5` or `|1 − L| < 1e-5`, and makes the hue powerless when `sat ≤ 1e-5`.
  - `srgb_to_hwb` likewise needs `W + B ≥ 99.999`; css_color uses `100 − 1e-7`.
- **Impact** (default configuration, any caller):
  - `lab(100 0 0).convert(Hsl)` = `hsl(91.76 848.95% 100%)`, and `to_css()` writes that string.
  - `color-mix(in hsl, lab(100 0 0), blue)` = `hsl(165.9 474.5% 75%)` (sRGB `0.296 0.887 1.204`). WPT expects `color(srgb 0.625 0.625 0.875)`. `color-mix(in hwb, lch(100% 0 0), blue)` fails the same way.
  - `hsl(from lab(…) h s l)` and relative HWB inherit the problem.
  - 9 WPT vectors fail; Chrome 159 has the same bug and also fails them.
- **Fix** (fix-model stage 1): add the ED guard to `srgb_to_hsl`, and use `white + black >= 100 - 0.001` in `srgb_to_hwb`.
  - Side effect: none on in-gamut colors with real saturation. All 32 own tests still pass.
- **Case**: `redteam_p1_1_hsl_near_white_black`.

### P1-2 — relative-color channel keywords drop `none` and powerless hues (`parser.pion:272-287`, `:479-489`)

- **Cause**: `CalcEnv` stores only values. `parse_component` returns `(v, false, false)` for a keyword, so a component that is missing in the origin, or made powerless by the conversion into the relative space (`rect_to_polar` returns `hm`), becomes `0`.
  - The CSS Color 5 ED changes list says *"Clarified that component keywords can return none as well as a number"*.
  - WPT `color-computed-none.html` and `-powerless.html` expect `none` (e.g. `hsl(from hsl(none 50% 50%) h s l)` → `hsl(none 50% 50%)`; `lch(from hwb(180 100% 25%) l c h)` → `lch(82.04 0 none)`).
  - Chrome agrees: `oklch(from white l c h)` → `oklch(0.999994 0.0000498 none)`.
- **Impact**: the derived color carries hue 0° (red) instead of a missing hue. Any later interpolation then swings through red. This is the design-token pattern `oklch(from <gray> l c h)`:
  - `color-mix(in oklch, oklch(from #808080 l c h), oklch(0.7 0.2 140))` → css_color hue **70°**; Chrome/WPT 140°.
  - `color-mix(in oklch, oklch(from white l c h), blue)` → 312° (purple) instead of 264.05°.
  - Alpha `none` is lost the same way.
  - 335 WPT vectors; 99 + 26 Chrome-corpus cases.
- **Fix** (stage 3, ~30 lines): carry `m0 m1 m2 ma` in `CalcEnv` (`with_missing`, `lookup_missing`) and return the missing flag when a component is exactly a channel keyword. Inside `calc()` a missing value stays 0, as the ED says.
- **Case**: `redteam_p1_2_relative_keywords_keep_none`.

### P2-1 — `to_css()` fidelity (`format.pion:78-116`)

- **Cause**: `format_num` computes `floor(|v| * 1e6 + 0.5).to_int64()`. That saturates for |v| ≥ 2^63/1e6 ≈ 9.22e12, so every such value is written as `9223372036854.775807`. NaN and ±Inf are written as `0` without notice. 22 syntax-corpus inputs are affected, e.g. `color(srgb 1e13 0 0)`; Chrome serializes `1.00000e+13`.
- **Also**: an out-of-range Lab/Oklab L (reachable through `convert`) is serialized as `lab()`/`oklab()`, and an HSL L outside 0..100 (relative colors such as `hsl(from color(display-p3 1 0 0) l h s)`) as `hsl()`. Both forms clamp L when re-parsed. A lossless form (e.g. `color(srgb …)`) is needed for such values.
- Everything else round-trips: 6 000/6 000 numeric colors, and every in-range WPT result.
- **Fix**: exponent notation for large magnitudes, and an explicit choice for non-finite values (`calc(infinity)` like Chrome, or an error).
- **Case**: `redteam_p2_1_to_css_fidelity`.

### P2-2 — constants and transfer functions vs the current ED (`space.pion:83-115`, `:221-253`, `:57-79`, `:742-745`)

- **Bradford D65↔D50** is the pre-2023 matrix (max difference 7.7e-8). The ED's values equal the first-principles derivation in `spec_ref.py`.
- **The ProPhoto RGB matrices** are the old ones (8e-6). With the ED's constants, conversions from ProPhoto move by up to 1.6e-4 of the range (sub-LSB in 8-bit).
- **D50↔D50 conversions** (Lab↔ProPhoto, LCh↔XYZ-D50) round-trip through D65 with two matrices that are not exact inverses, adding ~1e-6.
- 2 WPT vectors (`lch(from hwb(180 99.96% 0%) l calc(c * 1000) h)`, `color-mix(in oklch, lch(20 0.00151 180), …)`) are this drift amplified, and are attributed to the P2-2 stage.
- **rec2020** is not part of P2-2. The 2025 ED defines its transfer as BT.1886 gamma 2.4, but css_color correctly keeps the BT.2020 piecewise OETF, like Chrome 159 and `color 0.3.3`. The 2 WPT vectors that follow the new ED are classed `ORACLE-wpt-rec2020`.
- The README's "exact §18 matrices, exact Bradford" claim is not accurate.
- **Case**: `redteam_p2_2_ed_matrices`.

### P2-3 — token boundaries (`parser.pion:538-545`, `:577`)

- `#fffr` is one hash token, and an invalid color. css_color reads `#fff` and lets `r` become a channel keyword, so `rgb(from #fffr g b)` = white.
- `from#f00` is valid CSS (an ident followed by a hash), but css_color requires whitespace after `from`.
- **Case**: `redteam_p2_3_token_boundaries`.

### P2-4 — `calc()` accepts invalid input (`parser.pion:291-439`)

Inputs that CSS Values 4 and Chrome reject:
- binary `+`/`-` without surrounding whitespace (`calc(1+2)`, `calc(r -10)`);
- unary minus on an identifier or parenthesis (`-r`, `-(r)`, `- r`; `-r` is an identifier in CSS);
- number⊕percentage and number⊕angle mixes in relative colors (`calc(r + 10%)`, `calc(h + 30deg)`, since channel keywords are numbers);
- `%` for a hue (`hsl(calc(50%) …)`);
- `calc(50%)` hiding legacy number/percentage mixing.

There are 56 such inputs in the Chrome corpus and 20 in WPT. **Case**: `redteam_p2_4_calc_too_lax`.

### P2-5 — valid `calc()` and number edge cases rejected (`parser.pion:228-239`, `:348-350`, `:475`, `:1122-1133`)

Inputs that are valid CSS but rejected (170 WPT vectors, 30 corpus inputs):
- division by zero, `NaN` and `infinity` (CSS Values 4 §10.9: NaN → 0, infinities clamp; WPT `color(srgb calc(0 / 0) 0 0)` → `color(srgb 0 0 0)`);
- out-of-range literals (`rgb(1e309 0 0)`, 10 000 × `9`), which CSS clamps;
- `calc()` percentages in legacy `hsl(120, calc(50%), 50%)` (the result is not flagged as a percentage);
- `calc()` in `color-mix()` percentages.

The rejection is safe, since nothing non-finite ever reaches a `Color`. **Case**: `redteam_p2_5_calc_and_numbers_too_strict`.

### P2-6 — CSS Color 5 ED `color-mix()` and CSS Color 4 ED spaces (`mix.pion:107-110`, `parser.pion:1171-1224`, `:1041-1053`)

Valid per WPT and Chrome 159, rejected by css_color:
- percentages summing to `0%` (transparent result; the brief's "must error" predates the WG resolution, see above);
- a missing interpolation method (Oklab by default);
- a single color or N > 2 colors;
- `display-p3-linear`.

This is 868 WPT vectors. **Case**: `redteam_p2_6_css_color_5_ed_syntax`.

### P2-7 — analogous components and analogous sets (`space.pion:629-687`)

- The ED table lists *Reds r,x / Greens g,y / Blues b,z*; `channel_category` gives XYZ no analogs. As a result, `color-mix(in xyz, color(srgb none 0 0), blue)` interpolates x from 0: css_color gives x = 0.090, Chrome 0.1805.
- Analogous sets ("the components that remain after removing all analogous components") are not implemented. For example `oklab(0.1 none none)` mixed in Oklch should carry `c` and `h` as missing.
- 116 WPT + 64 Chrome-corpus divergences. **Fix**: stage 4. **Case**: `redteam_p2_7_analogous_components_and_sets`.

### P2-8 — powerless-hue thresholds (`space.pion:401`, `:459`, `:497`, `:612/621/719/727`, `:690`)

- The ED tables give: hsl S ≤ 0.001 (percent), hwb W + B ≥ 99.999, lch C ≤ 0.0015, oklch C ≤ 4e-6.
- css_color uses S < 1e-7 (fraction), W + B ≥ 100 − 1e-7, C < 1e-4, C < 1e-6, and applies them only after a conversion, never to the origin.
- Example: `color-mix(in lch, hsl(180 0.001% 50%), lch(11 33 44))` → hue 121.7°; WPT 44°.
- 15 WPT + 9 Chrome-corpus divergences. **Fix**: stage 2 (thresholds plus `powerless_normalize` before `convert`). **Case**: `redteam_p2_8_powerless_epsilons`.

### P2-9 — `hsl()` parse-time clamping (`parser.pion:790-832`)

The ED clamps only a negative saturation. css_color also clamps S to ≤ 100%. For example, `hsl(120 550% none)` gives S = 100; Chrome gives `hsl(120 550% none)`. Relative HSL results with S > 100% therefore do not round-trip through `to_css()` (103 round-trip failures). Chrome 159 does clamp L to [0, 100], and no WPT vector disagrees, so the fix model keeps that clamp. Chrome is not consistent here: it keeps S > 100% in `hsl()` serializations, but clamps S when resolving to sRGB (`hsla(1209 110% 20%)` → `rgb(0, 102, 15)`). The Chrome comparison therefore treats S > 100% as `ORACLE-chrome-hsl-s-over-100`, while the ED text, which the red-team case follows, clamps only negative S. **Case**: `redteam_p2_9_hsl_parse_clamping`.

### P2-10 — `to_gamut` deviations from ED §13.2 (`space.pion:803-869`)

- When the first out-of-gamut candidate is already within `eps` of the JND, the `break` at `:844-846` leaves `min_in_gamut = true`. Lines `:855-860` then return the last in-gamut chroma instead of `clipped`. Example: `oklch(0.90244 0.39113 249.065)` → a98-rgb, ΔE_OK 0.015 from the ED result.
- The ED's step 11 shortcut (return `clip(origin)` when ΔE_OK < JND) is missing.
- `eps` is 1e-5 instead of 1e-4.
- The loop is capped at 64 iterations, so chroma ≥ ~1e14 never converges. This only shows on absurd inputs.
- `gamut.py` ports css_color's loop and the corrected loop and checks both reproduce their sides. **Case**: `redteam_p2_10_gamut_map_early_exit`.

### P2-11 — `color-mix()` missing-hue and zero-alpha rules (`mix.pion:60-76`)

- A missing hue returns the other hue directly, skipping the hue fix-up. The ED fills it in *before* the fix-up, so `longer` with an achromatic side must go the long way round. Example: `color-mix(in hsl longer hue, red, white)` → css_color `(0.875, 0.625, 0.625)`; WPT `(0.625, 0.875, 0.875)`.
- When the interpolated alpha is 0, css_color returns the unpremultiplied average; WPT expects 0 (e.g. `color-mix(in srgb, color(srgb -2 -3 -4 / -5), …)` → `color(srgb 0 0 0 / 0)`).
- 21 WPT + 51 Chrome-corpus divergences. **Case**: `redteam_p2_11_mix_missing_hue_and_zero_alpha`.

### P2-12 — huge hue normalisation (`math.pion:87-97`)

`f64_rem_euclid` relies on `f64_floor`, which returns its argument unchanged for |x| ≥ 2^52. The remainder `x − floor(x/m)·m` then degenerates and the guard returns 0. So `hsl(1e20deg 50% 50%)` gets hue 0; Chrome gives 280°. An exact binary fmod fixes it (stage 6). **Case**: `redteam_p2_12_huge_hue_normalisation`.

### P2-13 — README / process claims

- "Complete W3C CSS Color 4 & 5" is contradicted by P1-1, P1-2 and P2-3…P2-12, and by the out-of-scope list.
- "Exact … matrices, exact Bradford" is contradicted by P2-2.
- The differential table is honest about its numbers, but its corpus is curated. It contains only inputs that `color 0.3.3` accepts: no rejection tests, no `none`, no relative colors, no `calc()`, and the 7 `grey` aliases are removed. Its "160/160 gamut" check tests only the in-gamut property, not ΔE against the ED algorithm.
- AGENTS.md 1.1 asks for the upstream suite to be ported. The package has 32 hand-written tests, while the pinned WPT `css-color/parsing` suite has 11 654 vectors (now available as `audit/diff/wpt/vectors.tsv`).
- The README wasm sizes are off by 76 B, because binaries embed absolute source paths (T-2). The check therefore allows ±0.2%.

### P2-14 — WCAG helpers ignore alpha (`format.pion:241-256`)

`relative_luminance()` and `contrast_ratio()` drop alpha, so `rgb(0 0 0 / 0)` vs white reports 21:1. WCAG does not define contrast for translucent colors. Either composite over a caller-supplied backdrop or document it. **Case**: `redteam_p2_14_wcag_ignores_alpha`.

## Toolchain observations (not css_color defects; for the Pion owners)

- **T-1**: `Double::to_string()` differs between native and wasm32 on shortest-digit ties. `9290347888448.8125` prints `9290347888448.812` natively and `9290347888448.813` on wasm32. css_color is not affected, because its own `format_num` uses integers. Any package that prints doubles with `to_string` is not 4-mode deterministic. The audit prints doubles as IEEE bits (`dbits`) for this reason.
- **T-2**: wasm32 binaries embed absolute source paths (`/Users/…/packages/css_color/src/format.pion`). Sizes therefore depend on the checkout path, and build paths leak into artifacts.

## Layout

| Path | Purpose |
|---|---|
| `run_audit.sh` | all sections; `STRICT=1` fails on open findings; `REFRESH_CHROME=1` re-records the Chrome golden files |
| `src/main.pion`, `src/cases.pion` | audit CLI (`run`, `gamut`, `time`, `api [dump]`, `list`, `case`) and the 15 red-team + 10 control cases |
| `control_test.pion`, `redteam_test.pion` | the same cases under `pionc test` |
| `diff/gen.py` | deterministic corpus: named, hex, syntax, none, mix (+ `mix.rust`), relative, numeric, fuzz, gamut |
| `diff/wpt/` | `extract.mjs`, `vectors.tsv` (11 654 WPT vectors), `PINNED` |
| `diff/chrome/` | Chrome 159 golden results per group, corpus SHA-256, `VERSION`; `diff/chrome.py` records them |
| `diff/oracle/` | Rust `color =0.3.3` oracle (locked) |
| `diff/spec_ref.py` | float64 ED reference (conversions, gamut mapping, WCAG) |
| `diff/compare.py`, `diff/gamut.py`, `diff/dos.py`, `diff/readme.py` | comparators and budgets, README claim parser |
| `diff/fixmodel.py` | the 8 candidate fixes used for attribution; a starting point for the fix branch |
