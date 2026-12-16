# crypto_accel

Cached AES-128-GCM, AES-256-GCM and ChaCha20-Poly1305 keys. Each key supports
`seal`, `open`, and in-place forms with the same ranges, errors and 16-byte
appended tag as `crypto`. Authentication failure leaves the input buffer
unchanged. Call `key.wipe()` with exclusive access to erase the key and
invalidate its aliases. Allocate a separate ChaCha20-Poly1305 key per
concurrent direction because each instance owns working storage.

For a 12-byte nonce, the AES keys use AES-NI and PCLMULQDQ when the x86-64
CPU reports them, and VAES with VPCLMULQDQ on 256-bit registers when the CPU and
OS support AVX2 state. On Apple arm64, or Linux and Android arm64 with AES and
PMULL, they use the corresponding ARM instructions. Seal and open run CTR and
GHASH in one pass over 128-byte chunks (H^1..H^8, one reduction per chunk). Open
decrypts while hashing and, when the tag does not match, re-applies the
keystream, so a failed open still leaves the buffer unchanged. CPU features are
detected once per process. Unsupported CPUs, Windows arm64, RV64 and Wasm32 use
`crypto`, as do other AES nonce lengths. `new_software_only` is available for
backend parity tests.

Since 0.1.15 the fused native path encrypts the tag counter J0 alongside the
last payload counters. One to three payload blocks share a four-lane batch
with J0. Five to seven share an eight-lane batch with J0. Empty tails
and tails of four or eight blocks use a separate J0 encryption. The final GHASH includes the length
block in the same reduction whenever it fits. Empty AAD needs no hash
operation and a header of 1 to 16 bytes needs one field multiplication.

ChaCha20-Poly1305 keys use a native kernel on the same native targets. ChaCha20 runs
AVX-512F (sixteen word-sliced blocks per iteration), AVX2 (eight) or SSSE3 (four) on
x86-64, NEON (four) on AArch64 and portable C elsewhere; Poly1305 uses four interleaved
radix-2^26 accumulators on AVX2 for long inputs and 64x64->128-bit products otherwise.
`chacha20_poly1305_seal` / `chacha20_poly1305_open` are one-shot forms with the results and
errors of `crypto::chacha20_poly1305_seal` / `_open`; open checks the tag in constant time
before decrypting and returns no plaintext on `AuthenticationFailed`.

## ML-KEM-768

`mlkem768_keygen(d, z)`, `mlkem768_keygen_seed(seed)`, `mlkem768_encaps(ek, m)` and
`mlkem768_decaps(dk, ct)` are FIPS 203 `KeyGen_internal`, `Encaps_internal` and
`Decaps_internal` with caller randomness. Keys, ciphertexts, shared secrets and errors are
those of the `mlkem768` package (`keygen_internal`, `keygen`, `encapsulate`, `decapsulate`),
including the §7.2 encapsulation-key modulus check, the §7.3 decapsulation-key hash check and
implicit rejection. The native C11 kernel (Keccak, NTT over Z_3329, AVX2 on x86-64 when present)
has no secret-dependent branch or memory index; Wasm32 and the other targets call `mlkem768`.
`mlkem768_is_native()` says which one runs. The tests check the ACVP keyGen vectors and compare
every result and error with the package.

## Ed25519 verifying keys

`Ed25519VerifyingKey::from_bytes(public_key)` decodes and checks a key once (canonical, on the
curve, not of small order; the errors `ed25519_verify_strict` would give) and keeps the 32 odd
multiples of `-A`, so `verify_strict(msg, signature)` skips the point decompression and table
build that `ed25519_verify_strict` repeats per call. Results are those of
`ed25519_verify_strict` for the same key. On the native targets a strict verification is one
call (SHA-512 included): width-5 NAF of `k` (width-7 with a prepared key) against the multiples
of `-A`, width-8 NAF of `S` against a static base-point table. The key holds only `Bytes` and can
be shared between threads.

## RSA-2048 key generation

`rsa_generate_2048(seed)` makes an RSA-2048 key (e = 65537) deterministically from a seed of at
least 32 bytes from the OS CSPRNG (this package has no `World`), for client identities such as
an ADB or Android TV TLS key. The seed is expanded with HMAC-SHA-256 into the prime candidates
(1024 bits, top two bits set) and 64 Miller-Rabin bases per prime; `|p - q| > 2^924`. The native
C kernel (Montgomery arithmetic on 64-bit limbs, constant-time fixed-window exponentiation) and
the portable Pion code (`rsa_generate_2048_software`, used on Wasm32) give the same key for the
same seed. `RsaGeneratedKey` holds the PKCS#8 private key DER (`wipe()` erases it in place), the
SPKI DER, the modulus and the public exponent; the keys parse, sign and verify with `crypto`, and
the native kernel's keys pass OpenSSL 3.5 `EVP_PKEY_check`, private and pairwise checks.
Since 0.1.9 the kernel reduces and divides by the small primes and e in 32-bit halves with 64-bit
arithmetic, so it needs no 128-bit division routine (`__umodti3`, absent from the MSVC runtime)
when built with Clang for `x86_64-pc-windows-msvc`; keys are byte-identical to 0.1.8.

## Benchmarks (0.1.5)

Idle Linux x86_64 VM (AMD EPYC 9B45), one pinned core, 1 warmup + 9 interleaved rounds,
identical stdout (`CPU=1 sh packages/crypto_accel/bench/v015/run_bench.sh`; details in
[BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-015-chacha20-poly1305-ml-kem-768-ed25519-verifying-keys-and-rsa-2048-key-generation)):

| Workload | 0.1.4 / portable Pion | 0.1.5 | Rust | 0.1.5 vs Rust |
| --- | ---: | ---: | ---: | ---: |
| ML-KEM-768 keygen + encaps + decaps | 272.4 µs (`mlkem768`) | 51.8 µs | 41.5 µs (aws-lc-rs) | 0.80× |
| ChaCha20-Poly1305, 16 KiB records | 823 MB/s (0.1.4) | 1,354 MB/s | 1,326 MB/s (aws-lc-rs) | 1.02× |
| Ed25519 strict verify, key per call | 35.8 µs (0.1.4) | 31.9 µs | 32.8 µs (dalek) | 1.03× |
| Ed25519 strict verify, prepared key | 35.8 µs (0.1.4, one-shot) | 27.0 µs | 29.7 µs (dalek) | 1.10× |
| Ed25519 sign, 130 B | 15.7 µs (0.1.4) | 12.8 µs | 12.4 µs (dalek) | 0.97× |
| RSA-2048 key generation | 421 ms (portable) | 110 ms | 51 ms (aws-lc-rs) · 113 ms (RustCrypto) | 0.46× · 1.02× |

## In-place AES-GCM without a `Result` (0.1.6)

`Aes128GcmKey` and `Aes256GcmKey` have `seal_in_place_fast(buf, off, pt_len, nonce, aad)` and
`open_in_place_fast(buf, off, ct_and_tag_len, nonce, aad)`, the `Int`-returning forms
`ChaCha20Poly1305Key` already had: the sealed length (`pt_len + 16`) or the plaintext length, -2
for a forged tag (the buffer is left unchanged) and -1 for invalid inputs. Same bytes as
`seal_in_place` / `open_in_place` on both backends (`aes_gcm_fast_test.pion`), but no `Result` is
built per call on the native hardware path with a 12-byte nonce, which calls the fused kernel
directly: with Pion `974cc451` a `Result[Int, CryptoError]` is a heap object, and a QUIC packet
path that seals and opens every packet paid two of them. Other nonce lengths and the portable
backend (Wasm32 and the other targets) go through the `Result` forms, so they still allocate. `quic` 0.3.3 uses them.

## Associated data in front of the payload (0.1.10)

`Aes128GcmKey` and `Aes256GcmKey` have `seal_aad_prefix_fast(buf, off, pt_len, nonce)` and
`open_aad_prefix_fast(buf, off, ct_and_tag_len, nonce)`: `seal_in_place_fast` /
`open_in_place_fast` whose associated data is `buf[0, off)`, the packet header in front of its
payload, so the caller copies no header out. `buf` is written in place and not passed `mut`: with
Pion `974cc451` a `mut` argument costs a retain and release of it and of every other argument at
each call layer, about 12 RC operations per AEAD call on the QUIC packet path, 0 now. Same
results as the separate-AAD forms (sealed length, plaintext length, -2 for a forged header or tag
with the buffer unchanged, -1 for invalid inputs) on both backends; the native hardware path with
a 12-byte nonce passes the prefix to the fused kernel directly, other nonce lengths and the
portable backend copy the header and run the separate-AAD form (`aes_gcm_fast_test.pion`). No C
source changed.

## GHASH in the POLYVAL domain, X25519 on radix 2^64 (0.1.11)

No API or output change; every result is byte-identical to 0.1.10.

- **AES-GCM on x86-64** keeps GHASH in the byte-reversed POLYVAL domain (RFC 8452 Appendix A):
  a block enters the field with one PSHUFB instead of a 15-instruction bit reflection, the hash
  key is H' = mulX_POLYVAL(ByteReverse(H)) (powers H'^1..H'^8 in the same 368-byte schedule),
  and each 128-byte chunk is reduced with two carry-less multiplications instead of three. AES-NI
  detection now also requires SSSE3. Seal and open keep the ciphertext in registers between the
  CTR XOR and GHASH, and issue each chunk's eight AES streams between the multiplications of
  independent GHASH input (the previous chunk when sealing, the same chunk when opening), on the
  128-bit and the VAES / VPCLMULQDQ paths. The last 1..127 bytes run in one pass (up to eight
  keystream blocks, one aggregated reduction with the length block when it fits): a 1018-byte
  QUIC datagram is 7 chunks and one 122-byte tail. The nonce block is built in registers and the
  tag is compared in registers, without stack copies or byte-wise erasure. ARM64 keeps its
  reflected-bit representation (RBIT is one instruction) behind the same `gf_in` / `gf_fold`
  interface and is bit-for-bit the 0.1.10 kernel.
- **X25519 on x86-64 with BMI2 and ADX** (CPUID leaf 7, cached per process) runs the RFC 7748
  ladder on four 64-bit limbs: MULX products on two carry chains (ADCX / ADOX), 16 multiplies per
  multiplication and 10 per squaring instead of 25 and 15. Constant time, inline assembly for
  GCC and Clang (including Clang for `x86_64-pc-windows-msvc`); other CPUs keep radix 2^51. The
  Edwards operations (public keys, signatures, verification) stay on radix 2^51: measured per
  operation, the radix-2^64 multiplication is only about 10% faster (it is bound by carry-flag
  instructions) and its additions cost more, so a point addition step would be slower. The
  radix-2^51 ladder skips the carry of differences that feed a multiplication directly (bounds in
  `fe_sub_nc`) and erases its state in one block.
- Tests: every length 0..300 and 1000 / 1018 / 1200 / 1452 / 4096 / 16384 bytes against
  `crypto` with a forged-byte check (`aes_gcm_fast_test.pion`), and the ladder against `crypto`
  on u = 0, 1, p - 1, p, p + 1, 2^255 - 1, 2^256 - 1, order-8 points and random values
  (`curve25519_test.pion`).

Strictly alternating A/B (rounds alternate AB and BA) on an idle 2-vCPU Intel Xeon VM at 2.00 GHz (AES-NI, PCLMULQDQ, AVX2,
BMI2, ADX; no VAES, so the 128-bit path), `--release`, one pinned core, 1 warmup + 9 rounds (15
for the Curve25519 and handshake rows), identical stdout; medians, details in
[BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-0111-ghash-in-the-polyval-domain-x25519-on-radix-264):

| Workload | 0.1.10 | 0.1.11 | 0.1.11 / 0.1.10 |
| --- | ---: | ---: | ---: |
| AES-128-GCM seal 1000 B | 1009 MB/s | 1282 MB/s | 1.27× (+27%) |
| AES-128-GCM seal 1200 B | 1140 MB/s | 1506 MB/s | 1.32× (+32%) |
| AES-128-GCM seal 16 KiB | 1807 MB/s | 3255 MB/s | 1.80× (+80%) |
| AES-128-GCM open 1000 B | 1489 MB/s | 2262 MB/s | 1.52× (+52%) |
| AES-128-GCM open 1200 B | 1591 MB/s | 2481 MB/s | 1.56× (+56%) |
| AES-128-GCM open 16 KiB | 2037 MB/s | 3249 MB/s | 1.59× (+59%) |
| AES-256-GCM seal 1000 B | 887 MB/s | 1097 MB/s | 1.24× (+24%) |
| AES-256-GCM seal 1200 B | 950 MB/s | 1266 MB/s | 1.33× (+33%) |
| AES-256-GCM seal 16 KiB | 1644 MB/s | 2594 MB/s | 1.58× (+58%) |
| AES-256-GCM open 1000 B | 1310 MB/s | 1877 MB/s | 1.43× (+43%) |
| AES-256-GCM open 1200 B | 1406 MB/s | 2115 MB/s | 1.50× (+50%) |
| AES-256-GCM open 16 KiB | 1733 MB/s | 2742 MB/s | 1.58× (+58%) |
| X25519 shared secret | 50.51 µs | 42.98 µs | 1.17× (+17%) |
| X25519 public key | 20.67 µs | 19.70 µs | 1.05× (+5%) |
| Ed25519 sign (130 B) | 23.28 µs | 22.78 µs | 1.02× (+2%) |
| Ed25519 verify (130 B) | 59.05 µs | 60.39 µs | 0.98× (-2%) |
| Ed25519 verify, prepared key | 52.18 µs | 50.12 µs | 1.04× (+4%) |
| quic datagram 50k x 1000 B | 5.54 µs | 4.55 µs | 1.22× (+22%) |
| quic bulk 64 MiB | 304 MB/s | 345 MB/s | 1.14× (+14%) |
| quic handshake x 1000 | 660.47 µs | 659.82 µs | 1.00× (+0%) |

The Ed25519 rows are within the run-to-run spread (their code is unchanged apart from erasure);
the QUIC handshake is dominated by other work and is unchanged.

## Ed25519 on radix 2^64 (0.1.12)

No API or output change; every result and every verification code is byte-identical to 0.1.11.

- **Ed25519 on x86-64 with BMI2 and ADX** runs the Edwards operations on the four-limb radix-2^64
  elements of the 0.1.11 X25519 ladder: the fixed-base comb of public keys and signatures
  (`ed25519_public_key`, `ed25519_sign`, `Ed25519KeyPair`, `x25519_public_key`), strict point
  decoding, and the double-scalar multiplication of `ed25519_verify_strict` and
  `Ed25519VerifyingKey::verify_strict`, with the same formulas, checks and result codes. The
  precomputed tables stay radix 2^51 and are converted one point at a time: the comb selects its
  entry in constant time as before and converts only that entry; verification converts the
  table point of each nonzero NAF digit of S (about 28 per signature) and the 32 points of a
  prepared key. No new tables, globals or locks; secrets on the stack are erased as before.
  Other CPUs, ARM64 and Wasm32 keep the 0.1.11 code.
- The radix-2^64 addition and subtraction are register-only inline assembly without a memory
  clobber (the compiler keeps the limbs in registers around them), and squaring doubles the
  cross products on the CF chain (ADCX) while adding the diagonal squares on the OF chain (ADOX)
  instead of two serial carry chains. Both also apply to the X25519 ladder, which stays level.
- Checked against the radix-2^51 path of the same build: RFC 8032 vectors; 10,000 random keys,
  signatures and verifications through the one-shot, digest and prepared-key entry points with
  one-bit changes of signature, key and message, random R and A, and S + L; the eight
  small-order points, x = 0 with the sign bit, y = p - 1, p, p + 1, 2^255 - 1 and a band of 64
  encodings around each with both signs, as key and as R; S = L - 1, L, 2^256 - 1. Field
  operations on 0, 1, p - 1, p, p + 1, 2^255 - 1, 2^255, 2^256 - 38, 2^256 - 1 and random values
  with every aliasing of the output against Python integers. GCC and Clang, ASan + UBSan, and a
  4-thread TSan run.

Strictly alternating A/B (rounds alternate AB and BA) on an idle 2-vCPU Intel Xeon VM at 2.00 GHz
(BMI2, ADX), one pinned core, 1 warmup + 9 rounds, medians; Pion `974cc451` `--release`, C built
by the host `cc` (GCC 13.3) with the package's `-O3`; identical stdout in every row. Details in
[BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-0112-ed25519-on-radix-264):

| Workload | 0.1.11 | 0.1.12 | 0.1.12 / 0.1.11 |
| --- | ---: | ---: | ---: |
| Ed25519 verify (Pion driver) | 59.79 µs | 47.93 µs | 1.25× (+25%) |
| Ed25519 verify, prepared key (Pion driver) | 51.41 µs | 41.82 µs | 1.23× (+23%) |
| Ed25519 sign, 130 B (Pion driver) | 23.85 µs | 21.01 µs | 1.14× (+14%) |
| Ed25519 public key (C entry point) | 19.32 µs | 16.84 µs | 1.15× (+15%) |
| X25519 public key (C entry point) | 19.31 µs | 17.10 µs | 1.13× (+13%) |
| X25519 shared secret (C entry point) | 43.47 µs | 43.67 µs | 1.00× (-0.5%) |
| quic handshake x 1000 | 645.68 µs | 622.21 µs | 1.04× (+4%) |

Verification gains 1.25×, below the 1.3× aimed for: the radix-2^64 multiplication is bound by
its carry-flag chains, so only squarings and additions gain much. X25519 is level.

## Curve25519 tables and group operations on radix 2^64 (0.1.13)

No API or output change; every result and every verification code is byte-identical to 0.1.12.
On x86-64 with BMI2 and ADX:

- **Radix-2^64 tables.** The fixed-base comb and verification read `ed64_base` / `ed64_bi8`
  (`native/ed25519_tables64.h`, generated by `gen_ed25519_tables.py --fe64`: the points of the
  radix-2^51 tables as canonical four-limb values, 30 KB of read-only data) instead of converting
  a radix-2^51 point on every comb step and every nonzero NAF digit. The tables are compile-time
  constants: no initialization at run time, no globals, no locks. The comb picks its entry with
  SSE2 masks over all eight entries of the row; the masks go through an empty asm so that the
  compiler cannot turn the selection into a branch (GCC 14 did exactly that to a plain C version).
- **Prepared keys** (`Ed25519VerifyingKey`) hold radix-2^64 points when the process uses this
  path, so verification no longer converts 32 points per signature. The choice is made once per
  process and the table never leaves it; `vk_size` (5,120 bytes) is unchanged.
- **Group operations** are inlined into the two hot loops (the comb step, and the doubling and
  additions of the verification loop, which picks the sign of each digit at run time); the cold
  call sites (decoding, odd multiples, the comb's four doublings) call one out-of-line copy. Point
  doubling no longer copies its input.
- **Field:** runs of squarings (`fe64_sqn`, 254 of the 265 operations of an inversion) keep the
  limbs in registers between squarings; the ladder computes `aa + 121665 * e` in one pass
  (`fe64_mul_small_add`); the conditional swap of the ladder and the final reduction of
  `fe64_tobytes` keep their selections as masks (no CMOV on a secret bit under GCC or Clang).
- Dropping the `memory` clobber of the multiplication and squaring (operands in memory instead)
  was 1–3% faster for X25519 but does not fit the registers under GCC with
  `-fno-omit-frame-pointer`, which the constant-time gate builds with; it is not included.
- Other CPUs, ARM64 and Wasm32 keep the 0.1.12 code.

Checked against the radix-2^51 path of the same build (the 0.1.12 differential test, extended
with the radix-2^64 tables and constants, `precomp64_select` for every row and digit −8…8,
`fe64_sqn` for n = 1…12 and `fe64_mul_small_add` on boundary and random values against Python
integers), GCC and Clang, ASan + UBSan, a 4-thread TSan run that also prepares keys and runs the
ladder, `ctgrind/run.sh` with `CTGRIND_REQUIRE_FE64=1` (0 errors), and four planted defects that
the constant-time gate must report and does: a secret branch and a secret index in the comb
selection, a secret branch in `fe64_sqn`, and a secret table index in the ladder.

Strictly alternating A/B (rounds alternate AB and BA) on an idle 2-vCPU Intel Xeon VM at 2.00 GHz
(BMI2, ADX), one pinned core, 1 warmup + 9 rounds, medians; C entry points built with GCC 13.3
`-O3`, Pion drivers built with Pion `974cc451` `--release`; identical stdout in every Pion row.
Details in [BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-0113-curve25519-tables-and-group-operations-on-radix-264):

| Workload | 0.1.12 | 0.1.13 | 0.1.13 / 0.1.12 |
| --- | ---: | ---: | ---: |
| Ed25519 sign, 130 B (Pion driver) | 22.43 µs | 18.51 µs | 1.21× (+21%) |
| Ed25519 public key (C entry point) | 17.95 µs | 14.22 µs | 1.26× (+26%) |
| X25519 public key (C entry point) | 17.88 µs | 14.43 µs | 1.24× (+24%) |
| X25519 shared secret (C entry point) | 47.19 µs | 45.17 µs | 1.04× (+4%) |
| Ed25519 verify (Pion driver) | 50.83 µs | 50.22 µs | 1.01× (+1%) |
| Ed25519 verify, prepared key (Pion driver) | 44.20 µs | 42.54 µs | 1.04× (+4%) |
| QUIC full handshake + close (×1000) | 604.26 µs | 594.01 µs | 1.02× (+2%) |

Fixed-base work (signatures, public keys, X25519 key generation) gains 1.2–1.3×. Verification
and the X25519 ladder gain 1–5%: they are bound by the multiplications themselves, which this
release does not change. Size: the GCC object grows by 40 KB (30 KB of it the new tables); the
Clang object shrinks by 33 KB; the Pion drivers grow by 37–41 KB.

## Single AES blocks

`AesBlockKey::new(key)` expands a 16- or 32-byte AES key once; `encrypt_block_into(src,
src_off, dst, dst_off)` encrypts one 16-byte block between two buffers without allocating,
on the same AES instructions as AES-GCM (portable `crypto` elsewhere). QUIC header protection
(RFC 9001 §5.4.3) uses it with one key per packet-protection key. The tests check the FIPS-197
Appendix C vectors. `encrypt_block_fast(src, src_off, dst, dst_off)` (0.1.10) is the same without a
`Result` and without a `mut` buffer: true, or false for a wiped key or out-of-range offsets, with
no RC traffic on the native path (`quic` header protection: 29 RC operations per packet before, 2
after).

## X25519, Ed25519 and SHA-256

`x25519`, `x25519_public_key`, `ed25519_public_key`, `ed25519_sign`,
`ed25519_verify_strict`, `sha256` and `hmac_sha256` have the signatures, results
and errors of the `crypto` functions of the same name. On the native targets
they run radix-2^51 Curve25519 kernels (on radix 2^64 with BMI2 + ADX: the RFC 7748 ladder since 0.1.11, the Edwards operations since 0.1.12, with radix-2^64 tables since 0.1.13; ref10 fixed-base comb
with signed radix-16 digits for public keys and signatures; variable-time
sliding-window double-scalar multiplication only for verification) and SHA-256
with the x86-64 SHA extensions or the ARMv8 SHA-256 instructions (on x86-64 without SHA extensions,
a vector message schedule on AVX2 + BMI2 or SSSE3 with scalar rounds; portable C elsewhere); the SHA-512 of
Ed25519 signing and verification runs in C as well. Wasm32 and the other targets call `crypto`. Secret paths use no
secret-dependent branches or memory indices, and intermediate secrets are
erased. `native/ed25519_tables.h` is generated by `native/gen_ed25519_tables.py`.

Per operation on one pinned core of a shared AMD Ryzen 7 PRO 8845HS (load ~25), `--release`,
4,000 operations (100 MiB for SHA-256), including the Pion wrapper and allocations:

| Operation | `crypto` (Pion) | `crypto_accel` native | Speedup |
| --- | ---: | ---: | ---: |
| X25519 shared secret (ladder) | 166 µs | 45 µs | 3.7× |
| X25519 public key | 158 µs | 18 µs | 8.7× |
| Ed25519 sign (130 B) | 184 µs | 36 µs | 5.1× |
| Ed25519 verify (130 B) | 189 µs | 48 µs | 4.0× |
| SHA-256 throughput | 268 MB/s | 2,019 MB/s | 7.5× |

## Streaming SHA-256 and Ed25519 key pairs

`Sha256Accel` is a streaming SHA-256 with the API of `crypto::Sha256`: `new`, `update`,
`update_slice(data, start, end)` (clamped to the buffer exactly like `crypto::Sha256`), `finalize`
and `finalize_hex` (both leave the state as it was, so more data can follow), `reset` and `wipe`.
Full 64-byte blocks go from the caller's buffer to the native block function in one call; only a
partial block is copied. The block function uses the x86-64 SHA extensions or, on Apple arm64 and
Linux / Android arm64 with the SHA2 hardware capability, the ARMv8 SHA-256 instructions. On x86-64
without SHA extensions (0.1.8) it computes the message schedule four words at a time in vector
registers, two blocks per 256-bit register with AVX2 (RORX from BMI2 in the rounds; YMM use also
requires OSXSAVE and XCR0 to enable the XMM and YMM state) or one block with SSSE3, and runs the
rounds in scalar registers. Since 0.1.14 the AVX2 path interleaves schedule expansion with
compression in groups of 4 rounds. The first block consumes four words at a time directly from
the low lane. Only the second block needs a 256-byte schedule buffer, wiped before return.
An odd trailing block uses the same interleaving without a schedule array.
See the [compiler and workload comparisons](../../BENCHMARKS.md#crypto_accel-0114-sha-256-on-avx2-and-bmi2).
Other CPUs use portable C. CPU features are detected once per
process. Wasm32 and the other targets run `crypto::Sha256`. The hasher holds only
bytes and integers (a 32-byte chaining value, a 64-byte block buffer, the fill and an `Int64`
message length): there is no native handle to free, and it can be moved to another thread or
shared in a `Mutex`. `clone()` (0.1.7) returns an independent copy (its own chaining value, block
buffer and length, on the native and the portable path), so one prefix can be continued two ways
without hashing it twice.

On a Xeon @ 2.20 GHz VM without SHA extensions (AVX2, one pinned core), 256 MiB in 16 KiB updates
runs at 300.6 MB/s with 0.1.8 against 180.8 MB/s with 0.1.7 (OpenSSL 3.0: 369.3 MB/s), 64-byte
updates at 233.6 against 170.7 MB/s; CPUs with SHA extensions are unchanged
([BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-018-sha-256-on-x86-64-without-sha-extensions)).
The tests run every kernel the CPU has against `crypto::sha256` (FIPS 180-4 vectors; lengths
around one and two blocks up to 64 KiB; unaligned input; blocks fed in groups of 1–5 or 9).

`Ed25519KeyPair::from_seed(seed)` expands a seed once (clamped scalar, nonce prefix and public
key) so `sign` / `try_sign` skip the seed hash and the public-key base-point multiplication that
`ed25519_sign(seed, msg)` repeats on every call. Signatures are byte-identical to
`ed25519_sign` and `crypto::ed25519_sign`. `wipe()` erases the scalar and prefix in place, after
which `try_sign` returns `InvalidKey`; `public_key()` returns a copy. A key pair can be shared
between threads in a `Mutex`. Wasm32 uses `crypto::Ed25519KeyPair`.

Same machine, one pinned core, 256 MiB hashed in pieces / 20,000 signatures of 130 bytes,
against Rust `sha2` 0.10.9 and `ed25519-dalek` 2.2.0 (release, LTO), identical stdout
(`sh packages/crypto_accel/bench/run_stream_bench.sh /tmp/crypto-accel-stream`, details in
[BENCHMARKS.md](../../BENCHMARKS.md#crypto_accel-014-streaming-sha-256-and-ed25519-key-pair)):

| Workload | `crypto` (Pion) | `crypto_accel` | Rust | `crypto_accel` vs Rust |
| --- | ---: | ---: | ---: | ---: |
| SHA-256, 16 KiB updates | 281 MB/s | 2,105 MB/s | 2,265 MB/s | 0.93× |
| SHA-256, 4 KiB updates | 258 MB/s | 2,074 MB/s | 2,052 MB/s | 1.01× |
| SHA-256, 1,350 B updates | 263 MB/s | 2,171 MB/s | 2,222 MB/s | 0.98× |
| SHA-256, 64 B updates | 288 MB/s | 1,733 MB/s | 1,973 MB/s | 0.88× |
| Ed25519 sign, `Ed25519KeyPair` | 72.2 µs | 16.5 µs | 14.6 µs | 0.89× |
| Ed25519 sign, `ed25519_sign(seed, msg)` | | 28.0 µs | | 0.52× |

The tests check RFC 7748, RFC 8032, FIPS 180-4 and RFC 4231 vectors and compare
every result and error with `crypto`; the Wasm smoke prints the same bytes in all
four build modes. The C kernels were also run under QEMU on AArch64 (portable C,
ARM AES/PMULL and ARMv8 SHA-256 paths) against the x86-64 AVX2/VAES/SHA-NI paths with
identical output. A message past 2^32 bytes (4 GiB + 77) checks the 64-bit length on the
native targets, and `thread_smoke` runs 8 threads that stream, sign with one shared key pair
and append to one shared hasher.

The [Wycheproof](https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1)
fixtures include all 316 AES-GCM, 325 ChaCha20-Poly1305, 210 Ed25519 and 518 X25519
records at that revision. The 103 AES-192 records exercise rejection of unsupported key
lengths. The remaining AEAD records exercise their algorithm's nonce and authentication
contract on both default dispatch and forced software. The Ed25519 records run through
`ed25519_verify_strict`, `Ed25519VerifyingKey` and `crypto::ed25519_verify_strict`, which
must agree: valid signatures are accepted, the invalid ones (malleable or non-canonical S,
non-canonical R, truncated or padded signatures, edge values) rejected, the 8 small-order
public keys rejected and the 21 acceptable mixed-order ones accepted (their signatures
satisfy the cofactorless equation). The X25519 records (twist points, non-canonical and bit-255 u,
low-order u, edge-case scalars) run through `x25519` and `crypto::x25519`; the 31 low-order
inputs with an all-zero secret are `SmallOrderPoint`. On a native x86-64 test machine with
BMI2 and ADX they exercise the `fe64` kernels; the Wasm32 run exercises `crypto`. See the
[Wycheproof license](testdata/WYCHEPROOF-LICENSE).

`sh packages/crypto_accel/ctgrind/run.sh` (CI, Linux x86-64) checks the AES-GCM, X25519,
Ed25519, SHA-512 and SHA-256 / HMAC kernels for secret-dependent branches and memory
addresses under Valgrind memcheck: keys, scalars, seeds, nonces and plaintexts are marked
undefined, the kernels are built at `-O2`, and the run must report 0 errors on both the
`fe64` (MULX/ADX) and radix-2^51 curve code, the AES-NI/PCLMULQDQ AES-GCM code at 0 to
1,000 bytes (seal, fused seal, open with a valid and a forged tag) and every SHA-256 kernel.
The one declassified value is the tag-comparison mask of AES-GCM open (whether a tag
verifies is public). Each secret-derived output must still be undefined before it is
compared with its known answer, so lost taint fails the run. Controls guard against a blind
checker: a secret branch, a secret table index and an early-exit compare must each be
reported, and with the tag mask left secret the tag verdict of open must be the only report.
Valgrind cannot run the VAES/VPCLMULQDQ AES-GCM path, so that path is not covered, and
memcheck does not see variable-latency instructions.

Run the Go standard library comparison with
`sh packages/crypto_accel/bench/run_bench.sh /tmp/crypto-accel-bench` from the
repository root on a supported native machine.

## ML-KEM-768 (0.1.16)

The AVX2 path now runs all seven forward and inverse NTT layers in vectors
and accumulates the three polynomial products before interleaving the result.
Matrix expansion uses scalar SHAKE for the ninth polynomial.
The constant-time gate exercises scalar and available AVX2 paths, including
implicit rejection. It treats the public matrix seed and encapsulation key
as public while tracking the secret noise seed, private coefficients and messages.

On a Ryzen 7 PRO 8845HS the median for keygen, encapsulation and decapsulation
fell from 70.25 to 53.83 µs per triplet. aws-lc-rs took 43.99 µs. See the
[benchmark results](../../BENCHMARKS.md#ml-kem-768-and-endpoint-benchmarks-crypto_accel-0116-quic-0315-iroh_endpoint-038)
for the paired ratios and run conditions.
