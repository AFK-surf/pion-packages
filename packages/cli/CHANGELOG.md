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

### Changed
- Accessing an undefined id on parsed matches aborts with clap's "mismatch between definition and access" message instead of returning `None`.
- Positionals honor `allow_hyphen_values(true)`.
- New dependency: `unicode_width` (in-repo, pure Pion) for display-width help layout.

## 0.1.0
- Initial release.
