# Changelog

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
