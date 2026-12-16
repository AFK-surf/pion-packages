/*
 * Reference C oracle wrapping QuickJS libregexp (lre_compile / lre_exec)
 * for offline differential testing of packages/ecma_regex.
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libregexp.h"

bool lre_check_stack_overflow(void *opaque, size_t alloca_size) {
    (void)opaque;
    (void)alloca_size;
    return false;
}

int lre_check_timeout(void *opaque) {
    (void)opaque;
    return 0;
}

void *lre_realloc(void *opaque, void *ptr, size_t size) {
    (void)opaque;
    if (size == 0) {
        free(ptr);
        return NULL;
    }
    return realloc(ptr, size);
}

static int hex_val(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static int decode_hex(const char *hex, uint8_t *out, int max_out) {
    int n = 0;
    while (hex[0] && hex[1] && n < max_out) {
        int h0 = hex_val(hex[0]);
        int h1 = hex_val(hex[1]);
        if (h0 < 0 || h1 < 0) break;
        out[n++] = (uint8_t)((h0 << 4) | h1);
        hex += 2;
    }
    out[n] = '\0';
    return n;
}

static int decode_u16_list(const char *s, uint16_t *out, int max_out) {
    if (!s[0]) return 0;
    int n = 0;
    const char *p = s;
    while (*p && n < max_out) {
        unsigned int v = 0;
        while (*p && *p != ',') {
            int h = hex_val(*p++);
            if (h >= 0) v = (v << 4) | (unsigned int)h;
        }
        out[n++] = (uint16_t)v;
        if (*p == ',') p++;
    }
    return n;
}

static int parse_flags(const char *fl) {
    int bits = 0;
    for (; *fl; fl++) {
        switch (*fl) {
        case 'g': bits |= LRE_FLAG_GLOBAL; break;
        case 'i': bits |= LRE_FLAG_IGNORECASE; break;
        case 'm': bits |= LRE_FLAG_MULTILINE; break;
        case 's': bits |= LRE_FLAG_DOTALL; break;
        case 'u': bits |= LRE_FLAG_UNICODE; break;
        case 'y': bits |= LRE_FLAG_STICKY; break;
        case 'd': bits |= LRE_FLAG_INDICES; break;
        case 'v': bits |= LRE_FLAG_UNICODE_SETS; break;
        default: break;
        }
    }
    return bits;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <cases.tsv>\n", argv[0]);
        return 1;
    }
    FILE *f = fopen(argv[1], "r");
    if (!f) {
        perror("fopen");
        return 1;
    }
    static char line[65536];
    static uint8_t pat_buf[16384];
    static uint8_t inp_latin1[16384];
    static uint16_t inp_u16[16384];

    while (fgets(line, sizeof(line), f)) {
        size_t len = strlen(line);
        while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r')) {
            line[--len] = '\0';
        }
        if (len == 0) continue;

        char *t1 = strchr(line, '\t');
        if (!t1) continue;
        *t1++ = '\0';
        char *t2 = strchr(t1, '\t');
        if (!t2) continue;
        *t2++ = '\0';
        char *t3 = strchr(t2, '\t');
        if (!t3) continue;
        *t3++ = '\0';
        char *t4 = strchr(t3, '\t');
        if (!t4) continue;
        *t4++ = '\0';

        int mode = atoi(line);
        int flags = parse_flags(t1);
        int start_idx = atoi(t2);
        int pat_len = decode_hex(t3, pat_buf, sizeof(pat_buf) - 1);

        int bc_len = 0;
        char err_msg[128];
        err_msg[0] = '\0';
        uint8_t *bc = lre_compile(&bc_len, err_msg, sizeof(err_msg),
                                  (const char *)pat_buf, (size_t)pat_len, flags, NULL);
        if (!bc) {
            puts("ERR");
            continue;
        }
        int alloc_cnt = lre_get_alloc_count(bc);
        uint8_t **capture = (uint8_t **)calloc((size_t)alloc_cnt, sizeof(uint8_t *));
        int ret;
        const uint8_t *base_ptr;
        int shift;
        if (mode == 0) {
            int clen = decode_hex(t4, inp_latin1, sizeof(inp_latin1) - 1);
            base_ptr = inp_latin1;
            shift = 0;
            ret = lre_exec(capture, bc, inp_latin1, start_idx, clen, 0, NULL);
        } else {
            int clen = decode_u16_list(t4, inp_u16, 16384);
            base_ptr = (const uint8_t *)inp_u16;
            shift = 1;
            ret = lre_exec(capture, bc, base_ptr, start_idx, clen, 1, NULL);
        }
        if (ret == 1) {
            int cap_cnt = lre_get_capture_count(bc);
            printf("MATCH ");
            for (int i = 0; i < cap_cnt; i++) {
                if (i > 0) putchar(',');
                int s0 = capture[2 * i] ? (int)((capture[2 * i] - base_ptr) >> shift) : -1;
                int e0 = capture[2 * i + 1] ? (int)((capture[2 * i + 1] - base_ptr) >> shift) : -1;
                printf("%d:%d", s0, e0);
            }
            putchar('\n');
        } else if (ret == 0) {
            puts("NONE");
        } else {
            printf("EXEC_ERR %d\n", ret);
        }
        free(capture);
        free(bc);
    }
    fclose(f);
    return 0;
}
