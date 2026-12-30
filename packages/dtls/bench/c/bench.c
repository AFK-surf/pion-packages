// OpenSSL side of the packages/dtls benchmark; see pion/src/main.pion for the two workloads.
// Client and server share one process and a datagram BIO pair (OpenSSL 3.2 or newer).
#include <openssl/err.h>
#include <openssl/evp.h>
#include <openssl/ssl.h>
#include <openssl/x509.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define NEED(x) do { if (!(x)) { ERR_print_errors_fp(stderr); fprintf(stderr, "failed: %s\n", #x); exit(1); } } while (0)

typedef struct { SSL_CTX *ctx; unsigned char peer[32]; } Side;

static int verify(X509_STORE_CTX *store, void *arg) {
  unsigned char md[32];
  X509 *leaf = X509_STORE_CTX_get0_cert(store);
  return leaf && X509_digest(leaf, EVP_sha256(), md, NULL) && CRYPTO_memcmp(md, ((Side *)arg)->peer, 32) == 0;
}

static void setup(Side *s, const SSL_METHOD *method, unsigned char own[32]) {
  EVP_PKEY *key = EVP_EC_gen("P-256");
  X509 *crt = X509_new();
  NEED(key && crt && X509_set_version(crt, 2) && ASN1_INTEGER_set(X509_get_serialNumber(crt), 1));
  X509_gmtime_adj(X509_getm_notBefore(crt), 0);
  X509_gmtime_adj(X509_getm_notAfter(crt), 86400);
  X509_NAME *name = X509_NAME_new();
  NEED(name && X509_NAME_add_entry_by_txt(name, "CN", MBSTRING_ASC, (const unsigned char *)"bench", -1, -1, 0));
  NEED(X509_set_subject_name(crt, name) && X509_set_issuer_name(crt, name) && X509_set_pubkey(crt, key));
  NEED(X509_sign(crt, key, EVP_sha256()) && X509_digest(crt, EVP_sha256(), own, NULL));
  X509_NAME_free(name);
  s->ctx = SSL_CTX_new(method);
  NEED(s->ctx && SSL_CTX_use_certificate(s->ctx, crt) && SSL_CTX_use_PrivateKey(s->ctx, key));
  NEED(SSL_CTX_set_min_proto_version(s->ctx, DTLS1_2_VERSION) && SSL_CTX_set_max_proto_version(s->ctx, DTLS1_2_VERSION));
  NEED(SSL_CTX_set_cipher_list(s->ctx, "ECDHE-ECDSA-AES128-GCM-SHA256") && SSL_CTX_set1_groups_list(s->ctx, "X25519:P-256"));
  NEED(SSL_CTX_set_tlsext_use_srtp(s->ctx, "SRTP_AEAD_AES_128_GCM") == 0);
  SSL_CTX_set_verify(s->ctx, SSL_VERIFY_PEER | SSL_VERIFY_FAIL_IF_NO_PEER_CERT, NULL);
  SSL_CTX_set_cert_verify_callback(s->ctx, verify, s);
  SSL_CTX_set_session_cache_mode(s->ctx, SSL_SESS_CACHE_OFF);
  SSL_CTX_set_options(s->ctx, SSL_OP_NO_TICKET | SSL_OP_NO_QUERY_MTU);
  X509_free(crt);
  EVP_PKEY_free(key);
}

static void associate(Side *c, Side *s, SSL **client, SSL **server) {
  BIO *a, *b;
  NEED(BIO_new_bio_dgram_pair(&a, 0, &b, 0));
  NEED((*client = SSL_new(c->ctx)) && (*server = SSL_new(s->ctx)));
  SSL_set_bio(*client, a, a);
  SSL_set_bio(*server, b, b);
  SSL_set_mtu(*client, 1200);
  SSL_set_mtu(*server, 1200);
  SSL_set_connect_state(*client);
  SSL_set_accept_state(*server);
  for (int i = 0; i < 20 && !(SSL_is_init_finished(*client) && SSL_is_init_finished(*server)); i++) {
    int r = SSL_do_handshake(*client);
    NEED(r == 1 || SSL_get_error(*client, r) == SSL_ERROR_WANT_READ);
    r = SSL_do_handshake(*server);
    NEED(r == 1 || SSL_get_error(*server, r) == SSL_ERROR_WANT_READ);
  }
  NEED(SSL_is_init_finished(*client) && SSL_is_init_finished(*server));
}

int main(int argc, char **argv) {
  Side c, s;
  NEED(argc == 3);
  int n = atoi(argv[2]);
  setup(&c, DTLS_client_method(), s.peer);
  setup(&s, DTLS_server_method(), c.peer);
  SSL *client, *server;
  if (strcmp(argv[1], "hs") == 0) {
    for (int i = 0; i < n; i++) {
      unsigned char k[56], l[56];
      associate(&c, &s, &client, &server);
      const SRTP_PROTECTION_PROFILE *p = SSL_get_selected_srtp_profile(client), *q = SSL_get_selected_srtp_profile(server);
      NEED(p && q && p->id == SRTP_AEAD_AES_128_GCM && q->id == SRTP_AEAD_AES_128_GCM);
      NEED(SSL_export_keying_material(client, k, 56, "EXTRACTOR-dtls_srtp", 19, NULL, 0, 0) == 1);
      NEED(SSL_export_keying_material(server, l, 56, "EXTRACTOR-dtls_srtp", 19, NULL, 0, 0) == 1);
      NEED(memcmp(k, l, 56) == 0);
      SSL_free(client);
      SSL_free(server);
    }
    printf("handshakes %d agreed %d\n", n, n);
    return 0;
  }
  associate(&c, &s, &client, &server);
  unsigned char payload[1163], got[2048];
  for (int i = 0; i < 1163; i++) payload[i] = i & 0xFF;
  uint64_t sum = 0, bytes = 0;
  for (int i = 0; i < n; i++) {
    payload[0] = i & 0xFF, payload[1] = (i >> 8) & 0xFF, payload[2] = (i >> 16) & 0xFF;
    NEED(SSL_write(client, payload, sizeof payload) == sizeof payload);
    int r = SSL_read(server, got, sizeof got);
    NEED(r > 0);
    bytes += r;
    sum = (sum * 31 + got[0] + 256 * got[1] + 65536 * got[2] + got[r - 1]) & 0xFFFFFFFF;
  }
  printf("bytes %llu sum %llu\n", (unsigned long long)bytes, (unsigned long long)sum);
  return 0;
}
