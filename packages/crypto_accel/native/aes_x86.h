#ifndef PION_CRYPTO_ACCEL_AES_X86_H
#define PION_CRYPTO_ACCEL_AES_X86_H

#include <emmintrin.h>
#include <tmmintrin.h>
#include <wmmintrin.h>
#if defined(_MSC_VER)
#include <intrin.h>
#else
#include <cpuid.h>
#endif

#if defined(__clang__) || defined(__GNUC__)
#define CRYPTO_TARGET __attribute__((target("aes,pclmul,ssse3")))
#else
#define CRYPTO_TARGET
#endif

typedef __m128i Vec;

static int cpu_has_crypto(void) {
    /* AES-NI (ECX 25), PCLMULQDQ (ECX 1) and SSSE3 (ECX 9, PSHUFB). */
    const unsigned required = (1u << 25) | (1u << 1) | (1u << 9);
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

/* GHASH runs in the POLYVAL domain (RFC 8452 Appendix A): a block is byte-reversed with one
 * PSHUFB, the hash key is H' = mulX_POLYVAL(ByteReverse(H)), and each multiplication
 * a * b * x^-128 is reduced with two carry-less multiplications (Gueron). */
static inline CRYPTO_TARGET Vec gf_in(Vec x) {
    return _mm_shuffle_epi8(x, _mm_set_epi8(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15));
}

static inline CRYPTO_TARGET Vec gf_out(Vec x) { return gf_in(x); }

/* (hi * x^128 + lo) * x^-128 = hi + lo * x^-128, where for T = T1 x^64 + T0,
 * T * x^-64 = T1 + T0 x^64 + T0 (x^63 + x^62 + x^57) modulo x^128 + x^127 + x^126 + x^121 + 1. */
static inline CRYPTO_TARGET Vec gf_fold(Vec lo, Vec hi) {
    const Vec poly = _mm_set_epi64x((int64_t)0xc200000000000000ULL, 0);
    lo = vxor(swap64(lo), _mm_clmulepi64_si128(lo, poly, 0x10));
    lo = vxor(swap64(lo), _mm_clmulepi64_si128(lo, poly, 0x10));
    return vxor(hi, lo);
}

/* H' = ByteReverse(E_K(0)) * x in the POLYVAL field. */
static inline CRYPTO_TARGET Vec gf_key(Vec e0) {
    uint8_t b[16];
    _mm_storeu_si128((__m128i *)(void *)b, gf_in(e0));
    uint64_t lo, hi;
    memcpy(&lo, b, 8);
    memcpy(&hi, b + 8, 8);
    uint64_t carry = 0 - (hi >> 63);
    hi = (hi << 1) | (lo >> 63);
    lo = (lo << 1) ^ (carry & 1);
    hi ^= carry & 0xc200000000000000ULL;
    Vec h = _mm_set_epi64x((int64_t)hi, (int64_t)lo);
    volatile uint64_t *w = (volatile uint64_t *)(void *)b;
    w[0] = 0;
    w[1] = 0;
    return h;
}

/* The length block [len(A)]_64 || [len(C)]_64, byte-reversed. */
static inline CRYPTO_TARGET Vec gf_lengths(uint64_t aad_bits, uint64_t text_bits) {
    return vec_make(text_bits, aad_bits);
}

static inline CRYPTO_TARGET int vec_equal(Vec a, Vec b) {
    return _mm_movemask_epi8(_mm_cmpeq_epi8(a, b)) == 0xffff;
}

static inline CRYPTO_TARGET uint32_t aes_subword(uint32_t word) {
    Vec x = _mm_set1_epi32((int32_t)word);
    return (uint32_t)_mm_cvtsi128_si32(_mm_aesenclast_si128(x, _mm_setzero_si128()));
}

static inline CRYPTO_TARGET Vec aes_begin(Vec x, Vec rk) { return vxor(x, rk); }
static inline CRYPTO_TARGET Vec aes_round(Vec x, Vec rk) { return _mm_aesenc_si128(x, rk); }
static inline CRYPTO_TARGET Vec aes_last(Vec x, Vec rk) { return _mm_aesenclast_si128(x, rk); }

#endif
