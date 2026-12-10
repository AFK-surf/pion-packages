# `argp` — a small command-line parser for fixed options and one level of subcommands

Only split words → [`cli_lex`](../cli_lex); fixed options plus one level of subcommands → `argp`; nested subcommands, constraints between arguments, shell completion or doc generation → [`cli`](../cli).

Pure Pion, zero dependencies, zero `World`. A program declares its command line once, as data (`argp::build(...)...done()`, or `Spec` / `Arg` literals). One interpreter, `argp::parse`, reads `argv` against it. It returns the matches, or an `Exit { code, text, to_stdout }` for help, version and usage errors, in `cli`'s compact clap layout. The same declaration renders the help at run time.

## Sizes

These are the stripped size of [`relman-min`](https://github.com/AFK-surf/pion/tree/main/examples/relman-min) (four subcommands, a global `--json`, an env fallback, a required short option, a `last` positional) with the argument handling written four ways. Each program was measured on Linux x86-64 with `pionc` from AFK-surf/pion `d893237b` (GCC 14.2, linked by LLD 19.1.7, `pionc build --release --strip`):

| arguments parsed by | executable | program increase over hand-written | behavior on 72 usage probes (vs `cli`) |
|---|--:|--:|---|
| hand-written | 210,800 B | — | 59 / 72 exit codes |
| `cli_lex` 0.1.0 | 216,752 B | +5,952 B | 63 / 72 exit codes |
| **`argp` 0.1.0** | **231,888 B** | **+21,088 B** | 72 / 72 exit codes and stdout; stderr 72 / 72 with `parse_suggest` (65 / 72 with `parse`: no `did you mean` tip) |
| `cli` 0.3.1 | 270,848 B | +60,048 B | reference |

Costs on the same program:
- Options (String / Int / switch / repeatable, each with a help line): adding 8 adds 1,664 B in all, about 208 B each on average (the first one alone adds 256 B).
- Subcommands, each with a positional and an option: adding 4 adds 2,816 B in all, about 704 B each on average (the first one alone adds 1,280 B).
- `parse_suggest` (spelling tips) adds 1,984 B.
- Importing `argp` without calling it adds 64 B.

These are whole-program increases. A different number, **`argp` package code**, is what `size/check_size.py` (run by CI) keeps within `size/budget.json`: the code bytes `pionc diag native-size` attributes to the `argp` package in the probes `size/min` (17,437 B) and `size/relman` (17,872 B). These are the same with `pionc` of `d893237b`, with the `pionc` CI pins, and with GNU ld instead of lld.

Speed (`bench/run_bench.sh`, 20,000 command lines × 20, Linux x86-64; every iteration builds the declaration and parses one line, as a program does once per run): `argp` 470.6 ms, pico-args 0.5.0 208.9 ms (argp 0.44x), Go `flag` 1,031.9 ms (argp 2.19x). Output was byte-identical across the three; see `BENCHMARKS.md`.

## Example

`example/` builds exactly this program, and its test (`example/main_test.pion`) is the one every program using `argp` should have:

```pion
import "argp"

///| The command line, declared once: parsing, help and usage errors all come from it.
fn spec() -> argp::Spec {
  argp::build("greet").version("0.1.0")
  .flag("verbose", "v", "Say more").global()
  .sub("hello", "Greet someone")
  .pos("NAME", "Who to greet").required()
  .opt("times", "n", "", "How many times").int().default("1")
  .sub("bye", "Say goodbye")
  .opt("to", "", "NAME", "Who to say it to").env("GREET_TO")
  .done()
}

///|
pub fn main(w : World) -> Int {
  let m = match argp::parse(spec(), world_args(w), fn(k : String) -> Option[String] { env_get(w, k) }) {
    Ok(m) => m
    Err(e) => {
      // help and version: exit 0 on stdout; usage errors: exit 2 on stderr
      if e.to_stdout { io_println(w, e.text) } else { io_eprintln(w, e.text) }
      return e.code
    }
  }
  let loud = m.flag("verbose")
  match m.sub() {
    "hello" => {
      let mut i = 0
      while i < m.int("times").unwrap_or(1) {
        io_println(w, (if loud { "Hello, " } else { "hello " }) + m.str("NAME").unwrap_or(""))
        i = i + 1
      }
    }
    "bye" => io_println(w, "bye " + m.str("to").unwrap_or("everyone"))
    _ => io_println(w, argp::help(spec(), "", false))
  }
  0
}
```

```pion
test "the command line declaration is valid" {
  match argp::check(spec()) {
    Ok(_) => ()
    Err(e) => debug_assert(false, e)
  }
}
```

`parse` does not run `check`, so a release build links none of it. `parse`, `parse_suggest` and `help` trust a declaration `check` accepts: given one it rejects they may misbehave or abort. `check` rejects:
- duplicate long, short or read-by names;
- short names that are not one well-formed UTF-8 character, or are a digit, `-`, `.`, `=` or a space; a positional without a value name; `env` or a value name on a switch; a `dflt` without `DEFAULT`;
- two variadic positionals, or an optional positional before a required one (a required `last` after an optional positional is fine: it only takes what follows `--`);
- a `last` that is not the last positional;
- positionals on a program with subcommands; `sub_required` without any subcommand;
- a subcommand name that is empty, `help`, starts with `-` or holds `=` or spaces (the same rule as long names);
- a default that is not of its row's type;
- a repeatable (`multi`) switch; an empty program name;
- the reserved names.

Values are read by name: an argument's long name, else its value name, else its short name. So a positional is read by its value name (`NAME`), and so is a short-only option that has one: `.opt("", "o", "OUTPUT", "")` is read as `m.str("OUTPUT")`, and `m.str("o")` stops the program. A short-only option without a value name (`.opt("", "o", "", "")`, shown as `-o <O>`) is read as `"o"`. Reading a name the declaration does not have stops the program with `argp: mismatch between definition and access: argument 'x' is not defined for 'greet hello'`; use `m.is_defined(name)` to ask first. `m.all` returns the caller's own copy.

After parsing, `m.usage_error(msg)` builds a usage error the program finds itself (a bad combination of values, say) for the command that was parsed: exit 2, the same layout. `argp::help(spec, name, long)` renders the help of `name` (`""` = the program); a name the declaration does not have stops the program.

Builder modifiers (`required`, `multi`, `last`, `global`, `int`, `int64`, `double`, `env`, `default`) apply to the row added last. Called before any row of the command being declared, right after `build` or `sub`, they stop the program: they would otherwise change the previous command's last row.

## What it does

- **Commands**: a program, with or without one level of subcommands. A subcommand can be required (`sub_required`); otherwise, giving none means the program's own action.
- **Options**:
  - switches;
  - options with a value: `--x v`, `--x=v`, `-o v`, `-ov`, `-o=v`, short clusters `-abo v`;
  - required options;
  - repeatable options (`multi`), several in one command.
- **Positionals**:
  - required or optional;
  - a final variadic one (`multi`, zero or more; with `required`, one or more);
  - `last`: only the words after `--`, zero or more or one or more.
- **Global options**: options of the program (switches or with a value) accepted before or after the subcommand. A program option that is not global goes before the subcommand. If it is required, it is checked whichever subcommand is chosen, although the `Usage:` line of that subcommand's error does not list it.
- **Fallbacks**: environment variable (`env`, looked up through the function the caller passes) and default value. Precedence is command line > environment > default; required checks run after both.
- **Typed values**: `int` / `int64` / `double`. A bad value is a usage error naming the argument and the value: `invalid value 'x' for '--n': not an integer`.
- **Help and version**:
  - `-h` (short help) and `--help` (long help: adds `[env: ...]` and `[default: ...]`);
  - `-V` / `--version` (when a version is set);
  - `help [COMMAND]`.
- **Usage errors**: unknown option (named), missing value, unexpected argument, missing required argument, a value given to a switch. All exit 2, with `cli`'s compact report text.
- **Spelling tips**: with `parse_suggest`, `tip: did you mean '--token'?` for unknown long options and subcommands.

## What it does not do

These are the parts of `cli`; a program that needs any of them uses `cli` for its whole command line:
- nested subcommands;
- constraints between arguments (groups, `conflicts_with`, `requires`);
- counted switches (`-vvv`), `--no-x` negations, aliases, hidden arguments;
- a switch read from an environment variable (`cli` parses it as `true` / `false`; `check` rejects `env` on a switch);
- value choices, custom value parsers, `@file` response files;
- help wrapped to the terminal width, or colored;
- shell completion and man / Markdown pages.

## Fixed rules

- **Negative numbers**: a word that is `-` then a digit (or `-.` then a digit) is a value, never an option. `--n -2`, `--n=-2` and a positional `-5` all work, and short names cannot be digits. Any other separate word starting with `-` is not taken as a value (missing value), except for `-` alone.
- **`--`** ends options: every later word is a positional, and goes to the `last` positional if the command has one (even when an earlier positional is still empty, as in `cli`: `NAME -- CMD...` given `-- x` is a missing `<NAME>`).
- **A single-value option given twice** keeps the last value.
- **The first of help, version or an error wins**, met while reading the command line left to right (`--help --bogus` prints help; `--bogus --help` is an error), as in `cli`.
- **Reserved names**: `-h`, `--help`, the subcommand `help`, and, when a version is set, `-V` / `--version`.

## Layout

- `src/argp.pion`: types, the interpreter, help, reading the matches.
- `src/build.pion`: the chained builder.
- `src/check.pion`: the declaration check.
- `src/suggest.pion`: spelling tips.
- Tests:
  - `feature_test.pion`: one probe per feature;
  - `relman_probe_test.pion`: 72 usage probes on the relman-min command line: for the 66 the `cli` 0.3.1 version of the program answers itself, its exit code, stream and text; for the 6 it passes on to the program, the values argp must parse (read through the public calls);
  - `cli_ref_test.pion`: runs `cli` 0.3.1 (a dev-dependency) on the same 72 probes against the same table: the 66 answers byte for byte, the 6 parses by the values `cli` itself read, so a wrong expectation fails;
  - `upstream_test.pion`: cases ported from pico-args, argh and Go `flag`, with the list of those that do not apply;
  - `argp_test.pion`: `check` rules, name lookup, edges.
- `size/`: size probes and budget.
- `bench/`: against pico-args and Go `flag`.
- `wasm_smoke/`, `example/`.
