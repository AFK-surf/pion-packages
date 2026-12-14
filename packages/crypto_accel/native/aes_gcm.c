#include <stdint.h>
#include <stddef.h>
#include <string.h>

#if defined(__x86_64__) || defined(_M_X64)
#include "aes_x86.h"
#else
#include "aes_arm.h"
#endif

enum { BLOCK = 16, HASH_OFFSET = 15 * BLOCK };

/* CPUID can trap to the hypervisor in a VM, so detect once per process: -1 unknown,
 * otherwise the cached answer. Concurrent first calls store the same value. */
static volatile int32_t accel_cached = -1;

int32_t pion_crypto_accel_available(void) {
    int32_t v = accel_cached;
    if (v < 0) {
        v = cpu_has_crypto() ? 1 : 0;
        accel_cached = v;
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

    Vec h = reflect_bytes(encrypt_one(schedule, rounds, vec_make(0, 0)));
    Vec h2 = multiply(h, h);
    store16(schedule + HASH_OFFSET, h);
    store16(schedule + HASH_OFFSET + BLOCK, h2);
    store16(schedule + HASH_OFFSET + 2 * BLOCK, multiply(h2, h));
    store16(schedule + HASH_OFFSET + 3 * BLOCK, multiply(h2, h2));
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

static inline CRYPTO_TARGET void ctr(
    const uint8_t *schedule, int rounds, Vec base, uint8_t *buf, size_t n
) {
    uint32_t counter = 2;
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
