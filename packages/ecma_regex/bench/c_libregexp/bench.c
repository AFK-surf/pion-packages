/*
 * Head-to-head C benchmark using QuickJS libregexp (-O2) for packages/ecma_regex.
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libregexp.h"

bool lre_check_stack_overflow(void *opaque, size_t alloca_size) {
    (void)opaque; (void)alloca_size; return false;
}
int lre_check_timeout(void *opaque) {
    (void)opaque; return 0;
}
void *lre_realloc(void *opaque, void *ptr, size_t size) {
    (void)opaque;
    if (size == 0) { free(ptr); return NULL; }
    return realloc(ptr, size);
}

static uint8_t *read_file(const char *path, size_t *out_len) {
    FILE *f = fopen(path, "rb");
    if (!f) { perror("fopen"); exit(1); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *buf = (uint8_t *)malloc((size_t)sz + 1);
    if (!buf) exit(1);
    size_t n = fread(buf, 1, (size_t)sz, f);
    buf[n] = '\0';
    fclose(f);
    *out_len = n;
    return buf;
}

static uint16_t *utf8_to_u16(const uint8_t *s, size_t n, int *out_u16_len) {
    uint16_t *out = (uint16_t *)malloc((n + 1) * sizeof(uint16_t));
    int len = 0;
    size_t i = 0;
    while (i < n) {
        uint8_t b0 = s[i];
        uint32_t cp;
        if (b0 < 0x80) {
            cp = b0; i += 1;
        } else if ((b0 & 0xE0) == 0xC0 && i + 1 < n) {
            cp = ((b0 & 0x1F) << 6) | (s[i + 1] & 0x3F); i += 2;
        } else if ((b0 & 0xF0) == 0xE0 && i + 2 < n) {
            cp = ((b0 & 0x0F) << 12) | ((s[i + 1] & 0x3F) << 6) | (s[i + 2] & 0x3F); i += 3;
        } else if ((b0 & 0xF8) == 0xF0 && i + 3 < n) {
            cp = ((b0 & 0x07) << 18) | ((s[i + 1] & 0x3F) << 12) | ((s[i + 2] & 0x3F) << 6) | (s[i + 3] & 0x3F); i += 4;
        } else {
            cp = 0xFFFD; i += 1;
        }
        if (cp <= 0xFFFF) {
            out[len++] = (uint16_t)cp;
        } else {
            uint32_t v = cp - 0x10000;
            out[len++] = (uint16_t)(0xD800 + (v >> 10));
            out[len++] = (uint16_t)(0xDC00 + (v & 0x3FF));
        }
    }
    *out_u16_len = len;
    return out;
}

int main(int argc, char **argv) {
    if (argc < 4) {
        fprintf(stderr, "usage: %s <mode> <data_file> <iters>\n", argv[0]);
        return 1;
    }
    const char *mode = argv[1];
    const char *data_file = argv[2];
    int iters = atoi(argv[3]);

    const char *pat = NULL;
    int flags = 0;
    int use_u16 = 0;
    if (strcmp(mode, "lookaround") == 0) {
        pat = "(?<=\\[)(?<level>INFO|WARN|ERROR)(?=\\])\\]\\s+(?<mod>[a-z0-9_-]+):\\s+req=(?<req>[0-9a-f]{8})(?=\\s|$)";
        flags = 0;
        use_u16 = 0;
    } else if (strcmp(mode, "backref") == 0) {
        pat = "<([a-z][a-z0-9]*)>(.*?)</\\1>";
        flags = LRE_FLAG_IGNORECASE;
        use_u16 = 0;
    } else if (strcmp(mode, "unicode") == 0) {
        pat = "\\p{Script=Han}+|\\p{Script=Greek}+|\\b[a-z]{4,}\\b";
        flags = LRE_FLAG_IGNORECASE | LRE_FLAG_UNICODE;
        use_u16 = 1;
    } else {
        fprintf(stderr, "unknown mode: %s\n", mode);
        return 1;
    }

    size_t data_len = 0;
    uint8_t *data = read_file(data_file, &data_len);

    int bc_len = 0;
    char err_msg[128];
    uint8_t *bc = lre_compile(&bc_len, err_msg, sizeof(err_msg), pat, strlen(pat), flags, NULL);
    if (!bc) {
        fprintf(stderr, "compile error: %s\n", err_msg);
        return 1;
    }

    int alloc_cnt = lre_get_alloc_count(bc);
    uint8_t **capture = (uint8_t **)calloc((size_t)alloc_cnt, sizeof(uint8_t *));
    uint16_t *u16_buf = NULL;
    int clen = (int)data_len;
    const uint8_t *cbuf = data;
    int cbuf_type = 0;
    int shift = 0;
    if (use_u16) {
        u16_buf = utf8_to_u16(data, data_len, &clen);
        cbuf = (const uint8_t *)u16_buf;
        cbuf_type = 1;
        shift = 1;
    }

    int64_t total_matches = 0;
    int64_t checksum = 0;
    for (int it = 0; it < iters; it++) {
        int pos = 0;
        while (pos <= clen) {
            int ret = lre_exec(capture, bc, cbuf, pos, clen, cbuf_type, NULL);
            if (ret < 0) {
                fprintf(stderr, "exec error: %d\n", ret);
                return 2;
            }
            if (ret != 1) break;
            int s0 = (int)((capture[0] - cbuf) >> shift);
            int e0 = (int)((capture[1] - cbuf) >> shift);
            total_matches++;
            checksum = (checksum * 131 + s0 + e0 * 7) % 1000000007;
            if (s0 == e0) {
                if (e0 >= clen) break;
                pos = e0 + 1;
            } else {
                pos = e0;
            }
        }
    }

    if (total_matches <= 0) {
        fprintf(stderr, "benchmark error: expected >0 matches for mode=%s\n", mode);
        return 3;
    }

    printf("mode=%s\n", mode);
    printf("iters=%d\n", iters);
    printf("matches=%lld\n", (long long)total_matches);
    printf("checksum=%lld\n", (long long)checksum);

    free(capture);
    free(bc);
    free(u16_buf);
    free(data);
    return 0;
}
