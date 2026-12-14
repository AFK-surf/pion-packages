//! Rust noq-proto counterpart of `../pion`: a client and a server `noq_proto::Endpoint` joined by
//! a lossless, zero-latency in-memory link on a virtual clock (no sockets, no kernel).
//!
//!   noq_quic_bench bulk <bytes> <udp_payload>     one stream, client -> server
//!   noq_quic_bench datagram <count> <size>        DATAGRAM echo
//!   noq_quic_bench handshake <count>              full handshakes, X25519 + Ed25519, then close
//!
//! Stdout matches the Pion benchmark byte for byte.

mod fixtures;

use std::collections::VecDeque;
use std::net::SocketAddr;
use std::sync::Arc;
use std::time::{Duration, Instant};

use bytes::{Bytes, BytesMut};
use noq_proto::{
    crypto::rustls::{QuicClientConfig, QuicServerConfig},
    ClientConfig, Connection, ConnectionHandle, DatagramEvent, Dir, Endpoint, EndpointConfig, Event,
    FourTuple, ServerConfig, StreamEvent, TransportConfig,
};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer};

fn unhex(s: &str) -> Vec<u8> {
    (0..s.len() / 2).map(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap()).collect()
}

#[allow(deprecated)]
fn provider() -> Arc<rustls::crypto::CryptoProvider> {
    let base = rustls::crypto::ring::default_provider();
    Arc::new(rustls::crypto::CryptoProvider {
        cipher_suites: vec![rustls::crypto::ring::cipher_suite::TLS13_AES_128_GCM_SHA256],
        kx_groups: vec![rustls::crypto::ring::kx_group::X25519],
        ..base
    })
}

fn transport(udp_payload: u16) -> Arc<TransportConfig> {
    let mut t = TransportConfig::default();
    t.max_idle_timeout(Some(Duration::from_secs(30).try_into().unwrap()));
    t.stream_receive_window((8u32 << 20).into());
    t.receive_window((16u32 << 20).into());
    t.send_window(16 << 20);
    t.initial_mtu(udp_payload);
    t.min_mtu(udp_payload);
    t.mtu_discovery_config(None);
    t.datagram_receive_buffer_size(Some(4 << 20));
    t.datagram_send_buffer_size(4 << 20);
    Arc::new(t)
}

fn configs(udp_payload: u16) -> (Arc<ServerConfig>, ClientConfig) {
    let leaf = CertificateDer::from(unhex(fixtures::LEAF_DER));
    let mut pkcs8 = unhex("302e020100300506032b657004220420");
    pkcs8.extend(unhex(fixtures::LEAF_SEED));
    let key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(pkcs8));
    let mut server_tls = rustls::ServerConfig::builder_with_provider(provider())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_no_client_auth()
        .with_single_cert(vec![leaf], key)
        .unwrap();
    server_tls.alpn_protocols = vec![b"bench".to_vec()];
    server_tls.max_early_data_size = 0;
    let mut server = ServerConfig::with_crypto(Arc::new(QuicServerConfig::try_from(server_tls).unwrap()));
    server.transport_config(transport(udp_payload));
    // One NEW_TOKEN per connection, like the Pion endpoint.
    let mut tokens = noq_proto::ValidationTokenConfig::default();
    tokens.sent(1);
    server.validation_token_config(tokens);
    let mut roots = rustls::RootCertStore::empty();
    roots.add(CertificateDer::from(unhex(fixtures::CA_DER))).unwrap();
    let mut client_tls = rustls::ClientConfig::builder_with_provider(provider())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_root_certificates(roots)
        .with_no_client_auth();
    client_tls.alpn_protocols = vec![b"bench".to_vec()];
    client_tls.enable_early_data = false;
    // Full handshakes every time, like the Pion client (no session tickets, no PSK resumption).
    client_tls.resumption = rustls::client::Resumption::disabled();
    let mut client = ClientConfig::new(Arc::new(QuicClientConfig::try_from(client_tls).unwrap()));
    client.transport_config(transport(udp_payload));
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
    epoch: Instant,
    now: Instant,
    buf: Vec<u8>,
    server_config: Arc<ServerConfig>,
    client_config: ClientConfig,
}

const CLIENT_ADDR: &str = "10.0.0.1:4433";
const SERVER_ADDR: &str = "10.0.0.2:4433";

impl Pair {
    fn new(udp_payload: u16) -> Pair {
        let (server_config, client_config) = configs(udp_payload);
        let mut ep_config = EndpointConfig::default();
        ep_config.max_udp_payload_size(udp_payload.max(1452)).unwrap();
        let ep_config = Arc::new(ep_config);
        let epoch = Instant::now();
        Pair {
            client: Side { ep: Endpoint::new(ep_config.clone(), None, false), conn: None, inbound: VecDeque::new(), peer: SERVER_ADDR.parse().unwrap() },
            server: Side { ep: Endpoint::new(ep_config, Some(server_config.clone()), false), conn: None, inbound: VecDeque::new(), peer: CLIENT_ADDR.parse().unwrap() },
            epoch,
            now: epoch,
            buf: Vec::with_capacity(65536),
            server_config,
            client_config,
        }
    }

    fn connect(&mut self) {
        let (ch, conn) = self.client.ep.connect(self.now, self.client_config.clone(), SERVER_ADDR.parse().unwrap(), "example.com").unwrap();
        self.client.conn = Some((ch, conn));
    }

    /// Deliver inbound datagrams, fire due timers and collect transmissions.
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

    /// One round: both sides run, datagrams cross the link. Returns whether anything moved.
    fn step(&mut self) -> bool {
        let mut to_server = VecDeque::new();
        Pair::drive(&mut self.client, self.now, &mut self.buf, &mut to_server, &self.server_config);
        let moved_up = !to_server.is_empty();
        self.server.inbound.extend(to_server);
        let mut to_client = VecDeque::new();
        Pair::drive(&mut self.server, self.now, &mut self.buf, &mut to_client, &self.server_config);
        let moved_down = !to_client.is_empty();
        self.client.inbound.extend(to_client);
        moved_up || moved_down
    }

    /// Advance the virtual clock to the earliest timer when the link is quiet.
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

    fn client_conn(&mut self) -> &mut Connection {
        &mut self.client.conn.as_mut().unwrap().1
    }

    fn server_conn(&mut self) -> Option<&mut Connection> {
        self.server.conn.as_mut().map(|c| &mut c.1)
    }
}

fn pattern_block() -> Vec<u8> {
    (0..65536usize).map(|i| ((i * 31 + i / 257) & 0xff) as u8).collect()
}

fn bulk(total: usize, udp_payload: u16) {
    let mut pair = Pair::new(udp_payload);
    pair.connect();
    let block = pattern_block();
    let mut written = 0usize;
    let mut finished = false;
    let mut stream = None;
    let mut server_stream = None;
    let mut received = 0usize;
    let mut sum = 0u64;
    let mut done = false;
    let mut connected = false;
    while !done {
        // Client application: write while the stream accepts data.
        {
            let conn = pair.client_conn();
            while let Some(e) = conn.poll() {
                if let Event::Connected = e {
                    connected = true;
                }
            }
            if connected && stream.is_none() {
                stream = conn.streams().open(Dir::Bi);
            }
            if let Some(id) = stream {
                while written < total {
                    let at = written % block.len();
                    let end = (at + (total - written)).min(block.len());
                    match conn.send_stream(id).write(&block[at..end]) {
                        Ok(n) if n > 0 => written += n,
                        _ => break,
                    }
                }
                if written == total && !finished {
                    conn.send_stream(id).finish().unwrap();
                    finished = true;
                }
            }
        }
        // Server application: read everything readable.
        if let Some(conn) = pair.server_conn() {
            while let Some(e) = conn.poll() {
                if let Event::Stream(StreamEvent::Opened { dir: Dir::Bi }) = e {
                    server_stream = conn.streams().accept(Dir::Bi);
                }
            }
            if let Some(id) = server_stream {
                let mut recv = conn.recv_stream(id);
                let read = recv.read(true);
                if let Ok(mut chunks) = read {
                    loop {
                        match chunks.next(usize::MAX) {
                            Ok(Some(chunk)) => {
                                // Checksum every 64th byte by stream offset (the same sample as the Pion benchmark).
                                let mut i = (64 - received % 64) % 64;
                                while i < chunk.bytes.len() {
                                    sum += chunk.bytes[i] as u64;
                                    i += 64;
                                }
                                received += chunk.bytes.len();
                            }
                            Ok(None) => {
                                done = true;
                                break;
                            }
                            Err(_) => break,
                        }
                    }
                    let _ = chunks.finalize();
                }
            }
        }
        if !pair.step() {
            pair.advance();
        }
    }
    let _ = pair.epoch;
    println!("bulk bytes={received} sum={sum}");
}

fn datagram(count: usize, size: usize) {
    let mut pair = Pair::new(1200);
    pair.connect();
    let payload: Vec<u8> = (0..size).map(|i| ((i * 7) & 0xff) as u8).collect();
    let payload = Bytes::from(payload);
    let mut sent = 0usize;
    let mut echoed = 0usize;
    let mut echoed_bytes = 0usize;
    let mut connected = false;
    while echoed < count {
        {
            let conn = pair.client_conn();
            while let Some(e) = conn.poll() {
                if let Event::Connected = e {
                    connected = true;
                }
            }
            while let Some(d) = conn.datagrams().recv() {
                echoed += 1;
                echoed_bytes += d.len();
            }
            // Keep at most 64 datagrams in flight, like the Pion send queue.
            while connected && sent < count && sent - echoed < 64 {
                match conn.datagrams().send(payload.clone(), false) {
                    Ok(()) => sent += 1,
                    Err(_) => break,
                }
            }
        }
        if let Some(conn) = pair.server_conn() {
            while conn.poll().is_some() {}
            while let Some(d) = conn.datagrams().recv() {
                let _ = conn.datagrams().send(d, false);
            }
        }
        if !pair.step() {
            pair.advance();
        }
    }
    println!("datagram sent={sent} echoed={echoed} bytes={echoed_bytes}");
}

fn handshake(count: usize) {
    let mut ok = 0usize;
    let mut pair = Pair::new(1200);
    for _ in 0..count {
        pair.server.conn = None;
        pair.connect();
        let mut client_up = false;
        let mut server_up = false;
        while !(client_up && server_up) {
            while let Some(e) = pair.client_conn().poll() {
                if let Event::HandshakeConfirmed = e {
                    client_up = true;
                }
            }
            if let Some(conn) = pair.server_conn() {
                while let Some(e) = conn.poll() {
                    if let Event::Connected = e {
                        server_up = true;
                    }
                }
            }
            if !pair.step() {
                pair.advance();
            }
        }
        ok += 1;
        let now = pair.now;
        pair.client_conn().close(now, 0u32.into(), Bytes::new());
        // Deliver the close and let both connections drain.
        loop {
            let client_drained = pair.client_conn().is_drained();
            let server_drained = pair.server_conn().map_or(true, |c| c.is_drained());
            if client_drained && server_drained {
                break;
            }
            if !pair.step() {
                pair.advance();
            }
        }
    }
    println!("handshake n={count} ok={ok}");
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    match args.get(1).map(String::as_str) {
        Some("bulk") => bulk(args[2].parse().unwrap(), args[3].parse().unwrap()),
        Some("datagram") => datagram(args[2].parse().unwrap(), args[3].parse().unwrap()),
        Some("handshake") => handshake(args[2].parse().unwrap()),
        _ => {
            eprintln!("usage: noq_quic_bench bulk <bytes> <udp_payload> | datagram <count> <size> | handshake <count>");
            std::process::exit(2);
        }
    }
}
