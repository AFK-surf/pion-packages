/* RSA-2048 key generation for crypto_accel (e = 65537), deterministic from a caller seed.
 *
 * The seed (at least 32 bytes from the OS CSPRNG) is expanded into a byte stream
 * HMAC-SHA-256(seed, "pion-rsa2048" || be64(i)) for i = 0, 1, 2, ... Each 1024-bit prime
 * candidate takes 128 stream bytes (top two bits and the low bit set), is rejected when
 * gcd(e, c - 1) != 1, (for q) when |p - q| <= 2^924, or when a prime below 2048 divides it, and
 * must then pass 64 Miller-Rabin rounds whose bases are 128 stream bytes with the top byte
 * cleared (a base below 2^1016 < c - 2; a base below 2 is drawn again). The portable Pion
 * implementation (`src/rsa_keygen.pion`) follows the same steps and gives the same key.
 *
 * Montgomery arithmetic on sixteen 64-bit limbs; modular exponentiation with a fixed 4-bit
 * window whose table entries are read with a full constant-time scan. */
#include <stdint.h>
#include <string.h>

void pion_crypto_accel_hmac_sha256(uint8_t out[32], const uint8_t *key, int32_t klen, const uint8_t *data, int32_t len);

#if defined(__SIZEOF_INT128__)

typedef unsigned __int128 rsa_u128;

#define HL 16 /* limbs of a 1024-bit half */
#define NL 32 /* limbs of a 2048-bit modulus */
#define RSA_E 65537u

static void rsa_wipe(void *p, size_t n) {
#if defined(__GNUC__) || defined(__clang__)
    memset(p, 0, n);
    __asm__ volatile("" : : "r"(p) : "memory");
#else
    volatile uint8_t *v = (volatile uint8_t *)p;
    while (n--) *v++ = 0;
#endif
}

/* ---------------------------------------------------------------- DRBG */

typedef struct {
    const uint8_t *seed;
    int32_t seed_len;
    uint64_t counter;
    uint8_t block[32];
    unsigned used;
} Drbg;

static void drbg_bytes(Drbg *g, uint8_t *out, size_t n) {
    while (n) {
        if (g->used == 32) {
            uint8_t msg[20] = {'p', 'i', 'o', 'n', '-', 'r', 's', 'a', '2', '0', '4', '8'};
            for (int i = 0; i < 8; ++i) msg[12 + i] = (uint8_t)(g->counter >> (56 - 8 * i));
            pion_crypto_accel_hmac_sha256(g->block, g->seed, g->seed_len, msg, 20);
            g->counter++;
            g->used = 0;
        }
        size_t take = 32 - g->used < n ? 32 - g->used : n;
        memcpy(out, g->block + g->used, take);
        g->used += (unsigned)take;
        out += take;
        n -= take;
    }
}

/* Big-endian bytes to little-endian 64-bit limbs and back. */
static void from_be(uint64_t *x, size_t limbs, const uint8_t *b) {
    for (size_t i = 0; i < limbs; ++i) {
        uint64_t v = 0;
        for (int j = 0; j < 8; ++j) v = (v << 8) | b[8 * (limbs - 1 - i) + j];
        x[i] = v;
    }
}

static void to_be(uint8_t *b, const uint64_t *x, size_t limbs) {
    for (size_t i = 0; i < limbs; ++i) {
        for (int j = 0; j < 8; ++j) b[8 * (limbs - 1 - i) + j] = (uint8_t)(x[i] >> (56 - 8 * j));
    }
}

/* --------------------------------------------------------- limb helpers */

static int cmp_n(const uint64_t *a, const uint64_t *b, size_t n) {
    for (size_t i = n; i-- > 0;) {
        if (a[i] != b[i]) return a[i] < b[i] ? -1 : 1;
    }
    return 0;
}

static uint64_t sub_n(uint64_t *r, const uint64_t *a, const uint64_t *b, size_t n) {
    uint64_t borrow = 0;
    for (size_t i = 0; i < n; ++i) {
        rsa_u128 t = (rsa_u128)a[i] - b[i] - borrow;
        r[i] = (uint64_t)t;
        borrow = (uint64_t)(t >> 64) & 1;
    }
    return borrow;
}

static uint64_t add_n(uint64_t *r, const uint64_t *a, const uint64_t *b, size_t n) {
    uint64_t carry = 0;
    for (size_t i = 0; i < n; ++i) {
        rsa_u128 t = (rsa_u128)a[i] + b[i] + carry;
        r[i] = (uint64_t)t;
        carry = (uint64_t)(t >> 64);
    }
    return carry;
}

/* a mod m for a 32-bit m, in 32-bit halves so that no 128-bit division is
 * needed (x86_64-pc-windows-msvc has no __umodti3). */
static uint32_t mod_small(const uint64_t *a, size_t n, uint32_t m) {
    uint64_t rem = 0;
    for (size_t i = n; i-- > 0;) {
        rem = ((rem << 32) | (a[i] >> 32)) % m;
        rem = ((rem << 32) | (uint32_t)a[i]) % m;
    }
    return (uint32_t)rem;
}

static int bit_len(const uint64_t *a, size_t n) {
    for (size_t i = n; i-- > 0;) {
        if (a[i]) {
            int b = 64;
            while (!((a[i] >> (b - 1)) & 1)) --b;
            return (int)(64 * i) + b;
        }
    }
    return 0;
}

/* r = a * k + c (n limbs, k and c small); returns the carry limb. */
static uint64_t mul_small_add(uint64_t *r, const uint64_t *a, size_t n, uint64_t k, uint64_t c) {
    rsa_u128 carry = c;
    for (size_t i = 0; i < n; ++i) {
        carry += (rsa_u128)a[i] * k;
        r[i] = (uint64_t)carry;
        carry >>= 64;
    }
    return (uint64_t)carry;
}

/* a /= k exactly (n limbs, 32-bit k); the remainder is zero by construction.
 * Divides in 32-bit halves, as mod_small does. */
static void div_small(uint64_t *a, size_t n, uint32_t k) {
    uint64_t rem = 0;
    for (size_t i = n; i-- > 0;) {
        uint64_t hi = (rem << 32) | (a[i] >> 32);
        uint64_t qh = hi / k;
        rem = hi % k;
        uint64_t lo = (rem << 32) | (uint32_t)a[i];
        a[i] = (qh << 32) | (lo / k);
        rem = lo % k;
    }
}

/* -------------------------------------------------------- Montgomery mod w */

typedef struct {
    uint64_t m[HL];
    uint64_t minv; /* -m^-1 mod 2^64 */
    uint64_t one[HL]; /* R mod m */
    uint64_t rr[HL]; /* R^2 mod m */
} Mont;

static void mont_init(Mont *M, const uint64_t m[HL]) {
    memcpy(M->m, m, sizeof M->m);
    uint64_t inv = 1;
    for (int i = 0; i < 6; ++i) inv *= 2 - m[0] * inv; /* Newton: m^-1 mod 2^64 */
    M->minv = (uint64_t)0 - inv;
    /* m >= 2^1023, so R mod m = R - m = 2^1024 - m. */
    uint64_t zero[HL] = {0};
    sub_n(M->one, zero, m, HL);
    /* R^2 mod m by 1024 modular doublings of R mod m. */
    memcpy(M->rr, M->one, sizeof M->rr);
    for (int i = 0; i < 1024; ++i) {
        uint64_t t[HL];
        uint64_t c = add_n(t, M->rr, M->rr, HL);
        uint64_t u[HL];
        uint64_t b = sub_n(u, t, m, HL);
        /* keep t - m when t >= m (carry out or no borrow) */
        uint64_t take = (uint64_t)0 - (uint64_t)(c | (b ^ 1));
        for (int j = 0; j < HL; ++j) M->rr[j] = (u[j] & take) | (t[j] & ~take);
    }
}

/* r = a * b * R^-1 mod m (CIOS), inputs below m, output below m. */
static void mont_mul(const Mont *M, uint64_t r[HL], const uint64_t a[HL], const uint64_t b[HL]) {
    uint64_t t[HL + 2];
    memset(t, 0, sizeof t);
    for (int i = 0; i < HL; ++i) {
        rsa_u128 c = 0;
        for (int j = 0; j < HL; ++j) {
            c += (rsa_u128)a[j] * b[i] + t[j];
            t[j] = (uint64_t)c;
            c >>= 64;
        }
        c += t[HL];
        t[HL] = (uint64_t)c;
        t[HL + 1] = (uint64_t)(c >> 64);
        uint64_t q = t[0] * M->minv;
        c = (rsa_u128)q * M->m[0] + t[0];
        c >>= 64;
        for (int j = 1; j < HL; ++j) {
            c += (rsa_u128)q * M->m[j] + t[j];
            t[j - 1] = (uint64_t)c;
            c >>= 64;
        }
        c += t[HL];
        t[HL - 1] = (uint64_t)c;
        t[HL] = t[HL + 1] + (uint64_t)(c >> 64);
    }
    uint64_t u[HL];
    uint64_t borrow = sub_n(u, t, M->m, HL);
    uint64_t take = (uint64_t)0 - (uint64_t)(t[HL] | (borrow ^ 1)); /* t >= m */
    for (int j = 0; j < HL; ++j) r[j] = (u[j] & take) | (t[j] & ~take);
    rsa_wipe(t, sizeof t);
    rsa_wipe(u, sizeof u);
}

/* r = base^exp mod m (base in normal form, exp of HL limbs), Montgomery form output
 * converted back. Fixed 4-bit windows, constant-time table scan. */
static void mont_pow(const Mont *M, uint64_t r[HL], const uint64_t base[HL], const uint64_t exp[HL]) {
    uint64_t tab[16][HL], acc[HL], sel[HL];
    memcpy(tab[0], M->one, sizeof tab[0]);
    mont_mul(M, tab[1], base, M->rr);
    for (int i = 2; i < 16; ++i) mont_mul(M, tab[i], tab[i - 1], tab[1]);
    memcpy(acc, M->one, sizeof acc);
    for (int w = HL * 16 - 1; w >= 0; --w) {
        for (int k = 0; k < 4; ++k) mont_mul(M, acc, acc, acc);
        unsigned d = (unsigned)(exp[w / 16] >> (4 * (w % 16))) & 15;
        memset(sel, 0, sizeof sel);
        for (unsigned i = 0; i < 16; ++i) {
            uint64_t mask = (uint64_t)0 - (uint64_t)(((i ^ d) - 1) >> 31 & 1);
            for (int j = 0; j < HL; ++j) sel[j] |= tab[i][j] & mask;
        }
        mont_mul(M, acc, acc, sel);
    }
    uint64_t one[HL] = {1};
    mont_mul(M, r, acc, one);
    rsa_wipe(tab, sizeof tab);
    rsa_wipe(acc, sizeof acc);
    rsa_wipe(sel, sizeof sel);
}

/* ------------------------------------------------------------- primes */

static void init_small_primes(uint32_t *list, int *count) {
    int c = 0;
    for (uint32_t v = 3; v < 2048; v += 2) {
        int prime = 1;
        for (uint32_t d = 3; d * d <= v; d += 2) {
            if (v % d == 0) {
                prime = 0;
                break;
            }
        }
        if (prime) list[c++] = v;
    }
    *count = c;
}

/* 64 Miller-Rabin rounds with stream bases; w odd, top bit set. */
static int miller_rabin(Drbg *g, const uint64_t w[HL]) {
    Mont M;
    mont_init(&M, w);
    uint64_t wm1[HL], m[HL], minus_one[HL];
    uint64_t one_l[HL] = {1};
    sub_n(wm1, w, one_l, HL);
    sub_n(minus_one, w, M.one, HL); /* (w - 1) * R mod w */
    int a = 0;
    while (!((wm1[a / 64] >> (a % 64)) & 1)) ++a;
    /* m = (w - 1) >> a */
    for (int i = 0; i < HL; ++i) {
        int src = i + a / 64, sh = a % 64;
        uint64_t lo = src < HL ? wm1[src] >> sh : 0;
        uint64_t hi = (sh && src + 1 < HL) ? wm1[src + 1] << (64 - sh) : 0;
        m[i] = lo | hi;
    }
    int ok = 1;
    for (int round = 0; round < 64 && ok; ++round) {
        uint8_t bb[128];
        uint64_t b[HL];
        for (;;) {
            drbg_bytes(g, bb, 128);
            bb[0] = 0;
            from_be(b, HL, bb);
            int small = 1;
            for (int i = 1; i < HL; ++i) small &= b[i] == 0;
            if (!(small && b[0] < 2)) break;
        }
        uint64_t z[HL], zm[HL];
        mont_pow(&M, z, b, m);
        mont_mul(&M, zm, z, M.rr); /* back to Montgomery form for the comparisons */
        int pass = cmp_n(zm, M.one, HL) == 0 || cmp_n(zm, minus_one, HL) == 0;
        for (int j = 1; j < a && !pass; ++j) {
            mont_mul(&M, zm, zm, zm);
            if (cmp_n(zm, minus_one, HL) == 0) {
                pass = 1;
                break;
            }
            if (cmp_n(zm, M.one, HL) == 0) break;
        }
        if (!pass) ok = 0;
        rsa_wipe(bb, sizeof bb);
        rsa_wipe(b, sizeof b);
        rsa_wipe(z, sizeof z);
        rsa_wipe(zm, sizeof zm);
    }
    rsa_wipe(&M, sizeof M);
    rsa_wipe(m, sizeof m);
    rsa_wipe(wm1, sizeof wm1);
    rsa_wipe(minus_one, sizeof minus_one);
    return ok;
}

/* One 1024-bit prime from the stream; `other` (when not NULL) is p, and q must differ from it
 * by more than 2^924. */
static void gen_prime(Drbg *g, uint64_t out[HL], const uint64_t *other, const uint32_t *primes, int nprimes) {
    uint8_t cb[128];
    for (;;) {
        drbg_bytes(g, cb, 128);
        cb[0] |= 0xC0;
        cb[127] |= 1;
        uint64_t c[HL];
        from_be(c, HL, cb);
        int found = mod_small(c, HL, RSA_E) != 1;
        if (found && other) {
            uint64_t d[HL];
            if (cmp_n(c, other, HL) >= 0) {
                sub_n(d, c, other, HL);
            } else {
                sub_n(d, other, c, HL);
            }
            found = bit_len(d, HL) > 924;
            rsa_wipe(d, sizeof d);
        }
        for (int i = 0; i < nprimes && found; ++i) found = mod_small(c, HL, primes[i]) != 0;
        if (found) found = miller_rabin(g, c);
        if (found) memcpy(out, c, sizeof c);
        rsa_wipe(c, sizeof c);
        if (found) break;
    }
    rsa_wipe(cb, sizeof cb);
}

/* (1 + m * (e - u)) / e with u = (m mod e)^-1 mod e: the inverse of e modulo m (n limbs). */
static void inv_e_mod(uint64_t *r, const uint64_t *mod, size_t n) {
    uint32_t t = mod_small(mod, n, RSA_E);
    uint64_t u = 1, b = t, ex = RSA_E - 2;
    while (ex) {
        if (ex & 1) u = u * b % RSA_E;
        b = b * b % RSA_E;
        ex >>= 1;
    }
    uint64_t k = RSA_E - u;
    uint64_t tmp[NL + 1];
    tmp[n] = mul_small_add(tmp, mod, n, k, 1);
    div_small(tmp, n + 1, RSA_E);
    memcpy(r, tmp, n * sizeof(uint64_t));
    rsa_wipe(tmp, sizeof tmp);
}

int32_t pion_crypto_accel_rsa2048_available(void) {
    return 1;
}

/* out (1152 bytes, big-endian): n (256) || d (256) || p || q || dp || dq || qinv (128 each).
 * Returns 1, or 0 without writing when a pointer is NULL or seed_len < 32. */
int32_t pion_crypto_accel_rsa2048_generate(uint8_t *out, const uint8_t *seed, int32_t seed_len) {
    if (!out || !seed || seed_len < 32) return 0;
    uint32_t primes[400];
    int nprimes;
    init_small_primes(primes, &nprimes);
    Drbg g = {seed, seed_len, 0, {0}, 32};
    uint64_t p[HL], q[HL];
    gen_prime(&g, p, NULL, primes, nprimes);
    gen_prime(&g, q, p, primes, nprimes);
    if (cmp_n(p, q, HL) < 0) {
        uint64_t t[HL];
        memcpy(t, p, sizeof t);
        memcpy(p, q, sizeof t);
        memcpy(q, t, sizeof t);
        rsa_wipe(t, sizeof t);
    }
    uint64_t n[NL], phi[NL], pm1[HL], qm1[HL], d[NL], dp[HL], dq[HL], qinv[HL];
    uint64_t one_l[HL] = {1};
    memset(n, 0, sizeof n);
    for (int i = 0; i < HL; ++i) {
        rsa_u128 c = 0;
        for (int j = 0; j < HL; ++j) {
            c += (rsa_u128)p[i] * q[j] + n[i + j];
            n[i + j] = (uint64_t)c;
            c >>= 64;
        }
        n[i + HL] = (uint64_t)c;
    }
    sub_n(pm1, p, one_l, HL);
    sub_n(qm1, q, one_l, HL);
    memset(phi, 0, sizeof phi);
    for (int i = 0; i < HL; ++i) {
        rsa_u128 c = 0;
        for (int j = 0; j < HL; ++j) {
            c += (rsa_u128)pm1[i] * qm1[j] + phi[i + j];
            phi[i + j] = (uint64_t)c;
            c >>= 64;
        }
        phi[i + HL] = (uint64_t)c;
    }
    inv_e_mod(d, phi, NL);
    inv_e_mod(dp, pm1, HL);
    inv_e_mod(dq, qm1, HL);
    /* qinv = q^(p - 2) mod p; q < p here. */
    {
        Mont M;
        mont_init(&M, p);
        uint64_t two[HL] = {2}, pm2[HL];
        sub_n(pm2, p, two, HL);
        mont_pow(&M, qinv, q, pm2);
        rsa_wipe(&M, sizeof M);
        rsa_wipe(pm2, sizeof pm2);
    }
    to_be(out, n, NL);
    to_be(out + 256, d, NL);
    to_be(out + 512, p, HL);
    to_be(out + 640, q, HL);
    to_be(out + 768, dp, HL);
    to_be(out + 896, dq, HL);
    to_be(out + 1024, qinv, HL);
    rsa_wipe(&g, sizeof g);
    rsa_wipe(p, sizeof p);
    rsa_wipe(q, sizeof q);
    rsa_wipe(phi, sizeof phi);
    rsa_wipe(pm1, sizeof pm1);
    rsa_wipe(qm1, sizeof qm1);
    rsa_wipe(d, sizeof d);
    rsa_wipe(dp, sizeof dp);
    rsa_wipe(dq, sizeof dq);
    rsa_wipe(qinv, sizeof qinv);
    return 1;
}

#else

int32_t pion_crypto_accel_rsa2048_available(void) {
    return 0;
}

int32_t pion_crypto_accel_rsa2048_generate(uint8_t *out, const uint8_t *seed, int32_t seed_len) {
    (void)out; (void)seed; (void)seed_len;
    return 0;
}

#endif
