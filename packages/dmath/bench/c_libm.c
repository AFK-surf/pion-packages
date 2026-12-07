#include <math.h>
#include <stdint.h>
#include <stdio.h>

int main(void) {
    const int n = 1000000;
    double sum = 0.0;
    for (int i = 0; i < n; i++) {
        double x = 0.000002 * (double)(i + 1);
        double a = sin(x);
        double b = cos(x);
        double c = exp(x * 0.5);
        double d = log(x + 1.0);
        double e = pow(x + 1.0, 1.5);
        sum += a + b + c + d + e;
    }
    long long q = (long long)llround(sum * 1000.0);
    printf("ops=%d sum_milli=%lld\n", n * 5, q);
    return 0;
}
