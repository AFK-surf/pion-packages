//! `<corpus_dir> <iters>`: the size of every corpus file, `iters` times, with the
//! `imagesize` crate. Prints the same lines as the Pion driver.
use std::hint::black_box;

const FILES: [&str; 8] = [
    "a.png", "b.gif", "c_vp8x.webp", "d_vp8l.webp", "e_vp8.webp", "f.jpg", "g.heic", "h.avif",
];

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let iters: usize = args[2].parse().unwrap();
    let blobs: Vec<Vec<u8>> = FILES
        .iter()
        .map(|n| std::fs::read(format!("{}/{}", args[1], n)).unwrap())
        .collect();
    let mut sum = 0u64;
    for _ in 0..iters {
        for b in &blobs {
            let s = imagesize::blob_size(black_box(b)).unwrap();
            sum = sum.wrapping_add((s.width * 3 + s.height) as u64);
        }
    }
    for (n, b) in FILES.iter().zip(&blobs) {
        let s = imagesize::blob_size(b).unwrap();
        println!("{} {}x{}", n, s.width, s.height);
    }
    println!("sum={}", sum);
}
