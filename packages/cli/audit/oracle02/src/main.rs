//! Rust `clap =4.5.32` oracle for the 0.2 option combinations (`audit/run_diff02.sh`).
//! Prints the same canonical lines as `audit/probe02` (Pion).
use clap::error::ErrorKind;
use clap::parser::ValueSource;
use clap::{Arg, ArgAction, ArgGroup, ArgMatches, Command};
use std::fs;

fn spec(name: &str) -> Command {
    match name {
        "nargs" => Command::new("app")
            .arg(Arg::new("items").long("items").num_args(1..=3).allow_hyphen_values(true))
            .arg(Arg::new("color").long("color").num_args(0..=1).default_missing_value("always"))
            .arg(Arg::new("opt").long("opt").num_args(0..=1))
            .arg(Arg::new("pair").long("pair").num_args(2))
            .arg(Arg::new("x").long("x").num_args(2..=3).value_delimiter(','))
            .arg(Arg::new("v").short('v').action(ArgAction::SetTrue))
            .arg(Arg::new("pos"))
            .arg(Arg::new("rest").num_args(1..).last(true)),
        "trail" => Command::new("app")
            .arg(Arg::new("o").short('o'))
            .arg(Arg::new("cmd").num_args(1..).trailing_var_arg(true).allow_hyphen_values(true)),
        "infer" => Command::new("app")
            .infer_subcommands(true)
            .infer_long_args(true)
            .arg(Arg::new("test").long("test").action(ArgAction::SetTrue))
            .arg(Arg::new("temp").long("temp").action(ArgAction::SetTrue))
            .arg(Arg::new("out").long("output"))
            .subcommand(Command::new("test"))
            .subcommand(Command::new("temp"))
            .subcommand(Command::new("testa"))
            .subcommand(Command::new("build").alias("bd")),
        "groups" => Command::new("app")
            .arg(Arg::new("mode").long("mode").requires_if("tls", "auth"))
            .arg(Arg::new("cert").long("cert"))
            .arg(Arg::new("token").long("token"))
            .arg(Arg::new("file").long("file").required_unless_present("auth"))
            .group(ArgGroup::new("auth").args(["cert", "token"]).multiple(true)),
        "ext" => Command::new("app")
            .allow_external_subcommands(true)
            .arg(Arg::new("v").short('v').action(ArgAction::SetTrue))
            .subcommand(Command::new("known").arg(Arg::new("k").long("k"))),
        "last" => Command::new("app")
            .arg(Arg::new("v").short('v').action(ArgAction::SetTrue))
            .arg(Arg::new("rest").num_args(1..).last(true)),
        "short" => Command::new("app")
            .arg(Arg::new("p").short('p').num_args(2))
            .arg(Arg::new("q").short('q').num_args(0..=1).default_missing_value("dq"))
            .arg(Arg::new("f").short('f').action(ArgAction::SetTrue))
            .arg(Arg::new("pos")),
        _ => panic!("unknown spec {name}"),
    }
}

fn ids(name: &str) -> &'static [&'static str] {
    match name {
        "nargs" => &["items", "color", "opt", "pair", "x", "v:F", "pos", "rest"],
        "trail" => &["o", "cmd"],
        "infer" => &["test:F", "temp:F", "out"],
        "groups" => &["mode", "cert", "token", "file"],
        "ext" => &["v:F"],
        "last" => &["v:F", "rest"],
        "short" => &["p", "q", "f:F", "pos"],
        _ => &[],
    }
}

fn write_matches(out: &mut String, spec: &str, m: &ArgMatches) {
    for id in ids(spec) {
        if let Some(f) = id.strip_suffix(":F") {
            out.push_str(&format!(" {}={}", f, m.get_flag(f)));
        } else if let Some(vs) = m.get_raw(id) {
            let vals: Vec<String> = vs.map(|v| format!("{:?}", v.to_string_lossy())).collect();
            let src = match m.value_source(id) {
                Some(ValueSource::CommandLine) => "cli",
                Some(ValueSource::EnvVariable) => "env",
                Some(ValueSource::DefaultValue) => "default",
                _ => "?",
            };
            out.push_str(&format!(" {}=[{}]@{}", id, vals.join("|"), src));
        }
    }
    if let Some((name, sm)) = m.subcommand() {
        out.push_str(&format!(" sub={}", name));
        if spec == "ext" && name != "known" {
            let rest: Vec<String> = sm
                .get_raw("")
                .map(|vs| vs.map(|v| format!("{:?}", v.to_string_lossy())).collect())
                .unwrap_or_default();
            out.push_str(&format!(" ext=[{}]", rest.join("|")));
        } else if spec == "ext" {
            if let Some(k) = sm.get_one::<String>("k") {
                out.push_str(&format!(" k={}", k));
            }
        }
    }
}

fn kind(e: &clap::Error) -> &'static str {
    match e.kind() {
        ErrorKind::UnknownArgument => "unknown_argument",
        ErrorKind::InvalidSubcommand => "invalid_subcommand",
        ErrorKind::InvalidValue | ErrorKind::NoEquals | ErrorKind::ValueValidation | ErrorKind::TooManyValues
        | ErrorKind::TooFewValues | ErrorKind::WrongNumberOfValues => "invalid_value",
        ErrorKind::ArgumentConflict => "argument_conflict",
        ErrorKind::MissingRequiredArgument => "missing_required",
        ErrorKind::MissingSubcommand => "missing_subcommand",
        _ => "other",
    }
}

fn main() {
    let path = std::env::args().nth(1).expect("cases file");
    let content = fs::read_to_string(path).unwrap();
    let mut out = String::new();
    for line in content.lines() {
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let f: Vec<&str> = line.split('\t').collect();
        let mut argv: Vec<String> = vec!["app".into()];
        for a in &f[1..] {
            argv.push(if *a == "<empty>" { String::new() } else { a.to_string() });
        }
        out.push_str(&f[1..].join(" "));
        out.push_str(" => ");
        match spec(f[0]).try_get_matches_from(argv) {
            Ok(m) => {
                out.push_str("OK");
                write_matches(&mut out, f[0], &m);
            }
            Err(e) => out.push_str(&format!("ERR {}", kind(&e))),
        }
        out.push('\n');
    }
    print!("{out}");
}
