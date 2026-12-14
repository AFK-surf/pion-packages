//! Bidirectional interoperability check: Pion `TlsClient` / `TlsServer` / `QuicTlsClient` /
//! `QuicTlsServer` against rustls 0.23 (aws-lc-rs) over in-memory transports.
//!
//!   rustls_interop -pion /path/to/tls13_rustls_peer
//!
//! For every scenario both directions run: handshake, application data both ways, a
//! Pion-initiated KeyUpdate with update_requested, data again, an exporter comparison and
//! close_notify. QUIC scenarios exchange CRYPTO data per encryption level and compare the
//! transport parameters and exporter values.
mod fixtures;

use std::io::{Read, Write};
use std::process::{Command, Stdio};
use std::sync::Arc;

use rustls::crypto::{aws_lc_rs as provider, CryptoProvider};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName};
use rustls::{CipherSuite, NamedGroup, RootCertStore};

fn hx(s: &str) -> Vec<u8> {
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect()
}

fn tohex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

/// Result of one Pion command (the last segment of a replayed history).
#[derive(Default, Debug)]
struct Step {
    tx: Vec<Vec<u8>>,
    qtx: Vec<(char, Vec<u8>)>,
    app: Vec<Vec<u8>>,
    connected: Option<Vec<String>>,
    params: Option<Vec<u8>>,
    export: Option<Vec<u8>>,
    closed: bool,
    status: String,
}

struct Pion {
    bin: String,
    history: Vec<String>,
}

impl Pion {
    fn call(&mut self, line: String) -> Step {
        self.history.push(line);
        let mut child = Command::new(&self.bin).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().expect("spawn pion peer");
        child.stdin.take().unwrap().write_all((self.history.join("\n") + "\n").as_bytes()).unwrap();
        let mut out = String::new();
        child.stdout.take().unwrap().read_to_string(&mut out).unwrap();
        child.wait().unwrap();
        let mut segments: Vec<Vec<&str>> = vec![];
        let mut cur = vec![];
        for l in out.lines() {
            cur.push(l);
            if l.starts_with("END ") {
                segments.push(std::mem::take(&mut cur));
            }
        }
        assert_eq!(segments.len(), self.history.len(), "pion peer answered {} of {} commands:\n{out}", segments.len(), self.history.len());
        let mut s = Step::default();
        for l in segments.last().unwrap() {
            if let Some(h) = l.strip_prefix("TX ") {
                if !h.is_empty() {
                    s.tx.push(hx(h));
                }
            } else if let Some(r) = l.strip_prefix("QTX ") {
                let (lvl, h) = r.split_at(1);
                s.qtx.push((lvl.chars().next().unwrap(), hx(h.trim())));
            } else if let Some(h) = l.strip_prefix("APP ") {
                s.app.push(hx(h));
            } else if let Some(r) = l.strip_prefix("CONNECTED ") {
                s.connected = Some(r.split(' ').map(String::from).collect());
            } else if let Some(h) = l.strip_prefix("PARAMS ") {
                s.params = Some(hx(h));
            } else if let Some(h) = l.strip_prefix("EXPORT ") {
                s.export = Some(hx(h));
            } else if *l == "CLOSED" {
                s.closed = true;
            } else if let Some(r) = l.strip_prefix("END ") {
                s.status = r.to_string();
            }
        }
        s
    }

    fn ok(&mut self, line: String) -> Step {
        let s = self.call(line.clone());
        assert_eq!(s.status, "OK", "pion: {} -> {}", &line[..line.len().min(60)], s.status);
        s
    }
}

fn pkcs8_ed25519(seed_hex: &str) -> PrivateKeyDer<'static> {
    let mut k = hx("302e020100300506032b657004220420");
    k.extend_from_slice(&hx(seed_hex));
    PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(k))
}

/// PKCS#8 for an EC scalar without the optional public key (RFC 5915 inside RFC 5208).
fn pkcs8_ec(scalar_hex: &str, curve_oid: &[u8]) -> PrivateKeyDer<'static> {
    let d = hx(scalar_hex);
    let mut ec = vec![0x02, 0x01, 0x01, 0x04, d.len() as u8];
    ec.extend_from_slice(&d);
    let mut ec_seq = vec![0x30, ec.len() as u8];
    ec_seq.extend_from_slice(&ec);
    let mut alg = hx("06072a8648ce3d0201");
    alg.extend_from_slice(curve_oid);
    let mut alg_seq = vec![0x30, alg.len() as u8];
    alg_seq.extend_from_slice(&alg);
    let mut body = vec![0x02, 0x01, 0x00];
    body.extend_from_slice(&alg_seq);
    body.push(0x04);
    body.push(ec_seq.len() as u8);
    body.extend_from_slice(&ec_seq);
    let mut out = vec![0x30, body.len() as u8];
    out.extend_from_slice(&body);
    PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(out))
}

const P256_OID: &str = "06082a8648ce3d030107";
const P384_OID: &str = "06052b81040022";

fn provider_for(scenario: &str, server: bool) -> Arc<CryptoProvider> {
    let base = provider::default_provider();
    let suite = match scenario {
        "aes256" => Some(CipherSuite::TLS13_AES_256_GCM_SHA384),
        "chacha" => Some(CipherSuite::TLS13_CHACHA20_POLY1305_SHA256),
        _ => None,
    };
    let suites = base.cipher_suites.iter().copied().filter(|s| suite.map_or(true, |x| s.suite() == x)).collect();
    use provider::kx_group::*;
    let kx = match scenario {
        "hybrid" | "quic-hybrid" => vec![X25519MLKEM768, X25519],
        // The rustls peer offers only an X25519 share; a Pion server that wants P-256 retries.
        "hrr" | "quic-hrr" if !server => vec![X25519, SECP256R1],
        "hrr" | "quic-hrr" => vec![SECP256R1],
        _ => vec![X25519],
    };
    Arc::new(CryptoProvider { cipher_suites: suites, kx_groups: kx, ..base })
}

fn client_config(scenario: &str) -> Arc<rustls::ClientConfig> {
    let mut roots = RootCertStore::empty();
    let anchor = if scenario == "p384" { fixtures::FX384_ROOT_DER } else { fixtures::FX_CA_ED_DER };
    roots.add(CertificateDer::from(hx(anchor))).unwrap();
    let b = rustls::ClientConfig::builder_with_provider(provider_for(scenario, false))
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_root_certificates(roots);
    let mut cfg = if scenario == "mtls" {
        b.with_client_auth_cert(
            vec![CertificateDer::from(hx(fixtures::SFX_CLIENT_LEAF_DER))],
            pkcs8_ec(fixtures::SFX_CLIENT_LEAF_PRIV, &hx(P256_OID)),
        )
        .unwrap()
    } else {
        b.with_no_client_auth()
    };
    cfg.resumption = rustls::client::Resumption::disabled();
    cfg.alpn_protocols = match scenario {
        "alpn" => vec![b"spdy/3".to_vec(), b"h2".to_vec(), b"http/1.1".to_vec()],
        s if s.starts_with("quic") => vec![b"h3".to_vec()],
        _ => vec![],
    };
    Arc::new(cfg)
}

fn server_config(scenario: &str) -> Arc<rustls::ServerConfig> {
    let p = provider_for(scenario, true);
    let b = rustls::ServerConfig::builder_with_provider(p.clone()).with_protocol_versions(&[&rustls::version::TLS13]).unwrap();
    let b = if scenario == "mtls" {
        let mut roots = RootCertStore::empty();
        roots.add(CertificateDer::from(hx(fixtures::SFX_CLIENT_CA_DER))).unwrap();
        let v = rustls::server::WebPkiClientVerifier::builder_with_provider(Arc::new(roots), p).build().unwrap();
        b.with_client_cert_verifier(v)
    } else {
        b.with_no_client_auth()
    };
    let mut cfg = if scenario == "p384" {
        b.with_single_cert(
            vec![CertificateDer::from(hx(fixtures::FX384_LEAF384_DER)), CertificateDer::from(hx(fixtures::FX384_INT_DER))],
            pkcs8_ec(fixtures::FX384_LEAF384_PRIV, &hx(P384_OID)),
        )
        .unwrap()
    } else {
        b.with_single_cert(vec![CertificateDer::from(hx(fixtures::FX_LEAF_ED_DER))], pkcs8_ed25519(fixtures::FX_LEAF_ED_SEED)).unwrap()
    };
    cfg.send_tls13_tickets = 0;
    cfg.alpn_protocols = match scenario {
        "alpn" => vec![b"h2".to_vec(), b"http/1.1".to_vec()],
        s if s.starts_with("quic") => vec![b"h3".to_vec()],
        _ => vec![],
    };
    Arc::new(cfg)
}

/// Every record the rustls side wants to send.
fn drain(conn: &mut rustls::Connection) -> Vec<u8> {
    let mut out = vec![];
    while conn.wants_write() {
        conn.write_tls(&mut out).unwrap();
    }
    out
}

fn feed(conn: &mut rustls::Connection, data: &[u8]) {
    let mut rd = data;
    while !rd.is_empty() {
        conn.read_tls(&mut rd).unwrap();
        if let Err(e) = conn.process_new_packets() {
            panic!("rustls rejected Pion's records: {e:?}");
        }
    }
}

fn read_app(conn: &mut rustls::Connection) -> Vec<u8> {
    let mut out = vec![];
    let mut buf = [0u8; 65536];
    loop {
        match conn.reader().read(&mut buf) {
            Ok(0) => break,
            Ok(n) => out.extend_from_slice(&buf[..n]),
            Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
            Err(e) => panic!("{e}"),
        }
    }
    out
}

fn group_code(g: Option<&'static dyn rustls::crypto::SupportedKxGroup>) -> u16 {
    u16::from(g.map(|g| g.name()).unwrap_or(NamedGroup::Unknown(0)))
}

fn tls_scenario(pion_bin: &str, scenario: &str, rustls_client: bool) {
    let mut pion = Pion { bin: pion_bin.to_string(), history: vec![] };
    let mut conn: rustls::Connection = if rustls_client {
        pion.ok(format!("TLS SERVER {scenario}"));
        rustls::ClientConnection::new(client_config(scenario), ServerName::try_from("example.com").unwrap()).unwrap().into()
    } else {
        pion.ok(format!("TLS CLIENT {scenario}"));
        rustls::ServerConnection::new(server_config(scenario)).unwrap().into()
    };
    let mut pion_info = None;
    if !rustls_client {
        let s = pion.ok("START".into());
        for t in s.tx {
            feed(&mut conn, &t);
        }
    }
    for _ in 0..8 {
        let out = drain(&mut conn);
        if out.is_empty() {
            break;
        }
        let s = pion.ok(format!("RECV {}", tohex(&out)));
        if s.connected.is_some() {
            pion_info = s.connected.clone();
        }
        for t in s.tx {
            feed(&mut conn, &t);
        }
    }
    assert!(!conn.is_handshaking(), "{scenario}: rustls handshake incomplete");
    let info = pion_info.unwrap_or_else(|| panic!("{scenario}: Pion did not connect"));
    let suite = u16::from(conn.negotiated_cipher_suite().unwrap().suite());
    let group = group_code(conn.negotiated_key_exchange_group());
    assert_eq!(info[0], suite.to_string(), "{scenario}: cipher suite");
    assert_eq!(info[1], group.to_string(), "{scenario}: group");
    let alpn = conn.alpn_protocol().map(|p| String::from_utf8(p.to_vec()).unwrap()).unwrap_or("-".into());
    assert_eq!(info[4], alpn, "{scenario}: ALPN");
    let expect_retry = scenario == "hrr";
    assert_eq!(info[2], if expect_retry { "1" } else { "0" }, "{scenario}: HelloRetryRequest");
    if scenario == "mtls" && !rustls_client {
        assert!(conn.peer_certificates().map_or(false, |c| c.len() == 1), "rustls server got the Pion client certificate");
    }
    if scenario == "mtls" && rustls_client {
        assert_eq!(info[5], "1", "Pion server got the rustls client certificate");
    }
    // Application data both ways, a KeyUpdate from Pion, then data again.
    for round in 0..2 {
        let msg = format!("from rustls {scenario} {round}").into_bytes();
        conn.writer().write_all(&msg).unwrap();
        let out = drain(&mut conn);
        let s = pion.ok(format!("RECV {}", tohex(&out)));
        assert_eq!(s.app.concat(), msg, "{scenario}: rustls -> Pion");
        let back = vec![b'p'; 20000 + round];
        let s = pion.ok(format!("WRITE {}", tohex(&back)));
        for t in s.tx {
            feed(&mut conn, &t);
        }
        assert_eq!(read_app(&mut conn), back, "{scenario}: Pion -> rustls");
        if round == 0 {
            let s = pion.ok("KEYUPDATE".into());
            for t in s.tx {
                feed(&mut conn, &t);
            }
            // rustls answers update_requested with its own KeyUpdate before its next record,
            // so the second round runs on new keys in both directions.
            let answer = drain(&mut conn);
            if !answer.is_empty() {
                let s = pion.ok(format!("RECV {}", tohex(&answer)));
                assert!(s.app.is_empty());
            }
        }
    }
    let label = b"EXPORTER-interop";
    let mut ours = [0u8; 48];
    conn.export_keying_material(&mut ours, label, None).unwrap();
    let s = pion.ok(format!("EXPORT {} 48", tohex(label)));
    assert_eq!(s.export.unwrap(), ours.to_vec(), "{scenario}: exporter");
    conn.send_close_notify();
    let out = drain(&mut conn);
    let s = pion.ok(format!("RECV {}", tohex(&out)));
    assert!(s.closed, "{scenario}: Pion saw close_notify");
    let dir = if rustls_client { "rustls client -> Pion server" } else { "Pion client -> rustls server" };
    println!("ok  {dir:30} {scenario:8} suite={suite:#06x} group={group:#06x} retry={} alpn={alpn}", info[2]);
}

#[allow(deprecated)]
fn quic_scenario(pion_bin: &str, scenario: &str, rustls_client: bool) {
    use rustls::quic::{self, Connection, KeyChange, Version};
    let rparams = hx("0104000075300408000000000030000005048030000006048030000007048030000008024070");
    let mut pion = Pion { bin: pion_bin.to_string(), history: vec![] };
    let mut conn = if rustls_client {
        pion.ok(format!("QUIC SERVER {scenario}"));
        pion.ok("START".into());
        Connection::Client(
            quic::ClientConnection::new(client_config(scenario), Version::V1, ServerName::try_from("example.com").unwrap(), rparams.clone()).unwrap(),
        )
    } else {
        pion.ok(format!("QUIC CLIENT {scenario}"));
        Connection::Server(quic::ServerConnection::new(server_config(scenario), Version::V1, rparams.clone()).unwrap())
    };
    let mut level = 'i';
    let mut pion_info = None;
    let mut pion_params = None;
    let mut pending: Vec<(char, Vec<u8>)> = vec![];
    if !rustls_client {
        let s = pion.ok("START".into());
        pending.extend(s.qtx);
    }
    // write_hs data belongs to the level before a returned key change, so drain it after
    // every read_hs (as quinn does).
    let write_all = |conn: &mut Connection, level: &mut char| -> Vec<(char, Vec<u8>)> {
        let mut outgoing = vec![];
        loop {
            let mut buf = vec![];
            let kc = conn.write_hs(&mut buf);
            if !buf.is_empty() {
                outgoing.push((*level, buf.clone()));
            }
            match kc {
                Some(KeyChange::Handshake { .. }) => *level = 'h',
                Some(KeyChange::OneRtt { .. }) => *level = 'a',
                None => {
                    if buf.is_empty() {
                        break;
                    }
                }
            }
        }
        outgoing
    };
    let mut outgoing = if rustls_client { write_all(&mut conn, &mut level) } else { vec![] };
    for _ in 0..8 {
        for (_, data) in pending.drain(..) {
            conn.read_hs(&data).unwrap();
            outgoing.extend(write_all(&mut conn, &mut level));
        }
        if outgoing.is_empty() {
            break;
        }
        for (l, data) in outgoing.drain(..) {
            let s = pion.ok(format!("QRECV {l} {}", tohex(&data)));
            if s.connected.is_some() {
                pion_info = s.connected.clone();
            }
            if s.params.is_some() {
                pion_params = s.params.clone();
            }
            pending.extend(s.qtx);
        }
    }
    for (_, data) in pending.drain(..) {
        conn.read_hs(&data).unwrap();
    }
    assert!(!conn.is_handshaking(), "{scenario}: rustls QUIC handshake incomplete");
    let info = pion_info.unwrap_or_else(|| panic!("{scenario}: Pion QUIC did not complete"));
    assert_eq!(pion_params.unwrap(), rparams, "{scenario}: Pion got rustls transport parameters");
    let their = conn.quic_transport_parameters().unwrap().to_vec();
    let expect = if rustls_client {
        hx("0104000075300408000000000020000005048020000006048020000007048020000008024080")
    } else {
        hx("0104000075300408000000000010000005048010000006048010000007048010000008024064")
    };
    assert_eq!(their, expect, "{scenario}: rustls got Pion transport parameters");
    let label = b"EXPORTER-quic";
    let mut ours = [0u8; 32];
    conn.export_keying_material(&mut ours, label, None).unwrap();
    let s = pion.ok(format!("EXPORT {} 32", tohex(label)));
    assert_eq!(s.export.unwrap(), ours.to_vec(), "{scenario}: QUIC exporter");
    let group = match &conn {
        Connection::Client(c) => group_code(c.negotiated_key_exchange_group()),
        Connection::Server(s) => group_code(s.negotiated_key_exchange_group()),
    };
    assert_eq!(info[1], group.to_string(), "{scenario}: group");
    assert_eq!(info[4], "h3", "{scenario}: ALPN");
    let dir = if rustls_client { "rustls::quic client -> Pion" } else { "Pion -> rustls::quic server" };
    println!("ok  {dir:30} {scenario:11} group={group:#06x} retry={}", info[2]);
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let pion = match args.iter().position(|a| a == "-pion") {
        Some(i) => args[i + 1].clone(),
        None => {
            eprintln!("usage: rustls_interop -pion <tls13_rustls_peer>");
            std::process::exit(2);
        }
    };
    for scenario in ["x25519", "hybrid", "hrr", "aes256", "chacha", "p384", "mtls", "alpn"] {
        for rustls_client in [true, false] {
            tls_scenario(&pion, scenario, rustls_client);
        }
    }
    for scenario in ["quic", "quic-hybrid", "quic-hrr"] {
        for rustls_client in [true, false] {
            quic_scenario(&pion, scenario, rustls_client);
        }
    }
    println!("rustls interop: all scenarios passed");
}
