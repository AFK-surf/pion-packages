//! Standalone Rust baseline matching `packages/h264`:
//! Annex-B scan, EPB encode/strip, SEI user_data_unregistered build/insert/find, AVCC round-trip.

use std::hint::black_box;

fn add_epb(payload: &[u8]) -> Vec<u8> {
    if payload.len() < 3 {
        return payload.to_vec();
    }
    let mut zeros = 0usize;
    let mut extra = 0usize;
    for &b in payload {
        if zeros >= 2 && b <= 3 {
            extra += 1;
            zeros = 0;
        }
        zeros = if b == 0 { zeros + 1 } else { 0 };
    }
    if extra == 0 {
        return payload.to_vec();
    }
    let mut out = Vec::with_capacity(payload.len() + extra);
    zeros = 0;
    for &b in payload {
        if zeros >= 2 && b <= 3 {
            out.push(0x03);
            zeros = 0;
        }
        out.push(b);
        zeros = if b == 0 { zeros + 1 } else { 0 };
    }
    out
}

fn strip_epb_slice(data: &[u8], start: usize, end: usize) -> Vec<u8> {
    let s = start.min(data.len());
    let e = end.min(data.len()).max(s);
    let slice = &data[s..e];
    let mut zeros = 0usize;
    let mut removed = 0usize;
    for &b in slice {
        if zeros >= 2 && b == 3 {
            removed += 1;
            zeros = 0;
        } else if b == 0 {
            zeros += 1;
        } else {
            zeros = 0;
        }
    }
    if removed == 0 {
        return slice.to_vec();
    }
    let mut out = Vec::with_capacity(slice.len() - removed);
    zeros = 0;
    for &b in slice {
        if zeros >= 2 && b == 3 {
            zeros = 0;
        } else {
            out.push(b);
            zeros = if b == 0 { zeros + 1 } else { 0 };
        }
    }
    out
}

fn find_start_code(buf: &[u8], from: usize) -> Option<(usize, usize)> {
    let n = buf.len();
    let mut i = from;
    while i + 2 < n {
        let b2 = buf[i + 2];
        if b2 > 1 {
            i += 3;
        } else if b2 == 1 {
            if buf[i] == 0 && buf[i + 1] == 0 {
                if i > from && buf[i - 1] == 0 {
                    return Some((i - 1, 4));
                }
                return Some((i, 3));
            }
            i += 3;
        } else {
            if i + 3 < n && buf[i] == 0 && buf[i + 1] == 0 && buf[i + 3] == 1 {
                return Some((i, 4));
            }
            i += 1;
        }
    }
    None
}

struct NalUnit {
    nal_unit_type: u8,
    offset: usize,
    length: usize,
}

fn scan_annexb(buf: &[u8]) -> Vec<NalUnit> {
    let mut out = Vec::new();
    let mut sc = find_start_code(buf, 0);
    while let Some((sc_pos, sc_len)) = sc {
        let nal_start = sc_pos + sc_len;
        let next = find_start_code(buf, nal_start);
        let nal_end = next.map_or(buf.len(), |(p, _)| p);
        if nal_end > nal_start {
            out.push(NalUnit {
                nal_unit_type: buf[nal_start] & 0x1F,
                offset: nal_start,
                length: nal_end - nal_start,
            });
        }
        sc = next;
    }
    out
}

fn insert_before_vcl(annexb: &[u8], prefix_nal: &[u8]) -> Vec<u8> {
    if prefix_nal.is_empty() {
        return annexb.to_vec();
    }
    let mut insert_at = annexb.len();
    let mut sc = find_start_code(annexb, 0);
    while let Some((sc_pos, sc_len)) = sc {
        let nal_start = sc_pos + sc_len;
        let next = find_start_code(annexb, nal_start);
        let nal_end = next.map_or(annexb.len(), |(p, _)| p);
        if nal_end > nal_start {
            let t = annexb[nal_start] & 0x1F;
            if (1..=5).contains(&t) {
                insert_at = sc_pos;
                break;
            }
        }
        sc = next;
    }
    let mut out = Vec::with_capacity(annexb.len() + prefix_nal.len());
    out.extend_from_slice(&annexb[..insert_at]);
    out.extend_from_slice(prefix_nal);
    out.extend_from_slice(&annexb[insert_at..]);
    out
}

fn write_sei_varint(out: &mut Vec<u8>, mut v: usize) {
    while v >= 255 {
        out.push(0xFF);
        v -= 255;
    }
    out.push(v as u8);
}

fn build_user_data_unregistered_nal(uuid16: &[u8], user_data: &[u8]) -> Vec<u8> {
    let mut rbsp = Vec::with_capacity(4 + 16 + user_data.len());
    write_sei_varint(&mut rbsp, 5);
    write_sei_varint(&mut rbsp, 16 + user_data.len());
    rbsp.extend_from_slice(uuid16);
    rbsp.extend_from_slice(user_data);
    rbsp.push(0x80);
    let escaped = add_epb(&rbsp);
    let mut out = Vec::with_capacity(5 + escaped.len());
    out.extend_from_slice(&[0x00, 0x00, 0x00, 0x01, 0x06]);
    out.extend_from_slice(&escaped);
    out
}

fn read_sei_varint(rbsp: &[u8], mut pos: usize) -> Option<(usize, usize)> {
    let mut total = 0usize;
    loop {
        let &b = rbsp.get(pos)?;
        pos += 1;
        total += b as usize;
        if b != 0xFF {
            return Some((total, pos));
        }
    }
}

fn find_user_data_unregistered(buf: &[u8], uuid16: &[u8]) -> Option<usize> {
    for u in scan_annexb(buf) {
        if u.nal_unit_type == 6 && u.length > 1 {
            let rbsp = strip_epb_slice(buf, u.offset + 1, u.offset + u.length);
            let mut pos = 0usize;
            while pos < rbsp.len() {
                if rbsp[pos] == 0x80 && rbsp[pos + 1..].iter().all(|&b| b == 0) {
                    break;
                }
                let (ptype, p1) = read_sei_varint(&rbsp, pos)?;
                let (psize, p2) = read_sei_varint(&rbsp, p1)?;
                let end = p2 + psize;
                if end > rbsp.len() {
                    return None;
                }
                if ptype == 5 && psize >= 16 && &rbsp[p2..p2 + 16] == uuid16 {
                    return Some(psize - 16);
                }
                pos = end;
            }
        }
    }
    None
}

fn annexb_to_avcc(annexb: &[u8]) -> Vec<u8> {
    let units = scan_annexb(annexb);
    let total: usize = units.iter().map(|u| 4 + u.length).sum();
    let mut out = Vec::with_capacity(total);
    for u in units {
        out.extend_from_slice(&(u.length as u32).to_be_bytes());
        out.extend_from_slice(&annexb[u.offset..u.offset + u.length]);
    }
    out
}

fn avcc_to_annexb(avcc: &[u8]) -> Vec<u8> {
    let mut pos = 0usize;
    let mut out = Vec::with_capacity(avcc.len());
    while pos < avcc.len() {
        let len = u32::from_be_bytes(avcc[pos..pos + 4].try_into().unwrap()) as usize;
        pos += 4;
        out.extend_from_slice(&[0x00, 0x00, 0x00, 0x01]);
        out.extend_from_slice(&avcc[pos..pos + len]);
        pos += len;
    }
    out
}

fn make_idr_payload(size: usize) -> Vec<u8> {
    let mut b = vec![0u8; size];
    b[0] = 0x65;
    b[1] = 0x88;
    b[2] = 0x84;
    let mut x = 13i32;
    for i in 3..size {
        if i % 47 == 0 && i + 3 < size {
            b[i] = 0x00;
            b[i + 1] = 0x00;
            b[i + 2] = 0x03;
            b[i + 3] = (x & 0x03) as u8;
        } else if i % 47 != 1 && i % 47 != 2 && i % 47 != 3 {
            x = (x * 73 + 19) & 0xFF;
            b[i] = x as u8;
        }
    }
    b
}

fn main() {
    let iters = 20_000usize;
    let sps = [0x00u8, 0x00, 0x00, 0x01, 0x67, 0x64, 0x00, 0x28, 0xAC, 0xD9, 0x40, 0x78];
    let pps = [0x00u8, 0x00, 0x01, 0x68, 0xEB, 0xE3, 0xCB, 0x22, 0xC0];
    let idr_raw = make_idr_payload(1024);
    let mut frame = Vec::new();
    frame.extend_from_slice(&sps);
    frame.extend_from_slice(&pps);
    frame.extend_from_slice(&[0x00, 0x00, 0x00, 0x01]);
    frame.extend_from_slice(&idr_raw);
    let uuid = [
        0x00u8, 0x11, 0x22, 0x33, 0x44, 0x55, 0x46, 0x77,
        0x88, 0x99, 0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF,
    ];
    let user_data = [0x00u8, 0x00, 0x00, 0x01, 0xAA, 0xBB, 0x00, 0x00, 0x03, 0xCC, 0xDD, 0xEE];

    let mut checksum = 0i64;
    for _ in 0..iters {
        let sei = build_user_data_unregistered_nal(black_box(&uuid), black_box(&user_data));
        let with_sei = insert_before_vcl(black_box(&frame), &sei);
        let units = scan_annexb(&with_sei);
        let found = find_user_data_unregistered(&with_sei, &uuid).unwrap_or(0);
        let unesc = strip_epb_slice(black_box(&idr_raw), 0, idr_raw.len());
        let reesc = add_epb(&unesc);
        let avcc = annexb_to_avcc(&with_sei);
        let back = avcc_to_annexb(&avcc);
        checksum += units.len() as i64
            + found as i64
            + unesc.len() as i64
            + reesc.len() as i64
            + back.len() as i64;
    }
    println!("iters={} frame_bytes={} checksum={}", iters, frame.len(), checksum);
}
