# Changelog

## 0.3.2

No change of its own: released on the same commit as `vt100` 0.1.4 and the other terminal packages, so a project that takes them from the index gets one copy of each package they share.

## 0.3.1

### Changed
- The token rules come from the new `cli_lex` package (`long_eq` / `long_split`, `short_at`, `short_rest`, `is_negative_number`); the leading-dash classification stays inline in the token loop, pinned to `cli_lex::token_kind` by a test. `size/check_size.py` counts `cli` and `cli_lex` together; `size/app` 48,372 -> 48,308 B (macOS ARM64, `pion@4dccb291`). W1 / W2 / W3 retired instructions −0.05% / +0.09% / +0.01% (noise).

- The compact report of a value given to a switch names the switch as written: `--no-verbose=1` and `--verb=1` (a long alias) give `error: '--no-verbose' does not take a value (got '1')` / `'--verb' ...`; 0.3.0 named the long flag (`'--verbose'`). The clap report (with `help_style`) still names the long flag, as in 0.2.1.

### Fixed
- An invalid UTF-8 byte in a short cluster is U+FFFD (0.3.0 used the byte value as the code point, so `-\xC3` matched a short option `Ã`).
- A value given to a switch (`--json=1`, `--help=x`) is recognized from a mark set by the parser instead of the message text: a `value_parser` message reading `unexpected value for flag` / `unexpected value for '--help'` is reported as an invalid value (compact and clap reports).

### Docs
- `help_style` programs still contain the compact report's code (about 4–5 KB); dropped builder results will be reported by `pionc lint` as `L_UNUSED_RESULT`.

## 0.3.0

### Changed (breaking)
- Error reports: without `Command::help_style`, `CliFailure::message` / `render` print a compact report — one error line that names arguments as the user writes them (`--long`, `-s`, `<NAME>`; never the id), an optional `tip:` (typo suggestion, possible values, available subcommands, `-- --x` in a command with a `last(true)` positional), `Usage:` in the 0.1 help layout and `For more information, try '--help'.`, no color — and `CliFailure::usage` holds the 0.1-layout usage.
- The 0.1-layout usage line (built-in help and error reports) lists required options (`-o <OUTPUT>`) and writes `--` before a `last(true)` positional: `<NAME> -- <COMMAND>...`, `[-- <REST>...]`. `help_style` registers the clap 4.5 layout for built-in help and error reports together; with it, error reports are byte-identical to 0.2.1. Parse results, exit codes and `cli_error_to_string` texts are unchanged (`golden_test.pion`), except the usage line of help text.
- Builder-only fields are `priv`: `Arg::conflicts`, `requires_ids`, `allow_hyphen_values_flag`; `ArgExt`'s alias lists and `requires_if` / `required_if_eq` / `required_unless_present` lists; `CommandExt::groups_list`; the registered handlers; `CompiledCommand`'s internals. `Arg`, `ArgExt`, `CommandExt` and `CompiledCommand` can no longer be built or updated with a struct literal outside the package (0.2.1 let `Arg::{ ..a, xflags: ... }` skip the `num_args` handler silently). `audit/check_private_fields.py` (CI) pins this.

- Builders have value semantics: every builder returns a new value and changes nothing its receiver holds; arrays passed to builders are copied. A builder call whose result is dropped no longer changes the receiver (rebind: `cmd = cmd.arg(a)`). Adding arguments one by one copies the list each time; `Command::args([...])` adds a list in one copy.
- `CliFailure` gained a private field (the clap report registered by `help_style`), so it can no longer be built with a struct literal outside the package.

### Fixed
- Builders appended to arrays shared with their receiver: `let v = base.conflicts_with("b")` (likewise `requires`, `alias`, `short_alias`, `deprecated_alias`, `requires_if`, `required_if_eq`, `required_unless_present`, `ArgGroup::arg(s)`, `Command::group`, `arg(s)`, `subcommand(s)`, `alias(es)`) also changed `base`, so a key reused across subcommands leaked one subcommand's settings into the others. `Command::group` had this defect in 0.2.1 as well.
- With `help_style`, a definition error (`InvalidDefinition`) is reported in the clap layout like every other error, as in 0.2.1.

### Added
- Read accessors returning copies: `Arg::get_conflicts`, `get_requires`, `is_allow_hyphen_values_set`, `get_aliases`, `get_short_aliases`, `get_deprecated_aliases`, `get_requires_if`, `get_required_if`, `get_required_unless`, `Command::get_groups`.
- `size/app` (the argument handling of a real small CLI) in `size/check_size.py`, which now also prints each program's read-only data.

### Changed
- Code size: the clap error report and usage line, subcommand setting inheritance, external subcommands, aliases, positional `allow_hyphen_values`, `conflicts_with` / `requires` checks and deprecated subcommands are registered by their builders; the variadic last positional is recorded in the compiled command instead of a copied `Arg`. `cli` code of `size/app` went from 56,412 to 50,684 bytes on macOS ARM64 and from 61,653 to 54,315 bytes on Linux x86-64; `size/min` from 46,552 to 42,636 and from 49,861 to 44,862; `size/medium` (with `help_style`) grew from 75,456 to 78,892 and from 82,224 to 85,463 (the compact report is linked although `help_style` replaces it). Parse speed is unchanged: W1 / W2 / W3 retired instructions −0.30% / −0.30% / +0.12% (median of 11; run-to-run spread about ±0.2%), with the same or fewer reference-count operations and allocations.
- `Command::check()` findings stay findings: the definitions it reports keep parsing as they do (the 0.2.1 plan to make them definition errors in 0.3 is dropped).

## 0.2.1

### Added
- `Command::try_parse_argv_with(argv, env)` and `Command::parse_from_argv_with(argv, env)`: environment fallbacks through `env : (String) -> Option[String]`, asked only for options absent from the command line.
- `env_keys(cmd)`: every environment variable the command tree reads, sorted, without duplicates.
- `#into CliError::to_string` and `#into CliFailure::to_string` (`message(HelpStyle::plain(0))`).
- `Command::check()` (clap `Command::debug_assert`): reports definitions that parse but not the way they read (index order, positional-only settings on options, `num_args` a positional cannot honor, a repeatable positional that is not the last, a positional after a `last(true)` one, `value_delimiter` on a single value, a global long name hiding a subcommand's negative flag), with their subcommand path; meant for a unit test.
- `CliError::message()`: the error text without the terminal `error: ` lead-in (the findings alone for `Command::check`).
- `try_complete_argv(cmd, argv) -> Option[Result[String, String]]`: dynamic completion that reports definition errors (cobra: `:1` on stdout, message on stderr).
- `size/check_size.py` and `size/{min,medium,full}`: `cli` code-size budget and on-demand feature check (CI).

### Changed
- Code size: optional features are registered as function values by the builders that enable them; parsing, compiling and error rendering were restructured. `cli` code in a two-option program went from 88,872 to 46,552 bytes on macOS ARM64 and from 101,831 to 49,861 bytes on Linux x86-64. Output is byte-identical to 0.2.0 (`golden020_test.pion`).
- The last positional of a command, when it is a `Multi` (or an `Arg` positional with `ArgAction::Append` or an unbounded `num_args`), takes every remaining value, like clap, and its help shows `...`; 0.2.0 took one value unless `.positional()` was also called. Earlier ones still take one value.
- `suggest_closest` / typo suggestions clamp the distance bound (an `Int` maximum overflowed the DP band in 0.2.0); the help layout's wrap decision no longer overflows at very large widths.
- Definition errors from a subcommand name its path (`relman bg start: ...`); root-level messages are unchanged.
- `subcommands_list` filled without `Command::subcommand(s)` is an `InvalidDefinition` error (the subcommand code is linked through the builder). Every other definition 0.2.0 accepted is accepted and parses the same.
- Typo suggestions share one banded optimal-string-alignment DP (same suggestions, same O(n * max_distance) bound).
- `CommandExt` and `ArgExt` gained private fields (the registered handlers): build them with `CommandExt::empty()` / `ArgExt::empty()` or the builders, not with a struct literal.

Inputs whose result changed from 0.2.0 are listed in the README (*Upgrading from 0.2.0*): besides the fixes below, a parent argument's invalid env value no longer preempts a subcommand's help or error, a global shadowed by a given subcommand argument no longer reads its env variable, the last `Multi` positional's help shows `...` and its dynamic completion keeps completing values, and `requires_ids` filled without `Arg::requires` is no longer checked for cycles.

### Fixed (0.2.0 defects)
- Env and default fallbacks run once, after the whole subcommand chain, for globals no level got on the command line. 0.2.0 filled them at the parent first, so with a global written after the subcommand name: an invalid env value of a global switch was an error although `--flag` was given (`app sub --dry` with `APP_DRY=invalid`), and a global `Multi` mixed the env value with the command-line values (`app sub -t cli` with `APP_TAG=from_env` gave `from_env|cli`; `app -t cli sub` gave `cli`). Both positions now give the command-line value. The lookup function is never asked for a variable whose option is on the command line.
- A deprecated argument records its warning when used through its negative flag (`--no-x`) too.

## 0.2.0

### Added
- Typed keys `Flag`, `Counter`, `Opt[T]`, `Multi[T]` with `Command::flag/counter/opt/multi` and `ArgMatches::flag/count/one/all`; parsers `parse_int_value`, `parse_int64_value`, `parse_uint64_value`, `parse_double_value`, `parse_bool_value`, `parse_string_value`.
- Parse-time validation: `Arg::value_parser`, `Arg::range_int64` (CLI, env and default values).
- `ArgMatches::is_defined`, `try_get_string`, `try_get_many`, `warnings`, `external_subcommand`.
- Completion: `Shell::PowerShell`, `Shell::Elvish`; dynamic completion `complete`, `render_completions`, `complete_command`, `complete_argv`, `generate_dynamic_completions`, `Completions`, `Candidate`, `DIRECTIVE_*`; `Arg::value_hint`, `Arg::completion_values`, `ValueHint`.
- Docs: `generate_man`, `generate_man_tree`, `ManOptions`, `generate_markdown`, `generate_markdown_tree`, `Command::example`.
- Help and errors: `HelpStyle`, `Command::help_style`, `render_help_styled`, `render_long_help_styled`, `Command::try_parse_argv`, `CliFailure` (`render`, `message`, `exit_code`, `use_stderr`), `exit_code`.
- clap / cobra parity: `ArgGroup` + `Command::group`, `Arg::requires_if`, `required_if_eq`, `required_unless_present`, `num_args`, `default_missing_value`, `last`, `trailing_var_arg`, `alias`, `short_alias`, `deprecated_alias`, `deprecated`; `Command::allow_external_subcommands`, `env_prefix`, `infer_subcommands`, `infer_long_args`, `deprecated`; `response_file_refs`, `expand_response_files`.
- `CliError::UndefinedId`, `CliError::WrongNumberOfValues`.

### Fixed before release (independent review)
- PowerShell scripts escape the typographic single quotes U+2018..U+201B (they could end a literal and run code); dynamic PowerShell candidates are quoted the same way.
- man pages: `.TH` arguments and every one-line field are kept on one line and escaped (`\`, `"`); no interpolated text can start a roff request. Markdown: help text is escaped as plain text, headings / links / list items stay on one line, code fences grow past backtick runs.
- `num_args(0, _)` without `default_missing_value`: a bare `--opt` is present with no value (clap), not an empty string.
- A `last(true)` positional is no longer filled by a negative number before `--`; prefix inference never matches an empty prefix; `requires_if` / `required_unless_present` accept group ids; `-- name` selects an external subcommand (clap).
- With a hyphen-accepting positional, short clusters holding an unknown short and unknown flag-like option values follow clap; a repeated single-occurrence `num_args` option keeps its last occurrence.
- `env_prefix` shows in styled help, man and Markdown (also for subcommands); Markdown no longer repeats an inherited `-h, --help`.
- Dynamic completion: `--` jumps to the `last` positional, global flags already given are not offered again in subcommands, later values of a `num_args` option keep completing; PowerShell and Elvish honor `DIRECTIVE_FILTER_DIRS`.
- `Opt::num_args` added.

### Changed
- Accessing an undefined id on parsed matches aborts with clap's "mismatch between definition and access" message instead of returning `None`.
- Positionals honor `allow_hyphen_values(true)`.
- New dependency: `unicode_width` (in-repo, pure Pion) for display-width help layout.

## 0.1.0
- Initial release.
