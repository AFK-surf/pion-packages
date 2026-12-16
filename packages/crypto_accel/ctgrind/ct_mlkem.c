/* Only the matrix seed is public inside K-PKE.KeyGen. The other half of
 * G(d || k) is the secret noise seed and must remain tainted. */
#include <stdio.h>
#include <valgrind/memcheck.h>
#define MLKEM_PUBLIC_RHO(p) VALGRIND_MAKE_MEM_DEFINED((p), 32)
#include "../native/mlkem768.c"

static int check(void) {
    uint8_t d[32] = {1}, z[32] = {2}, m[32] = {3};
    uint8_t ek[EK_BYTES], dk[DK_BYTES], ct[CT_BYTES], ss[32], got[32];
    VALGRIND_MAKE_MEM_UNDEFINED(d, sizeof d);
    VALGRIND_MAKE_MEM_UNDEFINED(z, sizeof z);
    VALGRIND_MAKE_MEM_UNDEFINED(m, sizeof m);
    pion_crypto_accel_mlkem768_keygen(ek, dk, d, z);
    VALGRIND_MAKE_MEM_DEFINED(ek, sizeof ek);
    /* Public ek and H(ek) in dk. Keep dk_pke and z secret. */
    VALGRIND_MAKE_MEM_DEFINED(dk + POLYVECBYTES, EK_BYTES + 32);
    VALGRIND_MAKE_MEM_UNDEFINED(dk, POLYVECBYTES);
    VALGRIND_MAKE_MEM_UNDEFINED(dk + DK_BYTES - 32, 32);
    if (!pion_crypto_accel_mlkem768_encaps(ct, ss, ek, m)) return 1;
    VALGRIND_MAKE_MEM_DEFINED(ct, sizeof ct);
    if (!pion_crypto_accel_mlkem768_decaps(got, dk, ct)) return 1;
    VALGRIND_MAKE_MEM_DEFINED(ss, sizeof ss);
    VALGRIND_MAKE_MEM_DEFINED(got, sizeof got);
    if (memcmp(got, ss, sizeof ss)) return 1;
    ct[0] ^= 1;
    if (!pion_crypto_accel_mlkem768_decaps(got, dk, ct)) return 1;
    VALGRIND_MAKE_MEM_DEFINED(got, sizeof got);
    return memcmp(got, ss, sizeof ss) == 0;
}

#if defined(MLKEM_AVX2)
/* Compare the complete coefficient arrays, including representatives modulo q.
 * Run outside Memcheck so this can exercise many tiles and both dispatch paths. */
static int compare_kernels(void) {
    if (!mk_use_avx2()) return 0;
    uint32_t seed = 1;
    for (int n = 0; n < 10000; ++n) {
        polyvec a, b;
        for (int i = 0; i < MLKEM_K; ++i) {
            for (int j = 0; j < MLKEM_N; ++j) {
                seed = seed * 1664525u + 1013904223u;
                a.v[i].c[j] = (int)(seed % (2 * MLKEM_Q - 1)) - (MLKEM_Q - 1);
                seed = seed * 1664525u + 1013904223u;
                b.v[i].c[j] = (int)(seed % (2 * MLKEM_Q - 1)) - (MLKEM_Q - 1);
            }
        }
        poly forward[2], inverse[2], dot[2];
        for (int mode = 0; mode < 2; ++mode) {
            mk_avx2_cached = mode;
            forward[mode] = a.v[0];
            inverse[mode] = b.v[0];
            poly_ntt(&forward[mode]);
            poly_invntt_tomont(&inverse[mode]);
            polyvec_basemul_acc(&dot[mode], &a, &b);
        }
        if (memcmp(&forward[0], &forward[1], sizeof(poly)) ||
            memcmp(&inverse[0], &inverse[1], sizeof(poly)) ||
            memcmp(&dot[0], &dot[1], sizeof(poly))) {
            fprintf(stderr, "ML-KEM-768 kernel mismatch at iteration %d\n", n);
            return 1;
        }
    }
    puts("ML-KEM-768 scalar vs AVX2: 10000 NTT, inverse and dot products identical");
    return 0;
}
#endif

int main(void) {
#if defined(MLKEM_AVX2)
    if (!RUNNING_ON_VALGRIND) return compare_kernels();
    if (mk_use_avx2()) {
        if (check()) return 1;
        puts("ML-KEM-768 AVX2: valid and implicit rejection OK");
    }
    mk_avx2_cached = 0;
#endif
    if (check()) return 1;
    puts("ML-KEM-768 scalar: valid and implicit rejection OK");
    return 0;
}
