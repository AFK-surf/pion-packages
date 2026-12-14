//! Same workloads as `../stream_bench` (byte-identical stdout).
//!   sha <chunk>  256 MiB: a 1 MiB buffer hashed 256 times in `chunk`-byte pieces
//!   sign         20,000 signatures of 130-byte messages with one key
use ed25519_dalek::{Signer, SigningKey};
use sha2::{Digest, Sha256};

fn buffer() -> Vec<u8> {
    (0..1_048_576usize).map(|i| ((i * 131 + (i >> 9)) & 255) as u8).collect()
}

fn hex(d: &[u8]) -> String {
    d.iter().map(|b| format!("{b:02x}")).collect()
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let buf = buffer();
    match args.get(1).map(String::as_str) {
        Some("sha") => {
            let chunk: usize = args[2].parse().expect("chunk");
            let mut h = Sha256::new();
            for _ in 0..256 {
                for piece in buf.chunks(chunk) {
                    h.update(piece);
                }
            }
            println!("{}", hex(&h.finalize()));
        }
        Some("sign") => {
            let seed: [u8; 32] = Sha256::digest(b"crypto_accel bench seed").into();
            let key = SigningKey::from_bytes(&seed);
            let mut out = Sha256::new();
            for i in 0..20_000usize {
                let off = (i * 61) % 1000;
                out.update(key.sign(&buf[off..off + 130]).to_bytes());
            }
            println!("{}", hex(&out.finalize()));
        }
        _ => std::process::exit(2),
    }
}
