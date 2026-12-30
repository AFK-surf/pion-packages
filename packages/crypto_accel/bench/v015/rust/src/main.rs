//! Same workloads as `../pion` (byte-identical stdout):
//!   mlkem768 <n>        n ML-KEM-768 key generations, encapsulations and decapsulations (aws-lc-rs)
//!   chacha <mib>        mib MiB of 16 KiB ChaCha20-Poly1305 records sealed and opened in place (aws-lc-rs)
//!   ed25519-verify <n>  n strict verifications, key decoded on every call (ed25519-dalek)
//!   ed25519-vk <n>      n strict verifications with a decoded `VerifyingKey` (ed25519-dalek)
//!   ed25519-sign <n>    n signatures of 130-byte messages with one key (ed25519-dalek)
//!   rsa2048 <n> [rustcrypto]  n RSA-2048 key generations (aws-lc-rs, or RustCrypto `rsa`)
use aws_lc_rs::aead::{Aad, LessSafeKey, Nonce, UnboundKey, CHACHA20_POLY1305};
use aws_lc_rs::kem::{DecapsulationKey, ML_KEM_768};
use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};

fn fnv(mut h: u64, b: &[u8]) -> u64 {
    for &x in b {
        h = (h ^ x as u64).wrapping_mul(0x100000001b3);
    }
    h
}

fn counter_bytes(n: usize, i: usize, tag: usize) -> Vec<u8> {
    (0..n).map(|j| ((i * 31 + j * 7 + tag * 101) & 255) as u8).collect()
}

fn mlkem(n: usize) -> String {
    let mut ok = 0;
    for _ in 0..n {
        let dk = DecapsulationKey::generate(&ML_KEM_768).expect("keygen");
        let ek = dk.encapsulation_key().expect("ek");
        let (ct, ss) = ek.encapsulate().expect("encaps");
        let ss2 = dk.decapsulate(ct.as_ref().into()).expect("decaps");
        if ss.as_ref() == ss2.as_ref() {
            ok += 1;
        }
    }
    format!("mlkem768 n={n} ok={ok}")
}

fn chacha(mib: usize) -> String {
    let key = LessSafeKey::new(UnboundKey::new(&CHACHA20_POLY1305, &[0u8; 32]).expect("key"));
    let n = 16384;
    let mut buf: Vec<u8> = (0..n).map(|i| (i * 13) as u8).collect();
    let mut aad = [0u8; 13];
    let records = mib * 64;
    let mut h: u64 = 0xcbf29ce484222325;
    for r in 0..records {
        let mut nonce = [0u8; 12];
        nonce[4..].copy_from_slice(&(r as u64).to_le_bytes());
        aad[0] = (r & 255) as u8;
        let tag = key
            .seal_in_place_separate_tag(Nonce::assume_unique_for_key(nonce), Aad::from(aad), &mut buf)
            .expect("seal");
        h = fnv(h, tag.as_ref());
        buf.extend_from_slice(tag.as_ref());
        let pt_len = key
            .open_in_place(Nonce::assume_unique_for_key(nonce), Aad::from(aad), &mut buf)
            .expect("open")
            .len();
        buf.truncate(pt_len);
    }
    format!("chacha records={records} hash={h:x}")
}

fn ed_setup() -> (Vec<[u8; 32]>, Vec<Vec<u8>>, Vec<[u8; 64]>) {
    let (mut pks, mut msgs, mut sigs) = (Vec::new(), Vec::new(), Vec::new());
    for k in 0..10 {
        let seed: [u8; 32] = counter_bytes(32, k, 4).try_into().unwrap();
        let sk = SigningKey::from_bytes(&seed);
        for m in 0..10 {
            let msg = counter_bytes(120, k * 10 + m, 5);
            pks.push(sk.verifying_key().to_bytes());
            sigs.push(sk.sign(&msg).to_bytes());
            msgs.push(msg);
        }
    }
    (pks, msgs, sigs)
}

fn ed_verify(n: usize, prepared: bool) -> String {
    let (pks, msgs, sigs) = ed_setup();
    let vks: Vec<VerifyingKey> = pks.iter().map(|p| VerifyingKey::from_bytes(p).unwrap()).collect();
    let (mut ok, mut h) = (0, 0xcbf29ce484222325u64);
    for i in 0..n {
        let j = i % 100;
        let sig = Signature::from_bytes(&sigs[j]);
        let good = if prepared {
            vks[j].verify_strict(&msgs[j], &sig).is_ok()
        } else {
            match VerifyingKey::from_bytes(&pks[j]) {
                Ok(vk) => vk.verify_strict(&msgs[j], &sig).is_ok(),
                Err(_) => false,
            }
        };
        if good {
            ok += 1;
        }
        if j == 0 {
            h = fnv(h, &sigs[j]);
        }
    }
    format!("ed25519-verify n={n} ok={ok} hash={h:x}")
}

fn ed_sign(n: usize) -> String {
    let seed: [u8; 32] = counter_bytes(32, 0, 6).try_into().unwrap();
    let sk = SigningKey::from_bytes(&seed);
    let mut msg = counter_bytes(130, 0, 7);
    let mut h: u64 = 0xcbf29ce484222325;
    for i in 0..n {
        msg[0] = (i & 255) as u8;
        msg[1] = ((i >> 8) & 255) as u8;
        h = fnv(h, &sk.sign(&msg).to_bytes());
    }
    format!("ed25519-sign n={n} hash={h:x}")
}

fn rsa_gen(n: usize, rustcrypto: bool) -> String {
    let mut ok = 0;
    for _ in 0..n {
        if rustcrypto {
            use rsa::traits::PublicKeyParts;
            let k = rsa::RsaPrivateKey::new(&mut rand::thread_rng(), 2048).expect("rsa");
            if k.n().bits() == 2048 && k.e() == &rsa::BigUint::from(65537u32) {
                ok += 1;
            }
        } else {
            use aws_lc_rs::signature::KeyPair;
            let k = aws_lc_rs::rsa::KeyPair::generate(aws_lc_rs::rsa::KeySize::Rsa2048).expect("rsa");
            if k.public_key().as_ref().len() > 256 {
                ok += 1;
            }
        }
    }
    format!("rsa2048 n={n} ok={ok}")
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let n: usize = args.get(2).and_then(|s| s.parse().ok()).unwrap_or(0);
    let out = match args.get(1).map(String::as_str) {
        Some("mlkem768") => mlkem(n),
        Some("chacha") => chacha(n),
        Some("ed25519-verify") => ed_verify(n, false),
        Some("ed25519-vk") => ed_verify(n, true),
        Some("ed25519-sign") => ed_sign(n),
        Some("rsa2048") => rsa_gen(n, args.get(3).map(String::as_str) == Some("rustcrypto")),
        _ => {
            eprintln!("usage: crypto-accel-v015-bench-rust <workload> <n>");
            std::process::exit(2);
        }
    };
    println!("{out}");
}
