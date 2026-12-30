// ansi head-to-head workloads in Rust with `console` (strip_ansi_codes,
// measure_text_width, truncate_str). `console` has no wrapper: no `wrap`.
use std::env;
use std::fs;

fn fnv(mut h: u64, s: &str) -> u64 {
    for b in s.bytes() {
        h = (h ^ b as u64).wrapping_mul(1099511628211);
    }
    h
}

fn main() {
    let a: Vec<String> = env::args().collect();
    let work = a[1].as_str();
    let iters: usize = a[3].parse().unwrap();
    let text = fs::read_to_string(&a[2]).unwrap();
    let lines: Vec<&str> = text.split('\n').collect();
    let mut sum: u64 = 0;
    let mut h: u64 = 14695981039346656037;
    for it in 0..iters {
        for l in &lines {
            match work {
                "strip" => {
                    let o = console::strip_ansi_codes(l);
                    sum += o.len() as u64;
                    if it == 0 { h = fnv(h, &o); }
                }
                "width" => sum += console::measure_text_width(l) as u64,
                "truncate" => {
                    let o = console::truncate_str(l, 40, "…");
                    sum += console::measure_text_width(&o) as u64;
                    if it == 0 { h = fnv(h, &console::strip_ansi_codes(&o)); }
                }
                _ => panic!("unknown workload"),
            }
        }
    }
    println!("{} lines={} sum={} fnv={}", work, lines.len(), sum, h);
}
