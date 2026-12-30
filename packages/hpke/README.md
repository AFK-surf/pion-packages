# `hpke` — Hybrid Public Key Encryption (RFC 9180)

Pure Pion Base mode of [RFC 9180](https://www.rfc-editor.org/rfc/rfc9180) for native and Wasm32. It has no `World` dependency and draws no randomness: the caller passes the ephemeral private key. X25519, HKDF-SHA256 and the AEADs come from the in-repo `crypto` package.

| Role | Algorithms |
| --- | --- |
| KEM | `DHKEM(X25519, HKDF-SHA256)` (`0x0020`), `MLKEM768-X25519` / X-Wing (`0x647a`) |
| KDF | `HKDF-SHA256` (`0x0001`) |
| AEAD | `AES-128-GCM` (`0x0001`), `AES-256-GCM` (`0x0002`), `ChaCha20Poly1305` (`0x0003`) |

`Suite::new` rejects every other combination. PSK and Auth modes, other KEMs and the export-only AEAD are not implemented.

## Use

```pion
import "hpke"

let suite = hpke::Suite::new(hpke::kem_x25519_hkdf_sha256, hpke::kdf_hkdf_sha256, hpke::aead_aes_128_gcm)?

// Sender. `ephemeral` is 32 fresh random bytes. Never reuse it.
let (enc, tx) = hpke::setup_sender(suite, recipient_public_key, info, ephemeral)?
let first = tx.seal(aad, message)?

// Recipient
let rx = hpke::setup_recipient(suite, enc, recipient_private_key, info)?
let message = rx.open(aad, first)?
```

For X-Wing (`kem_mlkem768_x25519` / `0x647a`, `draft-connolly-cfrg-xwing-kem-11` and `draft-ietf-hpke-pq-05`), use `xwing_public_key(seed)` (32-byte seed → 1216-byte public key) and `xwing_check_public_key(pk)` (length and FIPS 203 §7.2 modulus check). `setup_sender` takes 64 fresh random bytes (first 32 for ML-KEM-768, last 32 for X25519) and produces a 1120-byte `enc`; `setup_recipient` takes the 32-byte X-Wing seed. Inside X-Wing, X25519 uses `crypto::x25519_raw` per the draft (all-zero shared secrets are not errors).

A context numbers its messages. Seal and open them in the same order. `export(context, len)` derives up to 8,160 bytes of further secret from either side.

## Behavior

- **Sequence numbers** are 64 bits wide. The context refuses the last one with `MessageLimitReached` before it encrypts anything, and stays refused. RFC 9180 allows up to `2^96 - 1`.
- **Failed opens** return `OpenFailed`, leave the sequence number unchanged and release no plaintext.
- **Small-order public keys** (an all-zero Diffie-Hellman result) are `InvalidPublicKey`.
- **Secrets**: the Diffie-Hellman result, the extracted keys and every assembled HKDF input are overwritten once they have been used. `wipe()` erases the AEAD key, base nonce and exporter secret and disables the context. The caller erases the private keys it passed in.

## Verification

- `pionc test --only-pkg --json packages/hpke` checks the official test vectors for the three suites: derived keys, shared secret, key schedule, 257 consecutive ciphertexts and the exported values. RFC 9180 Appendix A prints the AES-128-GCM and ChaCha20Poly1305 suites. The AES-256-GCM suite with X25519 comes from the `test-vectors.json` file that the appendix names as its source.
- `proofs/HpkeProofs` proves on the extracted code that every message advances the sequence number by one and the last one is refused, that two sequence numbers never give the same nonce, and that the labeled HKDF inputs are the exact concatenation of their parts.
- `sh packages/hpke/bench/run_bench.sh` compares with Go's `crypto/hpke`. See [BENCHMARKS.md](../../BENCHMARKS.md#hpke-v010).
