//! webrtc-rs side of the packages/dtls benchmark; see pion/src/main.pion for the two workloads.
//! Both ends run on one current-thread tokio runtime over the crate's own in-memory pipe.
use std::sync::Arc;

use dtls::cipher_suite::CipherSuiteId;
use dtls::config::{ClientAuthType, Config, ExtendedMasterSecretType};
use dtls::conn::DTLSConn;
use dtls::crypto::Certificate;
use dtls::extension::extension_use_srtp::SrtpProtectionProfile;
use util::conn::conn_pipe::pipe;
use util::KeyingMaterialExporter;

fn digest(der: &[u8]) -> Vec<u8> {
    ring::digest::digest(&ring::digest::SHA256, der).as_ref().to_vec()
}

fn config(own: Certificate, peer: &Certificate) -> Config {
    let want = digest(&peer.certificate[0]);
    Config {
        certificates: vec![own],
        cipher_suites: vec![CipherSuiteId::Tls_Ecdhe_Ecdsa_With_Aes_128_Gcm_Sha256],
        srtp_protection_profiles: vec![SrtpProtectionProfile::Srtp_Aead_Aes_128_Gcm],
        client_auth: ClientAuthType::RequireAnyClientCert,
        extended_master_secret: ExtendedMasterSecretType::Require,
        insecure_skip_verify: true,
        verify_peer_certificate: Some(Arc::new(move |chain, _| {
            if digest(&chain[0]) == want {
                Ok(())
            } else {
                Err(dtls::Error::Other("fingerprint".into()))
            }
        })),
        mtu: 1200,
        ..Default::default()
    }
}

async fn associate(c: &Config, s: &Config) -> (DTLSConn, DTLSConn) {
    let (a, b) = pipe();
    let (client, server) = tokio::join!(
        DTLSConn::new(Arc::new(a), c.clone(), true, None),
        DTLSConn::new(Arc::new(b), s.clone(), false, None)
    );
    (client.unwrap(), server.unwrap())
}

#[tokio::main(flavor = "current_thread")]
async fn main() {
    let args: Vec<String> = std::env::args().collect();
    let n: u64 = args[2].parse().unwrap();
    let a = Certificate::generate_self_signed(vec!["bench".to_owned()]).unwrap();
    let b = Certificate::generate_self_signed(vec!["bench".to_owned()]).unwrap();
    let (c, s) = (config(a.clone(), &b), config(b, &a));
    if args[1] == "hs" {
        for _ in 0..n {
            let (client, server) = associate(&c, &s).await;
            let k = client.connection_state().await.export_keying_material("EXTRACTOR-dtls_srtp", &[], 56).await.unwrap();
            let l = server.connection_state().await.export_keying_material("EXTRACTOR-dtls_srtp", &[], 56).await.unwrap();
            for end in [&client, &server] {
                assert_eq!(end.selected_srtpprotection_profile(), SrtpProtectionProfile::Srtp_Aead_Aes_128_Gcm);
            }
            assert!(k.len() == 56 && k == l, "SRTP keys differ");
            // Ends the background tasks of both ends.
            let _ = tokio::join!(client.close(), server.close());
        }
        println!("handshakes {n} agreed {n}");
        return;
    }
    let (client, server) = associate(&c, &s).await;
    let mut payload: Vec<u8> = (0..1163).map(|i| i as u8).collect();
    let mut got = vec![0u8; 2048];
    let (mut sum, mut bytes) = (0u64, 0u64);
    for i in 0..n {
        payload[..3].copy_from_slice(&i.to_le_bytes()[..3]);
        client.write(&payload, None).await.unwrap();
        let r = server.read(&mut got, None).await.unwrap();
        bytes += r as u64;
        let word = got[0] as u64 + 256 * got[1] as u64 + 65536 * got[2] as u64 + got[r - 1] as u64;
        sum = (sum * 31 + word) & 0xFFFF_FFFF;
    }
    println!("bytes {bytes} sum {sum}");
}
