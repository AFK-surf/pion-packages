// Reference: jpeg-encoder 0.7.1 (scalar, no `simd` feature), 4:4:4, Annex K tables, standard Huffman tables.
use jpeg_encoder::{ColorType, Encoder, SamplingFactor};

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 7 || args[1] != "encode" {
        std::process::exit(2);
    }
    let rgba = std::fs::read(&args[2]).expect("read input");
    let w: u16 = args[3].parse().unwrap();
    let h: u16 = args[4].parse().unwrap();
    let q: u8 = args[5].parse().unwrap();
    let iters: usize = args[6].parse().unwrap();
    let mut last = Vec::new();
    for _ in 0..iters {
        let mut out = Vec::with_capacity(rgba.len() / 4);
        let mut enc = Encoder::new(&mut out, q);
        enc.set_sampling_factor(SamplingFactor::R_4_4_4);
        enc.encode(&rgba, w, h, ColorType::Rgba).expect("encode");
        last = out;
    }
    if args.len() >= 8 {
        std::fs::write(&args[7], &last).expect("write output");
    }
    let n = last.len();
    let valid = n > 4 && last[0] == 0xFF && last[1] == 0xD8 && last[n - 2] == 0xFF && last[n - 1] == 0xD9;
    println!(
        "jpeg_encode width={} height={} components=3 quality={} iters={} valid={}",
        w, h, q, iters, if valid { 1 } else { 0 }
    );
}
