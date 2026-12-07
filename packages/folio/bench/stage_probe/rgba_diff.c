#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

static uint8_t* read_all(const char* p, size_t* out_len) {
    FILE* f = fopen(p, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t* buf = malloc((size_t)sz);
    if (fread(buf, 1, (size_t)sz, f) != (size_t)sz) exit(2);
    fclose(f);
    *out_len = (size_t)sz;
    return buf;
}

int main(int argc, char** argv) {
    if (argc != 5) return 2;
    size_t l0 = 0, l1 = 0;
    uint8_t* a = read_all(argv[1], &l0);
    uint8_t* b = read_all(argv[2], &l1);
    uint32_t w = (uint32_t)atoi(argv[3]);
    uint32_t h = (uint32_t)atoi(argv[4]);
    size_t total_px = (size_t)w * (size_t)h;
    if (l0 != total_px * 4 || l1 != total_px * 4) return 3;
    uint64_t diff_px = 0, ch1 = 0, ch2 = 0, ch3p = 0, sum_abs = 0;
    int max_d = 0;
    int first = 0;
    uint32_t fx = 0, fy = 0;
    uint8_t nr = 0, ng = 0, nb = 0, na = 0, wr = 0, wg = 0, wb = 0, wa = 0;
    for (size_t p = 0; p < total_px; p++) {
        size_t o = p * 4;
        uint8_t r0 = a[o], g0 = a[o + 1], b0 = a[o + 2], a0 = a[o + 3];
        uint8_t r1 = b[o], g1 = b[o + 1], b1 = b[o + 2], a1 = b[o + 3];
        if (r0 != r1 || g0 != g1 || b0 != b1 || a0 != a1) {
            diff_px++;
            if (!first) {
                first = 1;
                fx = (uint32_t)(p % w);
                fy = (uint32_t)(p / w);
                nr = r0; ng = g0; nb = b0; na = a0;
                wr = r1; wg = g1; wb = b1; wa = a1;
            }
            int ds[4] = {
                abs((int)r0 - (int)r1),
                abs((int)g0 - (int)g1),
                abs((int)b0 - (int)b1),
                abs((int)a0 - (int)a1),
            };
            for (int k = 0; k < 4; k++) {
                int d = ds[k];
                if (d) {
                    sum_abs += (uint64_t)d;
                    if (d > max_d) max_d = d;
                    if (d == 1) ch1++;
                    else if (d == 2) ch2++;
                    else ch3p++;
                }
            }
        }
    }
    double pct = total_px ? (100.0 * (double)diff_px / (double)total_px) : 0.0;
    uint64_t ch_tot = ch1 + ch2 + ch3p;
    double mean_nz = ch_tot ? ((double)sum_abs / (double)ch_tot) : 0.0;
    printf("%zu\t%llu\t%.6f\t%d\t%llu\t%llu\t%llu\t%.3f\t(%u,%u)\t(%u,%u,%u,%u)\t(%u,%u,%u,%u)\n",
           total_px, (unsigned long long)diff_px, pct, max_d,
           (unsigned long long)ch1, (unsigned long long)ch2, (unsigned long long)ch3p,
           mean_nz, fx, fy, nr, ng, nb, na, wr, wg, wb, wa);
    free(a);
    free(b);
    return 0;
}
