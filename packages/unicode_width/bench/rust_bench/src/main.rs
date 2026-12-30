use std::env;
use std::fs;
use unicode_width::UnicodeWidthStr;

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("usage: rust_width <corpus_file> <iters>");
        std::process::exit(2);
    }
    let content = fs::read_to_string(&args[1]).expect("failed to read corpus");
    let iters: usize = args[2].parse().expect("invalid iters");
    let lines: Vec<&str> = content.split('\n').collect();
    let mut sum_w: i64 = 0;
    let mut sum_cjk: i64 = 0;
    for _ in 0..iters {
        for line in &lines {
            sum_w += UnicodeWidthStr::width(*line) as i64;
            sum_cjk += UnicodeWidthStr::width_cjk(*line) as i64;
        }
    }
    println!("w={} cjk={}", sum_w, sum_cjk);
}
