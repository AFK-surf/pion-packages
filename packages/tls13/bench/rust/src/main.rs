//! Head-to-head benchmark for packages/tls13: Rust `rustls` (aws-lc-rs provider) reference.
//!
//! Same workloads and stdout as `bench/pion_bench`: client and server run in one process
//! over in-memory buffers, TLS 1.3, X25519, an Ed25519 leaf the client pins by SHA-256.
//!
//!   rustls_tls13_bench hs <n>           n full handshakes (X25519, AES-128-GCM), each + 4-byte ping
//!   rustls_tls13_bench hs-hybrid <n>    the same with X25519MLKEM768
//!   rustls_tls13_bench bulk <mib>       1 handshake, then <mib> MiB client -> server (AES-128-GCM)
//!   rustls_tls13_bench bulk-chacha <mib> same with ChaCha20-Poly1305
//!   rustls_tls13_bench quic-hs <n>      n QUIC v1 TLS handshakes (rustls::quic), ALPN h3
use std::io::{Read, Write};
use std::sync::Arc;

use rustls::client::danger::{HandshakeSignatureValid, ServerCertVerified, ServerCertVerifier};
use rustls::crypto::{aws_lc_rs as provider, CryptoProvider, WebPkiSupportedAlgorithms};
use rustls::pki_types::{CertificateDer, PrivateKeyDer, PrivatePkcs8KeyDer, ServerName, UnixTime};
use rustls::{CipherSuite, DigitallySignedStruct, SignatureScheme, SupportedCipherSuite};

const LEAF_DER_HEX: &str = concat!(
    "3082013f3081f2a003020102020102300506032b6570301f311d301b06035504030c1450696f6e205465737420456432",
    "35353139204341301e170d3236303130313030303030305a170d3336303130313030303030305a301631143012060355",
    "04030c0b6578616d706c652e636f6d302a300506032b6570032100bbc93545a9645762fabb1c24161d0b3b9dbb4209cc",
    "de5ab8319da1f491cbdda4a35c305a300c0603551d130101ff04023000300e0603551d0f0101ff040403020780301306",
    "03551d25040c300a06082b0601050507030130250603551d11041e301c820b6578616d706c652e636f6d820d2a2e6578",
    "616d706c652e636f6d300506032b65700341008fdc593159800a24f431c290b2584d68832e3f579434773c615d6ba46c",
    "090866c4bda981f80c2cf7908098bf31fed67ddfacd5b21cef4d9caa15e5b6a02e060f"
);
/// Test-only Ed25519 seed of the fixture leaf.
const LEAF_SEED_HEX: &str = "38dbfa0c8d5f4aaf7f78392f19fc2a33dfbe0d6ef449d3323e375efd5d650bc3";

fn hx(s: &str) -> Vec<u8> {
    (0..s.len()).step_by(2).map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap()).collect()
}

/// Leaf pin by SHA-256 plus TLS 1.3 CertificateVerify (same policy as `TrustAnchor::PinnedLeaf`).
#[derive(Debug)]
struct PinVerifier {
    pin: Vec<u8>,
    algs: WebPkiSupportedAlgorithms,
}

impl ServerCertVerifier for PinVerifier {
    fn verify_server_cert(
        &self,
        end_entity: &CertificateDer<'_>,
        _intermediates: &[CertificateDer<'_>],
        _server_name: &ServerName<'_>,
        _ocsp: &[u8],
        _now: UnixTime,
    ) -> Result<ServerCertVerified, rustls::Error> {
        let digest = provider_sha256(end_entity.as_ref());
        if digest == self.pin {
            Ok(ServerCertVerified::assertion())
        } else {
            Err(rustls::Error::General("pin mismatch".into()))
        }
    }
    fn verify_tls12_signature(
        &self,
        _m: &[u8],
        _c: &CertificateDer<'_>,
        _d: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, rustls::Error> {
        Err(rustls::Error::General("TLS 1.2 disabled".into()))
    }
    fn verify_tls13_signature(
        &self,
        m: &[u8],
        c: &CertificateDer<'_>,
        d: &DigitallySignedStruct,
    ) -> Result<HandshakeSignatureValid, rustls::Error> {
        rustls::crypto::verify_tls13_signature(m, c, d, &self.algs)
    }
    fn supported_verify_schemes(&self) -> Vec<SignatureScheme> {
        self.algs.supported_schemes()
    }
}

fn provider_sha256(data: &[u8]) -> Vec<u8> {
    let h = provider::default_provider();
    let _ = h; // the hash comes from the TLS 1.3 suite's hash provider
    let suite = provider::cipher_suite::TLS13_AES_128_GCM_SHA256;
    let hp = match suite {
        SupportedCipherSuite::Tls13(s) => s.common.hash_provider,
    };
    hp.hash(data).as_ref().to_vec()
}

fn provider_for(suite: CipherSuite, hybrid: bool) -> CryptoProvider {
    let base = provider::default_provider();
    CryptoProvider {
        cipher_suites: base.cipher_suites.iter().copied().filter(|s| s.suite() == suite).collect(),
        kx_groups: if hybrid {
            vec![provider::kx_group::X25519MLKEM768, provider::kx_group::X25519]
        } else {
            vec![provider::kx_group::X25519]
        },
        ..base
    }
}

fn configs(suite: CipherSuite, alpn: Option<&[u8]>) -> (Arc<rustls::ClientConfig>, Arc<rustls::ServerConfig>) {
    configs_kx(suite, alpn, false)
}

fn configs_kx(suite: CipherSuite, alpn: Option<&[u8]>, hybrid: bool) -> (Arc<rustls::ClientConfig>, Arc<rustls::ServerConfig>) {
    let p = Arc::new(provider_for(suite, hybrid));
    let leaf = CertificateDer::from(hx(LEAF_DER_HEX));
    let mut pkcs8 = hx("302e020100300506032b657004220420");
    pkcs8.extend_from_slice(&hx(LEAF_SEED_HEX));
    let key = PrivateKeyDer::Pkcs8(PrivatePkcs8KeyDer::from(pkcs8));
    let mut srv = rustls::ServerConfig::builder_with_provider(p.clone())
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .with_no_client_auth()
        .with_single_cert(vec![leaf.clone()], key)
        .unwrap();
    srv.send_tls13_tickets = 0;
    let verifier = Arc::new(PinVerifier {
        pin: provider_sha256(leaf.as_ref()),
        algs: p.signature_verification_algorithms,
    });
    let mut cli = rustls::ClientConfig::builder_with_provider(p)
        .with_protocol_versions(&[&rustls::version::TLS13])
        .unwrap()
        .dangerous()
        .with_custom_certificate_verifier(verifier)
        .with_no_client_auth();
    cli.resumption = rustls::client::Resumption::disabled();
    if let Some(a) = alpn {
        cli.alpn_protocols = vec![a.to_vec()];
        srv.alpn_protocols = vec![a.to_vec()];
    }
    (Arc::new(cli), Arc::new(srv))
}

/// Move every pending TLS byte from `from` into `to`.
fn pump(from: &mut impl std::ops::DerefMut<Target = rustls::ConnectionCommon<impl Sized>>, to: &mut impl std::ops::DerefMut<Target = rustls::ConnectionCommon<impl Sized>>, buf: &mut Vec<u8>) {
    buf.clear();
    while from.wants_write() {
        from.write_tls(buf).unwrap();
    }
    let mut rd: &[u8] = buf;
    while !rd.is_empty() {
        to.read_tls(&mut rd).unwrap();
        to.process_new_packets().unwrap();
    }
}

/// Running checksum (same as `bench/pion_bench`): every byte whose stream offset is a
/// multiple of 1024 plus the total length, independent of record boundaries.
struct Checksum {
    pos: u64,
    sum: u64,
}

impl Checksum {
    fn add(&mut self, m: &[u8]) {
        let mut j = ((1024 - self.pos % 1024) % 1024) as usize;
        while j < m.len() {
            self.sum += m[j] as u64;
            j += 1024;
        }
        self.pos += m.len() as u64;
        self.sum += m.len() as u64;
    }
}

/// One connection: handshake, then `block` written `count` times client -> server.
fn session(cli: &Arc<rustls::ClientConfig>, srv: &Arc<rustls::ServerConfig>, block: &[u8], count: usize) -> u64 {
    let mut c = rustls::ClientConnection::new(cli.clone(), ServerName::try_from("example.com").unwrap()).unwrap();
    let mut s = rustls::ServerConnection::new(srv.clone()).unwrap();
    let mut wire = Vec::with_capacity(1 << 16);
    while c.is_handshaking() || s.is_handshaking() {
        pump(&mut c, &mut s, &mut wire);
        pump(&mut s, &mut c, &mut wire);
    }
    let mut check = Checksum { pos: 0, sum: 0 };
    let mut rbuf = vec![0u8; 1 << 16];
    for _ in 0..count {
        c.writer().write_all(block).unwrap();
        pump(&mut c, &mut s, &mut wire);
        loop {
            match s.reader().read(&mut rbuf) {
                Ok(0) => break,
                Ok(n) => check.add(&rbuf[..n]),
                Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
                Err(e) => panic!("{e}"),
            }
        }
    }
    check.sum
}

#[allow(deprecated)]
fn quic_session(cli: &Arc<rustls::ClientConfig>, srv: &Arc<rustls::ServerConfig>) -> bool {
    use rustls::quic::{self, Connection, Version};
    let params = vec![0x01u8, 0x02, 0x67, 0x10];
    let mut c = Connection::Client(
        quic::ClientConnection::new(cli.clone(), Version::V1, ServerName::try_from("example.com").unwrap(), params.clone()).unwrap(),
    );
    let mut s = Connection::Server(quic::ServerConnection::new(srv.clone(), Version::V1, params).unwrap());
    let mut buf = Vec::new();
    for _ in 0..8 {
        if !c.is_handshaking() && !s.is_handshaking() {
            break;
        }
        for a in [0, 1] {
            let (from, to) = if a == 0 { (&mut c, &mut s) } else { (&mut s, &mut c) };
                        loop {
                buf.clear();
                let keys = from.write_hs(&mut buf);
                if !buf.is_empty() {
                    to.read_hs(&buf).unwrap();
                }
                if keys.is_none() && buf.is_empty() {
                    break;
                }
            }
        }
    }
    !c.is_handshaking() && !s.is_handshaking() && s.quic_transport_parameters().is_some()
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() < 3 {
        println!("usage: rustls_tls13_bench <hs|bulk|bulk-chacha|quic-hs> <n>");
        std::process::exit(1);
    }
    let n: usize = args[2].parse().unwrap_or(0);
    match args[1].as_str() {
        "hs" | "hs-hybrid" => {
            let (cli, srv) = configs_kx(CipherSuite::TLS13_AES_128_GCM_SHA256, None, args[1] == "hs-hybrid");
            let mut total = 0u64;
            for _ in 0..n {
                total += session(&cli, &srv, b"ping", 1);
            }
            println!("handshakes={n} ping_sum={total}");
        }
        "bulk" | "bulk-chacha" => {
            let suite = if args[1] == "bulk" {
                CipherSuite::TLS13_AES_128_GCM_SHA256
            } else {
                CipherSuite::TLS13_CHACHA20_POLY1305_SHA256
            };
            let (cli, srv) = configs(suite, None);
            let len = n * 1048576;
            let block: Vec<u8> = (0..16384).map(|i| ((i * 31 + 7) & 0xFF) as u8).collect();
            let s = session(&cli, &srv, &block, n * 64);
            println!("bytes={len} sum={s}");
        }
        "quic-hs" => {
            let (cli, srv) = configs(CipherSuite::TLS13_AES_128_GCM_SHA256, Some(b"h3"));
            for _ in 0..n {
                if !quic_session(&cli, &srv) {
                    println!("quic handshake failed");
                    std::process::exit(1);
                }
            }
            println!("quic_handshakes={n}");
        }
        _ => std::process::exit(1),
    }
}
