# Changelog

## 0.1.0

First release: a small command-line parser for programs with fixed options and at most one level of subcommands.

### Features
- **Declaration as data.** Write it with the chained builder `argp::build`, or as `Spec` / `Cmd` / `Arg` literals. One interpreter, `parse`, returns `Matches` or an `Exit { code, text, to_stdout }`.
- **Parsing.**
  - switches and options with a value, in every long / short form, with short clusters;
  - required and repeatable options;
  - positionals: required, optional, variadic (zero or more / one or more), and `last` (only after `--`);
  - global options of the program;
  - environment and default fallbacks (command line > environment > default; required checks after both);
  - `Int` / `Int64` / `Double` values;
  - negative numbers as values.
- **Help and errors.**
  - `-h` / `--help` (short / long), `-V` / `--version`, `help [COMMAND]`;
  - `cli`'s compact usage errors (exit 2);
  - `parse_suggest` adds `did you mean` tips.
- **Declaration check.** `check(spec)` checks a declaration against argp's rules and names the row and the rule it breaks: duplicate names, short-name form (one well-formed UTF-8 character, not a digit, `-`, `.`, `=` or a space), long and subcommand names outside one naming rule (no leading `-`, no `=`, no spaces), positional order, `last` / `GLOBAL` / type / default placement, `env` or a value name on a switch, a `dflt` without `DEFAULT`, a positional without a value name, positionals next to subcommands, `sub_required` without subcommands, reserved names. It is meant for a unit test; `parse` does not call it, and the other entry points trust what it accepts.
- **Reading values.** Values are read by name (`flag`, `str`, `all`, `int`, `int64`, `double`); `all` returns the caller's own copy. Reading an undeclared name stops the program with a message naming it; `is_defined` asks first. `Matches::usage_error` reports an error found after parsing; `help` takes a command by name. Builder modifiers called before any row of their command stop the program.

### Measured
On `relman-min` (AFK-surf/pion `examples/relman-min`, Linux x86-64, `pionc` of `d893237b`):
- +21,088 B over hand-written parsing (`cli` 0.3.1: +60,048 B);
- 72 usage probes against the `cli` 0.3.1 version of the program: the same exit code, stream and text on the 66 it answers itself (stderr included with `parse_suggest`), the expected values on the 6 it passes on;
- 8 more options: +1,664 B in all (208 B each on average; the first alone +256 B); 4 more subcommands: +2,816 B (704 B on average; the first alone +1,280 B);
- +64 B for importing it without calling it.
