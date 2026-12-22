# Red-team audit (RT-xpath): `packages/xpath` v0.1.0 (Pion W3C XPath 1.0)

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/xpath/audit/REPORT.md) · Audited revision: `d017c40`

- Findings by severity: p1: 8, p2: 4. Recorded status: unspecified: 12.
- Disposition: no later disposition recorded for 12 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

Target: `AFK-surf/pion-packages` `origin/feat/pkg-xpath` @ `d017c40`, branch `audit/redteam-xpath`.
Nothing outside `packages/xpath/audit/` was changed (`src/`, `*_test.pion`, `bench/`, `pion.toml`,
`README.md`: 0 bytes).

| reference | version | used for |
| --- | --- | --- |
| W3C XPath 1.0 (REC-xpath-19991116) | — | normative expectations in every `p*_`/`control_` test |
| Rust `sxd-xpath` + `sxd-document` | **=0.4.2 / =0.3.2** (`tools/rust_oracle/Cargo.lock`, `--locked`) | differential oracle, DoS baseline, the shipped bench's baseline |
| libxml2 (system, `XML_PARSE_NOCDATA`) | 2.9.13 | second differential oracle, extra bench baseline |
| Python model of XPath §3.5/§4.2/§4.4 | `diff/gen_corpus.py` (`xp_number`, `xp_string`, `xp_round`, `math.fmod`) | ground truth for 2,700 number-fuzz queries |

node 24.22 (wasm32 runtime), shared machine. Benchmarks are interleaved `scripts/bench_compare.py`
runs (warmup 1, 5 rounds, stdout SHA-256 identical across implementations).

## Result summary

No P0 (no crash, no memory-safety issue, no wrong node-set from any of the 13 axes). The axis /
predicate / document-order core is solid: in the 9,000-query axis x node-test x predicate cross
product pion never disagreed with *both* oracles except where the oracles are themselves wrong
(see "Oracle disagreements"). The defects are in number semantics, in the resource-limit design,
and in the node-set comparison algorithm.

| id | sev | area | one-line |
| --- | --- | --- | --- |
| P1-1 | P1 | §4.2 number→string | exponent notation: `string(1e21)` = `1e+21`, `string(2^60)` = `1.1529215046068467e+18`, `string(0.0000001)` = `1e-07` |
| P1-2 | P1 | §4.4 string→number | not correctly rounded (`0.49999999999999994` → `0.5`, so `round()` → 1); a 310+ digit fraction → `NaN` |
| P1-3 | P1 | §3.5 `mod` | not IEEE remainder: `5.5 mod 1.1` = 0, `9031316886084362240 mod 7.5` = **-1024**, `-0 mod 5` = +0 |
| P1-4 | P1 | limits | `max_depth` hard-clamped to 128 and charged per left-nested operator: a 129+ term `or`/`+`/`\|` chain is rejected |
| P1-5 | P1 | limits | default `max_nodes` = 200,000 counts intermediate sets: `count(/r/e)` on a 1.2 MB doc and `count(//@k)` on a 2.1 MB doc fail; `xpath::eval*` cannot raise it |
| P1-6 | P1 | perf / DoS | node-set `=` node-set is O(n·m) with per-pair string-value rebuilds: 30k x 30k = 16–19 s (sxd ≈0.1 s, libxml2 ≈0.7 s) |
| P1-7 | P1 | limits / DoS | `XPathLimits` does not meter string-value work: `count(//e[string(/)="x"])` on 750 KB runs 23–36 s under the *default* limits |
| P1-8 | P1 | 4-mode | "4-mode byte-identical" is false: 3 / 11,705 corpus queries format differently on wasm32 (`…129.12` vs `…129.13`) |
| P2-1 | P2 | namespace axis | explicit `xmlns:xml="http://www.w3.org/XML/1998/namespace"` deletes the `xml` namespace node |
| P2-2 | P2 | API | `XPathContext::with_namespace` / `with_variable` mutate the receiver's maps (aliasing) |
| P2-3 | P2 | API | node-set variables are not normalized: `count($v \| /r/a)` = 3 for a reversed 2-node `$v`; `$v[1]` not in document order |
| P2-4 | P2 | input | `XPathDoc::parse` rejects any `<!DOCTYPE …>` document (even `<!DOCTYPE r>`) |

Measured (all reproduced by `run_audit.sh`):

| check | result |
| --- | --- |
| audit tests (`audit/*_test.pion`) | 38 tests: 20 `p1_`/`p2_` FAIL (evidence), 18 `control_` PASS; upstream `packages/xpath` 23/23 pass |
| differential corpus | 11,705 queries: pion = libxml2 on 10,932, pion = sxd on ~10,785 (sxd's namespace-node output is not deterministic run to run); pion is the lone dissenter on ~215 (all explained below) |
| Python spec model (number fuzz) | pion agrees on 2,321 / 2,700 (379 misses = P1-1/P1-2/P1-3) |
| 4-mode (native_dbg / native_rel / wasm_dbg / wasm_rel) | native pair identical, wasm pair identical, native vs wasm differ on 3 queries (P1-8) |
| DoS battery (`dos/run_dos.py`) | 9 pion verdicts fail (3 budget, 6 false rejections); 6 stack cases pass in all 4 modes |

## Findings

### P1-1 — number→string uses exponent notation (§4.2)

`src/num.pion:160-189` `xp_number_to_string` formats integers with `|x| < 2^53` exactly and hands
everything else to the runtime's `Double::to_string`, which switches to scientific notation.
§4.2 forbids exponents: "the number is represented in decimal form … with no leading zeros …"
(sxd-xpath prints all of these correctly).

```
string(1000000000000000000000)  -> "1e+21"                  (want "1000000000000000000000")
string(1152921504606846976)     -> "1.1529215046068467e+18" (want "1152921504606846976")
string(-347895384104287104)     -> "-3.478953841042871e+17"
string(0.0000001)               -> "1e-07"                  (want "0.0000001")
concat(1 div 10000000, '|', 100000000000000000000) -> "1e-07|1e+20"
```

Affects `string()`, `concat()`, string comparisons and every value a caller renders.
Tests: `p1_string_of_large_integer_has_no_exponent`, `p1_string_of_2_pow_60_is_plain_integer`,
`p1_string_of_small_fraction_has_no_exponent`, `p1_number_to_string_exponent_leaks_into_concat_and_equality`.
Fix: emit shortest round-trip digits (e.g. Ryu/Grisu digit generation) and lay them out without
exponent in pion itself — this also removes the wasm32 divergence (P1-8).

### P1-2 — string→number is not correctly rounded; long fractions become NaN

`src/num.pion:100-158` accumulates `int_val*10 + d` and `frac_val*10 + d` / `frac_scale*10` in
doubles and returns `int_val + frac_val / frac_scale`: three roundings, and both fraction
accumulators overflow to `+Inf` after 309 digits (`Inf / Inf = NaN`). The same routine parses
Number tokens in the lexer, so literals are affected too.

```
0.49999999999999994              -> 0.5        (nearest double is 0x3fdfffffffffffff); round() then gives 1
number('0.44170928548011157')    -> 0.4417092854801116    (1 ulp off)
number('2340032014150785536')    -> 2.340032014150785e18   (want 2.3400320141507855e18, 1 ulp)
number('0.111…' 330 digits)      -> NaN                    (want 0.1111111111111111)
```

Most of the 379 spec-model misses trace back to this parser (directly, or through `round`/`floor` of a mis-parsed literal).
Tests: `p1_number_literal_is_correctly_rounded`, `p1_round_just_below_half_is_zero`, `p1_long_fraction_is_not_nan`.
Fix: correctly rounded decimal→double (Eisel-Lemire fast path + big-decimal fallback), digits
beyond ~770 significant only need a sticky bit.

### P1-3 — `mod` is not the IEEE-754 remainder (§3.5)

`src/num.pion:83-92` computes `a - trunc(a / b) * b`. §3.5 defines `mod` as the truncating remainder
"same as the % operator in ECMAScript", i.e. C `fmod`, which is exact. The formula loses the result
whenever `a / b` or `q * b` rounds, and returns +0 where the dividend is -0:

```
5.5 mod 1.1                     -> 0          (want 1.0999999999999996, as sxd and libxml2)
100000000000000000000 mod 3     -> 0          (want 1)
9031316886084362240 mod 7.5     -> -1024      (want 5: wrong sign and |r| > |b|)
1 div (-0 mod 5), 1 div (-6 mod 3) -> Infinity (want -Infinity)
```

Tests: `p1_mod_is_exact_remainder`, `p1_mod_large_dividend_sign_and_magnitude`, `p1_mod_keeps_negative_zero`.
Fix: exact fmod (binary long division on the mantissas) and `copysign` of the dividend on a zero result.

### P1-4 — `max_depth` rejects ordinary flat expressions and cannot be raised

`src/parser.pion:16` and `src/eval.pion:17` clamp `max_depth` to at most 128, and
`EvalEnv::enter` (`src/eval.pion:61`) charges one level per `eval_expr` call. The parser builds
`a or b or c …`, `1+1+…` and `a|b|…` iteratively as *left-nested* trees, so a flat chain of N terms
needs N evaluation levels. Generated filters such as `//*[@id='1' or … or @id='200']` therefore fail
with `LimitExceeded`, and `XPathLimits::new(100000, …)` is silently clamped back to 128.
sxd-xpath and libxml2 evaluate all of these.

```
count(/r[@id="0" or … or @id="L"])  (201 terms)  -> ERR  (sxd, libxml2: 1)
1+1+…+1 (200)                                    -> ERR  (sxd, libxml2: 200)
count(/r/a|/r/a|…)  (200)                         -> ERR  (sxd, libxml2: 1)
```

Tests: `p1_or_chain_of_201_terms_evaluates`, `p1_plus_chain_of_200_terms_evaluates`,
`p1_union_chain_of_200_terms_evaluates`, `p1_max_depth_above_128_is_honoured`; DoS cases `accept_*_chain_*`.
Fix: evaluate same-precedence chains iteratively (or flatten them in the parser) and honour the
caller's `max_depth`; the real native/wasm stack needs are small (`control_moderate_nesting_ok`,
`stack_*` cases).

### P1-5 — default `max_nodes` rejects legitimate queries on 1–2 MB documents

`XPathLimits::default().max_nodes = 200,000` (`src/types.pion:78`) is checked against every
intermediate step result (`collect_axis`, `eval_steps`), and the convenience API (`xpath::eval`,
`eval_str`, `eval_string`, `eval_number`, `eval_bool`, `eval_nodes`, `XPathExpr::eval*`) always uses
the defaults. `//@k` additionally materializes `descendant-or-self::node()` (elements **and** text)
before the attribute step, so the cap is hit at 120,000 elements.

```
count(/r/e)          on <r><e/>×300000</r>  (1.2 MB)            -> ERR  node-set size exceeds max_nodes
count(//@k)          on 120,000 <e k=".."/>t</e> (2.1 MB)       -> ERR
count(//e[@k >= 0])  on 250,000 elements (4.6 MB)               -> ERR
```

(`packages/xml` itself accepts up to 1,000,000 nodes by default.) Tests:
`p1_default_limits_count_300k_children`, `p1_default_limits_descendant_attributes_120k`; DoS cases `accept_count_*`, `accept_desc_250k`.
Fix: limits should bound *work and memory*, not document size; at minimum align with the XML
parser's node cap, fuse `//@x` like `//x`, and expose limits on the convenience API.

### P1-6 — node-set comparisons are O(n·m) and rebuild string-values per pair

`EvalEnv::compare_values` (`src/eval.pion:912-960`) compares node-sets with a nested loop that calls
`xp_doc_string_value` (allocating, subtree walk for elements) for every *pair* and `xp_parse_number`
per pair for relational operators. sxd-xpath and libxml2 hash / pre-convert one side.

| `//a = //b` (disjoint, all pairs differ) | pion (default limits) | sxd-xpath | libxml2 |
| --- | ---: | ---: | ---: |
| 30,000 x 30,000 (`dos` `budget_nodeset_eq_nodeset_30k`) | **16.0–19.1 s** | 0.07–0.11 s | 0.63–0.73 s |
| 8,000 x 8,000, x5 (`bench` `b4_nodeset_compare`) | **4,210 ms** | 114 ms | 247 ms |

None of this work is charged to `max_steps`, so it is also a limits bypass (see P1-7).
Fix: compute each side's string-values once, hash the smaller side for `=`, sort numbers for
relational operators, and tick the budget per comparison.

### P1-7 — `XPathLimits` does not bound string-value work (DoS under default limits)

The README promises `XPathLimits` "preventing stack overflow and exponential query DoS". But
`xp_doc_string_value` (`src/doc.pion:286`) — called by `string()`, `normalize-space()`,
`string-length()`, `contains()`, `=`, `sum()`, … — copies the whole subtree text without ticking
`max_steps` or checking `max_output_bytes` (only `concat()` checks it). One predicate per node that
touches `/` makes the query O(nodes x document size) while only a handful of budget ticks are spent:

| case (pion with `XPathLimits::default()`, oracles unlimited) | pion | sxd-xpath | libxml2 |
| --- | ---: | ---: | ---: |
| `count(//e[string(/) = "x"])`, 50,000 `<e>` (750 KB) | 23.3–36.5 s | >60 s (timeout) | 35.6–54.7 s |
| `count(//e[normalize-space(/) = "x"])`, 30,000 `<e>` | 22.4–29.4 s | 39.1–56.4 s | 47.3–62.6 s |

The oracles are slow too (they make no bounding claim); pion's defect is that its advertised
budget does not stop it: a 750 KB document and a 30-byte query hold a core for half a minute.
Gated by `dos/run_dos.py` (`budget_*`: must finish or return `LimitExceeded` within 5 s).
Fix: charge string-value construction (bytes copied) and comparison loops to `max_steps`, apply
`max_output_bytes` to every produced string, and cache root/element string-values per evaluation.

### P1-8 — 4-mode byte identity does not hold (wasm32 number formatting)

Over the 11,705-query corpus `native_dbg` = `native_rel` and `wasm_dbg` = `wasm_rel`, but native
and wasm32 differ on 3 queries, all exact decimal ties fed to `Double::to_string` (P1-1 path):

```
string(76363424606129.125)      native 76363424606129.12   wasm32 76363424606129.13
string(-581796045283169.25)     native -581796045283169.2  wasm32 -581796045283169.3
string(9529711820703874 div 7)  native 1361387402957696.2  wasm32 1361387402957696.3
```

Both spellings are 16-digit round-trip strings, so either satisfies §4.2 — the defect is the
README's "byte-identical across native_dbg, native_rel, wasm_dbg, wasm_rel" claim (its smoke test
has only 4 checks). Root cause is in the toolchain's wasm32 `Double::to_string` tie-breaking;
formatting numbers inside the package (P1-1 fix) removes the dependency. Gated by the `wasm`
section.

### P2-1 — explicit `xmlns:xml` declaration removes the `xml` namespace node

`src/doc.pion:170-196`: when an element declares `xmlns:xml="http://www.w3.org/XML/1998/namespace"`
(legal per Namespaces 1.0), the inherited `xml` entry is treated as overridden and the own
declaration is skipped (`d_pref != "xml"`), so `namespace::xml` disappears for that element and its
descendants (`count(/a/namespace::xml)` = 0; sxd and libxml2: 1). Test `p2_explicit_xmlns_xml_keeps_xml_namespace_node`.

### P2-2 — `XPathContext` builders alias their maps

`with_namespace` / `with_variable` (`src/types.pion:367-388`) call `set` on `self.namespaces` /
`self.variables` and wrap the same maps in the "new" context. `base.with_namespace("p","urn:two")`
silently rebinds `p` in `base` and every context derived from it. Test `p2_context_builders_do_not_alias`.

### P2-3 — node-set variables are trusted to be sorted and unique

`VarRef` returns the caller's array as is (`src/eval.pion:782`); `union_sorted_nodes` assumes sorted
inputs and predicates use array order. With `$v` = [`b`, `a`]: `count($v | /r/a)` = 3 and
`name($v[1])` = `b` (spec: a node-set is unordered, `[1]` is first in document order). Test
`p2_nodeset_variable_is_normalized_to_document_order`.

### P2-4 — every DOCTYPE document is rejected

`XPathDoc::parse` (`src/types.pion:217`) uses `xml::Document::parse` defaults, which reject any
DTD — including an internal-subset-free `<!DOCTYPE r>` that XHTML, DocBook and SVG files carry.
`XPathDoc::from_document` is the workaround but nothing points to it. Test `p2_doctype_document_is_queryable`.

Not filed (documented scope): `id()` indexing unprefixed `id` attributes without a DTD is an
extension (README "Known Scope Boundaries"); unknown functions and arity errors are raised at
evaluation, not compile time (allowed by §4, same as libxml2).
