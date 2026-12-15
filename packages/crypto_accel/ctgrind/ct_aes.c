/* AES-GCM kernels for the ctgrind harness: includes native/aes_gcm.c unchanged so the harness can
 * pin the 128-bit / 256-bit (VAES) dispatch, and declassifies exactly one value, the 16-bit lane
 * mask of the tag comparison in vec_equal: whether a tag verifies is public, the comparison that
 * produces the mask (PCMPEQB + PMOVMSKB) must still run without secret branches or addresses. */
#include <emmintrin.h>
#include <valgrind/memcheck.h>

static inline __attribute__((unused)) int ctg_movemask_declassified(__m128i v) {
    int m = _mm_movemask_epi8(v);
    VALGRIND_MAKE_MEM_DEFINED(&m, sizeof m);
    return m;
}
/* CTG_KEEP_TAG_SECRET builds the positive control of run.sh: without the declassification the
 * tag verdict branch must be reported, proving key taint flows through AES-NI and PCLMULQDQ. */
#if !defined(CTG_KEEP_TAG_SECRET)
#define _mm_movemask_epi8(v) ctg_movemask_declassified(v)
#endif

#include "../native/aes_gcm.c"

#if !defined(CTG_KEEP_TAG_SECRET)
#undef _mm_movemask_epi8
#endif

int ctg_aes_wide_supported(void) {
#if defined(HAVE_WIDE)
    return cpu_has_wide();
#else
    return 0;
#endif
}

void ctg_aes_force_wide(int on) {
#if defined(HAVE_WIDE)
    FEATURE_STORE(wide_cached, on ? 1 : 0);
#else
    (void)on;
#endif
}
