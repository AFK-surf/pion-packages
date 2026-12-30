/* FIPS 203 ML-KEM-768 for crypto_accel: Keccak-f[1600] (SHA3-256, SHA3-512, SHAKE128,
 * SHAKE256), Montgomery / Barrett NTT arithmetic over Z_3329 on 16-bit coefficients, and
 * the KeyGen_internal / Encaps_internal / Decaps_internal algorithms with caller-supplied
 * randomness. Stateless: every function works on caller buffers and erases its secrets.
 *
 * Secret-dependent work (noise sampling, NTT, message encoding, decryption, the re-encryption
 * comparison and the implicit-rejection select) has no secret-dependent branch or memory
 * index. Only matrix expansion (from the public seed rho) and the public-key checks branch
 * on data, and that data is public. */
#include <stdint.h>
#include <string.h>

#if (defined(__x86_64__) || defined(_M_X64)) && (defined(__GNUC__) || defined(__clang__))
#include <immintrin.h>
#include <cpuid.h>
#define MLKEM_AVX2 1
#define MK_AVX2 __attribute__((target("avx2")))
#endif

#define MLKEM_N 256
#define MLKEM_Q 3329
#define MLKEM_K 3
#define POLYBYTES 384
#define POLYVECBYTES (MLKEM_K * POLYBYTES)
#define EK_BYTES (POLYVECBYTES + 32)
#define DK_BYTES (2 * POLYVECBYTES + 96)
#define CT_BYTES (MLKEM_K * 320 + 128)

/* memset followed by a compiler barrier that keeps the stores (the buffers are dead after). */
static void mk_erase(void *p, size_t n) {
    memset(p, 0, n);
#if defined(__GNUC__) || defined(__clang__)
    __asm__ volatile("" : : "r"(p) : "memory");
#else
    volatile uint8_t *v = (volatile uint8_t *)p;
    for (size_t i = 0; i < n; ++i) v[i] = v[i];
#endif
}

/* ------------------------------------------------------------- Keccak */

static const uint64_t keccak_rc[24] = {
    0x0000000000000001ULL, 0x0000000000008082ULL, 0x800000000000808aULL, 0x8000000080008000ULL,
    0x000000000000808bULL, 0x0000000080000001ULL, 0x8000000080008081ULL, 0x8000000000008009ULL,
    0x000000000000008aULL, 0x0000000000000088ULL, 0x0000000080008009ULL, 0x000000008000000aULL,
    0x000000008000808bULL, 0x800000000000008bULL, 0x8000000000008089ULL, 0x8000000000008003ULL,
    0x8000000000008002ULL, 0x8000000000000080ULL, 0x000000000000800aULL, 0x800000008000000aULL,
    0x8000000080008081ULL, 0x8000000000008080ULL, 0x0000000080000001ULL, 0x8000000080008008ULL,
};

#define ROL64(a, n) (((a) << (n)) | ((a) >> (64 - (n))))

/* Keccak-f[1600] on 25 lanes, two rounds per iteration with the lane renaming folded in
 * (the "plane-per-plane" formulation: theta, rho, pi, chi, iota written out per lane). */
static void keccak_f1600(uint64_t s[25]) {
    uint64_t Aba = s[0], Abe = s[1], Abi = s[2], Abo = s[3], Abu = s[4];
    uint64_t Aga = s[5], Age = s[6], Agi = s[7], Ago = s[8], Agu = s[9];
    uint64_t Aka = s[10], Ake = s[11], Aki = s[12], Ako = s[13], Aku = s[14];
    uint64_t Ama = s[15], Ame = s[16], Ami = s[17], Amo = s[18], Amu = s[19];
    uint64_t Asa = s[20], Ase = s[21], Asi = s[22], Aso = s[23], Asu = s[24];
    uint64_t BCa, BCe, BCi, BCo, BCu, Da, De, Di, Do, Du;
    uint64_t Eba, Ebe, Ebi, Ebo, Ebu, Ega, Ege, Egi, Ego, Egu, Eka, Eke, Eki, Eko, Eku;
    uint64_t Ema, Eme, Emi, Emo, Emu, Esa, Ese, Esi, Eso, Esu;
    for (int round = 0; round < 24; round += 2) {
        BCa = Aba ^ Aga ^ Aka ^ Ama ^ Asa;
        BCe = Abe ^ Age ^ Ake ^ Ame ^ Ase;
        BCi = Abi ^ Agi ^ Aki ^ Ami ^ Asi;
        BCo = Abo ^ Ago ^ Ako ^ Amo ^ Aso;
        BCu = Abu ^ Agu ^ Aku ^ Amu ^ Asu;
        Da = BCu ^ ROL64(BCe, 1);
        De = BCa ^ ROL64(BCi, 1);
        Di = BCe ^ ROL64(BCo, 1);
        Do = BCi ^ ROL64(BCu, 1);
        Du = BCo ^ ROL64(BCa, 1);

        Aba ^= Da; BCa = Aba;
        Age ^= De; BCe = ROL64(Age, 44);
        Aki ^= Di; BCi = ROL64(Aki, 43);
        Amo ^= Do; BCo = ROL64(Amo, 21);
        Asu ^= Du; BCu = ROL64(Asu, 14);
        Eba = BCa ^ ((~BCe) & BCi); Eba ^= keccak_rc[round];
        Ebe = BCe ^ ((~BCi) & BCo);
        Ebi = BCi ^ ((~BCo) & BCu);
        Ebo = BCo ^ ((~BCu) & BCa);
        Ebu = BCu ^ ((~BCa) & BCe);

        Abo ^= Do; BCa = ROL64(Abo, 28);
        Agu ^= Du; BCe = ROL64(Agu, 20);
        Aka ^= Da; BCi = ROL64(Aka, 3);
        Ame ^= De; BCo = ROL64(Ame, 45);
        Asi ^= Di; BCu = ROL64(Asi, 61);
        Ega = BCa ^ ((~BCe) & BCi);
        Ege = BCe ^ ((~BCi) & BCo);
        Egi = BCi ^ ((~BCo) & BCu);
        Ego = BCo ^ ((~BCu) & BCa);
        Egu = BCu ^ ((~BCa) & BCe);

        Abe ^= De; BCa = ROL64(Abe, 1);
        Agi ^= Di; BCe = ROL64(Agi, 6);
        Ako ^= Do; BCi = ROL64(Ako, 25);
        Amu ^= Du; BCo = ROL64(Amu, 8);
        Asa ^= Da; BCu = ROL64(Asa, 18);
        Eka = BCa ^ ((~BCe) & BCi);
        Eke = BCe ^ ((~BCi) & BCo);
        Eki = BCi ^ ((~BCo) & BCu);
        Eko = BCo ^ ((~BCu) & BCa);
        Eku = BCu ^ ((~BCa) & BCe);

        Abu ^= Du; BCa = ROL64(Abu, 27);
        Aga ^= Da; BCe = ROL64(Aga, 36);
        Ake ^= De; BCi = ROL64(Ake, 10);
        Ami ^= Di; BCo = ROL64(Ami, 15);
        Aso ^= Do; BCu = ROL64(Aso, 56);
        Ema = BCa ^ ((~BCe) & BCi);
        Eme = BCe ^ ((~BCi) & BCo);
        Emi = BCi ^ ((~BCo) & BCu);
        Emo = BCo ^ ((~BCu) & BCa);
        Emu = BCu ^ ((~BCa) & BCe);

        Abi ^= Di; BCa = ROL64(Abi, 62);
        Ago ^= Do; BCe = ROL64(Ago, 55);
        Aku ^= Du; BCi = ROL64(Aku, 39);
        Ama ^= Da; BCo = ROL64(Ama, 41);
        Ase ^= De; BCu = ROL64(Ase, 2);
        Esa = BCa ^ ((~BCe) & BCi);
        Ese = BCe ^ ((~BCi) & BCo);
        Esi = BCi ^ ((~BCo) & BCu);
        Eso = BCo ^ ((~BCu) & BCa);
        Esu = BCu ^ ((~BCa) & BCe);

        BCa = Eba ^ Ega ^ Eka ^ Ema ^ Esa;
        BCe = Ebe ^ Ege ^ Eke ^ Eme ^ Ese;
        BCi = Ebi ^ Egi ^ Eki ^ Emi ^ Esi;
        BCo = Ebo ^ Ego ^ Eko ^ Emo ^ Eso;
        BCu = Ebu ^ Egu ^ Eku ^ Emu ^ Esu;
        Da = BCu ^ ROL64(BCe, 1);
        De = BCa ^ ROL64(BCi, 1);
        Di = BCe ^ ROL64(BCo, 1);
        Do = BCi ^ ROL64(BCu, 1);
        Du = BCo ^ ROL64(BCa, 1);

        Eba ^= Da; BCa = Eba;
        Ege ^= De; BCe = ROL64(Ege, 44);
        Eki ^= Di; BCi = ROL64(Eki, 43);
        Emo ^= Do; BCo = ROL64(Emo, 21);
        Esu ^= Du; BCu = ROL64(Esu, 14);
        Aba = BCa ^ ((~BCe) & BCi); Aba ^= keccak_rc[round + 1];
        Abe = BCe ^ ((~BCi) & BCo);
        Abi = BCi ^ ((~BCo) & BCu);
        Abo = BCo ^ ((~BCu) & BCa);
        Abu = BCu ^ ((~BCa) & BCe);

        Ebo ^= Do; BCa = ROL64(Ebo, 28);
        Egu ^= Du; BCe = ROL64(Egu, 20);
        Eka ^= Da; BCi = ROL64(Eka, 3);
        Eme ^= De; BCo = ROL64(Eme, 45);
        Esi ^= Di; BCu = ROL64(Esi, 61);
        Aga = BCa ^ ((~BCe) & BCi);
        Age = BCe ^ ((~BCi) & BCo);
        Agi = BCi ^ ((~BCo) & BCu);
        Ago = BCo ^ ((~BCu) & BCa);
        Agu = BCu ^ ((~BCa) & BCe);

        Ebe ^= De; BCa = ROL64(Ebe, 1);
        Egi ^= Di; BCe = ROL64(Egi, 6);
        Eko ^= Do; BCi = ROL64(Eko, 25);
        Emu ^= Du; BCo = ROL64(Emu, 8);
        Esa ^= Da; BCu = ROL64(Esa, 18);
        Aka = BCa ^ ((~BCe) & BCi);
        Ake = BCe ^ ((~BCi) & BCo);
        Aki = BCi ^ ((~BCo) & BCu);
        Ako = BCo ^ ((~BCu) & BCa);
        Aku = BCu ^ ((~BCa) & BCe);

        Ebu ^= Du; BCa = ROL64(Ebu, 27);
        Ega ^= Da; BCe = ROL64(Ega, 36);
        Eke ^= De; BCi = ROL64(Eke, 10);
        Emi ^= Di; BCo = ROL64(Emi, 15);
        Eso ^= Do; BCu = ROL64(Eso, 56);
        Ama = BCa ^ ((~BCe) & BCi);
        Ame = BCe ^ ((~BCi) & BCo);
        Ami = BCi ^ ((~BCo) & BCu);
        Amo = BCo ^ ((~BCu) & BCa);
        Amu = BCu ^ ((~BCa) & BCe);

        Ebi ^= Di; BCa = ROL64(Ebi, 62);
        Ego ^= Do; BCe = ROL64(Ego, 55);
        Eku ^= Du; BCi = ROL64(Eku, 39);
        Ema ^= Da; BCo = ROL64(Ema, 41);
        Ese ^= De; BCu = ROL64(Ese, 2);
        Asa = BCa ^ ((~BCe) & BCi);
        Ase = BCe ^ ((~BCi) & BCo);
        Asi = BCi ^ ((~BCo) & BCu);
        Aso = BCo ^ ((~BCu) & BCa);
        Asu = BCu ^ ((~BCa) & BCe);
    }
    s[0] = Aba; s[1] = Abe; s[2] = Abi; s[3] = Abo; s[4] = Abu;
    s[5] = Aga; s[6] = Age; s[7] = Agi; s[8] = Ago; s[9] = Agu;
    s[10] = Aka; s[11] = Ake; s[12] = Aki; s[13] = Ako; s[14] = Aku;
    s[15] = Ama; s[16] = Ame; s[17] = Ami; s[18] = Amo; s[19] = Amu;
    s[20] = Asa; s[21] = Ase; s[22] = Asi; s[23] = Aso; s[24] = Asu;
}

static inline uint64_t mk_ld64(const uint8_t *p) {
    uint64_t v = 0;
    for (int i = 7; i >= 0; --i) v = (v << 8) | p[i];
    return v;
}

static inline void mk_st64(uint8_t *p, uint64_t v) {
    for (int i = 0; i < 8; ++i) p[i] = (uint8_t)(v >> (8 * i));
}

/* Absorb all of `in` (one call: the whole message) with domain byte `pad` and rate `rate`. */
static void keccak_absorb(uint64_t s[25], unsigned rate, const uint8_t *in, size_t len, uint8_t pad) {
    for (int i = 0; i < 25; ++i) s[i] = 0;
    while (len >= rate) {
        for (unsigned i = 0; i < rate / 8; ++i) s[i] ^= mk_ld64(in + 8 * i);
        keccak_f1600(s);
        in += rate;
        len -= rate;
    }
    uint8_t t[168];
    memset(t, 0, rate);
    memcpy(t, in, len);
    t[len] = pad;
    t[rate - 1] |= 0x80;
    for (unsigned i = 0; i < rate / 8; ++i) s[i] ^= mk_ld64(t + 8 * i);
    mk_erase(t, sizeof t);
}

/* Squeeze `nblocks` full blocks (the state has been absorbed but not yet permuted). */
static void keccak_squeezeblocks(uint8_t *out, size_t nblocks, uint64_t s[25], unsigned rate) {
    while (nblocks--) {
        keccak_f1600(s);
        for (unsigned i = 0; i < rate / 8; ++i) mk_st64(out + 8 * i, s[i]);
        out += rate;
    }
}

/* One-shot hash with output no longer than one block. */
static void keccak_hash(uint8_t *out, size_t outlen, unsigned rate, uint8_t pad, const uint8_t *in, size_t inlen) {
    uint64_t s[25];
    uint8_t blk[168];
    keccak_absorb(s, rate, in, inlen, pad);
    keccak_squeezeblocks(blk, 1, s, rate);
    memcpy(out, blk, outlen);
    mk_erase(s, sizeof s);
    mk_erase(blk, sizeof blk);
}

#define SHA3_256(out, in, n) keccak_hash(out, 32, 136, 0x06, in, n)
#define SHA3_512(out, in, n) keccak_hash(out, 64, 72, 0x06, in, n)

/* ------------------------------------------------------------- Z_q arithmetic */

#define QINV (-3327) /* q^-1 mod 2^16 */

static inline int16_t montgomery_reduce(int32_t a) {
    int16_t t = (int16_t)((int16_t)a * QINV);
    return (int16_t)((a - (int32_t)t * MLKEM_Q) >> 16);
}

/* Centered representative of a mod q in {-(q-1)/2, ..., (q-1)/2}. */
static inline int16_t barrett_reduce(int16_t a) {
    const int16_t v = (int16_t)(((1 << 26) + MLKEM_Q / 2) / MLKEM_Q);
    int16_t t = (int16_t)(((int32_t)v * a + (1 << 25)) >> 26);
    t = (int16_t)(t * MLKEM_Q);
    return (int16_t)(a - t);
}

static inline int16_t fqmul(int16_t a, int16_t b) {
    return montgomery_reduce((int32_t)a * b);
}

/* zetas[i] = 2^16 * 17^brv7(i) mod q, centered. */
static const int16_t zetas[128] = {
    -1044, -758, -359, -1517, 1493, 1422, 287, 202, -171, 622, 1577, 182, 962, -1202, -1474, 1468,
    573, -1325, 264, 383, -829, 1458, -1602, -130, -681, 1017, 732, 608, -1542, 411, -205, -1571,
    1223, 652, -552, 1015, -1293, 1491, -282, -1544, 516, -8, -320, -666, -1618, -1162, 126, 1469,
    -853, -90, -271, 830, 107, -1421, -247, -951, -398, 961, -1508, -725, 448, -1065, 677, -1275,
    -1103, 430, 555, 843, -1251, 871, 1550, 105, 422, 587, 177, -235, -291, -460, 1574, 1653,
    -246, 778, 1159, -147, -777, 1483, -602, 1119, -1590, 644, -872, 349, 418, 329, -156, -75,
    817, 1097, 603, 610, 1322, -1285, -1465, 384, -1215, -136, 1218, -1335, -874, 220, -1187, -1659,
    -1185, -1530, -1278, 794, -1510, -854, -870, 478, -108, -308, 996, 991, 958, -1460, 1522, 1628,
};

typedef struct {
    int16_t c[MLKEM_N];
} poly;

typedef struct {
    poly v[MLKEM_K];
} polyvec;

#if defined(MLKEM_AVX2)
static int32_t mk_avx2_cached = -1;

static int mk_use_avx2(void) {
    int32_t v = __atomic_load_n(&mk_avx2_cached, __ATOMIC_RELAXED);
    if (v < 0) {
        unsigned eax, ebx, ecx, edx;
        v = 0;
        if (__get_cpuid(1, &eax, &ebx, &ecx, &edx) && ((ecx >> 27) & 1) && ((ecx >> 28) & 1)) {
            unsigned lo, hi;
            __asm__ volatile("xgetbv" : "=a"(lo), "=d"(hi) : "c"(0));
            if ((lo & 6) == 6 && __get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx) && ((ebx >> 5) & 1)) v = 1;
        }
        __atomic_store_n(&mk_avx2_cached, v, __ATOMIC_RELAXED);
    }
    return v;
}

/* Montgomery product of 16 lanes by a constant b (bq = b * q^-1 mod 2^16), exactly
 * montgomery_reduce(a * b) lane by lane: the low halves of a b and t q agree. */
static inline MK_AVX2 __m256i v_fqmul_c(__m256i a, __m256i b, __m256i bq) {
    const __m256i q = _mm256_set1_epi16(MLKEM_Q);
    __m256i hi = _mm256_mulhi_epi16(a, b);
    __m256i t = _mm256_mullo_epi16(a, bq);
    return _mm256_sub_epi16(hi, _mm256_mulhi_epi16(t, q));
}

/* barrett_reduce lane by lane: t = (a v + 2^25) >> 26 = (floor(a v / 2^16) + 2^9) >> 10. */
static inline MK_AVX2 __m256i v_barrett(__m256i a) {
    const __m256i v = _mm256_set1_epi16(20159), q = _mm256_set1_epi16(MLKEM_Q), r = _mm256_set1_epi16(512);
    __m256i t = _mm256_srai_epi16(_mm256_add_epi16(_mm256_mulhi_epi16(a, v), r), 10);
    return _mm256_sub_epi16(a, _mm256_mullo_epi16(t, q));
}

/* In each 32-coefficient tile, collect the lower and upper halves of every
 * butterfly into x and y. The low and high 128-bit lanes handle independent
 * 16-coefficient blocks. Each shuffle is undone before storing the tile. */
static inline MK_AVX2 void butterfly(__m256i *x, __m256i *y, __m256i z, int inverse) {
    __m256i zq = _mm256_mullo_epi16(z, _mm256_set1_epi16(QINV));
    __m256i a = *x, b = *y;
    if (inverse) {
        *x = v_barrett(_mm256_add_epi16(a, b));
        *y = v_fqmul_c(_mm256_sub_epi16(b, a), z, zq);
    } else {
        __m256i t = v_fqmul_c(b, z, zq);
        *x = _mm256_add_epi16(a, t);
        *y = _mm256_sub_epi16(a, t);
    }
}

static inline MK_AVX2 void short_layers(int16_t *r, int inverse) {
    for (unsigned i = 0; i < 8; ++i, r += 32) {
        /* Inverse twiddles descend from the last index in each layer. */
        const int step = inverse ? -1 : 1;
        const int16_t *u = zetas + (inverse ? 31 - 2*i : 16 + 2*i);
        const int16_t *v = zetas + (inverse ? 63 - 4*i : 32 + 4*i);
        const int16_t *w = zetas + (inverse ? 127 - 8*i : 64 + 8*i);
        __m256i z8 = _mm256_set_m128i(_mm_set1_epi16(u[step]), _mm_set1_epi16(u[0]));
        __m256i z4 = _mm256_setr_epi16(v[0], v[0], v[0], v[0], v[step], v[step], v[step], v[step],
                                       v[2*step], v[2*step], v[2*step], v[2*step],
                                       v[3*step], v[3*step], v[3*step], v[3*step]);
        __m128i tw = _mm_loadu_si128((const __m128i *)(const void *)(inverse ? w - 7 : w));
        if (inverse) tw = _mm_shuffle_epi8(tw, _mm_setr_epi8(14,15,12,13,10,11,8,9,6,7,4,5,2,3,0,1));
        __m256i z2 = _mm256_cvtepu16_epi32(tw);
        z2 = _mm256_or_si256(z2, _mm256_slli_epi32(z2, 16));

        __m256i a = _mm256_loadu_si256((const __m256i *)(const void *)r);
        __m256i b = _mm256_loadu_si256((const __m256i *)(const void *)(r + 16));
        __m256i x = _mm256_permute2x128_si256(a, b, 0x20);
        __m256i y = _mm256_permute2x128_si256(a, b, 0x31);
        if (!inverse) butterfly(&x, &y, z8, 0);
        a = _mm256_unpacklo_epi64(x, y);
        b = _mm256_unpackhi_epi64(x, y);
        if (!inverse) butterfly(&a, &b, z4, 0);
        /* Pair order within each 128-bit lane: 0, 2, 1, 3. */
        x = _mm256_castps_si256(_mm256_shuffle_ps(_mm256_castsi256_ps(a), _mm256_castsi256_ps(b), 0x88));
        y = _mm256_castps_si256(_mm256_shuffle_ps(_mm256_castsi256_ps(a), _mm256_castsi256_ps(b), 0xdd));
        butterfly(&x, &y, _mm256_shuffle_epi32(z2, 0xd8), inverse);
        a = _mm256_unpacklo_epi32(x, y);
        b = _mm256_unpackhi_epi32(x, y);
        if (inverse) butterfly(&a, &b, z4, 1);
        x = _mm256_unpacklo_epi64(a, b);
        y = _mm256_unpackhi_epi64(a, b);
        if (inverse) butterfly(&x, &y, z8, 1);
        else {
            x = v_barrett(x);
            y = v_barrett(y);
        }
        _mm256_storeu_si256((__m256i *)(void *)r, _mm256_permute2x128_si256(x, y, 0x20));
        _mm256_storeu_si256((__m256i *)(void *)(r + 16), _mm256_permute2x128_si256(x, y, 0x31));
    }
}

static MK_AVX2 void ntt_avx2(int16_t *r) {
    unsigned k = 1;
    for (unsigned len = 128; len >= 16; len >>= 1) {
        for (unsigned start = 0; start < 256; start += 2 * len) {
            int16_t z = zetas[k++];
            __m256i zv = _mm256_set1_epi16(z), zq = _mm256_set1_epi16((int16_t)(z * QINV));
            for (unsigned j = start; j < start + len; j += 16) {
                __m256i x = _mm256_loadu_si256((const __m256i *)(const void *)&r[j]);
                __m256i y = _mm256_loadu_si256((const __m256i *)(const void *)&r[j + len]);
                __m256i t = v_fqmul_c(y, zv, zq);
                _mm256_storeu_si256((__m256i *)(void *)&r[j + len], _mm256_sub_epi16(x, t));
                _mm256_storeu_si256((__m256i *)(void *)&r[j], _mm256_add_epi16(x, t));
            }
        }
    }
    short_layers(r, 0);
    _mm256_zeroupper();
}

/* Base-multiplication zetas (+zeta for even pairs, -zeta for odd) in the lane order of the
 * AVX2 even / odd split: pairs 0-3, 8-11 | 4-7, 12-15 of each 32-coefficient chunk; and
 * the same times q^-1 mod 2^16. Generated from `zetas`. */
static const int16_t bm_zeta[8][16] = {
    {-1103, 1103, 430, -430, -1251, 1251, 871, -871, 555, -555, 843, -843, 1550, -1550, 105, -105},
    {422, -422, 587, -587, -291, 291, -460, 460, 177, -177, -235, 235, 1574, -1574, 1653, -1653},
    {-246, 246, 778, -778, -777, 777, 1483, -1483, 1159, -1159, -147, 147, -602, 602, 1119, -1119},
    {-1590, 1590, 644, -644, 418, -418, 329, -329, -872, 872, 349, -349, -156, 156, -75, 75},
    {817, -817, 1097, -1097, 1322, -1322, -1285, 1285, 603, -603, 610, -610, -1465, 1465, 384, -384},
    {-1215, 1215, -136, 136, -874, 874, 220, -220, 1218, -1218, -1335, 1335, -1187, 1187, -1659, 1659},
    {-1185, 1185, -1530, 1530, -1510, 1510, -854, 854, -1278, 1278, 794, -794, -870, 870, 478, -478},
    {-108, 108, -308, 308, 958, -958, -1460, 1460, 996, -996, 991, -991, 1522, -1522, 1628, -1628},
};
static const int16_t bm_zetaq[8][16] = {
    {-335, 335, 11182, -11182, -32227, 32227, -14233, 14233, -11477, 11477, 13387, -13387, 20494, -20494, -21655, 21655},
    {-27738, 27738, 13131, -13131, -14883, 14883, 23092, -23092, 945, -945, -4587, 4587, 6182, -6182, 5493, -5493},
    {32010, -32010, -32502, 32502, 29175, -29175, -18741, 18741, 10631, -10631, 30317, -30317, -28762, 28762, 12639, -12639},
    {-18486, 18486, 20100, -20100, -14430, 14430, 19529, -19529, 17560, -17560, 18525, -18525, -5276, 5276, -12619, 12619},
    {-31183, 31183, 20297, -20297, -7382, 7382, 15355, -15355, 25435, -25435, 2146, -2146, 24391, -24391, -32384, 32384},
    {-20927, 20927, -6280, 6280, 24214, -24214, -11044, 11044, 10946, -10946, -14903, 14903, 16989, -16989, 14469, -14469},
    {10335, -10335, -21498, 21498, -22502, 22502, 23210, -23210, -7934, 7934, -20198, 20198, 10906, -10906, -17442, 17442},
    {31636, -31636, -23860, 23860, 23998, -23998, 7756, -7756, 28644, -28644, -20257, 20257, -17422, 17422, 23132, -23132},
};

/* montgomery_reduce(a * b) lane by lane for two variable operands. */
static inline MK_AVX2 __m256i v_fqmul(__m256i a, __m256i b) {
    const __m256i q = _mm256_set1_epi16(MLKEM_Q), qinv = _mm256_set1_epi16(QINV);
    __m256i t = _mm256_mullo_epi16(_mm256_mullo_epi16(a, b), qinv);
    return _mm256_sub_epi16(_mm256_mulhi_epi16(a, b), _mm256_mulhi_epi16(t, q));
}

/* Accumulate all three products in split lanes (sum bounded by 6q),
 * then reduce and interleave just once per 32 coefficients. */
static MK_AVX2 void polyvec_basemul_acc_avx2(int16_t *r, const polyvec *a, const polyvec *b) {
    const __m256i split = _mm256_setr_epi8(0, 1, 4, 5, 8, 9, 12, 13, 2, 3, 6, 7, 10, 11, 14, 15,
                                           0, 1, 4, 5, 8, 9, 12, 13, 2, 3, 6, 7, 10, 11, 14, 15);
    for (unsigned c = 0; c < 8; ++c) {
        __m256i re = _mm256_setzero_si256(), ro = _mm256_setzero_si256();
        for (unsigned i = 0; i < MLKEM_K; ++i) {
            const int16_t *x = a->v[i].c + 32 * c, *y = b->v[i].c + 32 * c;
            __m256i a0 = _mm256_shuffle_epi8(_mm256_loadu_si256((const __m256i *)(const void *)x), split);
            __m256i a1 = _mm256_shuffle_epi8(_mm256_loadu_si256((const __m256i *)(const void *)(x + 16)), split);
            __m256i b0 = _mm256_shuffle_epi8(_mm256_loadu_si256((const __m256i *)(const void *)y), split);
            __m256i b1 = _mm256_shuffle_epi8(_mm256_loadu_si256((const __m256i *)(const void *)(y + 16)), split);
            __m256i ae = _mm256_unpacklo_epi64(a0, a1), ao = _mm256_unpackhi_epi64(a0, a1);
            __m256i be = _mm256_unpacklo_epi64(b0, b1), bo = _mm256_unpackhi_epi64(b0, b1);
            __m256i zv = _mm256_loadu_si256((const __m256i *)(const void *)bm_zeta[c]);
            __m256i zq = _mm256_loadu_si256((const __m256i *)(const void *)bm_zetaq[c]);
            re = _mm256_add_epi16(re, _mm256_add_epi16(v_fqmul_c(v_fqmul(ao, bo), zv, zq), v_fqmul(ae, be)));
            ro = _mm256_add_epi16(ro, _mm256_add_epi16(v_fqmul(ae, bo), v_fqmul(ao, be)));
        }
        re = v_barrett(re);
        ro = v_barrett(ro);
        __m256i r0 = _mm256_unpacklo_epi16(re, ro);
        __m256i r1 = _mm256_unpackhi_epi16(re, ro);
        _mm256_storeu_si256((__m256i *)(void *)(r + 32 * c), r0);
        _mm256_storeu_si256((__m256i *)(void *)(r + 32 * c + 16), r1);
    }
    _mm256_zeroupper();
}

static MK_AVX2 void invntt_avx2(int16_t *r) {
    short_layers(r, 1);
    unsigned k = 15;
    for (unsigned len = 16; len <= 128; len <<= 1) {
        for (unsigned start = 0; start < 256; start += 2 * len) {
            int16_t z = zetas[k--];
            __m256i zv = _mm256_set1_epi16(z), zq = _mm256_set1_epi16((int16_t)(z * QINV));
            for (unsigned j = start; j < start + len; j += 16) {
                __m256i x = _mm256_loadu_si256((const __m256i *)(const void *)&r[j]);
                __m256i y = _mm256_loadu_si256((const __m256i *)(const void *)&r[j + len]);
                _mm256_storeu_si256((__m256i *)(void *)&r[j], v_barrett(_mm256_add_epi16(x, y)));
                _mm256_storeu_si256((__m256i *)(void *)&r[j + len], v_fqmul_c(_mm256_sub_epi16(y, x), zv, zq));
            }
        }
    }
    const int16_t f = 1441;
    __m256i fv = _mm256_set1_epi16(f), fq = _mm256_set1_epi16((int16_t)(f * QINV));
    for (unsigned j = 0; j < MLKEM_N; j += 16) {
        __m256i x = _mm256_loadu_si256((const __m256i *)(const void *)&r[j]);
        _mm256_storeu_si256((__m256i *)(void *)&r[j], v_fqmul_c(x, fv, fq));
    }
    _mm256_zeroupper();
}
#endif

/* Forward NTT, output in bit-reversed order; coefficients grow by at most 7q. */
static void poly_ntt(poly *p) {
    int16_t *r = p->c;
    unsigned k = 1;
#if defined(MLKEM_AVX2)
    if (mk_use_avx2()) {
        ntt_avx2(r);
        return;
    }
#endif
    for (unsigned len = 128; len >= 2; len >>= 1) {
        for (unsigned start = 0; start < 256; start += 2 * len) {
            int16_t zeta = zetas[k++];
            for (unsigned j = start; j < start + len; ++j) {
                int16_t t = fqmul(zeta, r[j + len]);
                r[j + len] = (int16_t)(r[j] - t);
                r[j] = (int16_t)(r[j] + t);
            }
        }
    }
    for (unsigned i = 0; i < MLKEM_N; ++i) r[i] = barrett_reduce(r[i]);
}

/* Inverse NTT with the Montgomery factor: output = input * 2^16 in normal order. */
static void poly_invntt_tomont(poly *p) {
    int16_t *r = p->c;
    const int16_t f = 1441; /* 2^32 / 128 mod q */
    unsigned k = 127;
#if defined(MLKEM_AVX2)
    if (mk_use_avx2()) {
        invntt_avx2(r);
        return;
    }
#endif
    for (unsigned len = 2; len <= 128; len <<= 1) {
        for (unsigned start = 0; start < 256; start += 2 * len) {
            int16_t zeta = zetas[k--];
            for (unsigned j = start; j < start + len; ++j) {
                int16_t t = r[j];
                r[j] = barrett_reduce((int16_t)(t + r[j + len]));
                r[j + len] = (int16_t)(r[j + len] - t);
                r[j + len] = fqmul(zeta, r[j + len]);
            }
        }
    }
    for (unsigned j = 0; j < MLKEM_N; ++j) r[j] = fqmul(r[j], f);
}

/* r = a * b in the NTT domain (pairs of degree-1 products modulo X^2 - zeta); every output
 * coefficient lies in (-2q, 2q). */
static void poly_basemul(poly *r, const poly *a, const poly *b) {
    for (unsigned i = 0; i < 64; ++i) {
        int16_t zeta = zetas[64 + i];
        const int16_t *x = &a->c[4 * i], *y = &b->c[4 * i];
        int16_t *o = &r->c[4 * i];
        o[0] = (int16_t)(fqmul(fqmul(x[1], y[1]), zeta) + fqmul(x[0], y[0]));
        o[1] = (int16_t)(fqmul(x[0], y[1]) + fqmul(x[1], y[0]));
        o[2] = (int16_t)(fqmul(fqmul(x[3], y[3]), (int16_t)-zeta) + fqmul(x[2], y[2]));
        o[3] = (int16_t)(fqmul(x[2], y[3]) + fqmul(x[3], y[2]));
    }
}

/* r = sum_i a[i] * b[i] (NTT domain), Barrett-reduced; the sum of three terms stays in
 * (-6q, 6q), inside int16_t. */
static void polyvec_basemul_acc(poly *r, const polyvec *a, const polyvec *b) {
#if defined(MLKEM_AVX2)
    if (mk_use_avx2()) {
        polyvec_basemul_acc_avx2(r->c, a, b);
        return;
    }
#endif
    poly t;
    poly_basemul(r, &a->v[0], &b->v[0]);
    for (unsigned i = 1; i < MLKEM_K; ++i) {
        poly_basemul(&t, &a->v[i], &b->v[i]);
        for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = (int16_t)(r->c[j] + t.c[j]);
    }
    for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = barrett_reduce(r->c[j]);
    mk_erase(&t, sizeof t);
}

static void poly_tomont(poly *r) {
    const int16_t f = 1353; /* 2^32 mod q */
    for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = montgomery_reduce((int32_t)r->c[j] * f);
}

static void poly_reduce(poly *r) {
    for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = barrett_reduce(r->c[j]);
}

static void poly_add(poly *r, const poly *a, const poly *b) {
    for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = (int16_t)(a->c[j] + b->c[j]);
}

static void poly_sub(poly *r, const poly *a, const poly *b) {
    for (unsigned j = 0; j < MLKEM_N; ++j) r->c[j] = (int16_t)(a->c[j] - b->c[j]);
}

/* Canonical representative in [0, q) of a value in (-q, q). */
static inline uint16_t poly_canon(int16_t a) {
    a = (int16_t)(a + ((a >> 15) & MLKEM_Q));
    return (uint16_t)a;
}

/* ByteEncode_12 of a reduced polynomial. */
static void poly_tobytes(uint8_t r[POLYBYTES], const poly *a) {
    for (unsigned i = 0; i < MLKEM_N / 2; ++i) {
        uint16_t t0 = poly_canon(a->c[2 * i]), t1 = poly_canon(a->c[2 * i + 1]);
        r[3 * i + 0] = (uint8_t)t0;
        r[3 * i + 1] = (uint8_t)((t0 >> 8) | (t1 << 4));
        r[3 * i + 2] = (uint8_t)(t1 >> 4);
    }
}

static void poly_frombytes(poly *r, const uint8_t a[POLYBYTES]) {
    for (unsigned i = 0; i < MLKEM_N / 2; ++i) {
        r->c[2 * i] = (int16_t)(((a[3 * i] >> 0) | ((uint16_t)a[3 * i + 1] << 8)) & 0xFFF);
        r->c[2 * i + 1] = (int16_t)(((a[3 * i + 1] >> 4) | ((uint16_t)a[3 * i + 2] << 4)) & 0xFFF);
    }
}

/* Decompress_1(ByteDecode_1(m)) without branches. */
static void poly_frommsg(poly *r, const uint8_t msg[32]) {
    for (unsigned i = 0; i < 32; ++i) {
        for (unsigned j = 0; j < 8; ++j) {
            int16_t mask = (int16_t)-(int16_t)((msg[i] >> j) & 1);
            r->c[8 * i + j] = (int16_t)(mask & ((MLKEM_Q + 1) / 2));
        }
    }
}

/* ByteEncode_1(Compress_1(r)): round(2x / q) mod 2 by a multiply-shift (no division). */
static void poly_tomsg(uint8_t msg[32], const poly *a) {
    for (unsigned i = 0; i < 32; ++i) {
        msg[i] = 0;
        for (unsigned j = 0; j < 8; ++j) {
            uint32_t t = poly_canon(a->c[8 * i + j]);
            t <<= 1;
            t += 1665;
            t *= 80635;
            t >>= 28;
            t &= 1;
            msg[i] |= (uint8_t)(t << j);
        }
    }
}

/* Compress_10 then ByteEncode_10 for each polynomial (320 bytes each). */
static void polyvec_compress(uint8_t r[MLKEM_K * 320], const polyvec *a) {
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        for (unsigned j = 0; j < MLKEM_N / 4; ++j) {
            uint16_t t[4];
            for (unsigned k = 0; k < 4; ++k) {
                uint64_t d0 = poly_canon(a->v[i].c[4 * j + k]);
                d0 <<= 10;
                d0 += 1665;
                d0 *= 1290167;
                d0 >>= 32;
                t[k] = (uint16_t)(d0 & 0x3ff);
            }
            r[0] = (uint8_t)(t[0] >> 0);
            r[1] = (uint8_t)((t[0] >> 8) | (t[1] << 2));
            r[2] = (uint8_t)((t[1] >> 6) | (t[2] << 4));
            r[3] = (uint8_t)((t[2] >> 4) | (t[3] << 6));
            r[4] = (uint8_t)(t[3] >> 2);
            r += 5;
        }
    }
}

static void polyvec_decompress(polyvec *r, const uint8_t a[MLKEM_K * 320]) {
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        for (unsigned j = 0; j < MLKEM_N / 4; ++j) {
            uint16_t t[4];
            t[0] = (uint16_t)((a[0] >> 0) | ((uint16_t)a[1] << 8));
            t[1] = (uint16_t)((a[1] >> 2) | ((uint16_t)a[2] << 6));
            t[2] = (uint16_t)((a[2] >> 4) | ((uint16_t)a[3] << 4));
            t[3] = (uint16_t)((a[3] >> 6) | ((uint16_t)a[4] << 2));
            a += 5;
            for (unsigned k = 0; k < 4; ++k) {
                r->v[i].c[4 * j + k] = (int16_t)(((uint32_t)(t[k] & 0x3FF) * MLKEM_Q + 512) >> 10);
            }
        }
    }
}

/* Compress_4 then ByteEncode_4 (128 bytes). */
static void poly_compress4(uint8_t r[128], const poly *a) {
    for (unsigned i = 0; i < MLKEM_N / 8; ++i) {
        uint8_t t[8];
        for (unsigned j = 0; j < 8; ++j) {
            uint32_t d0 = poly_canon(a->c[8 * i + j]);
            d0 <<= 4;
            d0 += 1665;
            d0 *= 80635;
            d0 >>= 28;
            t[j] = (uint8_t)(d0 & 0xf);
        }
        r[0] = (uint8_t)(t[0] | (t[1] << 4));
        r[1] = (uint8_t)(t[2] | (t[3] << 4));
        r[2] = (uint8_t)(t[4] | (t[5] << 4));
        r[3] = (uint8_t)(t[6] | (t[7] << 4));
        r += 4;
    }
}

static void poly_decompress4(poly *r, const uint8_t a[128]) {
    for (unsigned i = 0; i < MLKEM_N / 2; ++i) {
        r->c[2 * i + 0] = (int16_t)((((uint16_t)(a[i] & 15) * MLKEM_Q) + 8) >> 4);
        r->c[2 * i + 1] = (int16_t)((((uint16_t)(a[i] >> 4) * MLKEM_Q) + 8) >> 4);
    }
}

/* SamplePolyCBD_2 of 128 PRF bytes. */
static void poly_cbd2(poly *r, const uint8_t buf[128]) {
    for (unsigned i = 0; i < MLKEM_N / 8; ++i) {
        uint32_t t = (uint32_t)buf[4 * i] | (uint32_t)buf[4 * i + 1] << 8 | (uint32_t)buf[4 * i + 2] << 16 |
                     (uint32_t)buf[4 * i + 3] << 24;
        uint32_t d = t & 0x55555555;
        d += (t >> 1) & 0x55555555;
        for (unsigned j = 0; j < 8; ++j) {
            int16_t a = (int16_t)((d >> (4 * j + 0)) & 0x3);
            int16_t b = (int16_t)((d >> (4 * j + 2)) & 0x3);
            r->c[8 * i + j] = (int16_t)(a - b);
        }
    }
}

/* SamplePolyCBD_2 from PRF_2(seed, nonce) = SHAKE256(seed || nonce, 128 bytes). */
static void poly_getnoise(poly *r, const uint8_t seed[32], uint8_t nonce) {
    uint8_t ext[33], buf[136];
    uint64_t s[25];
    memcpy(ext, seed, 32);
    ext[32] = nonce;
    keccak_absorb(s, 136, ext, 33, 0x1F);
    keccak_squeezeblocks(buf, 1, s, 136);
    poly_cbd2(r, buf);
    mk_erase(ext, sizeof ext);
    mk_erase(buf, sizeof buf);
    mk_erase(s, sizeof s);
}

/* Rejection sampling of 12-bit values below q from buf[0..len) into r from position ctr;
 * returns the new count (public data). */
static unsigned rej_uniform(poly *r, unsigned ctr, const uint8_t *buf, unsigned len) {
    unsigned pos = 0;
    /* Branch-free while two more values fit: a rejected value is written and then overwritten. */
    while (ctr + 2 <= MLKEM_N && pos + 3 <= len) {
        uint16_t d1 = (uint16_t)(((buf[pos] >> 0) | ((uint16_t)buf[pos + 1] << 8)) & 0xFFF);
        uint16_t d2 = (uint16_t)(((buf[pos + 1] >> 4) | ((uint16_t)buf[pos + 2] << 4)) & 0xFFF);
        pos += 3;
        r->c[ctr] = (int16_t)d1;
        ctr += d1 < MLKEM_Q;
        r->c[ctr] = (int16_t)d2;
        ctr += d2 < MLKEM_Q;
    }
    while (ctr < MLKEM_N && pos + 3 <= len) {
        uint16_t d1 = (uint16_t)(((buf[pos] >> 0) | ((uint16_t)buf[pos + 1] << 8)) & 0xFFF);
        uint16_t d2 = (uint16_t)(((buf[pos + 1] >> 4) | ((uint16_t)buf[pos + 2] << 4)) & 0xFFF);
        pos += 3;
        if (d1 < MLKEM_Q) r->c[ctr++] = (int16_t)d1;
        if (ctr < MLKEM_N && d2 < MLKEM_Q) r->c[ctr++] = (int16_t)d2;
    }
    return ctr;
}

/* SampleNTT(rho || x || y): rejection sampling of 12-bit values from SHAKE128 (public). */
static void poly_uniform(poly *r, const uint8_t rho[32], uint8_t x, uint8_t y) {
    uint8_t ext[34], buf[168 * 3];
    uint64_t s[25];
    memcpy(ext, rho, 32);
    ext[32] = x;
    ext[33] = y;
    keccak_absorb(s, 168, ext, 34, 0x1F);
    keccak_squeezeblocks(buf, 3, s, 168);
    unsigned ctr = rej_uniform(r, 0, buf, sizeof buf);
    while (ctr < MLKEM_N) {
        keccak_squeezeblocks(buf, 1, s, 168);
        ctr = rej_uniform(r, ctr, buf, 168);
    }
}

#if defined(MLKEM_AVX2)
/* Rotation offsets of rho for lane x + 5y. */
static const int keccak_rho[25] = {
    0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14,
};

#define V_ROL(v, n) ((n) == 0 ? (v) : _mm256_or_si256(_mm256_slli_epi64(v, n), _mm256_srli_epi64(v, 64 - (n))))

/* Four independent Keccak-f[1600] states, one per 64-bit lane of each register. */
static MK_AVX2 void keccakx4_f1600(__m256i s[25]) {
    for (int round = 0; round < 24; ++round) {
        __m256i c[5], d[5], b[25];
        for (int x = 0; x < 5; ++x) {
            c[x] = _mm256_xor_si256(_mm256_xor_si256(s[x], s[x + 5]), _mm256_xor_si256(_mm256_xor_si256(s[x + 10], s[x + 15]), s[x + 20]));
        }
        for (int x = 0; x < 5; ++x) d[x] = _mm256_xor_si256(c[(x + 4) % 5], V_ROL(c[(x + 1) % 5], 1));
        for (int x = 0; x < 5; ++x) {
            for (int y = 0; y < 5; ++y) {
                __m256i v = _mm256_xor_si256(s[x + 5 * y], d[x]);
                /* pi: (x, y) -> (y, 2x + 3y) */
                b[y + 5 * ((2 * x + 3 * y) % 5)] = V_ROL(v, keccak_rho[x + 5 * y]);
            }
        }
        for (int y = 0; y < 5; ++y) {
            for (int x = 0; x < 5; ++x) {
                s[x + 5 * y] = _mm256_xor_si256(b[x + 5 * y], _mm256_andnot_si256(b[(x + 1) % 5 + 5 * y], b[(x + 2) % 5 + 5 * y]));
            }
        }
        s[0] = _mm256_xor_si256(s[0], _mm256_set1_epi64x((long long)keccak_rc[round]));
    }
}

/* Absorb four `len`-byte inputs (len < rate) with domain byte `pad`. */
static MK_AVX2 void keccakx4_absorb(__m256i s[25], unsigned rate, const uint8_t *in[4], size_t len, uint8_t pad) {
    uint8_t t[4][168];
    for (int l = 0; l < 4; ++l) {
        memset(t[l], 0, rate);
        memcpy(t[l], in[l], len);
        t[l][len] = pad;
        t[l][rate - 1] |= 0x80;
    }
    for (unsigned i = 0; i < 25; ++i) {
        if (i < rate / 8) {
            s[i] = _mm256_setr_epi64x((long long)mk_ld64(t[0] + 8 * i), (long long)mk_ld64(t[1] + 8 * i),
                                      (long long)mk_ld64(t[2] + 8 * i), (long long)mk_ld64(t[3] + 8 * i));
        } else {
            s[i] = _mm256_setzero_si256();
        }
    }
    mk_erase(t, sizeof t);
}

static MK_AVX2 void keccakx4_squeezeblock(uint8_t *out[4], __m256i s[25], unsigned rate) {
    keccakx4_f1600(s);
    uint64_t lane[4];
    for (unsigned i = 0; i < rate / 8; ++i) {
        _mm256_storeu_si256((__m256i *)(void *)lane, s[i]);
        for (int l = 0; l < 4; ++l) mk_st64(out[l] + 8 * i, lane[l]);
    }
    mk_erase(lane, sizeof lane);
}

/* Up to four SampleNTT polynomials at once (unused lanes absorb a copy of lane 0). */
static MK_AVX2 void poly_uniform_x4(poly **r, int n, const uint8_t *rho, const uint8_t (*xy)[2]) {
    uint8_t ext[4][34], buf[4][168 * 3];
    const uint8_t *in[4];
    uint8_t *out[4];
    __m256i st[25];
    for (int l = 0; l < 4; ++l) {
        int src = l < n ? l : 0;
        memcpy(ext[l], rho, 32);
        ext[l][32] = xy[src][0];
        ext[l][33] = xy[src][1];
        in[l] = ext[l];
    }
    keccakx4_absorb(st, 168, in, 34, 0x1F);
    for (int k = 0; k < 3; ++k) {
        for (int l = 0; l < 4; ++l) out[l] = buf[l] + 168 * k;
        keccakx4_squeezeblock(out, st, 168);
    }
    unsigned ctr[4] = {0, 0, 0, 0};
    int more = 0;
    for (int l = 0; l < n; ++l) {
        ctr[l] = rej_uniform(r[l], 0, buf[l], sizeof buf[l]);
        more |= ctr[l] < MLKEM_N;
    }
    while (more) {
        for (int l = 0; l < 4; ++l) out[l] = buf[l];
        keccakx4_squeezeblock(out, st, 168);
        more = 0;
        for (int l = 0; l < n; ++l) {
            if (ctr[l] < MLKEM_N) ctr[l] = rej_uniform(r[l], ctr[l], buf[l], 168);
            more |= ctr[l] < MLKEM_N;
        }
    }
    _mm256_zeroupper();
}

/* Up to four noise polynomials PRF_2(seed, nonce[l]) at once. */
static MK_AVX2 void poly_getnoise_x4(poly **r, int n, const uint8_t *seed, const uint8_t *nonce) {
    uint8_t ext[4][33], buf[4][136];
    const uint8_t *in[4];
    uint8_t *out[4];
    __m256i st[25];
    for (int l = 0; l < 4; ++l) {
        memcpy(ext[l], seed, 32);
        ext[l][32] = nonce[l < n ? l : 0];
        in[l] = ext[l];
        out[l] = buf[l];
    }
    keccakx4_absorb(st, 136, in, 33, 0x1F);
    keccakx4_squeezeblock(out, st, 136);
    for (int l = 0; l < n; ++l) poly_cbd2(r[l], buf[l]);
    mk_erase(ext, sizeof ext);
    mk_erase(buf, sizeof buf);
    mk_erase(st, sizeof st);
    _mm256_zeroupper();
}
#endif

/* A[i][j] = SampleNTT(rho || j || i); transposed: A^T[i][j] = SampleNTT(rho || i || j). */
static void gen_matrix(polyvec a[MLKEM_K], const uint8_t rho[32], int transposed) {
#if defined(MLKEM_AVX2)
    if (mk_use_avx2()) {
        poly *r[4];
        uint8_t xy[4][2];
        int n = 0;
        for (unsigned k = 0; k < MLKEM_K * MLKEM_K; ++k) {
            unsigned i = k / MLKEM_K, j = k % MLKEM_K;
            r[n] = &a[i].v[j];
            xy[n][0] = (uint8_t)(transposed ? i : j);
            xy[n][1] = (uint8_t)(transposed ? j : i);
            if (++n == 4 || k + 1 == MLKEM_K * MLKEM_K) {
                if (n == 1) poly_uniform(r[0], rho, xy[0][0], xy[0][1]);
                else poly_uniform_x4(r, n, rho, (const uint8_t(*)[2])xy);
                n = 0;
            }
        }
        return;
    }
#endif
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        for (unsigned j = 0; j < MLKEM_K; ++j) {
            if (transposed) {
                poly_uniform(&a[i].v[j], rho, (uint8_t)i, (uint8_t)j);
            } else {
                poly_uniform(&a[i].v[j], rho, (uint8_t)j, (uint8_t)i);
            }
        }
    }
}

/* r[k] = PRF_2(seed, nonce0 + k) for k < n. */
static void getnoise_many(poly *r[], int n, const uint8_t seed[32], uint8_t nonce0) {
#if defined(MLKEM_AVX2)
    if (mk_use_avx2()) {
        for (int k = 0; k < n; k += 4) {
            int m = n - k < 4 ? n - k : 4;
            uint8_t nonces[4];
            for (int l = 0; l < 4; ++l) nonces[l] = (uint8_t)(nonce0 + k + (l < m ? l : 0));
            poly_getnoise_x4(r + k, m, seed, nonces);
        }
        return;
    }
#endif
    for (int k = 0; k < n; ++k) poly_getnoise(r[k], seed, (uint8_t)(nonce0 + k));
}

/* ------------------------------------------------------------- K-PKE */

static void kpke_keygen(uint8_t ek[EK_BYTES], uint8_t dk_pke[POLYVECBYTES], const uint8_t d[32]) {
    uint8_t in[33], buf[64];
    memcpy(in, d, 32);
    in[32] = MLKEM_K;
    SHA3_512(buf, in, 33);
    const uint8_t *rho = buf, *sigma = buf + 32;
    polyvec a[MLKEM_K], s, e, t;
#ifdef MLKEM_PUBLIC_RHO
    MLKEM_PUBLIC_RHO(rho);
#endif
    gen_matrix(a, rho, 0);
    poly *noise[2 * MLKEM_K];
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        noise[i] = &s.v[i];
        noise[MLKEM_K + i] = &e.v[i];
    }
    getnoise_many(noise, 2 * MLKEM_K, sigma, 0);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_ntt(&s.v[i]);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_ntt(&e.v[i]);
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        polyvec_basemul_acc(&t.v[i], &a[i], &s);
        poly_tomont(&t.v[i]);
        poly_add(&t.v[i], &t.v[i], &e.v[i]);
        poly_reduce(&t.v[i]);
    }
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        poly_reduce(&s.v[i]);
        poly_tobytes(dk_pke + POLYBYTES * i, &s.v[i]);
        poly_tobytes(ek + POLYBYTES * i, &t.v[i]);
    }
    memcpy(ek + POLYVECBYTES, rho, 32);
    mk_erase(in, sizeof in);
    mk_erase(buf, sizeof buf);
    mk_erase(&s, sizeof s);
    mk_erase(&e, sizeof e);
}

/* ek's coefficients must already have passed the modulus check. */
static void kpke_encrypt(uint8_t ct[CT_BYTES], const uint8_t ek[EK_BYTES], const uint8_t m[32], const uint8_t coins[32]) {
    polyvec at[MLKEM_K], t, sp, ep, b;
    poly v, k, epp;
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_frombytes(&t.v[i], ek + POLYBYTES * i);
    gen_matrix(at, ek + POLYVECBYTES, 1);
    poly_frommsg(&k, m);
    poly *noise[2 * MLKEM_K + 1];
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        noise[i] = &sp.v[i];
        noise[MLKEM_K + i] = &ep.v[i];
    }
    noise[2 * MLKEM_K] = &epp;
    getnoise_many(noise, 2 * MLKEM_K + 1, coins, 0);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_ntt(&sp.v[i]);
    for (unsigned i = 0; i < MLKEM_K; ++i) polyvec_basemul_acc(&b.v[i], &at[i], &sp);
    polyvec_basemul_acc(&v, &t, &sp);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_invntt_tomont(&b.v[i]);
    poly_invntt_tomont(&v);
    for (unsigned i = 0; i < MLKEM_K; ++i) {
        poly_add(&b.v[i], &b.v[i], &ep.v[i]);
        poly_reduce(&b.v[i]);
    }
    poly_add(&v, &v, &epp);
    poly_add(&v, &v, &k);
    poly_reduce(&v);
    polyvec_compress(ct, &b);
    poly_compress4(ct + MLKEM_K * 320, &v);
    mk_erase(&sp, sizeof sp);
    mk_erase(&ep, sizeof ep);
    mk_erase(&b, sizeof b);
    mk_erase(&v, sizeof v);
    mk_erase(&k, sizeof k);
    mk_erase(&epp, sizeof epp);
}

static void kpke_decrypt(uint8_t m[32], const uint8_t dk_pke[POLYVECBYTES], const uint8_t ct[CT_BYTES]) {
    polyvec u, s;
    poly v, w;
    polyvec_decompress(&u, ct);
    poly_decompress4(&v, ct + MLKEM_K * 320);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_frombytes(&s.v[i], dk_pke + POLYBYTES * i);
    for (unsigned i = 0; i < MLKEM_K; ++i) poly_ntt(&u.v[i]);
    polyvec_basemul_acc(&w, &s, &u);
    poly_invntt_tomont(&w);
    poly_sub(&w, &v, &w);
    poly_reduce(&w);
    poly_tomsg(m, &w);
    mk_erase(&s, sizeof s);
    mk_erase(&w, sizeof w);
    mk_erase(&u, sizeof u);
}

/* ------------------------------------------------------------- ML-KEM */

/* FIPS 203 §7.2 modulus check: every 12-bit coefficient of ek is below q. Public data. */
static int ek_reduced(const uint8_t ek[EK_BYTES]) {
    for (unsigned i = 0; i < POLYVECBYTES / 3; ++i) {
        const uint8_t *a = ek + 3 * i;
        uint16_t t0 = (uint16_t)((a[0] | ((uint16_t)a[1] << 8)) & 0xFFF);
        uint16_t t1 = (uint16_t)(((a[1] >> 4) | ((uint16_t)a[2] << 4)) & 0xFFF);
        if (t0 >= MLKEM_Q || t1 >= MLKEM_Q) return 0;
    }
    return 1;
}

int32_t pion_crypto_accel_mlkem768_ek_reduced(const uint8_t *ek) {
    if (!ek) return 0;
    return ek_reduced(ek);
}

int32_t pion_crypto_accel_mlkem768_available(void) {
    return 1;
}

/* KeyGen_internal(d, z): ek (1184 bytes), dk = dk_pke || ek || H(ek) || z (2400 bytes).
 * Writes nothing when a pointer is NULL. */
void pion_crypto_accel_mlkem768_keygen(uint8_t *ek, uint8_t *dk, const uint8_t *d, const uint8_t *z) {
    if (!ek || !dk || !d || !z) return;
    kpke_keygen(ek, dk, d);
    memcpy(dk + POLYVECBYTES, ek, EK_BYTES);
    SHA3_256(dk + POLYVECBYTES + EK_BYTES, ek, EK_BYTES);
    memcpy(dk + POLYVECBYTES + EK_BYTES + 32, z, 32);
}

/* Encaps_internal(ek, m): ct (1088 bytes) and K (32 bytes). Returns 0 without writing when
 * ek fails the modulus check or a pointer is NULL, 1 otherwise. */
int32_t pion_crypto_accel_mlkem768_encaps(uint8_t *ct, uint8_t *ss, const uint8_t *ek, const uint8_t *m) {
    if (!ct || !ss || !ek || !m || !ek_reduced(ek)) return 0;
    uint8_t in[64], kr[64];
    memcpy(in, m, 32);
    SHA3_256(in + 32, ek, EK_BYTES);
    SHA3_512(kr, in, 64);
    kpke_encrypt(ct, ek, m, kr + 32);
    memcpy(ss, kr, 32);
    mk_erase(in, sizeof in);
    mk_erase(kr, sizeof kr);
    return 1;
}

/* Decaps_internal(dk, c): K (32 bytes), or the implicit-rejection key J(z || c) when c does not
 * re-encrypt to itself (constant-time compare and select). Returns 0 without writing when dk
 * fails the §7.3 hash check or a pointer is NULL, 1 otherwise. */
int32_t pion_crypto_accel_mlkem768_decaps(uint8_t *ss, const uint8_t *dk, const uint8_t *ct) {
    if (!ss || !dk || !ct) return 0;
    const uint8_t *dk_pke = dk, *ek = dk + POLYVECBYTES, *h = dk + POLYVECBYTES + EK_BYTES, *z = h + 32;
    uint8_t hc[32];
    SHA3_256(hc, ek, EK_BYTES);
    if (memcmp(hc, h, 32) != 0) return 0;
    uint8_t in[64], kr[64], cmp[CT_BYTES], rej_in[32 + CT_BYTES], kbar[32];
    kpke_decrypt(in, dk_pke, ct);
    memcpy(in + 32, h, 32);
    SHA3_512(kr, in, 64);
    kpke_encrypt(cmp, ek, in, kr + 32);
    memcpy(rej_in, z, 32);
    memcpy(rej_in + 32, ct, CT_BYTES);
    {
        uint64_t s[25];
        uint8_t blk[136];
        keccak_absorb(s, 136, rej_in, sizeof rej_in, 0x1F);
        keccak_squeezeblocks(blk, 1, s, 136);
        memcpy(kbar, blk, 32);
        mk_erase(s, sizeof s);
        mk_erase(blk, sizeof blk);
    }
    uint8_t diff = 0;
    for (unsigned i = 0; i < CT_BYTES; ++i) diff |= (uint8_t)(ct[i] ^ cmp[i]);
    /* mask = 0xff when the ciphertexts differ, 0 otherwise, without a branch. */
    uint8_t mask = (uint8_t)(-(int32_t)((uint32_t)(diff | (uint8_t)-diff) >> 7) & 0xff);
#if defined(__GNUC__) || defined(__clang__)
    __asm__ volatile("" : "+r"(mask));
#endif
    for (unsigned i = 0; i < 32; ++i) ss[i] = (uint8_t)(kr[i] ^ (mask & (kr[i] ^ kbar[i])));
    mk_erase(in, sizeof in);
    mk_erase(kr, sizeof kr);
    mk_erase(cmp, sizeof cmp);
    mk_erase(rej_in, sizeof rej_in);
    mk_erase(kbar, sizeof kbar);
    return 1;
}
