/*
 * Head-to-head C benchmark using QuickJS-ng (-O2) for packages/js.
 */
#include <stdio.h>
#include <stdlib.h>
#include "quickjs.h"

static char *read_file(const char *path, size_t *out_len) {
    FILE *f = fopen(path, "rb");
    if (!f) { perror("fopen"); exit(1); }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = (char *)malloc((size_t)sz + 1);
    if (!buf) exit(1);
    size_t n = fread(buf, 1, (size_t)sz, f);
    buf[n] = '\0';
    fclose(f);
    *out_len = n;
    return buf;
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <script.js>\n", argv[0]);
        return 1;
    }
    size_t len = 0;
    char *code = read_file(argv[1], &len);

    JSRuntime *rt = JS_NewRuntime();
    JS_SetMemoryLimit(rt, 64 * 1024 * 1024);
    JSContext *ctx = JS_NewContext(rt);

    JSValue res = JS_Eval(ctx, code, len, argv[1], JS_EVAL_TYPE_GLOBAL);
    if (JS_IsException(res)) {
        JSValue exc = JS_GetException(ctx);
        const char *s = JS_ToCString(ctx, exc);
        fprintf(stderr, "js error: %s\n", s ? s : "unknown");
        if (s) JS_FreeCString(ctx, s);
        JS_FreeValue(ctx, exc);
        JS_FreeContext(ctx);
        JS_FreeRuntime(rt);
        free(code);
        return 2;
    }
    const char *out = JS_ToCString(ctx, res);
    if (!out || out[0] == '\0') {
        fprintf(stderr, "error: empty benchmark output\n");
        if (out) JS_FreeCString(ctx, out);
        JS_FreeValue(ctx, res);
        JS_FreeContext(ctx);
        JS_FreeRuntime(rt);
        free(code);
        return 3;
    }
    printf("%s\n", out);
    JS_FreeCString(ctx, out);
    JS_FreeValue(ctx, res);
    JS_FreeContext(ctx);
    JS_FreeRuntime(rt);
    free(code);
    return 0;
}
