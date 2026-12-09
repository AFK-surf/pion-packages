// Rust counterpart of bench/pion: str::to_lowercase / split_whitespace / lines / splitn.
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let work = args[1].as_str();
    let text = std::fs::read_to_string(&args[2]).expect("read corpus");
    let iters: usize = args[3].parse().unwrap_or(1);
    let rows: Vec<&str> = text.lines().collect();
    let (mut count, mut bytes) = (0i64, 0i64);
    for _ in 0..iters {
        match work {
            "to_lower" => {
                for r in &rows {
                    let l = r.to_lowercase();
                    count += 1;
                    bytes += l.len() as i64;
                }
            }
            "fields" => {
                for r in &rows {
                    for f in r.split_whitespace().collect::<Vec<_>>() {
                        count += 1;
                        bytes += f.len() as i64;
                    }
                }
            }
            "lines" => {
                for l in text.lines().collect::<Vec<_>>() {
                    count += 1;
                    bytes += l.len() as i64;
                }
            }
            "split_n" => {
                for r in &rows {
                    for p in r.splitn(4, ' ').collect::<Vec<_>>() {
                        count += 1;
                        bytes += p.len() as i64;
                    }
                }
            }
            _ => panic!("unknown workload"),
        }
    }
    println!("{} count={} bytes={}", work, count, bytes);
}
