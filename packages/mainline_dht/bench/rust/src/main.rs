//! Rust reference for packages/mainline_dht/bench (n0-mainline 0.6.0).
//! Modes: `krpc` (100,000 KRPC encode + decode), `routing` (10,000 closest-20
//! lookups over 256 nodes), `bep44` (1,000 BEP 44 sign + verify).
#![allow(dead_code)]
mod internal;
mod messages;

use messages::*;
use n0_mainline::{ClosestNodes, Id, MutableItem, Node, SigningKey};
use std::net::{Ipv4Addr, SocketAddrV4};

struct Xs(u64);
impl Xs {
    fn next(&mut self) -> u64 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.0 = x;
        x
    }
    fn id(&mut self) -> Id {
        let mut b = [0u8; 20];
        b[0..8].copy_from_slice(&self.next().to_be_bytes());
        b[8..16].copy_from_slice(&self.next().to_be_bytes());
        b[16..20].copy_from_slice(&self.next().to_be_bytes()[0..4]);
        Id::from(b)
    }
}

fn fnv(mut h: u64, b: &[u8]) -> u64 {
    for &x in b {
        h = (h ^ x as u64).wrapping_mul(0x100000001B3);
    }
    h
}

fn addr(a: u8, b: u8, c: u8, d: u8, port: u16) -> SocketAddrV4 {
    SocketAddrV4::new(Ipv4Addr::new(a, b, c, d), port)
}

fn bytes(n: usize, base: usize) -> Box<[u8]> {
    (0..n).map(|j| ((base + j) & 255) as u8).collect()
}

fn message(i: usize, x: &mut Xs) -> Message {
    let lo = (i & 255) as u8;
    let mid = ((i >> 8) & 255) as u8;
    let req = |rt: RequestTypeSpecific, x: &mut Xs| MessageType::Request(RequestSpecific { requester_id: x.id(), request_type: rt });
    let nodes = |n: usize, x: &mut Xs| -> Box<[Node]> { (0..n).map(|j| Node::new(x.id(), addr(10, 1, j as u8, lo, 6881 + j as u16))).collect() };
    let message_type = match i % 10 {
        0 => req(RequestTypeSpecific::Ping, x),
        1 => MessageType::Response(ResponseSpecific::Ping(PingResponseArguments { responder_id: x.id() })),
        2 => {
            let t = x.id();
            req(RequestTypeSpecific::FindNode(FindNodeRequestArguments { target: t }), x)
        }
        3 => {
            let id = x.id();
            MessageType::Response(ResponseSpecific::FindNode(FindNodeResponseArguments { responder_id: id, nodes: nodes(8, x) }))
        }
        4 => {
            let t = x.id();
            req(RequestTypeSpecific::GetPeers(GetPeersRequestArguments { info_hash: t }), x)
        }
        5 => MessageType::Response(ResponseSpecific::GetPeers(GetPeersResponseArguments {
            responder_id: x.id(),
            token: Box::new([lo, 1, 2, 3]),
            nodes: None,
            values: (0..4).map(|j| addr(10, 2, j as u8, lo, 1000 + j as u16)).collect(),
        })),
        6 => {
            let t = x.id();
            req(RequestTypeSpecific::GetValue(GetValueRequestArguments { target: t, seq: Some(i as i64), salt: None }), x)
        }
        7 => {
            let id = x.id();
            let n = nodes(4, x);
            let mut k = [0u8; 32];
            k.copy_from_slice(&bytes(32, 0));
            let mut sig = [0u8; 64];
            sig.copy_from_slice(&bytes(64, i));
            MessageType::Response(ResponseSpecific::GetMutable(GetMutableResponseArguments {
                responder_id: id,
                token: Box::new([lo, 1, 2, 3]),
                nodes: Some(n),
                v: bytes(64, i),
                k,
                seq: i as i64,
                sig,
            }))
        }
        8 => {
            let t = x.id();
            let mut k = [0u8; 32];
            k.copy_from_slice(&bytes(32, 0));
            let mut sig = [0u8; 64];
            sig.copy_from_slice(&bytes(64, i));
            req(
                RequestTypeSpecific::Put(PutRequest {
                    token: Box::new([lo, 1, 2, 3]),
                    put_request_type: PutRequestSpecific::PutMutable(PutMutableRequestArguments {
                        target: t,
                        v: bytes(64, i),
                        k,
                        seq: i as i64,
                        sig,
                        salt: Some(Box::new(*b"salt")),
                        cas: Some(i as i64 - 1),
                    }),
                }),
                x,
            )
        }
        _ => MessageType::Error(ErrorSpecific { code: 201, description: "A Generic Error Ocurred".to_string() }),
    };
    Message {
        transaction_id: i as u32,
        version: Some([82, 83, 0, 6]),
        requester_ip: if i % 10 == 1 || i % 10 == 3 { Some(addr(10, 0, mid, lo, 6881)) } else { None },
        read_only: i % 3 == 0,
        message_type,
    }
}

fn krpc() {
    let mut x = Xs(0x9E3779B97F4A7C15);
    let (mut h, mut total, mut bad, mut nodes) = (0xCBF29CE484222325u64, 0usize, 0usize, 0usize);
    for i in 0..100_000 {
        let m = message(i, &mut x);
        let b = m.to_bytes().expect("encode");
        h = fnv(h, &b);
        total += b.len();
        match Message::from_bytes(&b) {
            Ok(back) => {
                if back.transaction_id != i as u32 {
                    bad += 1;
                }
                nodes += back.get_closer_nodes().map_or(0, |n| n.len());
            }
            Err(_) => bad += 1,
        }
    }
    println!("krpc 100000 bytes {total} nodes {nodes} bad {bad} hash {h}");
}

fn routing() {
    let mut x = Xs(0x2545F4914F6CDD1D);
    let nodes: Vec<Node> = (0..256).map(|j| Node::new(x.id(), addr(10, (j >> 8) as u8, (j & 255) as u8, 1, 6881))).collect();
    let mut h = 0xCBF29CE484222325u64;
    for _ in 0..10_000 {
        let target = x.id();
        let mut c = ClosestNodes::new(target);
        for n in &nodes {
            c.add(n.clone());
        }
        for n in c.nodes().iter().take(20) {
            h = fnv(h, n.id().as_bytes());
        }
    }
    println!("routing 10000 hash {h}");
}

fn signable(seq: i64, value: &[u8], salt: Option<&[u8]>) -> Vec<u8> {
    let mut s = vec![];
    if let Some(salt) = salt {
        s.extend(format!("4:salt{}:", salt.len()).into_bytes());
        s.extend(salt);
    }
    s.extend(format!("3:seqi{}e1:v{}:", seq, value.len()).into_bytes());
    s.extend(value);
    s
}

fn bep44() {
    let mut x = Xs(0x1234567887654321);
    let signers: Vec<SigningKey> = (0..10)
        .map(|_| {
            let mut s = [0u8; 32];
            for k in 0..4 {
                s[k * 8..k * 8 + 8].copy_from_slice(&x.next().to_be_bytes());
            }
            SigningKey::from_bytes(&s)
        })
        .collect();
    let (mut h, mut ok) = (0xCBF29CE484222325u64, 0usize);
    for i in 0..1000usize {
        let value = bytes(100, i);
        let salt: Option<&[u8]> = if i % 2 == 1 { Some(b"bench") } else { None };
        let item = MutableItem::new(&signers[i % 10], &value, i as i64, salt);
        h = fnv(h, item.signature());
        h = fnv(h, item.target().as_bytes());
        let key = ed25519_dalek::VerifyingKey::from_bytes(item.key()).expect("key");
        let sig = ed25519_dalek::Signature::from_bytes(item.signature());
        use ed25519_dalek::Verifier;
        if key.verify(&signable(item.seq(), item.value(), item.salt()), &sig).is_ok() {
            ok += 1;
        }
    }
    println!("bep44 1000 verified {ok} hash {h}");
}

fn main() {
    match std::env::args().nth(1).as_deref() {
        Some("krpc") => krpc(),
        Some("routing") => routing(),
        Some("bep44") => bep44(),
        _ => {
            krpc();
            routing();
            bep44();
        }
    }
}
