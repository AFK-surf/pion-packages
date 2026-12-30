#include <stdint.h>
#include <stddef.h>
#include <string.h>

/* Process-wide CPU feature cache: relaxed atomics (every racing writer stores the same value). */
#ifndef PION_FEATURE_CACHE
#define PION_FEATURE_CACHE
#if defined(__GNUC__) || defined(__clang__)
#define FEATURE_VAR(name) static int32_t name = -1
#define FEATURE_LOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#define FEATURE_STORE(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELAXED)
#else
/* MSVC: aligned volatile 32-bit accesses are atomic on x86-64 and arm64. */
#define FEATURE_VAR(name) static volatile int32_t name = -1
#define FEATURE_LOAD(x) (x)
#define FEATURE_STORE(x, v) ((x) = (v))
#endif
#endif

#if defined(__x86_64__) || defined(_M_X64)
#include "aes_x86.h"
#else
#include "aes_arm.h"
#endif

enum { BLOCK = 16, HASH_OFFSET = 15 * BLOCK };

/* CPUID can trap to the hypervisor in a VM, so detect once per process: -1 unknown,
 * otherwise the cached answer. Concurrent first calls store the same value. */
FEATURE_VAR(accel_cached);

int32_t pion_crypto_accel_available(void) {
    int32_t v = FEATURE_LOAD(accel_cached);
    if (v < 0) {
        v = cpu_has_crypto() ? 1 : 0;
        FEATURE_STORE(accel_cached, v);
    }
    return v;
}

void pion_crypto_accel_erase(uint8_t *p, int32_t n) {
    volatile uint8_t *out = p;
    for (int32_t i = 0; i < n; ++i) {
        out[i] = 0;
    }
}

static inline uint32_t read_le32(const uint8_t *p) {
    return (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
}

static inline void write_le32(uint8_t *p, uint32_t x) {
    for (unsigned i = 0; i < 4; ++i) {
        p[i] = (uint8_t)(x >> (8 * i));
    }
}

static inline uint32_t reverse32(uint32_t x) {
    return (x >> 24) | ((x >> 8) & 0x0000ff00u) | ((x << 8) & 0x00ff0000u) | (x << 24);
}

#if defined(__GNUC__) || defined(__clang__)
#define GCM_INLINE inline __attribute__((always_inline))
#else
#define GCM_INLINE __forceinline
#endif

/* Erase a 16-byte stack block with two 64-bit stores the compiler keeps. */
static inline void wipe16(void *p) {
    volatile uint64_t *w = (volatile uint64_t *)p;
    w[0] = 0;
    w[1] = 0;
}

typedef union {
    uint8_t b[BLOCK];
    uint64_t q[2];
} Block;

typedef struct {
    Vec a, b, c, d;
} FourBlocks;

static inline CRYPTO_TARGET FourBlocks encrypt_blocks(
    const uint8_t *schedule, int rounds, FourBlocks v, int count
) {
    Vec rk = load16(schedule);
    v.a = aes_begin(v.a, rk);
    if (count == 4) {
        v.b = aes_begin(v.b, rk);
        v.c = aes_begin(v.c, rk);
        v.d = aes_begin(v.d, rk);
    }
#if defined(__x86_64__) || defined(_M_X64)
    const int last_round = rounds;
#else
    const int last_round = rounds - 1;
#endif
    for (int r = 1; r < last_round; ++r) {
        rk = load16(schedule + r * BLOCK);
        v.a = aes_round(v.a, rk);
        if (count == 4) {
            v.b = aes_round(v.b, rk);
            v.c = aes_round(v.c, rk);
            v.d = aes_round(v.d, rk);
        }
    }
    rk = load16(schedule + rounds * BLOCK);
#if defined(__x86_64__) || defined(_M_X64)
#define AES_FINAL(x) aes_last((x), rk)
#else
    Vec penultimate = load16(schedule + (rounds - 1) * BLOCK);
#define AES_FINAL(x) aes_last((x), penultimate, rk)
#endif
    v.a = AES_FINAL(v.a);
    if (count == 4) {
        v.b = AES_FINAL(v.b);
        v.c = AES_FINAL(v.c);
        v.d = AES_FINAL(v.d);
    }
#undef AES_FINAL
    return v;
}

static inline CRYPTO_TARGET Vec encrypt_one(const uint8_t *schedule, int rounds, Vec x) {
    const Vec zero = vec_make(0, 0);
    FourBlocks input = {x, zero, zero, zero};
    return encrypt_blocks(schedule, rounds, input, 1).a;
}

/* GHASH works on field elements: `gf_in` maps a wire block into the field representation of
 * the target (aes_x86.h: byte-reversed POLYVAL domain; aes_arm.h: bits reflected within bytes)
 * and `gf_fold` reduces a 256-bit carry-less product. The hash-key powers are stored in that
 * representation at schedule[HASH_OFFSET..HASH_OFFSET + 128): H^1 .. H^8. */
typedef struct {
    Vec low, high, cross;
} Product;

/* A hash-key power with the XOR of its halves for the Karatsuba middle product. */
typedef struct {
    Vec h, hs;
} Power;

static inline CRYPTO_TARGET Power power_of(Vec h) {
    Power p = {h, vxor(h, swap64(h))};
    return p;
}

static inline CRYPTO_TARGET Product product(Vec a, Power b) {
    Product p = {mul_lo(a, b.h), mul_hi(a, b.h), mul_lo(vxor(a, swap64(a)), b.hs)};
    return p;
}

static inline CRYPTO_TARGET Product combine(Product a, Product b) {
    Product p = {vxor(a.low, b.low), vxor(a.high, b.high), vxor(a.cross, b.cross)};
    return p;
}

static inline CRYPTO_TARGET Vec reduce(Product p) {
    Vec middle = vxor(p.cross, vxor(p.low, p.high));
    return gf_fold(vxor(p.low, up64(middle)), vxor(p.high, down64(middle)));
}

static inline CRYPTO_TARGET Vec multiply(Vec a, Vec b) {
    return reduce(product(a, power_of(b)));
}

/* pw[k - 1] = H^k for k = 1..8. */
static inline CRYPTO_TARGET void load_powers(const uint8_t *schedule, Power pw[8]) {
    for (int k = 0; k < 8; ++k) pw[k] = power_of(load16(schedule + HASH_OFFSET + k * BLOCK));
}

CRYPTO_TARGET void pion_crypto_accel_expand(uint8_t *schedule, const uint8_t *key, int32_t rounds) {
    const int nk = rounds - 6;
    memcpy(schedule, key, (size_t)nk * 4);
    uint32_t rcon = 1;
    for (int i = nk; i < (rounds + 1) * 4; ++i) {
        uint32_t word = read_le32(schedule + (i - 1) * 4);
        if (i % nk == 0) {
            word = aes_subword((word >> 8) | (word << 24)) ^ rcon;
            rcon = (rcon << 1) ^ ((rcon >> 7) * 0x11b);
        } else if (nk == 8 && i % nk == 4) {
            word = aes_subword(word);
        }
        write_le32(schedule + i * 4, read_le32(schedule + (i - nk) * 4) ^ word);
    }

    /* H^1 .. H^8 for the aggregated GHASH. */
    Vec h = gf_key(encrypt_one(schedule, rounds, vec_make(0, 0)));
    Vec p = h;
    for (int i = 0; i < 8; ++i) {
        store16(schedule + HASH_OFFSET + i * BLOCK, p);
        p = multiply(p, h);
    }
}

/* state' = ((state + g[0]) H^count + g[1] H^(count - 1) + ... + g[count - 1] H) with one
 * reduction; 1 <= count <= 8. */
static inline CRYPTO_TARGET Vec ghash_blocks(Vec state, const Power pw[8], const Vec *g, int count) {
    Product acc = product(vxor(state, g[0]), pw[count - 1]);
    for (int j = 1; j < count; ++j) acc = combine(acc, product(g[j], pw[count - 1 - j]));
    return reduce(acc);
}

/* GHASH of n bytes at `data`, the last block zero-padded. */
static inline CRYPTO_TARGET Vec ghash(Vec state, const Power pw[8], const uint8_t *data, size_t n) {
    Vec g[8];
    while (n >= 8 * BLOCK) {
        for (int j = 0; j < 8; ++j) g[j] = gf_in(load16(data + j * BLOCK));
        state = ghash_blocks(state, pw, g, 8);
        data += 8 * BLOCK;
        n -= 8 * BLOCK;
    }
    if (n != 0) {
        int count = 0;
        for (; n >= BLOCK; data += BLOCK, n -= BLOCK) g[count++] = gf_in(load16(data));
        if (n != 0) {
            Block tail = {{0}};
            memcpy(tail.b, data, n);
            g[count++] = gf_in(load16(tail.b));
            wipe16(tail.b);
        }
        state = ghash_blocks(state, pw, g, count);
    }
    return state;
}

/* The 12-byte nonce in bytes 0..11, a zero counter. */
static inline CRYPTO_TARGET Vec nonce_block(const uint8_t *nonce) {
    uint64_t lo;
    uint32_t hi;
    memcpy(&lo, nonce, 8);
    memcpy(&hi, nonce + 8, 4);
    return vec_make(lo, hi);
}

static inline CRYPTO_TARGET Vec counter_block(Vec base, uint32_t counter) {
    return vxor(base, vec_make(0, (uint64_t)reverse32(counter) << 32));
}

/* XOR keystream block `ks` into the r < 16 bytes at p; returns the zero-padded result. */
static inline CRYPTO_TARGET Vec xor_partial(uint8_t *p, size_t r, Vec ks) {
    Block t = {{0}};
    memcpy(t.b, p, r);
    store16(t.b, vxor(load16(t.b), ks));
    memcpy(p, t.b, r);
    memset(t.b + r, 0, BLOCK - r);
    Vec out = load16(t.b);
    wipe16(t.b);
    return out;
}

static inline CRYPTO_TARGET void ctr_from(
    const uint8_t *schedule, int rounds, Vec base, uint8_t *buf, size_t n, uint32_t counter
) {
    while (n >= 4 * BLOCK) {
        FourBlocks inputs = {
            counter_block(base, counter),
            counter_block(base, counter + 1),
            counter_block(base, counter + 2),
            counter_block(base, counter + 3)
        };
        FourBlocks stream = encrypt_blocks(schedule, rounds, inputs, 4);
        store16(buf, vxor(load16(buf), stream.a));
        store16(buf + BLOCK, vxor(load16(buf + BLOCK), stream.b));
        store16(buf + 2 * BLOCK, vxor(load16(buf + 2 * BLOCK), stream.c));
        store16(buf + 3 * BLOCK, vxor(load16(buf + 3 * BLOCK), stream.d));
        counter += 4;
        buf += 4 * BLOCK;
        n -= 4 * BLOCK;
    }
    while (n >= BLOCK) {
        Vec stream = encrypt_one(schedule, rounds, counter_block(base, counter++));
        store16(buf, vxor(load16(buf), stream));
        buf += BLOCK;
        n -= BLOCK;
    }
    if (n != 0) {
        (void)xor_partial(buf, n, encrypt_one(schedule, rounds, counter_block(base, counter)));
    }
}

static inline CRYPTO_TARGET void ctr(
    const uint8_t *schedule, int rounds, Vec base, uint8_t *buf, size_t n
) {
    ctr_from(schedule, rounds, base, buf, n, 2);
}

static inline CRYPTO_TARGET Vec finish_tag(
    const uint8_t *schedule, int rounds, Vec base, const Power pw[8], Vec state, size_t aad_len, size_t n
) {
    Vec lengths = gf_lengths((uint64_t)aad_len * 8, (uint64_t)n * 8);
    state = ghash_blocks(state, pw, &lengths, 1);
    return vxor(encrypt_one(schedule, rounds, counter_block(base, 1)), gf_out(state));
}

/* Keep the fallback tag computation shared across the overlap and two-pass paths. */
#if defined(__GNUC__) || defined(__clang__)
__attribute__((noinline))
#endif
static CRYPTO_TARGET Vec tag(
    const uint8_t *schedule, int rounds, Vec base, const uint8_t *aad, size_t aad_len,
    const uint8_t *buf, size_t n
) {
    Power pw[8];
    load_powers(schedule, pw);
    Vec state = ghash(vec_make(0, 0), pw, aad, aad_len);
    state = ghash(state, pw, buf, n);
    return finish_tag(schedule, rounds, base, pw, state, aad_len, n);
}

CRYPTO_TARGET void pion_crypto_accel_tag(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
    int32_t aad_len, const uint8_t *buf, int32_t n, uint8_t *out
) {
    store16(out, tag(schedule, rounds, nonce_block(nonce), aad, (size_t)aad_len, buf, (size_t)n));
}

/* One AES block under an expanded schedule (QUIC header protection, RFC 9001 §5.4.3). */
CRYPTO_TARGET void pion_crypto_accel_encrypt_block(
    const uint8_t *schedule, int32_t rounds, const uint8_t *in, uint8_t *out
) {
    store16(out, encrypt_one(schedule, rounds, load16(in)));
}

CRYPTO_TARGET void pion_crypto_accel_ctr(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, uint8_t *buf, int32_t n
) {
    ctr(schedule, rounds, nonce_block(nonce), buf, (size_t)n);
}

CRYPTO_TARGET void pion_crypto_accel_seal(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
    int32_t aad_len, uint8_t *buf, int32_t n
) {
    // Snapshot the nonce before modifying the buffer. Read AAD in the same
    // order as the software in-place path, including when it aliases buf.
    Vec base = nonce_block(nonce);
    ctr(schedule, rounds, base, buf, (size_t)n);
    store16(buf + n, tag(schedule, rounds, base, aad, (size_t)aad_len, buf, (size_t)n));
}

/* ---- Single-pass AES-GCM over 128-byte chunks: eight AES blocks in flight and one
 * aggregated GHASH reduction per chunk (H^8 .. H^1). The ciphertext stays in registers
 * between the CTR XOR and GHASH, and each chunk's AES rounds are interleaved with the
 * carry-less multiplications of independent GHASH input (the previous chunk's ciphertext
 * when sealing, the same chunk's ciphertext when opening). */

#if defined(__x86_64__) || defined(_M_X64)
#define AES_LAST_ROUND(rounds) (rounds)
#else
#define AES_LAST_ROUND(rounds) ((rounds) - 1)
#endif

/* x[0..8) = AES(x[j]); returns the reduced GHASH of (state + g[0]) H^8 + ... + g[7] H with
 * the multiplications issued between the AES rounds. `rounds` is a constant at each call. */
static GCM_INLINE CRYPTO_TARGET Vec aes8_ghash8(
    const uint8_t *schedule, const int rounds, Vec x[8], Vec state, const Vec g[8], const Power pw[8]
) {
    Vec rk = load16(schedule);
    for (int j = 0; j < 8; ++j) x[j] = aes_begin(x[j], rk);
    Product acc = product(vxor(state, g[0]), pw[7]);
    for (int r = 1; r < AES_LAST_ROUND(rounds); ++r) {
        rk = load16(schedule + r * BLOCK);
        for (int j = 0; j < 8; ++j) x[j] = aes_round(x[j], rk);
        if (r < 8) acc = combine(acc, product(g[r], pw[7 - r]));
    }
    rk = load16(schedule + rounds * BLOCK);
#if defined(__x86_64__) || defined(_M_X64)
    for (int j = 0; j < 8; ++j) x[j] = aes_last(x[j], rk);
#else
    Vec penultimate = load16(schedule + (rounds - 1) * BLOCK);
    for (int j = 0; j < 8; ++j) x[j] = aes_last(x[j], penultimate, rk);
#endif
    return reduce(acc);
}

static GCM_INLINE CRYPTO_TARGET void counters8(Vec base, uint32_t counter, Vec x[8]) {
    for (int j = 0; j < 8; ++j) x[j] = counter_block(base, counter + (uint32_t)j);
}

static GCM_INLINE CRYPTO_TARGET void encrypt8(const uint8_t *schedule, int rounds, Vec x[8]) {
    Vec rk = load16(schedule);
    for (int j = 0; j < 8; ++j) x[j] = aes_begin(x[j], rk);
    for (int r = 1; r < AES_LAST_ROUND(rounds); ++r) {
        rk = load16(schedule + r * BLOCK);
        for (int j = 0; j < 8; ++j) x[j] = aes_round(x[j], rk);
    }
    rk = load16(schedule + rounds * BLOCK);
#if defined(__x86_64__) || defined(_M_X64)
    for (int j = 0; j < 8; ++j) x[j] = aes_last(x[j], rk);
#else
    Vec penultimate = load16(schedule + (rounds - 1) * BLOCK);
    for (int j = 0; j < 8; ++j) x[j] = aes_last(x[j], penultimate, rk);
#endif
}

/* Seals the full 128-byte chunks of p[0..n) from counter 2 on; returns the GHASH state with
 * every chunk hashed and sets *done to the bytes processed. */
static GCM_INLINE CRYPTO_TARGET Vec seal_chunks(
    const uint8_t *schedule, const int rounds, const Power pw[8], Vec base, Vec state,
    uint8_t *p, size_t n, size_t *done
) {
    size_t off = 0;
    if (n < 8 * BLOCK) {
        *done = 0;
        return state;
    }
    Vec x[8], g[8];
    uint32_t counter = 2;
    counters8(base, counter, x);
    encrypt8(schedule, rounds, x);
    for (;;) {
        for (int j = 0; j < 8; ++j) {
            Vec c = vxor(load16(p + off + j * BLOCK), x[j]);
            store16(p + off + j * BLOCK, c);
            g[j] = gf_in(c);
        }
        off += 8 * BLOCK;
        counter += 8;
        if (n - off < 8 * BLOCK) break;
        counters8(base, counter, x);
        state = aes8_ghash8(schedule, rounds, x, state, g, pw);
    }
    *done = off;
    return ghash_blocks(state, pw, g, 8);
}

static GCM_INLINE CRYPTO_TARGET Vec open_chunks(
    const uint8_t *schedule, const int rounds, const Power pw[8], Vec base, Vec state,
    uint8_t *p, size_t n, size_t *done
) {
    size_t off = 0;
    uint32_t counter = 2;
    while (n - off >= 8 * BLOCK) {
        Vec x[8], c[8], g[8];
        for (int j = 0; j < 8; ++j) {
            c[j] = load16(p + off + j * BLOCK);
            g[j] = gf_in(c[j]);
        }
        counters8(base, counter, x);
        state = aes8_ghash8(schedule, rounds, x, state, g, pw);
        for (int j = 0; j < 8; ++j) store16(p + off + j * BLOCK, vxor(c[j], x[j]));
        counter += 8;
        off += 8 * BLOCK;
    }
    *done = off;
    return state;
}

static CRYPTO_TARGET Vec seal_chunks_any(
    const uint8_t *schedule, int rounds, const Power pw[8], Vec base, Vec state, uint8_t *p, size_t n, size_t *done
) {
    if (rounds == 10) return seal_chunks(schedule, 10, pw, base, state, p, n, done);
    if (rounds == 12) return seal_chunks(schedule, 12, pw, base, state, p, n, done);
    return seal_chunks(schedule, 14, pw, base, state, p, n, done);
}

static CRYPTO_TARGET Vec open_chunks_any(
    const uint8_t *schedule, int rounds, const Power pw[8], Vec base, Vec state, uint8_t *p, size_t n, size_t *done
) {
    if (rounds == 10) return open_chunks(schedule, 10, pw, base, state, p, n, done);
    if (rounds == 12) return open_chunks(schedule, 12, pw, base, state, p, n, done);
    return open_chunks(schedule, 14, pw, base, state, p, n, done);
}

/* Finish the last 1..127 bytes and return the tag. Use a spare lane for J0
 * unless all four or all eight lanes carry payload counters. */
static CRYPTO_TARGET Vec finish_fused_tag(
    const uint8_t *schedule, int rounds, const Power pw[8], Vec base, Vec state, uint8_t *p,
    size_t left, uint32_t counter, int sealing, Vec lengths
) {
    const int count = (int)((left + BLOCK - 1) / BLOCK);
    const size_t partial = left % BLOCK;
    const int full = (int)(left / BLOCK);
    Vec ks[8], g[8];
    Vec j0 = counter_block(base, 1);
    Vec mask;
    if (count <= 4) {
        FourBlocks a = {
            counter_block(base, counter), counter_block(base, counter + 1),
            counter_block(base, counter + 2), count == 4 ? counter_block(base, counter + 3) : j0
        };
        a = encrypt_blocks(schedule, rounds, a, 4);
        ks[0] = a.a; ks[1] = a.b; ks[2] = a.c;
        ks[3] = a.d;
        mask = count == 4 ? encrypt_one(schedule, rounds, j0) : a.d;
    } else {
        counters8(base, counter, ks);
        if (count < 8) ks[7] = j0;
        encrypt8(schedule, rounds, ks);
        mask = count < 8 ? ks[7] : encrypt_one(schedule, rounds, j0);
    }
    for (int j = 0; j < full; ++j) {
        Vec in = load16(p + j * BLOCK);
        Vec out = vxor(in, ks[j]);
        store16(p + j * BLOCK, out);
        g[j] = gf_in(sealing ? out : in);
    }
    if (partial) {
        uint8_t *q = p + (size_t)full * BLOCK;
        if (sealing) {
            g[full] = gf_in(xor_partial(q, partial, ks[full]));
        } else {
            Block t = {{0}};
            memcpy(t.b, q, partial);
            g[full] = gf_in(load16(t.b));
            (void)xor_partial(q, partial, ks[full]);
        }
    }
    if (count < 8) g[count] = lengths;
    state = ghash_blocks(state, pw, g, count < 8 ? count + 1 : count);
    if (count == 8) state = ghash_blocks(state, pw, &lengths, 1);
    return vxor(mask, gf_out(state));
}

/* Address ranges compared as integers: relational `<` between unrelated objects is undefined. */
static int overlaps(const uint8_t *a, size_t an, const uint8_t *b, size_t bn) {
    uintptr_t x = (uintptr_t)a, y = (uintptr_t)b;
    return an != 0 && bn != 0 && x < y + bn && y < x + an;
}

#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>
#define WIDE_TARGET __attribute__((target("avx2,vaes,vpclmulqdq,aes,pclmul,ssse3")))
#define HAVE_WIDE 1

/* VAES + VPCLMULQDQ on 256-bit registers: two blocks per instruction. Needs AVX2, VAES,
 * VPCLMULQDQ and OS support for the YMM state. */
static int cpu_has_wide(void) {
#if defined(_MSC_VER)
    /* Clang targeting MSVC: <intrin.h> has no <cpuid.h> helpers. */
    int regs[4];
    __cpuid(regs, 0);
    if (regs[0] < 7) return 0;
    __cpuid(regs, 1);
    const unsigned ecx1 = (unsigned)regs[2];
    if (!((ecx1 >> 27) & 1) || !((ecx1 >> 28) & 1)) return 0; /* OSXSAVE, AVX */
    if ((_xgetbv(0) & 6) != 6) return 0;
    __cpuidex(regs, 7, 0);
    const unsigned ebx = (unsigned)regs[1], ecx = (unsigned)regs[2];
#else
    unsigned eax, ebx, ecx, edx;
    if (!__get_cpuid(1, &eax, &ebx, &ecx, &edx)) return 0;
    if (!((ecx >> 27) & 1) || !((ecx >> 28) & 1)) return 0; /* OSXSAVE, AVX */
    unsigned lo, hi;
    __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
    if ((lo & 6) != 6) return 0;
    if (!__get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx)) return 0;
#endif
    return ((ebx >> 5) & 1) && ((ecx >> 9) & 1) && ((ecx >> 10) & 1);
}

FEATURE_VAR(wide_cached);

static int use_wide(void) {
    int32_t v = FEATURE_LOAD(wide_cached);
    if (v < 0) {
        v = cpu_has_wide() ? 1 : 0;
        FEATURE_STORE(wide_cached, v);
    }
    return v;
}

typedef __m256i Wide;

static inline WIDE_TARGET Wide wide_pair(Vec lo, Vec hi) {
    return _mm256_inserti128_si256(_mm256_castsi128_si256(lo), hi, 1);
}

static inline WIDE_TARGET Wide wide_in(Wide x) {
    const Wide reverse = _mm256_set_epi8(
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15);
    return _mm256_shuffle_epi8(x, reverse);
}

/* hp[j] = (H^(8-2j), H^(7-2j)) and the XOR of their halves. */
typedef struct {
    Wide h[4], hs[4];
} WidePowers;

static inline WIDE_TARGET void wide_powers(const uint8_t *h, WidePowers *w) {
    for (int j = 0; j < 4; ++j) {
        w->h[j] = wide_pair(load16(h + (7 - 2 * j) * BLOCK), load16(h + (6 - 2 * j) * BLOCK));
        w->hs[j] = _mm256_xor_si256(w->h[j], _mm256_shuffle_epi32(w->h[j], 0x4e));
    }
}

typedef struct {
    Wide lo, hi, cross;
} WideProduct;

static inline WIDE_TARGET WideProduct wide_product(Wide d, Wide h, Wide hs) {
    WideProduct p = {
        _mm256_clmulepi64_epi128(d, h, 0x00),
        _mm256_clmulepi64_epi128(d, h, 0x11),
        _mm256_clmulepi64_epi128(_mm256_xor_si256(d, _mm256_shuffle_epi32(d, 0x4e)), hs, 0x00),
    };
    return p;
}

static inline WIDE_TARGET void wide_accumulate(WideProduct *acc, WideProduct p) {
    acc->lo = _mm256_xor_si256(acc->lo, p.lo);
    acc->hi = _mm256_xor_si256(acc->hi, p.hi);
    acc->cross = _mm256_xor_si256(acc->cross, p.cross);
}

static inline WIDE_TARGET Vec wide_reduce(WideProduct a) {
    Product p = {
        vxor(_mm256_castsi256_si128(a.lo), _mm256_extracti128_si256(a.lo, 1)),
        vxor(_mm256_castsi256_si128(a.hi), _mm256_extracti128_si256(a.hi, 1)),
        vxor(_mm256_castsi256_si128(a.cross), _mm256_extracti128_si256(a.cross, 1)),
    };
    return reduce(p);
}

/* Zero-extend: the upper half of _mm256_castsi128_si256 is undefined. */
static inline WIDE_TARGET Wide wide_low(Vec x) {
    return _mm256_inserti128_si256(_mm256_setzero_si256(), x, 0);
}

static inline WIDE_TARGET void wide_counters(Vec base, uint32_t counter, Wide x[4]) {
    for (int j = 0; j < 4; ++j) {
        x[j] = wide_pair(counter_block(base, counter + 2 * (uint32_t)j), counter_block(base, counter + 2 * (uint32_t)j + 1));
    }
}

/* x[0..4) = AES(x[j]) with the GHASH of (state + g[0]) .. g[3] (eight blocks) issued
 * between the rounds; returns the reduced state. */
static GCM_INLINE WIDE_TARGET Vec wide_aes8_ghash8(
    const uint8_t *schedule, const int rounds, Wide x[4], Vec state, const Wide g[4], const WidePowers *w
) {
    Wide rk = _mm256_broadcastsi128_si256(load16(schedule));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_xor_si256(x[j], rk);
    WideProduct acc = wide_product(_mm256_xor_si256(g[0], wide_low(state)), w->h[0], w->hs[0]);
    for (int r = 1; r < rounds; ++r) {
        rk = _mm256_broadcastsi128_si256(load16(schedule + r * BLOCK));
        for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenc_epi128(x[j], rk);
        if (r < 4) wide_accumulate(&acc, wide_product(g[r], w->h[r], w->hs[r]));
    }
    rk = _mm256_broadcastsi128_si256(load16(schedule + rounds * BLOCK));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenclast_epi128(x[j], rk);
    return wide_reduce(acc);
}

static GCM_INLINE WIDE_TARGET void wide_aes8(const uint8_t *schedule, const int rounds, Wide x[4]) {
    Wide rk = _mm256_broadcastsi128_si256(load16(schedule));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_xor_si256(x[j], rk);
    for (int r = 1; r < rounds; ++r) {
        rk = _mm256_broadcastsi128_si256(load16(schedule + r * BLOCK));
        for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenc_epi128(x[j], rk);
    }
    rk = _mm256_broadcastsi128_si256(load16(schedule + rounds * BLOCK));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenclast_epi128(x[j], rk);
}

static inline WIDE_TARGET Vec wide_ghash8(Vec state, const Wide g[4], const WidePowers *w) {
    WideProduct acc = wide_product(_mm256_xor_si256(g[0], wide_low(state)), w->h[0], w->hs[0]);
    for (int j = 1; j < 4; ++j) wide_accumulate(&acc, wide_product(g[j], w->h[j], w->hs[j]));
    return wide_reduce(acc);
}

static GCM_INLINE WIDE_TARGET Vec wide_seal_chunks(
    const uint8_t *schedule, const int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done
) {
    size_t off = 0;
    if (n < 8 * BLOCK) {
        *done = 0;
        return state;
    }
    WidePowers w;
    wide_powers(schedule + HASH_OFFSET, &w);
    Wide x[4], g[4];
    uint32_t counter = 2;
    wide_counters(base, counter, x);
    wide_aes8(schedule, rounds, x);
    for (;;) {
        for (int j = 0; j < 4; ++j) {
            __m256i *q = (__m256i *)(void *)(p + off + 32 * j);
            Wide c = _mm256_xor_si256(_mm256_loadu_si256(q), x[j]);
            _mm256_storeu_si256(q, c);
            g[j] = wide_in(c);
        }
        off += 8 * BLOCK;
        counter += 8;
        if (n - off < 8 * BLOCK) break;
        wide_counters(base, counter, x);
        state = wide_aes8_ghash8(schedule, rounds, x, state, g, &w);
    }
    state = wide_ghash8(state, g, &w);
    *done = off;
    return state;
}

static GCM_INLINE WIDE_TARGET Vec wide_open_chunks(
    const uint8_t *schedule, const int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done
) {
    WidePowers w;
    wide_powers(schedule + HASH_OFFSET, &w);
    uint32_t counter = 2;
    size_t off = 0;
    while (n - off >= 8 * BLOCK) {
        Wide x[4], c[4], g[4];
        for (int j = 0; j < 4; ++j) {
            c[j] = _mm256_loadu_si256((const __m256i *)(const void *)(p + off + 32 * j));
            g[j] = wide_in(c[j]);
        }
        wide_counters(base, counter, x);
        state = wide_aes8_ghash8(schedule, rounds, x, state, g, &w);
        for (int j = 0; j < 4; ++j) {
            _mm256_storeu_si256((__m256i *)(void *)(p + off + 32 * j), _mm256_xor_si256(c[j], x[j]));
        }
        counter += 8;
        off += 8 * BLOCK;
    }
    *done = off;
    return state;
}

/* Returns the GHASH state after the full 128-byte chunks; *done gets the bytes processed. */
static WIDE_TARGET Vec wide_seal(const uint8_t *schedule, int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done) {
    if (rounds == 10) state = wide_seal_chunks(schedule, 10, base, state, p, n, done);
    else if (rounds == 12) state = wide_seal_chunks(schedule, 12, base, state, p, n, done);
    else state = wide_seal_chunks(schedule, 14, base, state, p, n, done);
    _mm256_zeroupper();
    return state;
}

static WIDE_TARGET Vec wide_open(const uint8_t *schedule, int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done) {
    if (rounds == 10) state = wide_open_chunks(schedule, 10, base, state, p, n, done);
    else if (rounds == 12) state = wide_open_chunks(schedule, 12, base, state, p, n, done);
    else state = wide_open_chunks(schedule, 14, base, state, p, n, done);
    _mm256_zeroupper();
    return state;
}
#endif

/* A short header needs at most one multiplication. */
static CRYPTO_TARGET Vec hash_aad(const Power pw[8], const uint8_t *aad, size_t n) {
    if (n == 0) return vec_make(0, 0);
    if (n > BLOCK) return ghash(vec_make(0, 0), pw, aad, n);
    Block tail = {{0}};
    memcpy(tail.b, aad, n);
    Vec block = gf_in(load16(tail.b));
    wipe16(tail.b);
    return reduce(product(block, pw[0]));
}

/* Encrypt buf[0..n) in place and write the tag to buf[n..n+16). */
CRYPTO_TARGET void pion_crypto_accel_seal_fused(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
    int32_t aad_len, uint8_t *buf, int32_t len
) {
    size_t n = (size_t)len;
    if (overlaps(aad, (size_t)aad_len, buf, n + BLOCK)) {
        pion_crypto_accel_seal(schedule, rounds, nonce, aad, aad_len, buf, len);
        return;
    }
    Power pw[8];
    load_powers(schedule, pw);
    Vec base = nonce_block(nonce);
    Vec state = hash_aad(pw, aad, (size_t)aad_len);
    size_t done = 0;
#if defined(HAVE_WIDE)
    if (n >= 8 * BLOCK && use_wide()) {
        state = wide_seal(schedule, rounds, base, state, buf, n, &done);
    } else
#endif
    {
        state = seal_chunks_any(schedule, rounds, pw, base, state, buf, n, &done);
    }
    Vec expected;
    if (n == done) {
        expected = finish_tag(schedule, rounds, base, pw, state, (size_t)aad_len, n);
    } else {
        Vec lengths = gf_lengths((uint64_t)aad_len * 8, (uint64_t)n * 8);
        expected = finish_fused_tag(schedule, rounds, pw, base, state, buf + done, n - done,
                                    2 + (uint32_t)(done / BLOCK), 1, lengths);
    }
    store16(buf + n, expected);
}

/* Decrypt buf[0..len-16) in place when the tag at its end verifies; returns 1. On a tag
 * mismatch the ciphertext is restored and 0 is returned, so the buffer is unchanged once the
 * call returns. The buffer is plaintext for a while during the call: no other thread may read
 * it concurrently (the Pion caller holds it exclusively). */
CRYPTO_TARGET int32_t pion_crypto_accel_open_fused(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
    int32_t aad_len, uint8_t *buf, int32_t len
) {
    if (len < BLOCK || aad_len < 0) return 0;
    size_t n = (size_t)len - BLOCK;
    Vec base = nonce_block(nonce);
    if (overlaps(aad, (size_t)aad_len, buf, (size_t)len)) {
        Vec expected = tag(schedule, rounds, base, aad, (size_t)aad_len, buf, n);
        if (!vec_equal(expected, load16(buf + n))) return 0;
        ctr(schedule, rounds, base, buf, n);
        return 1;
    }
    Power pw[8];
    load_powers(schedule, pw);
    Vec state = hash_aad(pw, aad, (size_t)aad_len);
    size_t done = 0;
#if defined(HAVE_WIDE)
    if (n >= 8 * BLOCK && use_wide()) {
        state = wide_open(schedule, rounds, base, state, buf, n, &done);
    } else
#endif
    {
        state = open_chunks_any(schedule, rounds, pw, base, state, buf, n, &done);
    }
    Vec expected;
    if (n == done) {
        expected = finish_tag(schedule, rounds, base, pw, state, (size_t)aad_len, n);
    } else {
        Vec lengths = gf_lengths((uint64_t)aad_len * 8, (uint64_t)n * 8);
        expected = finish_fused_tag(schedule, rounds, pw, base, state, buf + done, n - done,
                                    2 + (uint32_t)(done / BLOCK), 0, lengths);
    }
    if (!vec_equal(expected, load16(buf + n))) {
        /* CTR is its own inverse: put the ciphertext back. */
        ctr(schedule, rounds, base, buf, n);
        return 0;
    }
    return 1;
}
