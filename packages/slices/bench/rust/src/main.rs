// Rust counterpart of bench/pion: sort_by (stable) / iter map+filter+collect /
// Vec::dedup / binary_search.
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
    for it in 0..iters {
        match work {
            "sort_by" => {
                let mut recs: Vec<(i32, i32)> = Vec::new();
                for i in 0..n {
                    seed = lcg(seed);
                    recs.push(((seed % 1_000_000) as i32, i as i32));
                }
                recs.sort_by(|a, b| a.0.cmp(&b.0));
                let mut i = 0;
                while i < n {
                    check += (recs[i].1 % 13) as i64 * i as i64;
                    i += 997;
                }
            }
            "map_filter" => {
                let xs: Vec<i32> = (0..n).map(|i| (i + it) as i32).collect();
                let mapped: Vec<i32> = xs.iter().map(|x| x * 3 + 1).collect();
                let ys: Vec<i32> = mapped.into_iter().filter(|x| x % 2 == 0).collect();
                let s: i64 = ys.iter().map(|&y| y as i64).sum();
                check += s + ys.len() as i64;
            }
            "dedup" => {
                let mut xs: Vec<i32> = Vec::new();
                let mut v = 0i32;
                for _ in 0..n {
                    seed = lcg(seed);
                    v += (seed % 3) as i32;
                    xs.push(v);
                }
                xs.dedup();
                check += xs.len() as i64 + *xs.last().unwrap() as i64;
            }
            "binary_search" => {
                let xs: Vec<i32> = (0..n).map(|i| (i * 3) as i32).collect();
                for _ in 0..4 * n {
                    seed = lcg(seed);
                    match xs.binary_search(&((seed % (3 * n as i64)) as i32)) {
                        Ok(i) => check += i as i64 + 1_000_000,
                        Err(i) => check += i as i64,
                    }
                }
            }
            _ => panic!("unknown workload"),
        }
    }
    println!("{} check={}", work, check);
}
