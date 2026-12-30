use std::{
    env, fs,
    hint::black_box,
    io::{self, Write},
};
use unicode_general_category::get_general_category;
use unicode_script::UnicodeScript;

fn fold_alias(alias: &str) -> u64 {
    let bytes = alias.as_bytes();
    u64::from(bytes[0]) * 31 + u64::from(bytes[1])
}

fn main() {
    assert_eq!(unicode_general_category::UNICODE_VERSION, (16, 0, 0));
    assert_eq!(unicode_script::UNICODE_VERSION, (16, 0, 0));
    let args: Vec<_> = env::args().collect();
    let input = fs::read(&args[1]).unwrap();
    let iterations: usize = args[2].parse().unwrap();
    let cps: Vec<_> = input
        .chunks_exact(4)
        .map(|bytes| char::from_u32(u32::from_le_bytes(bytes.try_into().unwrap())).unwrap())
        .collect();
    let mut total = 0;
    for _ in 0..iterations {
        for &cp in black_box(cps.as_slice()) {
            total += fold_alias(get_general_category(cp).abbreviation());
            total += fold_alias(cp.script().short_name());
            for sc in cp.script_extension().iter() {
                total += fold_alias(sc.short_name());
            }
        }
    }
    let mut out = io::BufWriter::new(io::stdout().lock());
    writeln!(out, "{total}").unwrap();
    for cp in cps {
        write!(
            out,
            "{} {}",
            get_general_category(cp).abbreviation(),
            cp.script().short_name()
        )
        .unwrap();
        let mut aliases: Vec<_> = cp
            .script_extension()
            .iter()
            .map(|sc| sc.short_name())
            .collect();
        aliases.sort_unstable();
        for alias in aliases {
            write!(out, " {alias}").unwrap();
        }
        writeln!(out).unwrap();
    }
}
