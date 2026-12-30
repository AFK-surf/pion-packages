//! Same workload as `../pion/src/main.pion`, on the iroh-relay 1.3.0 wire
//! code (`wire.rs`) with the relay server's routing structures
//! (`server/clients.rs`: a `DashMap` of clients and a `sent_to` map, a send
//! queue per client) and a client that queues encoded frames and events, as
//! `client/conn.rs` does. The handshake signs and verifies the challenge
//! with `iroh_base` keys exactly like `protos/handshake.rs`.

mod wire;

use std::collections::{HashSet, VecDeque};

use bytes::{Bytes, BytesMut};
use dashmap::DashMap;
use iroh_base::{EndpointId, SecretKey, Signature};
use wire::*;

const DOMAIN_SEP_CHALLENGE: &str = "iroh-relay handshake v1 challenge signature";

fn splitmix64(state: u64) -> (u64, u64) {
    let s = state.wrapping_add(0x9E3779B97F4A7C15);
    let mut z = s;
    z = (z ^ (z >> 30)).wrapping_mul(0xBF58476D1CE4E5B9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94D049BB133111EB);
    (s, z ^ (z >> 31))
}

fn fnv(mut h: u64, b: &[u8]) -> u64 {
    let mut i = 0;
    while i < b.len() {
        h = (h ^ b[i] as u64).wrapping_mul(0x100000001B3);
        i += 64;
    }
    h
}

enum ClientEvent {
    Received(EndpointId, Datagrams),
    Pong([u8; 8]),
}

struct Client {
    id: EndpointId,
    out: VecDeque<Bytes>,
    events: VecDeque<ClientEvent>,
    cache: KeyCache,
    rng: u64,
    ping: Option<[u8; 8]>,
}

impl Client {
    fn send_datagrams(&mut self, dst: EndpointId, d: Datagrams) {
        let msg = ClientToRelayMsg::Datagrams {
            dst_endpoint_id: dst,
            datagrams: d,
        };
        assert!(self.out.len() < 512);
        self.out.push_back(msg.to_bytes().freeze());
    }

    fn send_ping(&mut self) -> [u8; 8] {
        let (s, data) = splitmix64(self.rng);
        self.rng = s;
        let data = data.to_be_bytes();
        self.ping = Some(data);
        self.out
            .push_back(ClientToRelayMsg::Ping(data).to_bytes().freeze());
        data
    }

    fn handle_message(&mut self, msg: Bytes) {
        match RelayToClientMsg::from_bytes(msg, &self.cache, ProtocolVersion::V2).unwrap() {
            RelayToClientMsg::Datagrams {
                remote_endpoint_id,
                datagrams,
            } => self
                .events
                .push_back(ClientEvent::Received(remote_endpoint_id, datagrams)),
            RelayToClientMsg::Pong(data) => {
                if self.ping == Some(data) {
                    self.ping = None;
                    self.events.push_back(ClientEvent::Pong(data));
                }
            }
            RelayToClientMsg::Ping(data) => self
                .out
                .push_back(ClientToRelayMsg::Pong(data).to_bytes().freeze()),
            _ => {}
        }
    }
}

struct Conn {
    endpoint: EndpointId,
    ctrl: VecDeque<Bytes>,
    data: VecDeque<(EndpointId, Datagrams)>,
}

struct Server {
    cache: KeyCache,
    conns: Vec<Conn>,
    clients: DashMap<EndpointId, usize>,
    sent_to: DashMap<EndpointId, HashSet<EndpointId>>,
    forwarded: u64,
}

impl Server {
    fn handle_message(&mut self, conn: usize, msg: Bytes) {
        match ClientToRelayMsg::from_bytes(msg, &self.cache).unwrap() {
            ClientToRelayMsg::Datagrams {
                dst_endpoint_id,
                datagrams,
            } => {
                let src = self.conns[conn].endpoint;
                self.route(src, dst_endpoint_id, datagrams);
            }
            ClientToRelayMsg::Ping(data) => {
                self.conns[conn]
                    .ctrl
                    .push_back(Bytes::from(RelayToClientMsg::Pong(data).write_to(Vec::new())));
            }
            ClientToRelayMsg::Pong(_) => {}
        }
    }

    /// `Clients::send_packet`.
    fn route(&mut self, src: EndpointId, dst: EndpointId, data: Datagrams) {
        let Some(target) = self.clients.get(&dst).map(|c| *c) else {
            return;
        };
        let q = &mut self.conns[target].data;
        if q.len() >= 512 {
            return;
        }
        q.push_back((src, data));
        self.sent_to.entry(src).or_default().insert(dst);
    }

    fn poll_transmit(&mut self, conn: usize) -> Option<Bytes> {
        self.conns[conn].ctrl.pop_front()
    }

    fn poll_transmit_into(&mut self, conn: usize, out: &mut Vec<u8>) -> usize {
        out.clear();
        if let Some(b) = self.conns[conn].ctrl.pop_front() {
            out.extend_from_slice(&b);
            return out.len();
        }
        match self.conns[conn].data.pop_front() {
            Some((src, data)) => {
                self.forwarded += 1;
                let frame = RelayToClientMsg::Datagrams {
                    remote_endpoint_id: src,
                    datagrams: data,
                };
                let out2 = frame.write_to(std::mem::take(out));
                *out = out2;
                out.len()
            }
            None => 0,
        }
    }
}

fn main() {
    let n = 100_000usize;
    let mut server = Server {
        cache: KeyCache::new(1_048_576),
        conns: Vec::new(),
        clients: DashMap::new(),
        sent_to: DashMap::new(),
        forwarded: 0,
    };
    let mut clients: Vec<Client> = Vec::new();
    let mut ids: Vec<EndpointId> = Vec::new();
    for k in 0..4u8 {
        let sk = SecretKey::from_bytes(&[k + 1; 32]);
        // ServerChallenge -> ClientAuth (signature of derive_key(challenge)) -> verify.
        let mut challenge = [0u8; 16];
        challenge[0] = k;
        let message = blake3::derive_key(DOMAIN_SEP_CHALLENGE, &challenge);
        let sig = sk.sign(&message).to_bytes();
        let pk = sk.public();
        pk.verify(&message, &Signature::from_bytes(&sig)).unwrap();
        server.conns.push(Conn {
            endpoint: pk,
            ctrl: VecDeque::new(),
            data: VecDeque::new(),
        });
        server.clients.insert(pk, k as usize);
        clients.push(Client {
            id: pk,
            out: VecDeque::new(),
            events: VecDeque::new(),
            cache: KeyCache::new(128),
            rng: 7,
            ping: None,
        });
        ids.push(pk);
    }
    let _ = clients[0].id;
    let mut payload = vec![0u8; 1200];
    let mut out: Vec<u8> = Vec::with_capacity(70_000);
    let mut udp_buf = BytesMut::new();
    let mut udp_out = BytesMut::new();
    let mut token = [0u8; 16];
    let mut h: u64 = 0xcbf29ce484222325;
    let mut delivered = 0u64;
    let mut delivered_bytes = 0u64;
    let mut pongs = 0u64;
    let mut udp = 0u64;
    for i in 0..n {
        let src = i % 4;
        let dst = (i + 1) % 4;
        payload[0] = (i & 255) as u8;
        payload[1199] = src as u8;
        let d = Datagrams {
            ecn: Some(noq_proto::EcnCodepoint::Ect0),
            segment_size: None,
            contents: Bytes::copy_from_slice(&payload),
        };
        clients[src].send_datagrams(ids[dst], d);
        let f = clients[src].out.pop_front().unwrap();
        h = fnv(h, &f);
        server.handle_message(src, f);
        let olen = server.poll_transmit_into(dst, &mut out);
        assert!(olen > 0);
        h = fnv(h, &out[..olen]);
        clients[dst].handle_message(Bytes::copy_from_slice(&out[..olen]));
        match clients[dst].events.pop_front() {
            Some(ClientEvent::Received(_, got)) => {
                delivered += 1;
                delivered_bytes += got.contents.len() as u64;
                h = (h ^ got.contents[0] as u64).wrapping_mul(0x100000001B3);
            }
            _ => panic!("no datagram"),
        }
        if i % 10 == 0 {
            let data = clients[src].send_ping();
            let p = clients[src].out.pop_front().unwrap();
            server.handle_message(src, p);
            let p = server.poll_transmit(src).unwrap();
            h = fnv(h, &p);
            clients[src].handle_message(p);
            match clients[src].events.pop_front() {
                Some(ClientEvent::Pong(y)) if y == data => pongs += 1,
                _ => panic!("no pong"),
            }
        }
        if i % 4 == 0 {
            token[0] = (i & 255) as u8;
            to_relay(&mut udp_buf, &token, &ids[dst], 2, &payload);
            let packet = Bytes::copy_from_slice(&udp_buf);
            match read_to_relay(&packet) {
                Some(Packet::ToRelay { ecn, contents, .. }) => {
                    from_relay(&mut udp_out, &ids[src], ecn, &contents);
                    h = fnv(h, &udp_out);
                    udp += 1;
                }
                _ => panic!("udp"),
            }
        }
    }
    println!(
        "delivered={} bytes={} pongs={} udp={} forwarded={}",
        delivered, delivered_bytes, pongs, udp, server.forwarded
    );
    println!("checksum={}", h);
}
