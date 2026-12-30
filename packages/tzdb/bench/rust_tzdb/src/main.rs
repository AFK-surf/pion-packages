//! Lookup benchmark for jiff-tzdb 1.0.0 (tzdata 2026f, `rearguard` TZif) printing the same bytes
//! as `pion_tzdb`. jiff-tzdb's `get` ignores ASCII case and returns the database spelling; the
//! exact (case-sensitive) lookup is `get` plus a spelling check, as `tzdb::get` behaves.
use std::hint::black_box;

fn fnv(mut h: u64, s: &str) -> u64 {
    for &c in s.as_bytes() {
        h = (h ^ c as u64).wrapping_mul(0x100000001b3);
    }
    h
}

fn exact(q: &str) -> Option<&'static [u8]> {
    match jiff_tzdb::get(q) {
        Some((name, data)) if name == q => Some(data),
        _ => None,
    }
}

fn report(mode: &str, ops: u64, hits: u64, h: u64) {
    println!("mode={mode} ops={ops} hits={hits} fnv={h}");
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mode = args.get(1).map(String::as_str).unwrap_or("exact");
    let rounds: u64 = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(1);
    if mode == "cold" {
        match jiff_tzdb::get(black_box("america/new_york")) {
            Some((name, b)) => report(mode, 1, (b.len() > 44) as u64, fnv(0xcbf29ce484222325, name)),
            None => report(mode, 1, 0, 0),
        }
        return;
    }
    let mut sorted: Vec<&'static str> = jiff_tzdb::available().collect();
    sorted.sort_unstable();
    let n = sorted.len();
    let queries: Vec<String> = (0..n)
        .map(|j| {
            let name = sorted[j * 263 % n];
            match mode {
                "upper" => name.to_ascii_uppercase(),
                "miss" => format!("{name}_"),
                _ => name.to_string(),
            }
        })
        .collect();
    let (mut hits, mut ops, mut h) = (0u64, 0u64, 0xcbf29ce484222325u64);
    for _ in 0..rounds {
        if mode == "walk" {
            let mut all: Vec<&'static str> = jiff_tzdb::available().collect();
            all.sort_unstable();
            for name in all {
                if let Some(b) = exact(black_box(name)) {
                    if b.len() > 44 {
                        hits += 1;
                        h = fnv(h, name);
                    }
                }
                ops += 1;
            }
            continue;
        }
        for q in &queries {
            if mode == "upper" {
                if let Some((name, b)) = jiff_tzdb::get(black_box(q)) {
                    if b.len() > 44 {
                        hits += 1;
                        h = fnv(h, name);
                    }
                }
            } else {
                if let Some(b) = exact(black_box(q)) {
                    if b.len() > 44 {
                        hits += 1;
                        h = fnv(h, q);
                    }
                }
                if mode == "miss" && jiff_tzdb::get(black_box(q)).is_some() {
                    hits += 1;
                }
            }
            ops += 1;
        }
    }
    report(mode, ops, hits, h);
}
