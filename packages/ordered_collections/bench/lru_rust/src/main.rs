use lru::LruCache;
use std::num::NonZeroUsize;

#[inline]
fn xorshift32(mut x: u32) -> u32 {
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    x
}

fn bench_hot_hit() -> String {
    let cap = 4096usize;
    let ops = 2_000_000usize;
    let mut c: LruCache<i32, i32> = LruCache::new(NonZeroUsize::new(cap).unwrap());
    for i in 0..(cap as i32) {
        c.put(i, i.wrapping_mul(3).wrapping_add(1));
    }
    let mut rng: u32 = 0x243F6A88;
    let mut hits: usize = 0;
    let mut acc: u32 = 0;
    for _ in 0..ops {
        rng = xorshift32(rng);
        let k = (rng & 4095) as i32;
        if let Some(&v) = c.get(&k) {
            hits += 1;
            acc = acc
                .wrapping_mul(1664525)
                .wrapping_add(v as u32)
                .wrapping_add(1013904223);
        }
    }
    let lru_k = c.peek_lru().map(|(&k, _)| k).unwrap_or(-1);
    format!(
        "hot_hit ops={} hits={} checksum={} len={} lru_k={}",
        ops,
        hits,
        acc,
        c.len(),
        lru_k
    )
}

fn bench_zipf_churn() -> String {
    let cap = 4096usize;
    let ops = 1_000_000usize;
    let mut c: LruCache<i32, i32> = LruCache::new(NonZeroUsize::new(cap).unwrap());
    let mut rng: u32 = 0x85A308D3;
    let mut hits: usize = 0;
    let mut acc: u32 = 0;
    for i in 0..(ops as i32) {
        rng = xorshift32(rng);
        let u = rng & 65535;
        let k = ((u.wrapping_mul(u)) >> 17) as i32;
        if let Some(&v) = c.get(&k) {
            hits += 1;
            acc = acc
                .wrapping_mul(1664525)
                .wrapping_add(v as u32)
                .wrapping_add(1013904223);
        } else {
            let v = k.wrapping_mul(7).wrapping_add(i);
            c.put(k, v);
            acc ^= v as u32;
        }
    }
    let lru_k = c.peek_lru().map(|(&k, _)| k).unwrap_or(-1);
    format!(
        "zipf_churn ops={} hits={} checksum={} len={} lru_k={}",
        ops,
        hits,
        acc,
        c.len(),
        lru_k
    )
}

fn bench_put_evict() -> String {
    let cap = 4096usize;
    let ops = 1_000_000usize;
    let mut c: LruCache<i32, i32> = LruCache::new(NonZeroUsize::new(cap).unwrap());
    let mut acc: u32 = 0;
    for i in 0..(ops as i32) {
        let v = i.wrapping_mul(3).wrapping_add(5);
        if let Some(old) = c.put(i, v) {
            acc = acc.wrapping_add(old as u32);
        } else {
            acc ^= v as u32;
        }
    }
    let lru_k = c.peek_lru().map(|(&k, _)| k).unwrap_or(-1);
    format!(
        "put_evict ops={} hits=0 checksum={} len={} lru_k={}",
        ops,
        acc,
        c.len(),
        lru_k
    )
}

fn main() {
    let mode = std::env::args().nth(1).unwrap_or_else(|| "hot_hit".to_string());
    let out = match mode.as_str() {
        "hot_hit" => bench_hot_hit(),
        "zipf_churn" => bench_zipf_churn(),
        "put_evict" => bench_put_evict(),
        _ => "unknown_mode".to_string(),
    };
    println!("{}", out);
}
