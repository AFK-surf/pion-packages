# Red-team audit: `packages/toml` (Pion) vs Rust `toml` / Go `BurntSushi/toml`

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/toml/audit/REPORT.md) · Audited revision: `7a40e8f`

- Findings by severity: p0: 4, p1: 5, p2: 4. Recorded status: unspecified: 13.
- Disposition: no later disposition recorded for 13 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

Target: `AFK-surf/pion-packages` `origin/main` @ `7a40e8f`, branch `audit/redteam-toml`.
Nothing outside `packages/toml/audit/` was changed.

References used for every claim:

| reference | version | why |
| --- | --- | --- |
| Rust `toml` | **1.2.2** (`+spec-1.1.0`, latest on crates.io) | what `cargo add toml` gives today |
| Rust `toml` | 0.8.23 (+ `toml_edit` 0.22.27) | what `packages/toml/bench/rust_bench/Cargo.lock` pins; strict TOML 1.0 |
| Go `BurntSushi/toml` | v1.6.0 | the toml-test authors' own implementation |
| `toml-lang/toml-test` | **v2.2.0** (latest tag) | official compliance suite, run with its own harness (decoder **and** encoder) |


## Verdict in one paragraph

On *parsing correctness* Pion's `toml` is genuinely strong: it passes **all** of toml-test v2.2.0 for
TOML 1.0 (205/205 valid, 474/474 invalid, 205/205 encoder), and 20 000 mutated inputs found no parse
disagreement with Rust 0.8 + Go except the BOM policy (F4). It loses — with reproducible evidence — on
everything around the parser: **serialization silently changes floats (F1)**, **any 60-80 KB input can
crash the process (F8)**, **two cheap algorithmic DoS vectors (F9, F10)**, `stringify` can emit invalid
or injected TOML (F3), and **the README's "1.49× faster than Rust" is measured against an outdated
crate**: latest Rust `toml` is 1.30× faster on the README's own workload and 2.3-2.9× faster on
Cargo.lock-shaped, inline-row and float-dense input in steady state (B1, B2).

---

## P0

### F1 — `stringify` / `to_toml_test_json` silently change float values

`serialize.pion::format_exact_finite_float` starts from `Double::to_string` (runtime `"%.15g"`) and
falls back to a hand-rolled 17-digit routine that scales with inexact `* 1e16` arithmetic, tries
`mant-1, mant, mant+1` and **returns the wrong candidate when none round-trips**. Parsing is correct
(libc `strtod`); the corruption happens on output, so `parse → stringify → parse` returns a different
number with no error.

`diff/float_fuzz.py` (20 000 doubles per set; arbiter = Python `float()`, re-parse by Rust toml 1.2):

| input set | pion JSON wrong | pion `stringify` wrong | Rust `to_string` wrong |
| --- | ---: | ---: | ---: |
| uniformly random finite doubles (shortest repr) | 11 625 (58 %) | **11 625 (58 %)** | 0 |
| `random.random()` (what any Python/JS program writes) | 3 263 (16 %) | **3 263 (16 %)** | 0 |
| config-like `round(x, ≤6)` | 0 | 0 | 0 |

Examples (all in `redteam_test.pion`, tests `F1_*`):

| input | Pion writes | |
| --- | --- | --- |
| `0.8311652289356479` | `0.83116522893564784` | a different double |
| `1.7976931348623157e308` (DBL_MAX) | `1.797693134862315e+308` | 4 ulp smaller |
| `-1.989032661366619e+244` | `-1.9890326613666184e+244` | |

The README's claim "Bit-exact IEEE 754 float formatting — preserves full 17-digit double precision on
roundtrip" is false. The in-repo round-trip tests miss it because they only use short decimals
(`3.141592653589793` is exactly representable at 15 significant digits) and re-parse with Pion itself.

### F8 — unbounded recursion: small inputs kill the process (SIGSEGV)

`parse_value ↔ parse_array / parse_inline_table` recurse per nesting level, and `freeze_table /
freeze_val` (and the tree's drop) recurse per *table level* — so even a flat one-line header crashes.
Rust toml returns `Err("recursion limit")` in < 20 ms for every case; Go returns normally.
(`dos/dos_probe.py`; tests `crash_test.pion::F8*`, which `pionc test` reports as failed because the
test process dies.)

| input | size | Pion | Rust toml 1.2 | Go |
| --- | ---: | --- | --- | --- |
| `a = [[[…]]]`, 40 000 levels | 78 KiB | **SIGSEGV** | Err, 10 ms | OK, 26 ms |
| `[a.a.….a]` one header, 30 000 parts | 59 KiB | **SIGSEGV** | Err, 10 ms | OK, 2.8 s / 1.2 GiB |
| `a.a.….a = 1` one key, 50 000 parts | 98 KiB | **SIGSEGV** | Err, 16 ms | — |
| `a = {a = {…}}`, 100 000 levels | 586 KiB | **SIGSEGV** | Err | — |

A SIGSEGV cannot be caught: any service that parses user-supplied TOML (CI configs, manifests uploaded
to a registry) can be killed with a 60 KB file. Fairness note: Rust's limit also rejects legitimately
deep (> ~80 levels) arrays that Pion accepts up to ~20 000 levels; returning an error is still strictly
better than crashing.

### F9 — nested inline tables are super-quadratic

`parse_inline_table` calls `seal_inline_table(tbl)` at every `}`, which re-walks the whole sub-tree
already sealed by the inner `}`s: O(depth²) work plus allocation churn.

| `a = {a = {… 1}}` depth | size | Pion | Rust toml 1.2 |
| ---: | ---: | ---: | ---: |
| 2 500 | 15 KiB | 77 ms [72 ms] | 6 ms (Err) |
| 5 000 | 29 KiB | 250 ms [533 ms] | 7 ms |
| 10 000 | 59 KiB | 1.4 s [4.0 s] | 8 ms |
| 20 000 | 117 KiB | **7.4 s [23.6 s]** | 8 ms |

(Go BurntSushi is also quadratic here — 1.9 s and 1.1 GiB at depth 5 000 — Rust is the reference.)

### F10 — HashDoS: the per-table `Map[String, Int]` index uses an unseeded hash

Every `ParseTable` keeps `index : Map[String, Int]` for duplicate detection. The Pion runtime's
`pion_str_hash` (`~/.pion/share/pion/runtime/pion_rt.c`) has **no per-process seed**, and
`pion_map_probe` uses `h & (cap-1)` with linear probing. `dos/hashdos_gen.c` (the hash function copied
verbatim) brute-forces 12-character *bare* keys whose hashes share the low 16-17 bits; 60 000 of them
take ~4 s to generate once and work against every Pion program forever.

| input (same size, same shape) | size | Pion | Rust toml 1.2 | Go |
| --- | ---: | ---: | ---: | ---: |
| 20 000 random keys (control) | 399 KiB | 11.4 ms | 11.0 ms | 26.4 ms |
| 20 000 colliding keys | 399 KiB | **263 ms** [301 ms] | 13.4 ms | 22.9 ms |
| 60 000 random keys (control) | 1.2 MiB | 28.7 ms | 31.6 ms | 91.7 ms |
| 60 000 colliding keys | 1.2 MiB | **2 611 ms** [6 312 ms], 91× its control | 34.6 ms | 101.8 ms |
| 60 000 colliding keys in one inline table | 1.3 MiB | **2 639 ms** [5 870 ms] | 30.1 ms | 66.7 ms |

Rust `toml` stores tables in `BTreeMap` (`toml::Table`) and `toml_edit` uses `IndexMap` with
`RandomState` (SipHash, random keys); Go maps are randomly seeded. The root cause is in the Pion
runtime, so every Pion package that keys a `Map` by attacker-controlled strings is affected; for
`packages/toml` it is directly reachable from `parse`.

---

## P1

### B1 — the head-to-head benchmark compares against an obsolete Rust crate

`packages/toml/bench/rust_bench/Cargo.toml` asks for `toml = "0.8"` (lock: 0.8.23 on `toml_edit`
0.22, a format-preserving parser). The current crate (1.x, new `toml_parser`) is roughly 2× faster.
Re-running the README's *own* workload (`gen_data.py` corpus, 50 parses, same harness):

| README corpus ×50, median ms | pion | rust toml **1.2.2** | rust toml 0.8.23 | go |
| --- | ---: | ---: | ---: | ---: |
| final run | 128.1 | **98.4** | 185.4 | 308.1 |
| exploratory run | 177.0 | **111.9** | 223.9 | 279.0 |

i.e. **Rust is 1.30× (1.58×) faster than Pion** on the benchmark the README advertises as a Pion
1.49× win; against the pinned 0.8 Pion is indeed ~1.4× faster, which is all the README shows.
The full table for 10 workloads is in the appendix (regenerated by `run_audit.sh`, section `bench`).
Other fairness problems of the original setup: the corpus is generated by the porters and is pure
ASCII; there is only one input shape; no serialization or lookup benchmark exists.

### B2 — single-shot timings hide Pion's tree teardown; steady state is ~4× slower

Parsing the same 7.5 MB Cargo.lock-shaped file *N* times in one process (`bench/steady_state.py`,
parse only, no tree walk):

| parses per process | Pion ms/parse | Rust 1.2 ms/parse |
| ---: | ---: | ---: |
| 1 | 52.7 | 60.5 |
| 10 | 154.4 | 53.6 |
| 30 | 188.2 | 59.5 |

One parse per process shows Pion *ahead*; from the second parse on Pion's per-parse cost triples and
keeps growing (exploratory run with the tree walk: 93 → 178 → 266 → 340 → 363 ms/parse at
1/5/10/20/30 parses) while RSS stays flat at 88 MiB and Rust stays flat. The first parse is cheap
because the process exits before the Pion tree is torn down; every later parse pays for freeing the
previous `ParseTable` tree (one `Map` per table, inline table and AoT element) plus the frozen
`TomlValue` copy. Steady-state ×10 results (appendix B): Cargo.lock-like **Rust 2.9× faster**
(2 151 vs 744 ms), 50k inline rows **2.8×**, 200k doubles **2.3×**, 100k-key wide table **1.4×**. A long-running process that re-reads its
configuration pays the steady-state price. This is why `run_audit.sh` parses every workload ≥ 10 times.

### F2 — out-of-range floats silently become ±inf

`a = 1e400` and `a = -1.5e309` parse to `inf` / `-inf` (`strtod` overflow is not checked). Rust 1.2
("floating-point number overflowed"), Rust 0.8 ("invalid floating-point number") and Go ("out of
range for float64") all reject. Tests `F2_*`.

### F3 — `stringify` returns `Ok` with invalid or injected TOML

`TomlValue`'s datetime variants are bare `String`s and `Table` is a plain `Array[(String, TomlValue)]`,
and the serializer writes datetimes verbatim and never checks keys:

* `LocalDate("not a date")` → `d = not a date` (unparsable), `OffsetDateTime("")` → `d = `
* `Table([("a", 1), ("a", 2)])` → `a = 1\na = 2` (duplicate key)
* **injection:** `LocalTime("07:32:00\nadmin = true")` → the output parses fine and contains a new
  top-level key `admin = true`.

In Rust these values cannot be constructed: `toml::value::Datetime` only comes from a validating
parser/constructor and `toml::Table` is a map. Tests `F3_*`.

### F11 — `toml::get` is a linear scan

`get(value, key)` walks `Array[(String, TomlValue)]`; there is no indexed lookup in the public API.
Looking up every key of a 30 000-key table: **Pion 1 982 ms vs Rust 23 ms (86×)** (bench_compare,
3 rounds); at 100 000 keys 47.7 s vs 48 ms (≈1 000×). Rust `Table::get` is O(log n) (O(1) with `preserve_order`).

---

## P2

### F4 — UTF-8 BOM rejected

`parse_validated` rejects a leading `EF BB BF` ("UTF-8 BOM is not allowed in TOML v1.0.0"). Rust 1.2,
Rust 0.8 and Go all accept it (toml-test only marks `bom-not-at-start-*` invalid). Files saved by
Windows editors fail to load. This was also the **only** class of disagreement found by 20 000
mutated differential cases (5 hits, all BOM). Test `F4_*`.

### F5 — error locations

* Table-conflict and EOF errors are reported on the line *after* the culprit (`[a]\n[a]\n` → line 3;
  `a = [1,\n  2\n` → line 3, which does not exist). Over the toml-test v2.2.0 invalid corpus, on the
  408 files where Rust and Go agree on the error line, Pion reports a different line for 29
  (`diff/errpos_corpus.py`).
* Duplicate keys point at the end of the value (`2:6`), not the key (`2:1`).
* Columns count UTF-8 **bytes**, not characters (`a = "é" x` → col 10; Rust/Go: 9).
* Only `(line, col, offset, message)`: no span, no source snippet (Rust prints a caret diagnostic).

Tests `F5_*`.

### F6 — TOML 1.1.0 unsupported

toml-test v2.2.0 with `-toml 1.1`: Pion 204/214 valid, Rust toml 1.2 210/214. Missing: `\e`,
`\xHH`, newlines and trailing commas in inline tables, times without seconds. Rust ≥ 0.9 and
BurntSushi v1.6 parse TOML 1.1 by default. Tests `F6_*`.

### F7 — datetimes are untyped strings

`as_datetime` returns the source spelling: `1979-05-27T07:32:00Z`, `1979-05-27t07:32:00z` and
`1979-05-27 07:32:00Z` are the same instant but three different values; callers must re-parse.
Rust gives `toml::value::Datetime {date, time, offset}`, Go gives `time.Time`. Test `F7_*`.

### Capability gaps (no single test; from the public API in `README.md` / `src/types.pion`)

| capability | Rust `toml` / `toml_edit` | Go BurntSushi | Pion `toml` |
| --- | --- | --- | --- |
| typed decoding into structs | serde `#[derive(Deserialize)]` | struct tags, `MetaData.Undecoded()` | none: hand-walk `Array[(String, TomlValue)]` |
| typed encoding from structs | serde `Serialize` | `Encoder` | build `TomlValue` by hand |
| spans on values/keys | `toml::Spanned<T>`, `toml_edit` spans | `MetaData.Keys()` / positions | only on errors |
| format-preserving edits (comments, order, style) | `toml_edit::DocumentMut` | — | no; `stringify` drops comments and moves scalars before sub-tables |
| pretty output | `to_string_pretty` (multi-line strings, array layout) | `Encoder.Indent` | one fixed style |
| indexed lookup / dotted path lookup | `Table::get`, `Value::get`, `Index` | map | linear `get` only (F11) |
| datetime type | `Datetime` | `time.Time` | `String` (F7) |
| TOML 1.1 | yes | yes | no (F6) |

### Where Pion is better (for balance)

* toml-test v2.2.0, TOML 1.0: Pion passes everything, Rust 1.2 fails 9 invalid cases (it implements
  1.1, so it accepts 1.1-only syntax) — Pion is the stricter 1.0 parser.
* Pion accepts nesting up to ~20 000 levels where Rust stops at ~80 (but see F8 above that).
* Rust 1.2 writes `1.7976931348623157e308` as a 309-digit literal; Pion uses an exponent.
* Pion wins steady-state parsing of escape-heavy strings (1.14×), `stringify` of the README corpus
  (1.50×) and of the Cargo.lock file (1.05×), and ties on 5 000 small manifests (appendix B).
* The README's "208 valid + 509 invalid" figure refers to an older toml-test release; v2.2.0 lists
  205 + 474 for TOML 1.0.0 and Pion passes all of them, so the compliance claim itself holds.

---
