/*
 * SQLite RIIP M0: 10 Core Hot-Loop Microbenchmarks (C -O2 reference)
 *
 * Usage: sqlite_hotloops <bench_name> [rounds_override]
 * Outputs deterministic "<bench_name> <ops> <hex_checksum>" on stdout for
 * mandatory SHA-256 parity verification against the Pion (QBE) implementation.
 */

#include <inttypes.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint64_t splitmix64(uint64_t *state) {
    uint64_t z = (*state += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

/* --- SQLite Varint codec (exact 1..9 byte SQLite format) --- */

static int put_varint(uint8_t *p, uint64_t v) {
    if (v <= 0x7fULL) {
        p[0] = (uint8_t)v;
        return 1;
    }
    if (v <= 0x3fffULL) {
        p[0] = (uint8_t)(((v >> 7) & 0x7fULL) | 0x80ULL);
        p[1] = (uint8_t)(v & 0x7fULL);
        return 2;
    }
    uint8_t buf[9];
    int n = 0;
    if (v & ((uint64_t)0xff000000ULL << 32)) {
        p[8] = (uint8_t)v;
        v >>= 8;
        for (int i = 7; i >= 0; i--) {
            p[i] = (uint8_t)((v & 0x7fULL) | 0x80ULL);
            v >>= 7;
        }
        return 9;
    }
    do {
        buf[n++] = (uint8_t)((v & 0x7fULL) | 0x80ULL);
        v >>= 7;
    } while (v != 0);
    buf[0] &= 0x7f;
    for (int i = 0; i < n; i++) {
        p[i] = buf[n - 1 - i];
    }
    return n;
}

static inline int get_varint(const uint8_t *p, uint64_t *out) {
    uint8_t b0 = p[0];
    if (b0 < 0x80) {
        *out = (uint64_t)b0;
        return 1;
    }
    uint8_t b1 = p[1];
    if (b1 < 0x80) {
        *out = (((uint64_t)(b0 & 0x7f)) << 7) | (uint64_t)b1;
        return 2;
    }
    uint64_t v = (((uint64_t)(b0 & 0x7f)) << 7) | (uint64_t)(b1 & 0x7f);
    for (int i = 2; i < 8; i++) {
        uint8_t b = p[i];
        v = (v << 7) | (uint64_t)(b & 0x7f);
        if (b < 0x80) {
            *out = v;
            return i + 1;
        }
    }
    v = (v << 8) | (uint64_t)p[8];
    *out = v;
    return 9;
}

/* 1. varint_decode */
static void bench_varint_decode(int rounds) {
    uint8_t buf[65536];
    uint64_t rng = 0x123456789abcdef0ULL;
    int pos = 0;
    int count = 0;
    while (pos + 10 < (int)sizeof(buf)) {
        uint64_t r = splitmix64(&rng);
        int kind = count % 5;
        uint64_t v;
        if (kind == 0) v = r & 0x7fULL;
        else if (kind == 1) v = (r & 0x3fffULL) | 0x80ULL;
        else if (kind == 2) v = (r & 0x1fffffULL) | 0x4000ULL;
        else if (kind == 3) v = (r & 0x0fffffffULL) | 0x200000ULL;
        else v = r | (1ULL << 63);
        pos += put_varint(buf + pos, v);
        count++;
    }
    int limit = pos;
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        int i = 0;
        while (i < limit) {
            uint64_t v = 0;
            int n = get_varint(buf + i, &v);
            acc = (acc * 31ULL) ^ (v + (uint64_t)n);
            i += n;
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)count;
    printf("varint_decode %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 2. record_hdr_decode */
static inline int serial_type_len(uint64_t st) {
    if (st <= 4) return (int)st;
    if (st == 5) return 6;
    if (st == 6 || st == 7) return 8;
    if (st == 8 || st == 9) return 0;
    if (st >= 12) return (int)((st - 12) >> 1);
    return 0;
}

static void bench_record_hdr_decode(int rounds) {
    /* 1024 records, each 16-byte stride containing a 6-column record header */
    enum { NREC = 1024, STRIDE = 16 };
    uint8_t buf[NREC * STRIDE];
    memset(buf, 0, sizeof(buf));
    uint64_t rng = 0xfeedfacecafebeefULL;
    static const uint64_t st_table[8] = {0, 1, 2, 4, 6, 7, 45, 310};
    for (int i = 0; i < NREC; i++) {
        uint8_t tmp[16];
        int p = 0;
        for (int c = 0; c < 6; c++) {
            uint64_t st = st_table[splitmix64(&rng) & 7];
            p += put_varint(tmp + p, st);
        }
        int hdr_len = p + 1;
        uint8_t *dst = buf + i * STRIDE;
        int h = put_varint(dst, (uint64_t)hdr_len);
        memcpy(dst + h, tmp, (size_t)p);
    }

    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < NREC; i++) {
            const uint8_t *rec = buf + i * STRIDE;
            uint64_t hdr_size = 0;
            int off = get_varint(rec, &hdr_size);
            int body_off = (int)hdr_size;
            int end = (int)hdr_size;
            while (off < end) {
                uint64_t st = 0;
                off += get_varint(rec + off, &st);
                int clen = serial_type_len(st);
                acc += (uint64_t)(body_off ^ clen);
                body_off += clen;
            }
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)NREC;
    printf("record_hdr_decode %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 3 & 4. Composite key BINARY & NOCASE comparison */
enum { NKEYS = 2048, KEY_STR_LEN = 24 };
static int64_t g_k0[NKEYS];
static int64_t g_k2[NKEYS];
static uint8_t g_k1[NKEYS * KEY_STR_LEN];

static void init_keys(void) {
    uint64_t rng = 0xabcdef0123456789ULL;
    for (int g = 0; g < NKEYS / 4; g++) {
        uint8_t base_str[KEY_STR_LEN];
        for (int j = 0; j < KEY_STR_LEN; j++) {
            base_str[j] = (uint8_t)('a' + ((g * 7 + j * 3) % 26));
        }
        int64_t k0_val = (int64_t)g;
        for (int sub = 0; sub < 4; sub++) {
            int i = g * 4 + sub;
            g_k0[i] = k0_val;
            g_k2[i] = (int64_t)splitmix64(&rng);
            uint8_t *s = g_k1 + i * KEY_STR_LEN;
            memcpy(s, base_str, KEY_STR_LEN);
            if (sub == 1 || sub == 2) {
                /* Sub 0 vs 1: case-only diff in tail [16..24) (NOCASE falls through to k2);
                 * Sub 1 vs 2: exact byte-identical k1 (BOTH BINARY and NOCASE fall through to k2!) */
                for (int j = 16; j < KEY_STR_LEN; j++) {
                    s[j] = (uint8_t)(s[j] - 32); /* uppercase */
                }
            } else if (sub == 3) {
                /* Sub 2 vs 3: 20-byte shared prefix, differs near end at [20..24) */
                for (int j = 16; j < 20; j++) {
                    s[j] = (uint8_t)(s[j] - 32);
                }
                for (int j = 20; j < KEY_STR_LEN; j++) {
                    s[j] = (uint8_t)('A' + ((g + j + 1) % 26));
                }
            }
        }
    }
}

static inline int cmp_bytes_binary(const uint8_t *a, const uint8_t *b, int len) {
    for (int i = 0; i < len; i++) {
        if (a[i] != b[i]) return (a[i] < b[i]) ? -1 : 1;
    }
    return 0;
}

static inline int cmp_bytes_nocase(const uint8_t *a, const uint8_t *b, int len) {
    for (int i = 0; i < len; i++) {
        uint8_t ca = a[i];
        uint8_t cb = b[i];
        if (ca >= 'A' && ca <= 'Z') ca = (uint8_t)(ca + 32);
        if (cb >= 'A' && cb <= 'Z') cb = (uint8_t)(cb + 32);
        if (ca != cb) return (ca < cb) ? -1 : 1;
    }
    return 0;
}

static void bench_key_cmp_binary(int rounds) {
    init_keys();
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < NKEYS - 1; i++) {
            int c;
            if (g_k0[i] != g_k0[i + 1]) c = (g_k0[i] < g_k0[i + 1]) ? -1 : 1;
            else {
                c = cmp_bytes_binary(g_k1 + i * KEY_STR_LEN, g_k1 + (i + 1) * KEY_STR_LEN, KEY_STR_LEN);
                if (c == 0) {
                    c = (g_k2[i] < g_k2[i + 1]) ? -1 : (g_k2[i] > g_k2[i + 1] ? 1 : 0);
                }
            }
            acc = acc * 31ULL + (uint64_t)(c + 2);
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)(NKEYS - 1);
    printf("key_cmp_binary %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

static void bench_key_cmp_nocase(int rounds) {
    init_keys();
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < NKEYS - 1; i++) {
            int c;
            if (g_k0[i] != g_k0[i + 1]) c = (g_k0[i] < g_k0[i + 1]) ? -1 : 1;
            else {
                c = cmp_bytes_nocase(g_k1 + i * KEY_STR_LEN, g_k1 + (i + 1) * KEY_STR_LEN, KEY_STR_LEN);
                if (c == 0) {
                    c = (g_k2[i] < g_k2[i + 1]) ? -1 : (g_k2[i] > g_k2[i + 1] ? 1 : 0);
                }
            }
            acc = acc * 31ULL + (uint64_t)(c + 2);
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)(NKEYS - 1);
    printf("key_cmp_nocase %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 5. Exact SQLite Int64 vs Double comparison (sqlite3IntFloatCompare semantics) */
static inline int int64_double_cmp(int64_t i, double r) {
    if (isnan(r)) return 1; /* SQLite treats NaN as NULL (less than any integer) */
    if (r < -9223372036854775808.0) return 1;
    if (r >= 9223372036854775808.0) return -1;
    int64_t y = (int64_t)r;
    if (i < y) return -1;
    if (i > y) return 1;
    double dy = (double)y;
    if (dy < r) return -1;
    if (dy > r) return 1;
    return 0;
}

static void bench_int64_double_cmp(int rounds) {
    enum { NPAIRS = 4096 };
    int64_t ints[NPAIRS];
    double dbls[NPAIRS];
    uint64_t rng = 0x5555aaaa3333ccccULL;
    for (int i = 0; i < NPAIRS; i++) {
        int kind = i & 7;
        if (kind == 0) {
            ints[i] = 9007199254740993LL;
            dbls[i] = 9007199254740992.0;
        } else if (kind == 1) {
            ints[i] = 9007199254740992LL;
            dbls[i] = 9007199254740992.0;
        } else if (kind == 2) {
            ints[i] = INT64_MAX;
            dbls[i] = 9223372036854775808.0;
        } else if (kind == 3) {
            ints[i] = INT64_MIN;
            dbls[i] = -9223372036854775808.0;
        } else if (kind == 4) {
            ints[i] = (int64_t)(splitmix64(&rng) % 1000000ULL) - 500000LL;
            dbls[i] = (double)ints[i] + 0.25;
        } else if (kind == 5) {
            ints[i] = (int64_t)(splitmix64(&rng) % 1000000ULL) - 500000LL;
            dbls[i] = (double)ints[i] - 0.25;
        } else if (kind == 6) {
            ints[i] = 0;
            dbls[i] = -0.0;
        } else {
            int64_t v = (int64_t)splitmix64(&rng);
            ints[i] = v;
            dbls[i] = (double)(v >> 11);
        }
    }
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < NPAIRS; i++) {
            int c = int64_double_cmp(ints[i], dbls[i]);
            acc = acc * 31ULL + (uint64_t)(c + 2);
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)NPAIRS;
    printf("int64_double_cmp %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 6. In-page B-tree leaf cell-pointer binary search (4 KiB table leaf page, 128 cells) */
static void bench_btree_slot_bsearch(int rounds) {
    enum { PAGE_SIZE = 4096, NCELLS = 128, NQUERIES = 1024 };
    uint8_t page[PAGE_SIZE];
    memset(page, 0, sizeof(page));
    page[0] = 0x0d; /* Table leaf */
    page[3] = (uint8_t)(NCELLS >> 8);
    page[4] = (uint8_t)(NCELLS & 0xff);

    int cell_top = PAGE_SIZE;
    for (int i = 0; i < NCELLS; i++) {
        uint64_t rowid = (uint64_t)(i * 17 + 100);
        uint8_t cell[24];
        int p = 0;
        p += put_varint(cell + p, 12); /* payload_len = 12 */
        p += put_varint(cell + p, rowid);
        for (int k = 0; k < 12; k++) cell[p++] = (uint8_t)((i + k) & 0xff);
        cell_top -= p;
        memcpy(page + cell_top, cell, (size_t)p);
        int ptr_off = 8 + i * 2;
        page[ptr_off] = (uint8_t)(cell_top >> 8);
        page[ptr_off + 1] = (uint8_t)(cell_top & 0xff);
    }
    page[5] = (uint8_t)(cell_top >> 8);
    page[6] = (uint8_t)(cell_top & 0xff);

    uint64_t queries[NQUERIES];
    uint64_t rng = 0x9988776655443322ULL;
    for (int i = 0; i < NQUERIES; i++) {
        queries[i] = (splitmix64(&rng) % (NCELLS * 17 + 200));
    }

    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        for (int q = 0; q < NQUERIES; q++) {
            uint64_t target = queries[q];
            int lo = 0;
            int hi = NCELLS;
            while (lo < hi) {
                int mid = (lo + hi) >> 1;
                int ptr_off = 8 + (mid << 1);
                int coff = ((int)page[ptr_off] << 8) | (int)page[ptr_off + 1];
                uint64_t plen = 0, rid = 0;
                int n1 = get_varint(page + coff, &plen);
                get_varint(page + coff + n1, &rid);
                if (rid < target) lo = mid + 1;
                else hi = mid;
            }
            acc = acc * 31ULL + (uint64_t)lo;
        }
    }
    uint64_t ops = (uint64_t)rounds * (uint64_t)NQUERIES;
    printf("btree_slot_bsearch %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 7. WAL 32-bit rolling checksum (exact SQLite walChecksumBytes LE) */
static void bench_wal_checksum(int rounds) {
    enum { BUF_LEN = 65536 }; /* 16 x 4 KiB pages */
    uint8_t buf[BUF_LEN];
    uint64_t rng = 0x0102030405060708ULL;
    for (int i = 0; i < BUF_LEN; i += 8) {
        uint64_t v = splitmix64(&rng);
        for (int k = 0; k < 8; k++) buf[i + k] = (uint8_t)(v >> (k * 8));
    }

    uint32_t s0 = 0, s1 = 0;
    for (int r = 0; r < rounds; r++) {
        for (int i = 0; i < BUF_LEN; i += 8) {
            uint32_t x0 = (uint32_t)buf[i]
                        | ((uint32_t)buf[i + 1] << 8)
                        | ((uint32_t)buf[i + 2] << 16)
                        | ((uint32_t)buf[i + 3] << 24);
            uint32_t x1 = (uint32_t)buf[i + 4]
                        | ((uint32_t)buf[i + 5] << 8)
                        | ((uint32_t)buf[i + 6] << 16)
                        | ((uint32_t)buf[i + 7] << 24);
            s0 += x0 + s1;
            s1 += x1 + s0;
        }
    }
    uint64_t acc = ((uint64_t)s0 << 32) | (uint64_t)s1;
    uint64_t ops = (uint64_t)rounds * (uint64_t)(BUF_LEN / 4096);
    printf("wal_checksum %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 8. B-Tree 4 KiB page fragmentation compaction (defragmentPage) */
static void bench_btree_page_defrag(int rounds) {
    enum { PAGE_SIZE = 4096, NCELLS = 64 };
    uint8_t tmpl[PAGE_SIZE];
    memset(tmpl, 0, sizeof(tmpl));
    tmpl[0] = 0x0d;
    tmpl[3] = (uint8_t)(NCELLS >> 8);
    tmpl[4] = (uint8_t)(NCELLS & 0xff);

    /* Place 64 live cells with 12-byte gaps between them (fragmented page) */
    int pos = 200;
    for (int i = 0; i < NCELLS; i++) {
        int payload_len = 24 + (i & 15);
        int cell_len = 2 + payload_len;
        tmpl[pos] = (uint8_t)payload_len;
        tmpl[pos + 1] = (uint8_t)(i + 1);
        for (int k = 0; k < payload_len; k++) {
            tmpl[pos + 2 + k] = (uint8_t)((i * 7 + k) & 0xff);
        }
        int ptr_off = 8 + i * 2;
        tmpl[ptr_off] = (uint8_t)(pos >> 8);
        tmpl[ptr_off + 1] = (uint8_t)(pos & 0xff);
        pos += cell_len + 12; /* 12-byte free gap */
    }
    tmpl[5] = 0;
    tmpl[6] = 200;

    uint8_t page[PAGE_SIZE];
    uint8_t scratch[PAGE_SIZE];
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        memcpy(page, tmpl, PAGE_SIZE);
        int cbr = PAGE_SIZE;
        memcpy(scratch, page, PAGE_SIZE);
        for (int i = 0; i < NCELLS; i++) {
            int ptr_off = 8 + (i << 1);
            int coff = ((int)scratch[ptr_off] << 8) | (int)scratch[ptr_off + 1];
            int payload_len = (int)scratch[coff];
            int cell_len = 2 + payload_len;
            cbr -= cell_len;
            memcpy(page + cbr, scratch + coff, (size_t)cell_len);
            page[ptr_off] = (uint8_t)(cbr >> 8);
            page[ptr_off + 1] = (uint8_t)(cbr & 0xff);
        }
        page[5] = (uint8_t)(cbr >> 8);
        page[6] = (uint8_t)(cbr & 0xff);
        /* Fold header, 16 sampled cell pointers (step 4 across 64 cells), and compacted payload boundaries */
        acc = (acc * 31ULL) ^ (uint64_t)cbr;
        for (int i = 0; i < NCELLS; i += 4) {
            int po = 8 + (i << 1);
            acc = (acc * 31ULL) ^ ((uint64_t)page[po] << 8) ^ (uint64_t)page[po + 1];
        }
        acc = (acc * 31ULL) ^ (uint64_t)page[cbr] ^ ((uint64_t)page[(cbr + PAGE_SIZE) >> 1] << 8) ^ ((uint64_t)page[PAGE_SIZE - 1] << 16);
    }
    printf("btree_page_defrag %" PRIu64 " %016" PRIx64 "\n", (uint64_t)rounds, acc);
}

/* 9. VDBE bytecode interpreter tight loop dispatch */
enum {
    OP_INTEGER = 0,
    OP_ADD = 1,
    OP_XOR = 2,
    OP_MUL = 3,
    OP_LT = 4,
    OP_GOTO = 5,
    OP_HALT = 6
};

typedef struct {
    int op;
    int p1;
    int p2;
    int p3;
} VdbeOp;

static void bench_vdbe_loop_dispatch(int rounds) {
    /* Tight scan+aggregate VDBE program:
     * r0 = 0 (i), r1 = 100000 (limit), r2 = 1 (step), r3 = 0 (sum), r4 = 0x9e3779b9 (mix), r5 = tmp
     * 0: r0 = 0
     * 1: r1 = 100000
     * 2: r2 = 1
     * 3: r3 = 17
     * 4: r4 = 2654435761
     * 5: if r0 < r1 goto 7 else fallthrough
     * 6: halt
     * 7: r5 = r0 * r4
     * 8: r3 = r3 ^ r5
     * 9: r3 = r3 + r0
     * 10: r0 = r0 + r2
     * 11: goto 5
     */
    static const VdbeOp prog[12] = {
        {OP_INTEGER, 0, 0, 0},
        {OP_INTEGER, 100000, 1, 0},
        {OP_INTEGER, 1, 2, 0},
        {OP_INTEGER, 17, 3, 0},
        {OP_INTEGER, 265443576, 4, 0},
        {OP_LT, 0, 7, 1},
        {OP_HALT, 0, 0, 0},
        {OP_MUL, 0, 4, 5},
        {OP_XOR, 3, 5, 3},
        {OP_ADD, 3, 0, 3},
        {OP_ADD, 0, 2, 0},
        {OP_GOTO, 0, 5, 0},
    };
    int64_t reg[16];
    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        memset(reg, 0, sizeof(reg));
        int pc = 0;
        for (;;) {
            const VdbeOp *ins = &prog[pc];
            switch (ins->op) {
                case OP_INTEGER:
                    reg[ins->p2] = (int64_t)ins->p1;
                    pc++;
                    break;
                case OP_ADD:
                    reg[ins->p3] = reg[ins->p1] + reg[ins->p2];
                    pc++;
                    break;
                case OP_XOR:
                    reg[ins->p3] = reg[ins->p1] ^ reg[ins->p2];
                    pc++;
                    break;
                case OP_MUL:
                    reg[ins->p3] = reg[ins->p1] * reg[ins->p2];
                    pc++;
                    break;
                case OP_LT:
                    if (reg[ins->p1] < reg[ins->p3]) pc = ins->p2;
                    else pc++;
                    break;
                case OP_GOTO:
                    pc = ins->p2;
                    break;
                case OP_HALT:
                    goto done;
            }
        }
done:
        acc = (acc * 31ULL) ^ ((uint64_t)reg[3] + ((uint64_t)reg[5] << 1) + (uint64_t)reg[0] + (uint64_t)r);
    }
    /* Each round executes 5 init + 100000 * 6 loop ops + 2 exit ops = 600007 ops */
    uint64_t ops = (uint64_t)rounds * 600007ULL;
    printf("vdbe_loop_dispatch %" PRIu64 " %016" PRIx64 "\n", ops, acc);
}

/* 10. XChaCha20-Poly1305 4 KiB page encrypt + decrypt (portable C -O2 reference) */

static inline uint32_t load32_le(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static inline void store32_le(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); p[2] = (uint8_t)(v >> 16); p[3] = (uint8_t)(v >> 24);
}
static inline void store64_le(uint8_t *p, uint64_t v) {
    store32_le(p, (uint32_t)v);
    store32_le(p + 4, (uint32_t)(v >> 32));
}
static inline uint32_t rotl32(uint32_t x, int n) { return (x << n) | (x >> (32 - n)); }

#define QR(a, b, c, d) \
    a += b; d ^= a; d = rotl32(d, 16); \
    c += d; b ^= c; b = rotl32(b, 12); \
    a += b; d ^= a; d = rotl32(d, 8);  \
    c += d; b ^= c; b = rotl32(b, 7);

static void hchacha20(const uint8_t key[32], const uint8_t in[16], uint8_t out[32]) {
    uint32_t x[16];
    x[0] = 0x61707865U; x[1] = 0x3320646eU; x[2] = 0x79622d32U; x[3] = 0x6b206574U;
    for (int i = 0; i < 8; i++) x[4 + i] = load32_le(key + i * 4);
    for (int i = 0; i < 4; i++) x[12 + i] = load32_le(in + i * 4);
    for (int i = 0; i < 10; i++) {
        QR(x[0], x[4], x[8], x[12]);
        QR(x[1], x[5], x[9], x[13]);
        QR(x[2], x[6], x[10], x[14]);
        QR(x[3], x[7], x[11], x[15]);
        QR(x[0], x[5], x[10], x[15]);
        QR(x[1], x[6], x[11], x[12]);
        QR(x[2], x[7], x[8], x[13]);
        QR(x[3], x[4], x[9], x[14]);
    }
    for (int i = 0; i < 4; i++) store32_le(out + i * 4, x[i]);
    for (int i = 0; i < 4; i++) store32_le(out + 16 + i * 4, x[12 + i]);
}

static void chacha20_block(const uint32_t st[16], uint8_t out[64]) {
    uint32_t x[16];
    memcpy(x, st, sizeof(x));
    for (int i = 0; i < 10; i++) {
        QR(x[0], x[4], x[8], x[12]);
        QR(x[1], x[5], x[9], x[13]);
        QR(x[2], x[6], x[10], x[14]);
        QR(x[3], x[7], x[11], x[15]);
        QR(x[0], x[5], x[10], x[15]);
        QR(x[1], x[6], x[11], x[12]);
        QR(x[2], x[7], x[8], x[13]);
        QR(x[3], x[4], x[9], x[14]);
    }
    for (int i = 0; i < 16; i++) store32_le(out + i * 4, x[i] + st[i]);
}

static void chacha20_xor(const uint8_t key[32], const uint8_t nonce[12], uint32_t counter, uint8_t *buf, size_t len) {
    uint32_t st[16];
    st[0] = 0x61707865U; st[1] = 0x3320646eU; st[2] = 0x79622d32U; st[3] = 0x6b206574U;
    for (int i = 0; i < 8; i++) st[4 + i] = load32_le(key + i * 4);
    st[12] = counter;
    for (int i = 0; i < 3; i++) st[13 + i] = load32_le(nonce + i * 4);
    uint8_t ks[64];
    size_t off = 0;
    while (off < len) {
        chacha20_block(st, ks);
        st[12]++;
        size_t chunk = (len - off < 64) ? (len - off) : 64;
        for (size_t i = 0; i < chunk; i++) buf[off + i] ^= ks[i];
        off += chunk;
    }
}

/* Poly1305 (RFC 8439, 26-bit limbs) */
typedef struct {
    uint32_t r[5];
    uint32_t h[5];
    uint32_t pad[4];
} Poly1305;

static void poly1305_init(Poly1305 *st, const uint8_t key[32]) {
    uint32_t t0 = load32_le(key + 0);
    uint32_t t1 = load32_le(key + 4);
    uint32_t t2 = load32_le(key + 8);
    uint32_t t3 = load32_le(key + 12);
    st->r[0] = t0 & 0x3ffffffU;
    st->r[1] = ((t0 >> 26) | (t1 << 6)) & 0x3ffff03U;
    st->r[2] = ((t1 >> 20) | (t2 << 12)) & 0x3ffc0ffU;
    st->r[3] = ((t2 >> 14) | (t3 << 18)) & 0x3f03fffU;
    st->r[4] = (t3 >> 8) & 0x00fffffU;
    memset(st->h, 0, sizeof(st->h));
    st->pad[0] = load32_le(key + 16);
    st->pad[1] = load32_le(key + 20);
    st->pad[2] = load32_le(key + 24);
    st->pad[3] = load32_le(key + 28);
}

static void poly1305_block(Poly1305 *st, const uint8_t m[16], uint32_t hibit) {
    uint32_t r0 = st->r[0], r1 = st->r[1], r2 = st->r[2], r3 = st->r[3], r4 = st->r[4];
    uint32_t s1 = r1 * 5, s2 = r2 * 5, s3 = r3 * 5, s4 = r4 * 5;
    uint32_t t0 = load32_le(m + 0), t1 = load32_le(m + 4), t2 = load32_le(m + 8), t3 = load32_le(m + 12);
    uint32_t h0 = st->h[0] + (t0 & 0x3ffffffU);
    uint32_t h1 = st->h[1] + (((t0 >> 26) | (t1 << 6)) & 0x3ffffffU);
    uint32_t h2 = st->h[2] + (((t1 >> 20) | (t2 << 12)) & 0x3ffffffU);
    uint32_t h3 = st->h[3] + (((t2 >> 14) | (t3 << 18)) & 0x3ffffffU);
    uint32_t h4 = st->h[4] + ((t3 >> 8) | hibit);

    uint64_t d0 = (uint64_t)h0 * r0 + (uint64_t)h1 * s4 + (uint64_t)h2 * s3 + (uint64_t)h3 * s2 + (uint64_t)h4 * s1;
    uint64_t d1 = (uint64_t)h0 * r1 + (uint64_t)h1 * r0 + (uint64_t)h2 * s4 + (uint64_t)h3 * s3 + (uint64_t)h4 * s2;
    uint64_t d2 = (uint64_t)h0 * r2 + (uint64_t)h1 * r1 + (uint64_t)h2 * r0 + (uint64_t)h3 * s4 + (uint64_t)h4 * s3;
    uint64_t d3 = (uint64_t)h0 * r3 + (uint64_t)h1 * r2 + (uint64_t)h2 * r1 + (uint64_t)h3 * r0 + (uint64_t)h4 * s4;
    uint64_t d4 = (uint64_t)h0 * r4 + (uint64_t)h1 * r3 + (uint64_t)h2 * r2 + (uint64_t)h3 * r1 + (uint64_t)h4 * r0;

    uint32_t c;
    c = (uint32_t)(d0 >> 26); h0 = (uint32_t)d0 & 0x3ffffffU; d1 += c;
    c = (uint32_t)(d1 >> 26); h1 = (uint32_t)d1 & 0x3ffffffU; d2 += c;
    c = (uint32_t)(d2 >> 26); h2 = (uint32_t)d2 & 0x3ffffffU; d3 += c;
    c = (uint32_t)(d3 >> 26); h3 = (uint32_t)d3 & 0x3ffffffU; d4 += c;
    c = (uint32_t)(d4 >> 26); h4 = (uint32_t)d4 & 0x3ffffffU; h0 += c * 5;
    c = h0 >> 26; h0 &= 0x3ffffffU; h1 += c;

    st->h[0] = h0; st->h[1] = h1; st->h[2] = h2; st->h[3] = h3; st->h[4] = h4;
}

static void poly1305_finish(Poly1305 *st, uint8_t tag[16]) {
    uint32_t h0 = st->h[0], h1 = st->h[1], h2 = st->h[2], h3 = st->h[3], h4 = st->h[4];
    uint32_t c;
    c = h1 >> 26; h1 &= 0x3ffffffU; h2 += c;
    c = h2 >> 26; h2 &= 0x3ffffffU; h3 += c;
    c = h3 >> 26; h3 &= 0x3ffffffU; h4 += c;
    c = h4 >> 26; h4 &= 0x3ffffffU; h0 += c * 5;
    c = h0 >> 26; h0 &= 0x3ffffffU; h1 += c;

    uint32_t g0 = h0 + 5; c = g0 >> 26; g0 &= 0x3ffffffU;
    uint32_t g1 = h1 + c; c = g1 >> 26; g1 &= 0x3ffffffU;
    uint32_t g2 = h2 + c; c = g2 >> 26; g2 &= 0x3ffffffU;
    uint32_t g3 = h3 + c; c = g3 >> 26; g3 &= 0x3ffffffU;
    uint32_t g4 = h4 + c - (1U << 26);

    uint32_t mask = (g4 >> 31) - 1U;
    g0 &= mask; g1 &= mask; g2 &= mask; g3 &= mask; g4 &= mask;
    mask = ~mask;
    h0 = (h0 & mask) | g0; h1 = (h1 & mask) | g1; h2 = (h2 & mask) | g2;
    h3 = (h3 & mask) | g3; h4 = (h4 & mask) | g4;

    uint64_t f0 = (uint64_t)(h0 | (h1 << 26)) + (uint64_t)st->pad[0];
    uint64_t f1 = (uint64_t)((h1 >> 6) | (h2 << 20)) + (uint64_t)st->pad[1] + (f0 >> 32);
    uint64_t f2 = (uint64_t)((h2 >> 12) | (h3 << 14)) + (uint64_t)st->pad[2] + (f1 >> 32);
    uint64_t f3 = (uint64_t)((h3 >> 18) | (h4 << 8)) + (uint64_t)st->pad[3] + (f2 >> 32);
    store32_le(tag + 0, (uint32_t)f0);
    store32_le(tag + 4, (uint32_t)f1);
    store32_le(tag + 8, (uint32_t)f2);
    store32_le(tag + 12, (uint32_t)f3);
}

static void poly1305_mac_aead(const uint8_t otk[32], const uint8_t *aad, size_t aad_len, const uint8_t *ct, size_t ct_len, uint8_t tag[16]) {
    Poly1305 st;
    poly1305_init(&st, otk);
    for (size_t i = 0; i < aad_len; i += 16) poly1305_block(&st, aad + i, 1U << 24);
    for (size_t i = 0; i < ct_len; i += 16) poly1305_block(&st, ct + i, 1U << 24);
    uint8_t lens[16];
    store64_le(lens, (uint64_t)aad_len);
    store64_le(lens + 8, (uint64_t)ct_len);
    poly1305_block(&st, lens, 1U << 24);
    poly1305_finish(&st, tag);
}

static void chacha20_poly1305_seal_4k(const uint8_t subkey[32], const uint8_t nonce12[12], const uint8_t aad[16], uint8_t buf[4112]) {
    uint32_t st[16];
    st[0] = 0x61707865U; st[1] = 0x3320646eU; st[2] = 0x79622d32U; st[3] = 0x6b206574U;
    for (int i = 0; i < 8; i++) st[4 + i] = load32_le(subkey + i * 4);
    st[12] = 0;
    for (int i = 0; i < 3; i++) st[13 + i] = load32_le(nonce12 + i * 4);
    uint8_t otk[64];
    chacha20_block(st, otk);

    chacha20_xor(subkey, nonce12, 1, buf, 4096);
    poly1305_mac_aead(otk, aad, 16, buf, 4096, buf + 4096);
}

static int chacha20_poly1305_open_4k(const uint8_t subkey[32], const uint8_t nonce12[12], const uint8_t aad[16], uint8_t buf[4112]) {
    uint32_t st[16];
    st[0] = 0x61707865U; st[1] = 0x3320646eU; st[2] = 0x79622d32U; st[3] = 0x6b206574U;
    for (int i = 0; i < 8; i++) st[4 + i] = load32_le(subkey + i * 4);
    st[12] = 0;
    for (int i = 0; i < 3; i++) st[13 + i] = load32_le(nonce12 + i * 4);
    uint8_t otk[64];
    chacha20_block(st, otk);

    uint8_t expected[16];
    poly1305_mac_aead(otk, aad, 16, buf, 4096, expected);
    uint8_t diff = 0;
    for (int i = 0; i < 16; i++) diff |= expected[i] ^ buf[4096 + i];
    if (diff != 0) return -1;
    chacha20_xor(subkey, nonce12, 1, buf, 4096);
    return 0;
}

static void bench_xchacha20_page_aead(int rounds) {
    uint8_t key[32], nonce[24], aad[16], buf[4112], subkey[32], nonce12[12];
    for (int i = 0; i < 32; i++) key[i] = (uint8_t)(i * 7 + 3);
    for (int i = 0; i < 24; i++) nonce[i] = (uint8_t)(i * 11 + 5);
    for (int i = 0; i < 16; i++) aad[i] = (uint8_t)(i * 13 + 1);
    for (int i = 0; i < 4096; i++) buf[i] = (uint8_t)((i * 31 + 17) & 0xff);

    uint64_t acc = 0;
    for (int r = 0; r < rounds; r++) {
        store32_le(nonce + 20, (uint32_t)r);
        store32_le(aad, (uint32_t)r);
        /* Derive XChaCha20 subkey ONCE per page, symmetric with Pion benchmark */
        hchacha20(key, nonce, subkey);
        memset(nonce12, 0, 4);
        memcpy(nonce12 + 4, nonce + 16, 8);
        chacha20_poly1305_seal_4k(subkey, nonce12, aad, buf);
        acc = acc * 31ULL + (uint64_t)buf[4096] + ((uint64_t)buf[4111] << 8) + ((uint64_t)buf[0] << 16);
        int rc = chacha20_poly1305_open_4k(subkey, nonce12, aad, buf);
        if (rc != 0) {
            fprintf(stderr, "AEAD auth failed at round %d\n", r);
            exit(1);
        }
        acc ^= (uint64_t)buf[4095];
    }
    printf("xchacha20_page_aead %" PRIu64 " %016" PRIx64 "\n", (uint64_t)rounds, acc);
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s <bench_name> [rounds]\n", argv[0]);
        return 2;
    }
    const char *name = argv[1];
    int ov = (argc >= 3) ? atoi(argv[2]) : 0;

    if (strcmp(name, "varint_decode") == 0) bench_varint_decode(ov > 0 ? ov : 4500);
    else if (strcmp(name, "record_hdr_decode") == 0) bench_record_hdr_decode(ov > 0 ? ov : 15000);
    else if (strcmp(name, "key_cmp_binary") == 0) bench_key_cmp_binary(ov > 0 ? ov : 30000);
    else if (strcmp(name, "key_cmp_nocase") == 0) bench_key_cmp_nocase(ov > 0 ? ov : 20000);
    else if (strcmp(name, "int64_double_cmp") == 0) bench_int64_double_cmp(ov > 0 ? ov : 35000);
    else if (strcmp(name, "btree_slot_bsearch") == 0) bench_btree_slot_bsearch(ov > 0 ? ov : 14000);
    else if (strcmp(name, "wal_checksum") == 0) bench_wal_checksum(ov > 0 ? ov : 18000);
    else if (strcmp(name, "btree_page_defrag") == 0) bench_btree_page_defrag(ov > 0 ? ov : 450000);
    else if (strcmp(name, "vdbe_loop_dispatch") == 0) bench_vdbe_loop_dispatch(ov > 0 ? ov : 250);
    else if (strcmp(name, "xchacha20_page_aead") == 0) bench_xchacha20_page_aead(ov > 0 ? ov : 35000);
    else {
        fprintf(stderr, "unknown bench: %s\n", name);
        return 2;
    }
    return 0;
}
