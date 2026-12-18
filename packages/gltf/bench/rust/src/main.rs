//! Reference driver for the `packages/gltf` benchmark, using the `gltf` crate.
//! Same workload and output line as `../pion/src/main.pion`.
use std::env;
use std::fs;

fn mix(mut h: u64, v: u32) -> u64 {
    for k in 0..4 {
        h = (h ^ ((v >> (k * 8)) & 255) as u64).wrapping_mul(1099511628211);
    }
    h
}

fn pass(data: &[u8]) -> Result<String, gltf::Error> {
    let g = gltf::Gltf::from_slice(data)?;
    let blob = g.blob.as_deref().unwrap_or(&[]);
    let mut h: u64 = 14695981039346656037;
    let (mut floats, mut ints) = (0usize, 0usize);
    for mesh in g.meshes() {
        for prim in mesh.primitives() {
            let r = prim.reader(|_| Some(blob));
            if let Some(it) = r.read_positions() {
                for v in it {
                    for c in v {
                        h = mix(h, c.to_bits());
                        floats += 1;
                    }
                }
            }
            if let Some(it) = r.read_normals() {
                for v in it {
                    for c in v {
                        h = mix(h, c.to_bits());
                        floats += 1;
                    }
                }
            }
            if let Some(it) = r.read_tex_coords(0) {
                for v in it.into_f32() {
                    for c in v {
                        h = mix(h, c.to_bits());
                        floats += 1;
                    }
                }
            }
            if let Some(it) = r.read_indices() {
                for i in it.into_u32() {
                    h = mix(h, i);
                    ints += 1;
                }
            }
        }
    }
    Ok(format!("floats={} indices={} fnv={:x}", floats, ints, h))
}

fn main() {
    let args: Vec<String> = env::args().collect();
    let data = fs::read(&args[1]).expect("read");
    let iters: usize = args.get(2).map(|s| s.parse().unwrap()).unwrap_or(1);
    let mut line = String::new();
    for _ in 0..iters {
        line = pass(&data).expect("parse");
    }
    println!("{}", line);
}
