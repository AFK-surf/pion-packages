use std::env;
use std::fs;

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("usage: rust_vt100 <stream_file> <iters>");
        std::process::exit(2);
    }
    let bytes = fs::read(&args[1]).expect("failed to read stream");
    let iters: usize = args[2].parse().expect("invalid iters");
    let mut parser = vt100::Parser::new(24, 80, 0);
    for _ in 0..iters {
        parser.process(&bytes);
    }
    let screen = parser.screen();
    let (row, col) = screen.cursor_position();
    println!("cursor={},{}", row, col);
    for r in 0..24u16 {
        let mut line = String::new();
        for c in 0..80u16 {
            if let Some(cell) = screen.cell(r, c) {
                if !cell.is_wide_continuation() {
                    let t = cell.contents();
                    if t.is_empty() {
                        line.push(' ');
                    } else {
                        line.push_str(&t);
                    }
                }
            }
        }
        println!("{}", line.trim_end_matches(' '));
    }
}
