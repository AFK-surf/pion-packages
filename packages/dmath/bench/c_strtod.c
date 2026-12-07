#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int64_t double_to_bits(double d) {
    int64_t b;
    memcpy(&b, &d, sizeof(b));
    return b;
}

int main(void) {
    const char *inputs[] = {
        "0.0", "-0.0", "1.0", "-1.0", "3.141592653589793", "2.718281828459045",
        "1e-10", "1e10", "1.7976931348623157e308", "2.2250738585072014e-308",
        "5e-324", "123456.789012345", "-987654321.123456", "0.000000123456789",
        "9007199254740992.0", "0.1", "0.2", "0.3", "42.5", "1.2345678901234567e-50",
    };
    const int n = (int)(sizeof(inputs) / sizeof(inputs[0]));
    const int rounds = 2500;
    volatile int64_t sink = 0;
    int64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < n; i++) {
            char *end = NULL;
            double v = strtod(inputs[i], &end);
            acc ^= double_to_bits(v);
        }
    }
    sink = acc;
    printf("ops=%d xor=%lld\n", rounds * n, (long long)sink);
    return 0;
}
