# `cli_lex` — command-line lexer (lexopt for Pion)

To only split words, use `cli_lex`; for fixed options and one level of subcommands declared once (help, usage errors, env fallbacks), use [`argp`](../argp); for nested subcommands, constraints between arguments, completion or doc generation, use [`cli`](../cli).

Pure Pion, zero dependencies, zero `World`. Returns the options and values of a command line one at a time, the way Rust's [lexopt](https://github.com/blyxxyz/lexopt) does: nothing is declared ahead, the program asks for a value when an option takes one. It also holds the token rules (`--name=value`, `-abc`, `-ovalue`, negative numbers, invalid UTF-8) that the `cli` package builds on, so there is one copy of them.

A small program's whole argument handling costs about 3.6 KB of `cli_lex` code (`size/lex`: `--name`, `-n`, `-v`, a positional, `--help`, errors through `?`); the whole program has 7.0 KB more code and data than the same program without argument parsing on Linux x86-64 (10.4 KB on macOS ARM64) (`size/check_size.py`, run by CI).

```pion
import "cli_lex"

///|
fn run(w : World) -> Result[Int, String] {
  let p = cli_lex::Parser::from_argv(world_args(w))
  let mut name = "world"
  let mut count = 1
  let mut target : Option[String] = None
  while true {
    match p.next()? {
      Some(cli_lex::Arg::Long("name")) => name = p.value()?
      Some(cli_lex::Arg::Short('n')) | Some(cli_lex::Arg::Long("count")) => count = p.value()?.length()
      Some(cli_lex::Arg::Long("help")) => {
        io_println(w, "Usage: hello [--name NAME] [-n N] TARGET")
        return Ok(0)
      }
      Some(cli_lex::Arg::Value(v)) if target is None => target = Some(v)
      Some(a) => return Err(a.unexpected().to_string())
      None => break
    }
  }
  ...
}
```

A command that runs another one, with `--` required before it (`app run -- ls -l`):

```pion
match p.next()? {
  Some(cli_lex::Arg::Value("run")) => {
    let cmd : Array[String] = []
    while true {
      match p.next()? {
        Some(cli_lex::Arg::Value(v)) if p.is_after_escape() => cmd.push(v)
        Some(a) => return Err("write the command after --: " + a.unexpected().to_string())
        None => break
      }
    }
    ...
  }
  ...
}
```

## API

| Item | What it does |
| --- | --- |
| `Parser::from_argv(argv)` / `Parser::new(args)` | A parser over `world_args(w)` (the first element is the program name, `bin_name()`), or over arguments without it |
| `next() -> Result[Option[Arg], LexError]` | `Short(Char)`, `Long(String)` (no dashes) or `Value(String)`; `None` at the end. A `--name=value` value that nobody took is an `UnexpectedValue` error |
| `value()` | The value of the option just returned: the attached one (`--out=x`, `-ox`, `-o=x`) or the next argument, even if it starts with `-` |
| `optional_value()` | Only an attached value (`-iSUFFIX`, like GNU sed's `-i`) |
| `values()` | Several values (`--cmd echo hi`) up to the next option or `--`; `=` limits it to one; read lazily through `Values::next` / `to_array` |
| `raw_args()` / `try_raw_args()` | The rest of the command line, unparsed (`RawArgs::next`, `peek`, `next_if`, `as_array`) |
| `is_after_escape()` | Whether `--` has been read (the values `next()` returns now come after it): tells `run -- cmd` from `run cmd` |
| `set_short_equals(on)` / `set_negative_numbers(on)` | `-o=x` gives `x` (default) or `=x`; `-5` is a `Value` instead of the short cluster `5` (default off, as lexopt) for `next()` and `values()` alike |
| `Arg::unexpected()` | The error for an argument the program does not take |
| `LexError` | `MissingValue(Option[String])`, `UnexpectedOption`, `UnexpectedArgument`, `UnexpectedValue(option, value)`, `Custom`; `#into` `to_string`, so `?` works in a function returning `Result[_, String]` |
| `token_kind`, `long_eq`, `long_split`, `short_at`, `short_rest`, `is_negative_number` | The token rules, for parsers built on top (the `cli` package). Total: any token and any index give a result (`short_at` outside the token gives `(-1, 0)`, `short_rest` clamps the index), never a panic |

`Parser` is a stateful object: its methods advance it in place, and the two `set_*` switches change it in place (unlike the value-semantic builders of `cli`).

## Syntax

The same as lexopt 0.3.2, whose unit tests are ported in `lexopt_test.pion` (all of them except the two on `ValueExt`, which parses `OsString`s with `FromStr` and has no counterpart here):

- `--name`, `--name=value` (the first `=` splits; the value may be empty), `--` ends the options, `-` is a value.
- `-abc` gives `a`, `b`, `c`; `value()` inside a cluster takes the rest of it (`-ovalue`); `-o=value` drops one `=` (configurable).
- Negative numbers: `-5` is the short cluster `5` unless `set_negative_numbers(true)`.
- Invalid UTF-8 (POSIX passes arguments as bytes): values and long option names are kept byte for byte; a short option that is not valid UTF-8 is `U+FFFD`, advancing by the invalid sequence as `String::from_utf8_lossy` would replace it.

Differences from lexopt, by design: error texts use the wording of the `cli` package's error report (`a value is required for '-o' but none was supplied`, `unexpected argument '--nope'`, `'--json' does not take a value (got '1')`); invalid UTF-8 in a long option name or the program name is kept instead of replaced; `values()` returns an object with `next` / `to_array` instead of a Rust iterator.

## Verification and benchmark

```sh
pionc test --json packages/cli_lex                   # lexopt's tests (incl. the exhaustive basic_fuzz) + token rules
python3 packages/cli_lex/size/check_size.py          # code-size budget
sh packages/cli_lex/bench/run_bench.sh               # vs lexopt 0.3.2 (needs cargo)
```

The red stage (API stubs with the ported tests, 21 / 21 failing) is the first commit of the package.

Same machine (`Darwin arm64`), `scripts/bench_compare.py --warmup 1 --rounds 5`, stdout SHA-256 identical: lexing 20,000 generated command lines 20 times (options with values, short clusters, `--`, `=`, negative numbers, non-ASCII):

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/line | Peak RSS | Speedup |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `cli_lex` | 202.643 | 201.824 | 264.500 | 506.61 | 17.02 MiB | 1.37x |
| Rust `lexopt` 0.3.2 `--release` | 277.531 | 268.248 | 411.810 | 693.83 | 9.75 MiB | 1.00x |

The Pion side uses more memory (17.0 vs 9.8 MiB peak RSS). Most of the gap is the benchmark holding its input, not the parser: with 0 iterations (read the file, split the 20,000 lines into about 130,000 words, lex nothing) the peaks are 12.8 vs 6.3 MiB, because the Pion side keeps every word as its own `String` object in an `Array` while the Rust side borrows `&str` slices of one buffer. One pass adds 4.3 vs 3.1 MiB (mostly the printed output kept in a buffer); 20 passes add nothing more on either side, so the per-token values `next()` returns are freed as they go.
