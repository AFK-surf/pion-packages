# Changelog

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
