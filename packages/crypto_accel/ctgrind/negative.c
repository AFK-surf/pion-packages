/* Negative self-test for ctgrind/run.sh: each case is a deliberate constant-time violation on a
 * secret byte, and memcheck must report it (run.sh requires a non-zero exit with
 * --error-exitcode=1 for every case). A case that passes means the checker went blind (memcheck
 * not active, the client requests compiled out, or the optimizer erased the dependency), and
 * the 0-error result of ctgrind.c would prove nothing. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <valgrind/memcheck.h>

/* Lookup table in the style of a byte-indexed S-box. */
static volatile uint8_t table[256];
static volatile int sink;

__attribute__((noinline)) static int secret_branch(const uint8_t *k) {
    if (k[0] & 1) sink = sink + 3; /* branch on a secret bit */
    else sink = sink * 5 + 1;
    return sink;
}

__attribute__((noinline)) static int secret_index(const uint8_t *k) {
    return table[k[0]]; /* address depends on a secret byte */
}

__attribute__((noinline)) static int secret_early_exit(const uint8_t *a, const uint8_t *b, size_t n) {
    for (size_t i = 0; i < n; ++i) {
        if (a[i] != b[i]) return 0; /* early exit on the first differing secret byte */
    }
    return 1;
}

int main(int argc, char **argv) {
    if (!RUNNING_ON_VALGRIND) {
        fprintf(stderr, "negative: not running under Valgrind\n");
        return 2;
    }
    if (argc != 2) return 2;
    uint8_t key[16];
    for (int i = 0; i < 16; ++i) key[i] = (uint8_t)(i * 37 + 11);
    uint8_t tag[16];
    memcpy(tag, key, 16);
    tag[15] ^= 1;
    VALGRIND_MAKE_MEM_UNDEFINED(key, sizeof key);
    int r;
    if (strcmp(argv[1], "branch") == 0) r = secret_branch(key);
    else if (strcmp(argv[1], "index") == 0) r = secret_index(key);
    else if (strcmp(argv[1], "early_exit") == 0) r = secret_early_exit(key, tag, 16);
    else return 2;
    VALGRIND_MAKE_MEM_DEFINED(&r, sizeof r);
    printf("negative %s: %d\n", argv[1], r);
    return 0;
}
