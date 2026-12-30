//! Real-network interop for the Pion `iroh_endpoint` package.
//!
//! Each Pion endpoint is a Sans-IO process (`../pion`) driven over stdin/stdout. This harness
//! owns its real UDP socket on 127.0.0.1, its WebSocket connection to a real `iroh-relay` 1.5
//! server running in-process, and the clock. Scenarios:
//!
//!   pion-pion  two Pion endpoints: dial through the relay (UDP blocked), Relay -> Direct upgrade
//!              when UDP opens, NAT rebinding (new socket, endpoint not told), a network change,
//!              fallback to the relay when UDP dies and back; streams echoed and DATAGRAMs.
//!   pion-noq   a Pion endpoint dials a Rust `noq` 1.7 endpoint (Ed25519 self-signed certificates,
//!              mutual authentication, X25519MLKEM768), stream and DATAGRAM echoes.
//!   noq-pion   a Rust `noq` endpoint dials a Pion endpoint, same checks the other way.
//!   pion-iroh  a Pion endpoint in raw public key mode dials an unmodified Rust `iroh` 1.0.3
//!              `Endpoint` (RFC 7250 raw public keys both ways), once with X25519MLKEM768 and once
//!              with X25519 only: 4 MiB stream and DATAGRAM echoes checked by SHA-256.
//!   iroh-pion  an `iroh` 1.0.3 `Endpoint` dials a Pion endpoint, same checks the other way.
//!   pion-iroh-relay / iroh-pion-relay
//!              Multipath QUIC with an unmodified `iroh` 1.0.3 through a real `iroh-relay` 1.5.0
//!              server: (1) dial with only the endpoint id and the relay URL while UDP is blocked,
//!              streams and DATAGRAMs through the relay; (2) UDP opens, NAT traversal inside the
//!              connection (ADD_ADDRESS / REACH_OUT / probes) opens a direct path and data moves
//!              to it; (3) UDP is black-holed in the middle of a transfer and the connection
//!              finishes on the relay path without losing a byte (SHA-256 both ways); QUIC
//!              address discovery reports reach the Pion endpoint.
//!
//!   iroh_endpoint_interop --pion <node binary>
//!       [--scenario pion-pion|pion-noq|noq-pion|pion-iroh|iroh-pion|pion-iroh-relay|iroh-pion-relay|all]

// ring's provider is deprecated only for lacking post-quantum key exchange; noq's `ring-ml-kem`
// adds X25519MLKEM768 to it.
#![allow(deprecated)]

use std::io::{BufRead, BufReader, Write};
use std::net::{SocketAddr, UdpSocket};
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};
use std::sync::mpsc;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use futures_util::{SinkExt, StreamExt};
use noq::rustls;
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime};
use sha2::{Digest, Sha256};

const ALPN: &[u8] = b"iroh-interop/1";

fn hex(data: &[u8]) -> String {
    data.iter().map(|b| format!("{b:02x}")).collect()
}

fn unhex(s: &str) -> Vec<u8> {
    (0..s.len() / 2).map(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap()).collect()
}

fn pattern(n: usize, salt: usize) -> Vec<u8> {
    (0..n).map(|i| ((i * 31 + i / 251 + salt * 7) & 255) as u8).collect()
}

fn sha_hex(d: &[u8]) -> String {
    hex(&Sha256::digest(d))
}

/// A fresh 32-byte seed (OS randomness through ring).
fn random_seed() -> [u8; 32] {
    use ring::rand::SecureRandom;
    let mut s = [0u8; 32];
    ring::rand::SystemRandom::new().fill(&mut s).unwrap();
    s
}

fn endpoint_id(seed: &[u8; 32]) -> [u8; 32] {
    use ring::signature::KeyPair;
    let kp = ring::signature::Ed25519KeyPair::from_seed_unchecked(seed).unwrap();
    kp.public_key().as_ref().try_into().unwrap()
}

fn dns_name(id: &[u8; 32]) -> String {
    format!("{}.iroh.invalid", data_encoding::BASE32_DNSSEC.encode(id))
}

/// rcgen self-signed Ed25519 certificate for `seed`, the same shape iroh used before raw public keys.
fn certificate(seed: &[u8; 32]) -> (CertificateDer<'static>, PrivateKeyDer<'static>) {
    let mut pkcs8 = unhex("302e020100300506032b657004220420");
    pkcs8.extend_from_slice(seed);
    let der = PrivatePkcs8KeyDer::from(pkcs8.clone());
    let kp = rcgen::KeyPair::from_pkcs8_der_and_sign_algo(&der, &rcgen::PKCS_ED25519).unwrap();
    let params = rcgen::CertificateParams::new(vec![dns_name(&endpoint_id(seed))]).unwrap();
    let cert = params.self_signed(&kp).unwrap();
    (cert.der().clone(), PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(pkcs8)))
}

/// The endpoint id a certificate proves: exactly one Ed25519 certificate whose self-signature
/// verifies with its own key.
fn certified_id(end_entity: &CertificateDer<'_>, intermediates: &[CertificateDer<'_>]) -> Result<[u8; 32], rustls::Error> {
    if !intermediates.is_empty() {
        return Err(rustls::Error::InvalidCertificate(rustls::CertificateError::UnknownIssuer));
    }
    let (_, cert) = x509_parser::parse_x509_certificate(end_entity.as_ref())
        .map_err(|_| rustls::Error::InvalidCertificate(rustls::CertificateError::BadEncoding))?;
    if cert.public_key().algorithm.algorithm.to_id_string() != "1.3.101.112" {
        return Err(rustls::Error::InvalidCertificate(rustls::CertificateError::UnknownIssuer));
    }
    cert.verify_signature(None)
        .map_err(|_| rustls::Error::InvalidCertificate(rustls::CertificateError::BadSignature))?;
    let key = cert.public_key().subject_public_key.data.as_ref();
    key.try_into().map_err(|_| rustls::Error::InvalidCertificate(rustls::CertificateError::BadEncoding))
}

#[derive(Debug)]
struct ServerVerifier {
    expected: [u8; 32],
    algs: rustls::crypto::WebPkiSupportedAlgorithms,
}

impl rustls::client::danger::ServerCertVerifier for ServerVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        intermediates: &[CertificateDer<'_>],
        _name: &ServerName<'_>,
        _ocsp: &[u8],
        _now: UnixTime,
    ) -> Result<rustls::client::danger::ServerCertVerified, rustls::Error> {
        if certified_id(end_entity, intermediates)? != self.expected {
            return Err(rustls::Error::InvalidCertificate(rustls::CertificateError::NotValidForName));
        }
        Ok(rustls::client::danger::ServerCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        _m: &[u8],
        _c: &CertificateDer<'_>,
        _d: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::PeerIncompatible(rustls::PeerIncompatible::Tls12NotOffered))
    }
    fn verify_tls13_signature(
        &self,
        m: &[u8],
        c: &CertificateDer<'_>,
        d: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(m, c, d, &self.algs)
    }
    fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
        vec![rustls::SignatureScheme::ED25519]
    }
}

#[derive(Debug)]
struct ClientVerifier {
    seen: Arc<Mutex<Option<[u8; 32]>>>,
    algs: rustls::crypto::WebPkiSupportedAlgorithms,
}

impl rustls::server::danger::ClientCertVerifier for ClientVerifier {
    fn root_hint_subjects(&self) -> &[rustls::DistinguishedName] {
        &[]
    }
    fn verify_client_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        intermediates: &[CertificateDer<'_>],
        _now: UnixTime,
    ) -> Result<rustls::server::danger::ClientCertVerified, rustls::Error> {
        let id = certified_id(end_entity, intermediates)?;
        *self.seen.lock().unwrap() = Some(id);
        Ok(rustls::server::danger::ClientCertVerified::assertion())
    }
    fn verify_tls12_signature(
        &self,
        _m: &[u8],
        _c: &CertificateDer<'_>,
        _d: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::PeerIncompatible(rustls::PeerIncompatible::Tls12NotOffered))
    }
    fn verify_tls13_signature(
        &self,
        m: &[u8],
        c: &CertificateDer<'_>,
        d: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(m, c, d, &self.algs)
    }
    fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
        vec![rustls::SignatureScheme::ED25519]
    }
}

/// ring with the X25519MLKEM768 hybrid first (noq's `ring-ml-kem`), then X25519.
fn provider() -> Arc<rustls::crypto::CryptoProvider> {
    let base = rustls::crypto::ring::default_provider();
    Arc::new(rustls::crypto::CryptoProvider {
        kx_groups: vec![noq::crypto::rustls::X25519MLKEM768, rustls::crypto::ring::kx_group::X25519],
        ..base
    })
}

fn transport() -> Arc<noq::TransportConfig> {
    let mut t = noq::TransportConfig::default();
    t.max_idle_timeout(Some(Duration::from_secs(30).try_into().unwrap()));
    t.datagram_receive_buffer_size(Some(1 << 20));
    Arc::new(t)
}

fn server_config(seed: &[u8; 32], seen: Arc<Mutex<Option<[u8; 32]>>>) -> noq::ServerConfig {
    let p = provider();
    let (cert, key) = certificate(seed);
    let verifier = Arc::new(ClientVerifier { seen, algs: p.signature_verification_algorithms });
    let mut tls = rustls::ServerConfig::builder_with_provider(p)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_client_cert_verifier(verifier)
        .with_single_cert(vec![cert], key)
        .unwrap();
    tls.alpn_protocols = vec![ALPN.to_vec()];
    tls.max_early_data_size = 0;
    let mut s = noq::ServerConfig::with_crypto(Arc::new(noq::crypto::rustls::QuicServerConfig::try_from(tls).unwrap()));
    s.transport_config(transport());
    s
}

fn client_config(seed: &[u8; 32], expected: [u8; 32]) -> noq::ClientConfig {
    let p = provider();
    let (cert, key) = certificate(seed);
    let verifier = Arc::new(ServerVerifier { expected, algs: p.signature_verification_algorithms });
    let mut tls = rustls::ClientConfig::builder_with_provider(p)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .dangerous()
        .with_custom_certificate_verifier(verifier)
        .with_client_auth_cert(vec![cert], key)
        .unwrap();
    tls.alpn_protocols = vec![ALPN.to_vec()];
    let mut c = noq::ClientConfig::new(Arc::new(noq::crypto::rustls::QuicClientConfig::try_from(tls).unwrap()));
    c.transport_config(transport());
    c
}

/// Echo every stream and DATAGRAM (first byte set to 0xee) of a noq connection.
fn spawn_echo(conn: noq::Connection) {
    let c2 = conn.clone();
    tokio::spawn(async move {
        while let Ok(d) = c2.read_datagram().await {
            if d.first() != Some(&0xee) {
                let mut v = d.to_vec();
                v[0] = 0xee;
                let _ = c2.send_datagram(v.into());
            }
        }
    });
    tokio::spawn(async move {
        while let Ok((mut send, mut recv)) = conn.accept_bi().await {
            tokio::spawn(async move {
                let data = recv.read_to_end(64 << 20).await.unwrap();
                send.write_all(&data).await.unwrap();
                send.finish().unwrap();
                let _ = send.stopped().await;
            });
        }
    });
}

// ---------------------------------------------------------------------------
// Pion nodes
// ---------------------------------------------------------------------------

struct Proc {
    child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
}

impl Proc {
    fn spawn(bin: &str) -> Proc {
        let mut child = Command::new(bin).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().expect("spawn the Pion node");
        let stdin = child.stdin.take().unwrap();
        let stdout = BufReader::new(child.stdout.take().unwrap());
        Proc { child, stdin, stdout }
    }

    fn command(&mut self, line: &str) -> Vec<String> {
        writeln!(self.stdin, "{line}").unwrap();
        self.stdin.flush().unwrap();
        let mut out = Vec::new();
        loop {
            let mut l = String::new();
            if self.stdout.read_line(&mut l).unwrap() == 0 {
                panic!("Pion node exited");
            }
            let l = l.trim_end().to_string();
            if l == "END" {
                return out;
            }
            out.push(l);
        }
    }
}

enum Ctl {
    /// A command line; `{now}` is replaced with the clock.
    Cmd(String),
    /// Move to a new socket without telling the endpoint (a NAT rebinding).
    Rebind,
    /// Move to a new socket and tell the endpoint (a network change).
    NetChange,
    /// Drop UDP datagrams in both directions.
    BlockUdp(bool),
    WsUp,
    WsIn(Vec<u8>),
    Stop,
}

struct Node {
    name: &'static str,
    ctl: mpsc::Sender<Ctl>,
    log: Arc<Mutex<Vec<String>>>,
    addr: Arc<Mutex<SocketAddr>>,
    id: [u8; 32],
    ws_out: Option<tokio::sync::mpsc::UnboundedSender<Vec<u8>>>,
    join: Option<std::thread::JoinHandle<()>>,
}

impl Node {
    fn start(name: &'static str, bin: &str, seed: [u8; 32], relay: Option<String>) -> (Node, Option<tokio::sync::mpsc::UnboundedReceiver<Vec<u8>>>) {
        Node::start_with(name, bin, seed, relay, "1")
    }

    /// `init` is the tail of the `INIT` line: `<pq 0|1> [rpk]`.
    fn start_with(
        name: &'static str,
        bin: &str,
        seed: [u8; 32],
        relay: Option<String>,
        init: &'static str,
    ) -> (Node, Option<tokio::sync::mpsc::UnboundedReceiver<Vec<u8>>>) {
        let (ctl_tx, ctl_rx) = mpsc::channel::<Ctl>();
        let log = Arc::new(Mutex::new(Vec::new()));
        let sock = UdpSocket::bind("127.0.0.1:0").unwrap();
        let addr = Arc::new(Mutex::new(sock.local_addr().unwrap()));
        let (ws_tx, ws_rx) = tokio::sync::mpsc::unbounded_channel::<Vec<u8>>();
        let have_relay = relay.is_some();
        let bin = bin.to_string();
        let log2 = log.clone();
        let addr2 = addr.clone();
        let ws_tx2 = ws_tx.clone();
        let relay_arg = relay.clone().unwrap_or_else(|| "-".to_string());
        let join = std::thread::spawn(move || {
            let start = Instant::now();
            let now = || start.elapsed().as_micros() as u64 + 1_000_000;
            let mut proc = Proc::spawn(&bin);
            let mut sock = sock;
            let mut timer: Option<u64> = None;
            let mut blocked = false;
            let mut buf = vec![0u8; 65536];
            let handle = |lines: Vec<String>, timer: &mut Option<u64>, sock: &UdpSocket, blocked: bool| {
                *timer = None;
                for l in lines {
                    let f: Vec<&str> = l.splitn(4, ' ').collect();
                    match f[0] {
                        "UDP" => {
                            if !blocked {
                                let to: SocketAddr = f[1].parse().unwrap();
                                let _ = sock.send_to(&unhex(f[3]), to);
                            }
                        }
                        "WSOUT" => {
                            let _ = ws_tx2.send(unhex(f[1]));
                        }
                        "TIMER" => *timer = Some(f[1].parse().unwrap()),
                        _ => {
                            if std::env::var("INTEROP_VERBOSE").is_ok() {
                                eprintln!("[{name}] {l}");
                            }
                            log2.lock().unwrap().push(l);
                        }
                    }
                }
            };
            let seed_hex = hex(&seed);
            let lines = proc.command(&format!("INIT {} {seed_hex} {relay_arg} {init}", now()));
            handle(lines, &mut timer, &sock, blocked);
            let lines = proc.command(&format!("LOCAL {} {}", now(), sock.local_addr().unwrap()));
            handle(lines, &mut timer, &sock, blocked);
            loop {
                let mut stop = false;
                while let Ok(c) = ctl_rx.try_recv() {
                    let line = match c {
                        Ctl::Cmd(s) => Some(s.replace("{now}", &now().to_string())),
                        Ctl::WsUp => Some(format!("WS {} 2", now())),
                        Ctl::WsIn(d) => Some(format!("WSIN {} {}", now(), hex(&d))),
                        Ctl::BlockUdp(b) => {
                            blocked = b;
                            None
                        }
                        Ctl::Rebind | Ctl::NetChange => {
                            let tell = matches!(c, Ctl::NetChange);
                            sock = UdpSocket::bind("127.0.0.1:0").unwrap();
                            *addr2.lock().unwrap() = sock.local_addr().unwrap();
                            if tell { Some(format!("NETCHANGE {} {}", now(), sock.local_addr().unwrap())) } else { None }
                        }
                        Ctl::Stop => {
                            stop = true;
                            None
                        }
                    };
                    if let Some(line) = line {
                        let lines = proc.command(&line);
                        handle(lines, &mut timer, &sock, blocked);
                    }
                }
                if stop {
                    let _ = proc.child.kill();
                    let _ = proc.child.wait();
                    return;
                }
                let wait = match timer {
                    Some(t) => t.saturating_sub(now()).clamp(200, 2000),
                    None => 2000,
                };
                sock.set_read_timeout(Some(Duration::from_micros(wait))).unwrap();
                match sock.recv_from(&mut buf) {
                    Ok((n, from)) => {
                        if !blocked {
                            let lines = proc.command(&format!("UDPIN {} {} 0 {}", now(), from, hex(&buf[..n])));
                            handle(lines, &mut timer, &sock, blocked);
                        }
                    }
                    Err(_) => {}
                }
                if let Some(t) = timer {
                    if now() >= t {
                        let lines = proc.command(&format!("TICK {}", now()));
                        handle(lines, &mut timer, &sock, blocked);
                    }
                }
            }
        });
        let id = endpoint_id(&seed);
        let node = Node { name, ctl: ctl_tx, log, addr, id, ws_out: if have_relay { Some(ws_tx) } else { None }, join: Some(join) };
        (node, if have_relay { Some(ws_rx) } else { None })
    }

    fn send(&self, line: String) {
        self.ctl.send(Ctl::Cmd(line)).unwrap();
    }

    fn addr(&self) -> SocketAddr {
        *self.addr.lock().unwrap()
    }

    fn log(&self) -> Vec<String> {
        self.log.lock().unwrap().clone()
    }

    /// Waits until a log line satisfies `pred`; returns it.
    async fn wait(&self, what: &str, secs: u64, pred: impl Fn(&str) -> bool) -> Result<String, String> {
        let deadline = Instant::now() + Duration::from_secs(secs);
        loop {
            if let Some(l) = self.log().iter().find(|l| pred(l)) {
                return Ok(l.clone());
            }
            if Instant::now() > deadline {
                return Err(format!("{}: timed out waiting for {what}; log tail: {:?}", self.name, self.log().iter().rev().take(12).collect::<Vec<_>>()));
            }
            tokio::time::sleep(Duration::from_millis(5)).await;
        }
    }

    fn stop(mut self) {
        let _ = self.ctl.send(Ctl::Stop);
        if let Some(j) = self.join.take() {
            let _ = j.join();
        }
    }
}

/// Connects a node to the relay server over WebSocket (`iroh-relay-v2`) and pipes messages.
async fn attach_relay(node: &Node, mut ws_rx: tokio::sync::mpsc::UnboundedReceiver<Vec<u8>>, relay: SocketAddr) -> Result<(), String> {
    let uri: http::Uri = format!("ws://{relay}/relay").parse().unwrap();
    let (mut ws, _) = tokio_websockets::ClientBuilder::from_uri(uri)
        .add_header(http::header::SEC_WEBSOCKET_PROTOCOL, http::HeaderValue::from_static("iroh-relay-v2"))
        .map_err(|e| e.to_string())?
        .connect()
        .await
        .map_err(|e| format!("relay websocket: {e}"))?;
    node.ctl.send(Ctl::WsUp).unwrap();
    let ctl = node.ctl.clone();
    tokio::spawn(async move {
        loop {
            tokio::select! {
                out = ws_rx.recv() => match out {
                    Some(d) => if ws.send(tokio_websockets::Message::binary(d)).await.is_err() { break },
                    None => break,
                },
                msg = ws.next() => match msg {
                    Some(Ok(m)) => if m.is_binary() {
                        if ctl.send(Ctl::WsIn(m.into_payload().to_vec())).is_err() { break }
                    },
                    _ => break,
                },
            }
        }
    });
    Ok(())
}

fn has(log: &[String], prefix: &str) -> bool {
    log.iter().any(|l| l.starts_with(prefix))
}

/// Opens a stream from `node`, sends `len` bytes and waits for the echo; returns elapsed ms.
async fn echo_stream(node: &Node, handle: &str, len: usize, salt: usize, secs: u64) -> Result<f64, String> {
    let before = node.log().len();
    let t0 = Instant::now();
    node.send(format!("SEND {{now}} {handle} {len} {salt}"));
    let opened = node.wait("OPENED", 10, |l| l.starts_with(&format!("EV OPENED {handle} "))).await?;
    let _ = opened;
    let want = sha_hex(&pattern(len, salt));
    let tail = format!("{len} {want}");
    let deadline = Instant::now() + Duration::from_secs(secs);
    loop {
        let log = node.log();
        if log[before..].iter().any(|l| l.starts_with(&format!("EV STREAM {handle} ")) && l.ends_with(&tail)) {
            return Ok(t0.elapsed().as_secs_f64() * 1000.0);
        }
        if Instant::now() > deadline {
            return Err(format!("{}: no echo of {len} bytes; tail {:?}", node.name, log.iter().rev().take(10).collect::<Vec<_>>()));
        }
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
}

/// Sends `count` DATAGRAMs and waits for at least `min` echoes.
async fn echo_datagrams(node: &Node, handle: &str, count: usize, len: usize, min: usize) -> Result<usize, String> {
    let before = node.log().len();
    node.send(format!("DGRAMS {{now}} {handle} {count} {len}"));
    let deadline = Instant::now() + Duration::from_secs(5);
    loop {
        let n = node.log()[before..].iter().filter(|l| l.starts_with(&format!("EV DGRAM {handle} {len} "))).count();
        if n >= min || Instant::now() > deadline {
            return if n >= min { Ok(n) } else { Err(format!("{}: {n} of {count} DATAGRAM echoes", node.name)) };
        }
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
}

fn group_of(line: &str) -> String {
    line.rsplit("group=").next().unwrap_or("").to_string()
}

async fn status(node: &Node, handle: &str) -> String {
    let before = node.log().len();
    node.send(format!("STATUS {{now}} {handle}"));
    for _ in 0..400 {
        let log = node.log();
        if let Some(l) = log[before..].iter().find(|l| l.starts_with("EV STATUS_PATH")) {
            return l.clone();
        }
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    String::new()
}

async fn stats(node: &Node) -> (u64, u64) {
    let before = node.log().len();
    node.send("STATUS {now} 0".to_string());
    for _ in 0..400 {
        let log = node.log();
        if let Some(l) = log[before..].iter().find(|l| l.starts_with("EV STATS")) {
            let get = |k: &str| l.split(' ').find_map(|p| p.strip_prefix(k)).and_then(|v| v.parse().ok()).unwrap_or(0);
            return (get("udp_tx="), get("relay_tx="));
        }
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    (0, 0)
}

// ---------------------------------------------------------------------------
// Scenarios
// ---------------------------------------------------------------------------

async fn pion_pion(bin: &str) -> Result<(), String> {
    let mut cfg = iroh_relay::server::ServerConfig::default();
    cfg.relay = Some(iroh_relay::server::RelayConfig::new("127.0.0.1:0".parse::<SocketAddr>().unwrap()));
    let server = iroh_relay::server::Server::spawn(cfg).await.map_err(|e| format!("relay server: {e}"))?;
    let relay_addr = server.http_addr().unwrap();
    let url = format!("http://{relay_addr}/");
    println!("pion-pion: iroh-relay 1.5.0 server at {relay_addr}");
    let (a, a_ws) = Node::start("A", bin, random_seed(), Some(url.clone()));
    let (b, b_ws) = Node::start("B", bin, random_seed(), Some(url.clone()));
    attach_relay(&a, a_ws.unwrap(), relay_addr).await?;
    attach_relay(&b, b_ws.unwrap(), relay_addr).await?;
    a.wait("relay handshake", 10, |l| l == "EV RELAY_READY").await?;
    b.wait("relay handshake", 10, |l| l == "EV RELAY_READY").await?;
    println!("  both endpoints authenticated to the relay (ServerChallenge / ClientAuth)");
    // Phase 1: UDP blocked, the connection runs through the relay.
    a.ctl.send(Ctl::BlockUdp(true)).unwrap();
    b.ctl.send(Ctl::BlockUdp(true)).unwrap();
    a.send(format!("CONNECT {{now}} {} {url} {}", hex(&b.id), b.addr()));
    let ha = a.wait("HANDLE", 10, |l| l.starts_with("HANDLE ")).await?[7..].to_string();
    let ca = a.wait("connected", 15, |l| l.starts_with("EV CONNECTED")).await?;
    let cb = b.wait("accepted", 15, |l| l.starts_with("EV CONNECTED")).await?;
    if !ca.contains(&hex(&b.id)) || !cb.contains(&hex(&a.id)) {
        return Err(format!("wrong peers: {ca} / {cb}"));
    }
    println!("  connected through the relay, group {} (X25519MLKEM768 = 4588)", group_of(&ca));
    let st = status(&a, &ha).await;
    if !st.contains("relay") {
        return Err(format!("expected the relay path, got {st}"));
    }
    let ms = echo_stream(&a, &ha, 256 * 1024, 1, 30).await?;
    let n = echo_datagrams(&a, &ha, 16, 900, 12).await?;
    println!("  relay path: 256 KiB stream echoed in {ms:.1} ms, {n}/16 DATAGRAM echoes");
    // Phase 2: UDP opens, Disco finds the direct path and the client migrates.
    a.ctl.send(Ctl::BlockUdp(false)).unwrap();
    b.ctl.send(Ctl::BlockUdp(false)).unwrap();
    let mig = a.wait("migration to the direct path", 20, |l| l.starts_with("EV CONNPATH") && l.contains("direct")).await?;
    println!("  Relay -> Direct: {mig}");
    let (udp0, relay0) = stats(&a).await;
    let ms = echo_stream(&a, &ha, 8 << 20, 2, 60).await?;
    let (udp1, relay1) = stats(&a).await;
    let n = echo_datagrams(&a, &ha, 32, 1000, 28).await?;
    println!(
        "  direct path: 8 MiB stream echoed in {ms:.1} ms ({:.1} MiB/s both ways), {n}/32 DATAGRAM echoes; datagrams sent udp +{} relay +{}",
        16.0 / (ms / 1000.0),
        udp1 - udp0,
        relay1 - relay0
    );
    if relay1 - relay0 > (udp1 - udp0) / 20 {
        return Err("bulk data still went through the relay".into());
    }
    // Phase 3: NAT rebinding (A's socket moves; A is not told). B's server follows.
    let b_before = b.log().len();
    a.ctl.send(Ctl::Rebind).unwrap();
    tokio::time::sleep(Duration::from_millis(50)).await;
    let ms = echo_stream(&a, &ha, 1 << 20, 3, 30).await?;
    let new_a = a.addr().to_string();
    let followed = b.log()[b_before..].iter().any(|l| l.starts_with("EV CONNPATH") && l.contains(&new_a));
    if !followed {
        return Err(format!("server did not follow the rebinding to {new_a}: {:?}", &b.log()[b_before..]));
    }
    println!("  NAT rebinding to {new_a}: server followed, 1 MiB echoed in {ms:.1} ms");
    // Phase 4: network change (new socket, endpoint told): client migrates to a fresh local path.
    a.ctl.send(Ctl::NetChange).unwrap();
    tokio::time::sleep(Duration::from_millis(50)).await;
    let ms = echo_stream(&a, &ha, 1 << 20, 4, 30).await?;
    println!("  network change to {}: 1 MiB echoed in {ms:.1} ms", a.addr());
    // Phase 5: UDP dies, Disco falls back to the relay; then UDP returns.
    a.ctl.send(Ctl::BlockUdp(true)).unwrap();
    b.ctl.send(Ctl::BlockUdp(true)).unwrap();
    let a_before = a.log().len();
    let deadline = Instant::now() + Duration::from_secs(30);
    loop {
        if a.log()[a_before..].iter().any(|l| l.starts_with("EV CONNPATH") && l.contains("relay")) {
            break;
        }
        if Instant::now() > deadline {
            return Err(format!("no fallback to the relay: {:?}", &a.log()[a_before..]));
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    let ms = echo_stream(&a, &ha, 256 * 1024, 5, 30).await?;
    println!("  UDP dead: fell back to the relay, 256 KiB echoed in {ms:.1} ms");
    a.ctl.send(Ctl::BlockUdp(false)).unwrap();
    b.ctl.send(Ctl::BlockUdp(false)).unwrap();
    let a_before = a.log().len();
    let deadline = Instant::now() + Duration::from_secs(30);
    loop {
        if a.log()[a_before..].iter().any(|l| l.starts_with("EV CONNPATH") && l.contains("direct")) {
            break;
        }
        if Instant::now() > deadline {
            return Err("no upgrade after UDP returned".into());
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    let ms = echo_stream(&a, &ha, 1 << 20, 6, 30).await?;
    println!("  UDP back: direct again, 1 MiB echoed in {ms:.1} ms");
    a.send(format!("CLOSE {{now}} {ha} 0"));
    b.wait("close", 10, |l| l.starts_with("EV CLOSED")).await?;
    let _ = (&a.ws_out, &b.ws_out);
    a.stop();
    b.stop();
    server.shutdown().await.map_err(|e| e.to_string())?;
    println!("pion-pion: ok");
    Ok(())
}

async fn pion_noq(bin: &str) -> Result<(), String> {
    let rust_seed = random_seed();
    let rust_id = endpoint_id(&rust_seed);
    let seen = Arc::new(Mutex::new(None));
    let ep = noq::Endpoint::server(server_config(&rust_seed, seen.clone()), "127.0.0.1:0".parse().unwrap()).map_err(|e| e.to_string())?;
    let addr = ep.local_addr().unwrap();
    let ep2 = ep.clone();
    tokio::spawn(async move {
        while let Some(inc) = ep2.accept().await {
            if let Ok(conn) = inc.await {
                spawn_echo(conn);
            }
        }
    });
    let (a, _) = Node::start("A", bin, random_seed(), None);
    a.send(format!("CONNECT {{now}} {} - {addr}", hex(&rust_id)));
    let ha = a.wait("HANDLE", 10, |l| l.starts_with("HANDLE ")).await?[7..].to_string();
    let ca = a.wait("connected", 15, |l| l.starts_with("EV CONNECTED") || l.starts_with("EV FAILED")).await?;
    if !ca.starts_with("EV CONNECTED") || !ca.contains(&hex(&rust_id)) {
        return Err(format!("Pion -> noq: {ca}"));
    }
    // The TLS 1.3 client is connected before the server has read its Certificate: wait for noq.
    let deadline = Instant::now() + Duration::from_secs(5);
    while seen.lock().unwrap().is_none() && Instant::now() < deadline {
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    if *seen.lock().unwrap() != Some(a.id) {
        return Err("noq did not authenticate the Pion client certificate".into());
    }
    let group = group_of(&ca);
    println!("pion-noq: Pion dialed noq at {addr}; mutual Ed25519 certificates verified both ways; group {group}");
    if group != "4588" {
        return Err("expected X25519MLKEM768".into());
    }
    let ms = echo_stream(&a, &ha, 4 << 20, 7, 30).await?;
    let n = echo_datagrams(&a, &ha, 32, 1000, 28).await?;
    println!("  4 MiB stream echoed by noq in {ms:.1} ms, {n}/32 DATAGRAM echoes");
    a.send(format!("CLOSE {{now}} {ha} 0"));
    tokio::time::sleep(Duration::from_millis(100)).await;
    a.stop();
    ep.close(0u32.into(), b"");
    println!("pion-noq: ok");
    Ok(())
}

async fn noq_pion(bin: &str) -> Result<(), String> {
    let pion_seed = random_seed();
    let (b, _) = Node::start("B", bin, pion_seed, None);
    tokio::time::sleep(Duration::from_millis(100)).await;
    let rust_seed = random_seed();
    let ep = noq::Endpoint::client("127.0.0.1:0".parse().unwrap()).map_err(|e| e.to_string())?;
    ep.set_default_client_config(client_config(&rust_seed, b.id));
    let conn = ep
        .connect(b.addr(), &dns_name(&b.id))
        .map_err(|e| e.to_string())?
        .await
        .map_err(|e| format!("noq -> Pion handshake: {e}"))?;
    let cb = b.wait("accepted", 15, |l| l.starts_with("EV CONNECTED")).await?;
    if !cb.contains(&hex(&endpoint_id(&rust_seed))) {
        return Err(format!("Pion authenticated the wrong client: {cb}"));
    }
    println!("noq-pion: noq dialed Pion at {}; Pion verified noq's certificate; group {}", b.addr(), group_of(&cb));
    if group_of(&cb) != "4588" {
        return Err("expected X25519MLKEM768".into());
    }
    let data = pattern(4 << 20, 8);
    let t0 = Instant::now();
    let (mut send, mut recv) = conn.open_bi().await.map_err(|e| e.to_string())?;
    let writer = tokio::spawn(async move {
        send.write_all(&data).await.unwrap();
        send.finish().unwrap();
        data
    });
    let back = recv.read_to_end(64 << 20).await.map_err(|e| e.to_string())?;
    let data = writer.await.unwrap();
    if back != data {
        return Err("stream echo differs".into());
    }
    println!("  4 MiB stream echoed by Pion in {:.1} ms", t0.elapsed().as_secs_f64() * 1000.0);
    let mut echoed = 0;
    for i in 0..32u8 {
        let mut d = pattern(1000, i as usize);
        d[0] = i;
        let _ = conn.send_datagram(d.into());
    }
    let deadline = Instant::now() + Duration::from_secs(5);
    while echoed < 28 && Instant::now() < deadline {
        if let Ok(Ok(d)) = tokio::time::timeout(Duration::from_millis(200), conn.read_datagram()).await {
            if d.first() == Some(&0xee) && d.len() == 1000 {
                echoed += 1;
            }
        }
    }
    println!("  {echoed}/32 DATAGRAM echoes from Pion");
    if echoed < 28 {
        return Err("too few DATAGRAM echoes".into());
    }
    conn.close(0u32.into(), b"done");
    b.wait("close", 10, |l| l.starts_with("EV CLOSED")).await?;
    b.stop();
    println!("noq-pion: ok");
    Ok(())
}

// ---------------------------------------------------------------------------
// Rust iroh 1.0.3 (raw public keys)
// ---------------------------------------------------------------------------

/// An unmodified `iroh` 1.0.3 endpoint on 127.0.0.1 only, no relay and no address lookup.
/// `pq` installs X25519MLKEM768 then X25519; otherwise ring's defaults (X25519 first).
async fn iroh_endpoint(seed: &[u8; 32], pq: bool) -> Result<iroh::Endpoint, String> {
    let mut b = iroh::Endpoint::builder(iroh::endpoint::presets::Minimal)
        .secret_key(iroh::SecretKey::from_bytes(seed))
        .alpns(vec![ALPN.to_vec()])
        .relay_mode(iroh::RelayMode::Disabled)
        .clear_ip_transports()
        .bind_addr("127.0.0.1:0")
        .map_err(|e| e.to_string())?;
    if pq {
        b = b.crypto_provider(provider());
    }
    b.bind().await.map_err(|e| format!("iroh bind: {e}"))
}

fn iroh_addr(ep: &iroh::Endpoint) -> SocketAddr {
    ep.bound_sockets().into_iter().find(|a| a.is_ipv4()).expect("an IPv4 socket")
}

fn group_name(pq: bool) -> &'static str {
    if pq { "4588" } else { "29" }
}

/// Echo every stream and DATAGRAM (first byte set to 0xee) of an iroh connection.
fn spawn_iroh_echo(conn: iroh::endpoint::Connection) {
    let c2 = conn.clone();
    tokio::spawn(async move {
        while let Ok(d) = c2.read_datagram().await {
            if d.first() != Some(&0xee) {
                let mut v = d.to_vec();
                v[0] = 0xee;
                let _ = c2.send_datagram(v.into());
            }
        }
    });
    tokio::spawn(async move {
        while let Ok((mut send, mut recv)) = conn.accept_bi().await {
            tokio::spawn(async move {
                let data = recv.read_to_end(64 << 20).await.unwrap();
                send.write_all(&data).await.unwrap();
                send.finish().unwrap();
                let _ = send.stopped().await;
            });
        }
    });
}

async fn pion_iroh_once(bin: &str, pq: bool) -> Result<(), String> {
    let rust_seed = random_seed();
    let ep = iroh_endpoint(&rust_seed, pq).await?;
    let rust_id = *ep.id().as_bytes();
    if rust_id != endpoint_id(&rust_seed) {
        return Err("iroh endpoint id differs from the Ed25519 public key".into());
    }
    let addr = iroh_addr(&ep);
    let seen = Arc::new(Mutex::new(None));
    let seen2 = seen.clone();
    let ep2 = ep.clone();
    tokio::spawn(async move {
        while let Some(inc) = ep2.accept().await {
            match inc.await {
                Ok(conn) => {
                    *seen2.lock().unwrap() = Some((*conn.remote_id().as_bytes(), conn.alpn().to_vec()));
                    spawn_iroh_echo(conn);
                }
                Err(e) => eprintln!("iroh accept: {e}"),
            }
        }
    });
    let (a, _) = Node::start_with("A", bin, random_seed(), None, if pq { "1 rpk" } else { "0 rpk" });
    a.send(format!("CONNECT {{now}} {} - {addr}", hex(&rust_id)));
    let ha = a.wait("HANDLE", 10, |l| l.starts_with("HANDLE ")).await?[7..].to_string();
    let ca = a.wait("connected", 15, |l| l.starts_with("EV CONNECTED") || l.starts_with("EV FAILED")).await?;
    if !ca.starts_with("EV CONNECTED") || !ca.contains(&hex(&rust_id)) {
        return Err(format!("Pion -> iroh: {ca}"));
    }
    if !ca.contains("identity=rpk") {
        return Err(format!("iroh did not answer with a raw public key: {ca}"));
    }
    let deadline = Instant::now() + Duration::from_secs(5);
    while seen.lock().unwrap().is_none() && Instant::now() < deadline {
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    match seen.lock().unwrap().clone() {
        Some((id, alpn)) if id == a.id && alpn == ALPN => {}
        other => return Err(format!("iroh authenticated {other:?}, expected the Pion endpoint id")),
    }
    let group = group_of(&ca);
    println!(
        "pion-iroh: Pion dialed iroh 1.0.3 at {addr}; RFC 7250 raw public keys verified both ways (iroh remote_id = Pion id); group {group}"
    );
    if group != group_name(pq) {
        return Err(format!("expected group {}", group_name(pq)));
    }
    let ms = echo_stream(&a, &ha, 4 << 20, 9, 30).await?;
    let n = echo_datagrams(&a, &ha, 32, 1000, 28).await?;
    println!("  4 MiB stream echoed by iroh in {ms:.1} ms (SHA-256 {}), {n}/32 DATAGRAM echoes", &sha_hex(&pattern(4 << 20, 9))[..16]);
    a.send(format!("CLOSE {{now}} {ha} 0"));
    tokio::time::sleep(Duration::from_millis(100)).await;
    a.stop();
    ep.close().await;
    Ok(())
}

async fn pion_iroh(bin: &str) -> Result<(), String> {
    pion_iroh_once(bin, true).await?;
    pion_iroh_once(bin, false).await?;
    println!("pion-iroh: ok");
    Ok(())
}

async fn iroh_pion_once(bin: &str, pq: bool) -> Result<(), String> {
    let (b, _) = Node::start_with("B", bin, random_seed(), None, if pq { "1 rpk" } else { "0 rpk" });
    tokio::time::sleep(Duration::from_millis(100)).await;
    let rust_seed = random_seed();
    let ep = iroh_endpoint(&rust_seed, pq).await?;
    let peer = iroh::PublicKey::from_bytes(&b.id).map_err(|e| e.to_string())?;
    let conn = ep
        .connect(iroh::EndpointAddr::new(peer).with_ip_addr(b.addr()), ALPN)
        .await
        .map_err(|e| format!("iroh -> Pion handshake: {e}"))?;
    if *conn.remote_id().as_bytes() != b.id || conn.alpn() != ALPN {
        return Err("iroh authenticated the wrong Pion endpoint".into());
    }
    let cb = b.wait("accepted", 15, |l| l.starts_with("EV CONNECTED")).await?;
    if !cb.contains(&hex(&endpoint_id(&rust_seed))) {
        return Err(format!("Pion authenticated the wrong client: {cb}"));
    }
    if !cb.contains("identity=rpk") {
        return Err(format!("iroh did not authenticate with a raw public key: {cb}"));
    }
    println!(
        "iroh-pion: iroh 1.0.3 dialed Pion at {}; RFC 7250 raw public keys verified both ways; group {}",
        b.addr(),
        group_of(&cb)
    );
    if group_of(&cb) != group_name(pq) {
        return Err(format!("expected group {}", group_name(pq)));
    }
    let data = pattern(4 << 20, 10);
    let want = sha_hex(&data);
    let t0 = Instant::now();
    let (mut send, mut recv) = conn.open_bi().await.map_err(|e| e.to_string())?;
    let writer = tokio::spawn(async move {
        send.write_all(&data).await.unwrap();
        send.finish().unwrap();
    });
    let back = recv.read_to_end(64 << 20).await.map_err(|e| e.to_string())?;
    writer.await.unwrap();
    let got = sha_hex(&back);
    if got != want || back.len() != 4 << 20 {
        return Err(format!("stream echo differs: {} bytes, SHA-256 {got}", back.len()));
    }
    b.wait("Pion saw the stream", 5, |l| l.starts_with("EV STREAM") && l.ends_with(&format!("{} {want}", 4 << 20))).await?;
    println!("  4 MiB stream echoed by Pion in {:.1} ms (SHA-256 {} both ways)", t0.elapsed().as_secs_f64() * 1000.0, &want[..16]);
    // Each echo is the DATAGRAM with its first byte set to 0xee; match them by SHA-256.
    let mut expected: Vec<String> = Vec::new();
    for i in 0..32u8 {
        let mut d = pattern(1000, i as usize);
        d[0] = i;
        let _ = conn.send_datagram(d.clone().into());
        d[0] = 0xee;
        expected.push(sha_hex(&d));
    }
    let mut echoed = 0;
    let deadline = Instant::now() + Duration::from_secs(5);
    while echoed < 28 && Instant::now() < deadline {
        if let Ok(Ok(d)) = tokio::time::timeout(Duration::from_millis(200), conn.read_datagram()).await {
            if let Some(k) = expected.iter().position(|h| *h == sha_hex(&d)) {
                expected.remove(k);
                echoed += 1;
            }
        }
    }
    println!("  {echoed}/32 DATAGRAM echoes from Pion matched by SHA-256");
    if echoed < 28 {
        return Err("too few DATAGRAM echoes".into());
    }
    conn.close(0u32.into(), b"done");
    b.wait("close", 10, |l| l.starts_with("EV CLOSED")).await?;
    b.stop();
    ep.close().await;
    Ok(())
}

async fn iroh_pion(bin: &str) -> Result<(), String> {
    iroh_pion_once(bin, true).await?;
    iroh_pion_once(bin, false).await?;
    println!("iroh-pion: ok");
    Ok(())
}

// ---------------------------------------------------------------------------
// Rust iroh 1.0.3 through a real iroh-relay 1.5.0: relay -> direct -> relay (multipath)
// ---------------------------------------------------------------------------

/// An in-process `iroh-relay` 1.5.0 server on 127.0.0.1 (plain HTTP, WebSocket at `/relay`).
async fn relay_server() -> Result<(iroh_relay::server::Server, SocketAddr, String), String> {
    let mut cfg = iroh_relay::server::ServerConfig::default();
    cfg.relay = Some(iroh_relay::server::RelayConfig::new("127.0.0.1:0".parse::<SocketAddr>().unwrap()));
    let server = iroh_relay::server::Server::spawn(cfg).await.map_err(|e| format!("relay server: {e}"))?;
    let addr = server.http_addr().unwrap();
    Ok((server, addr, format!("http://{addr}/")))
}

/// An unmodified `iroh` 1.0.3 endpoint with the local relay as its home relay, UDP on
/// 127.0.0.1 only and QUIC address discovery reports in both directions.
async fn iroh_relay_endpoint(seed: &[u8; 32], url: &str) -> Result<iroh::Endpoint, String> {
    let relay_url: iroh::RelayUrl = url.parse().map_err(|e| format!("relay url: {e}"))?;
    let transport = iroh::endpoint::QuicTransportConfig::builder()
        .send_observed_address_reports(true)
        .receive_observed_address_reports(true)
        .build();
    let ep = iroh::Endpoint::builder(iroh::endpoint::presets::Minimal)
        .secret_key(iroh::SecretKey::from_bytes(seed))
        .alpns(vec![ALPN.to_vec()])
        .relay_mode(iroh::RelayMode::Custom(iroh::RelayMap::from(relay_url)))
        .transport_config(transport)
        .crypto_provider(provider())
        .clear_ip_transports()
        .bind_addr("127.0.0.1:0")
        .map_err(|e| e.to_string())?
        .bind()
        .await
        .map_err(|e| format!("iroh bind: {e}"))?;
    tokio::time::timeout(Duration::from_secs(20), ep.online()).await.map_err(|_| "iroh never reached the relay".to_string())?;
    Ok(ep)
}

/// `(paths, selected path is IP, a validated-looking IP path is open)` of an iroh connection.
fn iroh_paths(conn: &iroh::endpoint::Connection) -> (usize, bool, bool, String) {
    let list = conn.paths();
    let mut ip_selected = false;
    let mut has_ip = false;
    let mut desc = Vec::new();
    for p in list.iter() {
        if p.is_ip() {
            has_ip = true;
            if p.is_selected() {
                ip_selected = true;
            }
        }
        desc.push(format!(
            "{}{}{}",
            if p.is_relay() { "relay" } else if p.is_ip() { "ip" } else { "other" },
            if p.is_selected() { "*" } else { "" },
            format!("(rtt {:?})", p.rtt())
        ));
    }
    (list.len(), ip_selected, has_ip, desc.join(" "))
}

async fn wait_iroh_direct(conn: &iroh::endpoint::Connection, want: bool, secs: u64) -> Result<String, String> {
    let deadline = Instant::now() + Duration::from_secs(secs);
    loop {
        let (_, sel, _, desc) = iroh_paths(conn);
        if sel == want {
            return Ok(desc);
        }
        if Instant::now() > deadline {
            return Err(format!("iroh path selection never became {}: {desc}", if want { "direct" } else { "relay" }));
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
}

async fn wait_connpath(node: &Node, from: usize, what: &str, secs: u64) -> Result<String, String> {
    let deadline = Instant::now() + Duration::from_secs(secs);
    loop {
        if let Some(l) = node.log()[from..].iter().find(|l| l.starts_with("EV CONNPATH") && l.contains(what)) {
            return Ok(l.clone());
        }
        if Instant::now() > deadline {
            return Err(format!("{}: no ConnectionPath {what}; tail {:?}", node.name, node.log().iter().rev().take(10).collect::<Vec<_>>()));
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
}

async fn status_lines(node: &Node, handle: &str) -> (String, String) {
    let before = node.log().len();
    node.send(format!("STATUS {{now}} {handle}"));
    for _ in 0..400 {
        let log = node.log();
        let paths = log[before..].iter().find(|l| l.starts_with("EV PATHS"));
        let observed = log[before..].iter().find(|l| l.starts_with("EV OBSERVED"));
        if let (Some(p), Some(o)) = (paths, observed) {
            return (p.clone(), o.clone());
        }
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    (String::new(), String::new())
}

/// iroh opens a stream, writes `len` pattern bytes and reads the echo; returns the SHA-256 of
/// the echo, after `during` ran once the first quarter was written.
async fn iroh_echo(conn: &iroh::endpoint::Connection, len: usize, salt: usize, cut: Option<&Node>) -> Result<(String, f64), String> {
    let data = pattern(len, salt);
    let want = sha_hex(&data);
    let t0 = Instant::now();
    let (mut send, mut recv) = conn.open_bi().await.map_err(|e| e.to_string())?;
    let ctl = cut.map(|n| n.ctl.clone());
    let writer = tokio::spawn(async move {
        let quarter = data.len() / 4;
        send.write_all(&data[..quarter]).await.unwrap();
        if let Some(c) = ctl {
            // Black-hole UDP in the middle of the transfer.
            tokio::time::sleep(Duration::from_millis(20)).await;
            c.send(Ctl::BlockUdp(true)).unwrap();
        }
        send.write_all(&data[quarter..]).await.unwrap();
        send.finish().unwrap();
    });
    let back = tokio::time::timeout(Duration::from_secs(90), recv.read_to_end(64 << 20))
        .await
        .map_err(|_| "echo timed out".to_string())?
        .map_err(|e| e.to_string())?;
    writer.await.unwrap();
    let got = sha_hex(&back);
    if got != want || back.len() != len {
        return Err(format!("stream echo differs: {} bytes, SHA-256 {got}", back.len()));
    }
    Ok((got, t0.elapsed().as_secs_f64() * 1000.0))
}

async fn iroh_datagrams(conn: &iroh::endpoint::Connection, count: u8) -> usize {
    let mut expected: Vec<String> = Vec::new();
    for i in 0..count {
        let mut d = pattern(1000, i as usize + 40);
        d[0] = i;
        let _ = conn.send_datagram(d.clone().into());
        d[0] = 0xee;
        expected.push(sha_hex(&d));
    }
    let mut echoed = 0;
    let deadline = Instant::now() + Duration::from_secs(5);
    while echoed < count as usize && Instant::now() < deadline {
        if let Ok(Ok(d)) = tokio::time::timeout(Duration::from_millis(200), conn.read_datagram()).await {
            if let Some(k) = expected.iter().position(|h| *h == sha_hex(&d)) {
                expected.remove(k);
                echoed += 1;
            }
        }
    }
    echoed
}

async fn iroh_pion_relay(bin: &str) -> Result<(), String> {
    let (server, relay_addr, url) = relay_server().await?;
    println!("iroh-pion-relay: iroh-relay 1.5.0 server at {relay_addr}");
    let (b, b_ws) = Node::start_with("B", bin, random_seed(), Some(url.clone()), "1 rpk");
    attach_relay(&b, b_ws.unwrap(), relay_addr).await?;
    b.wait("relay handshake", 10, |l| l == "EV RELAY_READY").await?;
    b.ctl.send(Ctl::BlockUdp(true)).unwrap();
    let rust_seed = random_seed();
    let ep = iroh_relay_endpoint(&rust_seed, &url).await?;
    let peer = iroh::PublicKey::from_bytes(&b.id).map_err(|e| e.to_string())?;
    let relay_url: iroh::RelayUrl = url.parse().unwrap();
    // Scenario 1: only the endpoint id and the relay URL; UDP to Pion is blocked.
    let conn = tokio::time::timeout(Duration::from_secs(20), ep.connect(iroh::EndpointAddr::new(peer).with_relay_url(relay_url), ALPN))
        .await
        .map_err(|_| "iroh -> Pion dial timed out".to_string())?
        .map_err(|e| format!("iroh -> Pion handshake: {e}"))?;
    let cb = b.wait("accepted", 15, |l| l.starts_with("EV CONNECTED")).await?;
    if !cb.contains(&hex(&endpoint_id(&rust_seed))) || !cb.contains("identity=rpk") {
        return Err(format!("Pion authenticated the wrong client: {cb}"));
    }
    let hb = cb.split(' ').nth(2).unwrap().to_string();
    let (paths, _) = status_lines(&b, &hb).await;
    if !paths.contains("multipath=true") || !paths.contains("relay") {
        return Err(format!("expected a multipath relay connection: {paths}"));
    }
    let (sha, ms) = iroh_echo(&conn, 1 << 20, 11, None).await?;
    let n = iroh_datagrams(&conn, 16).await;
    let (_, sel, _, desc) = iroh_paths(&conn);
    if sel {
        return Err(format!("expected the relay path while UDP is blocked: {desc}"));
    }
    println!("  [1 relay] iroh 1.0.3 dialed Pion by id + relay URL only; multipath negotiated; 1 MiB echoed in {ms:.1} ms (SHA-256 {}), {n}/16 DATAGRAM echoes; iroh paths: {desc}", &sha[..16]);
    if n < 14 {
        return Err("too few DATAGRAM echoes over the relay".into());
    }
    // Scenario 2: UDP opens; iroh starts NAT traversal rounds and opens a direct path.
    let b_before = b.log().len();
    b.ctl.send(Ctl::BlockUdp(false)).unwrap();
    let desc = wait_iroh_direct(&conn, true, 40).await?;
    let pion_path = wait_connpath(&b, b_before, "direct", 20).await?;
    let (_, relay0) = stats(&b).await;
    let (sha, ms) = iroh_echo(&conn, 4 << 20, 12, None).await?;
    let (_, relay1) = stats(&b).await;
    let n = iroh_datagrams(&conn, 32).await;
    let (paths, observed) = status_lines(&b, &hb).await;
    println!("  [2 direct] NAT traversal opened a direct path: iroh {desc}; Pion {pion_path}");
    println!("    4 MiB echoed in {ms:.1} ms (SHA-256 {}), relay datagrams +{}, {n}/32 DATAGRAM echoes", &sha[..16], relay1 - relay0);
    println!("    Pion {paths}");
    println!("    Pion {observed}");
    if relay1 - relay0 > 200 {
        return Err("bulk data still went through the relay".into());
    }
    if !observed.contains("127.0.0.1:") {
        return Err(format!("no QUIC address discovery report from iroh: {observed}"));
    }
    // Scenario 3: UDP black-holed in the middle of an 8 MiB echo.
    let b_before = b.log().len();
    let (sha, ms) = iroh_echo(&conn, 8 << 20, 13, Some(&b)).await?;
    let pion_path = wait_connpath(&b, b_before, "relay", 30).await?;
    let desc = wait_iroh_direct(&conn, false, 40).await?;
    let n = iroh_datagrams(&conn, 16).await;
    println!("  [3 fallback] UDP black-holed mid-transfer: 8 MiB echo finished in {ms:.1} ms (SHA-256 {} both ways), Pion {pion_path}; iroh {desc}; {n}/16 DATAGRAM echoes on the relay", &sha[..16]);
    if n < 14 {
        return Err("too few DATAGRAM echoes after the fallback".into());
    }
    let (sha, ms) = iroh_echo(&conn, 1 << 20, 14, None).await?;
    println!("    1 MiB echoed on the relay afterwards in {ms:.1} ms (SHA-256 {})", &sha[..16]);
    conn.close(0u32.into(), b"done");
    b.wait("close", 10, |l| l.starts_with("EV CLOSED")).await?;
    b.stop();
    ep.close().await;
    server.shutdown().await.map_err(|e| e.to_string())?;
    println!("iroh-pion-relay: ok");
    Ok(())
}

async fn pion_iroh_relay(bin: &str) -> Result<(), String> {
    let (server, relay_addr, url) = relay_server().await?;
    println!("pion-iroh-relay: iroh-relay 1.5.0 server at {relay_addr}");
    let rust_seed = random_seed();
    let ep = iroh_relay_endpoint(&rust_seed, &url).await?;
    let rust_id = *ep.id().as_bytes();
    let accepted: Arc<Mutex<Option<iroh::endpoint::Connection>>> = Arc::new(Mutex::new(None));
    let acc2 = accepted.clone();
    let ep2 = ep.clone();
    tokio::spawn(async move {
        while let Some(inc) = ep2.accept().await {
            match inc.await {
                Ok(conn) => {
                    *acc2.lock().unwrap() = Some(conn.clone());
                    spawn_iroh_echo(conn);
                }
                Err(e) => eprintln!("iroh accept: {e}"),
            }
        }
    });
    let (a, a_ws) = Node::start_with("A", bin, random_seed(), Some(url.clone()), "1 rpk");
    attach_relay(&a, a_ws.unwrap(), relay_addr).await?;
    a.wait("relay handshake", 10, |l| l == "EV RELAY_READY").await?;
    a.ctl.send(Ctl::BlockUdp(true)).unwrap();
    // Scenario 1: dial with only the endpoint id and the relay URL; UDP blocked.
    a.send(format!("CONNECT {{now}} {} {url} -", hex(&rust_id)));
    let ha = a.wait("HANDLE", 10, |l| l.starts_with("HANDLE ")).await?[7..].to_string();
    let ca = a.wait("connected", 20, |l| l.starts_with("EV CONNECTED") || l.starts_with("EV FAILED")).await?;
    if !ca.starts_with("EV CONNECTED") || !ca.contains(&hex(&rust_id)) || !ca.contains("identity=rpk") {
        return Err(format!("Pion -> iroh over the relay: {ca}"));
    }
    let deadline = Instant::now() + Duration::from_secs(5);
    while accepted.lock().unwrap().is_none() && Instant::now() < deadline {
        tokio::time::sleep(Duration::from_millis(5)).await;
    }
    let conn = accepted.lock().unwrap().clone().ok_or("iroh accepted nothing")?;
    if *conn.remote_id().as_bytes() != a.id {
        return Err("iroh authenticated the wrong Pion endpoint".into());
    }
    let (paths, _) = status_lines(&a, &ha).await;
    if !paths.contains("multipath=true") {
        return Err(format!("multipath not negotiated: {paths}"));
    }
    let ms = echo_stream(&a, &ha, 1 << 20, 15, 30).await?;
    let n = echo_datagrams(&a, &ha, 16, 900, 14).await?;
    println!("  [1 relay] Pion dialed iroh 1.0.3 by id + relay URL only; multipath negotiated; 1 MiB echoed in {ms:.1} ms (SHA-256 {}), {n}/16 DATAGRAM echoes; {paths}", &sha_hex(&pattern(1 << 20, 15))[..16]);
    // Scenario 2: UDP opens; Pion runs NAT traversal rounds and opens the direct path.
    let a_before = a.log().len();
    a.ctl.send(Ctl::BlockUdp(false)).unwrap();
    let pion_path = wait_connpath(&a, a_before, "direct", 40).await?;
    let desc = wait_iroh_direct(&conn, true, 30).await?;
    let (_, relay0) = stats(&a).await;
    let ms = echo_stream(&a, &ha, 4 << 20, 16, 60).await?;
    let (_, relay1) = stats(&a).await;
    let n = echo_datagrams(&a, &ha, 32, 1000, 30).await?;
    let (paths, observed) = status_lines(&a, &ha).await;
    println!("  [2 direct] NAT traversal opened a direct path: Pion {pion_path}; iroh {desc}");
    println!("    4 MiB echoed in {ms:.1} ms (SHA-256 {}), relay datagrams +{}, {n}/32 DATAGRAM echoes", &sha_hex(&pattern(4 << 20, 16))[..16], relay1 - relay0);
    println!("    Pion {paths}");
    println!("    Pion {observed}");
    if relay1 - relay0 > 200 {
        return Err("bulk data still went through the relay".into());
    }
    if !observed.contains("127.0.0.1:") {
        return Err(format!("no QUIC address discovery report from iroh: {observed}"));
    }
    // Scenario 3: UDP black-holed while an 8 MiB echo is in flight.
    let a_before = a.log().len();
    let t0 = Instant::now();
    a.send(format!("SEND {{now}} {ha} {} 17", 8 << 20));
    tokio::time::sleep(Duration::from_millis(30)).await;
    a.ctl.send(Ctl::BlockUdp(true)).unwrap();
    let want = sha_hex(&pattern(8 << 20, 17));
    let tail = format!("{} {want}", 8 << 20);
    let deadline = Instant::now() + Duration::from_secs(90);
    loop {
        if a.log()[a_before..].iter().any(|l| l.starts_with(&format!("EV STREAM {ha} ")) && l.ends_with(&tail)) {
            break;
        }
        if Instant::now() > deadline {
            return Err(format!("8 MiB echo did not finish after the cut; tail {:?}", a.log().iter().rev().take(10).collect::<Vec<_>>()));
        }
        tokio::time::sleep(Duration::from_millis(10)).await;
    }
    let ms = t0.elapsed().as_secs_f64() * 1000.0;
    let pion_path = wait_connpath(&a, a_before, "relay", 30).await?;
    let desc = wait_iroh_direct(&conn, false, 40).await?;
    let n = echo_datagrams(&a, &ha, 16, 900, 14).await?;
    println!("  [3 fallback] UDP black-holed mid-transfer: 8 MiB echo finished in {ms:.1} ms (SHA-256 {} both ways), Pion {pion_path}; iroh {desc}; {n}/16 DATAGRAM echoes on the relay", &want[..16]);
    let ms = echo_stream(&a, &ha, 1 << 20, 18, 30).await?;
    println!("    1 MiB echoed on the relay afterwards in {ms:.1} ms");
    a.send(format!("CLOSE {{now}} {ha} 0"));
    tokio::time::sleep(Duration::from_millis(100)).await;
    a.stop();
    ep.close().await;
    server.shutdown().await.map_err(|e| e.to_string())?;
    println!("pion-iroh-relay: ok");
    Ok(())
}

#[tokio::main]
async fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mut bin = String::new();
    let mut scenario = "all".to_string();
    let mut i = 1;
    while i < args.len() {
        match args[i].as_str() {
            "--pion" => {
                bin = args[i + 1].clone();
                i += 1;
            }
            "--scenario" => {
                scenario = args[i + 1].clone();
                i += 1;
            }
            _ => {}
        }
        i += 1;
    }
    let mut failed = false;
    for s in ["pion-pion", "pion-noq", "noq-pion", "pion-iroh", "iroh-pion", "pion-iroh-relay", "iroh-pion-relay"] {
        if scenario != "all" && scenario != s {
            continue;
        }
        let r = match s {
            "pion-pion" => pion_pion(&bin).await,
            "pion-noq" => pion_noq(&bin).await,
            "noq-pion" => noq_pion(&bin).await,
            "pion-iroh" => pion_iroh(&bin).await,
            "iroh-pion" => iroh_pion(&bin).await,
            "pion-iroh-relay" => pion_iroh_relay(&bin).await,
            _ => iroh_pion_relay(&bin).await,
        };
        if let Err(e) = r {
            eprintln!("{s}: FAILED: {e}");
            failed = true;
        }
    }
    let _ = has;
    if failed {
        std::process::exit(1);
    }
    println!("interop: all scenarios passed");
}
