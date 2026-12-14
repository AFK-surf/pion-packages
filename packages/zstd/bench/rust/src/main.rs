use std::env;
use std::fs;
use std::io::Read;

fn fnv1a_64(data: &[u8]) -> u64 {
    let mut h: u64 = 14695981039346656037;
    for &b in data {
        h = (h ^ (b as u64)).wrapping_mul(1099511628211);
    }
    h
}

/// A reader that hands out at most `chunk` bytes per `read`, like a socket or pipe.
struct ChunkReader<'a> {
    data: &'a [u8],
    chunk: usize,
}

impl Read for ChunkReader<'_> {
    fn read(&mut self, buf: &mut [u8]) -> std::io::Result<usize> {
        let n = buf.len().min(self.chunk).min(self.data.len());
        buf[..n].copy_from_slice(&self.data[..n]);
        self.data = &self.data[n..];
        Ok(n)
    }
}

fn skip_skippable(slice: &mut &[u8]) -> Result<bool, String> {
    if slice.len() >= 8 {
        let magic = u32::from_le_bytes([slice[0], slice[1], slice[2], slice[3]]);
        if (0x184D2A50..=0x184D2A5F).contains(&magic) {
            let sz = u32::from_le_bytes([slice[4], slice[5], slice[6], slice[7]]) as usize;
            if 8 + sz > slice.len() {
                return Err("truncated skippable frame".to_string());
            }
            *slice = &slice[8 + sz..];
            return Ok(true);
        }
    }
    Ok(false)
}

/// One-shot: every frame decoded whole into one buffer.
fn decompress_ruzstd(data: &[u8]) -> Result<Vec<u8>, String> {
    let mut out = Vec::new();
    let mut slice = data;
    while !slice.is_empty() {
        if skip_skippable(&mut slice)? {
            continue;
        }
        let mut decoder = ruzstd::decoding::StreamingDecoder::new(&mut slice)
            .map_err(|e| format!("ruzstd init: {e:?}"))?;
        decoder
            .read_to_end(&mut out)
            .map_err(|e| format!("ruzstd read: {e}"))?;
    }
    Ok(out)
}

/// Streaming: compressed input arrives `chunk` bytes at a time, output is pulled `chunk` bytes at a time.
fn stream_decompress_ruzstd(data: &[u8], chunk: usize) -> Result<Vec<u8>, String> {
    let mut out = Vec::new();
    let mut src = ChunkReader { data, chunk };
    let mut buf = vec![0u8; chunk];
    while !src.data.is_empty() {
        let mut probe = src.data;
        if skip_skippable(&mut probe)? {
            src.data = probe;
            continue;
        }
        let mut decoder = ruzstd::decoding::StreamingDecoder::new(&mut src)
            .map_err(|e| format!("ruzstd init: {e:?}"))?;
        loop {
            let n = decoder.read(&mut buf).map_err(|e| format!("ruzstd read: {e}"))?;
            if n == 0 {
                break;
            }
            out.extend_from_slice(&buf[..n]);
        }
    }
    Ok(out)
}

fn stream_decompress_zstd(data: &[u8], chunk: usize) -> Result<Vec<u8>, String> {
    use zstd::stream::raw::{Decoder, InBuffer, Operation, OutBuffer};
    let mut d = Decoder::new().map_err(|e| e.to_string())?;
    let mut out = Vec::new();
    let mut buf = vec![0u8; chunk];
    for piece in data.chunks(chunk) {
        let mut src = InBuffer::around(piece);
        loop {
            let mut dst = OutBuffer::around(&mut buf[..]);
            d.run(&mut src, &mut dst).map_err(|e| e.to_string())?;
            let made = dst.pos();
            out.extend_from_slice(&buf[..made]);
            if src.pos() == piece.len() && made < chunk {
                break;
            }
        }
    }
    Ok(out)
}

fn stream_compress_zstd(data: &[u8], level: i32, chunk: usize, checksum: bool) -> Vec<u8> {
    use zstd::stream::raw::{Encoder, InBuffer, Operation, OutBuffer};
    let mut e = Encoder::new(level).expect("encoder");
    e.set_parameter(zstd::zstd_safe::CParameter::ChecksumFlag(checksum)).expect("checksum");
    let mut out = Vec::new();
    let mut buf = vec![0u8; 128 * 1024];
    for piece in data.chunks(chunk) {
        let mut src = InBuffer::around(piece);
        while src.pos() < piece.len() {
            let mut dst = OutBuffer::around(&mut buf[..]);
            e.run(&mut src, &mut dst).expect("compress");
            let n = dst.pos();
            out.extend_from_slice(&buf[..n]);
        }
    }
    loop {
        let mut dst = OutBuffer::around(&mut buf[..]);
        let left = e.finish(&mut dst, true).expect("finish");
        let n = dst.pos();
        out.extend_from_slice(&buf[..n]);
        if left == 0 {
            break;
        }
    }
    out
}

fn arg_usize(args: &[String], i: usize, default: usize) -> usize {
    args.get(i).and_then(|s| s.parse().ok()).unwrap_or(default)
}

fn print_decompress(iters: usize, last: &[u8], total: u64) {
    println!(
        "mode=decompress iters={} out_len={} total_out={} fnv64={:016x}",
        iters,
        last.len(),
        total,
        fnv1a_64(last)
    );
}

fn print_compress(level: i32, iters: usize, data: &[u8]) {
    println!(
        "mode=compress level={} iters={} in_len={} in_fnv64={:016x}",
        level,
        iters,
        data.len(),
        fnv1a_64(data)
    );
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!(
            "usage: zstd-bench-rust <ruzstd_dec|zstd_dec> <in> [iters] [dump]\n\
             \x20      zstd-bench-rust <ruzstd_stream_dec|zstd_stream_dec> <in> <iters> <chunk> [dump]\n\
             \x20      zstd-bench-rust <zstd_comp|zstd_comp_chk> <level> <in> [iters] [dump]\n\
             \x20      zstd-bench-rust <zstd_stream_comp|zstd_stream_comp_chk> <level> <in> <iters> <chunk> [dump]\n\
             \x20      zstd-bench-rust ruzstd_comp <in> [iters] [dump]   (ruzstd Fastest)"
        );
        std::process::exit(1);
    }
    let mode = args[1].as_str();
    match mode {
        "ruzstd_dec" | "zstd_dec" => {
            let data = fs::read(&args[2]).expect("read input");
            let iters = arg_usize(&args, 3, 1);
            let mut last = Vec::new();
            let mut total: u64 = 0;
            for _ in 0..iters {
                let dec = if mode == "ruzstd_dec" {
                    decompress_ruzstd(&data).expect("ruzstd decompress")
                } else {
                    zstd::stream::decode_all(&data[..]).expect("zstd decompress")
                };
                total += dec.len() as u64;
                last = dec;
            }
            if let Some(dump) = args.get(4) {
                fs::write(dump, &last).expect("write dump");
            }
            print_decompress(iters, &last, total);
        }
        "ruzstd_stream_dec" | "zstd_stream_dec" => {
            let data = fs::read(&args[2]).expect("read input");
            let iters = arg_usize(&args, 3, 1);
            let chunk = arg_usize(&args, 4, 65536).max(1);
            let mut last = Vec::new();
            let mut total: u64 = 0;
            for _ in 0..iters {
                let dec = if mode == "ruzstd_stream_dec" {
                    stream_decompress_ruzstd(&data, chunk).expect("ruzstd stream decompress")
                } else {
                    stream_decompress_zstd(&data, chunk).expect("zstd stream decompress")
                };
                total += dec.len() as u64;
                last = dec;
            }
            if let Some(dump) = args.get(5) {
                fs::write(dump, &last).expect("write dump");
            }
            print_decompress(iters, &last, total);
        }
        "zstd_comp" | "zstd_comp_chk" => {
            let level: i32 = args[2].parse().expect("level");
            let data = fs::read(&args[3]).expect("read input");
            let iters = arg_usize(&args, 4, 1);
            let mut last = Vec::new();
            for _ in 0..iters {
                let mut c = zstd::bulk::Compressor::new(level).expect("compressor");
                c.set_parameter(zstd::zstd_safe::CParameter::ChecksumFlag(mode == "zstd_comp_chk"))
                    .expect("checksum");
                last = c.compress(&data).expect("zstd compress");
            }
            if let Some(dump) = args.get(5) {
                fs::write(dump, &last).expect("write dump");
            }
            print_compress(level, iters, &data);
        }
        "zstd_stream_comp" | "zstd_stream_comp_chk" => {
            let level: i32 = args[2].parse().expect("level");
            let data = fs::read(&args[3]).expect("read input");
            let iters = arg_usize(&args, 4, 1);
            let chunk = arg_usize(&args, 5, 65536).max(1);
            let mut last = Vec::new();
            for _ in 0..iters {
                last = stream_compress_zstd(&data, level, chunk, mode == "zstd_stream_comp_chk");
            }
            if let Some(dump) = args.get(6) {
                fs::write(dump, &last).expect("write dump");
            }
            print_compress(level, iters, &data);
        }
        "ruzstd_comp" => {
            let data = fs::read(&args[2]).expect("read input");
            let iters = arg_usize(&args, 3, 1);
            let mut last = Vec::new();
            for _ in 0..iters {
                last = ruzstd::encoding::compress_to_vec(
                    &data[..],
                    ruzstd::encoding::CompressionLevel::Fastest,
                );
            }
            if let Some(dump) = args.get(4) {
                fs::write(dump, &last).expect("write dump");
            }
            print_compress(1, iters, &data);
        }
        _ => {
            eprintln!("unknown mode: {mode}");
            std::process::exit(1);
        }
    }
}
