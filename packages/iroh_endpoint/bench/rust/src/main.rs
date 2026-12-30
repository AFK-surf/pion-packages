//! Rust counterpart of `../pion` (stdout matches byte for byte):
//!
//!   iroh_endpoint_bench_rust demux <packets>
//!   iroh_endpoint_bench_rust demux-slab <packets>
//!   iroh_endpoint_bench_rust endpoint <bytes> <datagrams>
//!   iroh_endpoint_bench_rust mesh <rounds>

// ring's provider is deprecated only for lacking post-quantum key exchange; noq's
// `ring-ml-kem` adds X25519MLKEM768 to it.
#![allow(deprecated)]

mod router;

use std::collections::VecDeque;
use std::net::SocketAddr;
use std::sync::Arc;
use std::time::{Duration, Instant};

use bytes::{Bytes, BytesMut};
use noq_proto::{
    crypto::rustls::{QuicClientConfig, QuicServerConfig},
    ClientConfig, Connection, ConnectionHandle, DatagramEvent, Dir, Endpoint, EndpointConfig, Event, FourTuple, ServerConfig, StreamEvent,
    TransportConfig,
};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime};

// ---------------------------------------------------------------------------
// demux
// ---------------------------------------------------------------------------

fn xorshift(mut x: u64) -> u64 {
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    x
}

fn corpus() -> Vec<Vec<u8>> {
    let mut out = Vec::with_capacity(4096);
    let mut s: u64 = 0x9e3779b97f4a7c15;
    for i in 0..4096usize {
        s = xorshift(s);
        let kind = i % 8;
        let len = match kind {
            3 => 1200 + (s % 200) as usize,
            4 => 62 + 16 + (s % 120) as usize,
            5 | 6 => 20 + 4 * (s % 20) as usize,
            _ => 24 + (s % 1300) as usize,
        };
        let mut b = vec![0u8; len];
        let mut t = s;
        for x in b.iter_mut() {
            t = t.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
            *x = (t >> 56) as u8;
        }
        match kind {
            0..=2 => b[0] = (b[0] & 0x3f) | 0x40,
            3 => {
                b[0] = (b[0] & 0x0f) | 0xc0;
                b[5] = 8;
            }
            4 => b[..6].copy_from_slice(&[0x54, 0x53, 0xf0, 0x9f, 0x92, 0xac]),
            5 | 6 => {
                b[0] &= 1;
                let body = if kind == 5 { len - 20 } else { len - 16 };
                b[2] = (body >> 8) as u8;
                b[3] = body as u8;
                b[4..8].copy_from_slice(&[0x21, 0x12, 0xa4, 0x42]);
            }
            _ => b[0] &= 0x3f,
        }
        out.push(b);
    }
    out
}

#[derive(PartialEq, Clone, Copy)]
enum Kind {
    Disco,
    Stun,
    Quic,
    Invalid,
}

/// Disco (`TS💬` magic and a full header, `disco::LooksLikeDiscoWrapper`), then STUN (RFC 8489:
/// zero top bits, magic cookie, exact 4-aligned length), then QUIC (long header or fixed bit).
fn classify(p: &[u8]) -> Kind {
    if p.is_empty() {
        return Kind::Invalid;
    }
    if p[0] == 0x54 && p.len() >= 62 && p[..6] == [0x54, 0x53, 0xf0, 0x9f, 0x92, 0xac] {
        return Kind::Disco;
    }
    if p[0] & 0xc0 != 0 {
        return Kind::Quic;
    }
    if p.len() >= 20 && p[0] <= 3 && p[4..8] == [0x21, 0x12, 0xa4, 0x42] {
        let len = u16::from_be_bytes([p[2], p[3]]) as usize;
        if len & 3 == 0 && 20 + len == p.len() {
            return Kind::Stun;
        }
    }
    Kind::Invalid
}

fn fnv(h: u64, v: u64) -> u64 {
    (h ^ v).wrapping_mul(0x100000001b3)
}

fn u64_at(b: &[u8], at: usize) -> u64 {
    u64::from_be_bytes(b[at..at + 8].try_into().unwrap())
}

fn bench_demux(packets: usize) {
    let c = corpus();
    let (mut quic, mut disco, mut stun, mut invalid) = (0, 0, 0, 0);
    let mut h: u64 = 0xcbf29ce484222325;
    for i in 0..packets {
        let p = &c[i & 4095];
        match classify(p) {
            Kind::Quic => {
                quic += 1;
                h = fnv(h, if p[0] & 0x80 != 0 { u64_at(p, 6) } else { u64_at(p, 1) });
            }
            Kind::Disco => {
                disco += 1;
                h = fnv(h, u64_at(p, 6));
            }
            Kind::Stun => {
                stun += 1;
                h = fnv(h, u64_at(p, 8));
            }
            Kind::Invalid => {
                invalid += 1;
                h = fnv(h, p.len() as u64);
            }
        }
    }
    println!("demux packets={packets} quic={quic} disco={disco} stun={stun} invalid={invalid} hash={h:x}");
}

/// The same corpus and dispatch with the datagrams in one receive slab: classify 64 at a time,
/// then dispatch reading the keys in place. Prints the same line as `demux`.
fn bench_demux_slab(packets: usize) {
    let c = corpus();
    let mut slab = Vec::new();
    let mut offs = vec![0usize];
    for p in &c {
        slab.extend_from_slice(p);
        offs.push(slab.len());
    }
    let mut kinds = [Kind::Invalid; 64];
    let (mut quic, mut disco, mut stun, mut invalid) = (0, 0, 0, 0);
    let mut h: u64 = 0xcbf29ce484222325;
    let mut i = 0;
    while i < packets {
        let base = i & 4095;
        let m = 64.min(packets - i).min(4096 - base);
        for j in 0..m {
            kinds[j] = classify(&slab[offs[base + j]..offs[base + j + 1]]);
        }
        for j in 0..m {
            let p = &slab[offs[base + j]..offs[base + j + 1]];
            match kinds[j] {
                Kind::Quic => {
                    quic += 1;
                    h = fnv(h, if p[0] & 0x80 != 0 { u64_at(p, 6) } else { u64_at(p, 1) });
                }
                Kind::Disco => {
                    disco += 1;
                    h = fnv(h, u64_at(p, 6));
                }
                Kind::Stun => {
                    stun += 1;
                    h = fnv(h, u64_at(p, 8));
                }
                Kind::Invalid => {
                    invalid += 1;
                    h = fnv(h, p.len() as u64);
                }
            }
        }
        i += m;
    }
    println!("demux packets={packets} quic={quic} disco={disco} stun={stun} invalid={invalid} hash={h:x}");
}

// ---------------------------------------------------------------------------
// endpoint
// ---------------------------------------------------------------------------

fn seed(tag: u8) -> [u8; 32] {
    std::array::from_fn(|i| tag.wrapping_mul(13).wrapping_add(i as u8))
}

fn endpoint_id(seed: &[u8; 32]) -> [u8; 32] {
    use ring::signature::KeyPair;
    ring::signature::Ed25519KeyPair::from_seed_unchecked(seed).unwrap().public_key().as_ref().try_into().unwrap()
}

fn certificate(seed: &[u8; 32]) -> (CertificateDer<'static>, PrivateKeyDer<'static>) {
    let mut pkcs8 = vec![0x30, 0x2e, 0x02, 0x01, 0x00, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x70, 0x04, 0x22, 0x04, 0x20];
    pkcs8.extend_from_slice(seed);
    let der = PrivatePkcs8KeyDer::from(pkcs8.clone());
    let kp = rcgen::KeyPair::from_pkcs8_der_and_sign_algo(&der, &rcgen::PKCS_ED25519).unwrap();
    let name = format!("{}.iroh.invalid", data_encoding::BASE32_DNSSEC.encode(&endpoint_id(seed)));
    let cert = rcgen::CertificateParams::new(vec![name]).unwrap().self_signed(&kp).unwrap();
    (cert.der().clone(), PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(pkcs8)))
}

fn certified_id(end_entity: &CertificateDer<'_>, intermediates: &[CertificateDer<'_>]) -> Result<[u8; 32], rustls::Error> {
    let bad = || rustls::Error::InvalidCertificate(rustls::CertificateError::BadEncoding);
    if !intermediates.is_empty() {
        return Err(bad());
    }
    let (_, cert) = x509_parser::parse_x509_certificate(end_entity.as_ref()).map_err(|_| bad())?;
    if cert.public_key().algorithm.algorithm.to_id_string() != "1.3.101.112" {
        return Err(bad());
    }
    cert.verify_signature(None).map_err(|_| rustls::Error::InvalidCertificate(rustls::CertificateError::BadSignature))?;
    cert.public_key().subject_public_key.data.as_ref().try_into().map_err(|_| bad())
}

#[derive(Debug)]
struct ServerVerifier {
    expected: [u8; 32],
    algs: rustls::crypto::WebPkiSupportedAlgorithms,
}

impl rustls::client::danger::ServerCertVerifier for ServerVerifier {
    fn verify_server_cert(
        &self,
        e: &CertificateDer<'_>,
        i: &[CertificateDer<'_>],
        _n: &ServerName<'_>,
        _o: &[u8],
        _t: UnixTime,
    ) -> Result<rustls::client::danger::ServerCertVerified, rustls::Error> {
        if certified_id(e, i)? != self.expected {
            return Err(rustls::Error::InvalidCertificate(rustls::CertificateError::NotValidForName));
        }
        Ok(rustls::client::danger::ServerCertVerified::assertion())
    }
    fn verify_tls12_signature(&self, _m: &[u8], _c: &CertificateDer<'_>, _d: &rustls::DigitallySignedStruct) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::PeerIncompatible(rustls::PeerIncompatible::Tls12NotOffered))
    }
    fn verify_tls13_signature(&self, m: &[u8], c: &CertificateDer<'_>, d: &rustls::DigitallySignedStruct) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(m, c, d, &self.algs)
    }
    fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
        vec![rustls::SignatureScheme::ED25519]
    }
}

#[derive(Debug)]
struct ClientVerifier {
    algs: rustls::crypto::WebPkiSupportedAlgorithms,
}

impl rustls::server::danger::ClientCertVerifier for ClientVerifier {
    fn root_hint_subjects(&self) -> &[rustls::DistinguishedName] {
        &[]
    }
    fn verify_client_cert(&self, e: &CertificateDer<'_>, i: &[CertificateDer<'_>], _t: UnixTime) -> Result<rustls::server::danger::ClientCertVerified, rustls::Error> {
        certified_id(e, i)?;
        Ok(rustls::server::danger::ClientCertVerified::assertion())
    }
    fn verify_tls12_signature(&self, _m: &[u8], _c: &CertificateDer<'_>, _d: &rustls::DigitallySignedStruct) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::PeerIncompatible(rustls::PeerIncompatible::Tls12NotOffered))
    }
    fn verify_tls13_signature(&self, m: &[u8], c: &CertificateDer<'_>, d: &rustls::DigitallySignedStruct) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(m, c, d, &self.algs)
    }
    fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
        vec![rustls::SignatureScheme::ED25519]
    }
}

/// Only X25519MLKEM768, so the printed group is what was negotiated.
fn provider() -> Arc<rustls::crypto::CryptoProvider> {
    Arc::new(rustls::crypto::CryptoProvider { kx_groups: vec![noq_proto::crypto::rustls::X25519MLKEM768], ..rustls::crypto::ring::default_provider() })
}

fn transport() -> Arc<TransportConfig> {
    let mut t = TransportConfig::default();
    t.max_idle_timeout(Some(Duration::from_secs(30).try_into().unwrap()));
    // The Pion endpoint's defaults: 16 MiB connection and 4 MiB stream windows, 1200-byte packets.
    t.stream_receive_window((4u32 << 20).into());
    t.receive_window((16u32 << 20).into());
    t.send_window(16 << 20);
    t.initial_mtu(1200);
    t.min_mtu(1200);
    t.mtu_discovery_config(None);
    t.datagram_receive_buffer_size(Some(4 << 20));
    t.datagram_send_buffer_size(1 << 20);
    Arc::new(t)
}

fn configs() -> (Arc<ServerConfig>, ClientConfig) {
    let (server_seed, client_seed) = (seed(2), seed(1));
    let p = provider();
    let (scert, skey) = certificate(&server_seed);
    let mut stls = rustls::ServerConfig::builder_with_provider(p.clone())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_client_cert_verifier(Arc::new(ClientVerifier { algs: p.signature_verification_algorithms }))
        .with_single_cert(vec![scert], skey)
        .unwrap();
    stls.alpn_protocols = vec![b"bench".to_vec()];
    stls.max_early_data_size = 0;
    let mut server = ServerConfig::with_crypto(Arc::new(QuicServerConfig::try_from(stls).unwrap()));
    server.transport_config(transport());
    let (ccert, ckey) = certificate(&client_seed);
    let mut ctls = rustls::ClientConfig::builder_with_provider(p.clone())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .dangerous()
        .with_custom_certificate_verifier(Arc::new(ServerVerifier { expected: endpoint_id(&server_seed), algs: p.signature_verification_algorithms }))
        .with_client_auth_cert(vec![ccert], ckey)
        .unwrap();
    ctls.alpn_protocols = vec![b"bench".to_vec()];
    let mut client = ClientConfig::new(Arc::new(QuicClientConfig::try_from(ctls).unwrap()));
    client.transport_config(transport());
    (Arc::new(server), client)
}

struct Side {
    ep: Endpoint,
    conn: Option<(ConnectionHandle, Connection)>,
    inbound: VecDeque<BytesMut>,
    peer: SocketAddr,
}

struct Pair {
    client: Side,
    server: Side,
    now: Instant,
    buf: Vec<u8>,
    server_config: Arc<ServerConfig>,
}

const CLIENT_DIRECT: &str = "10.0.0.1:4433";
const CLIENT_VIA_RELAY: &str = "10.0.0.9:4433";
const SERVER_ADDR: &str = "10.0.0.2:4433";

impl Pair {
    fn drive(side: &mut Side, now: Instant, buf: &mut Vec<u8>, out: &mut VecDeque<BytesMut>, server_config: &Arc<ServerConfig>) {
        while let Some(data) = side.inbound.pop_front() {
            match side.ep.handle(now, FourTuple::new(side.peer, None), None, data, buf) {
                Some(DatagramEvent::NewConnection(incoming)) => {
                    let (ch, conn) = side.ep.accept(incoming, now, buf, Some(server_config.clone())).unwrap();
                    side.conn = Some((ch, conn));
                }
                Some(DatagramEvent::ConnectionEvent(_, event)) => {
                    if let Some((_, conn)) = side.conn.as_mut() {
                        conn.handle_event(event);
                    }
                }
                Some(DatagramEvent::Response(t)) => out.push_back(BytesMut::from(&buf[..t.size])),
                None => {}
            }
            buf.clear();
        }
        let Some((ch, conn)) = side.conn.as_mut() else { return };
        if conn.poll_timeout().is_some_and(|t| t <= now) {
            conn.handle_timeout(now);
        }
        loop {
            let mut any = false;
            while let Some(event) = conn.poll_endpoint_events() {
                any = true;
                if let Some(back) = side.ep.handle_event(*ch, event) {
                    conn.handle_event(back);
                }
            }
            while let Some(t) = conn.poll_transmit(now, std::num::NonZeroUsize::new(10).unwrap(), buf) {
                let seg = t.segment_size.unwrap_or(t.size);
                let mut at = 0;
                while at < t.size {
                    let end = (at + seg).min(t.size);
                    out.push_back(BytesMut::from(&buf[at..end]));
                    at = end;
                }
                buf.clear();
            }
            if !any {
                break;
            }
        }
    }

    fn step(&mut self) -> bool {
        let mut up = VecDeque::new();
        Pair::drive(&mut self.client, self.now, &mut self.buf, &mut up, &self.server_config);
        let moved_up = !up.is_empty();
        self.server.inbound.extend(up);
        let mut down = VecDeque::new();
        Pair::drive(&mut self.server, self.now, &mut self.buf, &mut down, &self.server_config);
        let moved_down = !down.is_empty();
        self.client.inbound.extend(down);
        moved_up || moved_down
    }

    fn advance(&mut self) {
        let mut next: Option<Instant> = None;
        for side in [&self.client, &self.server] {
            if let Some((_, conn)) = side.conn.as_ref() {
                if let Some(t) = conn.poll_timeout() {
                    next = Some(next.map_or(t, |n: Instant| n.min(t)));
                }
            }
        }
        self.now = match next {
            Some(t) if t > self.now => t,
            _ => self.now + Duration::from_micros(1),
        };
    }
}

fn block() -> Vec<u8> {
    (0..65536usize).map(|i| ((i * 31 + i / 257) & 0xff) as u8).collect()
}

fn sample(sum: u64, at: usize, d: &[u8]) -> u64 {
    let mut s = sum;
    let mut i = (64 - at % 64) % 64;
    while i < d.len() {
        s += d[i] as u64;
        i += 64;
    }
    s
}

fn write_all(conn: &mut Connection, id: noq_proto::StreamId, blk: &[u8], total: usize, written: &mut usize, finished: &mut bool) {
    while *written < total {
        let at = *written % blk.len();
        let end = (at + (total - *written)).min(blk.len());
        match conn.send_stream(id).write(&blk[at..end]) {
            Ok(n) if n > 0 => *written += n,
            _ => break,
        }
    }
    if *written == total && !*finished {
        conn.send_stream(id).finish().unwrap();
        *finished = true;
    }
}

fn read_all(conn: &mut Connection, id: noq_proto::StreamId, got: &mut usize, sum: &mut u64, fin: &mut bool) {
    let mut recv = conn.recv_stream(id);
    if let Ok(mut chunks) = recv.read(true) {
        loop {
            match chunks.next(usize::MAX) {
                Ok(Some(c)) => {
                    *sum = sample(*sum, *got, &c.bytes);
                    *got += c.bytes.len();
                }
                Ok(None) => {
                    *fin = true;
                    break;
                }
                Err(_) => break,
            }
        }
        let _ = chunks.finalize();
    };
}

fn bench_endpoint(total: usize, datagrams: usize) {
    let (server_config, client_config) = configs();
    let ep_config = Arc::new(EndpointConfig::default());
    let now = Instant::now();
    let mut pair = Pair {
        client: Side { ep: Endpoint::new(ep_config.clone(), None, false), conn: None, inbound: VecDeque::new(), peer: SERVER_ADDR.parse().unwrap() },
        // Until the path upgrade the server sees the client at its relay-side address.
        server: Side { ep: Endpoint::new(ep_config, Some(server_config.clone()), false), conn: None, inbound: VecDeque::new(), peer: CLIENT_VIA_RELAY.parse().unwrap() },
        now,
        buf: Vec::with_capacity(65536),
        server_config,
    };
    let endpoint_name = format!("{}.iroh.invalid", data_encoding::BASE32_DNSSEC.encode(&endpoint_id(&seed(2))));
    let (ch, conn) = pair.client.ep.connect(pair.now, client_config, SERVER_ADDR.parse().unwrap(), &endpoint_name).unwrap();
    pair.client.conn = Some((ch, conn));
    let mut client_up = false;
    let mut server_up = false;
    while !(client_up && server_up) {
        while let Some(e) = pair.client.conn.as_mut().unwrap().1.poll() {
            match e {
                Event::Connected => client_up = true,
                Event::ConnectionLost { reason } => panic!("client lost the connection: {reason}"),
                _ => {}
            }
        }
        if let Some((_, c)) = pair.server.conn.as_mut() {
            while let Some(e) = c.poll() {
                match e {
                    Event::Connected => server_up = true,
                    Event::ConnectionLost { reason } => panic!("server lost the connection: {reason}"),
                    _ => {}
                }
            }
        }
        if !pair.step() {
            pair.advance();
        }
    }
    // Path upgrade: from now on the client's packets arrive from its direct address and the
    // server migrates (path validation, new congestion state).
    pair.server.peer = CLIENT_DIRECT.parse().unwrap();
    let blk = block();
    let mut a_stream = None;
    let mut b_stream = None;
    let (mut a_written, mut b_written) = (0usize, 0usize);
    let (mut a_fin_sent, mut b_fin_sent) = (false, false);
    let (mut c2s, mut c2s_sum, mut c2s_fin) = (0usize, 0u64, false);
    let (mut s2c, mut s2c_sum, mut s2c_fin) = (0usize, 0u64, false);
    let (mut sent, mut dgrams, mut dgram_bytes) = (0usize, 0usize, 0usize);
    let dgram: Bytes = (0..1000usize).map(|i| ((i * 7) & 0xff) as u8).collect::<Vec<_>>().into();
    while !(c2s_fin && s2c_fin && dgrams == datagrams) {
        {
            let c = &mut pair.client.conn.as_mut().unwrap().1;
            while c.poll().is_some() {}
            if a_stream.is_none() {
                a_stream = c.streams().open(Dir::Bi);
            }
            if let Some(id) = a_stream {
                write_all(c, id, &blk, total, &mut a_written, &mut a_fin_sent);
                read_all(c, id, &mut s2c, &mut s2c_sum, &mut s2c_fin);
            }
            if c2s_fin && s2c_fin {
                while sent < datagrams {
                    match c.datagrams().send(dgram.clone(), false) {
                        Ok(()) => sent += 1,
                        Err(_) => break,
                    }
                }
            }
        }
        if let Some((_, c)) = pair.server.conn.as_mut() {
            while let Some(e) = c.poll() {
                if let Event::Stream(StreamEvent::Opened { dir: Dir::Bi }) = e {
                    b_stream = c.streams().accept(Dir::Bi);
                }
            }
            if let Some(id) = b_stream {
                read_all(c, id, &mut c2s, &mut c2s_sum, &mut c2s_fin);
                write_all(c, id, &blk, total, &mut b_written, &mut b_fin_sent);
            }
            while let Some(d) = c.datagrams().recv() {
                dgrams += 1;
                dgram_bytes += d.len();
            }
        }
        if !pair.step() {
            pair.advance();
        }
    }
    // The server must be on the direct path now.
    let server = &pair.server.conn.as_ref().unwrap().1;
    let direct: SocketAddr = CLIENT_DIRECT.parse().unwrap();
    let on_direct = server.paths().into_iter().any(|p| server.network_path(p).is_ok_and(|t| t.remote() == direct));
    println!("connect relay mutual-ed25519 x25519mlkem768");
    println!("path {}", if on_direct { "direct" } else { "relay" });
    println!("c2s bytes={c2s} sum={c2s_sum}");
    println!("s2c bytes={s2c} sum={s2c_sum}");
    println!("datagrams n={dgrams} bytes={dgram_bytes}");
}

// ---------------------------------------------------------------------------
// mesh
// ---------------------------------------------------------------------------

const MESH_NODES: usize = 24;

fn node(i: usize) -> router::Key {
    [(i + 1) as u8; 32]
}

fn index_of(k: &router::Key) -> usize {
    k[0] as usize - 1
}

struct Mesh {
    nodes: Vec<router::Router>,
    hash: u64,
    frames: usize,
    delivers: usize,
    discovers: usize,
    probes: usize,
}

fn hash_path(h: u64, path: &[router::Key]) -> u64 {
    let mut x = fnv(h, path.len() as u64);
    for k in path {
        x = fnv(x, index_of(k) as u64);
    }
    x
}

impl Mesh {
    fn run(&mut self, from: usize, actions: Vec<router::Action>, now: u64) {
        let mut queue: VecDeque<(usize, router::Action)> = actions.into_iter().map(|a| (from, a)).collect();
        let mut head = 0;
        while let Some((src, act)) = queue.pop_front() {
            head += 1;
            if head > 100000 {
                break;
            }
            match act {
                router::Action::Send(to, frame) => {
                    self.frames += 1;
                    let ti = index_of(&to);
                    let mut h = fnv(fnv(self.hash, 1), ti as u64);
                    match &frame.message {
                        router::Message::Discover { request, target, path } => {
                            self.discovers += 1;
                            h = hash_path(fnv(fnv(fnv(h, 11), *request), index_of(target) as u64), path);
                        }
                        router::Message::Offer { request, path, cursor } => h = fnv(hash_path(fnv(fnv(h, 12), *request), path), *cursor as u64),
                        router::Message::Data { path, cursor, packet } => h = fnv(fnv(hash_path(fnv(h, 13), path), *cursor as u64), packet.len() as u64),
                        router::Message::Broken { path, cursor } => h = fnv(hash_path(fnv(h, 14), path), *cursor as u64),
                        router::Message::Probe { path, cursor, request, reply } => {
                            self.probes += 1;
                            h = fnv(fnv(fnv(hash_path(fnv(h, 15), path), *cursor as u64), *request), *reply as u64);
                        }
                    }
                    self.hash = h;
                    if ti < self.nodes.len() {
                        for x in self.nodes[ti].receive(node(src), frame, now) {
                            queue.push_back((ti, x));
                        }
                    }
                }
                router::Action::Deliver(source, packet, circuit) => {
                    self.delivers += 1;
                    self.hash = fnv(fnv(fnv(fnv(self.hash, 2), index_of(&source) as u64), packet.len() as u64), u64_at(&circuit, 0));
                }
            }
        }
    }
}

fn bench_mesh(rounds: usize) {
    let all: Vec<router::Key> = (0..MESH_NODES).map(node).collect();
    let realm = [99u8; 32];
    let policy = [98u8; 32];
    let mut m = Mesh { nodes: vec![], hash: 0xcbf29ce484222325, frames: 0, delivers: 0, discovers: 0, probes: 0 };
    for i in 0..MESH_NODES {
        let mut r = router::Router::new(node(i), realm, policy);
        r.directory(&all).unwrap();
        m.nodes.push(r);
    }
    let mut edges = vec![];
    for i in 0..MESH_NODES {
        edges.push((i, (i + 1) % MESH_NODES));
        if i % 3 == 0 {
            edges.push((i, (i + 5) % MESH_NODES));
        }
    }
    for &(a, b) in &edges {
        m.nodes[a].link_up(node(b));
        m.nodes[b].link_up(node(a));
    }
    let mut table = router::Table::new(realm, policy);
    let (mut selectable, mut routed, mut withdrawn) = (0usize, 0usize, 0usize);
    let mut down: Option<(usize, usize)> = None;
    let mut prev: Vec<(router::Key, Vec<router::Key>)> = vec![];
    for r in 0..rounds {
        let t = r as u64 * 250;
        let mut src = 0;
        while src < MESH_NODES {
            let target = (src * 7 + r) % MESH_NODES;
            if target != src {
                let acts = m.nodes[src].packet(node(target), vec![0u8; 64 + r % 100], t);
                m.run(src, acts, t);
            }
            src += 4;
        }
        for i in 0..MESH_NODES {
            if i % 2 == r % 2 {
                let acts = m.nodes[i].tick(t);
                m.run(i, acts, t + 3);
            }
        }
        if r % 20 == 0 {
            let e = edges[(r / 20) % edges.len()];
            m.nodes[e.0].link_down(node(e.1));
            m.nodes[e.1].link_down(node(e.0));
            down = Some(e);
        }
        if r % 20 == 10 {
            if let Some(e) = down {
                m.nodes[e.0].link_up(node(e.1));
                m.nodes[e.1].link_up(node(e.0));
                let a = m.nodes[e.0].neighbor_ready(node(e.1), t);
                m.run(e.0, a, t);
                let b = m.nodes[e.1].neighbor_ready(node(e.0), t);
                m.run(e.1, b, t);
            }
        }
        if r % 10 == 0 {
            let prefs = m.nodes[0].route_preferences();
            table.update_routes(&prefs);
            for (peer, cs) in &prev {
                for c in cs {
                    if table.withdrawn(&router::circuit_address(realm, *peer, *c)) {
                        withdrawn += 1;
                    }
                }
            }
            for (peer, cs) in &prefs {
                let addr = table.address(*peer);
                selectable += table.selectable(&addr) as usize;
                routed += table.routed(&addr) as usize;
                for c in cs {
                    let ca = router::circuit_address(realm, *peer, *c);
                    selectable += table.selectable(&ca) as usize;
                    routed += table.routed(&ca) as usize;
                    withdrawn += table.withdrawn(&ca) as usize;
                }
            }
            prev = prefs;
        }
    }
    let mut routes = 0;
    for i in 0..MESH_NODES {
        for j in 0..MESH_NODES {
            routes += m.nodes[i].routes(&node(j)).len();
        }
    }
    println!(
        "mesh rounds={rounds} frames={} discovers={} probes={} delivers={} routes={routes}",
        m.frames, m.discovers, m.probes, m.delivers
    );
    println!("table selectable={selectable} routed={routed} withdrawn={withdrawn} hash={:x}", m.hash);
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(0);
    match args.get(1).map(String::as_str) {
        Some("demux") => bench_demux(n),
        Some("demux-slab") => bench_demux_slab(n),
        Some("endpoint") => bench_endpoint(n, args.get(3).and_then(|s| s.parse().ok()).unwrap_or(0)),
        Some("mesh") => bench_mesh(n),
        _ => {
            eprintln!("usage: iroh_endpoint_bench_rust demux|demux-slab <packets> | endpoint <bytes> <datagrams> | mesh <rounds>");
            std::process::exit(2);
        }
    }
}
