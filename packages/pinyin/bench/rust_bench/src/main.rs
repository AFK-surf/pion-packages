use pinyin::{ToPinyin, ToPinyinMulti};

fn hash_token(mut hash: u64, text: &str) -> u64 {
    for byte in text.bytes() {
        hash = (hash ^ u64::from(byte)).wrapping_mul(1099511628211);
    }
    (hash ^ 44).wrapping_mul(1099511628211)
}

fn main() {
    let args: Vec<_> = std::env::args().collect();
    let all = args[1] == "all";
    let input = std::fs::read_to_string(&args[2]).unwrap();
    let chars: Vec<_> = input.chars().collect();
    let reps: usize = args[3].parse().unwrap();
    let mut hash = 14695981039346656037;
    let mut count = 0;
    for _ in 0..reps {
        for &ch in &chars {
            if all {
                if let Some(readings) = ch.to_pinyin_multi() {
                    for p in readings.into_iter() {
                        hash = hash_token(hash, p.with_tone_num_end());
                        count += 1;
                    }
                } else {
                    hash = hash_token(hash, "-");
                }
            } else if let Some(p) = ch.to_pinyin() {
                hash = hash_token(hash, p.plain());
                count += 1;
            } else {
                hash = hash_token(hash, "-");
            }
            hash = (hash ^ 10).wrapping_mul(1099511628211);
        }
    }
    println!("{count} {hash}");
}
