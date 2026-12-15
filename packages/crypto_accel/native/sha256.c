/* SHA-256 and HMAC-SHA-256 for crypto_accel: the x86-64 SHA extensions or the ARMv8 SHA-256
 * instructions when the CPU has them, portable C otherwise. Stateless functions over caller
 * buffers: one-shot digests, and the block / finish steps of the Pion-side streaming hasher,
 * whose state lives in Pion `Bytes`. */
#include <stdint.h>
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
#include <immintrin.h>
#if defined(_MSC_VER)
#include <intrin.h>
#else
#include <cpuid.h>
#endif
#define SHA_X86 1
#if defined(__clang__) || defined(__GNUC__)
#define SHA_TARGET __attribute__((target("sha,sse4.1,ssse3")))
#else
#define SHA_TARGET
#endif
#endif

static const uint32_t K256[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
};

#if defined(__aarch64__) && !defined(__AARCH64EB__) && (defined(__APPLE__) || defined(__linux__) || defined(__ANDROID__))
#include <arm_neon.h>
#if defined(__linux__) || defined(__ANDROID__)
#include <sys/auxv.h>
#if defined(__has_include)
#if __has_include(<asm/hwcap.h>)
#include <asm/hwcap.h>
#endif
#else
#include <asm/hwcap.h>
#endif
/* Linux arm64 UAPI bits for sysroots without kernel headers. */
#ifndef HWCAP_SHA2
#define HWCAP_SHA2 (1UL << 6)
#endif
#endif
#define SHA_ARM 1
#if defined(__clang__)
#define SHA_ARM_TARGET __attribute__((target("sha2")))
#else
#define SHA_ARM_TARGET __attribute__((target("arch=armv8-a+crypto")))
#endif
#endif

#define ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))

static void sha256_portable(uint32_t st[8], const uint8_t *p, size_t blocks) {
    uint32_t w[64];
    while (blocks--) {
        for (int i = 0; i < 16; ++i) {
            w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16 | (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
        }
        for (int i = 16; i < 64; ++i) {
            uint32_t s0 = ROR(w[i - 15], 7) ^ ROR(w[i - 15], 18) ^ (w[i - 15] >> 3);
            uint32_t s1 = ROR(w[i - 2], 17) ^ ROR(w[i - 2], 19) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16] + s0 + w[i - 7] + s1;
        }
        uint32_t a = st[0], b = st[1], c = st[2], d = st[3], e = st[4], f = st[5], g = st[6], h = st[7];
        for (int i = 0; i < 64; ++i) {
            uint32_t t1 = h + (ROR(e, 6) ^ ROR(e, 11) ^ ROR(e, 25)) + ((e & f) ^ (~e & g)) + K256[i] + w[i];
            uint32_t t2 = (ROR(a, 2) ^ ROR(a, 13) ^ ROR(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
            h = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
        }
        st[0] += a; st[1] += b; st[2] += c; st[3] += d; st[4] += e; st[5] += f; st[6] += g; st[7] += h;
        p += 64;
    }
}

#if defined(SHA_X86)
static int cpu_has_sha(void) {
#if defined(_MSC_VER)
    int regs[4];
    __cpuid(regs, 0);
    if (regs[0] < 7) return 0;
    __cpuidex(regs, 7, 0);
    int sha = ((unsigned)regs[1] >> 29) & 1;
    __cpuid(regs, 1);
    return sha && (((unsigned)regs[2] >> 19) & 1) && (((unsigned)regs[2] >> 9) & 1);
#else
    unsigned eax, ebx, ecx, edx;
    if (!__get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx)) return 0;
    int sha = (ebx >> 29) & 1;
    if (!__get_cpuid(1, &eax, &ebx, &ecx, &edx)) return 0;
    return sha && ((ecx >> 19) & 1) && ((ecx >> 9) & 1); /* SSE4.1, SSSE3 */
#endif
}

static SHA_TARGET void sha256_ni(uint32_t st[8], const uint8_t *p, size_t blocks) {
    const __m128i mask = _mm_set_epi64x(0x0c0d0e0f08090a0bULL, 0x0405060700010203ULL);
    __m128i tmp = _mm_loadu_si128((const __m128i *)(const void *)&st[0]);
    __m128i state1 = _mm_loadu_si128((const __m128i *)(const void *)&st[4]);
    tmp = _mm_shuffle_epi32(tmp, 0xB1);          /* CDAB */
    state1 = _mm_shuffle_epi32(state1, 0x1B);    /* EFGH */
    __m128i state0 = _mm_alignr_epi8(tmp, state1, 8);   /* ABEF */
    state1 = _mm_blend_epi16(state1, tmp, 0xF0);         /* CDGH */
    while (blocks--) {
        __m128i abef = state0, cdgh = state1;
        __m128i w[4];
        for (int g = 0; g < 16; ++g) {
            __m128i m;
            if (g < 4) {
                m = _mm_shuffle_epi8(_mm_loadu_si128((const __m128i *)(const void *)(p + 16 * g)), mask);
            } else {
                __m128i x = _mm_sha256msg1_epu32(w[g & 3], w[(g + 1) & 3]);
                x = _mm_add_epi32(x, _mm_alignr_epi8(w[(g + 3) & 3], w[(g + 2) & 3], 4));
                m = _mm_sha256msg2_epu32(x, w[(g + 3) & 3]);
            }
            w[g & 3] = m;
            __m128i k = _mm_add_epi32(m, _mm_loadu_si128((const __m128i *)(const void *)&K256[4 * g]));
            state1 = _mm_sha256rnds2_epu32(state1, state0, k);
            k = _mm_shuffle_epi32(k, 0x0E);
            state0 = _mm_sha256rnds2_epu32(state0, state1, k);
        }
        state0 = _mm_add_epi32(state0, abef);
        state1 = _mm_add_epi32(state1, cdgh);
        p += 64;
    }
    tmp = _mm_shuffle_epi32(state0, 0x1B);       /* FEBA */
    state1 = _mm_shuffle_epi32(state1, 0xB1);    /* DCHG */
    state0 = _mm_blend_epi16(tmp, state1, 0xF0); /* DCBA */
    state1 = _mm_alignr_epi8(state1, tmp, 8);    /* ABEF */
    _mm_storeu_si128((__m128i *)(void *)&st[0], state0);
    _mm_storeu_si128((__m128i *)(void *)&st[4], state1);
}

FEATURE_VAR(sha_cached);
#endif

#if defined(SHA_ARM)
static int cpu_has_sha(void) {
#if defined(__APPLE__)
    return 1;
#else
    return (getauxval(AT_HWCAP) & HWCAP_SHA2) != 0;
#endif
}

/* FIPS 180-4 rounds with SHA256H / SHA256H2 / SHA256SU0 / SHA256SU1: the state stays ABCD | EFGH,
 * so no lane shuffles. Group g computes W[4g..4g+3] + K and schedules W[4g+16..4g+19]. */
static SHA_ARM_TARGET void sha256_armv8(uint32_t st[8], const uint8_t *p, size_t blocks) {
    uint32x4_t s0 = vld1q_u32(&st[0]);
    uint32x4_t s1 = vld1q_u32(&st[4]);
    while (blocks--) {
        const uint32x4_t abcd = s0, efgh = s1;
        uint32x4_t m[4];
        for (int i = 0; i < 4; ++i) m[i] = vreinterpretq_u32_u8(vrev32q_u8(vld1q_u8(p + 16 * i)));
        for (int g = 0; g < 16; ++g) {
            const uint32x4_t wk = vaddq_u32(m[g & 3], vld1q_u32(&K256[4 * g]));
            if (g < 12) {
                m[g & 3] = vsha256su1q_u32(vsha256su0q_u32(m[g & 3], m[(g + 1) & 3]), m[(g + 2) & 3], m[(g + 3) & 3]);
            }
            const uint32x4_t prev = s0;
            s0 = vsha256hq_u32(s0, s1, wk);
            s1 = vsha256h2q_u32(s1, prev, wk);
        }
        s0 = vaddq_u32(s0, abcd);
        s1 = vaddq_u32(s1, efgh);
        p += 64;
    }
    vst1q_u32(&st[0], s0);
    vst1q_u32(&st[4], s1);
}

FEATURE_VAR(sha_cached);
#endif

static void compress(uint32_t st[8], const uint8_t *p, size_t blocks) {
#if defined(SHA_X86) || defined(SHA_ARM)
    int32_t v = FEATURE_LOAD(sha_cached);
    if (v < 0) {
        v = cpu_has_sha() ? 1 : 0;
        FEATURE_STORE(sha_cached, v);
    }
    if (v) {
#if defined(SHA_X86)
        sha256_ni(st, p, blocks);
#else
        sha256_armv8(st, p, blocks);
#endif
        return;
    }
#endif
    sha256_portable(st, p, blocks);
}

typedef struct {
    uint32_t st[8];
    uint8_t buf[64];
    size_t used;
    uint64_t total;
} Sha256Ctx;

static void ctx_init(Sha256Ctx *c) {
    static const uint32_t iv[8] = {
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    };
    memcpy(c->st, iv, sizeof iv);
    c->used = 0;
    c->total = 0;
}

static void ctx_update(Sha256Ctx *c, const uint8_t *p, size_t n) {
    c->total += n;
    if (c->used) {
        size_t take = 64 - c->used;
        if (take > n) take = n;
        memcpy(c->buf + c->used, p, take);
        c->used += take;
        p += take;
        n -= take;
        if (c->used < 64) return;
        compress(c->st, c->buf, 1);
        c->used = 0;
    }
    if (n >= 64) {
        compress(c->st, p, n / 64);
        p += n & ~(size_t)63;
        n &= 63;
    }
    if (n) {
        memcpy(c->buf, p, n);
        c->used = n;
    }
}

static void ctx_final(Sha256Ctx *c, uint8_t out[32]) {
    uint64_t bits = c->total * 8;
    uint8_t pad[72];
    size_t padlen = (c->used < 56) ? 56 - c->used : 120 - c->used;
    memset(pad, 0, sizeof pad);
    pad[0] = 0x80;
    for (int i = 0; i < 8; ++i) pad[padlen + i] = (uint8_t)(bits >> (56 - 8 * i));
    uint64_t total = c->total;
    ctx_update(c, pad, padlen + 8);
    c->total = total;
    for (int i = 0; i < 8; ++i) {
        out[4 * i] = (uint8_t)(c->st[i] >> 24);
        out[4 * i + 1] = (uint8_t)(c->st[i] >> 16);
        out[4 * i + 2] = (uint8_t)(c->st[i] >> 8);
        out[4 * i + 3] = (uint8_t)c->st[i];
    }
}

static void erase(void *p, size_t n) {
    volatile uint8_t *v = (volatile uint8_t *)p;
    while (n--) *v++ = 0;
}

void pion_crypto_accel_sha256(uint8_t out[32], const uint8_t *data, int32_t len) {
    if (!out || (len > 0 && !data)) return;
    Sha256Ctx c;
    ctx_init(&c);
    if (len > 0) ctx_update(&c, data, (size_t)len);
    ctx_final(&c, out);
    erase(&c, sizeof c);
}

/* RFC 2104 HMAC-SHA-256. */
void pion_crypto_accel_hmac_sha256(uint8_t out[32], const uint8_t *key, int32_t klen, const uint8_t *data, int32_t len) {
    uint8_t k[64], pad[64], inner[32];
    memset(k, 0, sizeof k);
    if (klen > 64) {
        pion_crypto_accel_sha256(k, key, klen);
    } else if (klen > 0) {
        memcpy(k, key, (size_t)klen);
    }
    Sha256Ctx c;
    for (int i = 0; i < 64; ++i) pad[i] = k[i] ^ 0x36;
    ctx_init(&c);
    ctx_update(&c, pad, 64);
    if (len > 0) ctx_update(&c, data, (size_t)len);
    ctx_final(&c, inner);
    for (int i = 0; i < 64; ++i) pad[i] = k[i] ^ 0x5c;
    ctx_init(&c);
    ctx_update(&c, pad, 64);
    ctx_update(&c, inner, 32);
    ctx_final(&c, out);
    erase(k, sizeof k);
    erase(pad, sizeof pad);
    erase(inner, sizeof inner);
    erase(&c, sizeof c);
}

/* Streaming steps for crypto_accel's Sha256Accel. `state` is the 32-byte chaining value as eight
 * uint32 in host byte order, held in a Pion `Bytes` (copied through a local array so no unaligned
 * word access reaches the kernels). */
void pion_crypto_accel_sha256_init(uint8_t *state) {
    if (!state) return;
    Sha256Ctx c;
    ctx_init(&c);
    memcpy(state, c.st, sizeof c.st);
}

/* Compress `blocks` full 64-byte blocks of `p` into `state`. */
void pion_crypto_accel_sha256_blocks(uint8_t *state, const uint8_t *p, int32_t blocks) {
    uint32_t st[8];
    if (!state || !p || blocks <= 0) return;
    memcpy(st, state, sizeof st);
    compress(st, p, (size_t)blocks);
    memcpy(state, st, sizeof st);
    erase(st, sizeof st);
}

/* Digest of `state` after `total` message bytes, the last `fill` (< 64) of which wait in `buf`.
 * `state` and `buf` are not modified, so the hasher can keep absorbing afterwards. */
void pion_crypto_accel_sha256_finish(uint8_t out[32], const uint8_t *state, const uint8_t *buf, int32_t fill, int64_t total) {
    Sha256Ctx c;
    if (!out || !state || (fill > 0 && fill < 64 && !buf)) return;
    memcpy(c.st, state, sizeof c.st);
    c.used = (fill > 0 && fill < 64) ? (size_t)fill : 0;
    if (c.used) memcpy(c.buf, buf, c.used);
    c.total = (uint64_t)total;
    ctx_final(&c, out);
    erase(&c, sizeof c);
}
