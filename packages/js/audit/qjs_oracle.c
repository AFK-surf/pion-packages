/*
 * Native QuickJS-ng differential oracle for packages/js.
 * Reads hex-encoded JS expressions/scripts (one per line) and prints canonical
 * OK\t<val> or ERR\t<ErrorName> lines matching packages/js/audit/pion_runner.
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "quickjs.h"

static int hex_val(int c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static char *decode_hex(const char *hex, size_t hex_len, size_t *out_len) {
    size_t n = hex_len / 2;
    char *buf = (char *)malloc(n + 1);
    if (!buf) exit(1);
    for (size_t i = 0; i < n; i++) {
        int hi = hex_val((unsigned char)hex[i * 2]);
        int lo = hex_val((unsigned char)hex[i * 2 + 1]);
        buf[i] = (char)((hi << 4) | lo);
    }
    buf[n] = '\0';
    *out_len = n;
    return buf;
}

static void print_val(JSContext *ctx, JSValue v) {
    if (JS_IsUndefined(v)) {
        printf("OK\tU\n");
    } else if (JS_IsNull(v)) {
        printf("OK\tN\n");
    } else if (JS_IsBool(v)) {
        printf("OK\tB:%s\n", JS_ToBool(ctx, v) ? "true" : "false");
    } else if (JS_IsNumber(v)) {
        double d = 0.0;
        JS_ToFloat64(ctx, &d, v);
        if (isnan(d)) {
            printf("OK\tD:NaN\n");
        } else if (isinf(d)) {
            printf("OK\tD:%sInfinity\n", d < 0 ? "-" : "");
        } else if (d == 0.0) {
            printf("OK\tD:0\n");
        } else {
            const char *s = JS_ToCString(ctx, v);
            printf("OK\tD:%s\n", s ? s : "0");
            if (s) JS_FreeCString(ctx, s);
        }
    } else if (JS_IsString(v)) {
        const char *s = JS_ToCString(ctx, v);
        printf("OK\tS:%s\n", s ? s : "");
        if (s) JS_FreeCString(ctx, s);
    } else {
        JSValue jv = JS_JSONStringify(ctx, v, JS_UNDEFINED, JS_UNDEFINED);
        if (!JS_IsException(jv) && JS_IsString(jv)) {
            const char *s = JS_ToCString(ctx, jv);
            printf("OK\tJ:%s\n", s ? s : "null");
            if (s) JS_FreeCString(ctx, s);
        } else {
            printf("OK\tJ:null\n");
        }
        JS_FreeValue(ctx, jv);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <cases.tsv>\n", argv[0]);
        return 1;
    }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror("fopen"); return 1; }

    JSRuntime *rt = JS_NewRuntime();
    JS_SetMemoryLimit(rt, 64 * 1024 * 1024);
    JS_SetMaxStackSize(rt, 2 * 1024 * 1024);

    char *line = NULL;
    size_t cap = 0;
    ssize_t len;
    while ((len = getline(&line, &cap, f)) != -1) {
        while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r')) len--;
        if (len == 0) continue;
        size_t code_len = 0;
        char *code = decode_hex(line, (size_t)len, &code_len);

        JSContext *ctx = JS_NewContext(rt);
        JSValue res = JS_Eval(ctx, code, code_len, "<diff>", JS_EVAL_TYPE_GLOBAL);
        if (JS_IsException(res)) {
            JSValue exc = JS_GetException(ctx);
            JSValue name_v = JS_GetPropertyStr(ctx, exc, "name");
            const char *name = JS_IsString(name_v) ? JS_ToCString(ctx, name_v) : NULL;
            if (name && (strcmp(name, "SyntaxError") == 0 ||
                         strcmp(name, "TypeError") == 0 ||
                         strcmp(name, "ReferenceError") == 0 ||
                         strcmp(name, "RangeError") == 0 ||
                         strcmp(name, "URIError") == 0)) {
                printf("ERR\t%s\n", name);
            } else {
                printf("ERR\tError\n");
            }
            if (name) JS_FreeCString(ctx, name);
            JS_FreeValue(ctx, name_v);
            JS_FreeValue(ctx, exc);
        } else {
            print_val(ctx, res);
            JS_FreeValue(ctx, res);
        }
        JS_FreeContext(ctx);
        free(code);
    }
    free(line);
    JS_FreeRuntime(rt);
    fclose(f);
    return 0;
}
