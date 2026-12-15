/* SHA-256 and HMAC-SHA-256 for crypto_accel: the x86-64 SHA extensions or the ARMv8 SHA-256
 * instructions when the CPU has them; on x86-64 without them, a vector message schedule (AVX2 with
 * BMI2, or SSSE3) and scalar rounds; portable C otherwise. Stateless functions over caller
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
#define BSIG0(x) (ROR(x, 2) ^ ROR(x, 13) ^ ROR(x, 22))
#define BSIG1(x) (ROR(x, 6) ^ ROR(x, 11) ^ ROR(x, 25))
#define SSIG0(x) (ROR(x, 7) ^ ROR(x, 18) ^ ((x) >> 3))
#define SSIG1(x) (ROR(x, 17) ^ ROR(x, 19) ^ ((x) >> 10))

/* One FIPS 180-4 round with `wk` = W[t] + K[t], renaming the working variables instead of moving
 * them. Ch(e, f, g) = (e & f) + (~e & g) (the two terms share no bits), Maj(a, b, c) =
 * ((a ^ b) & (b ^ c)) ^ b. */
#define RND(a, b, c, d, e, f, g, h, wk)                                          \
    do {                                                                         \
        uint32_t t1_ = (h) + BSIG1(e) + (((e) & (f)) + (~(e) & (g))) + (wk);     \
        (d) += t1_;                                                              \
        (h) = t1_ + BSIG0(a) + ((((a) ^ (b)) & ((b) ^ (c))) ^ (b));              \
    } while (0)

/* Eight rounds t .. t + 7 (t a multiple of 8); WK(t) names W[t] + K[t]. */
#define RND8(WK, t)                                \
    RND(a, b, c, d, e, f, g, h, WK((t) + 0));      \
    RND(h, a, b, c, d, e, f, g, WK((t) + 1));      \
    RND(g, h, a, b, c, d, e, f, WK((t) + 2));      \
    RND(f, g, h, a, b, c, d, e, WK((t) + 3));      \
    RND(e, f, g, h, a, b, c, d, WK((t) + 4));      \
    RND(d, e, f, g, h, a, b, c, WK((t) + 5));      \
    RND(c, d, e, f, g, h, a, b, WK((t) + 6));      \
    RND(b, c, d, e, f, g, h, a, WK((t) + 7))

/* All 64 rounds of one block into `st`. W[t] + K[t] for t = 8j + k (k < 8) is
 * wk[STEP * j + IDX(k)]. */
#define ROUNDS64(st, wk, STEP, IDX)                                                              \
    do {                                                                                         \
        uint32_t a = (st)[0], b = (st)[1], c = (st)[2], d = (st)[3];                             \
        uint32_t e = (st)[4], f = (st)[5], g = (st)[6], h = (st)[7];                             \
        const uint32_t *q_ = (wk);                                                               \
        for (int j_ = 0; j_ < 8; ++j_, q_ += (STEP)) {                                           \
            RND8(ROUNDS_WK_##IDX, 0);                                                            \
        }                                                                                        \
        (st)[0] += a; (st)[1] += b; (st)[2] += c; (st)[3] += d;                                  \
        (st)[4] += e; (st)[5] += f; (st)[6] += g; (st)[7] += h;                                  \
    } while (0)
#define ROUNDS_WK_LINEAR(k) q_[k]
#define ROUNDS_WK_PLUS_K(k) (q_[k] + K256[8 * j_ + (k)])

static inline uint32_t load_be32(const uint8_t *p) {
    return (uint32_t)p[0] << 24 | (uint32_t)p[1] << 16 | (uint32_t)p[2] << 8 | p[3];
}

/* Zero secrets on the stack: memset kept alive by a compiler barrier that may read the bytes
 * (GCC / Clang), a volatile byte loop elsewhere. */
static void erase(void *p, size_t n) {
#if defined(__GNUC__) || defined(__clang__)
    memset(p, 0, n);
    __asm__ __volatile__("" : : "r"(p) : "memory");
#else
    volatile uint8_t *v = (volatile uint8_t *)p;
    while (n--) *v++ = 0;
#endif
}

/* Portable C: the message schedule, then the rounds. */
static void sha256_portable(uint32_t st[8], const uint8_t *p, size_t blocks) {
    uint32_t w[64];
    while (blocks--) {
        for (int i = 0; i < 16; ++i) w[i] = load_be32(p + 4 * i);
        for (int i = 16; i < 64; ++i) w[i] = w[i - 16] + SSIG0(w[i - 15]) + w[i - 7] + SSIG1(w[i - 2]);
        ROUNDS64(st, w, 8, PLUS_K);
        p += 64;
    }
    erase(w, sizeof w);
}

#if defined(SHA_X86) && (defined(__GNUC__) || defined(__clang__))
/* x86-64 without SHA extensions: the message schedule four words per step in vector registers
 * (one block per 128-bit lane), W + K buffered as needed, the rounds in scalar registers. AVX2
 * schedules two blocks at once and its BMI2 RORX does a rotate in one instruction without
 * clobbering the source; SSSE3 (Intel since Core 2, AMD since Bulldozer) schedules one.
 * In VEXPAND, `P` is the intrinsic prefix (_mm_ / _mm256_) and `SI` the
 * integer-vector suffix (si128 / si256). */
#define SHA_VEC 1
#define SSSE3_TARGET __attribute__((target("ssse3")))
#define AVX2_TARGET __attribute__((target("avx,avx2,bmi,bmi2")))

/* Byte masks, repeated for each 128-bit lane: big-endian words, σ1 lanes 0 and 2 to words 0-1
 * and to words 2-3. */
static const uint8_t SHA_MASKS[3][32] = {
    {3, 2, 1, 0, 7, 6, 5, 4, 11, 10, 9, 8, 15, 14, 13, 12, 3, 2, 1, 0, 7, 6, 5, 4, 11, 10, 9, 8, 15, 14, 13, 12},
    {0, 1, 2, 3, 8, 9, 10, 11, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80,
     0, 1, 2, 3, 8, 9, 10, 11, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80},
    {0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0, 1, 2, 3, 8, 9, 10, 11,
     0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0x80, 0, 1, 2, 3, 8, 9, 10, 11},
};

/* σ1 of words 0 and 2 of `d` (each word doubled into a 64-bit lane by the caller) into lanes 0, 2:
 * a 64-bit right shift of (x:x) leaves ROR(x, n) in its low word. */
#define VSSIG1(P, SI, d) \
    P##xor_##SI(P##xor_##SI(P##srli_epi64(d, 17), P##srli_epi64(d, 19)), P##srli_epi32(d, 10))

/* W[t .. t+3] from X0 = W[t-16 .. t-13], ..., X3 = W[t-4 .. t-1], per 128-bit lane, into X0. */
#define VEXPAND(V, P, SI, X0, X1, X2, X3, lo, hi)                                                \
    do {                                                                                         \
        const V w15_ = P##alignr_epi8(X1, X0, 4);                                                \
        const V s0_ = P##xor_##SI(                                                               \
            P##xor_##SI(P##xor_##SI(P##srli_epi32(w15_, 7), P##srli_epi32(w15_, 18)),            \
                        P##xor_##SI(P##srli_epi32(w15_, 3), P##slli_epi32(w15_, 25))),           \
            P##slli_epi32(w15_, 14));                                                            \
        V n_ = P##add_epi32(P##add_epi32(X0, P##alignr_epi8(X3, X2, 4)), s0_);                   \
        n_ = P##add_epi32(n_, P##shuffle_epi8(VSSIG1(P, SI, P##shuffle_epi32(X3, 0xFA)), lo));   \
        X0 = P##add_epi32(n_, P##shuffle_epi8(VSSIG1(P, SI, P##shuffle_epi32(n_, 0x50)), hi));   \
    } while (0)

/* W + K for all 64 rounds of L blocks into wk: group g (rounds 4g .. 4g+3) of block i at
 * wk[4 * (L * g + i)]. LOAD(i) gives message bytes 16i .. 16i+15 of each block, KV(g) the round
 * constants 4g .. 4g+3 in each lane. */
#define VSCHEDULE(V, P, SI, L, LOAD, KV, wk)                                                     \
    do {                                                                                         \
        const V bswap_ = P##loadu_##SI((const void *)SHA_MASKS[0]);                              \
        const V lo_ = P##loadu_##SI((const void *)SHA_MASKS[1]);                                 \
        const V hi_ = P##loadu_##SI((const void *)SHA_MASKS[2]);                                 \
        V x0_ = P##shuffle_epi8(LOAD(0), bswap_), x1_ = P##shuffle_epi8(LOAD(1), bswap_);        \
        V x2_ = P##shuffle_epi8(LOAD(2), bswap_), x3_ = P##shuffle_epi8(LOAD(3), bswap_);        \
        for (int g_ = 0;; g_ += 4) {                                                             \
            P##storeu_##SI((void *)&(wk)[4 * L * g_], P##add_epi32(x0_, KV(g_)));                \
            P##storeu_##SI((void *)&(wk)[4 * L * (g_ + 1)], P##add_epi32(x1_, KV(g_ + 1)));      \
            P##storeu_##SI((void *)&(wk)[4 * L * (g_ + 2)], P##add_epi32(x2_, KV(g_ + 2)));      \
            P##storeu_##SI((void *)&(wk)[4 * L * (g_ + 3)], P##add_epi32(x3_, KV(g_ + 3)));      \
            if (g_ == 12) break;                                                                 \
            VEXPAND(V, P, SI, x0_, x1_, x2_, x3_, lo_, hi_);                                     \
            VEXPAND(V, P, SI, x1_, x2_, x3_, x0_, lo_, hi_);                                     \
            VEXPAND(V, P, SI, x2_, x3_, x0_, x1_, lo_, hi_);                                     \
            VEXPAND(V, P, SI, x3_, x0_, x1_, x2_, lo_, hi_);                                     \
        }                                                                                        \
    } while (0)

#define LOAD1(i) _mm_loadu_si128((const __m128i *)(const void *)(p + 16 * (i)))
#define KV1(g) _mm_loadu_si128((const __m128i *)(const void *)&K256[4 * (g)])

static SSSE3_TARGET void sha256_ssse3(uint32_t st[8], const uint8_t *p, size_t blocks) {
    uint32_t wk[64];
    while (blocks--) {
        VSCHEDULE(__m128i, _mm_, si128, 1, LOAD1, KV1, wk);
        ROUNDS64(st, wk, 8, LINEAR);
        p += 64;
    }
    erase(wk, sizeof wk);
}

#define LOAD2(i)                                                                                     \
    _mm256_inserti128_si256(_mm256_castsi128_si256(LOAD1(i)),                                        \
                            _mm_loadu_si128((const __m128i *)(const void *)(p + 64 + 16 * (i))), 1)
#define KV2(g) _mm256_broadcastsi128_si256(KV1(g))

/* Each 128-bit lane carries four consecutive schedule words. Consume the
 * low lane immediately and save only the second block for feed-forward. */
#define TAKE1(y, g) (y)
#define TAKE2(y, g)                                                                               \
    (_mm_storeu_si128((void *)(wk + 4 * (g)), _mm256_extracti128_si256(y, 1)),                    \
     _mm256_castsi256_si128(y))
#define STITCH(V, P, SI, LOAD, KV, TAKE)                                                          \
    do {                                                                                          \
        const V swap = P##loadu_##SI((const void *)SHA_MASKS[0]);                                 \
        const V lo = P##loadu_##SI((const void *)SHA_MASKS[1]);                                   \
        const V hi = P##loadu_##SI((const void *)SHA_MASKS[2]);                                   \
        V x0 = P##shuffle_epi8(LOAD(0), swap), x1 = P##shuffle_epi8(LOAD(1), swap);               \
        V x2 = P##shuffle_epi8(LOAD(2), swap), x3 = P##shuffle_epi8(LOAD(3), swap);               \
        uint32_t a = st[0], b = st[1], c = st[2], d = st[3];                                      \
        uint32_t e = st[4], f = st[5], g = st[6], h = st[7];                                      \
        for (int t = 0; t < 16; ++t) {                                                            \
            const V y = P##add_epi32(x0, KV(t));                                                  \
            const __m128i words = TAKE(y, t);                                                     \
            if (t < 12) VEXPAND(V, P, SI, x0, x1, x2, x3, lo, hi);                                \
            V next = x0; x0 = x1; x1 = x2; x2 = x3; x3 = next;                                    \
            RND(a, b, c, d, e, f, g, h, (uint32_t)_mm_extract_epi32(words, 0));                   \
            RND(h, a, b, c, d, e, f, g, (uint32_t)_mm_extract_epi32(words, 1));                   \
            RND(g, h, a, b, c, d, e, f, (uint32_t)_mm_extract_epi32(words, 2));                   \
            RND(f, g, h, a, b, c, d, e, (uint32_t)_mm_extract_epi32(words, 3));                   \
            uint32_t u = a; a = e; e = u; u = b; b = f; f = u;                                    \
            u = c; c = g; g = u; u = d; d = h; h = u;                                             \
        }                                                                                         \
        st[0] += a; st[1] += b; st[2] += c; st[3] += d;                                           \
        st[4] += e; st[5] += f; st[6] += g; st[7] += h;                                           \
    } while (0)

static AVX2_TARGET void sha256_avx2(uint32_t st[8], const uint8_t *p, size_t blocks) {
    if (blocks >= 2) {
        uint32_t wk[64];
        for (; blocks >= 2; blocks -= 2) {
            STITCH(__m256i, _mm256_, si256, LOAD2, KV2, TAKE2);
            ROUNDS64(st, wk, 8, LINEAR);
            p += 128;
        }
        erase(wk, sizeof wk);
    }
    if (blocks) STITCH(__m128i, _mm_, si128, LOAD1, KV1, TAKE1);
}
#endif

/* Block kernels; bit k of sha_kernels() is set when kernel k runs on this CPU. */
enum { SHA_PORTABLE = 0, SHA_SSSE3 = 1, SHA_AVX2 = 2, SHA_HW = 3 };

#if defined(SHA_X86)
/* CPUID leaf `leaf`, subleaf `sub` into r[0..3] = EAX, EBX, ECX, EDX (0 past the highest leaf),
 * and XCR0. <intrin.h> on MSVC and Clang targeting MSVC (no <cpuid.h> there), <cpuid.h> and
 * XGETBV otherwise; callers read XCR0 only after seeing OSXSAVE. */
static void sha_cpuid(unsigned leaf, unsigned sub, unsigned r[4]) {
#if defined(_MSC_VER)
    int v[4];
    __cpuid(v, 0);
    if ((unsigned)v[0] < leaf) {
        r[0] = r[1] = r[2] = r[3] = 0;
        return;
    }
    __cpuidex(v, (int)leaf, (int)sub);
    for (int i = 0; i < 4; ++i) r[i] = (unsigned)v[i];
#else
    if (!__get_cpuid_count(leaf, sub, &r[0], &r[1], &r[2], &r[3])) r[0] = r[1] = r[2] = r[3] = 0;
#endif
}

#if defined(SHA_VEC)
static unsigned sha_xcr0(void) {
#if defined(_MSC_VER)
    return (unsigned)_xgetbv(0);
#else
    unsigned lo, hi;
    __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
    (void)hi;
    return lo;
#endif
}
#endif

static int32_t sha_kernels(void) {
    int32_t m = 1 << SHA_PORTABLE;
    unsigned l1[4], l7[4];
    sha_cpuid(1, 0, l1);
    sha_cpuid(7, 0, l7);
    const int ssse3 = (l1[2] >> 9) & 1, sse41 = (l1[2] >> 19) & 1;
    if (((l7[1] >> 29) & 1) && ssse3 && sse41) m |= 1 << SHA_HW;
#if defined(SHA_VEC)
    if (ssse3) m |= 1 << SHA_SSSE3;
    /* AVX2, BMI1 and BMI2, and AVX with the OS saving the XMM and YMM state (OSXSAVE, then XCR0
     * bits 1 and 2): the CPUID feature bits alone do not say the OS enabled YMM. */
    const unsigned avx2_bmi = (1u << 5) | (1u << 3) | (1u << 8);
    if (ssse3 && ((l1[2] >> 27) & 1) && ((l1[2] >> 28) & 1) && (l7[1] & avx2_bmi) == avx2_bmi &&
        (sha_xcr0() & 6) == 6) {
        m |= 1 << SHA_AVX2;
    }
#endif
    return m;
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
static int32_t sha_kernels(void) {
#if defined(__APPLE__)
    return (1 << SHA_PORTABLE) | (1 << SHA_HW);
#else
    return (getauxval(AT_HWCAP) & HWCAP_SHA2) ? (1 << SHA_PORTABLE) | (1 << SHA_HW) : 1 << SHA_PORTABLE;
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

#if !defined(SHA_X86) && !defined(SHA_ARM)
static int32_t sha_kernels(void) { return 1 << SHA_PORTABLE; }
FEATURE_VAR(sha_cached);
#endif

/* Run kernel `k` (one this CPU has). */
static void compress_with(int32_t k, uint32_t st[8], const uint8_t *p, size_t blocks) {
    switch (k) {
#if defined(SHA_X86)
    case SHA_HW: sha256_ni(st, p, blocks); return;
#elif defined(SHA_ARM)
    case SHA_HW: sha256_armv8(st, p, blocks); return;
#endif
#if defined(SHA_VEC)
    case SHA_AVX2: sha256_avx2(st, p, blocks); return;
    case SHA_SSSE3: sha256_ssse3(st, p, blocks); return;
#endif
    default: sha256_portable(st, p, blocks); return;
    }
}

/* sha_kernels() once per process (cached + 1, 0 meaning not yet read). */
FEATURE_VAR(sha_mask_cached);

static int32_t kernel_mask(void) {
    int32_t m = FEATURE_LOAD(sha_mask_cached);
    if (m <= 0) {
        m = sha_kernels() + 1;
        FEATURE_STORE(sha_mask_cached, m);
    }
    return m - 1;
}

/* Through the fastest kernel this CPU has. */
static void compress(uint32_t st[8], const uint8_t *p, size_t blocks) {
    int32_t k = FEATURE_LOAD(sha_cached);
    if (k < 0) {
        const int32_t m = kernel_mask();
        k = SHA_HW;
        while (k > SHA_PORTABLE && !((m >> k) & 1)) --k;
        FEATURE_STORE(sha_cached, k);
    }
    compress_with(k, st, p, blocks);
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

/* For tests and benchmarks: the bit set of block kernels this CPU runs (bit 0 portable C, 1 SSSE3,
 * 2 AVX2 + BMI2, 3 SHA extensions / ARMv8 SHA-256 instructions). */
int32_t pion_crypto_accel_sha256_kernels(void) {
    return kernel_mask();
}

/* pion_crypto_accel_sha256_blocks through kernel `kernel` alone. Returns 0, leaving `state`
 * unchanged, when this CPU lacks it. */
int32_t pion_crypto_accel_sha256_blocks_with(uint8_t *state, const uint8_t *p, int32_t blocks, int32_t kernel) {
    uint32_t st[8];
    if (kernel < 0 || kernel > SHA_HW || !((kernel_mask() >> kernel) & 1)) return 0;
    if (!state || !p || blocks <= 0) return 1;
    memcpy(st, state, sizeof st);
    compress_with(kernel, st, p, (size_t)blocks);
    memcpy(state, st, sizeof st);
    erase(st, sizeof st);
    return 1;
}
