//! Reference driver for the `packages/stl` benchmark, using the `stl_io` crate.
//! Same workload and output line as `../pion/src/main.pion`: parse binary or
//! ASCII STL in file order, then hash every triangle's normal and three
//! vertices (12 f32s as LE bits) with FNV-1a 64.
use std::env;
use std::fs;
use std::io::Cursor;

fn mix(mut h: u64, v: u32) -> u64 {
    for k in 0..4 {
        h = (h ^ ((v >> (k * 8)) & 255) as u64).wrapping_mul(1099511628211);
    }
    h
}

fn pass(data: &[u8]) -> String {
    let mut cur = Cursor::new(data);
    let mut reader = stl_io::create_stl_reader(&mut cur).expect("reader");
    let mut tris = 0usize;
    let mut h: u64 = 14695981039346656037;
    while let Some(res) = reader.next() {
        let tri = res.expect("triangle");
        for k in 0..3 {
            h = mix(h, tri.normal[k].to_bits());
        }
        for v in &tri.vertices {
            for k in 0..3 {
                h = mix(h, v[k].to_bits());
            }
        }
        tris += 1;
    }
    format!("triangles={} fnv={:x}", tris, h)
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let data = fs::read(&args[1]).expect("read");
    let iters: usize = args.get(2).map(|s| s.parse().unwrap()).unwrap_or(1);
    let mut line = String::new();
    for _ in 0..iters {
        line = pass(&data);
    }
    println!("{}", line);
}
