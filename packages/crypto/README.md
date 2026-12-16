# `crypto`

Zero-dependency, pure-Pion cryptographic primitives package (`World`-free, portable across Native and WebAssembly `wasm32`):

- **Hash functions (FIPS 180-4)**: `Sha1`, `Sha224`, `Sha256`, `Sha384`, `Sha512` (streaming `new`, `update`, `update_slice`, `finalize`, `finalize_hex`, `reset`, `wipe`, and `clone` on `Sha256` / `Sha384` / `Sha512` + one-shot `sha1`, `sha224`, `sha256`, `sha384`, `sha512`, `*_hex`). SHA-224 (v0.6.2) reuses the SHA-256 compression function with the FIPS 180-4 §5.3.2 initial value and returns the leftmost 28 bytes; it is tested with the FIPS 180-4 / RFC 3874 vectors.
- **Message Authentication Codes (RFC 2104 / RFC 4231)**: `HmacSha256`, `HmacSha384`, `HmacSha512` (streaming with precomputed inner/outer pad states, `wipe`, `is_wiped`, `try_reset` / `try_update` / `try_update_slice` / `try_finalize` / `try_finalize_hex` returning `Err(InvalidKey)` after `wipe` while non-`try` methods abort on use after `wipe` + one-shot `hmac_sha256`, `hmac_sha384`, `hmac_sha512`, `*_hex`).
- **Key Derivation (RFC 5869)**: `hkdf_sha256_extract`, `hkdf_sha256_expand`, `hkdf_sha256`, `hkdf_sha512_extract`, `hkdf_sha512_expand`, `hkdf_sha512`.
- **Password-Based Key Derivation (RFC 8018 & RFC 7914)**: `pbkdf2_hmac_sha256`, `pbkdf2_hmac_sha512`, `scrypt`, `scrypt_with_max_mem`.
- **PBKDF2-HMAC-SHA1 (RFC 8018, RFC 6070), for compatibility only**: `pbkdf2_hmac_sha1` reads keys other software derived with it; use `pbkdf2_hmac_sha256` for anything new.
- **Authenticated Encryption (RFC 8439 & NIST SP 800-38D)**: `chacha20_xor`, `poly1305_mac`, `chacha20_poly1305_seal`, `chacha20_poly1305_open`, `aes128_gcm_seal`, `aes128_gcm_open`, `aes256_gcm_seal`, `aes256_gcm_open`.
- **AES-128 and AES-256 block primitives (FIPS 197, v0.6.3 / v0.6.7)**: `aes128_encrypt_block` / `aes128_decrypt_block` accept exactly 16-byte keys and `aes256_encrypt_block` / `aes256_decrypt_block` (v0.6.7) exactly 32-byte keys, each on one 16-byte block. Both share the constant-time bitsliced AES core and have no mode of operation or authentication.
- **Constant-Time Equality & Hex Codec**: `constant_time_eq(a, b)`, `ct_eq_slices(a, a_off, b, b_off, n)`, `bytes_to_hex(data)`, `hex_to_bytes(hex)`.
- **Strict RFC 8032 Ed25519**: `Ed25519KeyPair` (`from_seed`, `public_key`, `sign`, `try_sign`, `wipe`, `is_wiped`), `ed25519_public_key`, `ed25519_sign`, `ed25519_verify`, `ed25519_verify_strict`. Calling `wipe` zeroes the private scalar and nonce prefix, invalidates all aliases (`try_sign` returns `Err(InvalidKey)` and `sign` aborts).
- **RFC 7748 X25519**: `x25519_public_key`, `x25519`, `x25519_raw`.
- **NIST P-256 (secp256r1 / ES256 / ECDH / WebCrypto / WebAuthn)**: `p256_public_key`, `p256_validate_pubkey`, `p256_validate_pubkey_strict`, `p256_decompress_pubkey`, `p256_ecdh`, `p256_sign_es256` (RFC 6979 deterministic), `p256_verify_es256`, `p256_verify_der`, prehashed `p256_ecdsa_verify_digest` / `p256_verify_der_digest` (v0.6.4, leftmost 256 bits of the digest), `p256_secret_from_pkcs8_der`, `p256_secret_from_pkcs8_pem`.
- **NIST P-384 (FIPS 186-5 secp384r1 / ES384 / ECDH, v0.6.4+)**: `p384_ecdsa_verify_digest` (prehashed, leftmost 384 bits), `p384_ecdsa_verify_sha384`, fixed 96-byte `r || s` and strict DER `p384_verify_der` / `p384_verify_der_digest` / `p384_der_signature_to_rs`, `p384_validate_pubkey` / `p384_validate_pubkey_strict` / `p384_decompress_pubkey` (SEC1 97-byte uncompressed and 49-byte compressed), `p384_public_key`, `p384_ecdh` (constant-time SP 800-56A ECDH) and RFC 6979 deterministic `p384_sign_es384`.
- **BLAKE2b (RFC 7693, v0.6.4)**: streaming `Blake2b` (`new`, `new_keyed`, `update`, `update_slice`, `finalize`, `reset`, `wipe`), one-shot `blake2b` (1..64-byte digest), `blake2b_256`, `blake2b_512` and keyed `blake2b_mac` (0..64-byte key).
- **RFC 8017 RSA-2048+ (RS256 / RS384 / RS512)**: `RsaPrivateKey` (`from_pkcs8_der`, `from_pkcs8_pem`, `public_key`, `wipe`), `RsaPublicKey` (`from_components`, `from_spki_der`), `rsa_sign_rs256`, `rsa_sign_rs384` (v0.6.5), `rsa_sign_rs512` (v0.6.5) (constant-time CRT + Bellcore fault check), `rsa_verify_rs256`, `rsa_verify_rs384`, `rsa_verify_rs512`, and RSASSA-PSS verification `rsa_verify_pss_sha256` / `rsa_verify_pss_sha384` / `rsa_verify_pss_sha512` (v0.5.0).
- **BLAKE3 (v0.6.6)**: one-shot `blake3` (32-byte), `blake3_xof(data, out_len)`, `blake3_keyed(key, data)` (exactly 32-byte key, `InvalidKeyLength` otherwise), `blake3_derive_key(context, key_material)` and `blake3_derive_key_xof(context, key_material, out_len)`; streaming `Blake3Hasher` (`new`, `new_keyed`, `new_derive_key`, `update`, `update_slice`, `finalize`, `finalize_xof`, `reset`, `wipe`). Any split of `update` calls gives the same output as one call; `finalize*` leaves the state unchanged and `out_len <= 0` returns an empty output. The tree hashing keeps a fixed 54-entry chaining-value stack and allocates nothing per block. `wipe` zeroes the key words, chaining values, block buffer and stack. Tested with the complete official `BLAKE3-team/BLAKE3` `test_vectors.json` (35 lengths up to 102,400 bytes, all three modes, 131-byte extended outputs). The `#verify` helpers `blake3_g`, `blake3_block_flags`, `blake3_merge_count`, `blake3_counter_inc` and `blake3_valid_key_len` extract to Lean 4 with no `external` items.
- **BLAKE2s (RFC 7693, v0.5.0)**: streaming `Blake2s` (`new`, `new_keyed`, `update`, `update_slice`, `finalize`, `reset`, `wipe`), one-shot `blake2s` (1..32-byte digest), `blake2s_256`, keyed `blake2s_mac`, `hmac_blake2s`, `hkdf_blake2s_extract` / `hkdf_blake2s_expand`, and the WireGuard / Noise KDFs `hkdf_blake2s_2` / `hkdf_blake2s_3`.
- **Salsa20 family & NaCl box (v0.5.0)**: `salsa20_xor`, `hsalsa20`, `xsalsa20_xor`, `xsalsa20_xor_ic`, `xsalsa20_poly1305_seal` / `xsalsa20_poly1305_open` (NaCl `secretbox`), `nacl_box_seal` / `nacl_box_open` (X25519 + HSalsa20 + XSalsa20-Poly1305) and the precomputed `NaclBoxKey` (`new`, `seal`, `open`, `shared_key`, and `wipe` (v0.6.2), which zeroes the 32-byte HSalsa20 key in place for every alias; later `seal` / `open` fail with `InvalidKey`). Boxes use the libsodium `*_easy` / Go `x/crypto/nacl` layout `tag(16) || ciphertext`.
- **XChaCha20 (draft-irtf-cfrg-xchacha-03, v0.5.0)**: `hchacha20`, `xchacha20_xor`, `xchacha20_poly1305_seal` / `xchacha20_poly1305_open`.
- **Cached-key in-place AEAD (v0.5.0, `wipe` v0.6.1 / v0.6.8)**: `ChaCha20Poly1305Key`, `XChaCha20Poly1305Key`, `Aes128GcmKey`, `Aes256GcmKey` with `seal_in_place(mut buf, off, pt_len, nonce, aad)`, `open_in_place(mut buf, off, ct_and_tag_len, nonce, aad)`, allocating `seal` / `open`, and `wipe` (erases held keys, round keys, Poly1305 state and XChaCha subkey/nonce scratch, and invalidates the key and all aliases).
- **Deterministic DRBG (v0.5.0, `wipe` v0.6.8)**: `ChaCha20Drbg` (`from_seed`, `reseed`, `fill_bytes`, `next_u32`, `next_u64`, `try_next_u32`, `try_next_u64`, `wipe`), `World`-free fast-key-erasure ChaCha20 generator. After `wipe`, `fill_bytes`, `reseed`, `try_next_u32`, and `try_next_u64` return `Err(InvalidKey)`, and `next_u32` / `next_u64` abort.
- **ristretto255 (RFC 9496) and hash to the group (RFC 9380), v0.8.0**: `Ristretto255Point` (`identity`, `basepoint`, `decode`, `encode`, `equals`, `is_identity`, `add`, `sub`, `negate`, `scalar_mul`, `scalar_mul_base`, `from_uniform_bytes`), `ristretto255_hash_to_group(msg, dst)` (suite `ristretto255_XMD:SHA-512_R255MAP_RO_`), `expand_message_xmd_sha512(msg, dst, len)`, scalars mod ℓ `ristretto255_scalar_reduce_64`, `ristretto255_scalar_mod_l`, `ristretto255_scalar_add`, `ristretto255_scalar_sub`, `ristretto255_scalar_mul`, `ristretto255_scalar_negate`, `ristretto255_scalar_is_canonical` and `ristretto255_group_order`. The building blocks of CPace, OPRF (RFC 9497) and FROST over ristretto255; no protocol layer is included.

## Security Semantics

### Ed25519 (RFC 8032)

`ed25519_verify` and `ed25519_verify_strict` enforce **strict single-signature non-malleability** (equivalent to `ed25519-dalek::VerifyingKey::verify_strict`):

1. **Exact lengths**: seed = 32 bytes, public key = 32 bytes, signature = 64 bytes (`InvalidSeedLength`, `InvalidPublicKeyLength`, `InvalidSignatureLength`).
2. **Canonical scalar `S`**: rejects any signature with `S >= L`, preventing `S + kL` signature malleability (`NonCanonicalScalar`).
3. **Canonical point encoding (`A` and `R`)**: rejects `y >= p` (`p = 2^255 - 19`), off-curve points (`InvalidPoint`), and non-canonical negative zero (`x == 0` with sign bit `1`, `NonCanonicalPoint`).
4. **Small-order torsion rejection (`A` and `R`)**: checks `[8]P != O` for both public key `A` and signature point `R`, rejecting all 8 small-order torsion points (`SmallOrderPoint`).
5. **Strict un-cofactored equation**: verifies `[S]B == R + [k]A` directly in projective coordinates.
6. **Side channels**. Key generation and signing recode a scalar below 2²⁵⁵ into 64 signed radix-16 digits. Each lookup scans all eight affine Niels entries in a public row and selects with masks. The odd and even passes use 64 mixed additions and four doublings. Verification alone uses variable-time signed windows on public inputs, with width 8 for 64 odd multiples of B and width 5 for eight cached public-key multiples.

In 0.8.6 the Ed25519 path uses five unsigned radix-2⁵¹ limbs. The two new read-only tables occupy 30,720 bytes for signing and 7,680 bytes for verification. The generator and the signed-limb reference tests independently check the tables. The existing Lean extraction still covers the original signed field kernels. The new private Fe51 implementation is checked by differential tests and the Native/Wasm32 SSA audit. Neither check proves constant time at the machine-code level.

See the [paired measurements](../email/BENCHMARKS.md) for isolated signing and verification and the end-to-end DKIM result.

### X25519 (RFC 7748)

- Reuses the constant-time Ref10 `Fe` arithmetic (`val struct Fe`) and branch-free conditional swaps in the Montgomery ladder.
- `x25519` applies RFC 7748 scalar clamping, masks bit 255 of `peer_public`, and rejects all-zero shared secrets (covering all 8 small-order points) with `CryptoError::SmallOrderPoint`.
- `x25519_raw` omits the all-zero rejection for raw RFC 7748 ladder test vectors.

### HKDF (RFC 5869), ChaCha20-Poly1305 (RFC 8439), & AES-128/256-GCM (NIST SP 800-38D)

- `hkdf_sha256_expand` / `hkdf_sha512_expand` enforce `prk.length() >= HashLen` and `0 <= len <= 255 * HashLen`.
- `chacha20_xor` enforces 32-byte key, 12-byte nonce, and rejects 32-bit block counter wrap-around (`CounterOverflow`).
- `chacha20_poly1305_open` verifies the 16-byte Poly1305 tag in constant time (`constant_time_eq`) before decrypting; authentication failure returns `CryptoError::AuthenticationFailed` and never leaks plaintext.
- `aes128_gcm_seal` / `aes128_gcm_open` (16-byte key) and `aes256_gcm_seal` / `aes256_gcm_open` (32-byte key) use constant-time 64-bit 4-block parallel bitsliced AES (Boyar-Peralta S-box circuit, zero lookup tables) and carry-less GF(2^128) GHASH (4-way masked 32×32 Karatsuba multiplication, zero tables/branches). Both standard 12-byte (96-bit) and arbitrary non-empty nonces (GHASH-derived `J_0` per SP 800-38D §7.1) are supported; empty nonces (`0` bytes) and wrong key lengths are rejected, and decryption verifies the 16-byte tag in constant time before returning plaintext.

### NIST P-256 (ES256 / ECDH / SEC1 / DER / PKCS#8)

- Public key validation & decompression (`p256_validate_pubkey`, `p256_validate_pubkey_strict`, `p256_decompress_pubkey`) match WebCrypto `SubtleCrypto.importKey("raw", ...)` / OpenSSL / Go `crypto/ecdh`: they accept SEC1 uncompressed (`65B`, `0x04 || X || Y`) and compressed (`33B`, `0x02/0x03 || X`) encodings (Go `crypto/ecdh.NewPublicKey` accepts only the 65-byte form; protocols that require strictly uncompressed keys must additionally check `length == 65` before calling these functions or `p256_ecdh`), reject infinity (`0x00`), wrong prefixes/lengths, non-canonical coordinates (`X >= p` or `Y >= p`), off-curve points, and twist points (compressed `Y` recovered via `rhs^((p+1)/4) mod p` with square-root and parity verification).
- Key agreement (`p256_ecdh`) validates `1 <= d < n` with a constant-time fixed 8-limb borrow/OR-mask check (no secret-dependent branch or early exit) and validates/decompresses `peer_public` via `p256_decompress_pubkey` (preventing Invalid Curve Attacks), then computes `[d]Q` using a constant-time 4-bit windowed projective scalar multiplication and returns the 32-byte big-endian shared X coordinate (byte-identical to NIST SP 800-56A / Go `crypto/ecdh.P256()` / WebCrypto `deriveBits`).
- Signing (`p256_sign_es256`) uses RFC 6979 deterministic nonces with branch-free Montgomery field arithmetic, complete projective addition/doubling (Renes-Costello-Batina 2015, `a = -3`), and a branch-free 4-bit windowed base-point scalar multiplication. The nonce inverse, `Z^-1` and `s = k^-1 (z + r·d) mod n` use the fixed-window ladder and branch-free modular helpers of `bigint.pion` over fixed 8-limb operands.
- Signatures are byte-identical to Go's RFC 6979 `crypto/ecdsa` output. Like Go, OpenSSL and WebCrypto, verification accepts both `s` and `n - s` (ECDSA is malleable; normalise to low-`s` at the protocol layer if needed).
- Verification (`p256_verify_es256`) validates `x < p`, `y < p`, curve membership `y^2 ≡ x^3 - 3x + b (mod p)`, non-infinity, and `1 <= r < n && 1 <= s < n`.
- `p256_verify_der` enforces strict ASN.1 DER (`SEQUENCE { INTEGER r, INTEGER s }`), rejecting trailing bytes, non-minimal lengths, negative integers, and redundant leading zero padding (WebAuthn/Passkey compliant).

### RSA-2048+ (RS256 / RS384 / RS512)

- Enforces modulus size `2048 <= bits(n) <= 8192`, odd `n`, odd `3 <= e < 2^33` (the BoringSSL bound, which caps verification cost), and full CRT parameter consistency (`p * q == n`, `dp == d mod (p-1)`, `dq == d mod (q-1)`, `e * dp ≡ 1 (mod p-1)`, `e * dq ≡ 1 (mod q-1)`, `q * qinv ≡ 1 (mod p)`).
- `rsa_sign_rs256`, `rsa_sign_rs384`, and `rsa_sign_rs512` perform constant-time CRT exponentiation (fixed 4-bit window with branch-free table scan over every limb of `dp`/`dq`, branch-free reductions modulo the secret primes) followed by a **Bellcore fault self-check** (`s^e mod n == em`) before returning the signature. `audit/ct_ssa_check.py` checks the release SSA for data-dependent branches on these paths.
- `rsa_verify_rs256`, `rsa_verify_rs384`, and `rsa_verify_rs512` reject wrong lengths and `sig >= n`, and perform a full-length `constant_time_eq` comparison of `s^e mod n` against the single canonical RFC 8017 PKCS#1 v1.5 `DigestInfo` block (with explicit ASN.1 `NULL`), preventing Bleichenbacher's forgery attacks.

### v0.8.4: one-shot BLAKE3 without a streaming hasher

`blake3`, `blake3_xof`, `blake3_keyed`, `blake3_derive_key` and `blake3_derive_key_xof` hash inputs of at most 1,024 bytes (one chunk, which needs no chaining-value stack) in two scratch arrays instead of a full `Blake3Hasher`; `derive_key` with a context of at most 1,024 bytes also reads the context in place (as does `Blake3Hasher::new_derive_key`). The keyed and derive-key paths zero their scratch words before returning. `Blake3Hasher` tracks the deepest stack it has used: `wipe` and `reset` clear only those words (the rest were never written) and leave no chaining value behind after merges. Output is unchanged: the official vectors, plus byte-by-byte streaming comparisons at 0, 1, 63, 64, 65, 128, 1,023, 1,024, 1,025, 2,048 and 4,097 bytes in all three modes, long (> 1,024-byte) contexts, and checks that `reset` / `wipe` leave every stack word zero after multi-level merges. A short `blake3_derive_key` takes 3 allocations instead of 24 and is 3.63x faster ([BENCHMARKS.md](../../BENCHMARKS.md#crypto-v084)).

### v0.8.3: independent copies of a running hash

`Sha256::clone`, `Sha384::clone` and `Sha512::clone` return a hasher with its own copy of the chaining value, the buffered partial block and the message length; no array is shared, so updating, finalizing or wiping one never changes the other. `finalize` already leaves a hasher as it was; `clone` is for continuing two ways from one prefix (e.g. a TLS transcript and a tentative message after it) without hashing the prefix twice. Tested across the 64- and 128-byte block boundaries against one-shot digests, including clones of clones and wiping either side.

### v0.8.0: ristretto255 (RFC 9496) and expand_message_xmd SHA-512 (RFC 9380)

- **Signed-limb arithmetic**. `src/ristretto255.pion` retains the original Edwards arithmetic (Ref10 `Fe` arithmetic, `fe_pow22523`, the extended-coordinate `ge_add` / `ge_dbl` / `ge_neg`, the read-only comb tables behind `ge_scalarmult_base`, and `sc_mod_l`) and only adds what RFC 9496 defines on top: `SQRT_RATIO_M1`, `ENCODE`, `DECODE`, `EQUALS` and the Elligator `MAP`. The four §4.1 constants are literal Ref10 limbs, checked against their decimal values and `d` by the tests; there is no run-time initialisation and no module-level mutable state.
- **Errors, never panics**: wrong lengths (`decode` 32 bytes, `from_uniform_bytes` 64, scalars 32, `scalar_reduce_64` 64) are `Err(InvalidLength(n))`; `decode` returns `Err(NonCanonicalPoint)` for a field encoding `>= p`, with bit 255 set, or negative, and `Err(InvalidPoint)` when the bytes encode no point (all 29 RFC 9496 A.2 strings). `expand_message_xmd_sha512` returns `Err(InvalidLength(len))` unless `0 <= len <= 255 * 64` (`len == 0` gives empty output, as RFC 9380 §5.3.1 and `@noble/curves`) and `Err(InvalidLength(0))` for an empty DST (RFC 9380 §3.1); a DST longer than 255 bytes is first hashed as `SHA-512("H2C-OVERSIZE-DST-" || dst)` (§5.3.3).
- **Side channels**: everything that may be secret is branch-free. `encode`, `equals`, `from_uniform_bytes`, `hash_to_group` and `SQRT_RATIO_M1` compare and select field elements with masks (`fe_cmov`); `scalar_mul` is a fixed 256-step double-and-add-always ladder with a masked select (any 256-bit scalar, acting as `k mod ℓ`); `scalar_mul_base` uses the package's branch-free comb; the scalar helpers reduce through `sc_mod_l` and `scalar_is_canonical` uses a full-length borrow chain. Only input lengths and, in `decode`, the peer's public encoding are branched on. `audit/ct_ssa_check.py` checks the release QBE SSA of the new helpers (`r255_*`, `sc_mod_l`, `ge_scalarmult_base`) on Native and `wasm32`, and that `expand_message_xmd_sha512` (every `b_i`, the xor block and `b_0`), `ristretto255_hash_to_group` (its 64 uniform bytes) and the scalar reduction keep their zeroing calls: the hashed message may be a password, as in CPace. `sc_reduce_64` (Ed25519 signing nonces) now also zeroes its 64-limb scratch.
- **Tests**: every RFC 9496 Appendix A vector (16 multiples of the generator by addition, ladder and comb; 29 invalid encodings; 11 element derivations; 6 `SQRT_RATIO_M1` cases), the 10 RFC 9380 K.3 `expand_message_xmd` SHA-512 vectors, and 290 `@noble/curves` 2.4.0 parity rows generated by `audit/gen_ristretto255_vectors.mjs` (points, add / sub / negate, `[k]P` for 256-bit `k`, decode accept / refuse of 96 random and near-valid strings, element derivation, `expand_message_xmd` up to 255 blocks and DSTs of 1 / 255 / 256 / 300 bytes, `hash_to_ristretto255`, and scalar arithmetic including `0`, `ℓ - 1`, `ℓ`, `ℓ + 1`, `2ℓ` and `2^256 - 1`), torsion representatives, and the `Err` of every bad length. `thread_smoke` runs the main paths (`hash_to_group`, `expand_message_xmd_sha512`, `scalar_reduce_64`, `scalar_mul`, `scalar_mul_base`, `encode`, `decode`, `add`, `sub`, `scalar_mul` of scalars) on 8 native threads at once against single-threaded answers; any `Err` or mismatch fails it.

### v0.7.1: thread-safe base tables and hash state erasure

- **The original Edwards and P-256 comb tables** are read-only array literals (`src/ed25519_base_table.pion`, `src/p256_base_table.pion`, generated by `scripts/gen_base_tables.py`, 11,040 bytes in total), complete before any thread runs. Until v0.7.0 the first signature or public-key derivation filled them behind a plain flag, so two native threads signing for the first time at once could read half-built tables, return wrong results or crash. `base_table_test.pion` recomputes every entry with the package's own point arithmetic, and `audit/ct_ssa_check.py` covers the table scans.
- **SHA-1 / SHA-256 / SHA-384 / SHA-512** erase their working digest state and message schedule before a one-shot call or streaming `finalize` returns, and HMAC-BLAKE2s hashes long keys with a state it erases. Long HMAC and PBKDF2 keys (hashed first) and the Ed25519 seed and nonce hashes therefore leave no second copy of the digest in freed memory. The caller still owns the returned digest. One-shot `blake2s` / `blake2s_256` and `sha224` keep their previous behaviour.

### v0.6.4: NIST P-384 ECDSA and BLAKE2b

- **P-384** runs on 12 x 32-bit limbs through the shared branch-free Montgomery CIOS kernels (`bigint.pion`) with the complete projective addition formulas of Renes-Costello-Batina (2016, Algorithm 4, `a = -3`), so the identity and doubling need no special case. Public keys are SEC1 uncompressed (`0x04 || X || Y`, 97 bytes) or compressed (49 bytes); both reject the identity encoding, coordinates `>= p` and points off `y^2 = x^3 - 3x + b` (`InvalidPoint`). Verification rejects `r` or `s` outside `[1, n - 1]` (`InvalidScalar`), wrong `r || s` lengths (`InvalidSignatureLength`), DER with trailing bytes, non-minimal or negative INTEGERs (`InvalidDer`), and uses the leftmost 384 bits of longer digests (FIPS 186-5 §6.4.2). Signing (RFC 6979 with HMAC-SHA-384) loads the secret scalar and nonce with fixed-length 12-limb loops (no leading-zero trimming), uses a fixed 4-bit window with a masked table scan and a fixed-length Fermat inverse, and zeroes its seed, HMAC state, nonce and scalar buffers before returning; verification is a variable-time Shamir ladder on public inputs. Tested with the RFC 6979 A.2.6 vectors ("sample" / "test", public key), Go `crypto/ecdsa` signatures (SHA-384 and a truncated SHA-512 digest, `r` with and without the DER sign pad), `[n - 1]G = -G`, `(r, n - s)` malleability and Wycheproof-style rejections.
- **P-384 ECDH (`p384_ecdh`)** enforces strict 48-byte big-endian secret scalars (`1 <= d < n` via constant-time `p384_scalar_valid_ct`, zeroing `secret_limbs` on both valid and `InvalidScalar` paths) and validates SEC1 peer public keys (97-byte uncompressed or 49-byte compressed; protocol layers such as TLS 1.3 key shares requiring strictly uncompressed keys additionally check `length == 97`). Scalar multiplication uses the constant-time 4-bit fixed-window `p384_scalarmult_ct` with freshly owned intermediate `acc` and `sel` buffers zeroed in place (never aliasing `c.f.one_mont` or static generator tables). Before inverting `Z`, `p384_limbs_is_zero_ct(shared.z)` rejects the point at infinity in constant time (`InvalidPoint`); valid curve points `(0, +-sqrt(b))` with affine `x = 0` are accepted and yield 48 zero bytes per NIST SP 800-56A, RFC 8446, Wycheproof, OpenSSL, and Go `crypto/ecdh`, preserving leading `0x00` bytes. `p384_ecdh` zeroes `shared` (on both `InvalidPoint` and `Ok`) and its entry-point field/inverse locals (`z_plain`, `z_inv`, `x_plain`, `ax`); caller-owned `secret` and short-lived field temporaries inside `p384_add` / shared `bigint.pion` helpers (`mont_pow_ct` `table[1..15]`/`acc`/`sel` when inverting `shared.z`, `mont_mul_limbs`, `mod_add_ct`, `mod_sub_ct`) are not zeroed. Audited via `audit/ct_ssa_check.py` (release QBE SSA branch, forbidden-call, wipe zero-store, and retained wipe-call gate; constant-time memory indexing verified by source audit) and tested against Go `crypto/ecdh`, Node.js `crypto`, and all 790 vectors of Wycheproof `ecdh_secp384r1_ecpoint_test.json`.
- **BLAKE2b** follows RFC 7693 (digest 1..64 bytes, key 0..64 bytes, 128-bit byte counter via the `#verify` helper `blake2b_counter_add`, 12 rounds over 128-byte blocks). Tested against RFC 7693 Appendix A ("abc"), the Appendix E self-test grand hash, all 256 official `blake2b-kat.txt` keyed vectors and streaming splits across every 128-byte block edge.

### v0.5.0: BLAKE2s, NaCl box, XChaCha20, in-place AEAD, DRBG and RSA-PSS

- **BLAKE2s** follows RFC 7693 exactly (digest 1..32 bytes, key 0..32 bytes, 64-bit byte counter with carry via the `#verify` helper `blake2s_counter_add`); the final block is always compressed with the last-block flag, so a message that is an exact multiple of 64 bytes is never followed by an empty block. `hmac_blake2s` is RFC 2104 over BLAKE2s-256 with a 64-byte block (keys longer than 64 bytes are hashed first) and `hkdf_blake2s_*` is RFC 5869 over it; `hkdf_blake2s_2` / `hkdf_blake2s_3` are the WireGuard `KDF2` / `KDF3` (HKDF with empty info). Tested against RFC 7693 Appendix B and the Appendix E self-test grand hash, all 256 official `blake2s-kat.txt` keyed vectors (one-shot and streaming), CPython `hmac` + `hashlib`, and the WireGuard construction / identifier hashes.
- **XSalsa20-Poly1305 / NaCl box**: `hsalsa20` + Salsa20/20 with a 64-bit block counter (`xsalsa20_xor_ic` refuses to wrap it, `CounterOverflow`); the secretbox Poly1305 key is the first 32 keystream bytes of block 0 and the payload starts 32 bytes into that block, exactly as NaCl. Opening verifies the tag in constant time before decrypting. `NaclBoxKey::new` (`crypto_box_beforenm`) uses `x25519`, so small-order peer keys (all-zero shared secret) are rejected with `SmallOrderPoint` as libsodium does. Vectors: libsodium `core1`, `stream` (4 MiB SHA-256, `xor_ic` from counter 1 and `2^32 - 1`), `secretbox`, `box`, `box2`.
- **XChaCha20 / AEAD_XCHACHA20_POLY1305**: HChaCha20 over the first 16 nonce bytes, then RFC 8439 ChaCha20 / ChaCha20-Poly1305 with nonce `0^4 || nonce[16..24]`. Vectors: draft-03 §2.2.1, A.3.1, A.3.2.1 / A.3.2.2 and libsodium `xchacha20` / `aead_xchacha20poly1305`.
- **Cached-key in-place AEAD**: keys are validated and copied once; `Aes128GcmKey` / `Aes256GcmKey` precompute the bitsliced AES round keys and the GHASH key `H` at construction instead of per packet. `seal_in_place` writes ciphertext over `buf[off..off+pt_len]` and the 16-byte tag right after it; `open_in_place` authenticates first (constant time) and only then decrypts in place. **On authentication failure nothing is written: the buffer keeps its ciphertext**, so callers can retry with another key (trial decryption) and never see unauthenticated plaintext. All ranges are checked by the `#verify` predicates `aead_seal_range_ok` / `aead_open_range_ok` / `aead_in_place_range_ok` (negative offsets, lengths and `Int` overflow included). `ChaCha20Poly1305Key` / `XChaCha20Poly1305Key` own a reusable working area (one-time key block, keystream block, Poly1305 state, tag, XChaCha subkey), so `seal_in_place_fast` / `open_in_place_fast` (status codes: length, `-1` range / nonce error, `-2` authentication failure) make **zero heap allocations per packet** (`pionc run --release --profile=alloc`: 111 managed allocations in total for both 40 and 80,000 calls, all set-up), while `seal_in_place` / `open_in_place` wrap them and only allocate the `Result` they return and wipe every key-dependent scratch byte before returning; this makes them single-owner values (one per session / direction, not shared between threads). The AES-GCM keys stay immutable and allocate only O(1) fixed-size scratch per packet. Allocating `seal` entry points check `len + 16` against the `Int` range (`aead_alloc_len_ok`) before allocating.
- **`ChaCha20Drbg`** is a deterministic fast-key-erasure generator (see `src/drbg.pion`): each request is split into chunks of at most 4096 bytes (`drbg_chunk_len`), each chunk draws `ChaCha20(K, 0^12, counter 0..)`, replaces `K` with the first 32 keystream bytes and outputs the next bytes, so earlier outputs cannot be recomputed from a captured state. `reseed(e)` sets `K = BLAKE2s-256(key = K, e)` and returns `Result[Unit, CryptoError]`; the temporary old/new key copies and the BLAKE2s state are erased. `next_u32` / `next_u64` read fresh output bytes and erase them, so no previous output stays in the generator. It has no entropy source of its own: seed and reseed it from the host.
- **RSASSA-PSS verification** (`rsa_verify_pss_sha256`, `rsa_verify_pss_sha384`) implements RFC 8017 §8.1.2 / §9.1.2 EMSA-PSS-VERIFY with MGF1 over the message hash and `sLen = hLen` (TLS 1.3 `rsa_pss_rsae_*`), including the `modBits - 1 ≡ 0 (mod 8)` case where the encoded message is one byte shorter than the modulus and its leading byte must be zero. Key limits are those of `RsaPublicKey` (2048..8192 bits, `3 <= e < 2^33`); `RsaPublicKey::from_components_with_min_bits(n, e, min_bits)` lowers the floor to `min_bits >= 1024` for interoperability vectors such as the 1024-bit RFC 8448 certificate, while `from_components` keeps 2048. `rsa_verify_pss_sha512` (MGF1-SHA-512, 64-byte salt) and the strict PKCS#1 v1.5 `rsa_verify_rs384` / `rsa_verify_rs512` (single canonical DigestInfo with explicit NULL, full-block constant-time comparison, like `rsa_verify_rs256`) complete the TLS 1.3 signature schemes. Wycheproof: all 677 cases of `rsa_pss_{2048,3072}_sha256_mgf1_32`, `rsa_pss_{2048,4096}_sha384_mgf1_48` and `rsa_pss_4096_sha512_mgf1_64`, and all 517 cases of `rsa_signature_2048_{sha384,sha512}` (the `acceptable` missing-NULL encodings are rejected) agree.
- Formal proofs: the counters, range and length predicates above are `#verify` cores ready for `pionc extract-lean`; the ARX round functions use the built-in `rotate_left` / `rotate_right` for speed and are not yet `#verify` (Lean proofs follow in a separate change).

### PBKDF2 (RFC 8018) & scrypt (RFC 7914)

- `pbkdf2_hmac_sha256` and `pbkdf2_hmac_sha512` reject `iterations <= 0` (`CryptoError::InvalidParam`) and `dk_len <= 0` or `dk_len > 2^30` (1 GiB cap, `CryptoError::InvalidLength`, checked before allocating; the block count is computed as `(dk_len - 1) / hLen + 1` so it cannot wrap). Both precompute HMAC ipad/opad states once and run the inner iteration loop directly over fixed word arrays with zero per-iteration heap allocations.
- `scrypt` and `scrypt_with_max_mem` enforce RFC 7914 §6 parameter validity (`N > 1` and power of 2, RFC 7914 §2 `N < 2^(16 r)` — i.e. `r = 1` refuses `N >= 65536` as OpenSSL / Node.js do, `r > 0`, `p > 0`, `r * p < 2^30`, `0 < dk_len <= 2^30`, `max_mem_bytes > 0`) and guard against OOM via the standard `128 * r * (N + p + 2) <= max_mem_bytes` check (`CryptoError::MemoryLimitExceeded`). Regardless of `max_mem_bytes`, the ROMix `V` table is hard-capped below 1 GiB (`32 * r * N < 2^28` words, `MemoryLimitExceeded`), so Native and Wasm32 (debug and release) make identical accept/refuse decisions with zero traps (RT-crypto-v040 P1-1 / P2-1 / P2-2 / P2-3). `scrypt` defaults to a `256 MiB` ceiling (covering scrypt + AES-256-GCM envelope decrypt parameters up to `N = 131072, r = 8, p = 1`); callers with tighter budgets (e.g. `64 MiB` for `N = 32768, r = 8, p = 1`) use `scrypt_with_max_mem`.
- `ROMix` uses packed 2×32-bit `FixedArray[UInt64]` storage for `V` and `xy` (halving the `V` table footprint to exact `128 * r * N` bytes, e.g. `16.0 MiB` for `N=16384, r=8`), direct in-place Phase-1 `V[i] -> V[i+1]` mixing (zero `V <- xy` copies), and a fused Phase-2 `BlockMix(X ^ V[j])` 16-register Salsa20/8 kernel with zero inner-loop allocations.

### General Notes

- **Zero-length inputs**: empty messages (`Bytes::new(0)`), empty HMAC keys, empty HKDF salt/info, and empty AEAD plaintext/AAD are handled safely without panics.
- **Internal state is not encapsulated**: Pion does not yet enforce field privacy or immutability across packages; callers must use the public methods rather than reading or mutating struct fields directly.
- **Legacy notice**: `Sha1` is provided only for legacy protocol compatibility; use `Sha256` / `Sha512` for cryptographic security.

## Verification

```sh
sh scripts/verify.sh packages/crypto
sh packages/crypto/bench/run_bench.sh   # 4-mode wasm_smoke parity + head-to-head benchmarks
```

### 4-Mode Cross-Target Parity (`wasm_smoke`)

Native debug, Native release, Wasm32 debug, and Wasm32 release all produce byte-identical stdout (`7658 B`, `sha256:5ceb5568add18dc2d9368e2d3a53517d5d154b8481e954c6088fbb67e7833550`), covering SHA-1/2, HMAC-SHA2, Ed25519 (including red-team boundary and adversarial rejection vectors), X25519, HKDF-SHA256/512, ChaCha20-Poly1305 AEAD, AES-128/256-GCM (96-bit and non-96-bit nonces + tamper rejection), NIST P-256 ES256/DER/ECDH/pubkey validation & decompression (including RFC 6979 at `d = n - 1` against Go), RSA-2048 RS256, PBKDF2-HMAC-SHA256/512, scrypt (RFC 7914 + scrypt + AES-256-GCM envelope + `max_mem` / invalid parameter rejection), the Poly1305 accumulator landing exactly on `2^130 - 5`, the RSA public-exponent cap, BLAKE2b-512 / keyed BLAKE2b, and NIST P-384 (RFC 6979 A.2.6 key and signature, SHA-384 and Go `crypto/ecdsa` DER verification, off-curve rejection, and constant-time P-384 ECDH including `(0, +-sqrt(b))`), AES-CBC, and ristretto255 (RFC 9380 K.3 `expand_message_xmd`, `hash_to_ristretto255`, both scalar multiplications, round trip, element derivation, scalar arithmetic and `Err` on bad inputs).

### Red-team audit

See [`audit/REDTEAM_AUDIT.md`](audit/REDTEAM_AUDIT.md) and `redteam_test.pion`.

## Head-to-Head Benchmarks

Measured on `Darwin arm64` with `scripts/bench_compare.py --warmup 1 --rounds 5` (strictly interleaved, stdout SHA-256 verified byte-for-byte identical between Pion and Go on every benchmark):

| Workload | Pion Median (ms) | Go Median (ms) | Pion Throughput / Rate | Pion Peak RSS | Go Peak RSS | Speedup vs Go |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| SHA-256 (16 MiB streaming) | 94.222 | 17.716 | 178.06 MB/s | 1.84 MiB | 5.02 MiB | 0.19x |
| SHA-512 (16 MiB streaming) | 63.312 | 21.785 | 264.99 MB/s | 1.84 MiB | 5.05 MiB | 0.34x |
| HMAC-SHA256 (50,000 × 256 B) | 140.606 | 32.078 | 2,812.11 ns/op | 1.80 MiB | 11.41 MiB | 0.23x |
| Ed25519 (200 sign + 200 verify) | 60.823 | 24.094 | 152.06 µs/op | 1.89 MiB | 5.03 MiB | 0.40x |
| X25519 (200 key exchanges) | 30.242 | 28.051 | 151.21 µs/op | 1.83 MiB | 4.95 MiB | 0.93x |
| HKDF-SHA256 (20,000 × 64 B) | 102.889 | 31.297 | 5,144.44 ns/op | 1.83 MiB | 12.28 MiB | 0.30x |
| ChaCha20-Poly1305 (4 MiB seal + open) | 73.418 | 20.921 | 114.26 MB/s | 2.05 MiB | 10.80 MiB | 0.28x |
| AES-256-GCM (1,000 × 64 KiB seal + open) | 2033.434 | 55.673 | 64.46 MB/s | 2.05 MiB | 14.75 MiB | 0.03x |
| AES-256-GCM Small (150,000 × 256 B seal + open) | 2315.511 | 46.906 | 7.72 µs/op | 1.88 MiB | 11.84 MiB | 0.02x |
| NIST P-256 ES256 (50 sign + 50 verify) | 121.651 | 14.271 | 1.22 ms/op | 1.97 MiB | 5.81 MiB | 0.12x |
| NIST P-256 ECDH (2,000 key exchanges) | 1402.492 | 69.888 | 701.25 µs/op | 1.89 MiB | 7.09 MiB | 0.05x |
| NIST P-256 Pubkey Validate (20,000 uncomp + 20,000 comp) | 828.830 | 81.086 | 20.72 µs/op | 1.81 MiB | 11.11 MiB | 0.10x |
| PBKDF2-HMAC-SHA256 (500,000 iters, 32 B) | 175.074 | 55.964 | 350.15 ns/op | 1.81 MiB | 4.97 MiB | 0.32x |
| scrypt (N=16384, r=8, p=1, 32 B × 4) | 101.280 | 83.341 | 25.32 ms/op | 17.80 MiB | 39.38 MiB | 0.82x |

**Honest hardware & runtime gap note**:
- On `Darwin arm64`, Go stdlib / `golang.org/x/crypto` accelerates SHA-256/SHA-512 via ARMv8 Cryptography Extensions (`SHA256H`/`SHA512H`), AES-GCM via ARMv8 AES+PMULL hardware instructions, ChaCha20/Poly1305 via NEON/ARM64 assembly, and Ed25519/P-256 via hand-tuned ARM64 assembly + precomputed tables, whereas `packages/crypto` is 100% pure-Pion portable constant-time scalar code (zero C FFI / zero assembly, identical on Native and `wasm32`).
- Pure Pion reaches **0.93× of Go stdlib on X25519** and **0.82× of Go `golang.org/x/crypto/scrypt`** (25.32 ms/op vs 20.84 ms/op at `N=16384, r=8, p=1`, with **2.21× lower Peak RSS**: `17.80 MiB` vs `39.38 MiB`), sustains **114.3 MB/s** ChaCha20-Poly1305 AEAD, **178.1 MB/s** SHA-256, and **265.0 MB/s** SHA-512 while using **2.6×–7.2× lower Peak RSS** on non-memory-hard workloads (1.78–2.05 MiB vs 4.95–14.75 MiB).
- For v0.4.0 KDFs (sized so Go runs ≥ 50 ms):
  - **PBKDF2-HMAC-SHA256** (dedicated fully-unrolled 32-byte single-block SHA-256 compression in the inner loop) reaches **350 ns/op (0.32×** of Go's ARMv8 `SHA256H`-accelerated path at 112 ns/op, and **0.95×** of Go `-tags purego` pure-scalar SHA-256 at 320 ns/op on the same machine, confirming that the remaining gap to default Go is the ~3.1× ARMv8 `SHA256H` hardware instruction advantage).
  - **scrypt** (packed `FixedArray[UInt64]` `V`/`xy`, direct Phase-1 `V` writes, fused Phase-2 `BlockMix(X ^ V[j])`) reaches **0.82×** of Go `x/crypto` with **17.80 MiB** Peak RSS (down from 33.78 MiB). Disassembly shows the remaining ~18–19 ms gap over 2.1M Salsa20/8 calls matches QBE emitting 3-instruction `lsl`/`lsr`/`orr` (2-cycle critical path) instead of single-instruction ARM64 `ror` (1 cycle) for each of the 268.4M quarter-round rotations.
- The v0.3.0 rows (AES-256-GCM, P-256 ECDH, P-256 pubkey validation) are sized so Go's side runs ≥ 45 ms of real work (process start-up ≈ 3 ms, < 7% of the Go median), so their ratios reflect steady-state throughput. They are Pion's weakest rows: the constant-time bitsliced software AES-256-GCM reaches **64.5 MB/s** (**0.03×** of Go's ARMv8 AES+PMULL path at ≈ 2.35 GB/s; **0.02×** on 256 B packets), P-256 ECDH runs at **701 µs/op (0.05×** of Go's ARM64-assembly `crypto/ecdh` at 35 µs/op), and P-256 public-key validation at **20.7 µs/op (0.10×)**. The earlier 64–400-iteration rows (0.10×–0.65×) were dominated by process start-up and overstated these ratios (see [`audit_v030/REPORT.md`](audit_v030/REPORT.md) P2-1).
- The older v0.2.0 rows keep their original sizes; the shortest of them (X25519, Go ≈ 28 ms) still include ≈ 3 ms of process start-up per side, so the ratio is approximate.

### v0.5.0 primitives (`Linux x86_64`)

Measured with `sh packages/crypto/bench/run_bench.sh` benches 15–20 (`scripts/bench_compare.py --warmup 1 --rounds 5`, strictly interleaved, stdout SHA-256 identical for every workload) on a 2-vCPU `Linux x86_64` sandbox, `AFK-surf/pion@56d114a` `--release` vs Go `go1.26.0` + `golang.org/x/crypto v0.58.0` (peak RSS was not sampled there):

| Workload | Pion median | Go median | Pion per op / throughput | Pion vs Go |
| --- | ---: | ---: | ---: | ---: |
| BLAKE2s-256 (16 MiB streaming) | 385.158 ms | 53.929 ms | 43.56 MB/s | 0.14x |
| XSalsa20-Poly1305 secretbox (150,000 × 256 B seal + open) | 2,661.524 ms | 677.150 ms | 8.87 µs/op | 0.25x |
| NaCl `crypto_box` (500 seal + 500 open, one X25519 each) | 509.270 ms | 208.862 ms | 509.27 µs/op | 0.41x |
| XChaCha20-Poly1305 (150,000 × 256 B seal + open) | 2,865.135 ms | 449.293 ms | 9.55 µs/op | 0.16x |
| AES-256-GCM cached key, in place (150,000 × 256 B) | 5,876.639 ms | 289.415 ms | 19.59 µs/op | 0.05x |
| AES-256-GCM one-shot (same workload, same machine) | 7,971.676 ms | 337.161 ms | 26.57 µs/op | 0.04x |
| RSASSA-PSS SHA-256 verify (2,000 × 2048-bit) | 2,430.381 ms | 162.012 ms | 1.22 ms/op | 0.07x |

All rows trail Go, which uses AES-NI / PCLMULQDQ and AVX2 / SSSE3 assembly on x86_64; this package is portable constant-time scalar Pion shared with `wasm32`. On the same workload the cached-key in-place AES-256-GCM path is **1.36×** faster than the one-shot API (no per-packet key expansion, `H` computation or output allocation). BLAKE2s currently trails the package's own SHA-256 and is a candidate for a later optimization pass.

### Scalar Optimization Results (`Linux x86_64`)

Measured on `Linux x86_64` with `scripts/bench_compare.py --warmup 1 --rounds 5` (strictly interleaved against Go stdlib / `golang.org/x/crypto`, stdout SHA-256 verified byte-for-byte identical across all 14 benchmarks and 4-mode `wasm_smoke`):

| Workload | Baseline vs Go | Optimized vs Go | Relative Gain | Key Optimization |
| --- | ---: | ---: | ---: | --- |
| NIST P-256 ES256 (50 sign + 50 verify) | 0.03x | 0.15x | **5.00x** | `val struct Fp` zero-alloc Montgomery CIOS + 4-table fixed-base comb + `p-2` addition chain |
| NIST P-256 ECDH (2,000 key exchanges) | 0.03x | 0.11x–0.12x | **3.67x–4.35x** | `val struct Fp` + Jacobian 3M+5S doubling + multiplication-free P-256 reduction |
| NIST P-256 Pubkey Validate (40,000 ops) | 0.09x | 0.29x–0.44x | **3.22x–4.88x** | Module-cached `P256Ctx`, direct `Fp` parsing, `(p+1)/4` 253S+7M addition chain |
| ChaCha20-Poly1305 (4 MiB seal + open) | 0.44x | 0.88x | **2.00x** | Inlined quarter-round rotates & byte XOR, register-hoisted Poly1305 loop |
| Ed25519 (200 sign + 200 strict verify) | 0.16x | 0.28x | **1.75x** | Constant-time 4-table fixed-base comb (`B, 2^64 B, 2^128 B, 2^192 B`) |
| AES-256-GCM (1,000 × 64 KiB seal + open) | 0.12x | 0.17x | **1.42x–1.60x** | Inlined `aes_delta_swap` & GHASH Karatsuba (zero tuple boxing), reused `q` scratch |
| AES-256-GCM Small (150,000 × 256 B) | 0.06x | 0.09x | **1.50x–1.63x** | Transpose-based `aes_pack_round_key`, reused key-schedule scratch, zero tuple boxing |

- **Hardware instruction ceiling (`objdump -d`)**: On `Linux x86_64`, `go_crypto_bench` executes `sha256rnds2` / `sha256msg1` / `sha256msg2` (SHA-NI) for SHA-256 and `aesenc` / `pclmulqdq` (AES-NI + CLMUL) for AES-GCM, whereas pure-Pion QBE emits 0 hardware crypto/SIMD instructions (`sha256_compress_w` is already 8-way unrolled with hoisted `sha256_k` and zero helper calls). All constant-time QBE SSA gates (`audit/ct_ssa_check.py`, `audit_v030/ct_ssa_check_v030.py`, `audit_v040/ct_ssa_check_v040.py`) pass with zero secret-dependent branches or table lookups.

### v0.6.9 P-384 ECDH (`Linux x86_64`)

Measured on `Linux x86_64` with `scripts/bench_compare.py --warmup 1 --rounds 5` (strictly interleaved against Go `go1.24.4` `crypto/ecdh.P384()`, stdout SHA-256 `48843e4cb6176ad3e4eb9e3aca907b2fce0de47386851b79dc7f6456adfd5c30` verified identical across all rounds):

| Workload | Pion Median (ms) | Go Median (ms) | Pion Rate | Pion Peak RSS | Go Peak RSS | Speedup vs Go |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| NIST P-384 ECDH (200 key exchanges) | 3068.959 | 458.561 | 15.34 ms/op | 2.00 MiB | 3.82 MiB | 0.15x |

Pion uses portable constant-time 12-limb CIOS Montgomery arithmetic and complete projective addition (shared with `wasm32`) while keeping Peak RSS `1.91x` lower than Go (`2.00 MiB` vs `3.82 MiB`).

### v0.8.0 ristretto255 (`Linux x86_64`)

Measured on `Linux x86_64` (AMD Ryzen 7 PRO 8845HS, shared and loaded host) with `scripts/bench_compare.py --warmup 2 --rounds 10` (strictly interleaved, stdout SHA-256 `91f5186b779fcb69d1f998fd87be291a8db4bcc7d8cceb80ea01ada327c38bc1` identical across all rounds), `AFK-surf/pion@ce0d4ed` `--release` vs Go `go1.26.0` + [`github.com/gtank/ristretto255`](https://github.com/gtank/ristretto255) `v0.2.0` (`filippo.io/edwards25519` `v1.1.0`, with a hand-written RFC 9380 `expand_message_xmd`). One op is a CPace-shaped round: `hash_to_ristretto255` + `scalar_reduce_64` + constant-time `[k]P` + `[k]B` + `encode` + `decode` + `add` + two `encode`s.

| Workload | Pion Median (ms) | Go Median (ms) | Pion per op | Pion Peak RSS | Go Peak RSS | Speedup vs Go |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ristretto255 round (200 ops) | 91.789 | 21.300 | 458.94 µs/op | 2.31 MiB | 6.96 MiB | 0.23x |

Pion trails: `filippo.io/edwards25519` multiplies 5 × 51-bit limbs through 128-bit products (`bits.Mul64`) and uses a signed 4-bit window for `[k]P` and a precomputed affine table for `[k]B`, while this package keeps the portable 10 × 25.5-bit Ref10 field shared with `wasm32` and a 256-step ladder for `[k]P`. Peak RSS is 3.0x lower.

Existing primitives are unchanged (only `sc_reduce_64` gained 64 scratch stores). Same host, same binary flags, `crypto` `0.7.1` (`origin/main` `2cacda63`) against this version, `--warmup 2 --rounds 10`, stdout identical: Ed25519 1.03x, X25519 0.99x, P-256 ES256 1.01x, P-256 ECDH 0.97x, P-384 ECDH 1.14x, SHA-512 1.00x (all within the run-to-run noise of the loaded host). The release `wasm32` build of the v0.7.1 `wasm_smoke` program grows from 242,737 to 242,770 bytes (+33 B) and its Native build shrinks by 688 B: callers that do not use ristretto255 do not pay for it.

## Formal Verification (Lean 4)

The full 0.8.6 extraction contains 40 functions, one type and zero externals. The original proof suite below covers 15 kernels (`Fe`, `fe_cmov`, `fe_cswap_pair`, `fe_add`, `fe_sub`, `fe_mul`, `fe_sq`, `ct_eq_nibble`, `ct_diff_acc`, `x25519_clamp_low_byte`, `x25519_clamp_high_byte`, `cc_rotl32`, `poly1305_clamp_r`, `poly1305_final_reduce`, `hkdf_sha256_blocks`, `hex_nibble_val`) are annotated with `#verify` and formally verified in Lean 4 under `proofs/` (**19** `0-sorry` theorems: **7 A-grade** algebraic/cryptographic core theorems + **12 B-grade** primitive/constant-time helper theorems, strict standard-axiom whitelist, 36-case value-comparing native-vs-Lean differential cross-check including boundary extremes and shift-trap checks):

### Stage 2 A-Grade Core Theorems (`CryptoProofs/FieldAndPoly1305.lean`)

| Theorem | Production Kernel | Property Proved |
| --- | --- | --- |
| `fe_add_mod_p_and_bounds` | `fe_add` | Exact integer sum mod $2^{255}-19$ + zero 64-bit overflow for $\|h_i\| \le 2^{61}$ |
| `fe_sub_mod_p_and_bounds` | `fe_sub` | Exact integer difference mod $2^{255}-19$ + zero 64-bit overflow for $\|h_i\| \le 2^{61}$ |
| `fe_mul_mod_p_and_bounds` | `fe_mul` | Real 100-term Ref10 $\mathrm{GF}(2^{255}-19)$ multiplication + 12-step carry chain: $p \mid (\mathrm{feVal}(r) - \mathrm{feVal}(f)\cdot\mathrm{feVal}(g))$, zero overflow, closed post-carry limb bounds |
| `fe_sq_mod_p_and_bounds` | `fe_sq` | Real Ref10 $\mathrm{GF}(2^{255}-19)$ squaring + 12-step carry chain: $p \mid (\mathrm{feVal}(r) - \mathrm{feVal}(f)^2)$, zero overflow, closed post-carry limb bounds |
| `poly1305_clamp_r_rfc8439_spec` | `poly1305_clamp_r` | RFC 8439 §2.5 `r` key clamping bit-for-bit (top 4 bits of bytes 3,7,11,15 = 0; bottom 2 bits of bytes 4,8,12 = 0; limb bounds & $R < 2^{124}$) |
| `poly1305_final_reduce_canonical` | `poly1305_final_reduce` | Constant-time Poly1305 final carry + conditional subtraction mod $2^{130}-5$: unique canonical output $\mathrm{polyVal}(r) < 2^{130}-5$ and $\mathrm{polyVal}(r) \equiv \mathrm{polyVal}(h) \pmod{2^{130}-5}$ |
| `ct_eq_nibble_spec` | `ct_eq_nibble` | Ed25519 branch-free 4-bit window selector exactness `ct_eq_nibble a b = ok (if a = b then 1 else 0)` for all non-negative 32-bit inputs |

### Semantic Mutation Kill Gate (`mutation_check.sh`: 10 / 10 = 100%)

| Mutant | Fault Injected | Result |
| --- | --- | --- |
| `M01_fe_mul_prime18` | `fe_mul`: wrong prime reduction `19 -> 18` | KILLED |
| `M02_fe_mul_wrap20` | `fe_mul`: wrong carry wrap-around `19 -> 20` | KILLED |
| `M03_fe_mul_shift25` | `fe_mul`: wrong radix-$2^{25.5}$ carry shift `26 -> 25` | KILLED |
| `M04_fe_sq_cross19` | `fe_sq`: missing factor of 2 in cross-radix term | KILLED |
| `M05_fe_sq_wrap17` | `fe_sq`: wrong carry wrap-around `19 -> 17` | KILLED |
| `M06_fe_add_sign` | `fe_add`: limb sign flip `+ -> -` | KILLED |
| `M07_fe_sub_sign` | `fe_sub`: limb sign flip `- -> +` | KILLED |
| `M08_poly_clamp_bit` | `poly1305_clamp_r`: missed RFC 8439 §2.5 clamp bit | KILLED |
| `M09_poly_reduce_thresh` | `poly1305_final_reduce`: wrong $2^{130}-5$ threshold `5 -> 4` | KILLED |
| `M10_ct_nibble_off1` | `ct_eq_nibble`: off-by-one branch-free equality | KILLED |

```bash
bash packages/crypto/proofs/run_proofs.sh
bash packages/crypto/proofs/mutation_check.sh
```
