# `cli` — Pure Pion Declarative CLI Parser, Help Formatter, Shell Completion & Doc Generator

Use `cli` for nested subcommands, constraints between arguments, completion or doc generation; for fixed options and one level of subcommands, [`argp`](../argp) parses the same way in about a third of the size; to only split words, [`cli_lex`](../cli_lex).

Pure Pion, zero-`World` (one in-repo dependency, `unicode_width`, for display-width help layout) command-line argument and subcommand parser modeled after Rust [`clap`](https://github.com/clap-rs/clap) (builder API) and Go [`spf13/pflag`](https://github.com/spf13/pflag). Command definitions and matches hold arrays and are not `Send`: build and parse a command on the thread that uses it.

Accepts `args : Array[String]` and an optional environment (`Map[String, String]` or a lookup function such as `fn(k) { env_get(w, k) }`) as pure inputs so CLI behavior is 100% deterministic and testable on both Native and `wasm32`.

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
  - Parse errors render as a compact `error:` / `tip:` / `Usage:` report by default, or in the clap 4.5 layout with `Command::help_style` (see *What's new in 0.3.0*)
- **Shell Completion Scripts**:
  - `generate_completions(cmd, Shell::Bash | Shell::Zsh | Shell::Fish | Shell::PowerShell | Shell::Elvish)` emits completion scripts with subcommands, long/short/negative flags, `possible_values`, and injection-safe escaping of quotes, newlines, colons, brackets, and shell metacharacters
- **Precompiled Hot Path & Safety**:
  - `Command::compile()` pre-validates definitions (duplicate flags/IDs/aliases, `MAX_SUBCOMMAND_DEPTH`, 3-color DFS cycle detection for `requires`) and builds O(1) lookup tables (128-entry ASCII `FixedArray[Int]` for short flags + flat parse-state arrays) for linear O(N) parsing across 50k–100k+ argument batches
- **Dual Target**: Native + `wasm32` (`packages/cli/wasm_smoke`, which also exercises every 0.2 generator and prints byte-identical output in all four build modes).

## What's new in 0.3.1

- **One copy of the token rules.** How a token splits (`--name=value`, `-abc`, `-ovalue` / `-o=value`, code points of a short cluster, negative numbers) now comes from the new package [`cli_lex`](../cli_lex), the lexopt-style lexer for programs that parse arguments by hand; `cli` builds on its token functions. The leading-dash classification stays inline in the parser's token loop (a call per token cost W1 / W2 about 0.3% of their instructions), pinned to `cli_lex::token_kind` by a test.
- A value given to a switch now names the switch as written in the compact report (`'--no-verbose' does not take a value (got '1')`, `'--verb' ...` for a long alias; 0.3.0 named `'--verbose'`). The clap report keeps naming the long flag. Size: `cli` + `cli_lex` code is 64 B smaller than `cli` 0.3.0 in `size/app` (48,308 B on macOS ARM64 with `pion@4dccb291`); `size/check_size.py` counts the two together. Speed: W1 / W2 / W3 retired instructions −0.05% / +0.09% / +0.01% (median of 11, within run-to-run noise; reference-count operations and allocations unchanged).
- **Fixed:** a byte that is not valid UTF-8 in a short cluster is U+FFFD; 0.3.0 took the byte's value as the code point, so `-\xC3` matched a short option `Ã` (U+00C3).
- **Fixed:** the error report recognizes a value given to a switch (`--json=1`, `--help=x`) from a mark the parser sets, not from the message text, so a `value_parser` message that reads `unexpected value for flag` is reported as an invalid value.
- With `help_style`, the compact report's code is still in the binary (it is the default path of `CliFailure::render`, so the linker cannot drop it): about 4–5 KB of code and data in a program that uses `help_style`.


- **Compact error reports by default; `help_style` turns on the clap layout for help and errors together.** Without `Command::help_style`, `CliFailure::message(style)` / `render(style)` print one `error:` line, an optional `tip:`, one `Usage:` line in the 0.1 help layout that built-in `-h` uses, and `For more information, try '--help'.` (when the command has a help flag), with no color. Calling `help_style(...)` registers the clap 4.5 layout for built-in help *and* error reports, which are byte-identical to 0.2.1 (`golden_test.pion` replays 109 failing command lines of five commands and 12 definition errors with `help_style` against the 0.2.1 output). Subcommands inherit it, as before. For `relman-min api` (a required positional missing):

  ```text
  # 0.2.1 (and 0.3.0 with help_style)            # 0.3.0 default
  error: the following required arguments        error: the following required argument was not provided: '<URL>'
  were not provided:
    <url>                                          Usage: relman-min api [OPTIONS] <URL>

  Usage: relman-min api [OPTIONS] <url>          For more information, try '--help'.

  For more information, try '--help'.
  ```

  The compact report names every argument the way the user writes it — `--long`, else `-s`, else `<NAME>` as in the usage line, through the same function the usage line uses — never by its id. Where the error carries the token the user typed (a missing value, an unknown argument, `--help=x`), it shows that token; otherwise the long name is preferred (`the argument '--out' cannot be used with '-f'`, `the argument '--user' requires '--pass' to be present`, `invalid value 'mid' for '--level': not in possible values` with a `tip:` listing them). A missing subcommand reads `error: a subcommand is required` with a `tip:` listing the visible subcommands (the first eight, then `...`); a value given to a switch reads `error: '--loud' does not take a value (got 'yes')`; an unknown option and an extra positional both read `error: unexpected argument '<as typed>'`, with `  tip: did you mean '--name'?` for a typo and, in a command with a `last(true)` positional, `  tip: to pass '--nope' as a value, use '-- --nope'`. Other errors read as `cli_error_to_string(f.error)`. Help and version text (`DisplayHelp`, `DisplayVersion`) are printed verbatim. `CliFailure::usage` follows the report: the 0.1 layout (`relman-min api [OPTIONS] <URL>`) by default, the clap layout with `help_style`.
- **The 0.1-layout usage line lists required options and writes `--` before a `last(true)` positional**, in built-in help and in error reports, as clap does: `relman-min download [OPTIONS] -o <OUTPUT> <URL>`, `relman bg start [OPTIONS] <NAME> -- <COMMAND>...`, `ext [OPTIONS] [-- <REST>...] [COMMAND]` (0.2.1: `[OPTIONS] <URL>`, `<NAME> <COMMAND>...`, `[REST]...`). The Arguments and Options sections are unchanged.
- **Builder-only fields are private.** A builder registers the parse-time handler of its feature, so a field written without the builder would be ignored. Those fields are now `priv` (Pion `E_PRIVATE_FIELD` outside the package): `Arg`'s `conflicts`, `requires_ids` and `allow_hyphen_values_flag`; `ArgExt`'s alias lists and `requires_if` / `required_if_eq` / `required_unless_present` lists; `CommandExt::groups_list`; the registered handlers; and the internals of `CompiledCommand`. A struct with a private field cannot be built or updated with a struct literal outside the package either, so `Arg`, `ArgExt`, `CommandExt` and `CompiledCommand` come only from their builders (`Arg::{ ..a, xflags: ... }`, which silently skipped `num_args` in 0.2.1, no longer compiles). Read them with `Arg::get_conflicts`, `get_requires`, `is_allow_hyphen_values_set`, `get_aliases`, `get_short_aliases`, `get_deprecated_aliases`, `get_requires_if`, `get_required_if`, `get_required_unless` and `Command::get_groups`; these return copies, so changing the returned array does not change the definition. `audit/check_private_fields.py` (CI) checks 18 such writes fail to compile.
- **Builders have value semantics.** Every builder of `Arg`, `ArgExt`, `ArgGroup`, `Command` and the typed keys returns a new value and changes nothing its receiver holds, and arrays passed to a builder are copied; a key reused in several subcommands can be refined per subcommand (`base.conflicts_with("b")` in one, `base.alias("x")` in another) without touching `base`. In 0.2.x, `conflicts_with`, `requires`, aliases, the conditional requirements, `group`, `arg(s)`, `subcommand(s)` and `alias(es)` appended to arrays the receiver shared, so a variant leaked into its base (`v030_value_test.pion` checks every builder). A builder call whose result is dropped therefore no longer changes anything: write `cmd = cmd.arg(a)`, not `cmd.arg(a)`. `pionc lint` will report such a statement as `L_UNUSED_RESULT` (coming: it covers every dropped non-`Unit` expression statement). Adding arguments one at a time copies the list each time (a 4,000-argument command builds in O(n²) copies, about 8 million element copies); `Command::args([...])` adds a list in one copy. `Command` keeps its public fields: none of them depends on a handler, and `subcommands_list` filled without `Command::subcommand(s)` is still an `InvalidDefinition`.
- **More features cost nothing until used.** Besides 0.2.1's list, these are now registered by their builders: the clap error report and usage line (`help_style`), subcommand setting inheritance (`help_style`, `env_prefix`), external subcommands, long / short / deprecated aliases, positional `allow_hyphen_values`, `conflicts_with` / `requires` checks, and deprecated subcommands. The variadic last positional is recorded in the compiled command instead of a copied `Arg`.
- **Size.** `size/app` is the argument handling of a real small CLI (`relman-min`: three subcommands, a global switch, indexed positionals, an env fallback, a `last(true)` tail, `try_parse_argv_with`); `size/check_size.py` pins the `cli` code bytes of all four programs and prints each program's read-only data (whole program: it cannot be attributed to a package):

  | `cli` code bytes, `--release` | 0.2.1 macOS ARM64 | 0.3.0 macOS ARM64 | 0.2.1 Linux x86-64 | 0.3.0 Linux x86-64 |
  | --- | ---: | ---: | ---: | ---: |
  | `size/app` (`relman-min` arguments) | 56,412 | 50,684 (−10.2%) | 61,653 | 54,315 (−11.9%) |
  | `size/min` (two options) | 46,552 | 42,636 (−8.4%) | 49,861 | 44,862 (−10.0%) |
  | `size/medium` (subcommands, env, typed values, `help_style`) | 75,456 | 78,892 (+4.6%) | 82,224 | 85,463 (+3.9%) |
  | `size/full` (medium + completion, man, Markdown) | 131,464 | 134,932 (+2.6%) | 143,065 | 146,449 (+2.4%) |
  | read-only data of `size/app` (whole program) | 7,879 | 8,007 | 8,736 | 8,864 |

  Those numbers are with `AFK-surf/pion@38caa7f`. With `pion@4dccb291` (struct updates copy the base as one block and overwrite only the changed fields) the same 0.3.0 code is `size/app` 48,372 / 50,174, `size/min` 41,544 / 42,926, `size/medium` 74,852 / 78,218 and `size/full` 129,444 / 136,717 bytes (macOS / Linux, −2.6% to −8.5%); `budget.json` pins those plus about 2%.

  The 0.3.0 goal for `size/app` was 41 KB on macOS and 44 KB on Linux; it is 50.7 KB and 54.3 KB. Two later changes cost about 4.7 KB of that and were taken on purpose: error reports that name arguments as the user writes them, list possible values and subcommands, and put required options and `--` in the usage line (about 3.1 KB of code and 0.8 KB of read-only data, linked by every program, also those with `help_style`), and builders with value semantics (about 1.6 KB: every builder now copies the array it extends instead of appending to the one its receiver shares; see below). Before them it was 46.0 KB and 49.4 KB. What `size/app` still holds is behavior every such program gets by default: subcommands (parsing a subcommand chain, global values passed down and back, the built-in `help` subcommand) about 5.5 KB, built-in `-h` help 4.5 KB, typo suggestions 2.7 KB, the error text 1.5 KB, and builders about 7 KB (each `Arg::{ ..self, x }` copies all fields). Table-driven name registration and lazily computed help / version lookups were tried and saved almost nothing: the compiler inlines the shared helpers back. The rest is on the compiler side (struct updates copy every field; element loads through field chains take reference counts). Programs that enable `help_style` keep the clap report and also link the compact one (it is the default path of `CliFailure::render`, so the linker cannot drop it), so they are 2.4–4.6% larger than with 0.2.1 (`size/medium`, `size/full`).
- **Speed** is unchanged: retired instructions of the three workloads below (median of 11 runs, run-to-run spread about ±0.2%), 0.2.1 → 0.3.0: W1 4,259.8 M → 4,247.0 M (−0.30%), W2 82.51 M → 82.27 M (−0.30%), W3 1,132.8 M → 1,134.1 M (+0.12%, within the spread). The deterministic counts agree: reference-count operations and allocations are the same on W1 and W2 and 10k fewer on W3. The usage line's required options and `--` cost nothing unless a command has them.

## What's new in 0.2.1

- **Smaller binaries; unused features cost nothing.** Optional features are registered as function values by the builder that turns them on, so a program that never calls the builder links none of their code: subcommands (`Command::subcommand(s)`), the clap help layout (`Command::help_style`), value checks (`value_parser`, `range_int64`, `Opt::int` & co.), `requires_if` / `required_if_eq` / `required_unless_present`, `num_args` / `default_missing_value`, groups, `infer_*`, `env_prefix`, deprecations and the `requires` cycle check. Completion, man and Markdown were already linked only when called. `size/check_size.py` (run by CI) pins the `cli` code bytes of three programs and checks that each links none of the features it does not enable:

  | `cli` code bytes, `--release` | 0.2.0 macOS ARM64 | 0.2.1 macOS ARM64 | 0.2.0 Linux x86-64 | 0.2.1 Linux x86-64 |
  | --- | ---: | ---: | ---: | ---: |
  | (a) two options, `try_parse_argv` + error report (= `size/min`) | 88,872 | 46,552 (−48%) | 101,831 | 49,861 (−51%) |
  | (b) two subcommands, env fallback, `Int` / `Double` / possible values, global counter, `help_style` | 96,260 | 75,272 (−22%) | 110,044 | 81,851 (−26%) |
  | (c) (b) + 5-shell static and dynamic completion, man, Markdown | 148,668 | 130,980 (−12%) | 167,097 | 142,249 (−15%) |

  The whole (a) binary went from 196,768 to 130,536 bytes on macOS (`__const` 38,455 → 7,167: the 29 KB `unicode_width` table now comes only with `help_style`) and from 197,344 to 105,432 bytes on Linux. `size/medium` and `size/full` are (b) and (c) written with top-level key constants, a range check and the lookup-function entry point.

  The 0.2.1 goal was at most 30 KB of `cli` code for (a) and 45 KB for (b); it is 47 KB and 75 KB. What (a) still holds is all published behavior: parsing (tokens, values, env and default fallbacks, validation, matches) 18.2 KB, definition checks and flag tables 9.4 KB, the clap error report and usage line 7.6 KB, the built-in 0.1-layout help 5.1 KB, builders and accessors 3.9 KB (each `Arg::{ ..self, x }` copies 22 fields), typo suggestions (banded DP) 2.4 KB. The rest of the gap is on the compiler side (reference counting on element loads through field chains, struct-update copies).

  These are lower bounds: a real 9-subcommand program that uses completion, `help_style`, `possible_values`, `range_int64`, custom parsers, env fallbacks, `last` and `global` went from 113.6 to 92.5 KB of `cli` code on macOS ARM64 (−19%) and from 131.0 to 101.4 KB on Linux x86-64 (−23%); the whole binary shrank by 1.8% / 6.0%. The more features a program enables, the closer it gets to the 0.2.0 size, by design: those features now cost only where they are used.

  Built-in help, error reports and parse results are unchanged: `golden020_test.pion` (since 0.3.0 `golden_test.pion`) replays 175 command lines and the default help of five commands, including a real multi-subcommand shape (typed keys shared across subcommands with `index`, several positionals, a `last(true)` tail, global and per-subcommand options), against the exact 0.2.0 output.
- **Environment lookup function.** `Command::try_parse_argv_with(argv, env)` and `Command::parse_from_argv_with(argv, env)` take `env : (String) -> Option[String]` and ask it only for the variables of options that are absent from the command line, so `app.try_parse_argv_with(world_args(w), fn(k) { env_get(w, k) })` replaces a hand-maintained list of variable names. `env_keys(cmd)` lists every variable the command tree reads (explicit `env` names and `env_prefix` names, sorted, without duplicates). The `Map` entry points stay.
- **The last `Multi` positional is variadic.** When it is the command's last positional, `Multi::string("command").index(1).last(true)` takes every value after `--`, like clap's `ArgAction::Append` positionals; `.positional()` is no longer required (and still accepted). The same holds for an `Arg` positional with `ArgAction::Append` or an unbounded `num_args`. An earlier one keeps taking one value, as in 0.2.0.
- **`Command::check()`**, the counterpart of clap's `Command::debug_assert`: it reports definitions that parse, but not the way they read (an `index` that differs from the definition order, positional-only settings on an option, a bounded `num_args` on a positional, a repeatable positional that is not the last, `value_delimiter` on a single-value option), each with its subcommand path. Parsing never calls it, so such a definition does not stop a shipped program: call it in a unit test (see *Wiring it into a program*). Definition errors that `compile` does reject now name the subcommand they come from (`relman bg start: duplicate short flag '-a'`).
- **`try_complete_argv`** reports a definition error during dynamic completion (`Some(Err(message))`): answer `:1` (cobra's `ShellCompDirectiveError`, which makes the generated scripts stop completing) on stdout, the message on stderr, and exit 1. `complete_argv` still answers `:1` alone.
- **`?` on errors.** `CliError` and `CliFailure` have `#into` `to_string` conversions, so `app.try_parse_argv_with(...)?` and `m.get_int("n")?` work in a function returning `Result[_, String]` (as do `toml`, `json`, `yaml`, `semver`, `url` and `time` errors).

## What's new in 0.2

- **Typed keys** (`Flag`, `Counter`, `Opt[T]`, `Multi[T]`): one value defines the argument *and* reads it back, so a misspelled key is an undefined identifier and a key of the wrong kind is a type error — both at compile time (`audit/check_typed_misuse.sh`). `Opt[T]` carries its parser (`Opt::int/int64/uint64/double/bool/string`, `Opt::custom(id, fn)`); the same function validates CLI, env **and default** values at parse time, so reading (`m.one(k)`, `m.all(k)`, `m.flag(k)`, `m.count(k)`) never fails.
- **Definition/access checks**: reading an id the command never defined is now a definition error, as in clap ("Mismatch between definition and access"). `try_get_string` / `try_get_many` return `Err(CliError::UndefinedId(id))`; `is_defined(id)` tests it. See *Migrating from 0.1*.
- **Completion**: PowerShell and Elvish join Bash / Zsh / Fish (`Shell::PowerShell`, `Shell::Elvish`, clap_complete layout). Dynamic completion follows cobra's `__complete` protocol: `complete(cmd, words, cursor)` is a pure function, `complete_command()` is the hidden subcommand, `complete_argv(cmd, argv)` answers a request from `main`, and `generate_dynamic_completions(name, shell)` emits the callback script for all five shells. Every generated script is loaded into the real shell by `audit/run_shells.sh`, including scripts generated from definitions whose help, about and values carry each shell's quote and substitution characters (PowerShell's typographic quotes U+2018..U+201B included).
- **Docs**: `generate_man` / `generate_man_tree` (roff, clap_mangen layout) and `generate_markdown` / `generate_markdown_tree` (cobra doc layout). Every interpolated string is escaped for its context: roff text, one-line roff fields and `.TH` arguments (no text can start a request); Markdown treats help text as plain text (`<`, `>`, `&` escaped; headings, links and list items kept on one line; code fences longer than any backtick run inside).
- **Help and errors**: `HelpStyle::plain(width)` / `HelpStyle::colored(width)` render the clap 4.5 layout (Commands, Arguments, Options), wrapped by display width (`unicode_width`, CJK-safe) and optionally ANSI-styled; `Command::help_style(s)` applies it to built-in `-h` / `--help`. `Command::try_parse_argv` returns `CliFailure` (error + failing subcommand) whose `render(style)` prints clap's `error:` / `tip:` / `Usage:` / `For more information, try '--help'.` format (since 0.3.0 for commands with `help_style`; the default is a compact report); `exit_code(err)` is 2 for usage errors and 0 for help / version.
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

**1. Add a `check()` unit test first.** `Command::check` (clap's `debug_assert`) reports definitions that parse, but not the way they read; parsing never runs it, so a questionable definition shows up in `pionc test` instead of silently at run time. Put the command in a function the test can call:

```pion
test "cli definition" {
  match app().check() {
    Ok(_) => ()
    Err(e) => debug_assert(false, e.message())
  }
}
```

`CliError::message()` is the error without the terminal `error: ` lead-in (for `check()`, one finding per line, each starting with the subcommand path).

**2. Parse in `main`.** `packages/cli/example` builds exactly this program (Native and Wasm32):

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
  match cli::try_complete_argv(app, argv) {
    Some(Ok(out)) => {
      io_print(w, out)
      return 0
    }
    Some(Err(msg)) => {
      io_print(w, ":1\n")
      io_eprintln(w, msg)
      return 1
    }
    None => ()
  }
  match app.try_parse_argv_with(argv, fn(k) { env_get(w, k) }) {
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

## Upgrading from 0.2.1

Every definition 0.2.1 accepts through the builders is accepted and parses the same (`golden_test.pion`: 202 command lines of five commands, with and without env values, give byte-identical matches, exit codes and `cli_error_to_string` texts; the only difference is the usage line of help text, below). What changes:

| What | 0.2.1 | 0.3.0 |
| --- | --- | --- |
| `CliFailure::message` / `render` of a command without `help_style` | clap 4.5 layout (`error:` with styled argument names, `Usage:` in clap layout, `For more information, try '--help'.`) | compact: one error line naming arguments as the user writes them, optional `tip:`, `Usage:` in the 0.1 help layout, `For more information, try '--help'.`; no color |
| `CliFailure::usage` of a command without `help_style` | clap layout (`p [OPTIONS] <input> [output]`) | 0.1 layout, as in built-in help (`p [OPTIONS] <INPUT> [OUTPUT]`) |
| Commands with `help_style` (and their subcommands) | clap layout | unchanged, byte for byte (definition errors included) |
| A builder call whose result is dropped (`cmd.arg(a)` as a statement, `let v = base.conflicts_with("b")` then using `base`) | changed the receiver for `arg(s)`, `subcommand(s)`, `alias(es)`, `conflicts_with`, `requires`, aliases, conditional requirements, `group` | changes nothing: builders return a new value (defect fix; rebind the result) |
| `CliFailure` built with a struct literal outside the package | compiled | `E_PRIVATE_FIELD` (it gained a private field for the registered report); it comes from `try_parse_argv*` |
| Usage line of built-in help (0.1 layout) with a required option or a `last(true)` positional | `Usage: t [OPTIONS] <URL>`, `Usage: t [OPTIONS] <NAME> <COMMAND>...` | `Usage: t [OPTIONS] -o <OUTPUT> <URL>`, `Usage: t [OPTIONS] <NAME> -- <COMMAND>...` (`[-- <REST>...]` when optional) |
| Reading `Arg::conflicts` / `requires_ids` / `allow_hyphen_values_flag`, `ArgExt` alias and `required_*` / `requires_if` lists, `CommandExt::groups_list` | public fields | `E_PRIVATE_FIELD`: use `get_conflicts`, `get_requires`, `is_allow_hyphen_values_set`, `get_aliases`, `get_short_aliases`, `get_deprecated_aliases`, `get_requires_if`, `get_required_if`, `get_required_unless`, `Command::get_groups` (they return copies) |
| `Arg::{ ..a, f: v }` or `ArgExt::{ .. }` / `CommandExt::{ .. }` / `CompiledCommand::{ .. }` outside the package | compiled (and could bypass a handler) | `E_PRIVATE_FIELD`: use the builders |

To keep 0.2.1's error output, call `help_style(HelpStyle::plain(0))` (or the style you already pass to `message`) on the root command.

Questionable definitions (an `index` that differs from the definition order, positional-only settings on an option, ...) keep their meaning and are reported by `Command::check()`; they do not become definition errors. Call `check()` in a unit test (see *Wiring it into a program*).

## Upgrading from 0.2.0

Every definition 0.2.0 accepted is accepted and parses the same, except the undocumented construction forms below; questionable definitions (an `index` that differs from the definition order, positional-only settings on an option, ...) keep their 0.2.0 meaning and are reported by `Command::check()`. These inputs give a different result:

| Input | 0.2.0 | 0.2.1 |
| --- | --- | --- |
| Global switch written after the subcommand name, invalid env value (`app sub --dry`, `APP_DRY=invalid`) | error | accepted: `--dry` wins (defect fix) |
| Global `Multi` written after the subcommand name with an env value (`app sub -t cli`, `APP_TAG=x`) | `x\|cli` | `cli`, the same as `app -t cli sub` (defect fix) |
| A parent argument's env value is invalid and a subcommand fails or asks for help (`app sub --help`, `app sub --bad`) | the parent's env error | the subcommand's help / error (fallbacks run after the subcommand chain) |
| A global shadowed by a subcommand argument with the same id, the subcommand argument given | the parent read the global's env variable | not read |
| Deprecated argument used through its negative flag (`--no-x`) | no warning | deprecation warning |
| Last positional is a `Multi` (or `ArgAction::Append`, or an unbounded `num_args`) given several values | error from the second value on | takes them all; help shows `...`; dynamic completion keeps completing values |
| Definition error inside a subcommand | message without the path | prefixed with the subcommand path |
| Undocumented construction forms (next section) | compiled / parsed | `InvalidDefinition`, a compile error, or no cycle check |

`try_complete_argv` reports definition errors during dynamic completion on stderr (see *Wiring it into a program*); `complete_argv` still answers cobra's error directive `:1` alone.

### Undocumented construction forms that no longer work

The code of optional features is linked through the builders that enable them, so forms that bypassed the builders behave differently:

- `Command::{ ..c, subcommands_list: [...] }` fails with `InvalidDefinition` on every run (the first run or any test shows it): use `c.subcommands([...])` (or `.subcommand(sub)` per subcommand). The error names the command path and this fix.
- `CommandExt::{ ... }` / `ArgExt::{ ... }` struct literals no longer compile (they gained private fields, the registered handlers): use the builders (`Command::group`, `Command::env_prefix`, `Arg::num_args`, `Arg::alias`, ...). Reading their public fields is unchanged in 0.2.1 (0.3.0 makes some of them private: see *Upgrading from 0.2.1*).
- `requires_ids` filled directly (`a.requires_ids.push(id)` or a struct update) instead of `Arg::requires` / `requires_all` still enforced the requirement at parse time in 0.2.1, but `compile` no longer checked those ids for `requires` cycles; since 0.3.0 the field is private and such code does not compile: use `Arg::requires`.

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
python3 packages/cli/audit/check_private_fields.py  # builder-only fields cannot be written outside the package
python3 packages/cli/size/check_size.py  # code-size budget and on-demand features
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

### 0.2.0 → 0.2.1 on the same machine (Pion only)

`bench_compare.py --warmup 2 --rounds 21` (cold start: `--warmup 1 --rounds 9`), both versions built with `pionc build --release` from `AFK-surf/pion@d55096a`; retired instructions from `/usr/bin/time -l` (best of 3). Stdout SHA-256 is identical between versions on every workload.

| Workload | 0.2.0 median (ms) | 0.2.1 median (ms) | Wall time (+ = slower) | Instructions (+ = more) |
| --- | ---: | ---: | ---: | ---: |
| W1 complex CLI × 50k | 288.610 | 301.254 | +4.4% | +5.8% |
| W2 100k-arg batch | 15.354 | 15.401 | +0.3% | +0.5% |
| W3 typo + help × 20k | 69.506 | 66.592 | −4.2% | −11.2% |
| W1 cold (build + parse per op × 50k) | 1015.631 | 978.381 | −3.7% | −5.8% |

Wall times were taken on a loaded shared host and vary by ±20% between runs; the instruction counts are stable to about ±1%.

0.2.1 trades parse speed for size: the parser is split into small functions so that the optional features can be left out, and at each boundary loading an argument from the parse state costs a reference-count increment and decrement that the single 0.2.0 function did not pay (about 100 per W1 parse of six command levels). Calls through a registered handler return an `Int` and leave the error in the parse state, because a function value returning a `Result` allocates on every call.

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
| `index` / `last` / `trailing_var_arg` on an option (has a short or long name) | Panics at build time (debug assert) | n/a | Ignored: the option parses as without them (`Command::check` reports it) | Reported by `Command::check()`; parsing keeps this meaning |
| Positional `index` that differs from the definition order | Orders positionals by index | n/a | Ignored: values go by definition order (`Command::check` reports it) | Reported by `Command::check()`; parsing keeps this meaning |
| `num_args(min, max)` with `max > 1` bounded on a positional | Takes `min..=max` values | n/a | Takes one value (`Command::check` reports it) | Reported by `Command::check()`; parsing keeps this meaning |
| Inherited global long name equal to a subcommand's own negative flag (or the other way round) | Build-time assert (duplicate name) | n/a | The global wins (`Command::check` reports it) | Reported by `Command::check()`; parsing keeps this meaning |
| `value_delimiter` on a single-value `Set` option | Splits the value | n/a | Not split (splitting applies to `Append` / multi-value arguments; `Command::check` reports it) | Reported by `Command::check()`; parsing keeps this meaning |
| `get_double` for `inf` / `-inf` / `infinity` / `NaN` | Accepted (IEEE-754) | Accepted | Aligned with Rust `f64::from_str` (exact IEEE-754 rounding + `inf`/`NaN`) | 0/54 differences vs Rust `str::parse` |

### Honest Benchmark Notes & Scope Boundaries

- **Why Pion is faster on W1–W3**: `CompiledCommand` precompiles the command tree once into O(1) ASCII short-flag `FixedArray[Int]` lookup tables and `Map` indices, and parses into flat per-argument state arrays. Even after removing `Command::clone()` from `clap` (`try_get_matches_from_mut`) and using structured `ContextKind::SuggestedArg`, Pion 0.2.0 remains 5.14x faster on W1 and 5.92x faster on W3 (`run_bench.sh` tables above), and 2.44x faster on W1 cold start (`run_audit.sh bench`).
- **Builder & Typo Complexity**: Builders (`Command::arg`, `subcommand`, `alias`, `Arg::conflicts_with`, `requires`) append in amortized O(1) (16k chained `.arg()` calls take 8.4 ms), and typo suggestions use banded Damerau-Levenshtein DP (`O(n * max_dist)`) with length-difference pruning.
- **Methodology parity notes**:
  - **W1 (`go_pflag`)**: `spf13/pflag` is a flag parser without a built-in subcommand router, so the Go harness uses a thin 5-level subcommand dispatch paired with two `pflag.FlagSet` instances (root + leaf).
  - **W2 (`rust_clap`)**: `clap::ArgAction::Count` stores a saturating `u8` (capped at 255), so to match the exact `30,000` `-v` count across 10,000 `-vvv` tokens, the Rust harness uses `ArgAction::Append` with `num_args(0).default_missing_value("1")` and `args_override_self(true)`.
  - **W3 (2-way)**: `spf13/pflag` does not provide built-in typo suggestions, so W3 compares Pion directly against Rust `clap` (`suggestions` + `help` features enabled).
- **Scope**: `packages/cli` intentionally has zero `World` / OS / TTY dependencies (no ANSI terminal width probing or automatic `std::process::exit`); callers pass `world_args(world)` / env maps explicitly and decide how to print or exit on `DisplayHelp` / `DisplayVersion`.

## Using it together with the other terminal packages

When a project depends on several of `cli`, `ansi`, `table`, `progress`, `prompt` (and `vt100`, `cellbuf`), declare `unicode_width` and `unicode_segment` in its root `pion.toml` as well (`pionc add unicode_width` and `pionc add unicode_segment`): a shared dependency that reaches the project through packages released on different commits is otherwise built and linked once per commit, and the root declaration makes it one copy. These packages are released together on one commit (`scripts/check_index_compat.py` checks it), so taking all of them from the index gives one copy already; the root declaration keeps it so when some of them come from elsewhere.
