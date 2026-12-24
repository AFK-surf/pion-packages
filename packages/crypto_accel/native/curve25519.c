/* Curve25519 / Edwards25519 kernels for crypto_accel: radix-2^51 field arithmetic with
 * 64x64->128-bit multiplies, the RFC 7748 X25519 Montgomery ladder, a constant-time
 * fixed-base comb with signed radix-16 digits (ref10 layout) and a variable-time
 * double-scalar multiplication for Ed25519 verification (width-5 NAF of k against the
 * multiples of -A, or width-7 for a prepared key; width-8 NAF of S against a static table).
 * On x86-64 with BMI2 and ADX the same algorithms run on radix-2^64 elements (MULX / ADCX /
 * ADOX), with the same results and result codes.
 *
 * Scalars modulo L use signed 21-bit limbs (the ref10 layout) with constant-time folding.
 *
 * Stateless: every function works on caller-provided buffers. Secret-dependent work
 * (ladder, fixed-base comb, scalar reduction) uses no secret-dependent branches or
 * memory indices. Only `pion_crypto_accel_ed25519_verify` is variable time, and it
 * handles public values only. SHA-512 comes from sha512.c, so a signature or a
 * verification is one call. */
#include <stdint.h>
#include <string.h>

#if defined(__SIZEOF_INT128__)

typedef unsigned __int128 u128;
typedef uint64_t fe51[5];

typedef struct {
    fe51 yplusx, yminusx, xy2d;
} ge_precomp;

typedef struct {
    fe51 X, Y, Z;
} ge_p2;

typedef struct {
    fe51 X, Y, Z, T;
} ge_p3;

typedef struct {
    fe51 X, Y, Z, T;
} ge_p1p1;

typedef struct {
    fe51 YplusX, YminusX, Z, T2d;
} ge_cached;

#include "ed25519_tables.h"

#define MASK51 0x7ffffffffffffULL

/* Inlining the multiply and square into the ladder and group formulas saves about a
 * third of the scalar multiplication time. */
#if defined(__GNUC__) || defined(__clang__)
#define FE_INLINE inline __attribute__((always_inline))
#else
#define FE_INLINE inline
#endif

/* Erase secrets through a volatile function pointer: the compiler cannot drop the call as a
 * dead store and memset clears in words, not bytes. */
static void *(*const volatile wipe_memset)(void *, int, size_t) = memset;

static void wipe(void *p, size_t n) {
    wipe_memset(p, 0, n);
}

static inline uint64_t load64_le(const uint8_t *p) {
    uint64_t r = 0;
    for (int i = 7; i >= 0; --i) {
        r = (r << 8) | p[i];
    }
    return r;
}

static inline void store64_le(uint8_t *p, uint64_t v) {
    for (int i = 0; i < 8; ++i) {
        p[i] = (uint8_t)(v >> (8 * i));
    }
}

static inline void fe_copy(fe51 h, const fe51 f) {
    for (int i = 0; i < 5; ++i) h[i] = f[i];
}

static inline void fe_0(fe51 h) {
    for (int i = 0; i < 5; ++i) h[i] = 0;
}

static inline void fe_1(fe51 h) {
    h[0] = 1;
    for (int i = 1; i < 5; ++i) h[i] = 0;
}

static void fe_frombytes(fe51 h, const uint8_t s[32]) {
    h[0] = load64_le(s) & MASK51;
    h[1] = (load64_le(s + 6) >> 3) & MASK51;
    h[2] = (load64_le(s + 12) >> 6) & MASK51;
    h[3] = (load64_le(s + 19) >> 1) & MASK51;
    h[4] = (load64_le(s + 24) >> 12) & MASK51;
}

/* Weak reduction: limbs < 2^51 + 2^13 afterwards. */
static inline void fe_carry(fe51 h) {
    uint64_t c;
    c = h[0] >> 51; h[0] &= MASK51; h[1] += c;
    c = h[1] >> 51; h[1] &= MASK51; h[2] += c;
    c = h[2] >> 51; h[2] &= MASK51; h[3] += c;
    c = h[3] >> 51; h[3] &= MASK51; h[4] += c;
    c = h[4] >> 51; h[4] &= MASK51; h[0] += 19 * c;
}

static void fe_tobytes(uint8_t s[32], const fe51 f) {
    uint64_t t[5];
    fe_copy(t, f);
    fe_carry(t);
    fe_carry(t);
    /* t < 2^255 + 2^13; q = 1 exactly when t >= p. */
    uint64_t q = (t[0] + 19) >> 51;
    q = (t[1] + q) >> 51;
    q = (t[2] + q) >> 51;
    q = (t[3] + q) >> 51;
    q = (t[4] + q) >> 51;
    t[0] += 19 * q;
    uint64_t c;
    c = t[0] >> 51; t[0] &= MASK51; t[1] += c;
    c = t[1] >> 51; t[1] &= MASK51; t[2] += c;
    c = t[2] >> 51; t[2] &= MASK51; t[3] += c;
    c = t[3] >> 51; t[3] &= MASK51; t[4] += c;
    t[4] &= MASK51;
    store64_le(s, t[0] | (t[1] << 51));
    store64_le(s + 8, (t[1] >> 13) | (t[2] << 38));
    store64_le(s + 16, (t[2] >> 26) | (t[3] << 25));
    store64_le(s + 24, (t[3] >> 39) | (t[4] << 12));
}

static inline void fe_add(fe51 h, const fe51 f, const fe51 g) {
    for (int i = 0; i < 5; ++i) h[i] = f[i] + g[i];
}

/* h = f - g + 4p, then weakly reduced. Inputs below 2^53. */
static inline void fe_sub(fe51 h, const fe51 f, const fe51 g) {
    h[0] = f[0] + 0x1fffffffffffb4ULL - g[0];
    h[1] = f[1] + 0x1ffffffffffffcULL - g[1];
    h[2] = f[2] + 0x1ffffffffffffcULL - g[2];
    h[3] = f[3] + 0x1ffffffffffffcULL - g[3];
    h[4] = f[4] + 0x1ffffffffffffcULL - g[4];
    fe_carry(h);
}

/* h = f - g + 4p without the carry: limbs below 2^51 + 2^13 (every fe_mul / fe_sq / fe_carry
 * output) give limbs below 2^53.33, and fe_mul, fe_sq and fe_mul_small accept those: their
 * 128-bit column sums stay below 2^114 and the carry folded back as 19 c below 2^63. Only for
 * results that go straight into a multiplication (never into another fe_sub). */
static inline void fe_sub_nc(fe51 h, const fe51 f, const fe51 g) {
    h[0] = f[0] + 0x1fffffffffffb4ULL - g[0];
    h[1] = f[1] + 0x1ffffffffffffcULL - g[1];
    h[2] = f[2] + 0x1ffffffffffffcULL - g[2];
    h[3] = f[3] + 0x1ffffffffffffcULL - g[3];
    h[4] = f[4] + 0x1ffffffffffffcULL - g[4];
}

static inline void fe_neg(fe51 h, const fe51 f) {
    fe51 zero = {0, 0, 0, 0, 0};
    fe_sub(h, zero, f);
}

static FE_INLINE void fe_mul(fe51 h, const fe51 f, const fe51 g) {
    uint64_t f0 = f[0], f1 = f[1], f2 = f[2], f3 = f[3], f4 = f[4];
    uint64_t g0 = g[0], g1 = g[1], g2 = g[2], g3 = g[3], g4 = g[4];
    uint64_t g1_19 = 19 * g1, g2_19 = 19 * g2, g3_19 = 19 * g3, g4_19 = 19 * g4;
    u128 t0 = (u128)f0 * g0 + (u128)f1 * g4_19 + (u128)f2 * g3_19 + (u128)f3 * g2_19 + (u128)f4 * g1_19;
    u128 t1 = (u128)f0 * g1 + (u128)f1 * g0 + (u128)f2 * g4_19 + (u128)f3 * g3_19 + (u128)f4 * g2_19;
    u128 t2 = (u128)f0 * g2 + (u128)f1 * g1 + (u128)f2 * g0 + (u128)f3 * g4_19 + (u128)f4 * g3_19;
    u128 t3 = (u128)f0 * g3 + (u128)f1 * g2 + (u128)f2 * g1 + (u128)f3 * g0 + (u128)f4 * g4_19;
    u128 t4 = (u128)f0 * g4 + (u128)f1 * g3 + (u128)f2 * g2 + (u128)f3 * g1 + (u128)f4 * g0;
    uint64_t r0, r1, r2, r3, r4, c;
    r0 = (uint64_t)t0 & MASK51; t1 += (uint64_t)(t0 >> 51);
    r1 = (uint64_t)t1 & MASK51; t2 += (uint64_t)(t1 >> 51);
    r2 = (uint64_t)t2 & MASK51; t3 += (uint64_t)(t2 >> 51);
    r3 = (uint64_t)t3 & MASK51; t4 += (uint64_t)(t3 >> 51);
    r4 = (uint64_t)t4 & MASK51; c = (uint64_t)(t4 >> 51);
    r0 += 19 * c;
    c = r0 >> 51; r0 &= MASK51; r1 += c;
    h[0] = r0; h[1] = r1; h[2] = r2; h[3] = r3; h[4] = r4;
}

static FE_INLINE void fe_sq(fe51 h, const fe51 f) {
    uint64_t f0 = f[0], f1 = f[1], f2 = f[2], f3 = f[3], f4 = f[4];
    uint64_t d0 = 2 * f0, d1 = 2 * f1, d2 = 38 * f2, d419 = 19 * f4, d4 = 2 * d419;
    u128 t0 = (u128)f0 * f0 + (u128)d4 * f1 + (u128)d2 * f3;
    u128 t1 = (u128)d0 * f1 + (u128)d4 * f2 + (u128)f3 * (19 * f3);
    u128 t2 = (u128)d0 * f2 + (u128)f1 * f1 + (u128)d4 * f3;
    u128 t3 = (u128)d0 * f3 + (u128)d1 * f2 + (u128)f4 * d419;
    u128 t4 = (u128)d0 * f4 + (u128)d1 * f3 + (u128)f2 * f2;
    uint64_t r0, r1, r2, r3, r4, c;
    r0 = (uint64_t)t0 & MASK51; t1 += (uint64_t)(t0 >> 51);
    r1 = (uint64_t)t1 & MASK51; t2 += (uint64_t)(t1 >> 51);
    r2 = (uint64_t)t2 & MASK51; t3 += (uint64_t)(t2 >> 51);
    r3 = (uint64_t)t3 & MASK51; t4 += (uint64_t)(t3 >> 51);
    r4 = (uint64_t)t4 & MASK51; c = (uint64_t)(t4 >> 51);
    r0 += 19 * c;
    c = r0 >> 51; r0 &= MASK51; r1 += c;
    h[0] = r0; h[1] = r1; h[2] = r2; h[3] = r3; h[4] = r4;
}

static void fe_sqn(fe51 h, const fe51 f, int n) {
    fe_sq(h, f);
    while (--n > 0) fe_sq(h, h);
}

static void fe_mul_small(fe51 h, const fe51 f, uint64_t k) {
    u128 t;
    uint64_t c = 0;
    for (int i = 0; i < 5; ++i) {
        t = (u128)f[i] * k + c;
        h[i] = (uint64_t)t & MASK51;
        c = (uint64_t)(t >> 51);
    }
    h[0] += 19 * c;
    c = h[0] >> 51; h[0] &= MASK51; h[1] += c;
}

/* z^(2^250 - 1) in `t250`, z^11 in `z11`. */
static void fe_pow_core(fe51 t250, fe51 z11, const fe51 z) {
    fe51 t0, t1, t2, z9;
    fe_sq(t0, z);              /* z^2 */
    fe_sqn(t1, t0, 2);         /* z^8 */
    fe_mul(z9, t1, z);         /* z^9 */
    fe_mul(z11, z9, t0);       /* z^11 */
    fe_sq(t0, z11);            /* z^22 */
    fe_mul(t0, t0, z9);        /* z^(2^5 - 1) */
    fe_sqn(t1, t0, 5);
    fe_mul(t0, t1, t0);        /* 2^10 - 1 */
    fe_sqn(t1, t0, 10);
    fe_mul(t1, t1, t0);        /* 2^20 - 1 */
    fe_sqn(t2, t1, 20);
    fe_mul(t1, t2, t1);        /* 2^40 - 1 */
    fe_sqn(t1, t1, 10);
    fe_mul(t0, t1, t0);        /* 2^50 - 1 */
    fe_sqn(t1, t0, 50);
    fe_mul(t1, t1, t0);        /* 2^100 - 1 */
    fe_sqn(t2, t1, 100);
    fe_mul(t1, t2, t1);        /* 2^200 - 1 */
    fe_sqn(t1, t1, 50);
    fe_mul(t250, t1, t0);      /* 2^250 - 1 */
}

static void fe_invert(fe51 out, const fe51 z) {
    fe51 t, z11;
    fe_pow_core(t, z11, z);
    fe_sqn(t, t, 5);
    fe_mul(out, t, z11);       /* 2^255 - 21 = p - 2 */
}

static void fe_pow22523(fe51 out, const fe51 z) {
    fe51 t, z11;
    fe_pow_core(t, z11, z);
    fe_sqn(t, t, 2);
    fe_mul(out, t, z);         /* 2^252 - 3 */
}

static int fe_isnegative(const fe51 f) {
    uint8_t s[32];
    fe_tobytes(s, f);
    return s[0] & 1;
}

static int fe_iszero(const fe51 f) {
    uint8_t s[32];
    fe_tobytes(s, f);
    uint8_t acc = 0;
    for (int i = 0; i < 32; ++i) acc |= s[i];
    return acc == 0;
}

static inline void fe_cswap(fe51 f, fe51 g, uint64_t b) {
    uint64_t mask = 0 - b;
    for (int i = 0; i < 5; ++i) {
        uint64_t x = mask & (f[i] ^ g[i]);
        f[i] ^= x;
        g[i] ^= x;
    }
}

static inline void fe_cmov(fe51 f, const fe51 g, uint64_t b) {
    uint64_t mask = 0 - b;
    for (int i = 0; i < 5; ++i) f[i] ^= mask & (f[i] ^ g[i]);
}

/* ---------------------------------------------------------------- X25519 */

/* GCC-style inline asm and target attributes: GCC, Clang and clang-cl only (not cl.exe). */
#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#define HAVE_FE64 1
static int use_fe64(void);
static void x25519_fe64(uint8_t out[32], const uint8_t k[32], const uint8_t point[32]);
static void x25519_base_fe64(uint8_t out[32], const uint8_t k[32]);
static void ed25519_base_fe64(uint8_t out[32], const uint8_t scalar[32]);
#endif

/* RFC 7748 §5 ladder state, one block so a single call erases it. */
typedef struct {
    fe51 x1, x2, z2, x3, z3, a, aa, b, bb, e, c, d, da, cb, t;
} Ladder51;

static void x25519_fe51(uint8_t out[32], const uint8_t k[32], const uint8_t point[32]) {
    Ladder51 L;
    fe_frombytes(L.x1, point);
    fe_1(L.x2);
    fe_0(L.z2);
    fe_copy(L.x3, L.x1);
    fe_1(L.z3);
    uint64_t swap = 0;
    for (int pos = 254; pos >= 0; --pos) {
        uint64_t bit = (k[pos >> 3] >> (pos & 7)) & 1;
        swap ^= bit;
        fe_cswap(L.x2, L.x3, swap);
        fe_cswap(L.z2, L.z3, swap);
        swap = bit;
        /* Every difference below feeds only a multiplication or squaring: no carry. */
        fe_add(L.a, L.x2, L.z2);
        fe_sq(L.aa, L.a);
        fe_sub_nc(L.b, L.x2, L.z2);
        fe_sq(L.bb, L.b);
        fe_sub_nc(L.e, L.aa, L.bb);
        fe_add(L.c, L.x3, L.z3);
        fe_sub_nc(L.d, L.x3, L.z3);
        fe_mul(L.da, L.d, L.a);
        fe_mul(L.cb, L.c, L.b);
        fe_add(L.t, L.da, L.cb);
        fe_sq(L.x3, L.t);
        fe_sub_nc(L.t, L.da, L.cb);
        fe_sq(L.t, L.t);
        fe_mul(L.z3, L.x1, L.t);
        fe_mul(L.x2, L.aa, L.bb);
        fe_mul_small(L.t, L.e, 121665);
        fe_add(L.t, L.aa, L.t);
        fe_mul(L.z2, L.e, L.t);
    }
    fe_cswap(L.x2, L.x3, swap);
    fe_cswap(L.z2, L.z3, swap);
    fe_invert(L.z2, L.z2);
    fe_mul(L.x2, L.x2, L.z2);
    fe_tobytes(out, L.x2);
    wipe(&L, sizeof L);
}

/* RFC 7748 §5 ladder; `scalar` is clamped here, bit 255 of `point` is ignored. Runs the
 * radix-2^64 MULX/ADX field arithmetic when the CPU has BMI2 and ADX. */
void pion_crypto_accel_x25519(uint8_t out[32], const uint8_t scalar[32], const uint8_t point[32]) {
    uint8_t k[32];
    memcpy(k, scalar, 32);
    k[0] &= 248;
    k[31] = (uint8_t)((k[31] & 127) | 64);
#if defined(HAVE_FE64)
    if (use_fe64()) {
        x25519_fe64(out, k, point);
    } else
#endif
    {
        x25519_fe51(out, k, point);
    }
    wipe(k, sizeof k);
}

/* ------------------------------------------------------- Edwards25519 group */

static void ge_p3_0(ge_p3 *h) {
    fe_0(h->X);
    fe_1(h->Y);
    fe_1(h->Z);
    fe_0(h->T);
}

static void ge_p1p1_to_p2(ge_p2 *r, const ge_p1p1 *p) {
    fe_mul(r->X, p->X, p->T);
    fe_mul(r->Y, p->Y, p->Z);
    fe_mul(r->Z, p->Z, p->T);
}

static void ge_p1p1_to_p3(ge_p3 *r, const ge_p1p1 *p) {
    fe_mul(r->X, p->X, p->T);
    fe_mul(r->Y, p->Y, p->Z);
    fe_mul(r->Z, p->Z, p->T);
    fe_mul(r->T, p->X, p->Y);
}

static void ge_p3_to_p2(ge_p2 *r, const ge_p3 *p) {
    fe_copy(r->X, p->X);
    fe_copy(r->Y, p->Y);
    fe_copy(r->Z, p->Z);
}

static void ge_p3_to_cached(ge_cached *r, const ge_p3 *p) {
    fe_add(r->YplusX, p->Y, p->X);
    fe_sub(r->YminusX, p->Y, p->X);
    fe_copy(r->Z, p->Z);
    fe_mul(r->T2d, p->T, ed_d2);
}

static void ge_p2_dbl(ge_p1p1 *r, const ge_p2 *p) {
    fe51 t0;
    fe_sq(r->X, p->X);
    fe_sq(r->Z, p->Y);
    fe_sq(r->T, p->Z);
    fe_add(r->T, r->T, r->T);
    fe_add(r->Y, p->X, p->Y);
    fe_sq(t0, r->Y);
    fe_add(r->Y, r->Z, r->X);
    fe_sub(r->Z, r->Z, r->X);
    fe_sub(r->X, t0, r->Y);
    fe_sub(r->T, r->T, r->Z);
}

static void ge_p3_dbl(ge_p1p1 *r, const ge_p3 *p) {
    ge_p2 q;
    ge_p3_to_p2(&q, p);
    ge_p2_dbl(r, &q);
}

static void ge_add(ge_p1p1 *r, const ge_p3 *p, const ge_cached *q) {
    fe51 t0;
    fe_add(r->X, p->Y, p->X);
    fe_sub(r->Y, p->Y, p->X);
    fe_mul(r->Z, r->X, q->YplusX);
    fe_mul(r->Y, r->Y, q->YminusX);
    fe_mul(r->T, q->T2d, p->T);
    fe_mul(r->X, p->Z, q->Z);
    fe_add(t0, r->X, r->X);
    fe_sub(r->X, r->Z, r->Y);
    fe_add(r->Y, r->Z, r->Y);
    fe_add(r->Z, t0, r->T);
    fe_sub(r->T, t0, r->T);
}

static void ge_sub(ge_p1p1 *r, const ge_p3 *p, const ge_cached *q) {
    fe51 t0;
    fe_add(r->X, p->Y, p->X);
    fe_sub(r->Y, p->Y, p->X);
    fe_mul(r->Z, r->X, q->YminusX);
    fe_mul(r->Y, r->Y, q->YplusX);
    fe_mul(r->T, q->T2d, p->T);
    fe_mul(r->X, p->Z, q->Z);
    fe_add(t0, r->X, r->X);
    fe_sub(r->X, r->Z, r->Y);
    fe_add(r->Y, r->Z, r->Y);
    fe_sub(r->Z, t0, r->T);
    fe_add(r->T, t0, r->T);
}

static void ge_madd(ge_p1p1 *r, const ge_p3 *p, const ge_precomp *q) {
    fe51 t0;
    fe_add(r->X, p->Y, p->X);
    fe_sub(r->Y, p->Y, p->X);
    fe_mul(r->Z, r->X, q->yplusx);
    fe_mul(r->Y, r->Y, q->yminusx);
    fe_mul(r->T, q->xy2d, p->T);
    fe_add(t0, p->Z, p->Z);
    fe_sub(r->X, r->Z, r->Y);
    fe_add(r->Y, r->Z, r->Y);
    fe_add(r->Z, t0, r->T);
    fe_sub(r->T, t0, r->T);
}

static void ge_msub(ge_p1p1 *r, const ge_p3 *p, const ge_precomp *q) {
    fe51 t0;
    fe_add(r->X, p->Y, p->X);
    fe_sub(r->Y, p->Y, p->X);
    fe_mul(r->Z, r->X, q->yminusx);
    fe_mul(r->Y, r->Y, q->yplusx);
    fe_mul(r->T, q->xy2d, p->T);
    fe_add(t0, p->Z, p->Z);
    fe_sub(r->X, r->Z, r->Y);
    fe_add(r->Y, r->Z, r->Y);
    fe_sub(r->Z, t0, r->T);
    fe_add(r->T, t0, r->T);
}

static void ge_tobytes(uint8_t s[32], const fe51 X, const fe51 Y, const fe51 Z) {
    fe51 recip, x, y;
    fe_invert(recip, Z);
    fe_mul(x, X, recip);
    fe_mul(y, Y, recip);
    fe_tobytes(s, y);
    s[31] ^= (uint8_t)(fe_isnegative(x) << 7);
}

/* Constant-time equality of two signed digits in [-8, 8] (as unsigned bytes). */
static inline uint64_t ct_equal(uint8_t b, uint8_t c) {
    uint32_t x = (uint32_t)(b ^ c);
    x -= 1;
    return (uint64_t)(x >> 31);
}

static inline uint64_t ct_negative(int8_t b) {
    return (uint64_t)((uint64_t)(int64_t)b >> 63);
}

static void precomp_cmov(ge_precomp *t, const ge_precomp *u, uint64_t b) {
    fe_cmov(t->yplusx, u->yplusx, b);
    fe_cmov(t->yminusx, u->yminusx, b);
    fe_cmov(t->xy2d, u->xy2d, b);
}

static void precomp_select(ge_precomp *t, int pos, int8_t b) {
    ge_precomp minust;
    uint64_t bnegative = ct_negative(b);
    uint8_t babs = (uint8_t)(b - (int8_t)(((0 - bnegative) & (uint64_t)(uint8_t)b) << 1));
    fe_1(t->yplusx);
    fe_1(t->yminusx);
    fe_0(t->xy2d);
    for (int j = 0; j < 8; ++j) {
        precomp_cmov(t, &ed_base[pos][j], ct_equal(babs, (uint8_t)(j + 1)));
    }
    fe_copy(minust.yplusx, t->yminusx);
    fe_copy(minust.yminusx, t->yplusx);
    fe_neg(minust.xy2d, t->xy2d);
    precomp_cmov(t, &minust, bnegative);
}

/* h = a * B for a 32-byte little-endian scalar with a[31] <= 127. Constant time. */
static void ge_scalarmult_base(ge_p3 *h, const uint8_t a[32]) {
    int8_t e[64];
    for (int i = 0; i < 32; ++i) {
        e[2 * i] = (int8_t)(a[i] & 15);
        e[2 * i + 1] = (int8_t)((a[i] >> 4) & 15);
    }
    int8_t carry = 0;
    for (int i = 0; i < 63; ++i) {
        e[i] = (int8_t)(e[i] + carry);
        carry = (int8_t)((e[i] + 8) >> 4);
        e[i] = (int8_t)(e[i] - (carry << 4));
    }
    e[63] = (int8_t)(e[63] + carry);
    ge_p1p1 r;
    ge_p2 s;
    ge_precomp t;
    ge_p3_0(h);
    for (int i = 1; i < 64; i += 2) {
        precomp_select(&t, i / 2, e[i]);
        ge_madd(&r, h, &t);
        ge_p1p1_to_p3(h, &r);
    }
    ge_p3_dbl(&r, h);
    ge_p1p1_to_p2(&s, &r);
    ge_p2_dbl(&r, &s);
    ge_p1p1_to_p2(&s, &r);
    ge_p2_dbl(&r, &s);
    ge_p1p1_to_p2(&s, &r);
    ge_p2_dbl(&r, &s);
    ge_p1p1_to_p3(h, &r);
    for (int i = 0; i < 64; i += 2) {
        precomp_select(&t, i / 2, e[i]);
        ge_madd(&r, h, &t);
        ge_p1p1_to_p3(h, &r);
    }
    wipe(e, sizeof e);
    wipe(&t, sizeof t);
    wipe(&r, sizeof r);
    wipe(&s, sizeof s);
}

/* Compressed a * B. */
void pion_crypto_accel_ed25519_base(uint8_t out[32], const uint8_t scalar[32]) {
#if defined(HAVE_FE64)
    if (use_fe64()) {
        ed25519_base_fe64(out, scalar);
        return;
    }
#endif
    ge_p3 h;
    ge_scalarmult_base(&h, scalar);
    ge_tobytes(out, h.X, h.Y, h.Z);
    wipe(&h, sizeof h);
}

/* X25519 public key through the Edwards fixed-base comb: u = (Z + Y) / (Z - Y). */
void pion_crypto_accel_x25519_base(uint8_t out[32], const uint8_t scalar[32]) {
    uint8_t k[32];
    memcpy(k, scalar, 32);
    k[0] &= 248;
    k[31] = (uint8_t)((k[31] & 127) | 64);
#if defined(HAVE_FE64)
    if (use_fe64()) {
        x25519_base_fe64(out, k);
        wipe(k, sizeof k);
        return;
    }
#endif
    ge_p3 h;
    ge_scalarmult_base(&h, k);
    fe51 n, d;
    fe_add(n, h.Z, h.Y);
    fe_sub(d, h.Z, h.Y);
    fe_invert(d, d);
    fe_mul(n, n, d);
    fe_tobytes(out, n);
    wipe(k, sizeof k);
    wipe(&h, sizeof h);
    wipe(n, sizeof n);
    wipe(d, sizeof d);
}

/* ------------------------------------------------------- scalars mod L */

static const int64_t ed_l[32] = {
    0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10,
};

/* Scalar arithmetic modulo L = 2^252 + 27742317777372353535851937790883648493 on signed
 * 21-bit limbs (the ref10 layout): 2^252 = sum sc_fold[k] 2^(21k) mod L. Constant time. */
static const int64_t sc_fold[6] = {666643, 470296, 654183, -997805, 136657, -683901};

/* bits [start, start + n) of a little-endian string of len bytes, n <= 29 */
static int64_t sc_bits(const uint8_t *p, size_t len, unsigned start, unsigned n) {
    uint64_t v = 0;
    unsigned byte = start / 8;
    for (unsigned i = 0; i < 5 && byte + i < len; ++i) v |= (uint64_t)p[byte + i] << (8 * i);
    return (int64_t)((v >> (start % 8)) & ((1ULL << n) - 1));
}

static void sc_fold_limb(int64_t *s, int i) {
    for (int k = 0; k < 6; ++k) s[i - 12 + k] += s[i] * sc_fold[k];
    s[i] = 0;
}

/* Centered carry from limb i to i + 1: s[i] in [-2^20, 2^20). */
static void sc_carry_c(int64_t *s, int i) {
    int64_t c = (s[i] + ((int64_t)1 << 20)) >> 21;
    s[i + 1] += c;
    s[i] -= c * ((int64_t)1 << 21);
}

/* Floor carry: s[i] in [0, 2^21). */
static void sc_carry_f(int64_t *s, int i) {
    int64_t c = s[i] >> 21;
    s[i + 1] += c;
    s[i] -= c * ((int64_t)1 << 21);
}

/* 24 limbs (limbs 0..22 below ~2^55 in magnitude) -> canonical 32 bytes. */
static void sc_reduce_limbs(uint8_t out[32], int64_t s[25]) {
    for (int i = 0; i < 23; ++i) sc_carry_c(s, i);
    s[24] = 0;
    for (int i = 23; i >= 18; --i) sc_fold_limb(s, i);
    for (int i = 6; i < 17; ++i) sc_carry_c(s, i);
    for (int i = 17; i >= 12; --i) sc_fold_limb(s, i);
    for (int i = 0; i < 12; ++i) sc_carry_c(s, i);
    sc_fold_limb(s, 12);
    for (int i = 0; i < 12; ++i) sc_carry_f(s, i);
    sc_fold_limb(s, 12);
    for (int i = 0; i < 11; ++i) sc_carry_f(s, i);
    for (int b = 0; b < 32; ++b) {
        unsigned bit = 8u * (unsigned)b;
        unsigned i = bit / 21, sh = bit % 21;
        uint64_t v = (uint64_t)s[i] >> sh;
        if (i + 1 < 12) v |= (uint64_t)s[i + 1] << (21 - sh);
        out[b] = (uint8_t)v;
    }
}

/* out = h mod L for a 64-byte little-endian h. */
static void sc_reduce64_fast(uint8_t out[32], const uint8_t h[64]) {
    int64_t s[25];
    for (int i = 0; i < 23; ++i) s[i] = sc_bits(h, 64, 21u * (unsigned)i, 21);
    s[23] = sc_bits(h, 64, 483, 29);
    sc_reduce_limbs(out, s);
    wipe(s, sizeof s);
}

/* out = (a b + c) mod L for 32-byte little-endian a, b, c (each below 2^256). */
static void sc_muladd_fast(uint8_t out[32], const uint8_t a[32], const uint8_t b[32], const uint8_t c[32]) {
    int64_t A[12], B[12], s[25];
    for (int i = 0; i < 11; ++i) {
        A[i] = sc_bits(a, 32, 21u * (unsigned)i, 21);
        B[i] = sc_bits(b, 32, 21u * (unsigned)i, 21);
        s[i] = sc_bits(c, 32, 21u * (unsigned)i, 21);
    }
    A[11] = sc_bits(a, 32, 231, 25);
    B[11] = sc_bits(b, 32, 231, 25);
    s[11] = sc_bits(c, 32, 231, 25);
    for (int i = 12; i < 25; ++i) s[i] = 0;
    for (int i = 0; i < 12; ++i) {
        for (int j = 0; j < 12; ++j) s[i + j] += A[i] * B[j];
    }
    sc_reduce_limbs(out, s);
    wipe(A, sizeof A);
    wipe(B, sizeof B);
    wipe(s, sizeof s);
}

static void sc_reduce64(uint8_t r[32], const uint8_t h[64]) {
    sc_reduce64_fast(r, h);
}

/* RFC 8032 §5.1.6 steps 2–3: r = SHA-512(prefix || M) mod L, R = [r]B. */
void pion_crypto_accel_ed25519_nonce(uint8_t big_r[32], uint8_t r[32], const uint8_t digest[64]) {
    sc_reduce64(r, digest);
    pion_crypto_accel_ed25519_base(big_r, r);
}

/* RFC 8032 §5.1.6 steps 4–5: S = (r + (k mod L) * a) mod L. */
void pion_crypto_accel_ed25519_scalar(uint8_t s[32], const uint8_t k_digest[64], const uint8_t a[32], const uint8_t r[32]) {
    uint8_t k[32];
    sc_reduce64(k, k_digest);
    sc_muladd_fast(s, k, a, r);
    wipe(k, sizeof k);
}

/* ------------------------------------------------- Ed25519 verification */

/* Strict decoding with the rules of the portable `ge_frombytes_strict`:
 * 0 ok, 1 non-canonical, 2 not on the curve, 3 small order. */
static int ge_frombytes_strict(ge_p3 *h, const uint8_t s[32]) {
    /* y < p */
    int canonical = 0;
    if ((s[31] & 0x7f) != 0x7f) canonical = 1;
    for (int i = 1; i < 31 && !canonical; ++i) {
        if (s[i] != 0xff) canonical = 1;
    }
    if (!canonical && s[0] < 0xed) canonical = 1;
    if (!canonical) return 1;
    fe51 u, v, v3, vxx, check;
    fe_frombytes(h->Y, s);
    fe_1(h->Z);
    fe_sq(u, h->Y);
    fe_mul(v, u, ed_d);
    fe_sub(u, u, h->Z);        /* y^2 - 1 */
    fe_add(v, v, h->Z);        /* d y^2 + 1 */
    fe_sq(v3, v);
    fe_mul(v3, v3, v);         /* v^3 */
    fe_sq(h->X, v3);
    fe_mul(h->X, h->X, v);
    fe_mul(h->X, h->X, u);     /* u v^7 */
    fe_pow22523(h->X, h->X);
    fe_mul(h->X, h->X, v3);
    fe_mul(h->X, h->X, u);     /* u v^3 (u v^7)^((p-5)/8) */
    fe_sq(vxx, h->X);
    fe_mul(vxx, vxx, v);
    fe_sub(check, vxx, u);
    if (!fe_iszero(check)) {
        fe_add(check, vxx, u);
        if (!fe_iszero(check)) return 2;
        fe_mul(h->X, h->X, ed_sqrtm1);
    }
    int sign = s[31] >> 7;
    if (fe_iszero(h->X)) {
        if (sign) return 1;
    } else if (fe_isnegative(h->X) != sign) {
        fe_neg(h->X, h->X);
    }
    fe_mul(h->T, h->X, h->Y);
    /* [8]P == identity? */
    ge_p1p1 r;
    ge_p2 q;
    ge_p3_dbl(&r, h);
    ge_p1p1_to_p2(&q, &r);
    ge_p2_dbl(&r, &q);
    ge_p1p1_to_p2(&q, &r);
    ge_p2_dbl(&r, &q);
    ge_p1p1_to_p2(&q, &r);
    fe51 yz;
    fe_sub(yz, q.Y, q.Z);
    if (fe_iszero(q.X) && fe_iszero(yz)) return 3;
    return 0;
}

/* Width-w non-adjacent form of a scalar below 2^255 (curve25519-dalek's
 * `non_adjacent_form`): naf[i] is zero or odd with |naf[i]| < 2^(w-1), and nonzero digits
 * are at least w apart. Variable time: public scalars only. */
static void wnaf(int8_t naf[256], const uint8_t s[32], int w) {
    uint64_t x[5];
    for (int i = 0; i < 4; ++i) x[i] = load64_le(s + 8 * i);
    x[4] = 0;
    memset(naf, 0, 256);
    const uint64_t width = (uint64_t)1 << w, mask = width - 1;
    uint64_t carry = 0;
    int pos = 0;
    while (pos < 256) {
        int idx = pos / 64, bit = pos % 64;
        uint64_t buf = bit < 64 - w ? x[idx] >> bit : (x[idx] >> bit) | (x[idx + 1] << (64 - bit));
        uint64_t window = carry + (buf & mask);
        if ((window & 1) == 0) {
            pos += 1;
            continue;
        }
        if (window < width / 2) {
            carry = 0;
            naf[pos] = (int8_t)window;
        } else {
            carry = 1;
            naf[pos] = (int8_t)((int64_t)window - (int64_t)width);
        }
        pos += w;
    }
}

/* Width of the NAF of k against the cached multiples of -A: 8 odd multiples per call, 32 for
 * a prepared verifying key (built once). */
#define ED_AW_CALL 5
#define ED_AW_KEY 7

/* Ai[i] = (2i + 1) * P for i < n. */
static void ge_odd_multiples(ge_cached *Ai, int n, const ge_p3 *P) {
    ge_p1p1 t;
    ge_p3 u, P2;
    ge_p3_to_cached(&Ai[0], P);
    ge_p3_dbl(&t, P);
    ge_p1p1_to_p3(&P2, &t);
    for (int i = 0; i + 1 < n; ++i) {
        ge_add(&t, &P2, &Ai[i]);
        ge_p1p1_to_p3(&u, &t);
        ge_p3_to_cached(&Ai[i + 1], &u);
    }
}

/* r = k * P + s * B with P given by its odd multiples Ai (width aw) and B by ed_bi8
 * (width 8). Variable time; public inputs only. */
static void ge_double_scalarmult_vartime(ge_p2 *r, const uint8_t k[32], const ge_cached *Ai, int aw, const uint8_t s[32]) {
    int8_t knaf[256], snaf[256];
    ge_p1p1 t;
    ge_p3 u;
    wnaf(knaf, k, aw);
    wnaf(snaf, s, 8);
    fe_0(r->X);
    fe_1(r->Y);
    fe_1(r->Z);
    int i = 255;
    while (i >= 0 && !knaf[i] && !snaf[i]) --i;
    for (; i >= 0; --i) {
        ge_p2_dbl(&t, r);
        if (knaf[i] > 0) {
            ge_p1p1_to_p3(&u, &t);
            ge_add(&t, &u, &Ai[knaf[i] / 2]);
        } else if (knaf[i] < 0) {
            ge_p1p1_to_p3(&u, &t);
            ge_sub(&t, &u, &Ai[(-knaf[i]) / 2]);
        }
        if (snaf[i] > 0) {
            ge_p1p1_to_p3(&u, &t);
            ge_madd(&t, &u, &ed_bi8[snaf[i] / 2]);
        } else if (snaf[i] < 0) {
            ge_p1p1_to_p3(&u, &t);
            ge_msub(&t, &u, &ed_bi8[(-snaf[i]) / 2]);
        }
        ge_p1p1_to_p2(r, &t);
    }
}

/* Whether the little-endian scalar s is below L (public). */
static int sc_is_canonical(const uint8_t s[32]) {
    for (int i = 31; i >= 0; --i) {
        if (s[i] != (uint8_t)ed_l[i]) return s[i] < (uint8_t)ed_l[i];
    }
    return 0;
}

void pion_crypto_accel_sha512_3(uint8_t out[64], const uint8_t *a, size_t alen, const uint8_t *b, size_t blen,
                                const uint8_t *c, size_t clen);

#if defined(HAVE_FE64)
static int ed64_verify_digest(const uint8_t public_key[32], const uint8_t sig_r[32], const uint8_t k_digest[64], const uint8_t s[32]);
static int ed64_verify_msg(const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, size_t n);
static int ed64_vk_prepare(uint8_t *vk, const uint8_t public_key[32]);
static int ed64_vk_verify(const uint8_t *vk, const uint8_t sig[64], const uint8_t k[32]);
#endif

/* [S]B == R + [k]A with -A given by its odd multiples: 0 or the strict-decoding / mismatch code
 * of R. `s` canonical, `k` reduced. */
static int ed_verify_core(const ge_cached *negA, int aw, const uint8_t sig_r[32], const uint8_t k[32], const uint8_t s[32]) {
    ge_p3 R;
    int rc = ge_frombytes_strict(&R, sig_r);
    if (rc != 0) return rc;
    ge_p2 check;
    ge_double_scalarmult_vartime(&check, k, negA, aw, s);
    /* Projective comparison with R (Z = 1): X == R.x * Z and Y == R.y * Z. */
    fe51 t, d;
    fe_mul(t, R.X, check.Z);
    fe_sub(d, check.X, t);
    if (!fe_iszero(d)) return 4;
    fe_mul(t, R.Y, check.Z);
    fe_sub(d, check.Y, t);
    if (!fe_iszero(d)) return 4;
    return 0;
}

/* Strict RFC 8032 check of [S]B == R + [k]A with k = SHA-512(R || A || M) mod L.
 * `s` must already be canonical (< L). Returns 0 when the signature verifies,
 * 1 for a non-canonical point, 2 for an off-curve point, 3 for a small-order point
 * and 4 for a mismatch. */
int32_t pion_crypto_accel_ed25519_verify(const uint8_t public_key[32], const uint8_t sig_r[32], const uint8_t k_digest[64], const uint8_t s[32]) {
#if defined(HAVE_FE64)
    if (use_fe64()) return ed64_verify_digest(public_key, sig_r, k_digest, s);
#endif
    ge_p3 A;
    int rc = ge_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    uint8_t k[32];
    sc_reduce64(k, k_digest);
    fe_neg(A.X, A.X);
    fe_neg(A.T, A.T);
    ge_cached negA[1 << (ED_AW_CALL - 2)];
    ge_odd_multiples(negA, 1 << (ED_AW_CALL - 2), &A);
    return ed_verify_core(negA, ED_AW_CALL, sig_r, k, s);
}

/* The whole strict verification of a 64-byte signature over msg[0..len): S canonical (code 5
 * otherwise), A and R strictly decoded, k = SHA-512(R || A || M) mod L, [S]B == R + [k]A. */
int32_t pion_crypto_accel_ed25519_verify_msg(const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, int32_t len) {
    if (!public_key || !sig || len < 0 || (len > 0 && !msg)) return 4;
    if (!sc_is_canonical(sig + 32)) return 5;
#if defined(HAVE_FE64)
    if (use_fe64()) return ed64_verify_msg(public_key, sig, msg, len > 0 ? (size_t)len : 0);
#endif
    ge_p3 A;
    int rc = ge_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    uint8_t digest[64], k[32];
    pion_crypto_accel_sha512_3(digest, sig, 32, public_key, 32, msg, len > 0 ? (size_t)len : 0);
    sc_reduce64(k, digest);
    fe_neg(A.X, A.X);
    fe_neg(A.T, A.T);
    ge_cached negA[1 << (ED_AW_CALL - 2)];
    ge_odd_multiples(negA, 1 << (ED_AW_CALL - 2), &A);
    return ed_verify_core(negA, ED_AW_CALL, sig, k, sig + 32);
}

/* A prepared verifying key: the odd multiples of -A for a width-7 NAF (32 cached points). */
#define ED_VK_POINTS (1 << (ED_AW_KEY - 2))

int32_t pion_crypto_accel_ed25519_vk_size(void) {
    return (int32_t)(ED_VK_POINTS * sizeof(ge_cached));
}

/* Decode the public key strictly (codes 1-3 as verification) and fill `vk`
 * (pion_crypto_accel_ed25519_vk_size() bytes). */
int32_t pion_crypto_accel_ed25519_vk_prepare(uint8_t *vk, const uint8_t public_key[32]) {
    if (!vk || !public_key) return 2;
#if defined(HAVE_FE64)
    if (use_fe64()) return ed64_vk_prepare(vk, public_key);
#endif
    ge_p3 A;
    int rc = ge_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    fe_neg(A.X, A.X);
    fe_neg(A.T, A.T);
    ge_cached negA[ED_VK_POINTS];
    ge_odd_multiples(negA, ED_VK_POINTS, &A);
    memcpy(vk, negA, sizeof negA);
    return 0;
}

/* `pion_crypto_accel_ed25519_verify_msg` for a key prepared by `vk_prepare` from `public_key`. */
int32_t pion_crypto_accel_ed25519_vk_verify(const uint8_t *vk, const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, int32_t len) {
    if (!vk || !public_key || !sig || len < 0 || (len > 0 && !msg)) return 4;
    if (!sc_is_canonical(sig + 32)) return 5;
    uint8_t digest[64], k[32];
    pion_crypto_accel_sha512_3(digest, sig, 32, public_key, 32, msg, len > 0 ? (size_t)len : 0);
    sc_reduce64(k, digest);
#if defined(HAVE_FE64)
    if (use_fe64()) return ed64_vk_verify(vk, sig, k);
#endif
    ge_cached negA[ED_VK_POINTS];
    memcpy(negA, vk, sizeof negA);
    return ed_verify_core(negA, ED_AW_KEY, sig, k, sig + 32);
}

/* RFC 8032 §5.1.6 signature with an expanded key (clamped scalar a = expanded[0..32), prefix
 * = expanded[32..64)) and its public key: r = SHA-512(prefix || M) mod L, R = [r]B,
 * S = (r + SHA-512(R || A || M) a) mod L. */
void pion_crypto_accel_ed25519_sign_expanded(uint8_t sig[64], const uint8_t expanded[64], const uint8_t public_key[32], const uint8_t *msg, int32_t len) {
    if (!sig) return;
    if (!expanded || !public_key || (len > 0 && !msg)) {
        wipe(sig, 64);
        return;
    }
    size_t n = len > 0 ? (size_t)len : 0;
    uint8_t digest[64], r[32];
    pion_crypto_accel_sha512_3(digest, expanded + 32, 32, msg, n, NULL, 0);
    pion_crypto_accel_ed25519_nonce(sig, r, digest);
    pion_crypto_accel_sha512_3(digest, sig, 32, public_key, 32, msg, n);
    pion_crypto_accel_ed25519_scalar(sig + 32, digest, expanded, r);
    wipe(digest, sizeof digest);
    wipe(r, sizeof r);
}

/* ------------------------------------------- radix-2^64 field arithmetic (x86-64) */

#if defined(HAVE_FE64)
/* Field elements as four 64-bit limbs, any value below 2^256 standing for its residue modulo
 * p = 2^255 - 19. Multiplication and squaring are MULX products summed on two independent carry
 * chains (ADCX on CF, ADOX on OF) and folded with 2^256 = 38: 16 and 10 multiplications against
 * 25 and 15 for radix 2^51. Constant time: straight-line code without secret branches or
 * indices. Used only when CPUID reports BMI2 (MULX) and ADX (ADCX / ADOX).
 *
 * The X25519 ladder and the Edwards operations (fixed-base comb, strict point decoding, the
 * double-scalar multiplication of verification, prepared keys) run on these elements, with their
 * own radix-2^64 tables (ed25519_tables64.h) so that nothing is converted on use. Additions and
 * subtractions are register-only asm without a memory clobber, so the compiler keeps their limbs
 * in registers; squaring doubles the cross products on CF while adding the diagonal on OF, and
 * runs of squarings keep the limbs in registers (fe64_sqn). Other CPUs run the radix-2^51 code
 * above unchanged. */
#if defined(_MSC_VER)
#include <intrin.h>
#else
#include <cpuid.h>
#include <immintrin.h>
#endif

#if defined(__GNUC__) || defined(__clang__)
#define FE64_TARGET __attribute__((target("bmi2,adx")))
#else
#define FE64_TARGET
#endif
#define FE64_INLINE inline __attribute__((always_inline))
#define FE64_NOINLINE __attribute__((noinline))

/* Process-wide CPU feature cache: relaxed atomics (every racing writer stores the same value). */
#if defined(__GNUC__) || defined(__clang__)
static int32_t fe64_cached = -1;
#define FE64_LOAD() __atomic_load_n(&fe64_cached, __ATOMIC_RELAXED)
#define FE64_STORE(v) __atomic_store_n(&fe64_cached, (v), __ATOMIC_RELAXED)
#else
static volatile int32_t fe64_cached = -1;
#define FE64_LOAD() (fe64_cached)
#define FE64_STORE(v) (fe64_cached = (v))
#endif

/* CPUID leaf 7 subleaf 0: EBX bit 8 is BMI2, bit 19 is ADX. */
static int cpu_has_fe64(void) {
#if defined(_MSC_VER)
    int regs[4];
    __cpuid(regs, 0);
    if (regs[0] < 7) return 0;
    __cpuidex(regs, 7, 0);
    const unsigned ebx = (unsigned)regs[1];
#else
    unsigned eax, ebx, ecx, edx;
    if (__get_cpuid_max(0, 0) < 7) return 0;
    __cpuid_count(7, 0, eax, ebx, ecx, edx);
    (void)eax; (void)ecx; (void)edx;
#endif
    return ((ebx >> 8) & 1) && ((ebx >> 19) & 1);
}

/* CPUID can trap to the hypervisor in a VM, so detect once per process. */
static int use_fe64(void) {
    int32_t v = FE64_LOAD();
    if (v < 0) {
        v = cpu_has_fe64() ? 1 : 0;
        FE64_STORE(v);
    }
    return v;
}

typedef uint64_t fe64[4];

static const uint64_t fe64_zero = 0;

/* h = f * g modulo 2^255 - 19 with h < 2^256 (not canonical); h may alias f or g (every
 * input limb is read before h is written). Rows of MULX products accumulate on two carry
 * chains (ADCX on CF, ADOX on OF); the high half is folded with 2^256 = 38. */
static FE64_INLINE FE64_TARGET void fe64_mul(fe64 h, const fe64 f, const fe64 g) {
    __asm__ volatile(
        /* row 0: t0..t4 = r8..r12 */
        "movq 0(%[f]), %%rdx\n\t"
        "mulxq 0(%[g]), %%r8, %%r9\n\t"
        "mulxq 8(%[g]), %%rax, %%r10\n\t"
        "addq %%rax, %%r9\n\t"
        "mulxq 16(%[g]), %%rax, %%r11\n\t"
        "adcq %%rax, %%r10\n\t"
        "mulxq 24(%[g]), %%rax, %%r12\n\t"
        "adcq %%rax, %%r11\n\t"
        "adcq $0, %%r12\n\t"
        "movq %%r8, %%r13\n\t"
        /* row 1: t1..t4 = r9..r12, t5 = r8 */
        "movq 8(%[f]), %%rdx\n\t"
        "xorl %%eax, %%eax\n\t"
        "mulxq 0(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r9\n\t"
        "adcxq %%rbx, %%r10\n\t"
        "mulxq 8(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%rbx, %%r11\n\t"
        "mulxq 16(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%rbx, %%r12\n\t"
        "mulxq 24(%[g]), %%rax, %%r8\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %[zero], %%r8\n\t"
        "adoxq %[zero], %%r8\n\t"
        "movq %%r9, %%r14\n\t"
        /* row 2: t2..t5 = r10, r11, r12, r8; t6 = r9 */
        "movq 16(%[f]), %%rdx\n\t"
        "xorl %%eax, %%eax\n\t"
        "mulxq 0(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%rbx, %%r11\n\t"
        "mulxq 8(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%rbx, %%r12\n\t"
        "mulxq 16(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%rbx, %%r8\n\t"
        "mulxq 24(%[g]), %%rax, %%r9\n\t"
        "adoxq %%rax, %%r8\n\t"
        "adcxq %[zero], %%r9\n\t"
        "adoxq %[zero], %%r9\n\t"
        "movq %%r10, %%rcx\n\t"
        /* row 3: t3..t6 = r11, r12, r8, r9; t7 = r10 */
        "movq 24(%[f]), %%rdx\n\t"
        "xorl %%eax, %%eax\n\t"
        "mulxq 0(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%rbx, %%r12\n\t"
        "mulxq 8(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%rbx, %%r8\n\t"
        "mulxq 16(%[g]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r8\n\t"
        "adcxq %%rbx, %%r9\n\t"
        "mulxq 24(%[g]), %%rax, %%r10\n\t"
        "adoxq %%rax, %%r9\n\t"
        "adcxq %[zero], %%r10\n\t"
        "adoxq %[zero], %%r10\n\t"
        /* low t0..t3 = r13, r14, rcx, r11; high t4..t7 = r12, r8, r9, r10 */
        "movl $38, %%edx\n\t"
        "xorl %%eax, %%eax\n\t"
        "mulxq %%r12, %%rax, %%r12\n\t"
        "adoxq %%rax, %%r13\n\t"
        "adcxq %%r12, %%r14\n\t"
        "mulxq %%r8, %%rax, %%r8\n\t"
        "adoxq %%rax, %%r14\n\t"
        "adcxq %%r8, %%rcx\n\t"
        "mulxq %%r9, %%rax, %%r9\n\t"
        "adoxq %%rax, %%rcx\n\t"
        "adcxq %%r9, %%r11\n\t"
        "mulxq %%r10, %%rax, %%r10\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %[zero], %%r10\n\t"
        "adoxq %[zero], %%r10\n\t"
        "imulq $38, %%r10, %%rax\n\t"
        "addq %%rax, %%r13\n\t"
        "adcq $0, %%r14\n\t"
        "adcq $0, %%rcx\n\t"
        "adcq $0, %%r11\n\t"
        "sbbq %%rax, %%rax\n\t"
        "andq $38, %%rax\n\t"
        "addq %%rax, %%r13\n\t"
        "movq %%r13, 0(%[h])\n\t"
        "movq %%r14, 8(%[h])\n\t"
        "movq %%rcx, 16(%[h])\n\t"
        "movq %%r11, 24(%[h])\n\t"
        :
        : [h] "r"(h), [f] "r"(f), [g] "r"(g), [zero] "m"(fe64_zero)
        : "rax", "rbx", "rcx", "rdx", "r8", "r9", "r10", "r11", "r12", "r13", "r14", "cc", "memory");
}

/* h = f^2 (10 multiplications). */
static FE64_INLINE FE64_TARGET void fe64_sq(fe64 h, const fe64 f) {
    __asm__ volatile(
        /* off-diagonal: a0 * (a1, a2, a3) -> s1..s4 = r9..r12 */
        "movq 0(%[f]), %%rdx\n\t"
        "mulxq 8(%[f]), %%r9, %%r10\n\t"
        "mulxq 16(%[f]), %%rax, %%r11\n\t"
        "addq %%rax, %%r10\n\t"
        "mulxq 24(%[f]), %%rax, %%r12\n\t"
        "adcq %%rax, %%r11\n\t"
        "adcq $0, %%r12\n\t"
        /* a1 * (a2, a3) at s3..s5 (s5 = r13) */
        "movq 8(%[f]), %%rdx\n\t"
        "xorl %%ecx, %%ecx\n\t"
        "mulxq 16(%[f]), %%rax, %%rbx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%rbx, %%r12\n\t"
        "mulxq 24(%[f]), %%rax, %%r13\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%rcx, %%r13\n\t"
        "adoxq %%rcx, %%r13\n\t"
        /* a2 * a3 at s5..s6 (s6 = r14) */
        "movq 16(%[f]), %%rdx\n\t"
        "mulxq 24(%[f]), %%rax, %%r14\n\t"
        "addq %%rax, %%r13\n\t"
        "adcq $0, %%r14\n\t"
        /* double s1..s6 on CF (ADCX) while adding the diagonal squares on OF (ADOX): s0 = r8,
         * s7 = rcx. MOV and MULX leave the flags alone. */
        "xorl %%ecx, %%ecx\n\t"
        "movq 0(%[f]), %%rdx\n\t"
        "mulxq %%rdx, %%r8, %%rax\n\t"
        "adcxq %%r9, %%r9\n\t"
        "adoxq %%rax, %%r9\n\t"
        "movq 8(%[f]), %%rdx\n\t"
        "mulxq %%rdx, %%rax, %%rbx\n\t"
        "adcxq %%r10, %%r10\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%r11, %%r11\n\t"
        "adoxq %%rbx, %%r11\n\t"
        "movq 16(%[f]), %%rdx\n\t"
        "mulxq %%rdx, %%rax, %%rbx\n\t"
        "adcxq %%r12, %%r12\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%r13, %%r13\n\t"
        "adoxq %%rbx, %%r13\n\t"
        "movq 24(%[f]), %%rdx\n\t"
        "mulxq %%rdx, %%rax, %%rbx\n\t"
        "adcxq %%r14, %%r14\n\t"
        "adoxq %%rax, %%r14\n\t"
        "adcxq %%rcx, %%rcx\n\t"
        "adoxq %%rbx, %%rcx\n\t"
        /* low r8..r11, high r12, r13, r14, rcx: fold 2^256 = 38 */
        "movl $38, %%edx\n\t"
        "xorl %%ebx, %%ebx\n\t"
        "mulxq %%r12, %%rax, %%r12\n\t"
        "adoxq %%rax, %%r8\n\t"
        "adcxq %%r12, %%r9\n\t"
        "mulxq %%r13, %%rax, %%r13\n\t"
        "adoxq %%rax, %%r9\n\t"
        "adcxq %%r13, %%r10\n\t"
        "mulxq %%r14, %%rax, %%r14\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%r14, %%r11\n\t"
        "mulxq %%rcx, %%rax, %%rcx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%rbx, %%rcx\n\t"
        "adoxq %%rbx, %%rcx\n\t"
        "imulq $38, %%rcx, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "adcq %%rbx, %%r9\n\t"
        "adcq %%rbx, %%r10\n\t"
        "adcq %%rbx, %%r11\n\t"
        "sbbq %%rax, %%rax\n\t"
        "andq $38, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "movq %%r8, 0(%[h])\n\t"
        "movq %%r9, 8(%[h])\n\t"
        "movq %%r10, 16(%[h])\n\t"
        "movq %%r11, 24(%[h])\n\t"
        :
        : [h] "r"(h), [f] "r"(f)
        : "rax", "rbx", "rcx", "rdx", "r8", "r9", "r10", "r11", "r12", "r13", "r14", "cc", "memory");
}

/* h = f + g and h = f - g modulo 2^255 - 19 with h < 2^256: a carry (borrow) out of bit 256
 * is folded back as 38, and once more into the low limb in case the first fold carries
 * (borrows) again (the low limb is then below 38, or at least 2^64 - 38). Register-only
 * inline asm without a "memory" clobber, so the compiler keeps the limbs in registers between
 * operations. */
static FE64_INLINE FE64_TARGET void fe64_add(fe64 h, const fe64 f, const fe64 g) {
    uint64_t r0 = f[0], r1 = f[1], r2 = f[2], r3 = f[3], k;
    __asm__(
        "addq %[g0], %[r0]\n\t"
        "adcq %[g1], %[r1]\n\t"
        "adcq %[g2], %[r2]\n\t"
        "adcq %[g3], %[r3]\n\t"
        "sbbq %[k], %[k]\n\t"
        "andq $38, %[k]\n\t"
        "addq %[k], %[r0]\n\t"
        "adcq $0, %[r1]\n\t"
        "adcq $0, %[r2]\n\t"
        "adcq $0, %[r3]\n\t"
        "sbbq %[k], %[k]\n\t"
        "andq $38, %[k]\n\t"
        "addq %[k], %[r0]\n\t"
        : [r0] "+&r"(r0), [r1] "+&r"(r1), [r2] "+&r"(r2), [r3] "+&r"(r3), [k] "=&r"(k)
        : [g0] "rm"(g[0]), [g1] "rm"(g[1]), [g2] "rm"(g[2]), [g3] "rm"(g[3])
        : "cc");
    h[0] = r0; h[1] = r1; h[2] = r2; h[3] = r3;
}

static FE64_INLINE FE64_TARGET void fe64_sub(fe64 h, const fe64 f, const fe64 g) {
    uint64_t r0 = f[0], r1 = f[1], r2 = f[2], r3 = f[3], k;
    __asm__(
        "subq %[g0], %[r0]\n\t"
        "sbbq %[g1], %[r1]\n\t"
        "sbbq %[g2], %[r2]\n\t"
        "sbbq %[g3], %[r3]\n\t"
        "sbbq %[k], %[k]\n\t"
        "andq $38, %[k]\n\t"
        "subq %[k], %[r0]\n\t"
        "sbbq $0, %[r1]\n\t"
        "sbbq $0, %[r2]\n\t"
        "sbbq $0, %[r3]\n\t"
        "sbbq %[k], %[k]\n\t"
        "andq $38, %[k]\n\t"
        "subq %[k], %[r0]\n\t"
        : [r0] "+&r"(r0), [r1] "+&r"(r1), [r2] "+&r"(r2), [r3] "+&r"(r3), [k] "=&r"(k)
        : [g0] "rm"(g[0]), [g1] "rm"(g[1]), [g2] "rm"(g[2]), [g3] "rm"(g[3])
        : "cc");
    h[0] = r0; h[1] = r1; h[2] = r2; h[3] = r3;
}

/* h = g + f * k for k < 2^32 (the a24 step of the ladder): one carry chain for the product,
 * one for the addition and a single fold of the bits above 2^256 (below 2^34) as 38. */
static FE64_INLINE FE64_TARGET void fe64_mul_small_add(fe64 h, const fe64 f, uint64_t k, const fe64 g) {
    __asm__ volatile(
        "movq %[k], %%rdx\n\t"
        "mulxq 0(%[f]), %%r8, %%rcx\n\t"
        "mulxq 8(%[f]), %%r9, %%rax\n\t"
        "addq %%rcx, %%r9\n\t"
        "mulxq 16(%[f]), %%r10, %%rcx\n\t"
        "adcq %%rax, %%r10\n\t"
        "mulxq 24(%[f]), %%r11, %%rax\n\t"
        "adcq %%rcx, %%r11\n\t"
        "adcq $0, %%rax\n\t"
        "addq 0(%[g]), %%r8\n\t"
        "adcq 8(%[g]), %%r9\n\t"
        "adcq 16(%[g]), %%r10\n\t"
        "adcq 24(%[g]), %%r11\n\t"
        "adcq $0, %%rax\n\t"
        "imulq $38, %%rax, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "adcq $0, %%r9\n\t"
        "adcq $0, %%r10\n\t"
        "adcq $0, %%r11\n\t"
        "sbbq %%rax, %%rax\n\t"
        "andq $38, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "movq %%r8, 0(%[h])\n\t"
        "movq %%r9, 8(%[h])\n\t"
        "movq %%r10, 16(%[h])\n\t"
        "movq %%r11, 24(%[h])\n\t"
        :
        : [h] "r"(h), [f] "r"(f), [k] "r"(k), [g] "r"(g)
        : "rax", "rcx", "rdx", "r8", "r9", "r10", "r11", "cc", "memory");
}

static FE64_TARGET void fe64_frombytes(fe64 h, const uint8_t s[32]) {
    for (int i = 0; i < 4; ++i) h[i] = load64_le(s + 8 * i);
    h[3] &= 0x7fffffffffffffffULL;
}

static FE64_TARGET void fe64_tobytes(uint8_t s[32], const fe64 f) {
    unsigned long long t0 = f[0], t1 = f[1], t2 = f[2], t3 = f[3], u0, u1, u2, u3;
    /* Fold bit 255 (2^255 = 19): t < 2^255 + 19 afterwards. */
    uint64_t top = t3 >> 63;
    t3 &= 0x7fffffffffffffffULL;
    unsigned char c = _addcarry_u64(0, t0, 19 * top, &t0);
    c = _addcarry_u64(c, t1, 0, &t1);
    c = _addcarry_u64(c, t2, 0, &t2);
    (void)_addcarry_u64(c, t3, 0, &t3);
    /* t >= p exactly when t + 19 >= 2^255; then the result is t + 19 - 2^255. */
    c = _addcarry_u64(0, t0, 19, &u0);
    c = _addcarry_u64(c, t1, 0, &u1);
    c = _addcarry_u64(c, t2, 0, &u2);
    (void)_addcarry_u64(c, t3, 0, &u3);
    uint64_t m = (uint64_t)0 - (u3 >> 63);
    __asm__("" : "+r"(m)); /* keep the select a mask, not a CMOV on a secret bit */
    u3 &= 0x7fffffffffffffffULL;
    store64_le(s, (t0 & ~m) | (u0 & m));
    store64_le(s + 8, (t1 & ~m) | (u1 & m));
    store64_le(s + 16, (t2 & ~m) | (u2 & m));
    store64_le(s + 24, (t3 & ~m) | (u3 & m));
}

static FE64_INLINE FE64_TARGET void fe64_cswap(fe64 f, fe64 g, uint64_t b) {
    uint64_t mask = 0 - b;
    /* opaque to the optimizer, which would otherwise select on the secret bit (CMOV) */
    __asm__("" : "+r"(mask));
    for (int i = 0; i < 4; ++i) {
        uint64_t x = mask & (f[i] ^ g[i]);
        f[i] ^= x;
        g[i] ^= x;
    }
}

/* (a0, a1, a2, a3) = (a0, a1, a2, a3)^2: fe64_sq on limbs held in registers, so that a run of
 * squarings passes each result to the next without a store and a reload. a0 serves as a
 * temporary once its diagonal square is taken and a1 as the zero of the fold. */
static FE64_INLINE FE64_TARGET void fe64_sq_regs(uint64_t *a0, uint64_t *a1, uint64_t *a2, uint64_t *a3) {
    __asm__(
        /* off-diagonal: a0 * (a1, a2, a3) -> s1..s4 = r9..r12 */
        "movq %[a0], %%rdx\n\t"
        "mulxq %[a1], %%r9, %%r10\n\t"
        "mulxq %[a2], %%rax, %%r11\n\t"
        "addq %%rax, %%r10\n\t"
        "mulxq %[a3], %%rax, %%r12\n\t"
        "adcq %%rax, %%r11\n\t"
        "adcq $0, %%r12\n\t"
        /* a1 * (a2, a3) at s3..s5 (s5 = r13) */
        "movq %[a1], %%rdx\n\t"
        "xorl %%ecx, %%ecx\n\t"
        "mulxq %[a2], %%rax, %%r8\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %%r8, %%r12\n\t"
        "mulxq %[a3], %%rax, %%r13\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%rcx, %%r13\n\t"
        "adoxq %%rcx, %%r13\n\t"
        /* a2 * a3 at s5..s6 (s6 = r14) */
        "movq %[a2], %%rdx\n\t"
        "mulxq %[a3], %%rax, %%r14\n\t"
        "addq %%rax, %%r13\n\t"
        "adcq $0, %%r14\n\t"
        /* double s1..s6 on CF while adding the diagonal squares on OF: s0 = r8, s7 = rcx */
        "xorl %%ecx, %%ecx\n\t"
        "movq %[a0], %%rdx\n\t"
        "mulxq %%rdx, %%r8, %%rax\n\t"
        "adcxq %%r9, %%r9\n\t"
        "adoxq %%rax, %%r9\n\t"
        "movq %[a1], %%rdx\n\t"
        "mulxq %%rdx, %%rax, %[a0]\n\t"
        "adcxq %%r10, %%r10\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%r11, %%r11\n\t"
        "adoxq %[a0], %%r11\n\t"
        "movq %[a2], %%rdx\n\t"
        "mulxq %%rdx, %%rax, %[a0]\n\t"
        "adcxq %%r12, %%r12\n\t"
        "adoxq %%rax, %%r12\n\t"
        "adcxq %%r13, %%r13\n\t"
        "adoxq %[a0], %%r13\n\t"
        "movq %[a3], %%rdx\n\t"
        "mulxq %%rdx, %%rax, %[a0]\n\t"
        "adcxq %%r14, %%r14\n\t"
        "adoxq %%rax, %%r14\n\t"
        "adcxq %%rcx, %%rcx\n\t"
        "adoxq %[a0], %%rcx\n\t"
        /* low r8..r11, high r12, r13, r14, rcx: fold 2^256 = 38 */
        "movl $38, %%edx\n\t"
        "xorl %k[a1], %k[a1]\n\t"
        "mulxq %%r12, %%rax, %%r12\n\t"
        "adoxq %%rax, %%r8\n\t"
        "adcxq %%r12, %%r9\n\t"
        "mulxq %%r13, %%rax, %%r13\n\t"
        "adoxq %%rax, %%r9\n\t"
        "adcxq %%r13, %%r10\n\t"
        "mulxq %%r14, %%rax, %%r14\n\t"
        "adoxq %%rax, %%r10\n\t"
        "adcxq %%r14, %%r11\n\t"
        "mulxq %%rcx, %%rax, %%rcx\n\t"
        "adoxq %%rax, %%r11\n\t"
        "adcxq %[a1], %%rcx\n\t"
        "adoxq %[a1], %%rcx\n\t"
        "imulq $38, %%rcx, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "adcq %[a1], %%r9\n\t"
        "adcq %[a1], %%r10\n\t"
        "adcq %[a1], %%r11\n\t"
        "sbbq %%rax, %%rax\n\t"
        "andq $38, %%rax\n\t"
        "addq %%rax, %%r8\n\t"
        "movq %%r8, %[a0]\n\t"
        "movq %%r9, %[a1]\n\t"
        "movq %%r10, %[a2]\n\t"
        "movq %%r11, %[a3]\n\t"
        : [a0] "+r"(*a0), [a1] "+r"(*a1), [a2] "+r"(*a2), [a3] "+r"(*a3)
        :
        : "rax", "rcx", "rdx", "r8", "r9", "r10", "r11", "r12", "r13", "r14", "cc");
}

/* h = f^(2^n) for n >= 1, the limbs staying in registers between the squarings. */
static FE64_NOINLINE FE64_TARGET void fe64_sqn(fe64 h, const fe64 f, int n) {
    uint64_t a0 = f[0], a1 = f[1], a2 = f[2], a3 = f[3];
    for (int i = 0; i < n; ++i) fe64_sq_regs(&a0, &a1, &a2, &a3);
    h[0] = a0; h[1] = a1; h[2] = a2; h[3] = a3;
}

/* fe64_mul out of line. An inversion multiplies only 11 times, and inlining those and the squaring
 * runs costs up to 24 KB of code. */
static FE64_NOINLINE FE64_TARGET void fe64_mul_call(fe64 h, const fe64 f, const fe64 g) {
    fe64_mul(h, f, g);
}

/* z^(p - 2) with the addition chain of fe_invert. */
static FE64_TARGET void fe64_invert(fe64 out, const fe64 z) {
    fe64 t0, t1, t2, z9, z11;
    fe64_sqn(t0, z, 1);
    fe64_sqn(t1, t0, 2);
    fe64_mul_call(z9, t1, z);
    fe64_mul_call(z11, z9, t0);
    fe64_sqn(t0, z11, 1);
    fe64_mul_call(t0, t0, z9);
    fe64_sqn(t1, t0, 5);
    fe64_mul_call(t0, t1, t0);
    fe64_sqn(t1, t0, 10);
    fe64_mul_call(t1, t1, t0);
    fe64_sqn(t2, t1, 20);
    fe64_mul_call(t1, t2, t1);
    fe64_sqn(t1, t1, 10);
    fe64_mul_call(t0, t1, t0);
    fe64_sqn(t1, t0, 50);
    fe64_mul_call(t1, t1, t0);
    fe64_sqn(t2, t1, 100);
    fe64_mul_call(t1, t2, t1);
    fe64_sqn(t1, t1, 50);
    fe64_mul_call(t1, t1, t0);
    fe64_sqn(t1, t1, 5);
    fe64_mul_call(out, t1, z11);
    wipe(t0, sizeof t0);
    wipe(t1, sizeof t1);
    wipe(t2, sizeof t2);
    wipe(z9, sizeof z9);
    wipe(z11, sizeof z11);
}

typedef struct {
    fe64 x1, x2, z2, x3, z3, a, aa, b, bb, e, c, d, da, cb, t;
} Ladder64;

/* The ladder of x25519_fe51 on radix-2^64 elements; `k` is already clamped. */
static FE64_TARGET void x25519_fe64(uint8_t out[32], const uint8_t k[32], const uint8_t point[32]) {
    Ladder64 L;
    fe64_frombytes(L.x1, point);
    L.x2[0] = 1; L.x2[1] = 0; L.x2[2] = 0; L.x2[3] = 0;
    L.z2[0] = 0; L.z2[1] = 0; L.z2[2] = 0; L.z2[3] = 0;
    memcpy(L.x3, L.x1, sizeof L.x3);
    L.z3[0] = 1; L.z3[1] = 0; L.z3[2] = 0; L.z3[3] = 0;
    uint64_t swap = 0;
    for (int pos = 254; pos >= 0; --pos) {
        uint64_t bit = (k[pos >> 3] >> (pos & 7)) & 1;
        swap ^= bit;
        fe64_cswap(L.x2, L.x3, swap);
        fe64_cswap(L.z2, L.z3, swap);
        swap = bit;
        fe64_add(L.a, L.x2, L.z2);
        fe64_sub(L.b, L.x2, L.z2);
        fe64_add(L.c, L.x3, L.z3);
        fe64_sub(L.d, L.x3, L.z3);
        fe64_sq(L.aa, L.a);
        fe64_sq(L.bb, L.b);
        fe64_mul(L.da, L.d, L.a);
        fe64_mul(L.cb, L.c, L.b);
        fe64_sub(L.e, L.aa, L.bb);
        fe64_add(L.t, L.da, L.cb);
        fe64_sq(L.x3, L.t);
        fe64_sub(L.t, L.da, L.cb);
        fe64_sq(L.t, L.t);
        fe64_mul(L.z3, L.x1, L.t);
        fe64_mul(L.x2, L.aa, L.bb);
        fe64_mul_small_add(L.t, L.e, 121665, L.aa);
        fe64_mul(L.z2, L.e, L.t);
    }
    fe64_cswap(L.x2, L.x3, swap);
    fe64_cswap(L.z2, L.z3, swap);
    fe64_invert(L.z2, L.z2);
    fe64_mul(L.x2, L.x2, L.z2);
    fe64_tobytes(out, L.x2);
    wipe(&L, sizeof L);
}

/* ------------------------------------- Edwards25519 on radix-2^64 elements (x86-64) */

/* The group code above on fe64 elements, with the same formulas, decoding rules and result
 * codes. The precomputed points come from ed25519_tables64.h (ed64_base, ed64_bi8: the values of
 * ed_base and ed_bi8) and prepared keys hold radix-2^64 points. The group operations are inlined
 * into the two hot loops (comb step, verification step) and called out of line elsewhere. */

typedef struct {
    fe64 yplusx, yminusx, xy2d;
} ge64_precomp;

typedef struct {
    fe64 X, Y, Z;
} ge64_p2;

typedef struct {
    fe64 X, Y, Z, T;
} ge64_p3;

typedef struct {
    fe64 X, Y, Z, T;
} ge64_p1p1;

typedef struct {
    fe64 YplusX, YminusX, Z, T2d;
} ge64_cached;

#include "ed25519_tables64.h"

static FE64_INLINE void fe64_copy(fe64 h, const fe64 f) {
    h[0] = f[0]; h[1] = f[1]; h[2] = f[2]; h[3] = f[3];
}

static FE64_INLINE void fe64_0(fe64 h) {
    h[0] = 0; h[1] = 0; h[2] = 0; h[3] = 0;
}

static FE64_INLINE void fe64_1(fe64 h) {
    h[0] = 1; h[1] = 0; h[2] = 0; h[3] = 0;
}

static FE64_INLINE FE64_TARGET void fe64_neg(fe64 h, const fe64 f) {
    static const fe64 zero = {0, 0, 0, 0};
    fe64_sub(h, zero, f);
}

static FE64_TARGET int fe64_iszero(const fe64 f) {
    uint8_t s[32];
    fe64_tobytes(s, f);
    uint8_t acc = 0;
    for (int i = 0; i < 32; ++i) acc |= s[i];
    return acc == 0;
}

static FE64_TARGET int fe64_isnegative(const fe64 f) {
    uint8_t s[32];
    fe64_tobytes(s, f);
    return s[0] & 1;
}

/* z^(2^252 - 3) with the addition chain of fe_pow22523. */
static FE64_TARGET void fe64_pow22523(fe64 out, const fe64 z) {
    fe64 t0, t1, t2, z9, z11;
    fe64_sq(t0, z);
    fe64_sqn(t1, t0, 2);
    fe64_mul(z9, t1, z);
    fe64_mul(z11, z9, t0);
    fe64_sq(t0, z11);
    fe64_mul(t0, t0, z9);
    fe64_sqn(t1, t0, 5);
    fe64_mul(t0, t1, t0);
    fe64_sqn(t1, t0, 10);
    fe64_mul(t1, t1, t0);
    fe64_sqn(t2, t1, 20);
    fe64_mul(t1, t2, t1);
    fe64_sqn(t1, t1, 10);
    fe64_mul(t0, t1, t0);
    fe64_sqn(t1, t0, 50);
    fe64_mul(t1, t1, t0);
    fe64_sqn(t2, t1, 100);
    fe64_mul(t1, t2, t1);
    fe64_sqn(t1, t1, 50);
    fe64_mul(t1, t1, t0);
    fe64_sqn(t1, t1, 2);
    fe64_mul(out, t1, z);
}

static FE64_INLINE FE64_TARGET void ge64_p1p1_to_p2_inl(ge64_p2 *r, const ge64_p1p1 *p) {
    fe64_mul(r->X, p->X, p->T);
    fe64_mul(r->Y, p->Y, p->Z);
    fe64_mul(r->Z, p->Z, p->T);
}

static FE64_INLINE FE64_TARGET void ge64_p1p1_to_p3_inl(ge64_p3 *r, const ge64_p1p1 *p) {
    fe64_mul(r->X, p->X, p->T);
    fe64_mul(r->Y, p->Y, p->Z);
    fe64_mul(r->Z, p->Z, p->T);
    fe64_mul(r->T, p->X, p->Y);
}

static FE64_TARGET void ge64_p3_to_cached(ge64_cached *r, const ge64_p3 *p) {
    fe64_add(r->YplusX, p->Y, p->X);
    fe64_sub(r->YminusX, p->Y, p->X);
    fe64_copy(r->Z, p->Z);
    fe64_mul(r->T2d, p->T, ed64_d2);
}

/* r = 2 * (X : Y : Z); shared by the p2 and p3 doublings so that neither copies its input. */
static FE64_INLINE FE64_TARGET void ge64_dbl(ge64_p1p1 *r, const fe64 X, const fe64 Y, const fe64 Z) {
    fe64 t0;
    fe64_sq(r->X, X);
    fe64_sq(r->Z, Y);
    fe64_sq(r->T, Z);
    fe64_add(r->T, r->T, r->T);
    fe64_add(r->Y, X, Y);
    fe64_sq(t0, r->Y);
    fe64_add(r->Y, r->Z, r->X);
    fe64_sub(r->Z, r->Z, r->X);
    fe64_sub(r->X, t0, r->Y);
    fe64_sub(r->T, r->T, r->Z);
}

static FE64_INLINE FE64_TARGET void ge64_p2_dbl_inl(ge64_p1p1 *r, const ge64_p2 *p) {
    ge64_dbl(r, p->X, p->Y, p->Z);
}

static FE64_INLINE FE64_TARGET void ge64_p3_dbl_inl(ge64_p1p1 *r, const ge64_p3 *p) {
    ge64_dbl(r, p->X, p->Y, p->Z);
}

/* r = p + q (sub = 0) or p - q (sub = 1) for q given as (Y + X, Y - X, Z, 2dT), or as an affine
 * precomputed point (qz = NULL: Z = 1). */
static FE64_INLINE FE64_TARGET void ge64_addsub(ge64_p1p1 *r, const ge64_p3 *p, const fe64 qp, const fe64 qm, const fe64 qz, const fe64 qt, int sub) {
    fe64 t0;
    fe64_add(r->X, p->Y, p->X);
    fe64_sub(r->Y, p->Y, p->X);
    fe64_mul(r->Z, r->X, qp);
    fe64_mul(r->Y, r->Y, qm);
    fe64_mul(r->T, qt, p->T);
    if (qz) {
        fe64_mul(r->X, p->Z, qz);
        fe64_add(t0, r->X, r->X);
    } else {
        fe64_add(t0, p->Z, p->Z);
    }
    fe64_sub(r->X, r->Z, r->Y);
    fe64_add(r->Y, r->Z, r->Y);
    if (sub) {
        fe64_sub(r->Z, t0, r->T);
        fe64_add(r->T, t0, r->T);
    } else {
        fe64_add(r->Z, t0, r->T);
        fe64_sub(r->T, t0, r->T);
    }
}

static FE64_INLINE FE64_TARGET void ge64_add_inl(ge64_p1p1 *r, const ge64_p3 *p, const ge64_cached *q) {
    ge64_addsub(r, p, q->YplusX, q->YminusX, q->Z, q->T2d, 0);
}

static FE64_INLINE FE64_TARGET void ge64_madd_inl(ge64_p1p1 *r, const ge64_p3 *p, const ge64_precomp *q) {
    ge64_addsub(r, p, q->yplusx, q->yminusx, NULL, q->xy2d, 0);
}

/* Out-of-line copies for the cold call sites (decoding, odd multiples, the comb's doublings);
 * the hot loops of the scalar multiplications inline the _inl versions. */
static FE64_TARGET void ge64_p1p1_to_p2(ge64_p2 *r, const ge64_p1p1 *p) {
    ge64_p1p1_to_p2_inl(r, p);
}

static FE64_TARGET void ge64_p1p1_to_p3(ge64_p3 *r, const ge64_p1p1 *p) {
    ge64_p1p1_to_p3_inl(r, p);
}

static FE64_TARGET void ge64_p2_dbl(ge64_p1p1 *r, const ge64_p2 *p) {
    ge64_p2_dbl_inl(r, p);
}

static FE64_TARGET void ge64_p3_dbl(ge64_p1p1 *r, const ge64_p3 *p) {
    ge64_p3_dbl_inl(r, p);
}

static FE64_TARGET void ge64_add(ge64_p1p1 *r, const ge64_p3 *p, const ge64_cached *q) {
    ge64_add_inl(r, p, q);
}

static FE64_TARGET void ge64_tobytes(uint8_t s[32], const fe64 X, const fe64 Y, const fe64 Z) {
    fe64 recip, x, y;
    fe64_invert(recip, Z);
    fe64_mul(x, X, recip);
    fe64_mul(y, Y, recip);
    fe64_tobytes(s, y);
    s[31] ^= (uint8_t)(fe64_isnegative(x) << 7);
    wipe(recip, sizeof recip);
    wipe(x, sizeof x);
    wipe(y, sizeof y);
}

/* t = b * 256^pos * B for a secret digit -8 <= b <= 8 (the identity for 0): every entry of
 * row `pos` of ed64_base is read and masked in, then the result is negated under a mask when
 * b < 0. No secret branch or index. */
static FE64_INLINE FE64_TARGET void precomp64_select(ge64_precomp *t, int pos, int8_t b) {
    uint64_t bnegative = ct_negative(b);
    uint8_t babs = (uint8_t)(b - (int8_t)(((0 - bnegative) & (uint64_t)(uint8_t)b) << 1));
    /* the 12 limbs as six SSE2 lanes pairs, starting at (1, 1, 0) */
    __m128i r0 = _mm_set_epi64x(0, 1), r1 = _mm_setzero_si128(), r2 = _mm_set_epi64x(0, 1);
    __m128i r3 = _mm_setzero_si128(), r4 = _mm_setzero_si128(), r5 = _mm_setzero_si128();
    for (int j = 0; j < 8; ++j) {
        const __m128i *u = (const __m128i *)(const void *)&ed64_base[pos][j];
        uint64_t m = 0 - ct_equal(babs, (uint8_t)(j + 1));
        /* opaque to the optimizer, which would otherwise turn the masking into a branch */
        __asm__("" : "+r"(m));
        __m128i mask = _mm_set1_epi64x((long long)m);
        r0 = _mm_xor_si128(r0, _mm_and_si128(mask, _mm_xor_si128(r0, _mm_loadu_si128(u + 0))));
        r1 = _mm_xor_si128(r1, _mm_and_si128(mask, _mm_xor_si128(r1, _mm_loadu_si128(u + 1))));
        r2 = _mm_xor_si128(r2, _mm_and_si128(mask, _mm_xor_si128(r2, _mm_loadu_si128(u + 2))));
        r3 = _mm_xor_si128(r3, _mm_and_si128(mask, _mm_xor_si128(r3, _mm_loadu_si128(u + 3))));
        r4 = _mm_xor_si128(r4, _mm_and_si128(mask, _mm_xor_si128(r4, _mm_loadu_si128(u + 4))));
        r5 = _mm_xor_si128(r5, _mm_and_si128(mask, _mm_xor_si128(r5, _mm_loadu_si128(u + 5))));
    }
    /* -(y + x, y - x, 2dxy) = (y - x, y + x, -2dxy): swap the first two under the sign mask */
    uint64_t nm = 0 - bnegative;
    __asm__("" : "+r"(nm));
    __m128i neg = _mm_set1_epi64x((long long)nm);
    __m128i x0 = _mm_and_si128(neg, _mm_xor_si128(r0, r2));
    __m128i x1 = _mm_and_si128(neg, _mm_xor_si128(r1, r3));
    _mm_storeu_si128((__m128i *)(void *)&t->yplusx[0], _mm_xor_si128(r0, x0));
    _mm_storeu_si128((__m128i *)(void *)&t->yplusx[2], _mm_xor_si128(r1, x1));
    _mm_storeu_si128((__m128i *)(void *)&t->yminusx[0], _mm_xor_si128(r2, x0));
    _mm_storeu_si128((__m128i *)(void *)&t->yminusx[2], _mm_xor_si128(r3, x1));
    fe64 z;
    _mm_storeu_si128((__m128i *)(void *)&z[0], r4);
    _mm_storeu_si128((__m128i *)(void *)&z[2], r5);
    fe64 n;
    fe64_neg(n, z);
    for (int i = 0; i < 4; ++i) t->xy2d[i] = z[i] ^ (nm & (z[i] ^ n[i]));
    wipe(z, sizeof z);
    wipe(n, sizeof n);
}

/* h = a * B for a[31] <= 127: the comb of ge_scalarmult_base on the radix-2^64 table.
 * Constant time. */
static FE64_TARGET void ge64_scalarmult_base(ge64_p3 *h, const uint8_t a[32]) {
    int8_t e[64];
    for (int i = 0; i < 32; ++i) {
        e[2 * i] = (int8_t)(a[i] & 15);
        e[2 * i + 1] = (int8_t)((a[i] >> 4) & 15);
    }
    int8_t carry = 0;
    for (int i = 0; i < 63; ++i) {
        e[i] = (int8_t)(e[i] + carry);
        carry = (int8_t)((e[i] + 8) >> 4);
        e[i] = (int8_t)(e[i] - (carry << 4));
    }
    e[63] = (int8_t)(e[63] + carry);
    ge64_p1p1 r;
    ge64_p2 s;
    ge64_precomp t;
    fe64_0(h->X);
    fe64_1(h->Y);
    fe64_1(h->Z);
    fe64_0(h->T);
    for (int i = 1; i < 64; i += 2) {
        precomp64_select(&t, i / 2, e[i]);
        ge64_madd_inl(&r, h, &t);
        ge64_p1p1_to_p3_inl(h, &r);
    }
    ge64_p3_dbl(&r, h);
    ge64_p1p1_to_p2(&s, &r);
    ge64_p2_dbl(&r, &s);
    ge64_p1p1_to_p2(&s, &r);
    ge64_p2_dbl(&r, &s);
    ge64_p1p1_to_p2(&s, &r);
    ge64_p2_dbl(&r, &s);
    ge64_p1p1_to_p3(h, &r);
    for (int i = 0; i < 64; i += 2) {
        precomp64_select(&t, i / 2, e[i]);
        ge64_madd_inl(&r, h, &t);
        ge64_p1p1_to_p3_inl(h, &r);
    }
    wipe(e, sizeof e);
    wipe(&t, sizeof t);
    wipe(&r, sizeof r);
    wipe(&s, sizeof s);
}

static FE64_TARGET void ed25519_base_fe64(uint8_t out[32], const uint8_t scalar[32]) {
    ge64_p3 h;
    ge64_scalarmult_base(&h, scalar);
    ge64_tobytes(out, h.X, h.Y, h.Z);
    wipe(&h, sizeof h);
}

/* u = (Z + Y) / (Z - Y) of k * B; `k` is already clamped. */
static FE64_TARGET void x25519_base_fe64(uint8_t out[32], const uint8_t k[32]) {
    ge64_p3 h;
    ge64_scalarmult_base(&h, k);
    fe64 n, d;
    fe64_add(n, h.Z, h.Y);
    fe64_sub(d, h.Z, h.Y);
    fe64_invert(d, d);
    fe64_mul(n, n, d);
    fe64_tobytes(out, n);
    wipe(&h, sizeof h);
    wipe(n, sizeof n);
    wipe(d, sizeof d);
}

/* ge_frombytes_strict on fe64: the same checks in the same order and the same codes. */
static FE64_TARGET int ge64_frombytes_strict(ge64_p3 *h, const uint8_t s[32]) {
    int canonical = 0;
    if ((s[31] & 0x7f) != 0x7f) canonical = 1;
    for (int i = 1; i < 31 && !canonical; ++i) {
        if (s[i] != 0xff) canonical = 1;
    }
    if (!canonical && s[0] < 0xed) canonical = 1;
    if (!canonical) return 1;
    fe64 u, v, v3, vxx, check;
    fe64_frombytes(h->Y, s);
    fe64_1(h->Z);
    fe64_sq(u, h->Y);
    fe64_mul(v, u, ed64_d);
    fe64_sub(u, u, h->Z);      /* y^2 - 1 */
    fe64_add(v, v, h->Z);      /* d y^2 + 1 */
    fe64_sq(v3, v);
    fe64_mul(v3, v3, v);       /* v^3 */
    fe64_sq(h->X, v3);
    fe64_mul(h->X, h->X, v);
    fe64_mul(h->X, h->X, u);   /* u v^7 */
    fe64_pow22523(h->X, h->X);
    fe64_mul(h->X, h->X, v3);
    fe64_mul(h->X, h->X, u);   /* u v^3 (u v^7)^((p-5)/8) */
    fe64_sq(vxx, h->X);
    fe64_mul(vxx, vxx, v);
    fe64_sub(check, vxx, u);
    if (!fe64_iszero(check)) {
        fe64_add(check, vxx, u);
        if (!fe64_iszero(check)) return 2;
        fe64_mul(h->X, h->X, ed64_sqrtm1);
    }
    int sign = s[31] >> 7;
    if (fe64_iszero(h->X)) {
        if (sign) return 1;
    } else if (fe64_isnegative(h->X) != sign) {
        fe64_neg(h->X, h->X);
    }
    fe64_mul(h->T, h->X, h->Y);
    /* [8]P == identity? */
    ge64_p1p1 r;
    ge64_p2 q;
    ge64_p3_dbl(&r, h);
    ge64_p1p1_to_p2(&q, &r);
    ge64_p2_dbl(&r, &q);
    ge64_p1p1_to_p2(&q, &r);
    ge64_p2_dbl(&r, &q);
    ge64_p1p1_to_p2(&q, &r);
    fe64 yz;
    fe64_sub(yz, q.Y, q.Z);
    if (fe64_iszero(q.X) && fe64_iszero(yz)) return 3;
    return 0;
}

/* Ai[i] = (2i + 1) * P for i < n. */
static FE64_TARGET void ge64_odd_multiples(ge64_cached *Ai, int n, const ge64_p3 *P) {
    ge64_p1p1 t;
    ge64_p3 u, P2;
    ge64_p3_to_cached(&Ai[0], P);
    ge64_p3_dbl(&t, P);
    ge64_p1p1_to_p3(&P2, &t);
    for (int i = 0; i + 1 < n; ++i) {
        ge64_add(&t, &P2, &Ai[i]);
        ge64_p1p1_to_p3(&u, &t);
        ge64_p3_to_cached(&Ai[i + 1], &u);
    }
}

/* ge_double_scalarmult_vartime on fe64 with the radix-2^64 ed64_bi8. Variable time; public
 * inputs only. */
static FE64_TARGET void ge64_double_scalarmult_vartime(ge64_p2 *r, const uint8_t k[32], const ge64_cached *Ai, int aw, const uint8_t s[32]) {
    int8_t knaf[256], snaf[256];
    ge64_p1p1 t;
    ge64_p3 u;
    wnaf(knaf, k, aw);
    wnaf(snaf, s, 8);
    fe64_0(r->X);
    fe64_1(r->Y);
    fe64_1(r->Z);
    int i = 255;
    while (i >= 0 && !knaf[i] && !snaf[i]) --i;
    for (; i >= 0; --i) {
        ge64_p2_dbl_inl(&t, r);
        /* one inlined copy of each step, the sign chosen at run time (public digits) */
        if (knaf[i]) {
            int neg = knaf[i] < 0;
            const ge64_cached *q = &Ai[(neg ? -knaf[i] : knaf[i]) / 2];
            ge64_p1p1_to_p3_inl(&u, &t);
            ge64_addsub(&t, &u, neg ? q->YminusX : q->YplusX, neg ? q->YplusX : q->YminusX, q->Z, q->T2d, neg);
        }
        if (snaf[i]) {
            int neg = snaf[i] < 0;
            const ge64_precomp *q = &ed64_bi8[(neg ? -snaf[i] : snaf[i]) / 2];
            ge64_p1p1_to_p3_inl(&u, &t);
            ge64_addsub(&t, &u, neg ? q->yminusx : q->yplusx, neg ? q->yplusx : q->yminusx, NULL, q->xy2d, neg);
        }
        ge64_p1p1_to_p2_inl(r, &t);
    }
}

/* ed_verify_core on fe64. */
static FE64_TARGET int ed64_verify_core(const ge64_cached *negA, int aw, const uint8_t sig_r[32], const uint8_t k[32], const uint8_t s[32]) {
    ge64_p3 R;
    int rc = ge64_frombytes_strict(&R, sig_r);
    if (rc != 0) return rc;
    ge64_p2 check;
    ge64_double_scalarmult_vartime(&check, k, negA, aw, s);
    fe64 t, d;
    fe64_mul(t, R.X, check.Z);
    fe64_sub(d, check.X, t);
    if (!fe64_iszero(d)) return 4;
    fe64_mul(t, R.Y, check.Z);
    fe64_sub(d, check.Y, t);
    if (!fe64_iszero(d)) return 4;
    return 0;
}

/* pion_crypto_accel_ed25519_verify on fe64: A decoded first, then k, then R and the check. */
static FE64_TARGET int ed64_verify_digest(const uint8_t public_key[32], const uint8_t sig_r[32], const uint8_t k_digest[64], const uint8_t s[32]) {
    ge64_p3 A;
    int rc = ge64_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    uint8_t k[32];
    sc_reduce64(k, k_digest);
    fe64_neg(A.X, A.X);
    fe64_neg(A.T, A.T);
    ge64_cached negA[1 << (ED_AW_CALL - 2)];
    ge64_odd_multiples(negA, 1 << (ED_AW_CALL - 2), &A);
    return ed64_verify_core(negA, ED_AW_CALL, sig_r, k, s);
}

/* pion_crypto_accel_ed25519_verify_msg on fe64 after the S check: A decoded before hashing. */
static FE64_TARGET int ed64_verify_msg(const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, size_t n) {
    ge64_p3 A;
    int rc = ge64_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    uint8_t digest[64], k[32];
    pion_crypto_accel_sha512_3(digest, sig, 32, public_key, 32, msg, n);
    sc_reduce64(k, digest);
    fe64_neg(A.X, A.X);
    fe64_neg(A.T, A.T);
    ge64_cached negA[1 << (ED_AW_CALL - 2)];
    ge64_odd_multiples(negA, 1 << (ED_AW_CALL - 2), &A);
    return ed64_verify_core(negA, ED_AW_CALL, sig, k, sig + 32);
}

/* A prepared key on this path: the first ED_VK_POINTS * sizeof(ge64_cached) bytes of `vk` hold
 * the radix-2^64 odd multiples of -A. The choice between this layout and the radix-2^51 one is
 * use_fe64(), fixed for the process, and the table never leaves it, so prepare and verify
 * always agree. */
static FE64_TARGET int ed64_vk_prepare(uint8_t *vk, const uint8_t public_key[32]) {
    ge64_p3 A;
    int rc = ge64_frombytes_strict(&A, public_key);
    if (rc != 0) return rc;
    fe64_neg(A.X, A.X);
    fe64_neg(A.T, A.T);
    ge64_cached negA[ED_VK_POINTS];
    ge64_odd_multiples(negA, ED_VK_POINTS, &A);
    memcpy(vk, negA, sizeof negA);
    return 0;
}

static FE64_TARGET int ed64_vk_verify(const uint8_t *vk, const uint8_t sig[64], const uint8_t k[32]) {
    ge64_cached negA[ED_VK_POINTS];
    memcpy(negA, vk, sizeof negA);
    return ed64_verify_core(negA, ED_AW_KEY, sig, k, sig + 32);
}
#endif

int32_t pion_crypto_accel_curve25519_available(void) {
    return 1;
}

#else /* no 128-bit integers: the Pion code paths stay in use */

int32_t pion_crypto_accel_curve25519_available(void) {
    return 0;
}

void pion_crypto_accel_x25519(uint8_t out[32], const uint8_t scalar[32], const uint8_t point[32]) {
    (void)out; (void)scalar; (void)point;
}

void pion_crypto_accel_x25519_base(uint8_t out[32], const uint8_t scalar[32]) {
    (void)out; (void)scalar;
}

void pion_crypto_accel_ed25519_base(uint8_t out[32], const uint8_t scalar[32]) {
    (void)out; (void)scalar;
}

void pion_crypto_accel_ed25519_nonce(uint8_t big_r[32], uint8_t r[32], const uint8_t digest[64]) {
    (void)big_r; (void)r; (void)digest;
}

void pion_crypto_accel_ed25519_scalar(uint8_t s[32], const uint8_t k_digest[64], const uint8_t a[32], const uint8_t r[32]) {
    (void)s; (void)k_digest; (void)a; (void)r;
}

int32_t pion_crypto_accel_ed25519_verify(const uint8_t public_key[32], const uint8_t sig_r[32], const uint8_t k_digest[64], const uint8_t s[32]) {
    (void)public_key; (void)sig_r; (void)k_digest; (void)s;
    return 4;
}

int32_t pion_crypto_accel_ed25519_verify_msg(const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, int32_t len) {
    (void)public_key; (void)sig; (void)msg; (void)len;
    return 4;
}

int32_t pion_crypto_accel_ed25519_vk_size(void) {
    return 0;
}

int32_t pion_crypto_accel_ed25519_vk_prepare(uint8_t *vk, const uint8_t public_key[32]) {
    (void)vk; (void)public_key;
    return 4;
}

int32_t pion_crypto_accel_ed25519_vk_verify(const uint8_t *vk, const uint8_t public_key[32], const uint8_t sig[64], const uint8_t *msg, int32_t len) {
    (void)vk; (void)public_key; (void)sig; (void)msg; (void)len;
    return 4;
}

void pion_crypto_accel_ed25519_sign_expanded(uint8_t sig[64], const uint8_t expanded[64], const uint8_t public_key[32], const uint8_t *msg, int32_t len) {
    (void)sig; (void)expanded; (void)public_key; (void)msg; (void)len;
}

#endif
