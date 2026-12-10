#!/usr/bin/env python3
"""Definition fields that only builders may set (zero dependencies, Python 3.8+).

`cli` registers the parse-time handler of a feature when its builder turns it on, so a field
written without the builder would be ignored at parse time. Those fields are `priv`, which also
makes `Arg`, `ArgExt`, `CommandExt` and `CompiledCommand` impossible to build or update with a
struct literal outside the package. Every case below must fail `pionc check` with
`E_PRIVATE_FIELD`; the last ones must compile.

    PIONC=/path/to/pionc python3 packages/cli/audit/check_private_fields.py
"""
import json
import os
import subprocess
import sys
import tempfile

CLI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

REJECT = [
    ("Arg update: conflicts", 'let a = cli::Arg::{ ..cli::Arg::new("x"), conflicts: ["y"] }'),
    ("Arg update: requires_ids", 'let a = cli::Arg::{ ..cli::Arg::new("x"), requires_ids: ["y"] }'),
    ("Arg update: allow_hyphen_values_flag", 'let a = cli::Arg::{ ..cli::Arg::new("x"), allow_hyphen_values_flag: true }'),
    ("Arg update: xflags (num_args without its handler)", 'let a = cli::Arg::{ ..cli::Arg::new("x"), xflags: cli::ARG_NUM_ARGS }'),
    ("Arg update: ext", 'let a = cli::Arg::{ ..cli::Arg::new("x"), ext: Some(cli::ArgExt::empty()) }'),
    ("Arg push: conflicts", 'cli::Arg::new("x").conflicts.push("y")'),
    ("Arg push: requires_ids", 'cli::Arg::new("x").requires_ids.push("y")'),
    ("ArgExt update: num_min", 'let x = cli::ArgExt::{ ..cli::ArgExt::empty(), num_min: 0 }'),
    ("ArgExt push: long_aliases", 'cli::ArgExt::empty().long_aliases.push("q")'),
    ("ArgExt push: short_aliases", "cli::ArgExt::empty().short_aliases.push('q')"),
    ("ArgExt push: deprecated_aliases", 'cli::ArgExt::empty().deprecated_aliases.push(("q", "n"))'),
    ("ArgExt push: requires_if_list", 'cli::ArgExt::empty().requires_if_list.push(("v", "y"))'),
    ("ArgExt push: required_if_list", 'cli::ArgExt::empty().required_if_list.push(("y", "v"))'),
    ("ArgExt push: required_unless_list", 'cli::ArgExt::empty().required_unless_list.push("y")'),
    ("CommandExt update: external_flag", 'let x = cli::CommandExt::{ ..cli::CommandExt::empty(), external_flag: true }'),
    ("CommandExt update: env_prefix_str", 'let x = cli::CommandExt::{ ..cli::CommandExt::empty(), env_prefix_str: Some("APP") }'),
    ("CommandExt push: groups_list", 'cli::CommandExt::empty().groups_list.push(cli::ArgGroup::new("g"))'),
    ("CompiledCommand update", 'match cli::Command::new("x").compile() {\n    Ok(cc) => {\n      let d = cli::CompiledCommand::{ ..cc, positionals: [] }\n    }\n    Err(_) => ()\n  }'),
]

ACCEPT = [
    ("read public fields and accessors", 'let a = cli::Arg::new("x").long("x").conflicts_with("y").alias("z")\n  let n = a.id.length() + a.xflags + a.get_conflicts().length() + a.get_aliases().length()\n  let c = cli::Command::new("p").arg(a)\n  let m = c.args_list.length() + c.get_groups().length() + n'),
    ("Command update keeps working", 'let c = cli::Command::{ ..cli::Command::new("p"), about_str: "About" }'),
]


def check(pionc, tmp, i, body):
    d = os.path.join(tmp, "case%d" % i)
    os.makedirs(os.path.join(d, "src"))
    with open(os.path.join(d, "pion.toml"), "w") as f:
        f.write('[package]\nname = "case%d"\nversion = "0.1.0"\n\n[dependencies]\ncli = { path = "%s" }\n' % (i, CLI))
    with open(os.path.join(d, "src", "main.pion"), "w") as f:
        f.write('import "cli"\n\npub fn main(w : World) -> Int {\n  %s\n  0\n}\n' % body)
    out = subprocess.run([pionc, "check", "--json", d], stdout=subprocess.PIPE).stdout
    return json.loads(out)


def main():
    pionc = os.environ.get("PIONC", "pionc")
    fails = []
    with tempfile.TemporaryDirectory() as tmp:
        i = 0
        for name, body in REJECT:
            i += 1
            r = check(pionc, tmp, i, body)
            codes = sorted(set(x["code"] for x in r["diagnostics"]))
            ok = not r["ok"] and codes == ["E_PRIVATE_FIELD"]
            print("%-4s rejected  %-52s %s" % ("ok" if ok else "FAIL", name, ",".join(codes) or "compiled"))
            if not ok:
                fails.append(name)
        for name, body in ACCEPT:
            i += 1
            r = check(pionc, tmp, i, body)
            print("%-4s compiles  %-52s %s" % ("ok" if r["ok"] else "FAIL", name,
                                              "" if r["ok"] else r["diagnostics"][0]["message"]))
            if not r["ok"]:
                fails.append(name)
    for f in fails:
        print("FAIL " + f)
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
