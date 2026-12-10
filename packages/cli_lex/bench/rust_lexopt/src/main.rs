//! lexopt side of the cli_lex benchmark: lex every command line of a file `iters` times. Options
//! `-o` / `-n` / `--out` / `--jobs` / `--name` / `--level` take a value; the first pass prints each
//! line's tokens, then a checksum of all passes.
use lexopt::prelude::*;
use std::io::Write;

fn takes_value(a: &lexopt::Arg) -> bool {
    matches!(a, Short('o') | Short('n') | Long("out") | Long("jobs") | Long("name") | Long("level"))
}

fn lex(words: &[&str], out: &mut Vec<u8>) -> i64 {
    let mut p = lexopt::Parser::from_args(words.iter());
    let mut sum: i64 = 0;
    loop {
        match p.next() {
            Ok(None) => break,
            Ok(Some(a)) => {
                let tv = takes_value(&a);
                let s = match &a {
                    Short(c) => format!("S:{}", c),
                    Long(l) => format!("L:{}", l),
                    Value(v) => format!("V:{}", v.to_string_lossy()),
                };
                sum = sum.wrapping_mul(31).wrapping_add(s.len() as i64);
                out.extend_from_slice(s.as_bytes());
                out.push(b' ');
                if tv {
                    match p.value() {
                        Ok(v) => {
                            let v = v.to_string_lossy();
                            sum = sum.wrapping_mul(31).wrapping_add(v.len() as i64 + 7);
                            out.extend_from_slice(b"=");
                            out.extend_from_slice(v.as_bytes());
                            out.push(b' ');
                        }
                        Err(_) => {
                            out.extend_from_slice(b"E:missing ");
                            sum = sum.wrapping_mul(31).wrapping_add(3);
                        }
                    }
                }
            }
            Err(e) => {
                let k = match e {
                    lexopt::Error::UnexpectedValue { .. } => "E:value ",
                    _ => "E:other ",
                };
                out.extend_from_slice(k.as_bytes());
                sum = sum.wrapping_mul(31).wrapping_add(5);
            }
        }
    }
    sum
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let text = std::fs::read_to_string(&args[1]).unwrap();
    let iters: usize = args[2].parse().unwrap();
    let lines: Vec<Vec<&str>> = text.lines().map(|l| l.split(' ').collect()).collect();
    let mut first = Vec::new();
    let mut total: i64 = 0;
    for it in 0..iters {
        for words in &lines {
            let mut buf = Vec::new();
            total = total.wrapping_add(lex(words, &mut buf));
            if it == 0 {
                first.extend_from_slice(&buf);
                first.push(b'\n');
            }
        }
    }
    let mut so = std::io::stdout().lock();
    so.write_all(&first).unwrap();
    writeln!(so, "checksum={}", total).unwrap();
}
