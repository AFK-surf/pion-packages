//! Reference driver for the `packages/obj` benchmark, using the `tobj` crate.
//! Same workload and output line as `../pion/src/main.pion`: parse with fan
//! triangulation, then hash every triangle corner's position, texture
//! coordinate and normal (as f32 bits) in file order.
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
    let opts = tobj::LoadOptions { single_index: false, triangulate: true, ignore_points: true, ignore_lines: true };
    let (models, _) = tobj::load_obj_buf(&mut Cursor::new(data), &opts, |_| Err(tobj::LoadError::OpenFileFailed))
        .expect("parse");
    let mut h: u64 = 14695981039346656037;
    let mut corners = 0usize;
    for m in &models {
        let mesh = &m.mesh;
        for i in 0..mesh.indices.len() {
            let p = mesh.indices[i] as usize * 3;
            for k in 0..3 {
                h = mix(h, (mesh.positions[p + k] as f32).to_bits());
            }
            if !mesh.texcoord_indices.is_empty() {
                let t = mesh.texcoord_indices[i] as usize * 2;
                h = mix(h, (mesh.texcoords[t] as f32).to_bits());
                h = mix(h, (mesh.texcoords[t + 1] as f32).to_bits());
            }
            if !mesh.normal_indices.is_empty() {
                let n = mesh.normal_indices[i] as usize * 3;
                for k in 0..3 {
                    h = mix(h, (mesh.normals[n + k] as f32).to_bits());
                }
            }
            corners += 1;
        }
    }
    format!("triangles={} fnv={:x}", corners / 3, h)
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
