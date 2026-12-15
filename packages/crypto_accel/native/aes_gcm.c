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

static inline uint64_t reverse64(uint64_t x) {
    return (uint64_t)reverse32((uint32_t)x) << 32 | reverse32((uint32_t)(x >> 32));
}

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

// GHASH's wire encoding gives the most significant bit of each byte the
// lowest exponent in that byte. Reflect bits within bytes for CLMUL/PMULL.
typedef struct {
    Vec low, high, cross;
} Product;

static inline CRYPTO_TARGET Product product(Vec a, Vec b) {
    Product p = {
        mul_lo(a, b),
        mul_hi(a, b),
        mul_lo(vxor(a, swap64(a)), vxor(b, swap64(b)))
    };
    return p;
}

static inline CRYPTO_TARGET Product combine(Product a, Product b) {
    Product p = {vxor(a.low, b.low), vxor(a.high, b.high), vxor(a.cross, b.cross)};
    return p;
}

static inline CRYPTO_TARGET Vec reduce(Product p) {
    Vec middle = vxor(p.cross, vxor(p.low, p.high));
    Vec lo = vxor(p.low, up64(middle));
    Vec hi = vxor(p.high, down64(middle));
    // x^128 = x^7 + x^2 + x + 1. Fold high terms twice (the first
    // multiplication can overflow the 128-bit field by at most seven bits).
    const Vec polynomial = vec_make(0x87, 0);
    Vec lower = mul_lo(hi, polynomial);
    Vec upper = mul_lo(swap64(hi), polynomial);
    return vxor(vxor(lo, lower), vxor(up64(upper), mul_lo(down64(upper), polynomial)));
}

static inline CRYPTO_TARGET Vec multiply(Vec a, Vec b) {
    return reduce(product(a, b));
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

    /* H^1 .. H^8 for the 4-block and 8-block aggregated GHASH. */
    Vec h = reflect_bytes(encrypt_one(schedule, rounds, vec_make(0, 0)));
    Vec p = h;
    for (int i = 0; i < 8; ++i) {
        store16(schedule + HASH_OFFSET + i * BLOCK, p);
        p = multiply(p, h);
    }
}

static inline CRYPTO_TARGET Vec ghash(Vec state, FourBlocks powers, const uint8_t *data, size_t n) {
    while (n >= 4 * BLOCK) {
        Product p0 = product(vxor(state, reflect_bytes(load16(data))), powers.d);
        Product p1 = product(reflect_bytes(load16(data + BLOCK)), powers.c);
        Product p2 = product(reflect_bytes(load16(data + 2 * BLOCK)), powers.b);
        Product p3 = product(reflect_bytes(load16(data + 3 * BLOCK)), powers.a);
        state = reduce(combine(combine(p0, p1), combine(p2, p3)));
        data += 4 * BLOCK;
        n -= 4 * BLOCK;
    }
    while (n >= BLOCK) {
        state = multiply(vxor(state, reflect_bytes(load16(data))), powers.a);
        data += BLOCK;
        n -= BLOCK;
    }
    if (n != 0) {
        uint8_t tail[BLOCK] = {0};
        memcpy(tail, data, n);
        state = multiply(vxor(state, reflect_bytes(load16(tail))), powers.a);
        pion_crypto_accel_erase(tail, BLOCK);
    }
    return state;
}

static inline CRYPTO_TARGET Vec nonce_block(const uint8_t *nonce) {
    uint8_t base[BLOCK] = {0};
    memcpy(base, nonce, 12);
    Vec v = load16(base);
    pion_crypto_accel_erase(base, BLOCK);
    return v;
}

static inline CRYPTO_TARGET Vec counter_block(Vec base, uint32_t counter) {
    return vxor(base, vec_make(0, (uint64_t)reverse32(counter) << 32));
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
        uint8_t tail[BLOCK];
        store16(tail, encrypt_one(schedule, rounds, counter_block(base, counter)));
        for (size_t i = 0; i < n; ++i) {
            buf[i] ^= tail[i];
        }
        pion_crypto_accel_erase(tail, BLOCK);
    }
}

static inline CRYPTO_TARGET void ctr(
    const uint8_t *schedule, int rounds, Vec base, uint8_t *buf, size_t n
) {
    ctr_from(schedule, rounds, base, buf, n, 2);
}

static inline CRYPTO_TARGET void tag(
    const uint8_t *schedule, int rounds, Vec base, const uint8_t *aad, size_t aad_len,
    const uint8_t *buf, size_t n, uint8_t *out
) {
    const uint8_t *h = schedule + HASH_OFFSET;
    FourBlocks powers = {load16(h), load16(h + BLOCK), load16(h + 2 * BLOCK), load16(h + 3 * BLOCK)};
    Vec state = ghash(vec_make(0, 0), powers, aad, aad_len);
    state = ghash(state, powers, buf, n);
    Vec lengths = vec_make(reverse64((uint64_t)aad_len * 8), reverse64((uint64_t)n * 8));
    state = multiply(vxor(state, reflect_bytes(lengths)), powers.a);
    store16(out, vxor(encrypt_one(schedule, rounds, counter_block(base, 1)), reflect_bytes(state)));
}

CRYPTO_TARGET void pion_crypto_accel_tag(
    const uint8_t *schedule, int32_t rounds, const uint8_t *nonce, const uint8_t *aad,
    int32_t aad_len, const uint8_t *buf, int32_t n, uint8_t *out
) {
    tag(schedule, rounds, nonce_block(nonce), aad, (size_t)aad_len, buf, (size_t)n, out);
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
    tag(schedule, rounds, base, aad, (size_t)aad_len, buf, (size_t)n, buf + n);
}

/* ---- Single-pass AES-GCM over 128-byte chunks: eight AES blocks in flight and one
 * aggregated GHASH reduction per chunk (H^8 .. H^1). */

static inline CRYPTO_TARGET void encrypt8(const uint8_t *schedule, int rounds, Vec x[8]) {
    Vec rk = load16(schedule);
    for (int j = 0; j < 8; ++j) x[j] = aes_begin(x[j], rk);
#if defined(__x86_64__) || defined(_M_X64)
    const int last_round = rounds;
#else
    const int last_round = rounds - 1;
#endif
    for (int r = 1; r < last_round; ++r) {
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

static inline CRYPTO_TARGET Vec ghash8(Vec state, const uint8_t *h, const uint8_t *data) {
    Product acc = product(vxor(state, reflect_bytes(load16(data))), load16(h + 7 * BLOCK));
    for (int j = 1; j < 8; ++j) {
        acc = combine(acc, product(reflect_bytes(load16(data + j * BLOCK)), load16(h + (7 - j) * BLOCK)));
    }
    return reduce(acc);
}

static inline CRYPTO_TARGET Vec ghash_tail(Vec state, const uint8_t *h, const uint8_t *data, size_t n) {
    FourBlocks powers = {load16(h), load16(h + BLOCK), load16(h + 2 * BLOCK), load16(h + 3 * BLOCK)};
    return ghash(state, powers, data, n);
}

static inline CRYPTO_TARGET void finish_tag(
    const uint8_t *schedule, int rounds, Vec base, Vec state, size_t aad_len, size_t n, uint8_t *out
) {
    Vec lengths = vec_make(reverse64((uint64_t)aad_len * 8), reverse64((uint64_t)n * 8));
    state = multiply(vxor(state, reflect_bytes(lengths)), load16(schedule + HASH_OFFSET));
    store16(out, vxor(encrypt_one(schedule, rounds, counter_block(base, 1)), reflect_bytes(state)));
}

/* Address ranges compared as integers: relational `<` between unrelated objects is undefined. */
static int overlaps(const uint8_t *a, size_t an, const uint8_t *b, size_t bn) {
    uintptr_t x = (uintptr_t)a, y = (uintptr_t)b;
    return an != 0 && bn != 0 && x < y + bn && y < x + an;
}

#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>
#define WIDE_TARGET __attribute__((target("avx2,vaes,vpclmulqdq,aes,pclmul")))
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

static inline WIDE_TARGET Wide wide_reflect(Wide x) {
    const Wide pairs = _mm256_set1_epi8(0x55);
    const Wide nibbles = _mm256_set1_epi8(0x33);
    const Wide bytes = _mm256_set1_epi8(0x0f);
    x = _mm256_or_si256(_mm256_and_si256(_mm256_srli_epi16(x, 1), pairs), _mm256_slli_epi16(_mm256_and_si256(x, pairs), 1));
    x = _mm256_or_si256(_mm256_and_si256(_mm256_srli_epi16(x, 2), nibbles), _mm256_slli_epi16(_mm256_and_si256(x, nibbles), 2));
    return _mm256_or_si256(_mm256_and_si256(_mm256_srli_epi16(x, 4), bytes), _mm256_slli_epi16(_mm256_and_si256(x, bytes), 4));
}

/* Eight AES blocks in four registers. */
static inline WIDE_TARGET void wide_encrypt8(const uint8_t *schedule, int rounds, Wide x[4]) {
    Wide rk = _mm256_broadcastsi128_si256(load16(schedule));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_xor_si256(x[j], rk);
    for (int r = 1; r < rounds; ++r) {
        rk = _mm256_broadcastsi128_si256(load16(schedule + r * BLOCK));
        for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenc_epi128(x[j], rk);
    }
    rk = _mm256_broadcastsi128_si256(load16(schedule + rounds * BLOCK));
    for (int j = 0; j < 4; ++j) x[j] = _mm256_aesenclast_epi128(x[j], rk);
}

/* GHASH of eight blocks at `data` with `state` folded into the first, using hp[j] =
 * (H^(8-2j), H^(7-2j)); one reduction. */
static inline WIDE_TARGET Vec wide_ghash8(Vec state, const Wide hp[4], const uint8_t *data) {
    Wide lo = _mm256_setzero_si256(), hi = _mm256_setzero_si256(), cross = _mm256_setzero_si256();
    for (int j = 0; j < 4; ++j) {
        Wide d = wide_reflect(_mm256_loadu_si256((const __m256i *)(const void *)(data + 32 * j)));
        /* Zero-extend: the upper half of _mm256_castsi128_si256 is undefined. */
        if (j == 0) d = _mm256_xor_si256(d, _mm256_inserti128_si256(_mm256_setzero_si256(), state, 0));
        Wide h = hp[j];
        lo = _mm256_xor_si256(lo, _mm256_clmulepi64_epi128(d, h, 0x00));
        hi = _mm256_xor_si256(hi, _mm256_clmulepi64_epi128(d, h, 0x11));
        Wide ds = _mm256_xor_si256(d, _mm256_shuffle_epi32(d, 0x4e));
        Wide hs = _mm256_xor_si256(h, _mm256_shuffle_epi32(h, 0x4e));
        cross = _mm256_xor_si256(cross, _mm256_clmulepi64_epi128(ds, hs, 0x00));
    }
    Product p = {
        vxor(_mm256_castsi256_si128(lo), _mm256_extracti128_si256(lo, 1)),
        vxor(_mm256_castsi256_si128(hi), _mm256_extracti128_si256(hi, 1)),
        vxor(_mm256_castsi256_si128(cross), _mm256_extracti128_si256(cross, 1)),
    };
    return reduce(p);
}

static inline WIDE_TARGET void wide_powers(const uint8_t *h, Wide hp[4]) {
    for (int j = 0; j < 4; ++j) {
        hp[j] = wide_pair(load16(h + (7 - 2 * j) * BLOCK), load16(h + (6 - 2 * j) * BLOCK));
    }
}

static inline WIDE_TARGET void wide_counters(Vec base, uint32_t counter, Wide x[4]) {
    for (int j = 0; j < 4; ++j) {
        x[j] = wide_pair(counter_block(base, counter + 2 * (uint32_t)j), counter_block(base, counter + 2 * (uint32_t)j + 1));
    }
}

static inline WIDE_TARGET void wide_xor_store(uint8_t *p, const Wide x[4]) {
    for (int j = 0; j < 4; ++j) {
        __m256i *q = (__m256i *)(void *)(p + 32 * j);
        _mm256_storeu_si256(q, _mm256_xor_si256(_mm256_loadu_si256(q), x[j]));
    }
}

/* Returns the GHASH state after the full 128-byte chunks; *done gets the bytes processed. */
static WIDE_TARGET Vec wide_seal_chunks(const uint8_t *schedule, int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done) {
    Wide hp[4];
    wide_powers(schedule + HASH_OFFSET, hp);
    uint32_t counter = 2;
    size_t off = 0;
    while (n - off >= 8 * BLOCK) {
        Wide x[4];
        wide_counters(base, counter, x);
        wide_encrypt8(schedule, rounds, x);
        wide_xor_store(p + off, x);
        state = wide_ghash8(state, hp, p + off);
        counter += 8;
        off += 8 * BLOCK;
    }
    *done = off;
    _mm256_zeroupper();
    return state;
}

static WIDE_TARGET Vec wide_open_chunks(const uint8_t *schedule, int rounds, Vec base, Vec state, uint8_t *p, size_t n, size_t *done) {
    Wide hp[4];
    wide_powers(schedule + HASH_OFFSET, hp);
    uint32_t counter = 2;
    size_t off = 0;
    while (n - off >= 8 * BLOCK) {
        state = wide_ghash8(state, hp, p + off);
        Wide x[4];
        wide_counters(base, counter, x);
        wide_encrypt8(schedule, rounds, x);
        wide_xor_store(p + off, x);
        counter += 8;
        off += 8 * BLOCK;
    }
    *done = off;
    _mm256_zeroupper();
    return state;
}
#endif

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
    const uint8_t *h = schedule + HASH_OFFSET;
    Vec base = nonce_block(nonce);
    Vec state = ghash_tail(vec_make(0, 0), h, aad, (size_t)aad_len);
    uint32_t counter = 2;
    uint8_t *p = buf;
    size_t left = n;
#if defined(HAVE_WIDE)
    if (use_wide()) {
        size_t done = 0;
        state = wide_seal_chunks(schedule, rounds, base, state, buf, n, &done);
        counter += (uint32_t)(done / BLOCK);
        p += done;
        left -= done;
    }
#endif
    while (left >= 8 * BLOCK) {
        Vec x[8];
        for (int j = 0; j < 8; ++j) x[j] = counter_block(base, counter + (uint32_t)j);
        encrypt8(schedule, rounds, x);
        for (int j = 0; j < 8; ++j) store16(p + j * BLOCK, vxor(load16(p + j * BLOCK), x[j]));
        state = ghash8(state, h, p);
        counter += 8;
        p += 8 * BLOCK;
        left -= 8 * BLOCK;
    }
    if (left) {
        ctr_from(schedule, rounds, base, p, left, counter);
        state = ghash_tail(state, h, p, left);
    }
    finish_tag(schedule, rounds, base, state, (size_t)aad_len, n, buf + n);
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
    const uint8_t *h = schedule + HASH_OFFSET;
    Vec base = nonce_block(nonce);
    uint8_t expected[BLOCK];
    if (overlaps(aad, (size_t)aad_len, buf, (size_t)len)) {
        pion_crypto_accel_tag(schedule, rounds, nonce, aad, aad_len, buf, (int32_t)n, expected);
        uint8_t diff = 0;
        for (int i = 0; i < BLOCK; ++i) diff |= (uint8_t)(expected[i] ^ buf[n + i]);
        pion_crypto_accel_erase(expected, BLOCK);
        if (diff != 0) return 0;
        pion_crypto_accel_ctr(schedule, rounds, nonce, buf, (int32_t)n);
        return 1;
    }
    Vec state = ghash_tail(vec_make(0, 0), h, aad, (size_t)aad_len);
    uint32_t counter = 2;
    uint8_t *p = buf;
    size_t left = n;
#if defined(HAVE_WIDE)
    if (use_wide()) {
        size_t done = 0;
        state = wide_open_chunks(schedule, rounds, base, state, buf, n, &done);
        counter += (uint32_t)(done / BLOCK);
        p += done;
        left -= done;
    }
#endif
    while (left >= 8 * BLOCK) {
        state = ghash8(state, h, p);
        Vec x[8];
        for (int j = 0; j < 8; ++j) x[j] = counter_block(base, counter + (uint32_t)j);
        encrypt8(schedule, rounds, x);
        for (int j = 0; j < 8; ++j) store16(p + j * BLOCK, vxor(load16(p + j * BLOCK), x[j]));
        counter += 8;
        p += 8 * BLOCK;
        left -= 8 * BLOCK;
    }
    if (left) {
        state = ghash_tail(state, h, p, left);
        ctr_from(schedule, rounds, base, p, left, counter);
    }
    finish_tag(schedule, rounds, base, state, (size_t)aad_len, n, expected);
    uint8_t diff = 0;
    for (int i = 0; i < BLOCK; ++i) diff |= (uint8_t)(expected[i] ^ buf[n + i]);
    pion_crypto_accel_erase(expected, BLOCK);
    if (diff != 0) {
        /* CTR is its own inverse: put the ciphertext back. */
        ctr(schedule, rounds, base, buf, n);
        return 0;
    }
    return 1;
}

