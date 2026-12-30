/* The usrsctp (Firefox) end of the interoperability check, driven like ../pion over stdin and stdout by ../dcsctp:
 *
 *   new <client> <interleaving>    send <now> <stream> <ppid> <unordered> <retransmits> x<hex>
 *   connect <now>                  reset <now> <stream>
 *   packet <now> <hex>             shutdown <now>
 *   time <now>
 *
 * Answers: tx, connected, message <stream> <ppid> x<hex>, incoming-reset, reset-done, closed, failed, next <now>. */
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <usrsctp.h>

#ifndef SCTP_INTERLEAVING_SUPPORTED
#define SCTP_INTERLEAVING_SUPPORTED 0x00001206 /* not in usrsctp.h */
#endif
#define LINE (1 << 20)
#define TICK 10

static struct socket *sock, *listener;
static long now;
static int self_address, interleaving, up, waiting_reset = -1;
static struct { unsigned char *data; size_t len; } partial[16];

/* usrsctp reads the time here, instead of from libc: its round trips and timeouts must follow the harness's clock. */
int gettimeofday(struct timeval *tv, void *zone) {
    (void)zone;
    tv->tv_sec = 1000000 + now / 1000;
    tv->tv_usec = now % 1000 * 1000;
    return 0;
}

static void die(const char *what) { printf("failed %s %s\nnext -1\n", what, strerror(errno)); exit(1); }

static void put_hex(const unsigned char *data, size_t len) {
    static const char digits[] = "0123456789abcdef";
    for (size_t i = 0; i < len; i++) { putchar(digits[data[i] >> 4]); putchar(digits[data[i] & 15]); }
    putchar('\n');
}

static size_t get_hex(const char *s, unsigned char *out) {
    size_t n = 0;
    for (; s[0] > ' ' && s[1] > ' '; s += 2)
        out[n++] = (unsigned char)(((s[0] < 58 ? s[0] - 48 : s[0] - 87) << 4) | (s[1] < 58 ? s[1] - 48 : s[1] - 87));
    return n;
}

static int output(void *addr, void *data, size_t len, uint8_t tos, uint8_t df) {
    (void)addr, (void)tos, (void)df;
    printf("tx ");
    put_hex(data, len);
    return 0;
}

static void connected(void) {
    if (!up) printf("connected\n");
    up = 1;
}

static void notification(const union sctp_notification *n) {
    if (n->sn_header.sn_type == SCTP_ASSOC_CHANGE) {
        switch (n->sn_assoc_change.sac_state) {
        case SCTP_COMM_UP: connected(); break;
        case SCTP_SHUTDOWN_COMP: printf("closed\n"); break;
        default: printf("failed association change %d\n", n->sn_assoc_change.sac_state);
        }
    } else if (n->sn_header.sn_type == SCTP_STREAM_RESET_EVENT) {
        const struct sctp_stream_reset_event *e = &n->sn_strreset_event;
        size_t count = (e->strreset_length - sizeof *e) / sizeof(uint16_t);
        for (size_t i = 0; i < count; i++)
            printf("%s %d\n", e->strreset_flags & (SCTP_STREAM_RESET_DENIED | SCTP_STREAM_RESET_FAILED) ? "failed reset"
                : e->strreset_flags & SCTP_STREAM_RESET_INCOMING_SSN ? "incoming-reset" : "reset-done", e->strreset_stream_list[i]);
    }
}

static int receive(struct socket *so, union sctp_sockstore addr, void *data, size_t len, struct sctp_rcvinfo info,
                   int flags, void *arg) {
    (void)so, (void)addr, (void)arg;
    if (!data) return 1;
    if (flags & MSG_NOTIFICATION) {
        notification(data);
    } else {
        int sid = info.rcv_sid & 15;
        partial[sid].data = realloc(partial[sid].data, partial[sid].len + len);
        memcpy(partial[sid].data + partial[sid].len, data, len);
        partial[sid].len += len;
        if (flags & MSG_EOR) {
            printf("message %d %u x", info.rcv_sid, ntohl(info.rcv_ppid));
            put_hex(partial[sid].data, partial[sid].len);
            partial[sid].len = 0;
        }
    }
    free(data);
    return 1;
}

static void option(struct socket *s, int name, const void *value, socklen_t len, const char *what) {
    if (usrsctp_setsockopt(s, IPPROTO_SCTP, name, value, len) < 0) die(what);
}

static struct sockaddr_conn address(void) {
    struct sockaddr_conn a = {0};
    a.sconn_family = AF_CONN;
    a.sconn_port = htons(5000);
    a.sconn_addr = &self_address;
    return a;
}

static struct socket *endpoint(void) {
    struct socket *s = usrsctp_socket(AF_CONN, SOCK_STREAM, IPPROTO_SCTP, receive, NULL, 0, NULL);
    if (!s) die("socket");
    usrsctp_set_non_blocking(s, 1);
    int one = 1, two = 2;
    option(s, SCTP_NODELAY, &one, sizeof one, "nodelay");
    struct sctp_assoc_value value = {SCTP_ALL_ASSOC, SCTP_ENABLE_RESET_STREAM_REQ};
    option(s, SCTP_ENABLE_STREAM_RESET, &value, sizeof value, "stream reset");
    uint16_t types[] = {SCTP_ASSOC_CHANGE, SCTP_STREAM_RESET_EVENT};
    for (int i = 0; i < 2; i++) {
        struct sctp_event e = {SCTP_ALL_ASSOC, types[i], 1};
        option(s, SCTP_EVENT, &e, sizeof e, "event");
    }
    struct sctp_initmsg init = {1024, 65535, 0, 0};
    option(s, SCTP_INITMSG, &init, sizeof init, "initmsg");
    struct sctp_paddrparams path = {0};
    path.spp_address.ss_family = AF_CONN;
    path.spp_flags = SPP_PMTUD_DISABLE;
    path.spp_pathmtu = 1191;
    option(s, SCTP_PEER_ADDR_PARAMS, &path, sizeof path, "path");
    if (interleaving) {
        option(s, SCTP_FRAGMENT_INTERLEAVE, &two, sizeof two, "fragment interleave");
        value.assoc_value = 1;
        option(s, SCTP_INTERLEAVING_SUPPORTED, &value, sizeof value, "interleaving");
    }
    struct sockaddr_conn a = address();
    if (usrsctp_bind(s, (struct sockaddr *)&a, sizeof a) < 0) die("bind");
    return s;
}

static void reset(void) {
    if (waiting_reset < 0) return;
    char room[sizeof(struct sctp_reset_streams) + sizeof(uint16_t)] = {0};
    struct sctp_reset_streams *r = (struct sctp_reset_streams *)room;
    r->srs_assoc_id = SCTP_ALL_ASSOC;
    r->srs_flags = SCTP_STREAM_RESET_OUTGOING;
    r->srs_number_streams = 1;
    r->srs_stream_list[0] = (uint16_t)waiting_reset;
    if (usrsctp_setsockopt(sock, IPPROTO_SCTP, SCTP_RESET_STREAMS, r, sizeof room) == 0) waiting_reset = -1;
    else if (errno != EALREADY && errno != EINPROGRESS && errno != EAGAIN) die("reset");
}

int main(void) {
    static char line[LINE];
    static unsigned char data[LINE];
    usrsctp_init_nothreads(0, output, NULL);
    usrsctp_sysctl_set_sctp_ecn_enable(0);
    usrsctp_sysctl_set_sctp_sendspace(1 << 22);
    usrsctp_sysctl_set_sctp_recvspace(1 << 21);
    usrsctp_register_address(&self_address);
    while (fgets(line, sizeof line, stdin)) {
        char what[16];
        long at;
        int skip = 0;
        if (sscanf(line, "new %*d %d", &interleaving) == 1) continue;
        if (sscanf(line, "%15s %ld %n", what, &at, &skip) < 2) die("command");
        const char *rest = line + skip;
        long elapsed = at - now;
        now = at;
        if (elapsed > 0) usrsctp_handle_timers((uint32_t)elapsed);
        if (!strcmp(what, "connect")) {
            sock = endpoint();
            struct sockaddr_conn a = address();
            if (usrsctp_connect(sock, (struct sockaddr *)&a, sizeof a) < 0 && errno != EINPROGRESS) die("connect");
        } else if (!strcmp(what, "packet")) {
            if (!sock && !listener) {
                listener = endpoint();
                if (usrsctp_listen(listener, 1) < 0) die("listen");
            }
            usrsctp_conninput(&self_address, data, get_hex(rest, data), 0);
            if (!sock && (sock = usrsctp_accept(listener, NULL, NULL))) {
                usrsctp_set_non_blocking(sock, 1);
                connected();
            }
        } else if (!strcmp(what, "send")) {
            unsigned stream, ppid, unordered;
            int retransmits;
            if (sscanf(rest, "%u %u %u %d x%n", &stream, &ppid, &unordered, &retransmits, &skip) < 4) die("send command");
            struct sctp_sendv_spa spa = {0};
            spa.sendv_flags = SCTP_SEND_SNDINFO_VALID;
            spa.sendv_sndinfo.snd_sid = (uint16_t)stream;
            spa.sendv_sndinfo.snd_ppid = htonl(ppid);
            spa.sendv_sndinfo.snd_flags = SCTP_EOR | (unordered ? SCTP_UNORDERED : 0);
            if (retransmits >= 0) {
                spa.sendv_flags |= SCTP_SEND_PRINFO_VALID;
                spa.sendv_prinfo.pr_policy = SCTP_PR_SCTP_RTX;
                spa.sendv_prinfo.pr_value = (uint32_t)retransmits;
            }
            size_t len = get_hex(rest + skip, data);
            if (usrsctp_sendv(sock, data, len, NULL, 0, &spa, sizeof spa, SCTP_SENDV_SPA, 0) != (ssize_t)len) die("sendv");
        } else if (!strcmp(what, "reset")) {
            waiting_reset = atoi(rest);
        } else if (!strcmp(what, "shutdown")) {
            usrsctp_shutdown(sock, SHUT_WR);
        }
        reset();
        printf("next %ld\n", now + TICK);
        fflush(stdout);
    }
    return 0;
}
