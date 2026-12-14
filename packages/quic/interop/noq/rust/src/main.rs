//! Real-UDP interoperability between the Pion `quic` package and Rust `noq`.
//!
//! The Pion peer is Sans-IO: this harness owns its UDP socket and clock and relays datagrams
//! over a line protocol (see `../pion/src/main.pion`). The noq peer runs on tokio.
//!
//!   noq_interop --pion <peer binary> [--scenario pion-client|pion-server|retry|all]

// ring's provider is deprecated only for lacking post-quantum key exchange; both peers use X25519.
#![allow(deprecated)]

use std::io::{BufRead, BufReader, Write};
use std::net::{SocketAddr, UdpSocket};
use std::process::{Child, ChildStdin, ChildStdout, Command, Stdio};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use bytes::Bytes;
use noq::rustls;
use sha2::{Digest, Sha256};

const ALPN: &[u8] = b"pion-noq";
const FIRST: usize = 1 << 20;
const SECOND: usize = 256 * 1024;
const DATAGRAMS: usize = 8;

fn hex(data: &[u8]) -> String {
    data.iter().map(|b| format!("{b:02x}")).collect()
}

fn unhex(s: &str) -> Vec<u8> {
    (0..s.len() / 2).map(|i| u8::from_str_radix(&s[2 * i..2 * i + 2], 16).unwrap()).collect()
}

fn pattern_byte(stream: u64, offset: usize) -> u8 {
    ((offset * 31 + offset / 257 + stream as usize * 17) % 256) as u8
}

fn pattern(stream: u64, offset: usize, length: usize) -> Vec<u8> {
    (0..length).map(|i| pattern_byte(stream, offset + i)).collect()
}

fn random_hex(n: usize) -> String {
    let t = Instant::now().elapsed().as_nanos() ^ std::process::id() as u128;
    let mut h = Sha256::new();
    h.update(t.to_le_bytes());
    h.update(format!("{:?}", std::time::SystemTime::now()).as_bytes());
    let mut out = Vec::new();
    let mut block = h.finalize().to_vec();
    while out.len() < n {
        out.extend_from_slice(&block);
        block = Sha256::digest(&block).to_vec();
    }
    hex(&out[..n])
}

/// The Pion peer process and its line protocol.
struct Peer {
    _child: Child,
    stdin: ChildStdin,
    stdout: BufReader<ChildStdout>,
}

impl Peer {
    fn spawn(bin: &str) -> Peer {
        let mut child = Command::new(bin)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .spawn()
            .expect("spawn the Pion peer");
        let stdin = child.stdin.take().unwrap();
        let stdout = BufReader::new(child.stdout.take().unwrap());
        Peer { _child: child, stdin, stdout }
    }

    fn command(&mut self, line: &str) -> Vec<String> {
        writeln!(self.stdin, "{line}").unwrap();
        self.stdin.flush().unwrap();
        let mut out = Vec::new();
        loop {
            let mut l = String::new();
            if self.stdout.read_line(&mut l).unwrap() == 0 {
                panic!("Pion peer exited");
            }
            let l = l.trim_end().to_string();
            if l == "END" {
                return out;
            }
            out.push(l);
        }
    }
}

/// Relays the Pion peer's datagrams over a real UDP socket until `stop` or the deadline.
struct Relay {
    log: Arc<Mutex<Vec<String>>>,
    addr: SocketAddr,
}

fn run_relay(
    bin: String,
    init: impl FnOnce(u64, SocketAddr) -> String + Send + 'static,
    default_peer: Option<SocketAddr>,
    done: impl Fn(&[String]) -> bool + Send + 'static,
    retries: Arc<Mutex<usize>>,
) -> (Relay, std::thread::JoinHandle<()>) {
    let sock = UdpSocket::bind("127.0.0.1:0").unwrap();
    let addr = sock.local_addr().unwrap();
    let log = Arc::new(Mutex::new(Vec::new()));
    let log2 = log.clone();
    let handle = std::thread::spawn(move || {
        let start = Instant::now();
        let now = || start.elapsed().as_millis() as u64 + 1000;
        let mut peer = Peer::spawn(&bin);
        let mut timer: Option<u64> = None;
        let mut buf = vec![0u8; 65536];
        let handle_lines = |lines: Vec<String>, timer: &mut Option<u64>, sock: &UdpSocket| {
            *timer = None;
            for l in lines {
                let f: Vec<&str> = l.split(' ').collect();
                match f[0] {
                    "TX" => {
                        let data = unhex(f[2]);
                        let to = if f[1] == "-" {
                            default_peer.unwrap()
                        } else {
                            String::from_utf8(unhex(f[1])).unwrap().parse().unwrap()
                        };
                        if !data.is_empty() && data[0] & 0xf0 == 0xf0 {
                            *retries.lock().unwrap() += 1;
                        }
                        let _ = sock.send_to(&data, to);
                    }
                    "TIMER" => *timer = Some(f[1].parse().unwrap()),
                    _ => {
                        eprintln!("pion: {l}");
                        log2.lock().unwrap().push(l.clone());
                    }
                }
            }
        };
        let first = peer.command(&init(now(), addr));
        handle_lines(first, &mut timer, &sock);
        let deadline = Instant::now() + Duration::from_secs(60);
        while Instant::now() < deadline {
            if done(&log2.lock().unwrap()) {
                // Let the closing packets and timers run briefly.
                let end = Instant::now() + Duration::from_millis(300);
                while Instant::now() < end {
                    sock.set_read_timeout(Some(Duration::from_millis(20))).unwrap();
                    if let Ok((n, from)) = sock.recv_from(&mut buf) {
                        let cmd = format!("RX {} {} {}", now(), hex(from.to_string().as_bytes()), hex(&buf[..n]));
                        let lines = peer.command(&cmd);
                        handle_lines(lines, &mut timer, &sock);
                    }
                }
                return;
            }
            let wait = match timer {
                Some(t) => t.saturating_sub(now()).clamp(1, 50),
                None => 50,
            };
            sock.set_read_timeout(Some(Duration::from_millis(wait))).unwrap();
            let lines = match sock.recv_from(&mut buf) {
                Ok((n, from)) => {
                    let cmd = format!("RX {} {} {}", now(), hex(from.to_string().as_bytes()), hex(&buf[..n]));
                    peer.command(&cmd)
                }
                Err(_) => peer.command(&format!("TICK {}", now())),
            };
            handle_lines(lines, &mut timer, &sock);
        }
        eprintln!("relay: deadline reached");
    });
    (Relay { log, addr }, handle)
}

fn has(log: &[String], prefix: &str) -> bool {
    log.iter().any(|l| l.starts_with(prefix))
}

fn value(log: &[String], prefix: &str) -> Option<String> {
    log.iter().find(|l| l.starts_with(prefix)).map(|l| l[prefix.len()..].trim().to_string())
}

fn transport() -> noq::TransportConfig {
    let mut t = noq::TransportConfig::default();
    t.max_idle_timeout(Some(Duration::from_secs(30).try_into().unwrap()));
    t.datagram_receive_buffer_size(Some(1 << 20));
    t
}

/// Pion client against a noq echo server.
async fn pion_client(bin: &str) -> Result<(), String> {
    let cert = rcgen::generate_simple_self_signed(vec!["localhost".into()]).unwrap();
    let cert_der = cert.cert.der().to_vec();
    let mut tls = rustls::ServerConfig::builder()
        .with_no_client_auth()
        .with_single_cert(
            vec![cert_der.clone().into()],
            rustls::pki_types::PrivateKeyDer::Pkcs8(cert.signing_key.serialize_der().into()),
        )
        .unwrap();
    tls.alpn_protocols = vec![ALPN.to_vec()];
    tls.max_early_data_size = 0;
    let crypto = noq::crypto::rustls::QuicServerConfig::try_from(tls).unwrap();
    let mut server_config2 = noq::ServerConfig::with_crypto(Arc::new(crypto));
    server_config2.transport_config(Arc::new(transport()));
    let endpoint = noq::Endpoint::server(server_config2, "127.0.0.1:0".parse().unwrap()).unwrap();
    let server_addr = endpoint.local_addr().unwrap();
    let (export_tx, export_rx) = tokio::sync::oneshot::channel::<(Vec<u8>, String)>();
    let ep2 = endpoint.clone();
    tokio::spawn(async move {
        let conn = ep2.accept().await.unwrap().await.unwrap();
        let mut out = [0u8; 32];
        conn.export_keying_material(&mut out, b"EXPORTER-noq-interop", b"pion").unwrap();
        let c2 = conn.clone();
        tokio::spawn(async move {
            while let Ok(d) = c2.read_datagram().await {
                let _ = c2.send_datagram(d);
            }
        });
        let c3 = conn.clone();
        tokio::spawn(async move {
            while let Ok((mut send, mut recv)) = c3.accept_bi().await {
                tokio::spawn(async move {
                    let data = recv.read_to_end(64 << 20).await.unwrap();
                    send.write_all(&data).await.unwrap();
                    send.finish().unwrap();
                    let _ = send.stopped().await;
                });
            }
        });
        let reason = conn.closed().await;
        let _ = export_tx.send((out.to_vec(), format!("{reason:?}")));
    });
    let pin = hex(&Sha256::digest(&cert_der));
    let seed = random_hex(32);
    let retries = Arc::new(Mutex::new(0));
    let (relay, join) = run_relay(
        bin.to_string(),
        move |now, _| {
            let unix = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_secs();
            format!("CLIENT {now} {pin} {seed} 1452 {unix}")
        },
        Some(server_addr),
        |log| has(log, "DONE") || has(log, "ERROR"),
        retries,
    );
    let _ = relay.addr;
    tokio::task::spawn_blocking(move || join.join().unwrap()).await.unwrap();
    let log = relay.log.lock().unwrap().clone();
    let (theirs, reason) = tokio::time::timeout(Duration::from_secs(5), export_rx)
        .await
        .map_err(|_| "noq server never saw the connection close".to_string())?
        .unwrap();
    if has(&log, "ERROR") {
        return Err(format!("Pion client reported an error: {log:?}"));
    }
    for need in ["CONFIRMED", "ECHO_OK 1048576", "DGRAM_OK 8", "KEY_UPDATED", "ECHO_OK 262144", "DONE"] {
        if !has(&log, need) {
            return Err(format!("missing {need}: {log:?}"));
        }
    }
    if value(&log, "EXPORT ") != Some(hex(&theirs)) {
        return Err(format!("exporter mismatch: pion {:?} noq {}", value(&log, "EXPORT "), hex(&theirs)));
    }
    if !reason.contains("ApplicationClosed") || !reason.contains("42") {
        return Err(format!("unexpected close at noq: {reason}"));
    }
    println!("pion-client -> noq-server: handshake, 1 MiB echo, {DATAGRAMS} datagrams, key update + 256 KiB echo, exporter, close: OK");
    Ok(())
}

#[derive(Debug)]
struct AcceptCert(Vec<u8>, Arc<rustls::crypto::CryptoProvider>);

impl rustls::client::danger::ServerCertVerifier for AcceptCert {
    fn verify_server_cert(
        &self,
        end_entity: &rustls::pki_types::CertificateDer<'_>,
        _: &[rustls::pki_types::CertificateDer<'_>],
        _: &rustls::pki_types::ServerName<'_>,
        _: &[u8],
        _: rustls::pki_types::UnixTime,
    ) -> Result<rustls::client::danger::ServerCertVerified, rustls::Error> {
        if end_entity.as_ref() == self.0.as_slice() {
            Ok(rustls::client::danger::ServerCertVerified::assertion())
        } else {
            Err(rustls::Error::General("unexpected certificate".into()))
        }
    }
    fn verify_tls12_signature(
        &self,
        _: &[u8],
        _: &rustls::pki_types::CertificateDer<'_>,
        _: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::General("TLS 1.2".into()))
    }
    fn verify_tls13_signature(
        &self,
        message: &[u8],
        cert: &rustls::pki_types::CertificateDer<'_>,
        dss: &rustls::DigitallySignedStruct,
    ) -> Result<rustls::client::danger::HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(message, cert, dss, &self.1.signature_verification_algorithms)
    }
    fn supported_verify_schemes(&self) -> Vec<rustls::SignatureScheme> {
        self.1.signature_verification_algorithms.supported_schemes()
    }
}

async fn echo(conn: &noq::Connection, stream: u64, size: usize) -> Result<(), String> {
    let (mut send, mut recv) = conn.open_bi().await.map_err(|e| e.to_string())?;
    let data = pattern(stream, 0, size);
    let writer = tokio::spawn(async move {
        send.write_all(&data).await.unwrap();
        send.finish().unwrap();
    });
    let back = recv.read_to_end(64 << 20).await.map_err(|e| e.to_string())?;
    writer.await.unwrap();
    if back != pattern(stream, 0, size) {
        return Err(format!("echo of {size} bytes differs"));
    }
    Ok(())
}

/// noq client against the Pion echo server: echoes, datagrams, key update, NAT rebinding, close.
async fn pion_server(bin: &str, retry: bool) -> Result<(), String> {
    let key = rcgen::KeyPair::generate_for(&rcgen::PKCS_ED25519).unwrap();
    let pkcs8 = key.serialize_der();
    // PKCS#8 wraps the 32-byte seed as OCTET STRING (04 20) inside OCTET STRING (04 22).
    let at = pkcs8.windows(4).position(|w| w == [0x04, 0x22, 0x04, 0x20]).expect("Ed25519 PKCS#8 seed") + 4;
    let seed = &pkcs8[at..at + 32];
    let params = rcgen::CertificateParams::new(vec!["localhost".to_string()]).unwrap();
    let cert = params.self_signed(&key).unwrap();
    let cert_der = cert.der().to_vec();
    let cert_hex = hex(&cert_der);
    let seed_hex = hex(seed);
    let secret = random_hex(32);
    let entropy = random_hex(32);
    let retries = Arc::new(Mutex::new(0));
    let (relay, join) = run_relay(
        bin.to_string(),
        move |now, _| format!("SERVER {now} {cert_hex} {seed_hex} {secret} {} {entropy}", if retry { 1 } else { 0 }),
        None,
        |log| has(log, "CLOSED") || has(log, "ERROR"),
        retries.clone(),
    );
    let provider = Arc::new(rustls::crypto::ring::default_provider());
    let mut tls = rustls::ClientConfig::builder_with_provider(provider.clone())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .dangerous()
        .with_custom_certificate_verifier(Arc::new(AcceptCert(cert_der.clone(), provider)))
        .with_no_client_auth();
    tls.alpn_protocols = vec![ALPN.to_vec()];
    let crypto = noq::crypto::rustls::QuicClientConfig::try_from(tls).unwrap();
    let mut client_config = noq::ClientConfig::new(Arc::new(crypto));
    client_config.transport_config(Arc::new(transport()));
    let endpoint = noq::Endpoint::client("127.0.0.1:0".parse().unwrap()).unwrap();
    endpoint.set_default_client_config(client_config);
    let conn = endpoint
        .connect(relay.addr, "localhost")
        .map_err(|e| e.to_string())?
        .await
        .map_err(|e| format!("handshake: {e}"))?;
    echo(&conn, 0, FIRST).await?;
    for i in 0..DATAGRAMS {
        conn.send_datagram(Bytes::from(pattern(1000 + i as u64, 0, 1000))).map_err(|e| e.to_string())?;
    }
    for _ in 0..DATAGRAMS {
        let d = tokio::time::timeout(Duration::from_secs(5), conn.read_datagram())
            .await
            .map_err(|_| "datagram echo timed out".to_string())?
            .map_err(|e| e.to_string())?;
        if d.len() != 1000 {
            return Err("datagram echo size".into());
        }
    }
    conn.force_key_update();
    echo(&conn, 4, SECOND).await?;
    let mut ours = [0u8; 32];
    conn.export_keying_material(&mut ours, b"EXPORTER-noq-interop", b"pion").unwrap();
    // NAT rebinding: the client's address changes under the connection.
    let fresh = std::net::UdpSocket::bind("127.0.0.1:0").unwrap();
    endpoint.rebind(fresh).map_err(|e| e.to_string())?;
    echo(&conn, 8, SECOND).await?;
    tokio::time::sleep(Duration::from_millis(200)).await;
    conn.close(42u32.into(), b"done");
    endpoint.wait_idle().await;
    tokio::task::spawn_blocking(move || join.join().unwrap()).await.unwrap();
    let log = relay.log.lock().unwrap().clone();
    if has(&log, "ERROR") {
        return Err(format!("Pion server reported an error: {log:?}"));
    }
    if value(&log, "EXPORT ") != Some(hex(&ours)) {
        return Err(format!("exporter mismatch: pion {:?} noq {}", value(&log, "EXPORT "), hex(&ours)));
    }
    for need in ["ACCEPTED", "CONFIRMED", "MIGRATED", "VALIDATED", "CLOSED 42 app"] {
        if !has(&log, need) {
            return Err(format!("missing {need}: {log:?}"));
        }
    }
    let retried = *retries.lock().unwrap();
    if retry && retried == 0 {
        return Err("no Retry was sent".into());
    }
    println!(
        "noq-client -> pion-server{}: handshake, 1 MiB echo, {DATAGRAMS} datagrams, key update + 256 KiB echo, exporter, NAT rebinding + 256 KiB echo, close: OK",
        if retry { " (Retry)" } else { "" }
    );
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
            _ => panic!("unknown argument {}", args[i]),
        }
        i += 1;
    }
    let _ = rustls::crypto::ring::default_provider().install_default();
    let mut failed = false;
    if scenario == "all" || scenario == "pion-client" {
        if let Err(e) = pion_client(&bin).await {
            eprintln!("pion-client -> noq-server FAILED: {e}");
            failed = true;
        }
    }
    if scenario == "all" || scenario == "pion-server" {
        if let Err(e) = pion_server(&bin, false).await {
            eprintln!("noq-client -> pion-server FAILED: {e}");
            failed = true;
        }
    }
    if scenario == "all" || scenario == "retry" {
        if let Err(e) = pion_server(&bin, true).await {
            eprintln!("noq-client -> pion-server (Retry) FAILED: {e}");
            failed = true;
        }
    }
    std::process::exit(if failed { 1 } else { 0 });
}
