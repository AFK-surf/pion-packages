#ifndef PION_CRYPTO_ACCEL_AES_ARM_H
#define PION_CRYPTO_ACCEL_AES_ARM_H

#if defined(_MSC_VER) && !defined(__clang__)
#include <arm64_neon.h>
#else
#include <arm_neon.h>
#endif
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
#ifndef HWCAP_AES
#define HWCAP_AES (1UL << 3)
#endif
#ifndef HWCAP_PMULL
#define HWCAP_PMULL (1UL << 4)
#endif
#endif

#if defined(__clang__)
#define CRYPTO_TARGET __attribute__((target("aes")))
#elif defined(__GNUC__)
#define CRYPTO_TARGET __attribute__((target("arch=armv8-a+crypto")))
#else
#define CRYPTO_TARGET
#endif

typedef uint8x16_t Vec;

static int cpu_has_crypto(void) {
#if defined(__APPLE__)
    return 1;
#elif defined(__linux__) || defined(__ANDROID__)
    const unsigned long required = HWCAP_AES | HWCAP_PMULL;
    return (getauxval(AT_HWCAP) & required) == required;
#else
    return 0;
#endif
}

static inline CRYPTO_TARGET Vec load16(const uint8_t *p) { return vld1q_u8(p); }
static inline CRYPTO_TARGET void store16(uint8_t *p, Vec x) { vst1q_u8(p, x); }
static inline CRYPTO_TARGET Vec vec_make(uint64_t lo, uint64_t hi) {
    return vreinterpretq_u8_u64(vcombine_u64(vcreate_u64(lo), vcreate_u64(hi)));
}

static inline CRYPTO_TARGET Vec vxor(Vec a, Vec b) { return veorq_u8(a, b); }
static inline CRYPTO_TARGET Vec swap64(Vec x) { return vextq_u8(x, x, 8); }
static inline CRYPTO_TARGET Vec up64(Vec x) { return vextq_u8(vdupq_n_u8(0), x, 8); }
static inline CRYPTO_TARGET Vec down64(Vec x) { return vextq_u8(x, vdupq_n_u8(0), 8); }

static inline CRYPTO_TARGET Vec mul_lo(Vec a, Vec b) {
    return vreinterpretq_u8_p128(vmull_p64(
        vgetq_lane_p64(vreinterpretq_p64_u8(a), 0),
        vgetq_lane_p64(vreinterpretq_p64_u8(b), 0)));
}

static inline CRYPTO_TARGET Vec mul_hi(Vec a, Vec b) {
    return vreinterpretq_u8_p128(vmull_high_p64(vreinterpretq_p64_u8(a), vreinterpretq_p64_u8(b)));
}

static inline CRYPTO_TARGET Vec reflect_bytes(Vec x) { return vrbitq_u8(x); }

static inline CRYPTO_TARGET uint32_t aes_subword(uint32_t word) {
    Vec x = vreinterpretq_u8_u32(vdupq_n_u32(word));
    return vgetq_lane_u32(vreinterpretq_u32_u8(vaeseq_u8(x, vdupq_n_u8(0))), 0);
}

// AESE adds the key before SubBytes/ShiftRows, so each following key is
// added at the start of the next instruction. The last AES key is XOR only.
static inline CRYPTO_TARGET Vec aes_begin(Vec x, Vec rk) { return vaesmcq_u8(vaeseq_u8(x, rk)); }
static inline CRYPTO_TARGET Vec aes_round(Vec x, Vec rk) { return vaesmcq_u8(vaeseq_u8(x, rk)); }
static inline CRYPTO_TARGET Vec aes_last(Vec x, Vec penultimate, Vec last) {
    return vxor(vaeseq_u8(x, penultimate), last);
}

#endif
