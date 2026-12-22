# strs

String helpers for Pion programs, modelled on Go's `strings` and Rust's `str`.
Pure Pion, no dependencies, no `World`, Wasm32-compatible; every value it returns
is an immutable `String` (`Send`). The Unicode case tables are generated from
Unicode 16.0.0 (`tools/gen_tables.py`).

```sh
pionc add strs --registry https://github.com/AFK-surf/pion-packages.git
```

## Rules that hold for every function

- **Positions are UTF-8 byte offsets**, the same unit as the built-in
  `String::slice` / `String::index_of` / `length()`. Functions whose name contains
  `scalar` count Unicode scalars instead.
- **Ranges are clamped, never panic.** `from` / `to` are clamped to
  `[0, length()]` and moved down to a scalar boundary, so a result never splits
  a scalar; `from >= to` gives `""`. (The built-in `slice` panics out of range and
  can cut a scalar in half.)
- **Not found is `-1`** for searches that return a position, like the built-in
  `index_of` and Go. Functions returning a piece use `Option` (`strip_prefix`,
  `split_once`).
- **Invalid UTF-8** decodes as one U+FFFD per bad byte (Go's rule) when a
  function needs scalars; functions that copy text (case mapping, trimming,
  reversing, splitting) keep those bytes unchanged instead of replacing them.
- **An empty separator** matches before every scalar and at the end (Go):
  `count(s, "") == scalar_count(s) + 1`, `split_n(s, "", -1)` gives the scalars,
  `replace_n("ab", "", "-", -1) == "-a-b-"`.
- **Lengths that can overflow are checked in `Int64`.** `repeat`, `pad_*`,
  `replace_n`, `from_scalars`, `to_lower` and `to_upper` panic with a message
  when the result would exceed 2^31 - 1 bytes (as Go's `Repeat` does) instead of
  wrapping; `pad_*` with a width below the current width (including `Int`'s
  minimum) return `s` unchanged; `count(s, "")` saturates at `Int`'s maximum.
  Every function is linear in its input.

## API

| Function | Go / Rust equivalent | Notes |
| --- | --- | --- |
| `to_ascii_lower(s)`, `to_ascii_upper(s)` | Rust `to_ascii_lowercase` / `to_ascii_uppercase` | Only `A-Z` / `a-z` change; returns `s` itself when nothing changes |
| `to_lower(s)`, `to_upper(s)` | Go `strings.ToLower` / `ToUpper`; Rust `to_lowercase` / `to_uppercase` | Unicode 16 **simple** mapping (one scalar to one scalar), as Go. Rust's full mapping differs for `ß → SS`, `İ → i̇` and a final `Σ → ς` |
| `lower_char(c)`, `upper_char(c)`, `fold_char(c)` | Go `unicode.ToLower` / `ToUpper` / Rust `char::to_lowercase` | Per-scalar versions |
| `eq_ignore_ascii_case(a, b)` | Rust `eq_ignore_ascii_case` | |
| `equal_fold(a, b)` | Go `strings.EqualFold` | Unicode simple case folding (CaseFolding.txt C + S) |
| `compare(a, b)`, `compare_ignore_ascii_case(a, b)` | Go `strings.Compare` | -1 / 0 / 1; the second allocates nothing, use it with `slices::sort_by` |
| `is_space(c)` | Go `unicode.IsSpace`; Rust `char::is_whitespace` | Unicode White_Space |
| `trim_space(s)`, `trim_start(s)`, `trim_end(s)` | Go `TrimSpace`; Rust `trim` / `trim_start` / `trim_end` | Unicode White_Space (the built-in `trim` is ASCII only) |
| `trim_chars(s, set)`, `trim_start_chars`, `trim_end_chars` | Go `Trim` / `TrimLeft` / `TrimRight`; Rust `trim_matches(&[..])` | `set` is a set of scalars |
| `strip_prefix(s, p) -> Option[String]`, `strip_suffix` | Rust `strip_prefix` / `strip_suffix`; Go `CutPrefix` / `CutSuffix` | |
| `trim_prefix(s, p)`, `trim_suffix` | Go `TrimPrefix` / `TrimSuffix` | Unconditional form |
| `index_of_from(s, sub, from)` | Rust `s[from..].find(sub)` | Absolute offset or -1 |
| `last_index_of(s, sub)` | Go `LastIndex`; Rust `rfind` | |
| `index_of_any(s, set)`, `last_index_of_any`, `contains_any` | Go `IndexAny` / `LastIndexAny` / `ContainsAny` | |
| `count(s, sub)` | Go `Count`; Rust `matches(sub).count()` | Non-overlapping |
| `cut(s, sep) -> (before, after, found)`, `cut_last` | Go `Cut` / `CutLast` | |
| `split_once(s, sep) -> Option[(String, String)]`, `rsplit_once` | Rust `split_once` / `rsplit_once` | |
| `split_n(s, sep, n)` | Go `SplitN`; Rust `splitn` | `n == 0` gives `[]`, `n < 0` gives all parts |
| `fields(s)` | Go `Fields`; Rust `split_whitespace` | Non-empty runs between White_Space |
| `lines(s)` | Rust `lines` | Splits at `\n`, drops a `\r` before it, no empty last line |
| `repeat(s, n)` | Go `Repeat`; Rust `repeat` | `n <= 0` gives `""` |
| `pad_start(s, w, fill)`, `pad_end` | JS `padStart` / `padEnd`; Rust `format!("{:>w$}")` | Width in scalars |
| `pad_start_by(s, w, fill, measure)`, `pad_end_by` | — | Width from `measure`; pass `unicode_width::str_width` for terminal columns |
| `replace_n(s, old, new_, n)` | Go `Replace`; Rust `replacen` | `n < 0` replaces all |
| `reverse(s)` | Rust `s.chars().rev().collect()` | By scalar |
| `scalar_count(s)`, `scalars(s)`, `for_each_scalar(s, f)` | Go `utf8.RuneCountInString` / `range s`; Rust `chars().count()` / `chars()` / `char_indices()` | `f` gets `(byte_offset, scalar)` |
| `scalar_slice(s, from, to)` | Rust `chars().skip(from).take(to - from)` | Scalar indices, clamped |
| `byte_slice(s, from, to)` | Rust `s.get(from..to)` without the `None` | Byte offsets, clamped, aligned down to scalar boundaries |
| `floor_char_boundary(s, i)`, `is_char_boundary(s, i)` | Rust `floor_char_boundary` / `is_char_boundary` | |
| `floor_utf8_bytes_end(b, start, max_end)` | — | Greatest end offset at or below the clamped limit that avoids splitting a UTF-8 scalar. If none is available in the bounded range, returns the clamped start |
| `truncate_utf8(s, max_bytes)` | — | Longest prefix within the byte budget, rounded down to a scalar boundary. Returns the original string if it fits |
| `decode_scalar(s, i) -> (Char, Int)`, `is_valid_utf8(s)`, `from_scalars(cs)` | Go `utf8.DecodeRuneInString` / `utf8.ValidString`; Rust `String::from_iter` | |
| `parse_int(s, radix) -> Result[Int, ParseIntError]`, `parse_int64` | Rust `i32::from_str_radix` / `i64::from_str_radix`; Go `strconv.ParseInt` | `radix` 2..=36 uses Rust's rules; `radix == 0` uses Go's prefixes (`0x`/`0o`/`0b`/`0`) and `_` between digits. Errors follow Rust: overflow is reported at the digit that causes it, before any later bad byte (`"2147483648x"` is `PosOverflow`; Go says syntax error). No white space is skipped |
| `ParseIntError::{Empty, InvalidDigit(byte_offset), PosOverflow, NegOverflow, InvalidRadix}`, `.message()` | Rust `IntErrorKind` | |

## Built-in or `strs`?

| To do this | Use |
| --- | --- |
| Byte length, byte at an offset | built-in `length()`, `code_unit_at(i)` |
| Does `s` contain / start / end with `t`, first offset of `t` | built-in `contains`, `starts_with`, `ends_with`, `index_of` |
| Replace every `old` | built-in `replace`; the first `n`: `strs::replace_n` |
| Split at every `sep` | built-in `split` (but `split("")` splits **bytes** and can break a scalar: use `strs::split_n(s, "", -1)`); at most `n` parts: `strs::split_n` |
| Trim ASCII white space | built-in `trim`; Unicode white space: `strs::trim_space`; one side: `strs::trim_start` / `trim_end` |
| Substring by byte offsets you know are valid | built-in `slice(a, b)` (panics out of range); untrusted offsets: `strs::byte_slice` |
| Parse a decimal `Int` | built-in `to_int() -> Option[Int]`; with a radix or a reason for the failure: `strs::parse_int` |
| Lower / upper case | `strs::to_ascii_lower` (ASCII, fast) or `strs::to_lower` (Unicode) |
| Last occurrence, any-of-a-set, count, cut | `strs::last_index_of`, `index_of_any`, `count`, `cut` / `split_once` |
| Words, lines | `strs::fields`, `strs::lines` |
| Scalars instead of bytes | `strs::scalar_count`, `scalars`, `scalar_slice`, `reverse` |

## Example: the helpers a real CLI used to hand-write

A multi-command CLI carried its own `ascii_lower`, `tail`, path base name,
`key=value` parser and case-insensitive de-duplication (about 60 lines). With
`strs`, `slices` and `maps` each becomes one or two lines. This code is compiled
and run in four modes by `packages/maps/wasm_smoke`:

```pion
import "maps"
import "slices"
import "strs"

fn lower(s : String) -> String {
  strs::to_ascii_lower(s)
}

fn rest(args : Array[String], n : Int) -> Array[String] {
  slices::skip(args, n)
}

fn last_segment(p : String) -> String {
  let t = strs::trim_end_chars(p, "/")
  match strs::rsplit_once(t, "/") {
    Some((_, last)) => last
    None => t
  }
}

fn parse_kv(s : String) -> Map[String, String] {
  maps::from_entries(slices::filter_map(strs::split_n(s, ",", -1), fn(kv : String) -> Option[(String, String)] { strs::split_once(kv, "=") }))
}

fn unique_names(names : Array[String]) -> Array[String] {
  let out = names.copy()
  slices::sort_by(out, strs::compare_ignore_ascii_case)
  slices::dedup_by(out, strs::eq_ignore_ascii_case)
  out
}
```

Results (from the smoke output): `last_segment` gives `bin`, `a`, `""`, `""`, `file`,
`..`, `c:\x\y` for `/usr/local/bin/`, `a//`, `/`, `""`, `file`, `a/..`, `c:\x\y`;
`parse_kv("k1=v1,k2=v2,,bad,k1=v3,eq=a=b,=empty")` gives
`{"": "empty", eq: "a=b", k1: "v3", k2: "v2"}`; `unique_names` of
`bob, Alice, carol, alice, Bob` gives `Alice, bob, carol`. `last_segment` is a
plain `/` split: it does not resolve `..`, treat `\` as a separator or return
`/` for the root. For real paths use the [`path`](../path) package
(`path::basename(PathStyle::Posix, p)`), which follows Node's `path` rules.

## Tests

`pionc test packages/strs`: 59 tests, all passing on Native and on Wasm32
(`pionc test --target wasm32`).

| File | Source | What |
| --- | --- | --- |
| `src/go_strings_test.pion` | Go 1.27.3 `src/strings/strings_test.go` (`linesTests`, `indexTests`, `lastIndexTests`, `indexAnyTests`, `lastIndexAnyTests`, `splittests`, `fieldstests`, `upperTests`, `lowerTests`, `trimSpaceTests`, `trimTests`, `RepeatTests`, `ReplaceTests`, `ContainsAnyTests`, `EqualFoldTests`, `CountTests`, `cutTests`, `cutPrefixTests`, `cutSuffixTests`) and `src/internal/strconv/atoi_test.go` (`parseInt64Tests`, `parseInt64BaseTests`, `parseInt32Tests`) | Generated by `tools/go_vectors` from the verbatim tables. Go's `Lines` keeps line ends; the expected values drop them (Rust's `lines`) |
| `src/go_diff_test.pion` | Go 1.27.3 `strings`, `strconv`, `unicode/utf8` | 400 random inputs (mixed scripts, case-folding traps, Unicode white space, invalid UTF-8, numeric strings) × 15 string functions plus `parse_int` and `parse_int64` × 5 radixes, generated by `tools/go_diff`. Where Go reports a syntax error after digits that already overflow, the expected value is Rust's overflow (computed with `math/big`); such base-0 inputs are skipped. The same generator was also run with seeds 7, 99 and 1234 at 2,500 cases each with no difference |
| `src/rust_doc_test.pion` | Rust standard library documentation for `str` (`split_once`, `rsplit_once`, `splitn`, `lines`, `strip_prefix`, `strip_suffix`, `trim_*`, `trim_matches`, `rfind`, `char_indices`, `is_char_boundary`, `floor_char_boundary`, `split_whitespace`, `replacen`, `to_lowercase`, `to_uppercase`, `to_ascii_lowercase`, `eq_ignore_ascii_case`, `repeat`) and `from_str_radix` / `IntErrorKind` | Where the full and simple case mappings differ the test states both and expects the simple (Go) result |
| `src/edge_test.pion` | — | Every `Int` parameter fed `Int` minimum, maximum and -1 (`edge_every_int_parameter_at_limits`); review regressions `regression_pad_int_limits` (width `Int` minimum, total length past `Int` maximum) and `regression_parse_overflow_before_invalid`; clamped ranges with `Int` minimum/maximum, scalar boundaries, invalid UTF-8 (overlong, surrogate, > U+10FFFF, truncated), Unicode case and white-space edge scalars, empty separators, periodic worst-case search inputs (200 KB, linear time), repeat/pad overflow guard, parse-error offsets and messages |

Red → Green: the tests were committed first against stub bodies, where all 48
then-existing tests failed (`ok=false`, 0 / 48 passed); the implementation
then made them pass.

`thread_smoke/` runs 8 threads over the shared case tables and checks every
result against the single-threaded one. `wasm_smoke/` prints a fixed digest that
is byte-identical in Native debug, Native release, Wasm32 debug and Wasm32
release (`316 B`, `sha256 ec26b4d96097e862ef23d341a1a0ba916240f038f70fd4aae29b1d03c9bea1f8`).

## Benchmarks

`sh packages/strs/bench/run_bench.sh` (Apple M5 Max `Darwin arm64`, Go 1.27.3,
Rust 1.100.0 `--release` LTO, `pionc` from `AFK-surf/pion@c741962` `--release`, re-run after the review fixes with a 1-minute load average of 9–13 on 18 cores;
1 MiB mixed-script corpus from `bench/gen_corpus.py`, 1 warm-up, 5 interleaved
rounds, stdout SHA-256 identical across all three):

| Workload | Go (ms) | Rust (ms) | Pion (ms) | Pion vs Go | Pion vs Rust | Peak RSS Go / Rust / Pion |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| `to_lower` per line, ×20 | 126.3 | **82.0** | 141.0 | 0.90× | 0.58× | 10.83 / 3.58 / 5.89 MiB |
| `fields` per line, ×20 | 114.5 | **72.1** | 103.5 | **1.11×** | 0.70× | 11.22 / 3.38 / 5.86 MiB |
| `lines` whole corpus, ×40 | 23.3 | **19.4** | 22.2 | **1.05×** | 0.88× | 11.00 / 3.61 / 7.50 MiB |
| `split_n(line, " ", 4)`, ×40 | **35.3** | 42.7 | 61.3 | 0.58× | 0.70× | 10.81 / 3.33 / 5.86 MiB |

Pion is behind Rust on all four and behind Go on `to_lower` and `split_n`.
A `--profile=cpu` run of `split_n` puts about half of the samples in
allocating, copying and freeing the pieces (`pion_str_from_cstr` 26.8 %,
`pion_destroy` 26.1 %; the substring search is 5.1 %): a Pion `String` slice
copies its bytes, while Go and Rust return views into the original.
