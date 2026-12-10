// table head-to-head: comfy-table UTF8_FULL, Dynamic, width 100.
use comfy_table::{presets, ContentArrangement, Table};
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
    let iters: usize = a[3].parse().unwrap();
    let text = fs::read_to_string(&a[2]).unwrap();
    let rows: Vec<Vec<&str>> = text.lines().filter(|l| !l.is_empty()).map(|l| l.split('\t').collect()).collect();
    let mut total: u64 = 0;
    let mut h: u64 = 14695981039346656037;
    for it in 0..iters {
        let mut t = Table::new();
        t.load_style(presets::UTF8_FULL);
        t.set_content_arrangement(ContentArrangement::Dynamic);
        t.set_width(100);
        t.set_header(rows[0].clone());
        for r in &rows[1..] {
            t.add_row(r.clone());
        }
        let out = t.to_string();
        total += out.len() as u64;
        if it == 0 {
            h = fnv(h, &out);
        }
    }
    println!("render bytes={} fnv={}", total, h);
}
