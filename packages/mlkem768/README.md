# mlkem768

Pure Pion [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) ML-KEM-768 and the `X25519MLKEM768` hybrid key agreement from [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024) (formerly draft-ietf-tls-ecdhe-mlkem; TLS 1.3 `NamedGroup` `0x11EC`). No `World`, no C, Wasm32 compatible. The shared [mlkem_core](../mlkem_core) uses `sha3` for hashing. The hybrid API uses `crypto` for X25519.

| Parameter | Value |
| --- | --- |
| `k`, `η1`, `η2`, `du`, `dv` | 3, 2, 2, 10, 4 |
| Encapsulation key | 1184 bytes |
| Decapsulation key | 2400 bytes |
| Ciphertext | 1088 bytes |
| Shared secret | 32 bytes |

```pion
import "mlkem768"

// Randomness comes from the caller's RNG: 64 bytes d || z, 32 bytes m.
let kp = mlkem768::keygen(seed64)?                      // or keygen_internal(d, z)
let enc = mlkem768::encapsulate(kp.encapsulation_key, m32)?
let k = mlkem768::decapsulate(kp.decapsulation_key, enc.ciphertext)?
```

The API follows the final FIPS 203 text, not the Kyber round-3 drafts: `K-PKE.KeyGen` hashes `d || k`, the decapsulation key is `dk_pke || ek || H(ek) || z`, `(K, r) = G(m || H(ek))`, and a ciphertext that does not re-encrypt identically yields the implicit-rejection key `J(z || c)`. `encapsulate` applies the §7.2 input check (length and modulus check, also available as `check_encapsulation_key` / `check_ek_modulus`); `decapsulate` applies the §7.3 check (lengths and the `H(ek)` hash check, `check_decapsulation_key`). Decapsulation always performs the full re-encryption, compares the ciphertexts without early exit and picks the key with an arithmetic mask.

`X25519MLKEM768` puts the ML-KEM component first on the wire: the client share is `ek || x25519_public` (1216 bytes), the server share is `ciphertext || x25519_public` (1120 bytes) and the shared secret is `mlkem_ss || x25519_ss` (64 bytes). `x25519_mlkem768_client_keygen`, `x25519_mlkem768_server_encapsulate` and `x25519_mlkem768_client_decapsulate` are Sans-IO: they take caller randomness and byte strings and return byte strings. The server refuses unreduced keys and all-zero X25519 results.

The public `#verify` arithmetic functions delegate to `mlkem_core` and remain available to `pionc extract-lean`: Barrett and Montgomery reduction, field add / sub / mul, the 128-point NTT and its inverse, NTT-domain base multiplication, `Compress_d` / `Decompress_d` (division by `q` replaced by an exact multiply-and-shift), `ByteEncode_d` / `ByteDecode_d` / `ByteEncode_12`, the encapsulation-key modulus check, centered binomial sampling, rejection sampling and the constant-time compare / select helpers.

Tests:

- NIST ACVP FIPS 203 ML-KEM-768 vectors: all 25 `keyGen` cases, 10 `encapsulation` cases, all 10 `decapsulation` cases (valid and modified ciphertexts) and all 10 encapsulation-key and 10 decapsulation-key check cases;
- single-bit ciphertext flips across both ciphertext parts return the deterministic rejection key `J(z || c')`, never an error;
- wrong lengths for every input, coefficients `3329` / `4095` in the first and last position of `ek` rejected and `3328` accepted, tampered `ek` / `H(ek)` inside `dk` rejected;
- reductions against `%`, compression against the FIPS 203 rounding definition, NTT round trip and NTT products against schoolbook multiplication in `Z_q[X] / (X^256 + 1)`;
- hybrid round trip, wire layout of both shares and the secret, short shares, small-order X25519 shares and unreduced keys.
