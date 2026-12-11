use std::env;
use std::fs;
use std::io::{self, Cursor, Write};
use std::path::Path;
use std::process;

use jpeg_encoder::{ColorType, Encoder};
use lepton_jpeg::{decode_lepton, encode_lepton, EnabledFeatures, DEFAULT_THREAD_POOL};

fn generate_rgb_photo(width: usize, height: usize) -> Vec<u8> {
    let mut rgb = vec![0u8; width * height * 3];
    let mut state: u32 = 0x1234_5678;
    for y in 0..height {
        for x in 0..width {
            // Smooth multi-frequency gradients + deterministic high-frequency texture
            state = state.wrapping_mul(1664525).wrapping_add(1013904223);
            let noise = ((state >> 24) as i32 - 128) / 14;
            let fx = (x as f64) / (width as f64);
            let fy = (y as f64) / (height as f64);
            let wave1 = ((fx * 19.0 + fy * 11.0).sin() * 48.0) as i32;
            let wave2 = ((fx * 7.0 - fy * 23.0).cos() * 42.0) as i32;
            let r = (128 + wave1 + ((x * 180) / width) as i32 - 90 + noise).clamp(0, 255) as u8;
            let g = (128 + wave2 + ((y * 160) / height) as i32 - 80 + noise).clamp(0, 255) as u8;
            let b = (128 + ((wave1 - wave2) / 2) + (((x ^ y) & 63) as i32) - 32 + noise)
                .clamp(0, 255) as u8;
            let idx = (y * width + x) * 3;
            rgb[idx] = r;
            rgb[idx + 1] = g;
            rgb[idx + 2] = b;
        }
    }
    rgb
}

fn generate_interleaved_prog_jpeg(w: u16, h: u16) -> Vec<u8> {
    struct BitW<'a> {
        out: &'a mut Vec<u8>,
        buf: u32,
        cnt: u32,
    }
    impl<'a> BitW<'a> {
        fn put(&mut self, bits: u32, n: u32) {
            self.buf = (self.buf << n) | (bits & ((1u32 << n) - 1));
            self.cnt += n;
            while self.cnt >= 8 {
                self.cnt -= 8;
                let b = ((self.buf >> self.cnt) & 0xFF) as u8;
                self.out.push(b);
                if b == 0xFF {
                    self.out.push(0x00);
                }
            }
        }
        fn flush(&mut self) {
            if self.cnt > 0 {
                let pad = 8 - self.cnt;
                self.put((1u32 << pad) - 1, pad);
            }
        }
    }

    let mut out = Vec::with_capacity(512 * 1024);
    out.extend_from_slice(&[0xFF, 0xD8]); // SOI
    // DQT (table 0, all 1s)
    out.extend_from_slice(&[0xFF, 0xDB, 0x00, 0x43, 0x00]);
    out.extend_from_slice(&[1u8; 64]);
    // SOF2 (3-component 4:4:4 progressive)
    out.extend_from_slice(&[
        0xFF, 0xC2, 0x00, 0x11, 0x08,
        (h >> 8) as u8, (h & 0xFF) as u8,
        (w >> 8) as u8, (w & 0xFF) as u8,
        0x03,
        0x01, 0x11, 0x00,
        0x02, 0x11, 0x00,
        0x03, 0x11, 0x00,
    ]);
    // DHT DC table 0: len 3 -> 2 syms (0,1), len 4 -> 10 syms (2..11)
    let mut dc_dht = vec![0xFF, 0xC4, 0x00, 31, 0x00];
    let mut dc_counts = [0u8; 16];
    dc_counts[2] = 2;
    dc_counts[3] = 10;
    dc_dht.extend_from_slice(&dc_counts);
    for s in 0u8..12 {
        dc_dht.push(s);
    }
    out.extend_from_slice(&dc_dht);
    // DHT AC table 0: len 2 -> 3 syms (0x00, 0x01, 0x02), len 3 -> 1 sym (0x11)
    let mut ac_dht = vec![0xFF, 0xC4, 0x00, 23, 0x10];
    let mut ac_counts = [0u8; 16];
    ac_counts[1] = 3;
    ac_counts[2] = 1;
    ac_dht.extend_from_slice(&ac_counts);
    ac_dht.extend_from_slice(&[0x00, 0x01, 0x02, 0x11]);
    out.extend_from_slice(&ac_dht);

    let dc_code: [u32; 12] = [0b000, 0b001, 0b0100, 0b0101, 0b0110, 0b0111, 0b1000, 0b1001, 0b1010, 0b1011, 0b1100, 0b1101];
    let dc_len: [u32; 12] = [3, 3, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4];

    let bw_cnt = (w as usize) / 8;
    let bh_cnt = (h as usize) / 8;

    // Scan 1: Interleaved DC (Ns=3, Ss=0, Se=0, Ah=0, Al=0)
    out.extend_from_slice(&[
        0xFF, 0xDA, 0x00, 0x0C, 0x03,
        0x01, 0x00, 0x02, 0x00, 0x03, 0x00,
        0x00, 0x00, 0x00,
    ]);
    {
        let mut bw = BitW { out: &mut out, buf: 0, cnt: 0 };
        let mut prev_dc = [0i32; 3];
        for my in 0..bh_cnt {
            for mx in 0..bw_cnt {
                for c in 0..3usize {
                    let mag = 520 + (((mx * 13 + my * 7 + c * 31) % 380) as i32);
                    let target = if ((mx + my + c) & 1) == 0 { mag } else { -mag };
                    let diff = target - prev_dc[c];
                    prev_dc[c] = target;
                    let adiff = diff.abs() as u32;
                    let cat = if adiff == 0 { 0usize } else { (32 - adiff.leading_zeros()) as usize };
                    bw.put(dc_code[cat], dc_len[cat]);
                    if cat > 0 {
                        let bits = if diff < 0 { (diff + ((1 << cat) - 1)) as u32 } else { diff as u32 };
                        bw.put(bits, cat as u32);
                    }
                }
            }
        }
        bw.flush();
    }

    // Scans 2..4: Non-interleaved AC (Ss=1, Se=63, Ah=0, Al=0) per component
    for comp_id in 1u8..=3u8 {
        out.extend_from_slice(&[0xFF, 0xDA, 0x00, 0x08, 0x01, comp_id, 0x00, 0x01, 0x3F, 0x00]);
        let mut bw = BitW { out: &mut out, buf: 0, cnt: 0 };
        for my in 0..bh_cnt {
            for mx in 0..bw_cnt {
                let s1 = ((mx + my + comp_id as usize) & 1) as u32;
                let s2 = (((mx * 3 + my * 5 + comp_id as usize) >> 1) & 1) as u32;
                bw.put(0b01, 2); // 0x01 (run 0, cat 1)
                bw.put(s1, 1);
                bw.put(0b110, 3); // 0x11 (run 1, cat 1)
                bw.put(s2, 1);
                bw.put(0b00, 2); // 0x00 (EOB)
            }
        }
        bw.flush();
    }
    out.extend_from_slice(&[0xFF, 0xD9]); // EOI
    out
}

fn gen_corpus(out_dir: &Path) -> io::Result<()> {
    fs::create_dir_all(out_dir)?;
    let width: u16 = 512;
    let height: u16 = 512;
    let rgb = generate_rgb_photo(width as usize, height as usize);

    // 1. Baseline sequential SOF0 (quality 85)
    let mut base_buf = Vec::new();
    let enc_base = Encoder::new(&mut base_buf, 85);
    enc_base
        .encode(&rgb, width, height, ColorType::Rgb)
        .map_err(|e| io::Error::new(io::ErrorKind::Other, format!("{e:?}")))?;
    fs::write(out_dir.join("photo_512_base.jpg"), &base_buf)?;

    // 2. Progressive SOF2 (512x512 Luma, quality 85: single DC scan, compatible with lepton_jpeg)
    let mut luma = Vec::with_capacity((width as usize) * (height as usize));
    for chunk in rgb.chunks_exact(3) {
        let y = ((77u32 * chunk[0] as u32 + 150u32 * chunk[1] as u32 + 29u32 * chunk[2] as u32) >> 8)
            as u8;
        luma.push(y);
    }
    let mut prog_buf = Vec::new();
    let mut enc_prog = Encoder::new(&mut prog_buf, 85);
    enc_prog.set_progressive(true);
    enc_prog
        .encode(&luma, width, height, ColorType::Luma)
        .map_err(|e| io::Error::new(io::ErrorKind::Other, format!("{e:?}")))?;
    fs::write(out_dir.join("photo_512_prog.jpg"), &prog_buf)?;

    // 3. Large 1024x1024 baseline + progressive (> 125 KB => triggers multi-thread partitions in lepton_jpeg)
    let w1024: u16 = 1024;
    let h1024: u16 = 1024;
    let rgb1024 = generate_rgb_photo(w1024 as usize, h1024 as usize);
    let mut base1024 = Vec::new();
    let enc_b1024 = Encoder::new(&mut base1024, 90);
    enc_b1024
        .encode(&rgb1024, w1024, h1024, ColorType::Rgb)
        .map_err(|e| io::Error::new(io::ErrorKind::Other, format!("{e:?}")))?;
    fs::write(out_dir.join("photo_1024_base.jpg"), &base1024)?;

    // 3b. Large 3-component interleaved-DC progressive JPEG (>125 KB first scan => triggers HH >= 2 partitions in lepton_jpeg)
    let prog1536 = generate_interleaved_prog_jpeg(1536, 1536);
    fs::write(out_dir.join("photo_1536_prog.jpg"), &prog1536)?;

    Ok(())
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!(
            "usage:\n  rust_lepton_bench gen <out_dir>\n  rust_lepton_bench roundtrip <jpeg_file> <iters> [out_encoded]\n  rust_lepton_bench decode <encoded_file> <iters>"
        );
        process::exit(1);
    }

    match args[1].as_str() {
        "gen" => {
            if let Err(e) = gen_corpus(Path::new(&args[2])) {
                eprintln!("gen error: {e}");
                process::exit(1);
            }
        }
        "roundtrip" => {
            if args.len() < 4 {
                eprintln!("usage: rust_lepton_bench roundtrip <jpeg_file> <iters> [out_encoded]");
                process::exit(1);
            }
            let input = fs::read(&args[2]).unwrap_or_else(|e| {
                eprintln!("read error: {e}");
                process::exit(1);
            });
            let iters: usize = args[3].parse().unwrap_or(0);
            if iters == 0 {
                eprintln!("iters must be > 0");
                process::exit(1);
            }
            let enc_feat = EnabledFeatures::compat_lepton_vector_write();
            let dec_feat = EnabledFeatures::compat_lepton_vector_read();
            let mut last_enc = Vec::new();
            let mut last_dec = Vec::new();
            for _ in 0..iters {
                last_enc.clear();
                let mut reader = Cursor::new(&input);
                let mut writer = Cursor::new(&mut last_enc);
                if let Err(e) = encode_lepton(&mut reader, &mut writer, &enc_feat, &DEFAULT_THREAD_POOL) {
                    eprintln!("encode error: {e}");
                    process::exit(1);
                }
                last_dec.clear();
                let mut enc_reader = Cursor::new(&last_enc);
                if let Err(e) = decode_lepton(&mut enc_reader, &mut last_dec, &dec_feat, &DEFAULT_THREAD_POOL) {
                    eprintln!("decode error: {e}");
                    process::exit(1);
                }
            }
            if args.len() >= 5 {
                fs::write(&args[4], &last_enc).unwrap_or_else(|e| {
                    eprintln!("write error: {e}");
                    process::exit(1);
                });
            }
            io::stdout().write_all(&last_dec).unwrap_or_else(|e| {
                eprintln!("stdout error: {e}");
                process::exit(1);
            });
        }
        "decode" => {
            if args.len() < 4 {
                eprintln!("usage: rust_lepton_bench decode <encoded_file> <iters>");
                process::exit(1);
            }
            let input = fs::read(&args[2]).unwrap_or_else(|e| {
                eprintln!("read error: {e}");
                process::exit(1);
            });
            let iters: usize = args[3].parse().unwrap_or(0);
            if iters == 0 {
                eprintln!("iters must be > 0");
                process::exit(1);
            }
            let dec_feat = EnabledFeatures::compat_lepton_vector_read();
            let mut last_dec = Vec::new();
            for _ in 0..iters {
                last_dec.clear();
                let mut enc_reader = Cursor::new(&input);
                if let Err(e) = decode_lepton(&mut enc_reader, &mut last_dec, &dec_feat, &DEFAULT_THREAD_POOL) {
                    eprintln!("decode error: {e}");
                    process::exit(1);
                }
            }
            io::stdout().write_all(&last_dec).unwrap_or_else(|e| {
                eprintln!("stdout error: {e}");
                process::exit(1);
            });
        }
        other => {
            eprintln!("unknown mode: {other}");
            process::exit(1);
        }
    }
}
