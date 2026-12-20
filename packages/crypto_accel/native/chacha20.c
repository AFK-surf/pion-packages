/* RFC 8439 ChaCha20-Poly1305 for crypto_accel. ChaCha20: AVX-512F (sixteen word-sliced
 * blocks per iteration), AVX2 (eight word-sliced blocks, then two-block rows), SSSE3 (four
 * word-sliced blocks) on x86-64, NEON (four word-sliced blocks) on AArch64, portable C
 * otherwise. Poly1305: four interleaved radix-2^26 accumulators on AVX2 for long inputs,
 * 64x64->128-bit products otherwise. CPU features are detected once per process.
 * Stateless one-shot seal / open over caller buffers. */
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

#if defined(__SIZEOF_INT128__)

#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>
#include <cpuid.h>
#define CHACHA_AVX2 1
#define AVX2_TARGET __attribute__((target("avx2")))
#if defined(__clang__) && __clang_major__ >= 18 && __clang_major__ < 22
#define AVX512_TARGET __attribute__((target("avx512f,evex512")))
#else
#define AVX512_TARGET __attribute__((target("avx512f")))
#endif
#define SSSE3_TARGET __attribute__((target("ssse3")))
#endif

#if (defined(__aarch64__) || defined(_M_ARM64)) && (defined(__GNUC__) || defined(__clang__))
#include <arm_neon.h>
#define CHACHA_NEON 1
#endif

typedef unsigned __int128 u128;

static inline uint32_t ld32(const uint8_t *p) {
    return (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
}

static inline uint64_t ld64(const uint8_t *p) {
    return (uint64_t)ld32(p) | (uint64_t)ld32(p + 4) << 32;
}

static inline void st32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); p[2] = (uint8_t)(v >> 16); p[3] = (uint8_t)(v >> 24);
}

static inline void st64(uint8_t *p, uint64_t v) {
    st32(p, (uint32_t)v);
    st32(p + 4, (uint32_t)(v >> 32));
}

static void erase(void *p, size_t n) {
    volatile uint8_t *v = (volatile uint8_t *)p;
    while (n--) *v++ = 0;
}

/* `erase` for the larger SIMD working arrays: memset kept by a compiler barrier. */
static void erase_block(void *p, size_t n) {
#if defined(__GNUC__) || defined(__clang__)
    memset(p, 0, n);
    __asm__ volatile("" : : "r"(p) : "memory");
#else
    erase(p, n);
#endif
}

/* ------------------------------------------------------------- ChaCha20 */

#define ROTL(v, n) (((v) << (n)) | ((v) >> (32 - (n))))
#define QR(a, b, c, d)                                   \
    a += b; d ^= a; d = ROTL(d, 16);                     \
    c += d; b ^= c; b = ROTL(b, 12);                     \
    a += b; d ^= a; d = ROTL(d, 8);                      \
    c += d; b ^= c; b = ROTL(b, 7)

static void chacha_block(uint32_t out[16], const uint32_t in[16]) {
    uint32_t x[16];
    memcpy(x, in, sizeof x);
    for (int i = 0; i < 10; ++i) {
        QR(x[0], x[4], x[8], x[12]);
        QR(x[1], x[5], x[9], x[13]);
        QR(x[2], x[6], x[10], x[14]);
        QR(x[3], x[7], x[11], x[15]);
        QR(x[0], x[5], x[10], x[15]);
        QR(x[1], x[6], x[11], x[12]);
        QR(x[2], x[7], x[8], x[13]);
        QR(x[3], x[4], x[9], x[14]);
    }
    for (int i = 0; i < 16; ++i) out[i] = x[i] + in[i];
    erase(x, sizeof x);
}

static void chacha_init(uint32_t st[16], const uint8_t key[32], const uint8_t nonce[12], uint32_t counter) {
    st[0] = 0x61707865; st[1] = 0x3320646e; st[2] = 0x79622d32; st[3] = 0x6b206574;
    for (int i = 0; i < 8; ++i) st[4 + i] = ld32(key + 4 * i);
    st[12] = counter;
    st[13] = ld32(nonce);
    st[14] = ld32(nonce + 4);
    st[15] = ld32(nonce + 8);
}

/* XOR the keystream from block `st[12]` on into buf[0..n); advances st[12]. */
static void chacha_xor_portable(uint32_t st[16], uint8_t *buf, size_t n) {
    uint32_t ks[16];
    uint8_t bytes[64];
    while (n) {
        chacha_block(ks, st);
        st[12] += 1;
        for (int i = 0; i < 16; ++i) st32(bytes + 4 * i, ks[i]);
        size_t take = n < 64 ? n : 64;
        for (size_t i = 0; i < take; ++i) buf[i] ^= bytes[i];
        buf += take;
        n -= take;
    }
    erase(ks, sizeof ks);
    erase(bytes, sizeof bytes);
}

#if defined(CHACHA_AVX2)
FEATURE_VAR(avx2_cached);

static int use_avx2(void) {
    int32_t v = FEATURE_LOAD(avx2_cached);
    if (v < 0) {
        unsigned eax, ebx, ecx, edx;
        v = 0;
        if (__get_cpuid(1, &eax, &ebx, &ecx, &edx) && ((ecx >> 27) & 1) && ((ecx >> 28) & 1)) {
            unsigned lo, hi;
            __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
            if ((lo & 6) == 6 && __get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx) && ((ebx >> 5) & 1)) v = 1;
        }
        FEATURE_STORE(avx2_cached, v);
    }
    return v;
}

#define W_ROTL16(x) _mm256_shuffle_epi8(x, rot16)
#define W_ROTL8(x) _mm256_shuffle_epi8(x, rot8)
#define W_ROTL(x, n) _mm256_or_si256(_mm256_slli_epi32(x, n), _mm256_srli_epi32(x, 32 - (n)))
#define W_QR(a, b, c, d)                                                     \
    a = _mm256_add_epi32(a, b); d = W_ROTL16(_mm256_xor_si256(d, a));        \
    c = _mm256_add_epi32(c, d); b = W_ROTL(_mm256_xor_si256(b, c), 12);      \
    a = _mm256_add_epi32(a, b); d = W_ROTL8(_mm256_xor_si256(d, a));         \
    c = _mm256_add_epi32(c, d); b = W_ROTL(_mm256_xor_si256(b, c), 7)

/* Four blocks (256 bytes) per iteration: rows of two blocks in each register, two sets. */
static AVX2_TARGET size_t chacha_xor_avx2(uint32_t st[16], uint8_t *buf, size_t n) {
    const __m256i rot16 = _mm256_setr_epi8(2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13,
                                           2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13);
    const __m256i rot8 = _mm256_setr_epi8(3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10, 15, 12, 13, 14,
                                          3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10, 15, 12, 13, 14);
    const __m256i a0 = _mm256_broadcastsi128_si256(_mm_loadu_si128((const __m128i *)(const void *)&st[0]));
    const __m256i b0 = _mm256_broadcastsi128_si256(_mm_loadu_si128((const __m128i *)(const void *)&st[4]));
    const __m256i c0 = _mm256_broadcastsi128_si256(_mm_loadu_si128((const __m128i *)(const void *)&st[8]));
    const __m256i d_base = _mm256_broadcastsi128_si256(_mm_loadu_si128((const __m128i *)(const void *)&st[12]));
    const __m256i inc01 = _mm256_setr_epi32(0, 0, 0, 0, 1, 0, 0, 0);
    const __m256i inc23 = _mm256_setr_epi32(2, 0, 0, 0, 3, 0, 0, 0);
    const __m256i four = _mm256_setr_epi32(4, 0, 0, 0, 4, 0, 0, 0);
    __m256i dctr = d_base;
    __m256i out[8];
    size_t done = 0;
    while (n - done >= 256) {
        __m256i d1 = _mm256_add_epi32(dctr, inc01), d2 = _mm256_add_epi32(dctr, inc23);
        __m256i a1 = a0, b1 = b0, c1 = c0, e1 = d1;
        __m256i a2 = a0, b2 = b0, c2 = c0, e2 = d2;
        for (int i = 0; i < 10; ++i) {
            W_QR(a1, b1, c1, e1);
            W_QR(a2, b2, c2, e2);
            b1 = _mm256_shuffle_epi32(b1, 0x39); c1 = _mm256_shuffle_epi32(c1, 0x4e); e1 = _mm256_shuffle_epi32(e1, 0x93);
            b2 = _mm256_shuffle_epi32(b2, 0x39); c2 = _mm256_shuffle_epi32(c2, 0x4e); e2 = _mm256_shuffle_epi32(e2, 0x93);
            W_QR(a1, b1, c1, e1);
            W_QR(a2, b2, c2, e2);
            b1 = _mm256_shuffle_epi32(b1, 0x93); c1 = _mm256_shuffle_epi32(c1, 0x4e); e1 = _mm256_shuffle_epi32(e1, 0x39);
            b2 = _mm256_shuffle_epi32(b2, 0x93); c2 = _mm256_shuffle_epi32(c2, 0x4e); e2 = _mm256_shuffle_epi32(e2, 0x39);
        }
        a1 = _mm256_add_epi32(a1, a0); b1 = _mm256_add_epi32(b1, b0); c1 = _mm256_add_epi32(c1, c0); e1 = _mm256_add_epi32(e1, d1);
        a2 = _mm256_add_epi32(a2, a0); b2 = _mm256_add_epi32(b2, b0); c2 = _mm256_add_epi32(c2, c0); e2 = _mm256_add_epi32(e2, d2);
        out[0] = _mm256_permute2x128_si256(a1, b1, 0x20);
        out[1] = _mm256_permute2x128_si256(c1, e1, 0x20);
        out[2] = _mm256_permute2x128_si256(a1, b1, 0x31);
        out[3] = _mm256_permute2x128_si256(c1, e1, 0x31);
        out[4] = _mm256_permute2x128_si256(a2, b2, 0x20);
        out[5] = _mm256_permute2x128_si256(c2, e2, 0x20);
        out[6] = _mm256_permute2x128_si256(a2, b2, 0x31);
        out[7] = _mm256_permute2x128_si256(c2, e2, 0x31);
        for (int j = 0; j < 8; ++j) {
            __m256i *q = (__m256i *)(void *)(buf + done + 32 * j);
            _mm256_storeu_si256(q, _mm256_xor_si256(_mm256_loadu_si256(q), out[j]));
        }
        dctr = _mm256_add_epi32(dctr, four);
        done += 256;
    }
    erase_block(out, sizeof out);
    st[12] += (uint32_t)(done / 64);
    _mm256_zeroupper();
    return done;
}

/* Eight blocks (512 bytes) per iteration, word-sliced: register i holds word i of all
 * eight blocks, so rounds need no shuffles; an 8x8 transpose restores block order. */
static AVX2_TARGET size_t chacha_xor_avx2_8(uint32_t st[16], uint8_t *buf, size_t n) {
    const __m256i rot16 = _mm256_setr_epi8(2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13,
                                           2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13);
    const __m256i rot8 = _mm256_setr_epi8(3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10, 15, 12, 13, 14,
                                          3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10, 15, 12, 13, 14);
    const __m256i lanes = _mm256_setr_epi32(0, 1, 2, 3, 4, 5, 6, 7);
    size_t done = 0;
    uint32_t counter = st[12];
    __m256i in[16], x[16], u[8];
    while (n - done >= 512) {
        for (int i = 0; i < 16; ++i) in[i] = _mm256_set1_epi32((int)st[i]);
        in[12] = _mm256_add_epi32(_mm256_set1_epi32((int)counter), lanes);
        for (int i = 0; i < 16; ++i) x[i] = in[i];
        for (int r = 0; r < 10; ++r) {
            W_QR(x[0], x[4], x[8], x[12]);
            W_QR(x[1], x[5], x[9], x[13]);
            W_QR(x[2], x[6], x[10], x[14]);
            W_QR(x[3], x[7], x[11], x[15]);
            W_QR(x[0], x[5], x[10], x[15]);
            W_QR(x[1], x[6], x[11], x[12]);
            W_QR(x[2], x[7], x[8], x[13]);
            W_QR(x[3], x[4], x[9], x[14]);
        }
        for (int i = 0; i < 16; ++i) x[i] = _mm256_add_epi32(x[i], in[i]);
        for (int half = 0; half < 2; ++half) {
            __m256i *v = x + 8 * half;
            __m256i t0 = _mm256_unpacklo_epi32(v[0], v[1]), t1 = _mm256_unpackhi_epi32(v[0], v[1]);
            __m256i t2 = _mm256_unpacklo_epi32(v[2], v[3]), t3 = _mm256_unpackhi_epi32(v[2], v[3]);
            __m256i t4 = _mm256_unpacklo_epi32(v[4], v[5]), t5 = _mm256_unpackhi_epi32(v[4], v[5]);
            __m256i t6 = _mm256_unpacklo_epi32(v[6], v[7]), t7 = _mm256_unpackhi_epi32(v[6], v[7]);
            u[0] = _mm256_unpacklo_epi64(t0, t2);
            u[1] = _mm256_unpackhi_epi64(t0, t2);
            u[2] = _mm256_unpacklo_epi64(t1, t3);
            u[3] = _mm256_unpackhi_epi64(t1, t3);
            u[4] = _mm256_unpacklo_epi64(t4, t6);
            u[5] = _mm256_unpackhi_epi64(t4, t6);
            u[6] = _mm256_unpacklo_epi64(t5, t7);
            u[7] = _mm256_unpackhi_epi64(t5, t7);
            for (int k = 0; k < 4; ++k) {
                __m256i lo = _mm256_permute2x128_si256(u[k], u[k + 4], 0x20); /* block k */
                __m256i hi = _mm256_permute2x128_si256(u[k], u[k + 4], 0x31); /* block k + 4 */
                __m256i *q0 = (__m256i *)(void *)(buf + done + 64 * k + 32 * half);
                __m256i *q1 = (__m256i *)(void *)(buf + done + 64 * (k + 4) + 32 * half);
                _mm256_storeu_si256(q0, _mm256_xor_si256(_mm256_loadu_si256(q0), lo));
                _mm256_storeu_si256(q1, _mm256_xor_si256(_mm256_loadu_si256(q1), hi));
            }
        }
        counter += 8;
        done += 512;
    }
    erase_block(in, sizeof in);
    erase_block(x, sizeof x);
    erase_block(u, sizeof u);
    st[12] = counter;
    return done;
}
#endif

#if defined(CHACHA_AVX2)
FEATURE_VAR(avx512_cached);
FEATURE_VAR(ssse3_cached);

/* AVX-512F with the OS saving opmask and ZMM state (XCR0 bits 1, 2, 5, 6, 7). */
static int use_avx512(void) {
    int32_t v = FEATURE_LOAD(avx512_cached);
    if (v < 0) {
        unsigned eax, ebx, ecx, edx;
        v = 0;
        if (__get_cpuid(1, &eax, &ebx, &ecx, &edx) && ((ecx >> 27) & 1)) {
            unsigned lo, hi;
            __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
            if ((lo & 0xE6) == 0xE6 && __get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx) && ((ebx >> 16) & 1)) v = 1;
        }
        FEATURE_STORE(avx512_cached, v);
    }
    return v;
}

static int use_ssse3(void) {
    int32_t v = FEATURE_LOAD(ssse3_cached);
    if (v < 0) {
        unsigned eax, ebx, ecx, edx;
        v = __get_cpuid(1, &eax, &ebx, &ecx, &edx) && ((ecx >> 9) & 1);
        FEATURE_STORE(ssse3_cached, v);
    }
    return v;
}

#define Z_QR(a, b, c, d)                                                                  \
    a = _mm512_add_epi32(a, b); d = _mm512_rol_epi32(_mm512_xor_si512(d, a), 16);         \
    c = _mm512_add_epi32(c, d); b = _mm512_rol_epi32(_mm512_xor_si512(b, c), 12);         \
    a = _mm512_add_epi32(a, b); d = _mm512_rol_epi32(_mm512_xor_si512(d, a), 8);          \
    c = _mm512_add_epi32(c, d); b = _mm512_rol_epi32(_mm512_xor_si512(b, c), 7)

/* Sixteen blocks (1 KiB) per iteration, word-sliced in ZMM registers: register i holds word i
 * of all sixteen blocks. A 4x4 dword transpose inside each 128-bit lane, then a 4x4 transpose
 * of 128-bit lanes, restores block order. */
static AVX512_TARGET size_t chacha_xor_avx512(uint32_t st[16], uint8_t *buf, size_t n) {
    const __m512i lanes = _mm512_setr_epi32(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15);
    size_t done = 0;
    uint32_t counter = st[12];
    __m512i in[16], x[16], u[4][4], blk[4];
    while (n - done >= 1024) {
        for (int i = 0; i < 16; ++i) in[i] = _mm512_set1_epi32((int)st[i]);
        in[12] = _mm512_add_epi32(_mm512_set1_epi32((int)counter), lanes);
        for (int i = 0; i < 16; ++i) x[i] = in[i];
        for (int r = 0; r < 10; ++r) {
            Z_QR(x[0], x[4], x[8], x[12]);
            Z_QR(x[1], x[5], x[9], x[13]);
            Z_QR(x[2], x[6], x[10], x[14]);
            Z_QR(x[3], x[7], x[11], x[15]);
            Z_QR(x[0], x[5], x[10], x[15]);
            Z_QR(x[1], x[6], x[11], x[12]);
            Z_QR(x[2], x[7], x[8], x[13]);
            Z_QR(x[3], x[4], x[9], x[14]);
        }
        /* u[g][k]: lane L holds words 4g..4g+3 of block 4L + k */
        for (int g = 0; g < 4; ++g) {
            __m512i a = _mm512_add_epi32(x[4 * g], in[4 * g]), b = _mm512_add_epi32(x[4 * g + 1], in[4 * g + 1]);
            __m512i c = _mm512_add_epi32(x[4 * g + 2], in[4 * g + 2]), d = _mm512_add_epi32(x[4 * g + 3], in[4 * g + 3]);
            __m512i t0 = _mm512_unpacklo_epi32(a, b), t1 = _mm512_unpackhi_epi32(a, b);
            __m512i t2 = _mm512_unpacklo_epi32(c, d), t3 = _mm512_unpackhi_epi32(c, d);
            u[g][0] = _mm512_unpacklo_epi64(t0, t2);
            u[g][1] = _mm512_unpackhi_epi64(t0, t2);
            u[g][2] = _mm512_unpacklo_epi64(t1, t3);
            u[g][3] = _mm512_unpackhi_epi64(t1, t3);
        }
        for (int k = 0; k < 4; ++k) {
            __m512i t0 = _mm512_shuffle_i32x4(u[0][k], u[1][k], 0x44), t1 = _mm512_shuffle_i32x4(u[2][k], u[3][k], 0x44);
            __m512i t2 = _mm512_shuffle_i32x4(u[0][k], u[1][k], 0xEE), t3 = _mm512_shuffle_i32x4(u[2][k], u[3][k], 0xEE);
            blk[0] = _mm512_shuffle_i32x4(t0, t1, 0x88); /* block k */
            blk[1] = _mm512_shuffle_i32x4(t0, t1, 0xDD); /* block 4 + k */
            blk[2] = _mm512_shuffle_i32x4(t2, t3, 0x88); /* block 8 + k */
            blk[3] = _mm512_shuffle_i32x4(t2, t3, 0xDD); /* block 12 + k */
            for (int l = 0; l < 4; ++l) {
                uint8_t *q = buf + done + 64 * (4 * l + k);
                _mm512_storeu_si512((void *)q, _mm512_xor_si512(_mm512_loadu_si512((const void *)q), blk[l]));
            }
        }
        counter += 16;
        done += 1024;
    }
    erase_block(in, sizeof in);
    erase_block(x, sizeof x);
    erase_block(u, sizeof u);
    erase_block(blk, sizeof blk);
    st[12] = counter;
    return done;
}

#define X_ROTL16(x) _mm_shuffle_epi8(x, rot16)
#define X_ROTL8(x) _mm_shuffle_epi8(x, rot8)
#define X_ROTL(x, n) _mm_or_si128(_mm_slli_epi32(x, n), _mm_srli_epi32(x, 32 - (n)))
#define X_QR(a, b, c, d)                                                    \
    a = _mm_add_epi32(a, b); d = X_ROTL16(_mm_xor_si128(d, a));             \
    c = _mm_add_epi32(c, d); b = X_ROTL(_mm_xor_si128(b, c), 12);           \
    a = _mm_add_epi32(a, b); d = X_ROTL8(_mm_xor_si128(d, a));              \
    c = _mm_add_epi32(c, d); b = X_ROTL(_mm_xor_si128(b, c), 7)

/* Four word-sliced blocks (256 bytes) per iteration in XMM registers (pre-AVX2 CPUs). */
static SSSE3_TARGET size_t chacha_xor_ssse3(uint32_t st[16], uint8_t *buf, size_t n) {
    const __m128i rot16 = _mm_setr_epi8(2, 3, 0, 1, 6, 7, 4, 5, 10, 11, 8, 9, 14, 15, 12, 13);
    const __m128i rot8 = _mm_setr_epi8(3, 0, 1, 2, 7, 4, 5, 6, 11, 8, 9, 10, 15, 12, 13, 14);
    const __m128i lanes = _mm_setr_epi32(0, 1, 2, 3);
    size_t done = 0;
    uint32_t counter = st[12];
    __m128i in[16], x[16], blk[4];
    while (n - done >= 256) {
        for (int i = 0; i < 16; ++i) in[i] = _mm_set1_epi32((int)st[i]);
        in[12] = _mm_add_epi32(_mm_set1_epi32((int)counter), lanes);
        for (int i = 0; i < 16; ++i) x[i] = in[i];
        for (int r = 0; r < 10; ++r) {
            X_QR(x[0], x[4], x[8], x[12]);
            X_QR(x[1], x[5], x[9], x[13]);
            X_QR(x[2], x[6], x[10], x[14]);
            X_QR(x[3], x[7], x[11], x[15]);
            X_QR(x[0], x[5], x[10], x[15]);
            X_QR(x[1], x[6], x[11], x[12]);
            X_QR(x[2], x[7], x[8], x[13]);
            X_QR(x[3], x[4], x[9], x[14]);
        }
        for (int g = 0; g < 4; ++g) {
            __m128i a = _mm_add_epi32(x[4 * g], in[4 * g]), b = _mm_add_epi32(x[4 * g + 1], in[4 * g + 1]);
            __m128i c = _mm_add_epi32(x[4 * g + 2], in[4 * g + 2]), d = _mm_add_epi32(x[4 * g + 3], in[4 * g + 3]);
            __m128i t0 = _mm_unpacklo_epi32(a, b), t1 = _mm_unpackhi_epi32(a, b);
            __m128i t2 = _mm_unpacklo_epi32(c, d), t3 = _mm_unpackhi_epi32(c, d);
            blk[0] = _mm_unpacklo_epi64(t0, t2);
            blk[1] = _mm_unpackhi_epi64(t0, t2);
            blk[2] = _mm_unpacklo_epi64(t1, t3);
            blk[3] = _mm_unpackhi_epi64(t1, t3);
            for (int k = 0; k < 4; ++k) {
                __m128i *q = (__m128i *)(void *)(buf + done + 64 * k + 16 * g);
                _mm_storeu_si128(q, _mm_xor_si128(_mm_loadu_si128(q), blk[k]));
            }
        }
        counter += 4;
        done += 256;
    }
    erase_block(in, sizeof in);
    erase_block(x, sizeof x);
    erase_block(blk, sizeof blk);
    st[12] = counter;
    return done;
}
#endif

#if defined(CHACHA_NEON)
#define N_ROTL(x, n) vsriq_n_u32(vshlq_n_u32(x, n), x, 32 - (n))
#define N_ROTL16(x) vreinterpretq_u32_u16(vrev32q_u16(vreinterpretq_u16_u32(x)))
#define N_QR(a, b, c, d)                                                     \
    a = vaddq_u32(a, b); d = N_ROTL16(veorq_u32(d, a));                      \
    c = vaddq_u32(c, d); b = N_ROTL(veorq_u32(b, c), 12);                    \
    a = vaddq_u32(a, b); d = N_ROTL(veorq_u32(d, a), 8);                     \
    c = vaddq_u32(c, d); b = N_ROTL(veorq_u32(b, c), 7)

/* Four word-sliced blocks (256 bytes) per iteration in NEON registers. */
static size_t chacha_xor_neon(uint32_t st[16], uint8_t *buf, size_t n) {
    static const uint32_t lane_init[4] = {0, 1, 2, 3};
    const uint32x4_t lanes = vld1q_u32(lane_init);
    size_t done = 0;
    uint32_t counter = st[12];
    uint32x4_t in[16], x[16], blk[4];
    while (n - done >= 256) {
        for (int i = 0; i < 16; ++i) in[i] = vdupq_n_u32(st[i]);
        in[12] = vaddq_u32(vdupq_n_u32(counter), lanes);
        for (int i = 0; i < 16; ++i) x[i] = in[i];
        for (int r = 0; r < 10; ++r) {
            N_QR(x[0], x[4], x[8], x[12]);
            N_QR(x[1], x[5], x[9], x[13]);
            N_QR(x[2], x[6], x[10], x[14]);
            N_QR(x[3], x[7], x[11], x[15]);
            N_QR(x[0], x[5], x[10], x[15]);
            N_QR(x[1], x[6], x[11], x[12]);
            N_QR(x[2], x[7], x[8], x[13]);
            N_QR(x[3], x[4], x[9], x[14]);
        }
        for (int g = 0; g < 4; ++g) {
            uint32x4_t a = vaddq_u32(x[4 * g], in[4 * g]), b = vaddq_u32(x[4 * g + 1], in[4 * g + 1]);
            uint32x4_t c = vaddq_u32(x[4 * g + 2], in[4 * g + 2]), d = vaddq_u32(x[4 * g + 3], in[4 * g + 3]);
            /* 4x4 transpose: block k gets words 4g..4g+3. */
            uint32x4_t t0 = vtrn1q_u32(a, b), t1 = vtrn2q_u32(a, b);
            uint32x4_t t2 = vtrn1q_u32(c, d), t3 = vtrn2q_u32(c, d);
            blk[0] = vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t0), vreinterpretq_u64_u32(t2)));
            blk[1] = vreinterpretq_u32_u64(vtrn1q_u64(vreinterpretq_u64_u32(t1), vreinterpretq_u64_u32(t3)));
            blk[2] = vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t0), vreinterpretq_u64_u32(t2)));
            blk[3] = vreinterpretq_u32_u64(vtrn2q_u64(vreinterpretq_u64_u32(t1), vreinterpretq_u64_u32(t3)));
            for (int k = 0; k < 4; ++k) {
                uint8_t *q = buf + done + 64 * k + 16 * g;
                vst1q_u8(q, veorq_u8(vld1q_u8(q), vreinterpretq_u8_u32(blk[k])));
            }
        }
        counter += 4;
        done += 256;
    }
    erase_block(in, sizeof in);
    erase_block(x, sizeof x);
    erase_block(blk, sizeof blk);
    st[12] = counter;
    return done;
}
#endif

static void chacha_xor(uint32_t st[16], uint8_t *buf, size_t n) {
#if defined(CHACHA_AVX2)
    if (n >= 1024 && use_avx512()) {
        size_t wide = chacha_xor_avx512(st, buf, n);
        buf += wide;
        n -= wide;
    }
    if (n >= 256 && use_avx2()) {
        size_t wide = chacha_xor_avx2_8(st, buf, n);
        buf += wide;
        n -= wide;
        size_t done = chacha_xor_avx2(st, buf, n);
        buf += done;
        n -= done;
    } else if (n >= 256 && use_ssse3()) {
        size_t done = chacha_xor_ssse3(st, buf, n);
        buf += done;
        n -= done;
    }
#elif defined(CHACHA_NEON)
    if (n >= 256) {
        size_t done = chacha_xor_neon(st, buf, n);
        buf += done;
        n -= done;
    }
#endif
    chacha_xor_portable(st, buf, n);
}

/* ------------------------------------------------------------- Poly1305 */

typedef struct {
    uint64_t r0, r1, r2, h0, h1, h2, pad0, pad1;
    uint8_t buf[16];
    size_t used;
} Poly;

#define M44 0xfffffffffffULL
#define M42 0x3ffffffffffULL

static void poly_init(Poly *p, const uint8_t key[32]) {
    uint64_t t0 = ld64(key), t1 = ld64(key + 8);
    p->r0 = t0 & 0xffc0fffffffULL;
    p->r1 = ((t0 >> 44) | (t1 << 20)) & 0xfffffc0ffffULL;
    p->r2 = (t1 >> 24) & 0x00ffffffc0fULL;
    p->h0 = p->h1 = p->h2 = 0;
    p->pad0 = ld64(key + 16);
    p->pad1 = ld64(key + 24);
    p->used = 0;
}

/* r1 * r2 mod 2^130 - 5 for 44/44/42-bit limbs (inputs below 2^45). */
static void poly_mulmod(uint64_t out[3], const uint64_t a[3], const uint64_t r[3]) {
    uint64_t s1 = r[1] * (5 << 2), s2 = r[2] * (5 << 2);
    u128 d0 = (u128)a[0] * r[0] + (u128)a[1] * s2 + (u128)a[2] * s1;
    u128 d1 = (u128)a[0] * r[1] + (u128)a[1] * r[0] + (u128)a[2] * s2;
    u128 d2 = (u128)a[0] * r[2] + (u128)a[1] * r[1] + (u128)a[2] * r[0];
    uint64_t c = (uint64_t)(d0 >> 44), h0 = (uint64_t)d0 & M44;
    d1 += c; c = (uint64_t)(d1 >> 44); uint64_t h1 = (uint64_t)d1 & M44;
    d2 += c; c = (uint64_t)(d2 >> 42); uint64_t h2 = (uint64_t)d2 & M42;
    h0 += c * 5; c = h0 >> 44; h0 &= M44;
    h1 += c;
    out[0] = h0; out[1] = h1; out[2] = h2;
}

#if defined(CHACHA_AVX2)
#define M26 0x3ffffffULL

/* 44/44/42-bit limbs (value below 2^131) to five 26-bit limbs of the same value mod 2^130 - 5. */
static void poly_to26(uint64_t o[5], uint64_t h0, uint64_t h1, uint64_t h2) {
    for (int i = 0; i < 2; ++i) {
        uint64_t c = h1 >> 44; h1 &= M44;
        h2 += c; c = h2 >> 42; h2 &= M42;
        h0 += c * 5; c = h0 >> 44; h0 &= M44;
        h1 += c;
    }
    o[0] = h0 & M26;
    o[1] = ((h0 >> 26) | (h1 << 18)) & M26;
    o[2] = (h1 >> 8) & M26;
    o[3] = ((h1 >> 34) | (h2 << 10)) & M26;
    o[4] = h2 >> 16;
}

/* h = (h + m) * r per lane, then a carry pass leaving every limb below 2^26 + 2^9. */
#define P4_MUL(h, a, r, s)                                                                                       \
    do {                                                                                                         \
        __m256i d0 = _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[0], r[0]), _mm256_mul_epu32(a[1], s[4])), \
                     _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[2], s[3]), _mm256_mul_epu32(a[3], s[2])), \
                                      _mm256_mul_epu32(a[4], s[1])));                                            \
        __m256i d1 = _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[0], r[1]), _mm256_mul_epu32(a[1], r[0])), \
                     _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[2], s[4]), _mm256_mul_epu32(a[3], s[3])), \
                                      _mm256_mul_epu32(a[4], s[2])));                                            \
        __m256i d2 = _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[0], r[2]), _mm256_mul_epu32(a[1], r[1])), \
                     _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[2], r[0]), _mm256_mul_epu32(a[3], s[4])), \
                                      _mm256_mul_epu32(a[4], s[3])));                                            \
        __m256i d3 = _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[0], r[3]), _mm256_mul_epu32(a[1], r[2])), \
                     _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[2], r[1]), _mm256_mul_epu32(a[3], r[0])), \
                                      _mm256_mul_epu32(a[4], s[4])));                                            \
        __m256i d4 = _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[0], r[4]), _mm256_mul_epu32(a[1], r[3])), \
                     _mm256_add_epi64(_mm256_add_epi64(_mm256_mul_epu32(a[2], r[2]), _mm256_mul_epu32(a[3], r[1])), \
                                      _mm256_mul_epu32(a[4], r[0])));                                            \
        __m256i c;                                                                                               \
        c = _mm256_srli_epi64(d0, 26); d0 = _mm256_and_si256(d0, mask26); d1 = _mm256_add_epi64(d1, c);         \
        c = _mm256_srli_epi64(d1, 26); d1 = _mm256_and_si256(d1, mask26); d2 = _mm256_add_epi64(d2, c);         \
        c = _mm256_srli_epi64(d2, 26); d2 = _mm256_and_si256(d2, mask26); d3 = _mm256_add_epi64(d3, c);         \
        c = _mm256_srli_epi64(d3, 26); d3 = _mm256_and_si256(d3, mask26); d4 = _mm256_add_epi64(d4, c);         \
        c = _mm256_srli_epi64(d4, 26); d4 = _mm256_and_si256(d4, mask26);                                       \
        d0 = _mm256_add_epi64(d0, _mm256_add_epi64(c, _mm256_slli_epi64(c, 2)));                                 \
        c = _mm256_srli_epi64(d0, 26); d0 = _mm256_and_si256(d0, mask26); d1 = _mm256_add_epi64(d1, c);         \
        h[0] = d0; h[1] = d1; h[2] = d2; h[3] = d3; h[4] = d4;                                                   \
    } while (0)

/* Absorb n bytes (a multiple of 64, at least 64) of full 16-byte blocks: four accumulators
 * take every fourth block and multiply by r^4; the last group multiplies the lanes by r^4, r^3,
 * r^2 and r, and their sum is the Horner result. */
static AVX2_TARGET void poly_blocks_avx2(Poly *p, const uint8_t *m, size_t n) {
    uint64_t r1[3] = {p->r0, p->r1, p->r2}, r2[3], r3[3], r4[3];
    poly_mulmod(r2, r1, r1);
    poly_mulmod(r3, r2, r1);
    poly_mulmod(r4, r2, r2);
    uint64_t R1[5], R2[5], R3[5], R4[5], H[5];
    poly_to26(R1, r1[0], r1[1], r1[2]);
    poly_to26(R2, r2[0], r2[1], r2[2]);
    poly_to26(R3, r3[0], r3[1], r3[2]);
    poly_to26(R4, r4[0], r4[1], r4[2]);
    poly_to26(H, p->h0, p->h1, p->h2);
    const __m256i mask26 = _mm256_set1_epi64x((long long)M26);
    const __m256i hibit = _mm256_set1_epi64x(1LL << 24);
    __m256i rq[5], sq[5], rf[5], sf[5], h[5], a[5];
    for (int k = 0; k < 5; ++k) {
        rq[k] = _mm256_set1_epi64x((long long)R4[k]);
        sq[k] = _mm256_set1_epi64x((long long)(R4[k] * 5));
        rf[k] = _mm256_setr_epi64x((long long)R4[k], (long long)R3[k], (long long)R2[k], (long long)R1[k]);
        sf[k] = _mm256_setr_epi64x((long long)(R4[k] * 5), (long long)(R3[k] * 5), (long long)(R2[k] * 5), (long long)(R1[k] * 5));
        h[k] = _mm256_setr_epi64x((long long)H[k], 0, 0, 0);
    }
    while (n) {
        __m256i t0 = _mm256_loadu_si256((const __m256i *)(const void *)m);
        __m256i t1 = _mm256_loadu_si256((const __m256i *)(const void *)(m + 32));
        __m256i lo = _mm256_permute4x64_epi64(_mm256_unpacklo_epi64(t0, t1), 0xD8);
        __m256i hi = _mm256_permute4x64_epi64(_mm256_unpackhi_epi64(t0, t1), 0xD8);
        a[0] = _mm256_add_epi64(h[0], _mm256_and_si256(lo, mask26));
        a[1] = _mm256_add_epi64(h[1], _mm256_and_si256(_mm256_srli_epi64(lo, 26), mask26));
        a[2] = _mm256_add_epi64(h[2], _mm256_and_si256(_mm256_or_si256(_mm256_srli_epi64(lo, 52), _mm256_slli_epi64(hi, 12)), mask26));
        a[3] = _mm256_add_epi64(h[3], _mm256_and_si256(_mm256_srli_epi64(hi, 14), mask26));
        a[4] = _mm256_add_epi64(h[4], _mm256_or_si256(_mm256_srli_epi64(hi, 40), hibit));
        m += 64;
        n -= 64;
        if (n) {
            P4_MUL(h, a, rq, sq);
        } else {
            P4_MUL(h, a, rf, sf);
        }
    }
    uint64_t sum[5], lane[4];
    for (int k = 0; k < 5; ++k) {
        _mm256_storeu_si256((__m256i *)(void *)lane, h[k]);
        sum[k] = lane[0] + lane[1] + lane[2] + lane[3];
    }
    for (int i = 0; i < 2; ++i) {
        uint64_t c;
        c = sum[0] >> 26; sum[0] &= M26; sum[1] += c;
        c = sum[1] >> 26; sum[1] &= M26; sum[2] += c;
        c = sum[2] >> 26; sum[2] &= M26; sum[3] += c;
        c = sum[3] >> 26; sum[3] &= M26; sum[4] += c;
        c = sum[4] >> 26; sum[4] &= M26; sum[0] += c * 5;
    }
    /* Repack with additions: a limb may still exceed 26 bits by a few units. */
    uint64_t t = sum[0] + (sum[1] << 26);
    p->h0 = t & M44;
    t = (t >> 44) + (sum[2] << 8) + (sum[3] << 34);
    p->h1 = t & M44;
    p->h2 = (t >> 44) + (sum[4] << 16);
    erase(r1, sizeof r1);
    erase(r2, sizeof r2);
    erase(r3, sizeof r3);
    erase(r4, sizeof r4);
    erase(R1, sizeof R1);
    erase(R2, sizeof R2);
    erase(R3, sizeof R3);
    erase(R4, sizeof R4);
    erase(H, sizeof H);
    erase(sum, sizeof sum);
    erase(lane, sizeof lane);
    erase_block(rq, sizeof rq);
    erase_block(sq, sizeof sq);
    erase_block(rf, sizeof rf);
    erase_block(sf, sizeof sf);
    erase_block(h, sizeof h);
    erase_block(a, sizeof a);
    _mm256_zeroupper();
}
#endif

static void poly_blocks(Poly *p, const uint8_t *m, size_t n, uint64_t hibit) {
#if defined(CHACHA_AVX2)
    if (n >= 256 && hibit && use_avx2()) {
        size_t wide = n & ~(size_t)63;
        poly_blocks_avx2(p, m, wide);
        m += wide;
        n -= wide;
        if (!n) return;
    }
#endif
    uint64_t r0 = p->r0, r1 = p->r1, r2 = p->r2;
    uint64_t s1 = r1 * (5 << 2), s2 = r2 * (5 << 2);
    uint64_t h0 = p->h0, h1 = p->h1, h2 = p->h2;
    if (n >= 32) {
        /* Two blocks per step: h = (h + m1) r^2 + m2 r, two independent product chains. */
        uint64_t rr[3], rv[3] = {r0, r1, r2};
        poly_mulmod(rr, rv, rv);
        uint64_t q0 = rr[0], q1 = rr[1], q2 = rr[2];
        uint64_t t1 = q1 * (5 << 2), t2 = q2 * (5 << 2);
        while (n >= 32) {
            uint64_t a0 = ld64(m), a1 = ld64(m + 8), b0 = ld64(m + 16), b1 = ld64(m + 24);
            uint64_t x0 = h0 + (a0 & M44);
            uint64_t x1 = h1 + (((a0 >> 44) | (a1 << 20)) & M44);
            uint64_t x2 = h2 + (((a1 >> 24) & M42) | hibit);
            uint64_t y0 = b0 & M44;
            uint64_t y1 = ((b0 >> 44) | (b1 << 20)) & M44;
            uint64_t y2 = ((b1 >> 24) & M42) | hibit;
            u128 d0 = (u128)x0 * q0 + (u128)x1 * t2 + (u128)x2 * t1 + (u128)y0 * r0 + (u128)y1 * s2 + (u128)y2 * s1;
            u128 d1 = (u128)x0 * q1 + (u128)x1 * q0 + (u128)x2 * t2 + (u128)y0 * r1 + (u128)y1 * r0 + (u128)y2 * s2;
            u128 d2 = (u128)x0 * q2 + (u128)x1 * q1 + (u128)x2 * q0 + (u128)y0 * r2 + (u128)y1 * r1 + (u128)y2 * r0;
            uint64_t c = (uint64_t)(d0 >> 44); h0 = (uint64_t)d0 & M44;
            d1 += c; c = (uint64_t)(d1 >> 44); h1 = (uint64_t)d1 & M44;
            d2 += c; c = (uint64_t)(d2 >> 42); h2 = (uint64_t)d2 & M42;
            h0 += c * 5; c = h0 >> 44; h0 &= M44;
            h1 += c;
            m += 32;
            n -= 32;
        }
        erase(rr, sizeof rr);
        erase(rv, sizeof rv);
    }
    while (n >= 16) {
        uint64_t t0 = ld64(m), t1 = ld64(m + 8);
        h0 += t0 & M44;
        h1 += ((t0 >> 44) | (t1 << 20)) & M44;
        h2 += ((t1 >> 24) & M42) | hibit;
        u128 d0 = (u128)h0 * r0 + (u128)h1 * s2 + (u128)h2 * s1;
        u128 d1 = (u128)h0 * r1 + (u128)h1 * r0 + (u128)h2 * s2;
        u128 d2 = (u128)h0 * r2 + (u128)h1 * r1 + (u128)h2 * r0;
        uint64_t c = (uint64_t)(d0 >> 44); h0 = (uint64_t)d0 & M44;
        d1 += c; c = (uint64_t)(d1 >> 44); h1 = (uint64_t)d1 & M44;
        d2 += c; c = (uint64_t)(d2 >> 42); h2 = (uint64_t)d2 & M42;
        h0 += c * 5; c = h0 >> 44; h0 &= M44;
        h1 += c;
        m += 16;
        n -= 16;
    }
    p->h0 = h0; p->h1 = h1; p->h2 = h2;
}

static void poly_update(Poly *p, const uint8_t *m, size_t n) {
    if (p->used) {
        size_t take = 16 - p->used;
        if (take > n) take = n;
        memcpy(p->buf + p->used, m, take);
        p->used += take;
        m += take;
        n -= take;
        if (p->used < 16) return;
        poly_blocks(p, p->buf, 16, 1ULL << 40);
        p->used = 0;
    }
    if (n >= 16) {
        size_t whole = n & ~(size_t)15;
        poly_blocks(p, m, whole, 1ULL << 40);
        m += whole;
        n -= whole;
    }
    if (n) {
        memcpy(p->buf, m, n);
        p->used = n;
    }
}

/* Zero padding to a 16-byte boundary (RFC 8439 §2.8). */
static void poly_pad16(Poly *p) {
    if (p->used) {
        memset(p->buf + p->used, 0, 16 - p->used);
        poly_blocks(p, p->buf, 16, 1ULL << 40);
        p->used = 0;
    }
}

static void poly_final(Poly *p, uint8_t mac[16]) {
    uint64_t h0 = p->h0, h1 = p->h1, h2 = p->h2, c;
    c = h1 >> 44; h1 &= M44;
    h2 += c; c = h2 >> 42; h2 &= M42;
    h0 += c * 5; c = h0 >> 44; h0 &= M44;
    h1 += c; c = h1 >> 44; h1 &= M44;
    h2 += c; c = h2 >> 42; h2 &= M42;
    h0 += c * 5; c = h0 >> 44; h0 &= M44;
    h1 += c;
    uint64_t g0 = h0 + 5; c = g0 >> 44; g0 &= M44;
    uint64_t g1 = h1 + c; c = g1 >> 44; g1 &= M44;
    uint64_t g2 = h2 + c - (1ULL << 42);
    c = (g2 >> 63) - 1; /* all ones when h >= p */
    g0 &= c; g1 &= c; g2 &= c;
    c = ~c;
    h0 = (h0 & c) | g0;
    h1 = (h1 & c) | g1;
    h2 = (h2 & c) | g2;
    uint64_t t0 = p->pad0, t1 = p->pad1;
    h0 += t0 & M44; c = h0 >> 44; h0 &= M44;
    h1 += (((t0 >> 44) | (t1 << 20)) & M44) + c; c = h1 >> 44; h1 &= M44;
    h2 += ((t1 >> 24) & M42) + c; h2 &= M42;
    st64(mac, h0 | (h1 << 44));
    st64(mac + 8, (h1 >> 20) | (h2 << 24));
}

/* Poly1305 tag over aad || pad || ct || pad || lengths with the one-time key of block 0. */
static void aead_tag(uint8_t tag[16], const uint32_t st0[16], const uint8_t *aad, size_t aad_len, const uint8_t *ct, size_t n) {
    uint32_t ks[16];
    uint8_t otk[64];
    chacha_block(ks, st0);
    for (int i = 0; i < 16; ++i) st32(otk + 4 * i, ks[i]);
    Poly p;
    poly_init(&p, otk);
    poly_update(&p, aad, aad_len);
    poly_pad16(&p);
    poly_update(&p, ct, n);
    poly_pad16(&p);
    uint8_t lens[16];
    st64(lens, (uint64_t)aad_len);
    st64(lens + 8, (uint64_t)n);
    poly_update(&p, lens, 16);
    poly_final(&p, tag);
    erase(ks, sizeof ks);
    erase(otk, sizeof otk);
    erase(&p, sizeof p);
}

int32_t pion_crypto_accel_chacha_available(void) {
    return 1;
}

/* Encrypt buf[0..len) in place and write the tag to buf[len..len+16); returns 1. Returns 0
 * without touching anything for a NULL pointer, a negative or too large length, or when the AAD
 * overlaps the buffer (the caller then uses the
 * portable path, which defines that order of reads). */
int32_t pion_crypto_accel_chacha_seal(const uint8_t key[32], const uint8_t nonce[12], const uint8_t *aad, int32_t aad_len, uint8_t *buf, int32_t len) {
    if (!key || !nonce || !buf || len < 0 || len > INT32_MAX - 16 || aad_len < 0 || (aad_len > 0 && !aad)) return 0;
    uintptr_t a = (uintptr_t)aad, b = (uintptr_t)buf;
    if (aad_len > 0 && a < b + (uintptr_t)len + 16 && b < a + (uintptr_t)aad_len) return 0;
    uint32_t st0[16], st[16];
    chacha_init(st0, key, nonce, 0);
    memcpy(st, st0, sizeof st);
    st[12] = 1;
    chacha_xor(st, buf, (size_t)len);
    aead_tag(buf + len, st0, aad, (size_t)aad_len, buf, (size_t)len);
    erase(st0, sizeof st0);
    erase(st, sizeof st);
    return 1;
}

/* Authenticate buf[0..len) (ciphertext followed by the tag), then decrypt in place.
 * Returns 1 on success and 0 when the tag does not match (buffer unchanged). */
int32_t pion_crypto_accel_chacha_open(const uint8_t key[32], const uint8_t nonce[12], const uint8_t *aad, int32_t aad_len, uint8_t *buf, int32_t len) {
    if (!key || !nonce || !buf || len < 16 || aad_len < 0 || (aad_len > 0 && !aad)) return 0;
    size_t n = (size_t)len - 16;
    uint32_t st0[16], st[16];
    chacha_init(st0, key, nonce, 0);
    uint8_t tag[16];
    aead_tag(tag, st0, aad, (size_t)aad_len, buf, n);
    uint8_t diff = 0;
    for (int i = 0; i < 16; ++i) diff |= (uint8_t)(tag[i] ^ buf[n + i]);
    erase(tag, sizeof tag);
    if (diff != 0) {
        erase(st0, sizeof st0);
        return 0;
    }
    memcpy(st, st0, sizeof st);
    st[12] = 1;
    chacha_xor(st, buf, n);
    erase(st0, sizeof st0);
    erase(st, sizeof st);
    return 1;
}

#else

int32_t pion_crypto_accel_chacha_available(void) {
    return 0;
}

int32_t pion_crypto_accel_chacha_seal(const uint8_t key[32], const uint8_t nonce[12], const uint8_t *aad, int32_t aad_len, uint8_t *buf, int32_t len) {
    (void)key; (void)nonce; (void)aad; (void)aad_len; (void)buf; (void)len;
    return 0;
}

int32_t pion_crypto_accel_chacha_open(const uint8_t key[32], const uint8_t nonce[12], const uint8_t *aad, int32_t aad_len, uint8_t *buf, int32_t len) {
    (void)key; (void)nonce; (void)aad; (void)aad_len; (void)buf; (void)len;
    return 0;
}

#endif
