# Red-team audit: `packages/crypto` @ `8559660` (`feat/pkg-crypto`)

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/crypto/audit/REDTEAM_AUDIT.md) · [Scope](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/crypto/audit/REDTEAM_AUDIT.md#L3) · Audited revision: `8559660`

- Findings by severity: info: 1, p1: 1, p2: 3, p3: 2, unspecified: 3. Recorded status: fixed: 4, informational: 1, unspecified: 5.
- Disposition: no later disposition recorded for 5 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

Scope: every line of `src/{ct,error,hex,sha1,sha256,sha512,hmac,ed25519}.pion`, the existing tests, the
4-mode `wasm_smoke` entry and the generated QBE SSA of the Ed25519 signing path.

## Result

| ID | Severity | Area | Status |
| --- | --- | --- | --- |
| RT-1 | **P2** | Ed25519 key generation / signing: secret-dependent conditional jump in the base-point window lookup | **Fixed** |
| RT-2 | P3 (info) | `Ed25519KeyPair` / hasher internals reachable and writable by callers (no field privacy in the language) | Documented; needs a toolchain fix |
| RT-3 | Toolchain | Built-in `sha256_hex(String)` silently shadows the package's own `sha256_hex(Bytes)` inside the package | Out of scope; reported, tests avoid it |

No P0 or P1 was found. Every functional attack in the checklist below was tried and held, both before and
after the fix:

- Ed25519 strict verification rejected every non-canonical `S`, every non-canonical `A`/`R`, all 8
  small-order points, torsion-shifted `R`, wrong lengths and `-R` forgeries.
- The field and scalar arithmetic gave exact results at the `p`, `2p` and all-`0xFF` edges.
- SHA-1/SHA-2/HMAC match the Python `hashlib`/`hmac` references at every block boundary, in every chunking
  and under hostile `update_slice` bounds.

## RT-1 (P2, fixed): secret-dependent branch in the base-point ladder

- **Where.** `ge_scalarmult_base` (`src/ed25519.pion`) picked `table[j]` with
  `let eq = if hi == j { 1L } else { 0L }` (and the same for `lo`) before a masked `ge_cmov`.
- **Causal chain.** Pion lowers that `if` to `ceqw` + `jnz` (release SSA: four
  `ceqw %nibble, %j; jnz …` sequences in `ge_scalarmult_base`). The nibbles are those of:
  - the clamped secret scalar `a` in `Ed25519KeyPair::from_seed`;
  - the per-signature nonce `r` in `sign`.

  Which branch is taken on each of the 15 comparisons per window therefore depends on secret nibbles.
  Branch-predictor or timing observation can recover nonce bits, and partial nonce leakage across many
  signatures is enough for lattice key recovery. The comment on the function already claimed
  "constant-time".
- **Trigger.** Category ③: an attacker who can measure fine-grained timing or branch behaviour of the
  signing process (co-resident process, SMT sibling, wasm host). Remote exploitation is impractical.
  Default configuration, no misuse needed.
- **Fix.** The new `ct_eq_nibble(a, b) = (((a ^ b) - 1) >> 31).to_int64() & 1L` emits
  `xor/sub/sar/extsw/and` with no branch. After the fix, release SSA has **0** `ceqw→jnz` pairs in
  `ge_scalarmult_base`, against 4 before. `fe_cmov` and `ge_cmov` were already mask-based, and `sc_mod_l`,
  `fe_tobytes` and `fe_invert` are straight-line code.
- **Side effects.**
  - Outputs are unchanged: `wasm_smoke` stdout and the `pion_bench ed25519` stdout are byte-identical
    before and after.
  - No speed regression: Ed25519 bench about 47 ms before and after.
- **Regression tests.** `redteam_ed25519_branch_free_window_select`; the 16-seed signature digest in
  `wasm_smoke`.

## RT-2 (P3, informational): internal state is reachable by callers

Pion does not yet enforce field privacy or immutability across packages. Fields of a `pub struct`, and
even of a non-`pub` struct or a non-`mut` field, can be read and assigned from an importing package; this
was checked with `pionc check` on a downstream probe. Consequences:
- **`Ed25519KeyPair`.** `kp.scalar` and `kp.prefix` are readable, and `kp.pk` is writable. Signing the
  same message after modifying `pk` reuses the nonce `r` with a different `k`, so
  `a = (S1 - S2) / (k1 - k2) mod L`. This is the known "double public key" oracle: the secret key leaks.
- **Hashers and HMAC.** Writing `fill` out of range makes the next `update` panic. The panic is
  bounds-checked, so it is not memory-unsafe.

No API in this package hands out an alias to these fields: `public_key()` returns a copy and the seed is
not stored. So the risk needs a caller to name the internal fields directly, which is why it is rated P3.
The package cannot fix this itself: there is no way to make a field private or immutable. Re-deriving
`pk` inside every `sign` would double signing cost and still leave `scalar` writable. The README now states
the rule. **Proposal (toolchain):** enforce `pub` field visibility and non-`mut` assignment across
packages; then make these structs opaque.

## RT-3 (toolchain, out of scope): built-in `sha256_hex` shadows the package's function

Inside this package, under `pionc test packages/crypto`, an unqualified `sha256_hex(bytes)` resolves to the
compiler's built-in `sha256_hex(String)` (runtime `pion_sha256_hex`, used for cache keys), not to
`pub fn sha256_hex(data : Bytes)`. The `Bytes` argument is accepted without a type error:
- `sha256_hex("abc".to_bytes())` returns `3e4479e6…0105`;
- `bytes_to_hex(sha256("abc".to_bytes()))` returns the correct `ba7816bf…15ad`.

Downstream callers use `crypto::sha256_hex`, which resolves correctly: verified on native debug and
release, and on wasm32 through `wasm_smoke`. Nothing in `src/` calls it unqualified. The red-team tests
build their expectations with `bytes_to_hex(sha256(..))`. **Proposal (toolchain):** let user definitions
take precedence over built-ins, or report the shadowing, and type-check built-in arguments strictly.

# v0.2.0 red-team audit: `packages/crypto` @ `5e9829e` (`feat/pkg-crypto-v2`)

Scope: every line of the five new modules and their shared helpers,
`src/{x25519,hkdf,chacha20,bigint,asn1,p256,rsa,error}.pion`, the v0.2.0 tests, the `wasm_smoke` entry and
the release QBE SSA of the signing paths. Differential references: Go 1.27 `crypto/ecdsa`, `crypto/rsa`,
`golang.org/x/crypto/{curve25519,chacha20,chacha20poly1305,poly1305,hkdf}`, and OpenSSL 3.5 for keys.

## Result

| ID | Severity | Area | Status |
| --- | --- | --- | --- |
| RT-4 | **P1** | RSA CRT signing: square-and-multiply branches on the bits of `dp`/`dq`, and variable-time long division modulo the secret primes | **Fixed** |
| RT-5 | **P2** | P-256 ECDSA signing: `k^-1`, `r·d`, `z + r·d` and `k^-1·(…)` computed with variable-time BigUint routines; `Z^-1` of the nonce point through the generic `big_mod_pow` | **Fixed** |
| RT-6 | **P2** | RSA public exponent unbounded (`e < n` only): one verification with an attacker-chosen 8192-bit `e` costs ≈130 normal ones | **Fixed** |
| RT-7 | P3 | `RsaPrivateKey` / `RsaPublicKey` fields are writable by importers (RT-2 again) | Hardened + documented |
| RT-8 | P3 | Residual timing: limb counts of trimmed secret BigUints, RFC 6979 candidate check, key-range checks | Documented |
| RT-9 | P3 (info) | Parsers accept keys they do not fully cross-check (EC `[1] publicKey`, RSA prime balance/primality) | Documented |
| RT-10 | Info | ECDSA verification accepts `(r, n - s)` | Intended (same as Go/OpenSSL); documented in README |

No P0 was found. Every functional attack in the checklist held before and after the fixes; the three
fixes change no output: RSA signatures, P-256 signatures, `wasm_smoke` (apart from its new lines) and all 8
benchmark stdouts are byte-identical before and after.

## RT-5 (P2, fixed): ECDSA P-256 scalar arithmetic was variable-time

- **Where.** `p256_sign_es256` computed `nonce_inv = big_mod_pow(k, n-2, n)`, `rk = big_mul_mod(r, d, n)`,
  `sum = big_add_mod(z, rk, n)` and `s = big_mul_mod(nonce_inv, sum, n)`. `p256_affine` inverted `Z` of
  `[k]G` (and of `[d]G` in `p256_public_key`) with `big_mod_pow` after `fp_from_mont` → `big_trim`.
- **Causal chain.** `big_mul_mod` is `big_mul` (loop bounds from the trimmed limb counts) followed by
  `big_mod`, which branches on every bit of `r·d` and of `k^-1·(z + r·d)` as integers. `r`, `z` and `s` are
  public, so the trace of `r·d mod n` gives linear information on `d` directly. The trace of the final
  reduction gives information on `k^-1`, and partial nonce information across signatures is a lattice
  (hidden number problem) attack. The constant-time base-point ladder did not cover these steps.
- **Trigger.** Category ③, as RT-4; it needs many signatures and precise traces, hence P2.
- **Fix.** `p256_sign_es256` uses one `mont_ctx_ct(n)`:
  - `k^-1 = mont_pow_ct(k, n-2)`;
  - `r·d` and `k^-1·sum` through `mont_mul_mod_ct`, and `z + r·d` through `mod_add_ct`, all over fixed
    8-limb operands.

  `p256_affine` converts `Z` with one Montgomery multiplication and inverts it with
  `mont_pow_ct(mont_ctx_ct(p), Z, p-2)`.
- **Evidence.** `ct_ssa_check.py`:
  - **before:** `FAIL p256_sign_es256 calls big_mod_pow`, `FAIL p256_affine calls big_mod, big_mod_pow`;
  - **after:** PASS.
- **Side effects.**
  - Signatures are unchanged: 24 keys are byte-identical to Go RFC 6979, including `d = n - 1`, and the
    RFC 6979 A.2.5 vectors pass.
  - P-256 bench (50 sign + 50 verify) is 91.6 ms median after against 94.4 ms before; the stdout hash is
    identical.
- **Regression tests.** `redteam_v2_p256_rfc6979_and_verify_vs_go`, `redteam_v2_p256_complete_group_law`,
  `redteam_v2_bigint_constant_time_helpers_vs_reference`, `wasm_smoke` line `v2_rt_p256_sig_d_n_minus_1`.

## RT-6 (P2, fixed): unbounded RSA public exponent

- **Where.** `RsaPublicKey::from_components`, `from_spki_der` and `RsaPrivateKey::from_pkcs8_der`
  accepted any odd `3 ≤ e < n`; `rsa_verify_rs256` then runs `big_mod_pow(s, e, n)`, one squaring per bit
  of `e`.
- **Impact.** An attacker who supplies the key, such as a JWK/JWKS, a certificate or an SPKI upload, picks an
  8192-bit `n` and `e ≈ n`. One verification then takes 0.86 s, against 6.6 ms with `e = 65537` on the same
  modulus: about 130 times as long per request, with no signature needed. Category ③.
- **Fix.** `rsa_max_e_bits() = 33` (BoringSSL's `kMaxExponentBits`; Go's own limit is lower) in all three
  constructors. Every real-world exponent (3, 17, 65537, up to `2^33 - 1`) is still accepted.
- **Regression tests.** `redteam_v2_rsa_malformed_keys_and_exponent_cap` checks `2^33+1`, `2^64+1` and `≈n`
  through `from_components`, SPKI and PKCS#8, and that `2^33-1` is accepted. `wasm_smoke` has the line
  `v2_rt_rsa_e_cap`.

## RT-7 (P3, hardened): RSA key fields are writable by importers

The same language limitation as RT-2 applies to the new key types. A downstream probe compiles
`crypto::RsaPublicKey::{ n: pk.n, e: pk.e, size: 1 }`, so the validation in the constructors can be bypassed
by building keys from fields of other keys. Effects:
- Swapping or mixing `p`, `q`, `dp`, `dq` or `qinv` produces a wrong CRT result. The Bellcore check catches
  it, and no faulty signature (which would factor `n`) is released.
- `rsa_crt_private` now rejects a zero-length or even `p`/`q` and `m ≥ n` before any Montgomery set-up.
- A bogus `size` only produces errors.

No API hands out these fields. **Proposal (toolchain):** the same as for RT-2.

## RT-8 (P3, documented): residual timing

The following still have data-dependent behaviour, each with negligible leakage:
- `to_fixed_limbs` copies `min(a.len, k)` limbs. For a secret BigUint that reveals only whether its top
  limb(s) are zero (probability about `2^-32` per value).
- RFC 6979 rejection sampling compares the candidate with `n`. This is inherent to the RFC and
  independent of the accepted nonce.
- The range checks of `d` in `p256_public_key` / `p256_sign_es256` / PKCS#8 parsing, and the PKCS#8 RSA
  consistency checks, run once per key load, not per signature.

### RT-4 — RSA CRT signing timing behavior (P1, fixed)

The audit reported secret-dependent timing in the signing implementation and marked the issue fixed after the constant-time remediation. The archived report indexes the signing verification and regression coverage for the audited revisions.

## RT-9 (P3, informational): what the parsers do not cross-check

- `p256_secret_from_pkcs8_der` checks the optional `[1] publicKey` only for DER shape. It does not compare it
  with `[d]G`; the scalar is what gets used.
- `RsaPrivateKey::from_pkcs8_der` checks every CRT relation but not primality or the balance of `p` and `q`.
  A malformed key can at worst make signing fail the Bellcore check; it cannot release a wrong signature.

Neither is reachable without the private key file itself.

## Reviewed and found sound (no change)

- **X25519.** Clamping, the bit-255 mask in `fe_frombytes`, a 255-step ladder with `fe_cswap_pair`
  (mask-based; release SSA has 0 `jnz`), `a24 = 121665`, all-zero output rejection.
- **HKDF.** RFC 5869 block chaining with a single-byte counter (`n_blocks ≤ 255` is guaranteed by the length
  check), and bounds checked before allocation.
- **ChaCha20.** RFC 8439 quarter rounds. The counter check is `(len-1)/64 ≤ 0xFFFFFFFF - counter` before
  any output. `open` authenticates before it decrypts and returns no partial plaintext.
- **Poly1305.** Donna 26-bit limbs: products stay below `2^63`. The final `h + 5 - 2^130` select is
  mask-based, and the 128-bit `s` addition carries correctly (all boundary cases equal Go).
  `poly1305_update_lengths` is only reached after `pad16`, so the buffer is empty.
- **ASN.1/PEM.** Tags, definite lengths only, minimal long form (`n ≤ 3`, no leading zero, `≥ 128`),
  canonical non-negative INTEGERs, `done()` checks after every SEQUENCE, strict Base64 with zero trailing
  bits, exact PEM labels, a 32 KiB PEM cap.
- **P-256.** Constants `p`, `n`, `b`, `G` were checked against SEC 2. `fp_add`/`fp_sub`/`mont_mul_limbs`
  are branch-free (SSA). The RCB complete formulas were checked by the group-law tests. Verification checks
  `x, y < p`, the curve equation, the range of `r, s`, `O`, and `x mod n`.
- **RSA verification.** Full-block `constant_time_eq` against the single canonical EMSA-PKCS1-v1_5
  encoding, `sig < n`, exact length.
