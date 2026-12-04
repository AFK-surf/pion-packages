#ifndef PION_CRYPTO_ACCEL_AES_X86_H
#define PION_CRYPTO_ACCEL_AES_X86_H

#include <emmintrin.h>
#include <wmmintrin.h>
#if defined(_MSC_VER)
#include <intrin.h>
#else
#include <cpuid.h>
#endif

#if defined(__clang__) || defined(__GNUC__)
#define CRYPTO_TARGET __attribute__((target("aes,pclmul")))
#else
#define CRYPTO_TARGET
#endif

typedef __m128i Vec;

static int cpu_has_crypto(void) {
    const unsigned required = (1u << 25) | (1u << 1);
    const unsigned sse2 = 1u << 26;
#if defined(_MSC_VER)
    int regs[4];
    __cpuid(regs, 0);
    if (regs[0] < 1) {
        return 0;
    }
    __cpuid(regs, 1);
    return ((unsigned)regs[2] & required) == required && ((unsigned)regs[3] & sse2) != 0;
#else
    unsigned eax, ebx, ecx, edx;
    return __get_cpuid(1, &eax, &ebx, &ecx, &edx) &&
           (ecx & required) == required && (edx & sse2) != 0;
#endif
}

static inline CRYPTO_TARGET Vec load16(const uint8_t *p) {
    return _mm_loadu_si128((const __m128i *)(const void *)p);
}

static inline CRYPTO_TARGET void store16(uint8_t *p, Vec x) {
    _mm_storeu_si128((__m128i *)(void *)p, x);
}

static inline CRYPTO_TARGET Vec vec_make(uint64_t lo, uint64_t hi) {
    return _mm_set_epi64x((int64_t)hi, (int64_t)lo);
}

static inline CRYPTO_TARGET Vec vxor(Vec a, Vec b) { return _mm_xor_si128(a, b); }
static inline CRYPTO_TARGET Vec swap64(Vec x) { return _mm_shuffle_epi32(x, 0x4e); }
static inline CRYPTO_TARGET Vec up64(Vec x) { return _mm_slli_si128(x, 8); }
static inline CRYPTO_TARGET Vec down64(Vec x) { return _mm_srli_si128(x, 8); }
static inline CRYPTO_TARGET Vec mul_lo(Vec a, Vec b) { return _mm_clmulepi64_si128(a, b, 0x00); }
static inline CRYPTO_TARGET Vec mul_hi(Vec a, Vec b) { return _mm_clmulepi64_si128(a, b, 0x11); }

static inline CRYPTO_TARGET Vec reflect_bytes(Vec x) {
    const Vec pairs = _mm_set1_epi8(0x55);
    const Vec nibbles = _mm_set1_epi8(0x33);
    const Vec bytes = _mm_set1_epi8(0x0f);
    x = _mm_or_si128(_mm_and_si128(_mm_srli_epi16(x, 1), pairs),
                     _mm_slli_epi16(_mm_and_si128(x, pairs), 1));
    x = _mm_or_si128(_mm_and_si128(_mm_srli_epi16(x, 2), nibbles),
                     _mm_slli_epi16(_mm_and_si128(x, nibbles), 2));
    return _mm_or_si128(_mm_and_si128(_mm_srli_epi16(x, 4), bytes),
                        _mm_slli_epi16(_mm_and_si128(x, bytes), 4));
}

static inline CRYPTO_TARGET uint32_t aes_subword(uint32_t word) {
    Vec x = _mm_set1_epi32((int32_t)word);
    return (uint32_t)_mm_cvtsi128_si32(_mm_aesenclast_si128(x, _mm_setzero_si128()));
}

static inline CRYPTO_TARGET Vec aes_begin(Vec x, Vec rk) { return vxor(x, rk); }
static inline CRYPTO_TARGET Vec aes_round(Vec x, Vec rk) { return _mm_aesenc_si128(x, rk); }
static inline CRYPTO_TARGET Vec aes_last(Vec x, Vec rk) { return _mm_aesenclast_si128(x, rk); }

#endif
