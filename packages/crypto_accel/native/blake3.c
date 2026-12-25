/* BLAKE3 for crypto_accel: ARM64 NEON (4-way), x86-64 AVX2 (8-way) and SSE4.1 (4-way),
 * and portable C fallback. Follows the public BLAKE3 specification (CC0-1.0 / Apache-2.0).
 * Runtime CPU feature detection on x86-64 (CPUID + OSXSAVE/XCR0) cached once per process.
 * Stateless functions over caller buffers: one-shot hash, keyed_hash, derive_key (with XOF)
 * and streaming hasher whose fixed 1872-byte state lives in Pion `Bytes`. */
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
#define FEATURE_VAR(name) static volatile int32_t name = -1
#define FEATURE_LOAD(x) (x)
#define FEATURE_STORE(x, v) ((x) = (v))
#endif
#endif

#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>
#if defined(_MSC_VER)
#include <intrin.h>
#else
#include <cpuid.h>
#endif
#define B3_X86 1
#define B3_SSE41_TARGET __attribute__((target("sse4.1,ssse3")))
#define B3_AVX2_TARGET __attribute__((target("avx2")))
#endif

#if defined(__aarch64__) && !defined(__AARCH64EB__) && (defined(__GNUC__) || defined(__clang__))
#include <arm_neon.h>
#define B3_ARM_NEON 1
#endif

#define B3_KEY_LEN 32
#define B3_OUT_LEN 32
#define B3_BLOCK_LEN 64
#define B3_CHUNK_LEN 1024
#define B3_MAX_DEPTH 54
#define B3_MAX_SIMD_DEGREE 8

/* Domain separation flags (BLAKE3 spec section 2.1). */
#define B3_FLAG_CHUNK_START (1U << 0)
#define B3_FLAG_CHUNK_END (1U << 1)
#define B3_FLAG_PARENT (1U << 2)
#define B3_FLAG_ROOT (1U << 3)
#define B3_FLAG_KEYED_HASH (1U << 4)
#define B3_FLAG_DERIVE_KEY_CONTEXT (1U << 5)
#define B3_FLAG_DERIVE_KEY_MATERIAL (1U << 6)

/* Kernel IDs; bit k of pion_crypto_accel_blake3_kernels() is set when kernel k runs on this CPU. */
enum { B3_PORTABLE = 0, B3_NEON = 1, B3_SSE41 = 2, B3_AVX2 = 3 };

static const uint32_t B3_IV[8] = {
    0x6A09E667U, 0xBB67AE85U, 0x3C6EF372U, 0xA54FF53AU,
    0x510E527FU, 0x9B05688CU, 0x1F83D9ABU, 0x5BE0CD19U,
};

static const uint8_t B3_MSG_SCHEDULE[7][16] = {
    {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15},
    {2, 6, 3, 10, 7, 0, 4, 13, 1, 11, 12, 5, 9, 14, 15, 8},
    {3, 4, 10, 12, 13, 2, 7, 14, 6, 5, 9, 0, 11, 15, 8, 1},
    {10, 7, 12, 9, 14, 3, 13, 15, 4, 0, 11, 2, 5, 8, 1, 6},
    {12, 13, 9, 11, 15, 10, 14, 8, 7, 2, 5, 3, 0, 1, 6, 4},
    {9, 14, 11, 5, 8, 12, 15, 1, 13, 3, 0, 10, 2, 6, 4, 7},
    {11, 15, 5, 0, 1, 9, 8, 6, 14, 10, 2, 12, 3, 4, 7, 13},
};

static inline uint32_t b3_rotr32(uint32_t x, uint32_t n) {
    return (x >> n) | (x << (32U - n));
}

static inline uint32_t b3_load32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static inline uint64_t b3_load64(const uint8_t *p) {
    return (uint64_t)b3_load32(p) | ((uint64_t)b3_load32(p + 4) << 32);
}

static inline void b3_store32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)v;
    p[1] = (uint8_t)(v >> 8);
    p[2] = (uint8_t)(v >> 16);
    p[3] = (uint8_t)(v >> 24);
}

static inline void b3_store64(uint8_t *p, uint64_t v) {
    b3_store32(p, (uint32_t)v);
    b3_store32(p + 4, (uint32_t)(v >> 32));
}

static inline void b3_load_key_words(const uint8_t key[32], uint32_t out[8]) {
    for (int i = 0; i < 8; ++i) out[i] = b3_load32(key + 4 * i);
}

static inline void b3_store_cv_words(uint8_t out[32], const uint32_t cv[8]) {
    for (int i = 0; i < 8; ++i) b3_store32(out + 4 * i, cv[i]);
}

static void b3_erase(void *p, size_t n) {
#if defined(__GNUC__) || defined(__clang__)
    memset(p, 0, n);
    __asm__ __volatile__("" : : "r"(p) : "memory");
#else
    volatile uint8_t *v = (volatile uint8_t *)p;
    while (n--) *v++ = 0;
#endif
}

/* Largest power of 2 <= x (x > 0). */
static inline size_t b3_round_down_pow2(size_t x) {
#if defined(__GNUC__) || defined(__clang__)
    return (size_t)1 << ((sizeof(unsigned long long) * 8 - 1) - (unsigned)__builtin_clzll((unsigned long long)x));
#else
    size_t p = 1;
    while ((p << 1) <= x && (p << 1) != 0) p <<= 1;
    return p;
#endif
}

/* Trailing zero bits of x (x > 0). */
static inline unsigned b3_ctz64(uint64_t x) {
#if defined(__GNUC__) || defined(__clang__)
    return (unsigned)__builtin_ctzll((unsigned long long)x);
#else
    unsigned n = 0;
    while ((x & 1U) == 0) {
        x >>= 1;
        ++n;
    }
    return n;
#endif
}

/* ----------------------------------------------------- Portable scalar compression */

#define B3_G(s, a, b, c, d, mx, my)         \
    do {                                    \
        (s)[a] = (s)[a] + (s)[b] + (mx);    \
        (s)[d] = b3_rotr32((s)[d] ^ (s)[a], 16); \
        (s)[c] = (s)[c] + (s)[d];           \
        (s)[b] = b3_rotr32((s)[b] ^ (s)[c], 12); \
        (s)[a] = (s)[a] + (s)[b] + (my);    \
        (s)[d] = b3_rotr32((s)[d] ^ (s)[a], 8);  \
        (s)[c] = (s)[c] + (s)[d];           \
        (s)[b] = b3_rotr32((s)[b] ^ (s)[c], 7);  \
    } while (0)

static inline void b3_round_portable(uint32_t s[16], const uint32_t m[16], size_t r) {
    const uint8_t *sch = B3_MSG_SCHEDULE[r];
    B3_G(s, 0, 4, 8, 12, m[sch[0]], m[sch[1]]);
    B3_G(s, 1, 5, 9, 13, m[sch[2]], m[sch[3]]);
    B3_G(s, 2, 6, 10, 14, m[sch[4]], m[sch[5]]);
    B3_G(s, 3, 7, 11, 15, m[sch[6]], m[sch[7]]);
    B3_G(s, 0, 5, 10, 15, m[sch[8]], m[sch[9]]);
    B3_G(s, 1, 6, 11, 12, m[sch[10]], m[sch[11]]);
    B3_G(s, 2, 7, 8, 13, m[sch[12]], m[sch[13]]);
    B3_G(s, 3, 4, 9, 14, m[sch[14]], m[sch[15]]);
}

static void b3_compress_pre_portable(
    uint32_t state[16],
    const uint32_t cv[8],
    const uint8_t block[B3_BLOCK_LEN],
    uint8_t block_len,
    uint64_t counter,
    uint8_t flags) {
    uint32_t m[16];
    for (int i = 0; i < 16; ++i) m[i] = b3_load32(block + 4 * i);
    state[0] = cv[0]; state[1] = cv[1]; state[2] = cv[2]; state[3] = cv[3];
    state[4] = cv[4]; state[5] = cv[5]; state[6] = cv[6]; state[7] = cv[7];
    state[8] = B3_IV[0]; state[9] = B3_IV[1]; state[10] = B3_IV[2]; state[11] = B3_IV[3];
    state[12] = (uint32_t)counter;
    state[13] = (uint32_t)(counter >> 32);
    state[14] = (uint32_t)block_len;
    state[15] = (uint32_t)flags;

    b3_round_portable(state, m, 0);
    b3_round_portable(state, m, 1);
    b3_round_portable(state, m, 2);
    b3_round_portable(state, m, 3);
    b3_round_portable(state, m, 4);
    b3_round_portable(state, m, 5);
    b3_round_portable(state, m, 6);
}

static void b3_compress_in_place_portable(
    uint32_t cv[8],
    const uint8_t block[B3_BLOCK_LEN],
    uint8_t block_len,
    uint64_t counter,
    uint8_t flags) {
    uint32_t s[16];
    b3_compress_pre_portable(s, cv, block, block_len, counter, flags);
    for (int i = 0; i < 8; ++i) cv[i] = s[i] ^ s[i + 8];
}

static void b3_compress_xof_portable(
    const uint32_t cv[8],
    const uint8_t block[B3_BLOCK_LEN],
    uint8_t block_len,
    uint64_t counter,
    uint8_t flags,
    uint8_t out[64]) {
    uint32_t s[16];
    b3_compress_pre_portable(s, cv, block, block_len, counter, flags);
    for (int i = 0; i < 8; ++i) {
        b3_store32(out + 4 * i, s[i] ^ s[i + 8]);
        b3_store32(out + 32 + 4 * i, s[i + 8] ^ cv[i]);
    }
}

static void b3_hash_one_portable(
    const uint8_t *input,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t out[B3_OUT_LEN]) {
    uint32_t cv[8];
    memcpy(cv, key, 32);
    uint8_t block_flags = flags | flags_start;
    while (blocks > 0) {
        if (blocks == 1) block_flags |= flags_end;
        b3_compress_in_place_portable(cv, input, B3_BLOCK_LEN, counter, block_flags);
        input += B3_BLOCK_LEN;
        blocks -= 1;
        block_flags = flags;
    }
    b3_store_cv_words(out, cv);
}

static void b3_hash_many_portable(
    const uint8_t *const *inputs,
    size_t num_inputs,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out) {
    while (num_inputs > 0) {
        b3_hash_one_portable(inputs[0], blocks, key, counter, flags, flags_start, flags_end, out);
        if (increment_counter) counter += 1;
        inputs += 1;
        num_inputs -= 1;
        out += B3_OUT_LEN;
    }
}

/* ----------------------------------------------------- ARM64 NEON 4-way kernel */
#if defined(B3_ARM_NEON)

static inline uint32x4_t neon_rotr16(uint32x4_t x) {
    return vreinterpretq_u32_u16(vrev32q_u16(vreinterpretq_u16_u32(x)));
}

static inline uint32x4_t neon_rotr12(uint32x4_t x) {
    return vsriq_n_u32(vshlq_n_u32(x, 20), x, 12);
}

static inline uint32x4_t neon_rotr8(uint32x4_t x, uint8x16_t tbl) {
    return vreinterpretq_u32_u8(vqtbl1q_u8(vreinterpretq_u8_u32(x), tbl));
}

static inline uint32x4_t neon_rotr7(uint32x4_t x) {
    return vsriq_n_u32(vshlq_n_u32(x, 25), x, 7);
}

#define NEON_TRANSPOSE4(a, b, c, d)                                                 \
    do {                                                                            \
        uint32x4_t t0_ = vzip1q_u32((a), (b));                                      \
        uint32x4_t t1_ = vzip2q_u32((a), (b));                                      \
        uint32x4_t t2_ = vzip1q_u32((c), (d));                                      \
        uint32x4_t t3_ = vzip2q_u32((c), (d));                                      \
        (a) = vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t0_), vreinterpretq_u64_u32(t2_))); \
        (b) = vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t0_), vreinterpretq_u64_u32(t2_))); \
        (c) = vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t1_), vreinterpretq_u64_u32(t3_))); \
        (d) = vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t1_), vreinterpretq_u64_u32(t3_))); \
    } while (0)

#define NEON_G(v, a, b, c, d, mx, my, r8)                   \
    do {                                                    \
        (v)[a] = vaddq_u32(vaddq_u32((v)[a], (v)[b]), (mx));\
        (v)[d] = neon_rotr16(veorq_u32((v)[d], (v)[a]));    \
        (v)[c] = vaddq_u32((v)[c], (v)[d]);                 \
        (v)[b] = neon_rotr12(veorq_u32((v)[b], (v)[c]));    \
        (v)[a] = vaddq_u32(vaddq_u32((v)[a], (v)[b]), (my));\
        (v)[d] = neon_rotr8(veorq_u32((v)[d], (v)[a]), r8); \
        (v)[c] = vaddq_u32((v)[c], (v)[d]);                 \
        (v)[b] = neon_rotr7(veorq_u32((v)[b], (v)[c]));     \
    } while (0)

#define NEON_ROUND(v, m, r, r8)                                                         \
    do {                                                                                \
        NEON_G((v), 0, 4, 8, 12, (m)[B3_MSG_SCHEDULE[r][0]], (m)[B3_MSG_SCHEDULE[r][1]], r8);   \
        NEON_G((v), 1, 5, 9, 13, (m)[B3_MSG_SCHEDULE[r][2]], (m)[B3_MSG_SCHEDULE[r][3]], r8);   \
        NEON_G((v), 2, 6, 10, 14, (m)[B3_MSG_SCHEDULE[r][4]], (m)[B3_MSG_SCHEDULE[r][5]], r8);  \
        NEON_G((v), 3, 7, 11, 15, (m)[B3_MSG_SCHEDULE[r][6]], (m)[B3_MSG_SCHEDULE[r][7]], r8);  \
        NEON_G((v), 0, 5, 10, 15, (m)[B3_MSG_SCHEDULE[r][8]], (m)[B3_MSG_SCHEDULE[r][9]], r8);  \
        NEON_G((v), 1, 6, 11, 12, (m)[B3_MSG_SCHEDULE[r][10]], (m)[B3_MSG_SCHEDULE[r][11]], r8);\
        NEON_G((v), 2, 7, 8, 13, (m)[B3_MSG_SCHEDULE[r][12]], (m)[B3_MSG_SCHEDULE[r][13]], r8); \
        NEON_G((v), 3, 4, 9, 14, (m)[B3_MSG_SCHEDULE[r][14]], (m)[B3_MSG_SCHEDULE[r][15]], r8); \
    } while (0)

static void b3_hash4_neon(
    const uint8_t *const inputs[4],
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out,
    size_t num_out) {
    static const uint8_t ROT8_BYTES[16] = {
        1, 2, 3, 0, 5, 6, 7, 4, 9, 10, 11, 8, 13, 14, 15, 12,
    };
    const uint8x16_t r8 = vld1q_u8(ROT8_BYTES);
    uint32x4_t h[8];
    for (int i = 0; i < 8; ++i) h[i] = vdupq_n_u32(key[i]);

    uint32_t c_lo_arr[4], c_hi_arr[4];
    for (int i = 0; i < 4; ++i) {
        uint64_t c = increment_counter ? (counter + (uint64_t)i) : counter;
        c_lo_arr[i] = (uint32_t)c;
        c_hi_arr[i] = (uint32_t)(c >> 32);
    }
    const uint32x4_t ctr_lo = vld1q_u32(c_lo_arr);
    const uint32x4_t ctr_hi = vld1q_u32(c_hi_arr);
    const uint32x4_t iv0 = vdupq_n_u32(B3_IV[0]);
    const uint32x4_t iv1 = vdupq_n_u32(B3_IV[1]);
    const uint32x4_t iv2 = vdupq_n_u32(B3_IV[2]);
    const uint32x4_t iv3 = vdupq_n_u32(B3_IV[3]);
    const uint32x4_t blen = vdupq_n_u32(B3_BLOCK_LEN);

    const uint8_t *p0 = inputs[0];
    const uint8_t *p1 = inputs[1];
    const uint8_t *p2 = inputs[2];
    const uint8_t *p3 = inputs[3];

    uint8_t block_flags = flags | flags_start;
    for (size_t b = 0; b < blocks; ++b) {
        if (b + 1 == blocks) block_flags |= flags_end;
        uint32x4_t m[16];
        for (int g = 0; g < 4; ++g) {
            uint32x4_t a = vreinterpretq_u32_u8(vld1q_u8(p0 + 16 * g));
            uint32x4_t b_ = vreinterpretq_u32_u8(vld1q_u8(p1 + 16 * g));
            uint32x4_t c = vreinterpretq_u32_u8(vld1q_u8(p2 + 16 * g));
            uint32x4_t d = vreinterpretq_u32_u8(vld1q_u8(p3 + 16 * g));
            NEON_TRANSPOSE4(a, b_, c, d);
            m[4 * g + 0] = a;
            m[4 * g + 1] = b_;
            m[4 * g + 2] = c;
            m[4 * g + 3] = d;
        }
        p0 += B3_BLOCK_LEN;
        p1 += B3_BLOCK_LEN;
        p2 += B3_BLOCK_LEN;
        p3 += B3_BLOCK_LEN;

        uint32x4_t v[16];
        for (int i = 0; i < 8; ++i) v[i] = h[i];
        v[8] = iv0;
        v[9] = iv1;
        v[10] = iv2;
        v[11] = iv3;
        v[12] = ctr_lo;
        v[13] = ctr_hi;
        v[14] = blen;
        v[15] = vdupq_n_u32((uint32_t)block_flags);

        NEON_ROUND(v, m, 0, r8);
        NEON_ROUND(v, m, 1, r8);
        NEON_ROUND(v, m, 2, r8);
        NEON_ROUND(v, m, 3, r8);
        NEON_ROUND(v, m, 4, r8);
        NEON_ROUND(v, m, 5, r8);
        NEON_ROUND(v, m, 6, r8);

        for (int i = 0; i < 8; ++i) h[i] = veorq_u32(v[i], v[i + 8]);
        block_flags = flags;
    }

    NEON_TRANSPOSE4(h[0], h[1], h[2], h[3]);
    NEON_TRANSPOSE4(h[4], h[5], h[6], h[7]);

    if (num_out >= 1) {
        vst1q_u8(out + 0, vreinterpretq_u8_u32(h[0]));
        vst1q_u8(out + 16, vreinterpretq_u8_u32(h[4]));
    }
    if (num_out >= 2) {
        vst1q_u8(out + 32, vreinterpretq_u8_u32(h[1]));
        vst1q_u8(out + 48, vreinterpretq_u8_u32(h[5]));
    }
    if (num_out >= 3) {
        vst1q_u8(out + 64, vreinterpretq_u8_u32(h[2]));
        vst1q_u8(out + 80, vreinterpretq_u8_u32(h[6]));
    }
    if (num_out >= 4) {
        vst1q_u8(out + 96, vreinterpretq_u8_u32(h[3]));
        vst1q_u8(out + 112, vreinterpretq_u8_u32(h[7]));
    }
}

static void b3_hash_many_neon(
    const uint8_t *const *inputs,
    size_t num_inputs,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out) {
    while (num_inputs >= 4) {
        b3_hash4_neon(inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, 4);
        if (increment_counter) counter += 4;
        inputs += 4;
        num_inputs -= 4;
        out += 4 * B3_OUT_LEN;
    }
    if (num_inputs >= 2) {
        const uint8_t *pad[4] = {
            inputs[0],
            inputs[1],
            num_inputs >= 3 ? inputs[2] : inputs[0],
            inputs[0],
        };
        b3_hash4_neon(pad, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, num_inputs);
        return;
    }
    if (num_inputs == 1) {
        b3_hash_one_portable(inputs[0], blocks, key, counter, flags, flags_start, flags_end, out);
    }
}
#endif /* B3_ARM_NEON */

/* ----------------------------------------------------- x86-64 SSE4.1 & AVX2 kernels */
#if defined(B3_X86)

static inline B3_SSE41_TARGET __m128i sse_rotr16(__m128i x, __m128i m16) {
    return _mm_shuffle_epi8(x, m16);
}

static inline B3_SSE41_TARGET __m128i sse_rotr12(__m128i x) {
    return _mm_xor_si128(_mm_srli_epi32(x, 12), _mm_slli_epi32(x, 20));
}

static inline B3_SSE41_TARGET __m128i sse_rotr8(__m128i x, __m128i m8) {
    return _mm_shuffle_epi8(x, m8);
}

static inline B3_SSE41_TARGET __m128i sse_rotr7(__m128i x) {
    return _mm_xor_si128(_mm_srli_epi32(x, 7), _mm_slli_epi32(x, 25));
}

#define SSE_TRANSPOSE4(a, b, c, d)                     \
    do {                                               \
        __m128i t0_ = _mm_unpacklo_epi32((a), (b));    \
        __m128i t1_ = _mm_unpackhi_epi32((a), (b));    \
        __m128i t2_ = _mm_unpacklo_epi32((c), (d));    \
        __m128i t3_ = _mm_unpackhi_epi32((c), (d));    \
        (a) = _mm_unpacklo_epi64(t0_, t2_);            \
        (b) = _mm_unpackhi_epi64(t0_, t2_);            \
        (c) = _mm_unpacklo_epi64(t1_, t3_);            \
        (d) = _mm_unpackhi_epi64(t1_, t3_);            \
    } while (0)

#define SSE_G(v, a, b, c, d, mx, my, m16, m8)                               \
    do {                                                                    \
        (v)[a] = _mm_add_epi32(_mm_add_epi32((v)[a], (v)[b]), (mx));        \
        (v)[d] = sse_rotr16(_mm_xor_si128((v)[d], (v)[a]), (m16));          \
        (v)[c] = _mm_add_epi32((v)[c], (v)[d]);                             \
        (v)[b] = sse_rotr12(_mm_xor_si128((v)[b], (v)[c]));                 \
        (v)[a] = _mm_add_epi32(_mm_add_epi32((v)[a], (v)[b]), (my));        \
        (v)[d] = sse_rotr8(_mm_xor_si128((v)[d], (v)[a]), (m8));            \
        (v)[c] = _mm_add_epi32((v)[c], (v)[d]);                             \
        (v)[b] = sse_rotr7(_mm_xor_si128((v)[b], (v)[c]));                  \
    } while (0)

#define SSE_ROUND(v, m, r, m16, m8)                                                                 \
    do {                                                                                            \
        SSE_G((v), 0, 4, 8, 12, (m)[B3_MSG_SCHEDULE[r][0]], (m)[B3_MSG_SCHEDULE[r][1]], m16, m8);   \
        SSE_G((v), 1, 5, 9, 13, (m)[B3_MSG_SCHEDULE[r][2]], (m)[B3_MSG_SCHEDULE[r][3]], m16, m8);   \
        SSE_G((v), 2, 6, 10, 14, (m)[B3_MSG_SCHEDULE[r][4]], (m)[B3_MSG_SCHEDULE[r][5]], m16, m8);  \
        SSE_G((v), 3, 7, 11, 15, (m)[B3_MSG_SCHEDULE[r][6]], (m)[B3_MSG_SCHEDULE[r][7]], m16, m8);  \
        SSE_G((v), 0, 5, 10, 15, (m)[B3_MSG_SCHEDULE[r][8]], (m)[B3_MSG_SCHEDULE[r][9]], m16, m8);  \
        SSE_G((v), 1, 6, 11, 12, (m)[B3_MSG_SCHEDULE[r][10]], (m)[B3_MSG_SCHEDULE[r][11]], m16, m8);\
        SSE_G((v), 2, 7, 8, 13, (m)[B3_MSG_SCHEDULE[r][12]], (m)[B3_MSG_SCHEDULE[r][13]], m16, m8); \
        SSE_G((v), 3, 4, 9, 14, (m)[B3_MSG_SCHEDULE[r][14]], (m)[B3_MSG_SCHEDULE[r][15]], m16, m8); \
    } while (0)

static B3_SSE41_TARGET void b3_hash4_sse41(
    const uint8_t *const inputs[4],
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out,
    size_t num_out) {
    const __m128i m16 = _mm_setr_epi8(2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13);
    const __m128i m8 = _mm_setr_epi8(1, 2, 3, 0, 5, 6, 7, 4, 9, 10, 11, 8, 13, 14, 15, 12);
    __m128i h[8];
    for (int i = 0; i < 8; ++i) h[i] = _mm_set1_epi32((int)key[i]);

    int32_t c_lo[4], c_hi[4];
    for (int i = 0; i < 4; ++i) {
        uint64_t c = increment_counter ? (counter + (uint64_t)i) : counter;
        c_lo[i] = (int32_t)(uint32_t)c;
        c_hi[i] = (int32_t)(uint32_t)(c >> 32);
    }
    const __m128i ctr_lo = _mm_loadu_si128((const __m128i *)(const void *)c_lo);
    const __m128i ctr_hi = _mm_loadu_si128((const __m128i *)(const void *)c_hi);
    const __m128i iv0 = _mm_set1_epi32((int)B3_IV[0]);
    const __m128i iv1 = _mm_set1_epi32((int)B3_IV[1]);
    const __m128i iv2 = _mm_set1_epi32((int)B3_IV[2]);
    const __m128i iv3 = _mm_set1_epi32((int)B3_IV[3]);
    const __m128i blen = _mm_set1_epi32(B3_BLOCK_LEN);

    const uint8_t *p0 = inputs[0], *p1 = inputs[1], *p2 = inputs[2], *p3 = inputs[3];
    uint8_t block_flags = flags | flags_start;
    for (size_t b = 0; b < blocks; ++b) {
        if (b + 1 == blocks) block_flags |= flags_end;
        __m128i m[16];
        for (int g = 0; g < 4; ++g) {
            __m128i a = _mm_loadu_si128((const __m128i *)(const void *)(p0 + 16 * g));
            __m128i b_ = _mm_loadu_si128((const __m128i *)(const void *)(p1 + 16 * g));
            __m128i c = _mm_loadu_si128((const __m128i *)(const void *)(p2 + 16 * g));
            __m128i d = _mm_loadu_si128((const __m128i *)(const void *)(p3 + 16 * g));
            SSE_TRANSPOSE4(a, b_, c, d);
            m[4 * g + 0] = a; m[4 * g + 1] = b_; m[4 * g + 2] = c; m[4 * g + 3] = d;
        }
        p0 += B3_BLOCK_LEN; p1 += B3_BLOCK_LEN; p2 += B3_BLOCK_LEN; p3 += B3_BLOCK_LEN;

        __m128i v[16];
        for (int i = 0; i < 8; ++i) v[i] = h[i];
        v[8] = iv0; v[9] = iv1; v[10] = iv2; v[11] = iv3;
        v[12] = ctr_lo; v[13] = ctr_hi; v[14] = blen; v[15] = _mm_set1_epi32((int)block_flags);

        SSE_ROUND(v, m, 0, m16, m8);
        SSE_ROUND(v, m, 1, m16, m8);
        SSE_ROUND(v, m, 2, m16, m8);
        SSE_ROUND(v, m, 3, m16, m8);
        SSE_ROUND(v, m, 4, m16, m8);
        SSE_ROUND(v, m, 5, m16, m8);
        SSE_ROUND(v, m, 6, m16, m8);

        for (int i = 0; i < 8; ++i) h[i] = _mm_xor_si128(v[i], v[i + 8]);
        block_flags = flags;
    }

    SSE_TRANSPOSE4(h[0], h[1], h[2], h[3]);
    SSE_TRANSPOSE4(h[4], h[5], h[6], h[7]);

    if (num_out >= 1) {
        _mm_storeu_si128((__m128i *)(void *)(out + 0), h[0]);
        _mm_storeu_si128((__m128i *)(void *)(out + 16), h[4]);
    }
    if (num_out >= 2) {
        _mm_storeu_si128((__m128i *)(void *)(out + 32), h[1]);
        _mm_storeu_si128((__m128i *)(void *)(out + 48), h[5]);
    }
    if (num_out >= 3) {
        _mm_storeu_si128((__m128i *)(void *)(out + 64), h[2]);
        _mm_storeu_si128((__m128i *)(void *)(out + 80), h[6]);
    }
    if (num_out >= 4) {
        _mm_storeu_si128((__m128i *)(void *)(out + 96), h[3]);
        _mm_storeu_si128((__m128i *)(void *)(out + 112), h[7]);
    }
}

static B3_SSE41_TARGET void b3_hash_many_sse41(
    const uint8_t *const *inputs,
    size_t num_inputs,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out) {
    while (num_inputs >= 4) {
        b3_hash4_sse41(inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, 4);
        if (increment_counter) counter += 4;
        inputs += 4;
        num_inputs -= 4;
        out += 4 * B3_OUT_LEN;
    }
    if (num_inputs >= 2) {
        const uint8_t *pad[4] = {
            inputs[0], inputs[1], num_inputs >= 3 ? inputs[2] : inputs[0], inputs[0],
        };
        b3_hash4_sse41(pad, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, num_inputs);
        return;
    }
    if (num_inputs == 1) {
        b3_hash_one_portable(inputs[0], blocks, key, counter, flags, flags_start, flags_end, out);
    }
}

static inline B3_AVX2_TARGET __m256i avx2_rotr16(__m256i x, __m256i m16) {
    return _mm256_shuffle_epi8(x, m16);
}

static inline B3_AVX2_TARGET __m256i avx2_rotr12(__m256i x) {
    return _mm256_xor_si256(_mm256_srli_epi32(x, 12), _mm256_slli_epi32(x, 20));
}

static inline B3_AVX2_TARGET __m256i avx2_rotr8(__m256i x, __m256i m8) {
    return _mm256_shuffle_epi8(x, m8);
}

static inline B3_AVX2_TARGET __m256i avx2_rotr7(__m256i x) {
    return _mm256_xor_si256(_mm256_srli_epi32(x, 7), _mm256_slli_epi32(x, 25));
}

/* Transpose two independent 4x4 blocks inside 256-bit registers (lanes 0..3 and 4..7). */
#define AVX2_TRANSPOSE4_PAIR(a, b, c, d)                    \
    do {                                                    \
        __m256i t0_ = _mm256_unpacklo_epi32((a), (b));      \
        __m256i t1_ = _mm256_unpackhi_epi32((a), (b));      \
        __m256i t2_ = _mm256_unpacklo_epi32((c), (d));      \
        __m256i t3_ = _mm256_unpackhi_epi32((c), (d));      \
        (a) = _mm256_unpacklo_epi64(t0_, t2_);              \
        (b) = _mm256_unpackhi_epi64(t0_, t2_);              \
        (c) = _mm256_unpacklo_epi64(t1_, t3_);              \
        (d) = _mm256_unpackhi_epi64(t1_, t3_);              \
    } while (0)

#define AVX2_LOAD_PAIR(lo_ptr, hi_ptr) \
    _mm256_inserti128_si256(           \
        _mm256_castsi128_si256(_mm_loadu_si128((const __m128i *)(const void *)(lo_ptr))), \
        _mm_loadu_si128((const __m128i *)(const void *)(hi_ptr)), 1)

#define AVX2_G(v, a, b, c, d, mx, my, m16, m8)                                  \
    do {                                                                        \
        (v)[a] = _mm256_add_epi32(_mm256_add_epi32((v)[a], (v)[b]), (mx));      \
        (v)[d] = avx2_rotr16(_mm256_xor_si256((v)[d], (v)[a]), (m16));          \
        (v)[c] = _mm256_add_epi32((v)[c], (v)[d]);                              \
        (v)[b] = avx2_rotr12(_mm256_xor_si256((v)[b], (v)[c]));                 \
        (v)[a] = _mm256_add_epi32(_mm256_add_epi32((v)[a], (v)[b]), (my));      \
        (v)[d] = avx2_rotr8(_mm256_xor_si256((v)[d], (v)[a]), (m8));            \
        (v)[c] = _mm256_add_epi32((v)[c], (v)[d]);                              \
        (v)[b] = avx2_rotr7(_mm256_xor_si256((v)[b], (v)[c]));                  \
    } while (0)

#define AVX2_ROUND(v, m, r, m16, m8)                                                                 \
    do {                                                                                             \
        AVX2_G((v), 0, 4, 8, 12, (m)[B3_MSG_SCHEDULE[r][0]], (m)[B3_MSG_SCHEDULE[r][1]], m16, m8);   \
        AVX2_G((v), 1, 5, 9, 13, (m)[B3_MSG_SCHEDULE[r][2]], (m)[B3_MSG_SCHEDULE[r][3]], m16, m8);   \
        AVX2_G((v), 2, 6, 10, 14, (m)[B3_MSG_SCHEDULE[r][4]], (m)[B3_MSG_SCHEDULE[r][5]], m16, m8);  \
        AVX2_G((v), 3, 7, 11, 15, (m)[B3_MSG_SCHEDULE[r][6]], (m)[B3_MSG_SCHEDULE[r][7]], m16, m8);  \
        AVX2_G((v), 0, 5, 10, 15, (m)[B3_MSG_SCHEDULE[r][8]], (m)[B3_MSG_SCHEDULE[r][9]], m16, m8);  \
        AVX2_G((v), 1, 6, 11, 12, (m)[B3_MSG_SCHEDULE[r][10]], (m)[B3_MSG_SCHEDULE[r][11]], m16, m8);\
        AVX2_G((v), 2, 7, 8, 13, (m)[B3_MSG_SCHEDULE[r][12]], (m)[B3_MSG_SCHEDULE[r][13]], m16, m8); \
        AVX2_G((v), 3, 4, 9, 14, (m)[B3_MSG_SCHEDULE[r][14]], (m)[B3_MSG_SCHEDULE[r][15]], m16, m8); \
    } while (0)

static B3_AVX2_TARGET void b3_hash8_avx2(
    const uint8_t *const inputs[8],
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out,
    size_t num_out) {
    const __m256i m16 = _mm256_setr_epi8(
        2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13,
        2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13);
    const __m256i m8 = _mm256_setr_epi8(
        1, 2, 3, 0, 5, 6, 7, 4, 9, 10, 11, 8, 13, 14, 15, 12,
        1, 2, 3, 0, 5, 6, 7, 4, 9, 10, 11, 8, 13, 14, 15, 12);
    __m256i h[8];
    for (int i = 0; i < 8; ++i) h[i] = _mm256_set1_epi32((int)key[i]);

    int32_t c_lo[8], c_hi[8];
    for (int i = 0; i < 8; ++i) {
        uint64_t c = increment_counter ? (counter + (uint64_t)i) : counter;
        c_lo[i] = (int32_t)(uint32_t)c;
        c_hi[i] = (int32_t)(uint32_t)(c >> 32);
    }
    const __m256i ctr_lo = _mm256_loadu_si256((const __m256i *)(const void *)c_lo);
    const __m256i ctr_hi = _mm256_loadu_si256((const __m256i *)(const void *)c_hi);
    const __m256i iv0 = _mm256_set1_epi32((int)B3_IV[0]);
    const __m256i iv1 = _mm256_set1_epi32((int)B3_IV[1]);
    const __m256i iv2 = _mm256_set1_epi32((int)B3_IV[2]);
    const __m256i iv3 = _mm256_set1_epi32((int)B3_IV[3]);
    const __m256i blen = _mm256_set1_epi32(B3_BLOCK_LEN);

    const uint8_t *p[8];
    for (int i = 0; i < 8; ++i) p[i] = inputs[i];

    uint8_t block_flags = flags | flags_start;
    for (size_t b = 0; b < blocks; ++b) {
        if (b + 1 == blocks) block_flags |= flags_end;
        __m256i m[16];
        for (int g = 0; g < 4; ++g) {
            __m256i a = AVX2_LOAD_PAIR(p[0] + 16 * g, p[4] + 16 * g);
            __m256i b_ = AVX2_LOAD_PAIR(p[1] + 16 * g, p[5] + 16 * g);
            __m256i c = AVX2_LOAD_PAIR(p[2] + 16 * g, p[6] + 16 * g);
            __m256i d = AVX2_LOAD_PAIR(p[3] + 16 * g, p[7] + 16 * g);
            AVX2_TRANSPOSE4_PAIR(a, b_, c, d);
            m[4 * g + 0] = a; m[4 * g + 1] = b_; m[4 * g + 2] = c; m[4 * g + 3] = d;
        }
        for (int i = 0; i < 8; ++i) p[i] += B3_BLOCK_LEN;

        __m256i v[16];
        for (int i = 0; i < 8; ++i) v[i] = h[i];
        v[8] = iv0; v[9] = iv1; v[10] = iv2; v[11] = iv3;
        v[12] = ctr_lo; v[13] = ctr_hi; v[14] = blen; v[15] = _mm256_set1_epi32((int)block_flags);

        AVX2_ROUND(v, m, 0, m16, m8);
        AVX2_ROUND(v, m, 1, m16, m8);
        AVX2_ROUND(v, m, 2, m16, m8);
        AVX2_ROUND(v, m, 3, m16, m8);
        AVX2_ROUND(v, m, 4, m16, m8);
        AVX2_ROUND(v, m, 5, m16, m8);
        AVX2_ROUND(v, m, 6, m16, m8);

        for (int i = 0; i < 8; ++i) h[i] = _mm256_xor_si256(v[i], v[i + 8]);
        block_flags = flags;
    }

    AVX2_TRANSPOSE4_PAIR(h[0], h[1], h[2], h[3]);
    AVX2_TRANSPOSE4_PAIR(h[4], h[5], h[6], h[7]);

    for (size_t i = 0; i < num_out && i < 4; ++i) {
        _mm_storeu_si128((__m128i *)(void *)(out + 32 * i), _mm256_castsi256_si128(h[i]));
        _mm_storeu_si128((__m128i *)(void *)(out + 32 * i + 16), _mm256_castsi256_si128(h[i + 4]));
    }
    for (size_t i = 4; i < num_out && i < 8; ++i) {
        _mm_storeu_si128((__m128i *)(void *)(out + 32 * i), _mm256_extracti128_si256(h[i - 4], 1));
        _mm_storeu_si128((__m128i *)(void *)(out + 32 * i + 16), _mm256_extracti128_si256(h[i], 1));
    }
}

static B3_AVX2_TARGET void b3_hash_many_avx2(
    const uint8_t *const *inputs,
    size_t num_inputs,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out) {
    while (num_inputs >= 8) {
        b3_hash8_avx2(inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, 8);
        if (increment_counter) counter += 8;
        inputs += 8;
        num_inputs -= 8;
        out += 8 * B3_OUT_LEN;
    }
    if (num_inputs >= 5) {
        const uint8_t *pad[8] = {
            inputs[0], inputs[1], inputs[2], inputs[3],
            inputs[4],
            num_inputs >= 6 ? inputs[5] : inputs[0],
            num_inputs >= 7 ? inputs[6] : inputs[0],
            inputs[0],
        };
        b3_hash8_avx2(pad, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out, num_inputs);
        return;
    }
    if (num_inputs > 0) {
        b3_hash_many_sse41(inputs, num_inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out);
    }
}

static void b3_cpuid(unsigned leaf, unsigned sub, unsigned r[4]) {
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

static unsigned b3_xcr0(void) {
#if defined(_MSC_VER)
    return (unsigned)_xgetbv(0);
#else
    unsigned lo, hi;
    __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
    (void)hi;
    return lo;
#endif
}

static int32_t b3_detect_kernels(void) {
    int32_t m = 1 << B3_PORTABLE;
    unsigned l1[4], l7[4];
    b3_cpuid(1, 0, l1);
    b3_cpuid(7, 0, l7);
    const int ssse3 = (l1[2] >> 9) & 1;
    const int sse41 = (l1[2] >> 19) & 1;
    if (ssse3 && sse41) m |= 1 << B3_SSE41;
    if (ssse3 && sse41 && ((l1[2] >> 27) & 1) && ((l1[2] >> 28) & 1) &&
        ((l7[1] >> 5) & 1) && (b3_xcr0() & 6) == 6) {
        m |= 1 << B3_AVX2;
    }
    return m;
}
#elif defined(B3_ARM_NEON)
static int32_t b3_detect_kernels(void) {
    return (1 << B3_PORTABLE) | (1 << B3_NEON);
}
#else
static int32_t b3_detect_kernels(void) {
    return 1 << B3_PORTABLE;
}
#endif

FEATURE_VAR(b3_mask_cached);

static int32_t b3_kernel_mask(void) {
    int32_t m = FEATURE_LOAD(b3_mask_cached);
    if (m <= 0) {
        m = b3_detect_kernels();
        FEATURE_STORE(b3_mask_cached, m);
    }
    return m;
}

static int32_t b3_best_kernel(void) {
    int32_t m = b3_kernel_mask();
    if ((m >> B3_AVX2) & 1) return B3_AVX2;
    if ((m >> B3_NEON) & 1) return B3_NEON;
    if ((m >> B3_SSE41) & 1) return B3_SSE41;
    return B3_PORTABLE;
}

static size_t b3_simd_degree(int32_t kernel) {
    switch (kernel) {
    case B3_AVX2: return 8;
    case B3_NEON: return 4;
    case B3_SSE41: return 4;
    default: return 1;
    }
}

static void b3_hash_many(
    int32_t kernel,
    const uint8_t *const *inputs,
    size_t num_inputs,
    size_t blocks,
    const uint32_t key[8],
    uint64_t counter,
    int increment_counter,
    uint8_t flags,
    uint8_t flags_start,
    uint8_t flags_end,
    uint8_t *out) {
    switch (kernel) {
#if defined(B3_X86)
    case B3_AVX2:
        b3_hash_many_avx2(inputs, num_inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out);
        return;
    case B3_SSE41:
        b3_hash_many_sse41(inputs, num_inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out);
        return;
#endif
#if defined(B3_ARM_NEON)
    case B3_NEON:
        b3_hash_many_neon(inputs, num_inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out);
        return;
#endif
    default:
        b3_hash_many_portable(inputs, num_inputs, blocks, key, counter, increment_counter, flags, flags_start, flags_end, out);
        return;
    }
}

/* ----------------------------------------------------- Subtree & output helpers */

typedef struct {
    uint32_t input_cv[8];
    uint64_t counter;
    uint8_t block[B3_BLOCK_LEN];
    uint8_t block_len;
    uint8_t flags;
} B3Output;

static void b3_output_chaining_value(const B3Output *self, uint8_t cv[32]) {
    uint32_t words[8];
    memcpy(words, self->input_cv, 32);
    b3_compress_in_place_portable(words, self->block, self->block_len, self->counter, self->flags);
    b3_store_cv_words(cv, words);
}

static void b3_output_root_bytes(const B3Output *self, uint8_t *out, size_t out_len) {
    uint64_t block_counter = 0;
    while (out_len > 0) {
        uint8_t words[64];
        b3_compress_xof_portable(
            self->input_cv, self->block, self->block_len, block_counter,
            self->flags | B3_FLAG_ROOT, words);
        size_t take = out_len < 64 ? out_len : 64;
        memcpy(out, words, take);
        out += take;
        out_len -= take;
        block_counter += 1;
    }
}

static B3Output b3_parent_output(const uint8_t block[B3_BLOCK_LEN], const uint32_t key[8], uint8_t flags) {
    B3Output ret;
    memcpy(ret.input_cv, key, 32);
    memcpy(ret.block, block, B3_BLOCK_LEN);
    ret.block_len = B3_BLOCK_LEN;
    ret.counter = 0;
    ret.flags = flags | B3_FLAG_PARENT;
    return ret;
}

static void b3_hash_partial_chunk(
    const uint8_t *input,
    size_t input_len,
    const uint32_t key[8],
    uint64_t chunk_counter,
    uint8_t flags,
    uint8_t out[B3_OUT_LEN]) {
    uint32_t cv[8];
    memcpy(cv, key, 32);
    uint8_t block_flags = flags | B3_FLAG_CHUNK_START;
    while (input_len > B3_BLOCK_LEN) {
        b3_compress_in_place_portable(cv, input, B3_BLOCK_LEN, chunk_counter, block_flags);
        input += B3_BLOCK_LEN;
        input_len -= B3_BLOCK_LEN;
        block_flags = flags;
    }
    uint8_t last_block[B3_BLOCK_LEN];
    memset(last_block, 0, sizeof last_block);
    if (input_len > 0) memcpy(last_block, input, input_len);
    b3_compress_in_place_portable(cv, last_block, (uint8_t)input_len, chunk_counter, block_flags | B3_FLAG_CHUNK_END);
    b3_store_cv_words(out, cv);
    b3_erase(last_block, sizeof last_block);
}

static size_t b3_compress_chunks_parallel(
    int32_t kernel,
    const uint8_t *input,
    size_t input_len,
    const uint32_t key[8],
    uint64_t chunk_counter,
    uint8_t flags,
    uint8_t *out) {
    const uint8_t *chunks_array[B3_MAX_SIMD_DEGREE];
    size_t input_pos = 0;
    size_t chunks_len = 0;
    while (input_len - input_pos >= B3_CHUNK_LEN) {
        chunks_array[chunks_len++] = input + input_pos;
        input_pos += B3_CHUNK_LEN;
    }
    if (chunks_len > 0) {
        b3_hash_many(
            kernel, chunks_array, chunks_len, B3_CHUNK_LEN / B3_BLOCK_LEN, key,
            chunk_counter, 1, flags, B3_FLAG_CHUNK_START, B3_FLAG_CHUNK_END, out);
    }
    if (input_len > input_pos) {
        uint64_t counter = chunk_counter + (uint64_t)chunks_len;
        b3_hash_partial_chunk(
            input + input_pos, input_len - input_pos, key, counter, flags,
            out + chunks_len * B3_OUT_LEN);
        return chunks_len + 1;
    }
    return chunks_len;
}

static size_t b3_compress_parents_parallel(
    int32_t kernel,
    const uint8_t *child_cvs,
    size_t num_cvs,
    const uint32_t key[8],
    uint8_t flags,
    uint8_t *out) {
    const uint8_t *parents_array[B3_MAX_SIMD_DEGREE];
    size_t parents_len = 0;
    while (num_cvs - (2 * parents_len) >= 2) {
        parents_array[parents_len] = child_cvs + (2 * parents_len) * B3_OUT_LEN;
        parents_len += 1;
    }
    if (parents_len > 0) {
        b3_hash_many(
            kernel, parents_array, parents_len, 1, key, 0, 0,
            flags | B3_FLAG_PARENT, 0, 0, out);
    }
    if (num_cvs > 2 * parents_len) {
        memcpy(out + parents_len * B3_OUT_LEN, child_cvs + 2 * parents_len * B3_OUT_LEN, B3_OUT_LEN);
        return parents_len + 1;
    }
    return parents_len;
}

static size_t b3_compress_subtree_wide(
    int32_t kernel,
    const uint8_t *input,
    size_t input_len,
    const uint32_t key[8],
    uint64_t chunk_counter,
    uint8_t flags,
    uint8_t *out) {
    const size_t degree = b3_simd_degree(kernel);
    if (input_len <= degree * B3_CHUNK_LEN) {
        return b3_compress_chunks_parallel(kernel, input, input_len, key, chunk_counter, flags, out);
    }
    size_t left_len = b3_round_down_pow2(input_len - 1);
    size_t right_len = input_len - left_len;
    const uint8_t *right_input = input + left_len;
    uint64_t right_counter = chunk_counter + (uint64_t)(left_len / B3_CHUNK_LEN);

    uint8_t cv_array[2 * B3_MAX_SIMD_DEGREE * B3_OUT_LEN];
    size_t left_n = b3_compress_subtree_wide(kernel, input, left_len, key, chunk_counter, flags, cv_array);
    size_t right_n = b3_compress_subtree_wide(kernel, right_input, right_len, key, right_counter, flags, cv_array + left_n * B3_OUT_LEN);

    /* When left_n == 1 (degree == 1), return both CVs directly so the caller merges them. */
    if (left_n == 1 && right_n == 1) {
        memcpy(out, cv_array, 2 * B3_OUT_LEN);
        return 2;
    }
    return b3_compress_parents_parallel(kernel, cv_array, left_n + right_n, key, flags, out);
}

static void b3_compress_subtree_to_parent_node(
    int32_t kernel,
    const uint8_t *input,
    size_t input_len,
    const uint32_t key[8],
    uint64_t chunk_counter,
    uint8_t flags,
    uint8_t out[2 * B3_OUT_LEN]) {
    uint8_t cv_array[B3_MAX_SIMD_DEGREE * B3_OUT_LEN];
    size_t num_cvs = b3_compress_subtree_wide(kernel, input, input_len, key, chunk_counter, flags, cv_array);
    uint8_t out_array[B3_MAX_SIMD_DEGREE * B3_OUT_LEN];
    while (num_cvs > 2) {
        num_cvs = b3_compress_parents_parallel(kernel, cv_array, num_cvs, key, flags, out_array);
        memcpy(cv_array, out_array, num_cvs * B3_OUT_LEN);
    }
    memcpy(out, cv_array, 2 * B3_OUT_LEN);
}

/* One-shot core for any key, flags, and kernel. */
static void b3_oneshot_core(
    int32_t kernel,
    const uint32_t key[8],
    uint8_t flags,
    const uint8_t *data,
    size_t len,
    uint8_t *out,
    size_t out_len) {
    if (out_len == 0) return;
    if (len <= B3_CHUNK_LEN) {
        B3Output root;
        memcpy(root.input_cv, key, 32);
        root.counter = 0;
        uint8_t block_flags = flags | B3_FLAG_CHUNK_START;
        while (len > B3_BLOCK_LEN) {
            b3_compress_in_place_portable(root.input_cv, data, B3_BLOCK_LEN, 0, block_flags);
            data += B3_BLOCK_LEN;
            len -= B3_BLOCK_LEN;
            block_flags = flags;
        }
        memset(root.block, 0, B3_BLOCK_LEN);
        if (len > 0) memcpy(root.block, data, len);
        root.block_len = (uint8_t)len;
        root.flags = block_flags | B3_FLAG_CHUNK_END;
        b3_output_root_bytes(&root, out, out_len);
        b3_erase(&root, sizeof root);
        return;
    }
    uint8_t parent_block[B3_BLOCK_LEN];
    b3_compress_subtree_to_parent_node(kernel, data, len, key, 0, flags, parent_block);
    B3Output root = b3_parent_output(parent_block, key, flags);
    b3_output_root_bytes(&root, out, out_len);
    b3_erase(parent_block, sizeof parent_block);
    b3_erase(&root, sizeof root);
}

/* ----------------------------------------------------- Streaming state in 1872-byte Pion Bytes */
/* Fixed byte layout (little-endian, no alignment assumptions on caller buffer):
 *   [0..32)     key (8 x u32)
 *   [32..64)    chunk cv (8 x u32)
 *   [64..72)    chunk_counter (u64)
 *   [72..136)   buf (64 bytes)
 *   [136]       buf_len (0..64)
 *   [137]       blocks_compressed (0..16)
 *   [138]       flags
 *   [139]       cv_stack_len (0..54)
 *   [140..144)  reserved (0)
 *   [144..1872) cv_stack (54 * 32 bytes)
 */
#define B3_OFF_KEY 0
#define B3_OFF_CV 32
#define B3_OFF_COUNTER 64
#define B3_OFF_BUF 72
#define B3_OFF_BUF_LEN 136
#define B3_OFF_BLOCKS 137
#define B3_OFF_FLAGS 138
#define B3_OFF_STACK_LEN 139
#define B3_OFF_STACK 144
#define B3_STATE_SIZE 1872

static void b3_state_init_raw(uint8_t *st, const uint32_t key[8], uint8_t flags) {
    memset(st, 0, B3_OFF_STACK);
    b3_store_cv_words(st + B3_OFF_KEY, key);
    b3_store_cv_words(st + B3_OFF_CV, key);
    st[B3_OFF_FLAGS] = flags;
}

static void b3_state_push_cv(uint8_t *st, const uint32_t key[8], uint8_t flags, uint8_t new_cv[32], uint64_t total_chunks) {
    uint8_t stack_len = st[B3_OFF_STACK_LEN];
    if (stack_len > B3_MAX_DEPTH) stack_len = B3_MAX_DEPTH;
    uint8_t *stack = st + B3_OFF_STACK;
    while ((total_chunks & 1U) == 0 && stack_len > 0) {
        uint8_t parent_block[B3_BLOCK_LEN];
        stack_len -= 1;
        memcpy(parent_block, stack + (size_t)stack_len * B3_OUT_LEN, B3_OUT_LEN);
        memcpy(parent_block + B3_OUT_LEN, new_cv, B3_OUT_LEN);
        B3Output p = b3_parent_output(parent_block, key, flags);
        b3_output_chaining_value(&p, new_cv);
        total_chunks >>= 1;
    }
    if (stack_len < B3_MAX_DEPTH) {
        memcpy(stack + (size_t)stack_len * B3_OUT_LEN, new_cv, B3_OUT_LEN);
        st[B3_OFF_STACK_LEN] = (uint8_t)(stack_len + 1);
    }
}

static void b3_state_chunk_update(
    uint32_t cv[8],
    uint8_t buf[B3_BLOCK_LEN],
    uint8_t *buf_len,
    uint8_t *blocks_compressed,
    uint64_t counter,
    uint8_t flags,
    const uint8_t *input,
    size_t input_len) {
    if (*buf_len > 0) {
        size_t take = (size_t)(B3_BLOCK_LEN - *buf_len);
        if (take > input_len) take = input_len;
        memcpy(buf + *buf_len, input, take);
        *buf_len = (uint8_t)(*buf_len + take);
        input += take;
        input_len -= take;
        if (input_len > 0) {
            uint8_t bf = flags | (*blocks_compressed == 0 ? B3_FLAG_CHUNK_START : 0);
            b3_compress_in_place_portable(cv, buf, B3_BLOCK_LEN, counter, bf);
            *blocks_compressed = (uint8_t)(*blocks_compressed + 1);
            *buf_len = 0;
            memset(buf, 0, B3_BLOCK_LEN);
        }
    }
    while (input_len > B3_BLOCK_LEN) {
        uint8_t bf = flags | (*blocks_compressed == 0 ? B3_FLAG_CHUNK_START : 0);
        b3_compress_in_place_portable(cv, input, B3_BLOCK_LEN, counter, bf);
        *blocks_compressed = (uint8_t)(*blocks_compressed + 1);
        input += B3_BLOCK_LEN;
        input_len -= B3_BLOCK_LEN;
    }
    if (input_len > 0) {
        memcpy(buf + *buf_len, input, input_len);
        *buf_len = (uint8_t)(*buf_len + input_len);
    }
}

/* ----------------------------------------------------- Public C API for crypto_accel */

int32_t pion_crypto_accel_blake3_kernels(void) {
    return b3_kernel_mask();
}

int32_t pion_crypto_accel_blake3_hash_with_kernel(
    uint8_t *out, int32_t out_len, const uint8_t *data, int32_t len, int32_t kernel) {
    if (kernel < 0 || kernel > B3_AVX2 || !((b3_kernel_mask() >> kernel) & 1)) return 0;
    if (!out || out_len <= 0 || (len > 0 && !data)) return 1;
    b3_oneshot_core(kernel, B3_IV, 0, data, (size_t)(len > 0 ? len : 0), out, (size_t)out_len);
    return 1;
}

void pion_crypto_accel_blake3_hash(uint8_t *out, int32_t out_len, const uint8_t *data, int32_t len) {
    if (!out || out_len <= 0 || (len > 0 && !data)) return;
    b3_oneshot_core(b3_best_kernel(), B3_IV, 0, data, (size_t)(len > 0 ? len : 0), out, (size_t)out_len);
}

void pion_crypto_accel_blake3_keyed_hash(
    uint8_t *out, int32_t out_len, const uint8_t key[32], const uint8_t *data, int32_t len) {
    if (!out || out_len <= 0 || !key || (len > 0 && !data)) return;
    uint32_t key_words[8];
    b3_load_key_words(key, key_words);
    b3_oneshot_core(
        b3_best_kernel(), key_words, B3_FLAG_KEYED_HASH,
        data, (size_t)(len > 0 ? len : 0), out, (size_t)out_len);
    b3_erase(key_words, sizeof key_words);
}

void pion_crypto_accel_blake3_derive_key(
    uint8_t *out, int32_t out_len, const uint8_t *ctx, int32_t ctx_len, const uint8_t *data, int32_t len) {
    if (!out || out_len <= 0 || (ctx_len > 0 && !ctx) || (len > 0 && !data)) return;
    uint8_t ctx_key_bytes[32];
    uint32_t ctx_key[8];
    int32_t k = b3_best_kernel();
    b3_oneshot_core(k, B3_IV, B3_FLAG_DERIVE_KEY_CONTEXT, ctx, (size_t)(ctx_len > 0 ? ctx_len : 0), ctx_key_bytes, 32);
    b3_load_key_words(ctx_key_bytes, ctx_key);
    b3_oneshot_core(
        k, ctx_key, B3_FLAG_DERIVE_KEY_MATERIAL,
        data, (size_t)(len > 0 ? len : 0), out, (size_t)out_len);
    b3_erase(ctx_key_bytes, sizeof ctx_key_bytes);
    b3_erase(ctx_key, sizeof ctx_key);
}

void pion_crypto_accel_blake3_init(uint8_t *state) {
    if (!state) return;
    b3_state_init_raw(state, B3_IV, 0);
}

void pion_crypto_accel_blake3_init_keyed(uint8_t *state, const uint8_t key[32]) {
    if (!state || !key) return;
    uint32_t key_words[8];
    b3_load_key_words(key, key_words);
    b3_state_init_raw(state, key_words, B3_FLAG_KEYED_HASH);
    b3_erase(key_words, sizeof key_words);
}

void pion_crypto_accel_blake3_init_derive_key(uint8_t *state, const uint8_t *ctx, int32_t ctx_len) {
    if (!state || (ctx_len > 0 && !ctx)) return;
    uint8_t ctx_key_bytes[32];
    uint32_t ctx_key[8];
    b3_oneshot_core(
        b3_best_kernel(), B3_IV, B3_FLAG_DERIVE_KEY_CONTEXT,
        ctx, (size_t)(ctx_len > 0 ? ctx_len : 0), ctx_key_bytes, 32);
    b3_load_key_words(ctx_key_bytes, ctx_key);
    b3_state_init_raw(state, ctx_key, B3_FLAG_DERIVE_KEY_MATERIAL);
    b3_erase(ctx_key_bytes, sizeof ctx_key_bytes);
    b3_erase(ctx_key, sizeof ctx_key);
}

void pion_crypto_accel_blake3_reset(uint8_t *state) {
    if (!state) return;
    uint8_t flags = state[B3_OFF_FLAGS];
    uint8_t stack_len = state[B3_OFF_STACK_LEN];
    if (stack_len > 0) {
        size_t bytes = (size_t)stack_len * B3_OUT_LEN;
        if (bytes > B3_MAX_DEPTH * B3_OUT_LEN) bytes = B3_MAX_DEPTH * B3_OUT_LEN;
        b3_erase(state + B3_OFF_STACK, bytes);
    }
    memcpy(state + B3_OFF_CV, state + B3_OFF_KEY, 32);
    memset(state + B3_OFF_COUNTER, 0, B3_OFF_STACK - B3_OFF_COUNTER);
    state[B3_OFF_FLAGS] = flags;
}

void pion_crypto_accel_blake3_wipe(uint8_t *state) {
    if (!state) return;
    b3_erase(state, B3_STATE_SIZE);
}

void pion_crypto_accel_blake3_update(uint8_t *state, const uint8_t *data, int32_t len) {
    if (!state || !data || len <= 0) return;
    size_t input_len = (size_t)len;
    const uint8_t *input = data;

    uint32_t key[8], cv[8];
    b3_load_key_words(state + B3_OFF_KEY, key);
    b3_load_key_words(state + B3_OFF_CV, cv);
    uint64_t counter = b3_load64(state + B3_OFF_COUNTER);
    uint8_t *buf = state + B3_OFF_BUF;
    uint8_t buf_len = state[B3_OFF_BUF_LEN];
    if (buf_len > B3_BLOCK_LEN) buf_len = B3_BLOCK_LEN;
    uint8_t blocks_compressed = state[B3_OFF_BLOCKS];
    if (blocks_compressed > 16) blocks_compressed = 16;
    uint8_t flags = state[B3_OFF_FLAGS];
    int32_t kernel = b3_best_kernel();

    /* If we have partial bytes in the current chunk, complete that chunk first. */
    size_t chunk_len = (size_t)blocks_compressed * B3_BLOCK_LEN + (size_t)buf_len;
    if (chunk_len > B3_CHUNK_LEN) chunk_len = B3_CHUNK_LEN;
    if (chunk_len > 0) {
        size_t take = B3_CHUNK_LEN - chunk_len;
        if (take > input_len) take = input_len;
        b3_state_chunk_update(cv, buf, &buf_len, &blocks_compressed, counter, flags, input, take);
        input += take;
        input_len -= take;
        if (input_len > 0) {
            /* Current chunk is now full (1024 bytes) and more input follows: finalize chunk. */
            uint8_t bf = flags | (blocks_compressed == 0 ? B3_FLAG_CHUNK_START : 0) | B3_FLAG_CHUNK_END;
            b3_compress_in_place_portable(cv, buf, buf_len, counter, bf);
            uint8_t chunk_cv[B3_OUT_LEN];
            b3_store_cv_words(chunk_cv, cv);
            counter += 1;
            b3_state_push_cv(state, key, flags, chunk_cv, counter);
            memcpy(cv, key, 32);
            buf_len = 0;
            blocks_compressed = 0;
            memset(buf, 0, B3_BLOCK_LEN);
        }
    }

    /* Fast path: hash whole power-of-two subtrees in parallel SIMD while > 1 chunk remains. */
    while (input_len > B3_CHUNK_LEN) {
        size_t subtree_len = b3_round_down_pow2(input_len);
        uint64_t count_so_far = counter * B3_CHUNK_LEN;
        /* Subtree must be aligned with the chunk counter. */
        while ((((uint64_t)(subtree_len - 1)) & count_so_far) != 0) {
            subtree_len >>= 1;
        }
        /* Keep at least 1 byte for the final chunk if this subtree would consume all remaining input. */
        if (subtree_len == input_len) {
            subtree_len >>= 1;
        }
        uint64_t subtree_chunks = (uint64_t)(subtree_len / B3_CHUNK_LEN);
        uint8_t cv_bytes[B3_OUT_LEN];
        if (subtree_len <= B3_CHUNK_LEN) {
            b3_hash_one_portable(
                input, B3_CHUNK_LEN / B3_BLOCK_LEN, key, counter,
                flags, B3_FLAG_CHUNK_START, B3_FLAG_CHUNK_END, cv_bytes);
        } else {
            uint8_t parent_block[B3_BLOCK_LEN];
            b3_compress_subtree_to_parent_node(kernel, input, subtree_len, key, counter, flags, parent_block);
            B3Output p = b3_parent_output(parent_block, key, flags);
            b3_output_chaining_value(&p, cv_bytes);
        }
        counter += subtree_chunks;
        /* Push CV and merge completed subtrees matching trailing zeros of counter. */
        uint8_t stack_len = state[B3_OFF_STACK_LEN];
        if (stack_len > B3_MAX_DEPTH) stack_len = B3_MAX_DEPTH;
        uint8_t *stack = state + B3_OFF_STACK;
        uint64_t total_chunks = counter;
        unsigned merges = b3_ctz64(total_chunks);
        /* A subtree of 2^k chunks already merged its own k levels; merge higher levels only. */
        unsigned subtree_depth = b3_ctz64(subtree_chunks);
        while (merges > subtree_depth && stack_len > 0) {
            uint8_t parent_block[B3_BLOCK_LEN];
            stack_len -= 1;
            memcpy(parent_block, stack + (size_t)stack_len * B3_OUT_LEN, B3_OUT_LEN);
            memcpy(parent_block + B3_OUT_LEN, cv_bytes, B3_OUT_LEN);
            B3Output p = b3_parent_output(parent_block, key, flags);
            b3_output_chaining_value(&p, cv_bytes);
            merges -= 1;
        }
        if (stack_len < B3_MAX_DEPTH) {
            memcpy(stack + (size_t)stack_len * B3_OUT_LEN, cv_bytes, B3_OUT_LEN);
            state[B3_OFF_STACK_LEN] = (uint8_t)(stack_len + 1);
        }

        input += subtree_len;
        input_len -= subtree_len;
    }

    /* Absorb any remaining <= 1024 bytes into the current chunk. */
    if (input_len > 0) {
        b3_state_chunk_update(cv, buf, &buf_len, &blocks_compressed, counter, flags, input, input_len);
    }

    b3_store_cv_words(state + B3_OFF_CV, cv);
    b3_store64(state + B3_OFF_COUNTER, counter);
    state[B3_OFF_BUF_LEN] = buf_len;
    state[B3_OFF_BLOCKS] = blocks_compressed;
    b3_erase(key, sizeof key);
    b3_erase(cv, sizeof cv);
}

void pion_crypto_accel_blake3_finalize(const uint8_t *state, uint8_t *out, int32_t out_len) {
    if (!state || !out || out_len <= 0) return;
    uint32_t key[8];
    b3_load_key_words(state + B3_OFF_KEY, key);
    uint8_t flags = state[B3_OFF_FLAGS];

    B3Output output;
    b3_load_key_words(state + B3_OFF_CV, output.input_cv);
    output.counter = b3_load64(state + B3_OFF_COUNTER);
    output.block_len = state[B3_OFF_BUF_LEN];
    if (output.block_len > B3_BLOCK_LEN) output.block_len = B3_BLOCK_LEN;
    memset(output.block, 0, B3_BLOCK_LEN);
    if (output.block_len > 0) {
        memcpy(output.block, state + B3_OFF_BUF, output.block_len);
    }
    uint8_t blocks_compressed = state[B3_OFF_BLOCKS];
    if (blocks_compressed > 16) blocks_compressed = 16;
    output.flags = flags | (blocks_compressed == 0 ? B3_FLAG_CHUNK_START : 0) | B3_FLAG_CHUNK_END;

    uint8_t stack_len = state[B3_OFF_STACK_LEN];
    if (stack_len > B3_MAX_DEPTH) stack_len = B3_MAX_DEPTH;
    const uint8_t *stack = state + B3_OFF_STACK;
    while (stack_len > 0) {
        stack_len -= 1;
        uint8_t parent_block[B3_BLOCK_LEN];
        memcpy(parent_block, stack + (size_t)stack_len * B3_OUT_LEN, B3_OUT_LEN);
        b3_output_chaining_value(&output, parent_block + B3_OUT_LEN);
        output = b3_parent_output(parent_block, key, flags);
    }

    b3_output_root_bytes(&output, out, (size_t)out_len);
    b3_erase(&output, sizeof output);
    b3_erase(key, sizeof key);
}
