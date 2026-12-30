//! Reference side of the adb_proto head-to-head: the same three workloads as
//! `../pion_bench`, with libadb 0.7.0 (`Packet::decode`, `Checksum`, shell v2
//! `FrameDecoder`) and the stream multiplexer's `Routes` algorithm (HashMap based,
//! as in the reference Rust multiplexer). Prints one digest line; the Pion side
//! must print the same bytes.
use std::collections::HashMap;

use bytes::{Bytes, BytesMut};
use libadb::protocol::{Checksum, Command, Packet};
use libadb::shell::v2::FrameDecoder;

const CNXN: u32 = 0x4e58_4e43;
const OPEN: u32 = 0x4e45_504f;
const OKAY: u32 = 0x5941_4b4f;
const CLSE: u32 = 0x4553_4c43;
const WRTE: u32 = 0x4554_5257;
const MAX_PAYLOAD: u32 = 1024 * 1024;

struct Rng(u32);
impl Rng {
    fn next(&mut self) -> u32 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.0 = x;
        x
    }
}

fn put_header(out: &mut Vec<u8>, cmd: u32, a0: u32, a1: u32, len: u32, check: u32) {
    for v in [cmd, a0, a1, len, check, cmd ^ 0xffff_ffff] {
        out.extend_from_slice(&v.to_le_bytes());
    }
}

fn fill(buf: &mut [u8], seed: u32) {
    for (i, b) in buf.iter_mut().enumerate() {
        *b = (i as u32).wrapping_mul(31).wrapping_add(seed) as u8;
    }
}

/// 100,000 packets (3 of 4 carry 64 bytes, 1 of 4 carries 4 KiB; every other one
/// checksummed), encoded into one stream, then decoded from 16 KiB reads.
fn frames(n: u32) -> String {
    let mut p64 = [0u8; 64];
    let mut p4k = vec![0u8; 4096];
    fill(&mut p64, 1);
    fill(&mut p4k, 2);
    let mut wire: Vec<u8> = Vec::with_capacity(n as usize * 1100);
    for i in 0..n {
        let data: &[u8] = if i % 4 == 3 { &p4k } else { &p64 };
        let cmd = if i % 2 == 0 { WRTE } else { OKAY };
        let cs = if i % 2 == 0 { Checksum::Compute } else { Checksum::Skip };
        put_header(&mut wire, cmd, i, i ^ 0x5a5a, data.len() as u32, cs.of(data));
        wire.extend_from_slice(data);
    }
    let mut buf = BytesMut::with_capacity(1 << 20);
    let (mut count, mut sum_a, mut sum_len, mut mix) = (0u32, 0u32, 0u32, 0u32);
    let mut off = 0;
    while off < wire.len() {
        let end = (off + 16384).min(wire.len());
        buf.extend_from_slice(&wire[off..end]);
        off = end;
        while let Some(p) = Packet::decode(&mut buf, MAX_PAYLOAD).expect("valid stream") {
            count += 1;
            sum_a = sum_a.wrapping_add(p.arg0 ^ p.arg1);
            sum_len = sum_len.wrapping_add(p.data.len() as u32);
            let d = &p.data;
            if !d.is_empty() {
                mix = mix.wrapping_mul(31).wrapping_add(d[0] as u32 ^ ((d[d.len() - 1] as u32) << 8));
            }
            if p.command == Command::Close {
                count = 0;
            }
        }
    }
    format!("frames count={count} args={sum_a} bytes={sum_len} mix={mix} wire={}", wire.len())
}

#[derive(Debug, Clone, PartialEq, Eq)]
struct MPacket {
    cmd: u32,
    arg0: u32,
    arg1: u32,
    data: Bytes,
}

/// The multiplexer's routing table, as in the reference Rust implementation.
#[derive(Default)]
struct Routes {
    next: u32,
    ours: HashMap<u32, (u64, u32)>,
    theirs: HashMap<(u64, u32), u32>,
    device: HashMap<u32, u32>,
    sessions: HashMap<u64, ()>,
    reverse: Option<u64>,
}

impl Routes {
    fn ours_for(&mut self, session: u64, theirs: u32) -> u32 {
        if let Some(ours) = self.theirs.get(&(session, theirs)) {
            return *ours;
        }
        loop {
            self.next = self.next.wrapping_add(1);
            if self.next != 0 && !self.ours.contains_key(&self.next) {
                break;
            }
        }
        let ours = self.next;
        self.ours.insert(ours, (session, theirs));
        self.theirs.insert((session, theirs), ours);
        ours
    }

    fn forget(&mut self, ours: u32) {
        if let Some((session, theirs)) = self.ours.remove(&ours) {
            self.theirs.remove(&(session, theirs));
        }
        self.device.remove(&ours);
    }

    fn of_session(&mut self, session: u64, p: MPacket) -> Option<MPacket> {
        match p.cmd {
            OPEN => {
                if p.data.starts_with(b"reverse:") {
                    self.reverse = Some(session);
                }
                let ours = self.ours_for(session, p.arg0);
                Some(MPacket { arg0: ours, ..p })
            }
            OKAY | WRTE | CLSE => {
                if p.arg0 == 0 {
                    return Some(p);
                }
                let ours = match self.theirs.get(&(session, p.arg0)) {
                    Some(ours) => *ours,
                    None if p.cmd == OKAY => self.ours_for(session, p.arg0),
                    None => return None,
                };
                if p.cmd == OKAY {
                    self.device.insert(ours, p.arg1);
                }
                if p.cmd == CLSE {
                    self.forget(ours);
                }
                Some(MPacket { arg0: ours, ..p })
            }
            _ => None,
        }
    }

    fn of_device(&mut self, p: MPacket) -> Result<(u64, MPacket), Option<MPacket>> {
        match p.cmd {
            OPEN => match self.reverse.filter(|s| self.sessions.contains_key(s)) {
                Some(session) => Ok((session, p)),
                None => Err(Some(MPacket { cmd: CLSE, arg0: 0, arg1: p.arg0, data: Bytes::new() })),
            },
            OKAY | WRTE | CLSE => match self.ours.get(&p.arg1).copied() {
                Some((session, theirs)) => {
                    if p.cmd == OKAY {
                        self.device.insert(p.arg1, p.arg0);
                    }
                    if p.cmd == CLSE {
                        self.forget(p.arg1);
                    }
                    Ok((session, MPacket { arg1: theirs, ..p }))
                }
                None if p.cmd != CLSE && p.arg1 != 0 => {
                    Err(Some(MPacket { cmd: CLSE, arg0: p.arg1, arg1: p.arg0, data: Bytes::new() }))
                }
                None => Err(None),
            },
            _ => Err(None),
        }
    }
}

/// 100,000 routed frames: 8 sessions x 64 streams, client writes and device
/// writes/OKAYs interleaved, a stream closed and reopened every 997 frames.
/// `shared`: every frame's payload is a refcounted handle to one buffer instead of a fresh
/// 64-byte copy (routing cost alone).
fn mux(n: u32, shared: bool) -> String {
    const SESSIONS: u32 = 8;
    const STREAMS: u32 = 64;
    let mut r = Routes::default();
    for s in 1..=SESSIONS as u64 {
        r.sessions.insert(s, ());
    }
    let mut payload = [0u8; 64];
    fill(&mut payload, 3);
    let shared_payload = Bytes::copy_from_slice(&payload);
    let frame_payload = || if shared { shared_payload.clone() } else { Bytes::copy_from_slice(&payload) };
    let mut ours = vec![0u32; (SESSIONS * STREAMS) as usize];
    let mut devs = vec![0u32; (SESSIONS * STREAMS) as usize];
    let mut dev_id = 100_000u32;
    let (mut to_dev, mut to_sess, mut replies, mut sum) = (0u32, 0u32, 0u32, 0u32);
    for s in 0..SESSIONS {
        for k in 0..STREAMS {
            let p = MPacket { cmd: OPEN, arg0: k + 1, arg1: 0, data: Bytes::copy_from_slice(b"shell:\0") };
            let o = r.of_session(s as u64 + 1, p).expect("open");
            ours[(s * STREAMS + k) as usize] = o.arg0;
            dev_id += 1;
            devs[(s * STREAMS + k) as usize] = dev_id;
            let ok = MPacket { cmd: OKAY, arg0: dev_id, arg1: o.arg0, data: Bytes::new() };
            if let Ok((_, q)) = r.of_device(ok) {
                sum = sum.wrapping_add(q.arg1);
            }
        }
    }
    let mut rng = Rng(0x1234_5678);
    for i in 0..n {
        let x = rng.next();
        let s = x % SESSIONS;
        let k = (x >> 8) % STREAMS;
        let slot = (s * STREAMS + k) as usize;
        let session = s as u64 + 1;
        if i % 997 == 996 {
            let c = MPacket { cmd: CLSE, arg0: k + 1, arg1: devs[slot], data: Bytes::new() };
            if let Some(q) = r.of_session(session, c) {
                to_dev += 1;
                sum = sum.wrapping_add(q.arg0);
            }
            let p = MPacket { cmd: OPEN, arg0: k + 1, arg1: 0, data: Bytes::copy_from_slice(b"shell:\0") };
            let o = r.of_session(session, p).expect("reopen");
            ours[slot] = o.arg0;
            dev_id += 1;
            devs[slot] = dev_id;
            if let Ok((_, q)) = r.of_device(MPacket { cmd: OKAY, arg0: dev_id, arg1: o.arg0, data: Bytes::new() }) {
                sum = sum.wrapping_add(q.arg1);
            }
            continue;
        }
        match i % 3 {
            0 => {
                let p = MPacket { cmd: WRTE, arg0: k + 1, arg1: devs[slot], data: frame_payload() };
                match r.of_session(session, p) {
                    Some(q) => {
                        to_dev += 1;
                        sum = sum.wrapping_add(q.arg0 ^ q.data.len() as u32);
                    }
                    None => replies += 1,
                }
            }
            1 => {
                let p = MPacket { cmd: WRTE, arg0: devs[slot], arg1: ours[slot], data: frame_payload() };
                match r.of_device(p) {
                    Ok((t, q)) => {
                        to_sess += 1;
                        sum = sum.wrapping_add(q.arg1 ^ t as u32);
                    }
                    Err(Some(_)) => replies += 1,
                    Err(None) => {}
                }
            }
            _ => {
                // A WRTE for a stream nobody has: closed back.
                let p = MPacket { cmd: OKAY, arg0: 9, arg1: 0x4000_0000 | x, data: Bytes::new() };
                match r.of_device(p) {
                    Ok((t, q)) => {
                        to_sess += 1;
                        sum = sum.wrapping_add(q.arg1 ^ t as u32);
                    }
                    Err(Some(q)) => {
                        replies += 1;
                        sum = sum.wrapping_add(q.arg0);
                    }
                    Err(None) => {}
                }
            }
        }
    }
    let _ = CNXN;
    format!("mux to_device={to_dev} to_session={to_sess} replies={replies} sum={sum} streams={}", r.ours.len())
}

/// 50,000 shell v2 frames (ids 0..5, 16..4111 bytes), encoded into one stream and
/// decoded through a 64 KiB receive buffer filled 16 KiB at a time.
fn shell(n: u32) -> String {
    let mut rng = Rng(0x9e37_79b9);
    let mut src = vec![0u8; 4112];
    fill(&mut src, 4);
    let mut wire: Vec<u8> = Vec::with_capacity(n as usize * 2100);
    for _ in 0..n {
        let x = rng.next();
        let len = 16 + (x % 4096) as usize;
        let id = ((x >> 16) % 6) as u8;
        wire.push(id);
        wire.extend_from_slice(&(len as u32).to_le_bytes());
        wire.extend_from_slice(&src[..len]);
    }
    let mut rx = vec![0u8; 65536];
    let mut d = FrameDecoder::new();
    let (mut count, mut ids, mut bytes, mut mix) = (0u32, 0u32, 0u32, 0u32);
    let mut off = 0;
    loop {
        d.compact(&mut rx);
        let tail = d.tail();
        let take = (rx.len() - tail).min(16384).min(wire.len() - off);
        if take == 0 && off == wire.len() {
            // Drain what is left.
            while let Some((id, p)) = d.try_next_raw_ref(&rx).expect("frame") {
                count += 1;
                ids = ids.wrapping_add(id as u32);
                bytes = bytes.wrapping_add(p.len() as u32);
                mix = mix.wrapping_mul(31).wrapping_add(p[0] as u32 ^ ((p[p.len() - 1] as u32) << 8));
            }
            break;
        }
        rx[tail..tail + take].copy_from_slice(&wire[off..off + take]);
        off += take;
        d.commit(take);
        while let Some((id, p)) = d.try_next_raw_ref(&rx).expect("frame") {
            count += 1;
            ids = ids.wrapping_add(id as u32);
            bytes = bytes.wrapping_add(p.len() as u32);
            mix = mix.wrapping_mul(31).wrapping_add(p[0] as u32 ^ ((p[p.len() - 1] as u32) << 8));
        }
    }
    format!("shell count={count} ids={ids} bytes={bytes} mix={mix} wire={}", wire.len())
}

fn main() {
    let mode = std::env::args().nth(1).unwrap_or_default();
    // Each pass is the full workload from scratch; passes keep every run above ~100 ms.
    let (passes, f): (u32, fn() -> String) = match mode.as_str() {
        "frames" => (3, || frames(100_000)),
        "mux" => (20, || mux(100_000, false)),
        "mux_shared" => (20, || mux(100_000, true)),
        "shell" => (3, || shell(50_000)),
        _ => {
            eprintln!("usage: adb-proto-bench-rust frames|mux|mux_shared|shell");
            std::process::exit(2);
        }
    };
    let mut line = String::new();
    for _ in 0..passes {
        line = f();
    }
    println!("{line} passes={passes}");
}
