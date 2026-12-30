// Rust counterpart of bench/pion: HashMap entries sorted by key, word counting
// with entry().or_insert(0).
use std::collections::HashMap;

fn lcg(x: i64) -> i64 {
    (x.wrapping_mul(1103515245) + 12345) & 0x7FFF_FFFF
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let work = args[1].as_str();
    let n: usize = args[2].parse().unwrap();
    let iters: usize = args[3].parse().unwrap();
    let mut seed = 1i64;
    let mut check = 0i64;
    for _ in 0..iters {
        match work {
            "entries" => {
                let mut m: HashMap<String, i32> = HashMap::new();
                for i in 0..n {
                    seed = lcg(seed);
                    m.insert(format!("k{}", seed), i as i32);
                }
                let mut es: Vec<(&String, &i32)> = m.iter().collect();
                es.sort_by(|a, b| a.0.cmp(b.0));
                let mut i = 0;
                while i < es.len() {
                    check += (*es[i].1 % 13) as i64 * i as i64;
                    i += 101;
                }
            }
            "count" => {
                let mut m: HashMap<String, i32> = HashMap::new();
                for _ in 0..n {
                    seed = lcg(seed);
                    *m.entry(format!("w{}", seed % 5000)).or_insert(0) += 1;
                }
                check += m.len() as i64 + *m.get("w42").unwrap_or(&0) as i64;
            }
            _ => panic!("unknown workload"),
        }
    }
    println!("{} check={}", work, check);
}
