/* Curve25519 kernels for the ctgrind harness: includes native/curve25519.c unchanged so the
 * harness can pin the radix-2^64 MULX/ADX (fe64) or radix-2^51 (fe51) field arithmetic. */
#include "../native/curve25519.c"

int ctg_curve_fe64_supported(void) {
#if defined(HAVE_FE64)
    return cpu_has_fe64();
#else
    return 0;
#endif
}

void ctg_curve_force_fe64(int on) {
#if defined(HAVE_FE64)
    FE64_STORE(on ? 1 : 0);
#else
    (void)on;
#endif
}
