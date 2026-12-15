use ogg::reading::PacketReader;
use ogg::writing::{PacketWriteEndInfo, PacketWriter};
use std::env;
use std::fs;
use std::io::Cursor;

fn fnv64_bytes(mut h: u64, b: &[u8]) -> u64 {
    for &byte in b {
        h = (h ^ (byte as u64)).wrapping_mul(0x100000001b3);
    }
    h
}

fn make_packets() -> Vec<(Vec<u8>, u32, u8, u64)> {
    let mut pkts = Vec::with_capacity(2000);
    for i in 0..2000usize {
        let serial: u32 = if (i % 5) == 0 { 0x200 } else { 0x100 };
        let len: usize = if i == 0 {
            0
        } else if i == 1 {
            254
        } else if i == 2 {
            255
        } else if i == 3 {
            256
        } else if i == 4 {
            510
        } else if i == 5 {
            65025
        } else if (i % 250) == 10 {
            70_000
        } else {
            400 + ((i * 173) % 2400)
        };
        let mut b = vec![0u8; len];
        for j in 0..len {
            b[j] = ((j * 31 + i * 17 + 7) & 0xFF) as u8;
        }
        let end_kind: u8 = if i == 1995 || i == 1999 {
            2
        } else if (i % 4) == 3 {
            1
        } else {
            0
        };
        let gp = ((i + 1) * 960) as u64;
        pkts.push((b, serial, end_kind, gp));
    }
    pkts
}

fn make_write_packets() -> Vec<(Vec<u8>, u32, u8, u64)> {
    let mut pkts = Vec::with_capacity(2000);
    for i in 0..2000usize {
        let len: usize = if (i % 250) == 10 {
            70_000
        } else {
            400 + ((i * 173) % 1400)
        };
        let mut b = vec![0u8; len];
        for j in 0..len {
            b[j] = ((j * 29 + i * 13 + 3) & 0xFF) as u8;
        }
        let end_kind: u8 = if i == 1999 {
            2
        } else if (i % 2) == 1 || len >= 4096 {
            1
        } else {
            0
        };
        let gp = ((i + 1) * 960) as u64;
        pkts.push((b, 0x100, end_kind, gp));
    }
    pkts
}

fn encode_all(pkts: &[(Vec<u8>, u32, u8, u64)]) -> Vec<u8> {
    let mut w = PacketWriter::new(Vec::with_capacity(4 * 1024 * 1024));
    for (data, serial, end_kind, gp) in pkts {
        let info = match end_kind {
            2 => PacketWriteEndInfo::EndStream,
            1 => PacketWriteEndInfo::EndPage,
            _ => PacketWriteEndInfo::NormalPacket,
        };
        w.write_packet(data.as_slice(), *serial, info, *gp)
            .expect("write_packet failed");
    }
    w.into_inner()
}

fn decode_summary(stream: &[u8]) -> (usize, usize, usize, usize, u64, u64) {
    let mut r = PacketReader::new(Cursor::new(stream));
    let mut c1 = 0usize;
    let mut c2 = 0usize;
    let mut b1 = 0usize;
    let mut b2 = 0usize;
    let mut h1 = 0xcbf29ce484222325u64;
    let mut h2 = 0xcbf29ce484222325u64;
    while let Some(p) = r.read_packet().expect("read_packet failed") {
        if p.stream_serial() == 0x100 {
            c1 += 1;
            b1 += p.data.len();
            h1 = (h1 ^ (p.data.len() as u64)).wrapping_mul(0x100000001b3);
            h1 = fnv64_bytes(h1, &p.data);
        } else if p.stream_serial() == 0x200 {
            c2 += 1;
            b2 += p.data.len();
            h2 = (h2 ^ (p.data.len() as u64)).wrapping_mul(0x100000001b3);
            h2 = fnv64_bytes(h2, &p.data);
        } else {
            panic!("unexpected stream serial: {}", p.stream_serial());
        }
    }
    (c1, c2, b1, b2, h1, h2)
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 2 {
        eprintln!("usage: ogg_rust_bench <write-wire|verify-wire|write|read|roundtrip> [args]");
        std::process::exit(2);
    }
    let cmd = args[1].as_str();
    if cmd == "write-wire" {
        let pkts = make_packets();
        let wire = encode_all(&pkts);
        fs::write(&args[2], &wire).expect("write failed");
        return;
    }
    if cmd == "verify-wire" {
        let wire = fs::read(&args[2]).expect("read failed");
        let (c1, c2, b1, b2, h1, h2) = decode_summary(&wire);
        println!("verify c1={c1} c2={c2} b1={b1} b2={b2} h1={h1:x} h2={h2:x}");
        return;
    }
    if cmd == "read" {
        let wire = fs::read(&args[2]).expect("read failed");
        let iters: usize = args.get(3).and_then(|s| s.parse().ok()).unwrap_or(5);
        let mut total_pkts = 0usize;
        let mut total_bytes = 0usize;
        let mut h1 = 0xcbf29ce484222325u64;
        let mut h2 = 0xcbf29ce484222325u64;
        for _ in 0..iters {
            let (c1, c2, b1, b2, dh1, dh2) = decode_summary(&wire);
            total_pkts += c1 + c2;
            total_bytes += b1 + b2;
            h1 = (h1 ^ dh1).wrapping_mul(0x100000001b3);
            h2 = (h2 ^ dh2).wrapping_mul(0x100000001b3);
        }
        println!("read iters={iters} pkts={total_pkts} bytes={total_bytes} h1={h1:x} h2={h2:x}");
        return;
    }
    let iters: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(5);
    match cmd {
        "write" => {
            let pkts = make_write_packets();
            let mut total_wire = 0usize;
            let mut h = 0xcbf29ce484222325u64;
            for _ in 0..iters {
                let wire = encode_all(&pkts);
                total_wire += wire.len();
                h = fnv64_bytes(h, &wire);
            }
            println!("write iters={iters} wire_bytes={total_wire} fnv={h:x}");
        }
        "roundtrip" => {
            let pkts = make_packets();
            let mut total_pkts = 0usize;
            let mut total_bytes = 0usize;
            let mut h1 = 0xcbf29ce484222325u64;
            let mut h2 = 0xcbf29ce484222325u64;
            for _ in 0..iters {
                let wire = encode_all(&pkts);
                let (c1, c2, b1, b2, dh1, dh2) = decode_summary(&wire);
                total_pkts += c1 + c2;
                total_bytes += b1 + b2;
                h1 = (h1 ^ dh1).wrapping_mul(0x100000001b3);
                h2 = (h2 ^ dh2).wrapping_mul(0x100000001b3);
            }
            println!("roundtrip iters={iters} pkts={total_pkts} bytes={total_bytes} h1={h1:x} h2={h2:x}");
        }
        _ => std::process::exit(2),
    }
}
