# `cli` — Pure Pion Declarative CLI Parser, Help Formatter, Shell Completion & Doc Generator

Pure Pion, zero-`World`, `Send`-safe (one in-repo dependency, `unicode_width`, for display-width help layout) command-line argument and subcommand parser modeled after Rust [`clap`](https://github.com/clap-rs/clap) (builder API) and Go [`spf13/pflag`](https://github.com/spf13/pflag).

Accepts `args : Array[String]` and optional `env : Map[String, String]` as pure data inputs so CLI behavior is 100% deterministic and testable on both Native and `wasm32`.

## Features

- **Full POSIX / GNU Flag Syntax**:
  - Long flags: `--output file`, `--output=file`, `--output=` (empty value)
  - Short flags: `-o file`, `-ofile` (attached), `-o=file` (GNU/`pflag`-style equals)
  - Short boolean clustering (`-abc`), counting (`-vvv`, `ArgAction::Count`), and cluster-ending value flags (`-abofoo`, `-abo foo`, `-abo=foo`)
  - Negative boolean flags (`Arg::new("color").long("color").negative("no-color").action(ArgAction::SetTrue)`) and `ArgAction::SetFalse`
  - Repeatable arguments (`ArgAction::Append`, e.g. `-I a -I b`) with optional `value_delimiter(',')`
  - Single dash `-` treated as positional stdin argument or option value; double dash `--` terminates option parsing completely (everything after `--`, including `--help` and `-x`, is treated as positional)
  - Negative numbers (`-5`, `-10`, `-3.14`) accepted as option values (`-n -5`, `--offset=-10`) and positional arguments without being misparsed as unknown short flags
- **Positionals & Subcommand Trees**:
  - Required, optional, and variadic (`multiple(true)`) positional arguments
  - Arbitrarily nested subcommands (`git remote add origin url`, bounded by `MAX_SUBCOMMAND_DEPTH = 64`)
  - Global flags (`global(true)`) accepted at parent or any descendant subcommand level and propagated bidirectionally across `ArgMatches`
  - Subcommand aliases (`alias` / `aliases`, resolved to canonical name), `default_subcommand`, and `subcommand_required`
- **Constraints, Environment Fallback & Typed Getters**:
  - Strict value precedence: **`CLI > env > default`** (tracked via `value_source(id) -> Option[ValueSource]`)
  - `possible_values` allowlist validation, symmetric `conflicts_with` (triggered only on explicit CLI/env values, never spurious defaults), `requires` dependencies, and `required` enforcement
  - Typed accessors with exact overflow/syntax checks: `get_string`, `get_many`, `get_flag`, `get_count`, `get_int`, `get_int64`, `get_double`, `get_bool`
- **Automatic Help, Version & Typo Suggestions**:
  - Built-in `-h`/`--help` and `-V`/`--version` return structured `Err(CliError::DisplayHelp(String))` / `Err(CliError::DisplayVersion(String))` (never calls `exit()`)
  - Column-aligned compact (`-h`) and detailed (`--help`, showing `long_about`, `long_help`, `[env: ...]`, `[default: ...]`, `[possible values: ...]`) help text; `hide(true)` omits flags/subcommands from help, suggestions, and completions
  - Unknown flags and subcommands compute **Damerau-Levenshtein (OSA)** edit distance (with O(1) length-difference pruning against overlong inputs) and suggest `"did you mean '--output'?"`
- **Shell Completion Scripts**:
  - `generate_completions(cmd, Shell::Bash | Shell::Zsh | Shell::Fish | Shell::PowerShell | Shell::Elvish)` emits completion scripts with subcommands, long/short/negative flags, `possible_values`, and injection-safe escaping of quotes, newlines, colons, brackets, and shell metacharacters
- **Precompiled Hot Path & Safety**:
  - `Command::compile()` pre-validates definitions (duplicate flags/IDs/aliases, `MAX_SUBCOMMAND_DEPTH`, 3-color DFS cycle detection for `requires`) and builds O(1) lookup tables (128-entry ASCII `FixedArray[Int]` for short flags + flat parse-state arrays) for linear O(N) parsing across 50k–100k+ argument batches
- **Dual Target**: Native + `wasm32` (`packages/cli/wasm_smoke`, which also exercises every 0.2 generator and prints byte-identical output in all four build modes).

## What's new in 0.2

- **Typed keys** (`Flag`, `Counter`, `Opt[T]`, `Multi[T]`): one value defines the argument *and* reads it back, so a misspelled key is an undefined identifier and a key of the wrong kind is a type error — both at compile time (`audit/check_typed_misuse.sh`). `Opt[T]` carries its parser (`Opt::int/int64/uint64/double/bool/string`, `Opt::custom(id, fn)`); the same function validates CLI, env **and default** values at parse time, so reading (`m.one(k)`, `m.all(k)`, `m.flag(k)`, `m.count(k)`) never fails.
- **Definition/access checks**: reading an id the command never defined is now a definition error, as in clap ("Mismatch between definition and access"). `try_get_string` / `try_get_many` return `Err(CliError::UndefinedId(id))`; `is_defined(id)` tests it. See *Migrating from 0.1*.
- **Completion**: PowerShell and Elvish join Bash / Zsh / Fish (`Shell::PowerShell`, `Shell::Elvish`, clap_complete layout). Dynamic completion follows cobra's `__complete` protocol: `complete(cmd, words, cursor)` is a pure function, `complete_command()` is the hidden subcommand, `complete_argv(cmd, argv)` answers a request from `main`, and `generate_dynamic_completions(name, shell)` emits the callback script for all five shells. Every generated script is loaded into the real shell by `audit/run_shells.sh`, including scripts generated from definitions whose help, about and values carry each shell's quote and substitution characters (PowerShell's typographic quotes U+2018..U+201B included).
- **Docs**: `generate_man` / `generate_man_tree` (roff, clap_mangen layout) and `generate_markdown` / `generate_markdown_tree` (cobra doc layout). Every interpolated string is escaped for its context: roff text, one-line roff fields and `.TH` arguments (no text can start a request); Markdown treats help text as plain text (`<`, `>`, `&` escaped; headings, links and list items kept on one line; code fences longer than any backtick run inside).
- **Help and errors**: `HelpStyle::plain(width)` / `HelpStyle::colored(width)` render the clap 4.5 layout (Commands, Arguments, Options), wrapped by display width (`unicode_width`, CJK-safe) and optionally ANSI-styled; `Command::help_style(s)` applies it to built-in `-h` / `--help`. `Command::try_parse_argv` returns `CliFailure` (error + failing subcommand) whose `render(style)` prints clap's `error:` / `tip:` / `Usage:` / `For more information, try '--help'.` format; `exit_code(err)` is 2 for usage errors and 0 for help / version.
- **clap parity is measured, not assumed**: `audit/run_diff02.sh` runs 110 option-combination cases (`num_args`, optional values, `allow_hyphen_values`, `--`, `last`, trailing var args, clusters, prefix inference, groups, external subcommands) through this package and through Rust clap 4.5.32; the only differences are the 6 documented divergences in `audit/diff02_expected.txt`.
- **clap / cobra gaps closed**: `ArgGroup` (exclusive, `required`, `together`), `conflicts_with` / `requires` on group ids, `requires_if`, `required_if_eq`, `required_unless_present`, `value_parser`, `range_int64`, `num_args(min, max)`, `default_missing_value`, `last(true)`, `trailing_var_arg`, positional `allow_hyphen_values`, `allow_external_subcommands`, `env_prefix`, hidden `alias` / `short_alias`, `deprecated_alias` / `deprecated` (warnings via `ArgMatches::warnings()`), `infer_subcommands`, `infer_long_args`, and `@file` response files (`response_file_refs` + `expand_response_files`).

### Capability matrix (clap 4.5 / cobra)

| Capability | Status | API |
| --- | --- | --- |
| Mutually exclusive set (`ArgGroup`, `MarkFlagsMutuallyExclusive`) | 0.2 | `ArgGroup::new(id).args([...])`, `Command::group` |
| One required of a set (`ArgGroup::required`, `MarkFlagsOneRequired`) | 0.2 | `ArgGroup::required(true)` |
| All or none (`MarkFlagsRequiredTogether`) | 0.2 | `ArgGroup::together(true)` |
| `conflicts_with` / `requires` (args) | 0.1 | `Arg::conflicts_with`, `Arg::requires` |
| `conflicts_with` / `requires` naming a group | 0.2 | same, with a group id |
| `requires_if`, `required_if_eq`, `required_unless_present` | 0.2 | `Arg::requires_if`, `Arg::required_if_eq`, `Arg::required_unless_present` |
| Custom validator / value parser | 0.2 | `Arg::value_parser`, `Opt::custom` |
| Typed values | 0.2 | `Opt::int` … `Multi::double`, `ArgMatches::one` / `all` |
| Numeric range | 0.2 | `Arg::range_int64` |
| Values per occurrence (`num_args`) | 0.2 | `Arg::num_args(min, max)` |
| Optional value (`default_missing_value`) | 0.2 | `Arg::default_missing_value` |
| `last(true)` / trailing var arg | 0.2 | `Arg::last`, `Arg::trailing_var_arg` |
| `allow_hyphen_values` | 0.1 options, 0.2 positionals | `Arg::allow_hyphen_values` |
| External subcommands (git style) | 0.2 | `Command::allow_external_subcommands`, `ArgMatches::external_subcommand` |
| Per-arg env fallback | 0.1 | `Arg::env` |
| Env prefix (viper `SetEnvPrefix` + `AutomaticEnv`) | 0.2 | `Command::env_prefix` |
| Aliases, deprecated aliases / flags / commands | 0.2 | `Arg::alias`, `Arg::short_alias`, `Arg::deprecated_alias`, `Arg::deprecated`, `Command::deprecated` |
| `@file` response files | 0.2 | `response_file_refs`, `expand_response_files` |
| Subcommand / long-flag prefix matching | 0.2 | `Command::infer_subcommands`, `Command::infer_long_args` |
| Typo suggestions, `help` subcommand, hidden, global args | 0.1 | — |
| Error on a repeated single-value flag (clap default) | not done (0.1 keeps last-wins) | see *Semantic Divergences* |
| Negative numbers need `allow_negative_numbers` (clap) | not done (0.1 accepts them) | see *Semantic Divergences* |

## Wiring it into a program

`packages/cli/example` builds exactly this program (Native and Wasm32):

```pion
import "cli"

///|
pub fn main(w : World) -> Int {
  let verbose = cli::Counter::new("verbose").short('v').long("verbose").global(true)
  let name = cli::Opt::string("name").required(true).help("Who to greet")
  let times = cli::Opt::int("times").short('n').long("times").default_value("1")
  let app = cli::Command::new("greet")
  .version("0.1.0")
  .help_style(cli::HelpStyle::plain(100))
  .counter(verbose)
  .subcommand(cli::Command::new("hello").about("Greet someone").opt(name).opt(times))
  .subcommand(cli::complete_command())
  let argv = world_args(w)
  match cli::complete_argv(app, argv) {
    Some(out) => {
      io_print(w, out)
      return 0
    }
    None => ()
  }
  match app.try_parse_argv(argv, Map::new()) {
    Err(f) => {
      if f.use_stderr() {
        io_eprintln(w, f.message(cli::HelpStyle::plain(100)))
      } else {
        io_println(w, f.message(cli::HelpStyle::plain(100)))
      }
      f.exit_code()
    }
    Ok(m) =>
    match m.subcommand() {
      Some(("hello", sub)) => {
        let excl = if m.count(verbose) > 0 { "!" } else { "." }
        let mut i = 0
        while i < sub.one(times).unwrap_or(1) {
          io_println(w, "hello, " + sub.one(name).unwrap_or("") + excl)
          i = i + 1
        }
        0
      }
      _ => {
        io_print(w, app.render_help_styled(cli::HelpStyle::plain(100)))
        2
      }
    }
  }
}
```

`greet hello Ann -n 2 -v` prints two greetings and exits 0; `greet -V` / `greet --help` print to stdout and exit 0; `greet hello` prints a clap-style error to stderr and exits 2. For shell completion, print `cli::generate_dynamic_completions("greet", shell)` once (for example from a `completions <shell>` subcommand) and source it; the script calls back into `greet __complete ...`, which `complete_argv` answers.

## Migrating from 0.1

- **Undefined ids now abort.** On matches produced by `parse`, `get_string` / `get_many` / `get_count` / `get_flag` / `contains_id` / `value_source` (and the typed `get_int` etc.) panic with `cli: mismatch between definition and access: argument id '<id>' is not defined` when the id was never defined on that (sub)command. 0.1 silently returned `None` / `0` / `false`, which hid typos. Use the typed keys, or `try_get_string` / `try_get_many` / `is_defined` where an id may legitimately be absent. `ArgMatches::empty()` has no definitions and keeps the 0.1 behavior.
- **New enum variants.** `Shell` gained `PowerShell` and `Elvish`; `CliError` gained `UndefinedId(String)` and `WrongNumberOfValues(String, Int, Int)`. An exhaustive `match` without a `_` arm needs the new arms.
- **Positionals with `allow_hyphen_values(true)`** now accept unknown `-x` / `--x` tokens as values (clap semantics); 0.1 ignored the setting on positionals.
- Everything else is source compatible: the 0.1 builder, `parse*`, `render_help` / `render_long_help` output and `cli_error_to_string` wording are unchanged.

## Quick Start

```pion
import "cli"

let app = cli::Command::new("demo")
  .version("1.0.0")
  .about("Example CLI")
  .arg(cli::Arg::new("verbose").short('v').long("verbose").action(cli::ArgAction::Count).global(true))
  .arg(cli::Arg::new("output").short('o').long("output").env("DEMO_OUT").default_value("out.txt"))
  .subcommand(
    cli::Command::new("run")
      .about("Run workload")
      .arg(cli::Arg::new("target").required(true)),
  )

match app.parse(["-vv", "run", "job-1"]) {
  Ok(m) => {
    let v = m.get_count("verbose") // 2
    let sub = m.subcommand_matches("run")
    ...
  }
  Err(cli::CliError::DisplayHelp(txt)) => ...
  Err(cli::CliError::DisplayVersion(ver)) => ...
  Err(err) => ... // cli::cli_error_to_string(err)
}
```

## Verification

```sh
pionc fmt --check packages/cli
pionc check --json packages/cli
pionc test --json packages/cli
sh packages/cli/audit/run_shells.sh          # load generated scripts into bash, zsh, fish, pwsh, elvish
sh packages/cli/audit/check_typed_misuse.sh  # typed-key misuse is a compile error; undefined ids abort
sh packages/cli/audit/run_diff02.sh          # 0.2 option combinations vs Rust clap 4.5.32 (needs cargo)
pionc build -o /private/tmp/cli-smoke/smoke_debug packages/cli/wasm_smoke
pionc build --release -o /private/tmp/cli-smoke/smoke_release packages/cli/wasm_smoke
pionc build --target wasm32 -o /private/tmp/cli-smoke/smoke_debug.wasm packages/cli/wasm_smoke
pionc build --target wasm32 --release -o /private/tmp/cli-smoke/smoke_release.wasm packages/cli/wasm_smoke
node "$HOME/.pion/share/pion/pion_wasm_rt.mjs" /private/tmp/cli-smoke/smoke_debug.wasm
node "$HOME/.pion/share/pion/pion_wasm_rt.mjs" /private/tmp/cli-smoke/smoke_release.wasm
```

## Head-to-Head Benchmarks (`Darwin arm64`, `--warmup 1 --rounds 5`)

Measured via `sh packages/cli/bench/run_bench.sh` using `scripts/bench_compare.py` (strictly interleaved rounds, mandatory byte-identical stdout SHA-256 verification across all implementations). Re-run for 0.2.0 on 2026-12-10 with `pionc` from `AFK-surf/pion@6d396f1`, cargo 1.100.1 and Go 1.27.3 on a shared host (load average 7–11 on 18 cores during the runs).

- **Pion**: `packages/cli` 0.2.0 (`pionc build --release`, precompiled `CompiledCommand`)
- **Rust**: `clap = "=4.5.32"` (`features = ["suggestions", "usage", "help", "error-context"]`, `cargo build --release`, using `try_get_matches_from_mut(&mut cmd)` with zero per-parse `Command::clone()` and structured `ContextKind::SuggestedArg` matching)
- **Go**: `github.com/spf13/pflag v1.0.6` (`go build`)

### W1: Complex CLI (30 Options + 5-Level Subcommand) × 50,000 Parses

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 163.891 | 160.962 | 166.064 | 3277.82 | 2.20 MiB | 5.14x |
| `rust_clap` | 841.633 | 834.939 | 867.350 | 16832.66 | 3.25 MiB | 1.00x (baseline) |
| `go_pflag` | 201.497 | 194.599 | 202.902 | 4029.94 | 12.62 MiB | 4.18x |

_SHA-256 verified identical across all implementations and rounds: `77494c5de5dede8eafd6b0d39b6df2500dea64184b2685fb02b72be7c4ddeb36`._

### W2: 100k-Arg Batch (Short Clustering + Repeated Append + `--` Terminator)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 8.896 | 8.686 | 9.390 | 88.96 | 5.47 MiB | 3.47x |
| `rust_clap` | 30.847 | 30.336 | 34.007 | 308.47 | 45.89 MiB | 1.00x (baseline) |
| `go_pflag` | 9.707 | 9.161 | 10.017 | 97.07 | 10.45 MiB | 3.18x |

_SHA-256 verified identical across all implementations and rounds: `b83a9179ea608dbf1a8cfaab9274634be69bc0249e0da4a65b327edb524699c9`._

### W3: Typo Suggestion + Help Rendering (20,000 ops, Pion vs Rust `clap`)

| Implementation | Median (ms) | Min (ms) | P95 (ms) | ns/op | Peak RSS | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `pion` | 51.241 | 50.887 | 51.735 | 2562.06 | 2.16 MiB | 5.92x |
| `rust_clap` | 303.399 | 302.635 | 325.149 | 15169.94 | 3.41 MiB | 1.00x (baseline) |

_SHA-256 verified identical across all implementations and rounds: `27bb597df1373cec45fce02623cc473dd3417a75b082e219db750b1b25dd96e4`._

### 0.1.0 → 0.2.0 on the same machine (Pion only)

`bench_compare.py --warmup 2 --rounds 21` (cold start: `--warmup 1 --rounds 9`), both versions built with `pionc build --release` from `AFK-surf/pion@6d396f1`. Retired instructions come from `/usr/bin/time -l` and are stable to ±0.3% across repeats, unlike wall time on the shared host.

| Workload | 0.1.0 median (ms) | 0.2.0 median (ms) | Wall time (+ = slower) | Instructions (+ = more) |
| --- | ---: | ---: | ---: | ---: |
| W1 complex CLI × 50k | 168.594 | 174.200 | +3.3% | +3.7% |
| W2 100k-arg batch | 10.159 | 10.747 | +5.8% | +3.2% |
| W3 typo + help × 20k | 53.443 | 53.583 | +0.3% | +0.2% |
| W1 cold (build + parse per op × 50k) | 704.664 | 738.034 | +4.7% | +6.9% |

Stdout SHA-256 is identical between versions on every workload. The cost comes from (a) larger `Arg` / `ArgMatches` / `CompiledCommand` values (the stub-only Red commit, with no new logic, already cost +1.8% instructions on W1; every `Arg` builder copy now carries two more words, which is most of the cold-start cost), (b) the clap-style definition check on accessor misses (+0.3%), and (c) branch checks for the new settings in the token loop. 0.2 keeps rarely used settings in optional extension blocks, compiles commands without allocating empty ones, and runs the new per-argument checks in a separate loop only when a command uses them. Two earlier drafts were measurably worse and were reworked: calling those checks inside the validation loop cost +11.9% instructions on W1, and allocating empty extension blocks while compiling cost +27% on cold start.

### Cold-Start & Adversarial Complexity Benchmarks (`run_audit.sh bench`, `--warmup 1 --rounds 5`, SHA-256 gated)

| Workload | Pion 0.2.0 | Rust `clap` (fair) | Speedup (vs `rust_clap`) |
| --- | ---: | ---: | ---: |
| W1 cold (build + parse × 50k) | 706.580 ms | 1727.509 ms | **2.44x** |
| ADV 16k chained `.arg()` | 8.410 ms | 9.081 ms | **1.08x** |
| ADV 16k chained `.subcommand()` | 7.522 ms | 8.998 ms | **1.20x** |
| ADV 16k `.args(list)` + parse | 10.279 ms | 10.738 ms | **1.04x** |
| ADV 3k options × 1k typos | 194.483 ms | 1212.328 ms | **6.23x** |
| ADV 1 MB unknown flag | 13.680 ms | 126.341 ms | **9.24x** |
| ADV 4 KB-name typo suggestion | 9.962 ms | 167.776 ms | **16.84x** |

### Semantic Divergences from `clap 4.5.32`

| Behaviour | `clap 4.5.32` | `pflag 1.0.6` | Pion `cli` | Rationale |
| --- | --- | --- | --- | --- |
| Negative numeric literals (`-3`, `-3.14`, `-1e5`, `-.5`) as positionals or option values | Error (requires `allow_negative_numbers`) | Error | Accepted by default when first char is not a defined short flag | Intentional ergonomics & backwards compatibility with existing `cli` suite |
| Repeated single-value option (`-o a -o b`, also `num_args` options: `--pair a b --pair c d` keeps `c d`) or `SetTrue` (`-ff`) | Error (`cannot be used multiple times`) | Last wins | Last wins | Intentional `pflag`/GNU convention & backwards compatibility |
| Global `ArgAction::Count` across levels (`-v run -v`) | Overwritten to `1` per level | n/a | Accumulates across levels (`2`) | Strictly more consistent for nested global verbosity flags |
| Subcommand nesting depth | Unbounded (1,000+ levels) | n/a | Bounded by `MAX_SUBCOMMAND_DEPTH = 64` (`InvalidDefinition`) | Explicit stack-safety guard against deeply nested DoS trees |
| `SetTrue` inline `=VALUE` & env bools | Error on `=VALUE`; env accepts `true`/`false` only | `=true/1` ok | Aligned with `clap`: rejects `=VALUE`, env accepts `true`/`false` only | Prevents silent/ambiguous flag values |
| `get_double` for `inf` / `-inf` / `infinity` / `NaN` | Accepted (IEEE-754) | Accepted | Aligned with Rust `f64::from_str` (exact IEEE-754 rounding + `inf`/`NaN`) | 0/54 differences vs Rust `str::parse` |

### Honest Benchmark Notes & Scope Boundaries

- **Why Pion is faster on W1–W3**: `CompiledCommand` precompiles the command tree once into O(1) ASCII short-flag `FixedArray[Int]` lookup tables and `Map` indices, and parses into flat per-argument state arrays. Even after removing `Command::clone()` from `clap` (`try_get_matches_from_mut`) and using structured `ContextKind::SuggestedArg`, Pion 0.2.0 remains 5.14x faster on W1 and 5.92x faster on W3 (`run_bench.sh` tables above), and 2.44x faster on W1 cold start (`run_audit.sh bench`).
- **Builder & Typo Complexity**: Builders (`Command::arg`, `subcommand`, `alias`, `Arg::conflicts_with`, `requires`) append in amortized O(1) (16k chained `.arg()` calls take 8.4 ms), and typo suggestions use banded Damerau-Levenshtein DP (`O(n * max_dist)`) with length-difference pruning.
- **Methodology parity notes**:
  - **W1 (`go_pflag`)**: `spf13/pflag` is a flag parser without a built-in subcommand router, so the Go harness uses a thin 5-level subcommand dispatch paired with two `pflag.FlagSet` instances (root + leaf).
  - **W2 (`rust_clap`)**: `clap::ArgAction::Count` stores a saturating `u8` (capped at 255), so to match the exact `30,000` `-v` count across 10,000 `-vvv` tokens, the Rust harness uses `ArgAction::Append` with `num_args(0).default_missing_value("1")` and `args_override_self(true)`.
  - **W3 (2-way)**: `spf13/pflag` does not provide built-in typo suggestions, so W3 compares Pion directly against Rust `clap` (`suggestions` + `help` features enabled).
- **Scope**: `packages/cli` intentionally has zero `World` / OS / TTY dependencies (no ANSI terminal width probing or automatic `std::process::exit`); callers pass `world_args(world)` / env maps explicitly and decide how to print or exit on `DisplayHelp` / `DisplayVersion`.
