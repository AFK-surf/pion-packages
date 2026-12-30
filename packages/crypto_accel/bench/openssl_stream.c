/* OpenSSL reference for `stream_bench sha <impl> <chunk>`: the same 1 MiB buffer hashed 256
 * times in `chunk`-byte EVP_DigestUpdate calls, the digest printed as lower-case hex.
 * cc -O2 -o openssl_stream openssl_stream.c -lcrypto */
#include <openssl/evp.h>
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    const size_t n = 1048576;
    size_t chunk = argc == 2 ? (size_t)atoi(argv[1]) : 0;
    if (chunk == 0) return 2;
    unsigned char *buf = malloc(n), md[32];
    if (!buf) return 1;
    for (size_t i = 0; i < n; ++i) buf[i] = (unsigned char)((i * 131 + (i >> 9)) & 255);
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    if (!ctx || !EVP_DigestInit_ex(ctx, EVP_sha256(), NULL)) return 1;
    for (int r = 0; r < 256; ++r) {
        for (size_t off = 0; off < n; off += chunk) {
            if (!EVP_DigestUpdate(ctx, buf + off, off + chunk <= n ? chunk : n - off)) return 1;
        }
    }
    if (!EVP_DigestFinal_ex(ctx, md, NULL)) return 1;
    for (int i = 0; i < 32; ++i) printf("%02x", md[i]);
    printf("\n");
    EVP_MD_CTX_free(ctx);
    free(buf);
    return 0;
}
