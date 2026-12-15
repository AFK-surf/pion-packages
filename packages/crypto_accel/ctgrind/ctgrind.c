/* Constant-time regression check for the crypto_accel native kernels under Valgrind memcheck
 * (ctgrind technique): secret inputs are marked undefined with VALGRIND_MAKE_MEM_UNDEFINED, so
 * memcheck reports every conditional branch and every memory address that depends on a secret
 * ("Conditional jump or move depends on uninitialised value(s)", "Use of uninitialised value of
 * size N"). Outputs are declassified (VALGRIND_MAKE_MEM_DEFINED) only to compare them against
 * known answers after the kernel returned. Run through ctgrind/run.sh, which requires 0 errors
 * here and a non-zero exit for each case of negative.c.
 *
 * Covered: X25519 (scalar), X25519 fixed base (scalar), Ed25519 public key and signature (seed,
 * expanded key) on both the radix-2^64 MULX/ADX and the radix-2^51 field code; AES-128/256-GCM
 * key expansion, seal, fused seal, fused open (valid and forged tag), CTR, tag and single block
 * (key, nonce and plaintext secret) at 0..1000-byte lengths; SHA-512, SHA-256 on every kernel
 * the CPU (as Valgrind presents it) has, and HMAC-SHA256 (key and message secret).
 *
 * Declassified on purpose: the AES-GCM tag-comparison mask (see ct_aes.c), public keys,
 * signatures and ciphertexts once produced. Not covered: the VAES/VPCLMULQDQ AES-GCM path
 * (Valgrind cannot execute it) and timing of individual instructions (memcheck sees data flow
 * into branches and addresses, not variable-latency arithmetic). */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <valgrind/memcheck.h>

#define SECRET(p, n) VALGRIND_MAKE_MEM_UNDEFINED((p), (n))
#define PUBLIC(p, n) VALGRIND_MAKE_MEM_DEFINED((p), (n))

/* native/aes_gcm.c (through ct_aes.c) */
int32_t pion_crypto_accel_available(void);
void pion_crypto_accel_expand(uint8_t *schedule, const uint8_t *key, int32_t rounds);
void pion_crypto_accel_tag(const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
                           int32_t aad_len, const uint8_t *buf, int32_t n, uint8_t *out);
void pion_crypto_accel_encrypt_block(const uint8_t *schedule, int32_t rounds, const uint8_t *in, uint8_t *out);
void pion_crypto_accel_ctr(const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, uint8_t *buf, int32_t n);
void pion_crypto_accel_seal(const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
                            int32_t aad_len, uint8_t *buf, int32_t n);
void pion_crypto_accel_seal_fused(const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
                                  int32_t aad_len, uint8_t *buf, int32_t len);
int32_t pion_crypto_accel_open_fused(const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
                                     int32_t aad_len, uint8_t *buf, int32_t len);
int ctg_aes_wide_supported(void);
void ctg_aes_force_wide(int on);

/* native/curve25519.c (through ct_curve.c) */
void pion_crypto_accel_x25519(uint8_t out[32], const uint8_t scalar[32], const uint8_t point[32]);
void pion_crypto_accel_x25519_base(uint8_t out[32], const uint8_t scalar[32]);
void pion_crypto_accel_ed25519_base(uint8_t out[32], const uint8_t scalar[32]);
void pion_crypto_accel_ed25519_sign_expanded(uint8_t sig[64], const uint8_t expanded[64], const uint8_t public_key[32],
                                             const uint8_t *msg, int32_t len);
int32_t pion_crypto_accel_ed25519_verify_msg(const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg,
                                             int32_t len);
int ctg_curve_fe64_supported(void);
void ctg_curve_force_fe64(int on);

/* native/sha512.c, native/sha256.c */
void pion_crypto_accel_sha512(uint8_t out[64], const uint8_t *data, int32_t len);
void pion_crypto_accel_sha256(uint8_t out[32], const uint8_t *data, int32_t len);
void pion_crypto_accel_hmac_sha256(uint8_t out[32], const uint8_t *key, int32_t klen, const uint8_t *data, int32_t len);
void pion_crypto_accel_sha256_init(uint8_t *state);
int32_t pion_crypto_accel_sha256_kernels(void);
int32_t pion_crypto_accel_sha256_blocks_with(uint8_t *state, const uint8_t *p, int32_t blocks, int32_t kernel);

static int failures;
static int checks;

static void unhex(uint8_t *out, const char *hex) {
    for (size_t i = 0; hex[2 * i]; ++i) {
        unsigned v;
        sscanf(hex + 2 * i, "%2x", &v);
        out[i] = (uint8_t)v;
    }
}

/* Every checked output is derived from a secret, so memcheck must still see it as undefined:
 * otherwise the taint was lost on the way (an instruction Valgrind models as producing defined
 * bits) and the 0-error result would be vacuous for that kernel. */
static void require_tainted(const char *what, const uint8_t *p, size_t n) {
    uint8_t vbits[1024 + 16];
    ++checks;
    if (n > sizeof vbits || VALGRIND_GET_VBITS(p, vbits, n) != 1) {
        fprintf(stderr, "ctgrind: cannot read definedness: %s\n", what);
        ++failures;
        return;
    }
    uint8_t any = 0;
    for (size_t i = 0; i < n; ++i) any |= vbits[i];
    if (!any) {
        fprintf(stderr, "ctgrind: secret taint lost (output fully defined): %s\n", what);
        ++failures;
    }
}

/* Compares a declassified copy, so the comparison itself is not reported. */
static void expect(const char *what, const uint8_t *got, const char *hex) {
    uint8_t want[128], copy[128];
    size_t n = strlen(hex) / 2;
    unhex(want, hex);
    require_tainted(what, got, n);
    memcpy(copy, got, n);
    PUBLIC(copy, n);
    ++checks;
    if (memcmp(copy, want, n) != 0) {
        fprintf(stderr, "ctgrind: wrong result: %s\n", what);
        ++failures;
    }
}

/* `taint_a` / `taint_b`: that side is derived from a secret and must still be undefined. */
static void compare(const char *what, const uint8_t *a, const uint8_t *b, size_t n, int taint_a, int taint_b) {
    uint8_t *x = malloc(n + 1), *y = malloc(n + 1);
    if (taint_a && n) require_tainted(what, a, n);
    if (taint_b && n) require_tainted(what, b, n);
    memcpy(x, a, n);
    memcpy(y, b, n);
    PUBLIC(x, n);
    PUBLIC(y, n);
    ++checks;
    if (memcmp(x, y, n) != 0) {
        fprintf(stderr, "ctgrind: mismatch: %s\n", what);
        ++failures;
    }
    free(x);
    free(y);
}

static void expect_same(const char *what, const uint8_t *a, const uint8_t *b, size_t n) {
    compare(what, a, b, n, 1, 1);
}

/* ------------------------------------------------------------------ Curve25519 */

static void check_curve(const char *path) {
    char what[96];
    /* RFC 7748 §5.2 vector 1 and §6.1. */
    uint8_t k[32], u[32], out[32];
    unhex(k, "a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4");
    unhex(u, "e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c");
    SECRET(k, 32);
    pion_crypto_accel_x25519(out, k, u);
    snprintf(what, sizeof what, "x25519 RFC 7748 5.2 (%s)", path);
    expect(what, out, "c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552");

    uint8_t alice[32];
    unhex(alice, "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a");
    SECRET(alice, 32);
    pion_crypto_accel_x25519_base(out, alice);
    snprintf(what, sizeof what, "x25519_base RFC 7748 6.1 (%s)", path);
    expect(what, out, "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a");

    /* Secret scalars with extreme bit patterns (all clamped bits set / clear). */
    static const char *const scalars[] = {
        "0000000000000000000000000000000000000000000000000000000000000000",
        "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff",
        "0100000000000000000000000000000000000000000000000000000000000080",
    };
    for (int i = 0; i < 3; ++i) {
        uint8_t s[32], a[32], b[32];
        unhex(s, scalars[i]);
        SECRET(s, 32);
        pion_crypto_accel_x25519_base(a, s);
        uint8_t nine[32] = {9};
        pion_crypto_accel_x25519(b, s, nine);
        snprintf(what, sizeof what, "x25519_base == x25519(9), scalar %d (%s)", i, path);
        expect_same(what, a, b, 32);
    }

    /* RFC 8032 §7.1 TEST 2: seed -> SHA-512 -> clamp -> [a]B, then sign. */
    uint8_t seed[32], h[64], pk[32], sig[64];
    unhex(seed, "4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb");
    SECRET(seed, 32);
    pion_crypto_accel_sha512(h, seed, 32);
    h[0] &= 248;
    h[31] = (uint8_t)((h[31] & 127) | 64);
    pion_crypto_accel_ed25519_base(pk, h);
    snprintf(what, sizeof what, "ed25519 public key RFC 8032 7.1 test 2 (%s)", path);
    expect(what, pk, "3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c");
    PUBLIC(pk, 32); /* the public key is public */
    uint8_t msg[1] = {0x72};
    pion_crypto_accel_ed25519_sign_expanded(sig, h, pk, msg, 1);
    snprintf(what, sizeof what, "ed25519 signature RFC 8032 7.1 test 2 (%s)", path);
    expect(what, sig,
           "92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da"
           "085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00");
    PUBLIC(sig, 64);
    ++checks;
    if (pion_crypto_accel_ed25519_verify_msg(pk, sig, msg, 1) != 0) {
        fprintf(stderr, "ctgrind: signature does not verify (%s)\n", path);
        ++failures;
    }

    /* A longer secret message (the nonce hash covers secret prefix || message). */
    uint8_t long_msg[1000];
    for (int i = 0; i < 1000; ++i) long_msg[i] = (uint8_t)(i * 7 + 1);
    SECRET(long_msg, sizeof long_msg);
    pion_crypto_accel_ed25519_sign_expanded(sig, h, pk, long_msg, 1000);
    snprintf(what, sizeof what, "ed25519 signature, 1000-byte message (%s)", path);
    require_tainted(what, sig, 64);
    PUBLIC(sig, 64);
    PUBLIC(long_msg, sizeof long_msg);
    ++checks;
    if (pion_crypto_accel_ed25519_verify_msg(pk, sig, long_msg, 1000) != 0) {
        fprintf(stderr, "ctgrind: 1000-byte signature does not verify (%s)\n", path);
        ++failures;
    }
}

/* ------------------------------------------------------------------ AES-GCM */

static const int32_t lengths[] = {0, 15, 16, 31, 64, 127, 128, 256, 1000};
#define NLEN ((int)(sizeof lengths / sizeof lengths[0]))
#define MAXLEN 1000

static void check_aes(int rounds, const char *path) {
    char what[96];
    const int key_len = rounds == 10 ? 16 : 32;
    uint8_t key[32], nonce[12], aad[20], schedule[15 * 16 + 8 * 16];
    for (int i = 0; i < 32; ++i) key[i] = (uint8_t)(0xa5 ^ (i * 29));
    for (int i = 0; i < 12; ++i) nonce[i] = (uint8_t)(0x3c + i);
    for (int i = 0; i < 20; ++i) aad[i] = (uint8_t)(i * 3);
    SECRET(key, sizeof key);
    pion_crypto_accel_expand(schedule, key, rounds);

    for (int li = 0; li < NLEN; ++li) {
        const int32_t n = lengths[li];
        static uint8_t pt[MAXLEN], a[MAXLEN + 16], b[MAXLEN + 16], c[MAXLEN + 16];
        for (int i = 0; i < n; ++i) pt[i] = (uint8_t)(i * 13 + 5);
        SECRET(pt, n);
        SECRET(nonce, sizeof nonce);

        /* Two-pass seal and fused seal agree. */
        memcpy(a, pt, n);
        pion_crypto_accel_seal(schedule, rounds, nonce, aad, (int32_t)sizeof aad, a, n);
        memcpy(b, pt, n);
        pion_crypto_accel_seal_fused(schedule, rounds, nonce, aad, (int32_t)sizeof aad, b, n);
        snprintf(what, sizeof what, "AES-%d-GCM seal == seal_fused, %d B (%s)", key_len * 8, n, path);
        expect_same(what, a, b, (size_t)n + 16);

        /* Tag alone and CTR alone. */
        uint8_t t[16];
        pion_crypto_accel_tag(schedule, rounds, nonce, aad, (int32_t)sizeof aad, a, n, t);
        snprintf(what, sizeof what, "AES-%d-GCM tag, %d B (%s)", key_len * 8, n, path);
        expect_same(what, t, a + n, 16);
        memcpy(c, pt, n);
        pion_crypto_accel_ctr(schedule, rounds, nonce, c, n);
        snprintf(what, sizeof what, "AES-%d CTR, %d B (%s)", key_len * 8, n, path);
        expect_same(what, c, a, (size_t)n);

        /* Open: the ciphertext and the nonce arrive in the clear; the key stays secret. Valid
         * tag, then a forged one (the buffer must come back unchanged). */
        PUBLIC(a, (size_t)n + 16);
        PUBLIC(nonce, sizeof nonce);
        memcpy(c, a, (size_t)n + 16);
        int32_t ok = pion_crypto_accel_open_fused(schedule, rounds, nonce, aad, (int32_t)sizeof aad, c, n + 16);
        PUBLIC(&ok, sizeof ok);
        ++checks;
        if (ok != 1) {
            fprintf(stderr, "ctgrind: AES-%d-GCM open rejected a valid tag, %d B (%s)\n", key_len * 8, n, path);
            ++failures;
        }
        snprintf(what, sizeof what, "AES-%d-GCM open round trip, %d B (%s)", key_len * 8, n, path);
        expect_same(what, c, pt, (size_t)n);
        memcpy(c, a, (size_t)n + 16);
        c[n + 15] ^= 1;
        ok = pion_crypto_accel_open_fused(schedule, rounds, nonce, aad, (int32_t)sizeof aad, c, n + 16);
        PUBLIC(&ok, sizeof ok);
        ++checks;
        if (ok != 0) {
            fprintf(stderr, "ctgrind: AES-%d-GCM open accepted a forged tag, %d B (%s)\n", key_len * 8, n, path);
            ++failures;
        }
        c[n + 15] ^= 1;
        /* CTR applied twice: still tainted by the key for n > 0, the bare public tag for n = 0;
         * `a` is the declassified ciphertext. */
        snprintf(what, sizeof what, "AES-%d-GCM forged open leaves ciphertext, %d B (%s)", key_len * 8, n, path);
        compare(what, c, a, (size_t)n + 16, n > 0, 0);
    }

    /* One block (QUIC header protection) with a secret input block. */
    uint8_t in[16] = {0}, out[16];
    SECRET(in, 16);
    pion_crypto_accel_encrypt_block(schedule, rounds, in, out);
    snprintf(what, sizeof what, "AES-%d single block (%s)", key_len * 8, path);
    require_tainted(what, out, 16);
    PUBLIC(out, 16);
}

/* FIPS 197 C.1 / C.3 known answers for the key schedule and one block. */
static void check_aes_kat(void) {
    uint8_t key[32], in[16], out[16], schedule[15 * 16 + 8 * 16];
    unhex(key, "000102030405060708090a0b0c0d0e0f");
    unhex(in, "00112233445566778899aabbccddeeff");
    SECRET(key, 16);
    pion_crypto_accel_expand(schedule, key, 10);
    pion_crypto_accel_encrypt_block(schedule, 10, in, out);
    expect("AES-128 FIPS 197 C.1", out, "69c4e0d86a7b0430d8cdb78070b4c55a");
    unhex(key, "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f");
    SECRET(key, 32);
    pion_crypto_accel_expand(schedule, key, 14);
    pion_crypto_accel_encrypt_block(schedule, 14, in, out);
    expect("AES-256 FIPS 197 C.3", out, "8ea2b7ca516745bfeafc49904b496089");
}

/* ------------------------------------------------------------------ SHA-2 */

static void check_sha(void) {
    uint8_t msg[3] = {'a', 'b', 'c'}, out[64];
    SECRET(msg, 3);
    pion_crypto_accel_sha512(out, msg, 3);
    expect("SHA-512 abc", out,
           "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a"
           "2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f");
    pion_crypto_accel_sha256(out, msg, 3);
    expect("SHA-256 abc", out, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");

    /* RFC 4231 test case 2 with a secret key and message. */
    uint8_t key[4] = {'J', 'e', 'f', 'e'};
    const char *text = "what do ya want for nothing?";
    uint8_t data[28];
    memcpy(data, text, 28);
    SECRET(key, 4);
    SECRET(data, 28);
    pion_crypto_accel_hmac_sha256(out, key, 4, data, 28);
    expect("HMAC-SHA256 RFC 4231 case 2", out, "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843");

    /* Every SHA-256 block kernel on secret blocks. */
    int32_t kernels = pion_crypto_accel_sha256_kernels();
    uint8_t blocks[4 * 64], ref[32] = {0};
    for (int i = 0; i < (int)sizeof blocks; ++i) blocks[i] = (uint8_t)(i * 11 + 3);
    int first = 1;
    for (int kernel = 0; kernel < 31; ++kernel) {
        if (!((kernels >> kernel) & 1)) continue;
        uint8_t state[32];
        pion_crypto_accel_sha256_init(state);
        SECRET(blocks, sizeof blocks);
        if (!pion_crypto_accel_sha256_blocks_with(state, blocks, 4, kernel)) continue;
        printf("ctgrind: SHA-256 kernel %d covered\n", kernel);
        if (first) {
            char what[64];
            snprintf(what, sizeof what, "SHA-256 kernel %d", kernel);
            require_tainted(what, state, 32);
            memcpy(ref, state, 32);
            first = 0;
        } else {
            char what[64];
            snprintf(what, sizeof what, "SHA-256 kernel %d", kernel);
            expect_same(what, state, ref, 32);
        }
    }
}

/* `ctgrind probe` (natively) prints what the host CPU has; `ctgrind check <fe64>` (under
 * Valgrind) runs the checks. Valgrind's synthetic CPUID hides ADX, but its decoder executes
 * MULX/ADCX/ADOX, so the fe64 path is pinned from the host's answer. It has no VAES/VPCLMULQDQ
 * on YMM registers (SIGILL), so the 256-bit AES-GCM path runs only if Valgrind reports it. */
int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "probe") == 0) {
        printf("%d\n", ctg_curve_fe64_supported());
        return 0;
    }
    if (argc != 3 || strcmp(argv[1], "check") != 0) {
        fprintf(stderr, "usage: ctgrind probe | ctgrind check <host-fe64 0|1>\n");
        return 2;
    }
    if (!RUNNING_ON_VALGRIND) {
        fprintf(stderr, "ctgrind: not running under Valgrind; run ctgrind/run.sh\n");
        return 2;
    }

    if (strcmp(argv[2], "1") == 0) {
        ctg_curve_force_fe64(1);
        check_curve("fe64 MULX/ADX");
        printf("ctgrind: Curve25519 fe64 (MULX/ADX) covered\n");
    } else {
        printf("ctgrind: Curve25519 fe64 NOT covered (host CPU has no BMI2+ADX)\n");
    }
    ctg_curve_force_fe64(0);
    check_curve("fe51");
    printf("ctgrind: Curve25519 fe51 covered\n");

    if (pion_crypto_accel_available() == 1) {
        check_aes_kat();
        ctg_aes_force_wide(0);
        check_aes(10, "AES-NI 128-bit");
        check_aes(14, "AES-NI 128-bit");
        printf("ctgrind: AES-GCM AES-NI/PCLMUL 128-bit path covered\n");
        if (ctg_aes_wide_supported()) {
            ctg_aes_force_wide(1);
            check_aes(10, "VAES 256-bit");
            check_aes(14, "VAES 256-bit");
            printf("ctgrind: AES-GCM VAES/VPCLMULQDQ path covered\n");
        } else {
            printf("ctgrind: AES-GCM VAES/VPCLMULQDQ path NOT covered (not offered under Valgrind)\n");
        }
    } else {
        fprintf(stderr, "ctgrind: AES-NI/PCLMUL not available under Valgrind\n");
        ++failures;
    }

    check_sha();

    printf("ctgrind: %d known-answer checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
