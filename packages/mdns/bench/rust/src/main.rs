//! Rust reference for packages/mdns/bench: swarm-discovery 0.6.3
//! `receiver::handle_msg` (answers-section addresses, cache-flush class) and
//! the updater with republish dedup, over the same corpus.
use hickory_proto::op::Message;
use hickory_proto::rr::{DNSClass, Name, RData, RecordType};
use std::collections::BTreeMap;
use std::net::IpAddr;
use std::str::FromStr;

type TxtData = BTreeMap<String, Option<String>>;

#[derive(Clone, PartialEq)]
struct Peer {
    addrs: Vec<(IpAddr, u16)>,
    txt: TxtData,
}

enum Msg {
    Query,
    Response(BTreeMap<String, Peer>),
}

fn is_in(class: DNSClass) -> bool {
    class == DNSClass::IN || u16::from(class) == u16::from(DNSClass::IN) | 0x8000
}

fn handle_msg(buf: &[u8], service_name: &Name, local: &Name) -> Option<Msg> {
    let packet = Message::from_vec(buf).ok()?;
    for question in &packet.queries {
        if question.query_class() != DNSClass::IN
            || question.query_type() != RecordType::PTR
            || question.name() != service_name
        {
            continue;
        }
        return Some(Msg::Query);
    }
    let mut peer_ports: BTreeMap<Name, Vec<(u16, String)>> = BTreeMap::new();
    let mut peer_txt: BTreeMap<String, TxtData> = BTreeMap::new();
    for response in &packet.answers {
        if matches!(response.data, RData::A(_) | RData::AAAA(_)) {
            continue;
        }
        if !is_in(response.dns_class) {
            continue;
        }
        let name = &response.name;
        if name.base_name() != *service_name {
            continue;
        }
        let Some(peer_id_bytes) = name.iter().next() else { continue };
        let Ok(peer_id) = std::str::from_utf8(peer_id_bytes) else { continue };
        match &response.data {
            RData::SRV(srv) => peer_ports
                .entry(srv.target.clone())
                .or_default()
                .push((srv.port, peer_id.to_string())),
            RData::TXT(txt) => {
                for s in txt.txt_data.iter() {
                    let Ok(s) = std::str::from_utf8(s) else { continue };
                    if s.is_empty() {
                        continue;
                    }
                    let (key, value) = match s.split_once('=') {
                        Some((k, v)) => (k, Some(v)),
                        None => (s, None),
                    };
                    let map = peer_txt.entry(peer_id.to_string()).or_default();
                    if !map.contains_key(key) {
                        map.insert(key.to_string(), value.map(ToString::to_string));
                    }
                }
            }
            _ => {}
        }
    }
    let mut peer_addrs: BTreeMap<String, Vec<(IpAddr, u16)>> = BTreeMap::new();
    for additional in packet.additionals.iter().chain(
        packet
            .answers
            .iter()
            .filter(|r| matches!(r.data, RData::A(_) | RData::AAAA(_))),
    ) {
        if !is_in(additional.dns_class) {
            continue;
        }
        let name = &additional.name;
        if name.base_name() != *local {
            continue;
        }
        let ip: IpAddr = match &additional.data {
            RData::A(a) => a.0.into(),
            RData::AAAA(a) => a.0.into(),
            _ => continue,
        };
        for (port, peer_id) in peer_ports.get(name).map(|x| &**x).unwrap_or(&[]) {
            peer_addrs.entry(peer_id.clone()).or_default().push((ip, *port));
        }
    }
    let mut ret = BTreeMap::new();
    for (peer_id, mut addrs) in peer_addrs {
        addrs.sort_unstable();
        addrs.dedup();
        let txt = peer_txt.remove(&peer_id).unwrap_or_default();
        ret.insert(peer_id, Peer { addrs, txt });
    }
    Some(Msg::Response(ret))
}

fn fnv(mut h: u64, b: &[u8]) -> u64 {
    for &x in b {
        h = (h ^ x as u64).wrapping_mul(0x100000001B3);
    }
    h
}

fn event_hash(id: &str, p: &Peer) -> u64 {
    let mut h = fnv(0xCBF29CE484222325, id.as_bytes());
    for (ip, port) in &p.addrs {
        match ip {
            IpAddr::V4(v4) => h = fnv(h, &v4.octets()),
            IpAddr::V6(v6) => h = fnv(h, &v6.octets()),
        }
        h = fnv(h, &port.to_be_bytes());
    }
    for (k, v) in &p.txt {
        h = fnv(h, k.as_bytes());
        if let Some(v) = v {
            h = fnv(h, b"=");
            h = fnv(h, v.as_bytes());
        }
        h = fnv(h, &[0]);
    }
    h
}

fn main() {
    let path = std::env::args().nth(1).expect("usage: mdns-bench-rust <corpus>");
    let data = std::fs::read(path).expect("read corpus");
    let service = Name::from_str("_irohv1._udp.local.").unwrap();
    let local = Name::from_str("local.").unwrap();
    let mut known: BTreeMap<String, Peer> = BTreeMap::new();
    let (mut pos, mut packets, mut discovered, mut addrs, mut hash) = (0usize, 0u64, 0u64, 0u64, 0u64);
    while pos + 2 <= data.len() {
        let len = u16::from_be_bytes([data[pos], data[pos + 1]]) as usize;
        let pkt = &data[pos + 2..pos + 2 + len];
        pos += 2 + len;
        packets += 1;
        if let Some(Msg::Response(peers)) = handle_msg(pkt, &service, &local) {
            for (id, peer) in peers {
                match known.get_mut(&id) {
                    Some(k) if *k == peer => continue,
                    Some(k) => *k = peer.clone(),
                    None => {
                        known.insert(id.clone(), peer.clone());
                    }
                }
                discovered += 1;
                addrs += peer.addrs.len() as u64;
                hash = hash.wrapping_add(event_hash(&id, &peer));
            }
        }
    }
    println!("packets {packets} discovered {discovered} addrs {addrs} peers {} hash {hash}", known.len());
}
