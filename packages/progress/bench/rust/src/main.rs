// progress head-to-head: indicatif's human formatters on the same values.
use indicatif::{DecimalBytes, FormattedDuration, HumanBytes, HumanCount, HumanDuration, HumanFloatCount};
use std::time::Duration;

fn fnv(mut h: u64, s: &str) -> u64 {
    for b in s.bytes() {
        h = (h ^ b as u64).wrapping_mul(1099511628211);
    }
    h
}

fn main() {
    let n: usize = std::env::args().nth(1).map(|s| s.parse().unwrap()).unwrap_or(1000);
    let mut x: u64 = 88172645463325252;
    let mut h: u64 = 14695981039346656037;
    let mut total: u64 = 0;
    for _ in 0..n {
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        let shift = (x % 60) as u32;
        let v = ((x >> 4) as i64) >> shift;
        let ms = v % 40000000000;
        let f = (v % 100000000) as f64 / 1000.0;
        let d = Duration::from_millis(ms as u64);
        let parts = [
            format!("{}", HumanBytes(v as u64)), format!("{}", DecimalBytes(v as u64)), format!("{}", HumanCount(v as u64)),
            format!("{}", HumanFloatCount(f)), format!("{}", HumanDuration(d)), format!("{:#}", HumanDuration(d)),
            format!("{}", FormattedDuration(d)),
        ];
        for p in &parts {
            total += p.len() as u64;
            h = fnv(h, p);
            h = fnv(h, "|");
        }
    }
    println!("formats n={} bytes={} fnv={}", n, total, h);
}
