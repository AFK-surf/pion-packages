#include "sim_fault_vfs.h"
#include "sqlite3.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define SIMFAULT_MAX_FILES 64
#define SIMFAULT_MAX_PATH 256

typedef enum {
    PEND_WRITE = 0,
    PEND_TRUNCATE = 1
} PendingKind;

typedef struct {
    PendingKind kind;
    int64_t offset; /* write offset or truncate target size */
    size_t len;
    uint8_t *data;
    uint64_t seq;
} PendingOp;

typedef struct {
    int in_use;
    int open_refs;
    int delete_on_close;
    int pending_delete;
    int is_anonymous;
    char name[SIMFAULT_MAX_PATH];

    uint8_t *durable_buf;
    size_t durable_len;
    size_t durable_cap;

    uint8_t *volatile_buf;
    size_t volatile_len;
    size_t volatile_cap;

    PendingOp *pending;
    size_t pending_len;
    size_t pending_cap;
} SimFileSlot;

typedef struct {
    sqlite3_file base;
    SimFileSlot *slot;
    int lock_level;
    int delete_on_close;
    uint64_t gen; /* matches g_status.crash_gen while live; stale handles are frozen zombies */
} SimFileHandle;

static SimFileSlot g_files[SIMFAULT_MAX_FILES];
static SimFaultStatus g_status;
static uint64_t g_write_seq = 0;

static void ensure_cap(uint8_t **buf, size_t *cap, size_t needed) {
    if (needed <= *cap) return;
    size_t next = (*cap == 0) ? 4096 : *cap;
    while (next < needed) next *= 2;
    uint8_t *p = (uint8_t *)realloc(*buf, next);
    if (!p) abort();
    memset(p + *cap, 0, next - *cap);
    *buf = p;
    *cap = next;
}

static void clear_pending(SimFileSlot *s) {
    for (size_t i = 0; i < s->pending_len; i++) {
        free(s->pending[i].data);
    }
    free(s->pending);
    s->pending = NULL;
    s->pending_len = 0;
    s->pending_cap = 0;
}

static void free_slot(SimFileSlot *s) {
    clear_pending(s);
    free(s->durable_buf);
    free(s->volatile_buf);
    memset(s, 0, sizeof(*s));
}

static SimFileSlot *find_slot(const char *name) {
    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        if (g_files[i].in_use && !g_files[i].pending_delete && !g_files[i].is_anonymous &&
            strcmp(g_files[i].name, name) == 0) {
            return &g_files[i];
        }
    }
    return NULL;
}

static SimFileSlot *alloc_anonymous_slot(void) {
    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        if (!g_files[i].in_use) {
            memset(&g_files[i], 0, sizeof(g_files[i]));
            g_files[i].in_use = 1;
            g_files[i].is_anonymous = 1;
            g_files[i].delete_on_close = 1;
            snprintf(g_files[i].name, SIMFAULT_MAX_PATH, "__anon_%llu", (unsigned long long)(++g_write_seq));
            return &g_files[i];
        }
    }
    return NULL;
}

static SimFileSlot *find_or_create_slot(const char *name) {
    SimFileSlot *s = find_slot(name);
    if (s) return s;
    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        if (!g_files[i].in_use) {
            memset(&g_files[i], 0, sizeof(g_files[i]));
            g_files[i].in_use = 1;
            snprintf(g_files[i].name, SIMFAULT_MAX_PATH, "%s", name);
            return &g_files[i];
        }
    }
    return NULL;
}

static void append_pending_op(SimFileSlot *s, PendingKind kind, int64_t offset, const uint8_t *data, size_t len) {
    if (s->pending_len == s->pending_cap) {
        size_t next = (s->pending_cap == 0) ? 16 : s->pending_cap * 2;
        PendingOp *p = (PendingOp *)realloc(s->pending, next * sizeof(PendingOp));
        if (!p) abort();
        s->pending = p;
        s->pending_cap = next;
    }
    uint8_t *copy = NULL;
    if (kind == PEND_WRITE) {
        copy = (uint8_t *)malloc(len > 0 ? len : 1);
        if (!copy) abort();
        if (len > 0) memcpy(copy, data, len);
    }
    s->pending[s->pending_len].kind = kind;
    s->pending[s->pending_len].offset = offset;
    s->pending[s->pending_len].len = len;
    s->pending[s->pending_len].data = copy;
    s->pending[s->pending_len].seq = ++g_write_seq;
    s->pending_len++;
}

static int check_fault(SimFaultOp op) {
    g_status.io_count++;
    if (op == SIMFAULT_OP_READ) g_status.read_count++;
    else if (op == SIMFAULT_OP_WRITE) g_status.write_count++;
    else if (op == SIMFAULT_OP_SYNC) g_status.sync_count++;

    if (g_status.fail_at_io > 0 && g_status.io_count == g_status.fail_at_io) {
        if (g_status.fail_op == SIMFAULT_OP_ANY || g_status.fail_op == op) {
            g_status.injected_faults++;
            if (op == SIMFAULT_OP_SYNC) {
                g_status.outcome_unknown = 1;
                return SQLITE_IOERR_FSYNC;
            }
            if (g_status.fail_errno == SIMFAULT_ERR_ENOSPC) {
                return SQLITE_FULL;
            }
            if (op == SIMFAULT_OP_READ) return SQLITE_IOERR_READ;
            return SQLITE_IOERR_WRITE;
        }
    }
    return SQLITE_OK;
}

/* --- sqlite3_io_methods --- */

static int sim_close(sqlite3_file *pFile) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    if (g_status.open_handles > 0) {
        g_status.open_handles--;
    }
    if (h->slot) {
        SimFileSlot *s = h->slot;
        if (s->open_refs > 0) s->open_refs--;
        int should_free = 0;
        if (s->open_refs == 0) {
            if (s->pending_delete) {
                should_free = 1;
            } else if (h->delete_on_close && h->gen == g_status.crash_gen) {
                should_free = 1;
            }
        }
        if (should_free && s->in_use) {
            free_slot(s);
        }
        h->slot = NULL;
    }
    return SQLITE_OK;
}

static int sim_read(sqlite3_file *pFile, void *zBuf, int iAmt, sqlite3_int64 iOfst) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    if (h->gen != g_status.crash_gen) return SQLITE_IOERR_READ;
    int rc = check_fault(SIMFAULT_OP_READ);
    if (rc != SQLITE_OK) return rc;

    SimFileSlot *s = h->slot;
    if (iOfst < 0 || iAmt < 0) return SQLITE_IOERR_READ;
    size_t off = (size_t)iOfst;
    size_t amt = (size_t)iAmt;

    if (off >= s->volatile_len) {
        memset(zBuf, 0, amt);
        return SQLITE_IOERR_SHORT_READ;
    }
    size_t avail = s->volatile_len - off;
    if (avail >= amt) {
        memcpy(zBuf, s->volatile_buf + off, amt);
        return SQLITE_OK;
    } else {
        memcpy(zBuf, s->volatile_buf + off, avail);
        memset((uint8_t *)zBuf + avail, 0, amt - avail);
        return SQLITE_IOERR_SHORT_READ;
    }
}

static int sim_write(sqlite3_file *pFile, const void *zBuf, int iAmt, sqlite3_int64 iOfst) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    /* Pre-crash zombie handle cannot write to the frozen post-crash disk */
    if (h->gen != g_status.crash_gen) return SQLITE_IOERR_WRITE;
    int rc = check_fault(SIMFAULT_OP_WRITE);
    if (rc != SQLITE_OK) return rc;

    SimFileSlot *s = h->slot;
    if (iOfst < 0 || iAmt < 0) return SQLITE_IOERR_WRITE;
    size_t off = (size_t)iOfst;
    size_t amt = (size_t)iAmt;
    size_t end = off + amt;

    ensure_cap(&s->volatile_buf, &s->volatile_cap, end);
    if (off > s->volatile_len) {
        memset(s->volatile_buf + s->volatile_len, 0, off - s->volatile_len);
    }
    if (amt > 0) {
        memcpy(s->volatile_buf + off, zBuf, amt);
    }
    if (end > s->volatile_len) {
        s->volatile_len = end;
    }
    append_pending_op(s, PEND_WRITE, iOfst, (const uint8_t *)zBuf, amt);
    return SQLITE_OK;
}

static int sim_truncate(sqlite3_file *pFile, sqlite3_int64 size) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    if (h->gen != g_status.crash_gen) return SQLITE_IOERR_TRUNCATE;
    SimFileSlot *s = h->slot;
    if (size < 0) return SQLITE_IOERR_TRUNCATE;
    size_t sz = (size_t)size;
    if (sz < s->volatile_len) {
        s->volatile_len = sz;
    }
    append_pending_op(s, PEND_TRUNCATE, size, NULL, 0);
    return SQLITE_OK;
}

static int sim_sync(sqlite3_file *pFile, int flags) {
    (void)flags;
    SimFileHandle *h = (SimFileHandle *)pFile;
    if (h->gen != g_status.crash_gen) return SQLITE_IOERR_FSYNC;
    int rc = check_fault(SIMFAULT_OP_SYNC);
    if (rc != SQLITE_OK) return rc;

    SimFileSlot *s = h->slot;
    ensure_cap(&s->durable_buf, &s->durable_cap, s->volatile_len);
    if (s->volatile_len > 0) {
        memcpy(s->durable_buf, s->volatile_buf, s->volatile_len);
    }
    s->durable_len = s->volatile_len;
    clear_pending(s);
    return SQLITE_OK;
}

static int sim_file_size(sqlite3_file *pFile, sqlite3_int64 *pSize) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    if (h->gen != g_status.crash_gen) return SQLITE_IOERR_FSTAT;
    *pSize = (sqlite3_int64)h->slot->volatile_len;
    return SQLITE_OK;
}

static int sim_lock(sqlite3_file *pFile, int eLock) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    h->lock_level = eLock;
    return SQLITE_OK;
}

static int sim_unlock(sqlite3_file *pFile, int eLock) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    h->lock_level = eLock;
    return SQLITE_OK;
}

static int sim_check_reserved_lock(sqlite3_file *pFile, int *pResOut) {
    SimFileHandle *h = (SimFileHandle *)pFile;
    *pResOut = (h->lock_level >= SQLITE_LOCK_RESERVED) ? 1 : 0;
    return SQLITE_OK;
}

static int sim_file_control(sqlite3_file *pFile, int op, void *pArg) {
    (void)pFile;
    if (op == SQLITE_FCNTL_SIZE_HINT) return SQLITE_OK;
    if (op == SQLITE_FCNTL_SYNC) return SQLITE_OK;
    if (op == SQLITE_FCNTL_COMMIT_PHASETWO) return SQLITE_OK;
    if (op == SQLITE_FCNTL_HAS_MOVED) {
        *(int *)pArg = 0;
        return SQLITE_OK;
    }
    return SQLITE_NOTFOUND;
}

static int sim_sector_size(sqlite3_file *pFile) {
    (void)pFile;
    return SIMFAULT_SECTOR_SIZE;
}

static int sim_device_characteristics(sqlite3_file *pFile) {
    (void)pFile;
    return 0; /* Intentionally NO atomic write / NO safe append: worst-case crash semantics */
}

static const sqlite3_io_methods g_sim_io_methods = {
    1, /* iVersion */
    sim_close,
    sim_read,
    sim_write,
    sim_truncate,
    sim_sync,
    sim_file_size,
    sim_lock,
    sim_unlock,
    sim_check_reserved_lock,
    sim_file_control,
    sim_sector_size,
    sim_device_characteristics,
    NULL, NULL, NULL, NULL, NULL, NULL
};

/* --- sqlite3_vfs methods --- */

static int sim_vfs_open(sqlite3_vfs *pVfs, const char *zName, sqlite3_file *pFile, int flags, int *pOutFlags) {
    (void)pVfs;
    SimFileHandle *h = (SimFileHandle *)pFile;
    memset(h, 0, sizeof(*h));

    int is_anon = (!zName || zName[0] == '\0');
    SimFileSlot *s = NULL;
    if (is_anon) {
        s = alloc_anonymous_slot();
        if (!s) return SQLITE_NOMEM;
    } else {
        s = find_slot(zName);
        if (!s) {
            if (!(flags & SQLITE_OPEN_CREATE)) {
                return SQLITE_CANTOPEN;
            }
            s = find_or_create_slot(zName);
            if (!s) return SQLITE_NOMEM;
        }
    }
    int del_on_close = ((flags & SQLITE_OPEN_DELETEONCLOSE) != 0) || is_anon;
    if (del_on_close) {
        s->delete_on_close = 1;
    }
    s->open_refs++;
    h->base.pMethods = &g_sim_io_methods;
    h->slot = s;
    h->lock_level = SQLITE_LOCK_NONE;
    h->delete_on_close = del_on_close;
    h->gen = g_status.crash_gen;
    g_status.open_handles++;
    if (pOutFlags) *pOutFlags = flags;
    return SQLITE_OK;
}

static int sim_vfs_delete(sqlite3_vfs *pVfs, const char *zName, int syncDir) {
    (void)pVfs;
    (void)syncDir;
    SimFileSlot *s = find_slot(zName);
    if (s) {
        if (s->open_refs > 0) {
            /* Refcounted unlink: defer slot reclamation until last handle closes */
            s->pending_delete = 1;
        } else {
            free_slot(s);
        }
    }
    return SQLITE_OK;
}

static int sim_vfs_access(sqlite3_vfs *pVfs, const char *zName, int flags, int *pResOut) {
    (void)pVfs;
    (void)flags;
    SimFileSlot *s = find_slot(zName);
    *pResOut = (s != NULL) ? 1 : 0;
    return SQLITE_OK;
}

static int sim_vfs_full_pathname(sqlite3_vfs *pVfs, const char *zName, int nOut, char *zOut) {
    (void)pVfs;
    snprintf(zOut, (size_t)nOut, "%s", zName ? zName : "");
    return SQLITE_OK;
}

static int sim_vfs_randomness(sqlite3_vfs *pVfs, int nByte, char *zOut) {
    (void)pVfs;
    static uint64_t rng = 0x9e3779b97f4a7c15ULL;
    for (int i = 0; i < nByte; i++) {
        rng ^= rng >> 12;
        rng ^= rng << 25;
        rng ^= rng >> 27;
        zOut[i] = (char)((rng * 0x2545F4914F6CDD1DULL) >> 56);
    }
    return nByte;
}

static int sim_vfs_sleep(sqlite3_vfs *pVfs, int microseconds) {
    (void)pVfs;
    (void)microseconds;
    return microseconds;
}

static int sim_vfs_current_time(sqlite3_vfs *pVfs, double *prNow) {
    (void)pVfs;
    *prNow = 2460000.5;
    return SQLITE_OK;
}

static int sim_vfs_get_last_error(sqlite3_vfs *pVfs, int nBuf, char *zBuf) {
    (void)pVfs;
    if (nBuf > 0 && zBuf) zBuf[0] = '\0';
    return 0;
}

static sqlite3_vfs g_simfault_vfs = {
    1,                         /* iVersion */
    sizeof(SimFileHandle),     /* szOsFile */
    SIMFAULT_MAX_PATH,         /* mxPathname */
    NULL,                      /* pNext */
    "simfault",                /* zName */
    NULL,                      /* pAppData */
    sim_vfs_open,
    sim_vfs_delete,
    sim_vfs_access,
    sim_vfs_full_pathname,
    NULL, NULL, NULL, NULL,
    sim_vfs_randomness,
    sim_vfs_sleep,
    sim_vfs_current_time,
    sim_vfs_get_last_error,
    NULL, NULL, NULL, NULL
};

int simfault_vfs_register(void) {
    memset(g_files, 0, sizeof(g_files));
    memset(&g_status, 0, sizeof(g_status));
    return sqlite3_vfs_register(&g_simfault_vfs, 0);
}

int simfault_has_open_handles(void) {
    return g_status.open_handles > 0;
}

int simfault_reset(void) {
    if (g_status.open_handles > 0) {
        return -1;
    }
    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        if (g_files[i].in_use) free_slot(&g_files[i]);
    }
    uint64_t next_gen = g_status.crash_gen + 1;
    memset(&g_status, 0, sizeof(g_status));
    g_status.crash_gen = next_gen;
    g_write_seq = 0;
    return 0;
}

void simfault_set_fault(uint64_t fail_at_io, SimFaultOp op, SimFaultErrno err) {
    g_status.fail_at_io = fail_at_io;
    g_status.fail_op = op;
    g_status.fail_errno = err;
}

void simfault_get_status(SimFaultStatus *out) {
    *out = g_status;
}

static uint64_t splitmix64(uint64_t *x) {
    uint64_t z = (*x += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}

static void apply_pending_op(SimFileSlot *s, const PendingOp *op) {
    if (op->kind == PEND_TRUNCATE) {
        size_t sz = (size_t)op->offset;
        if (sz < s->volatile_len) {
            s->volatile_len = sz;
        }
        return;
    }
    size_t off = (size_t)op->offset;
    size_t end = off + op->len;
    ensure_cap(&s->volatile_buf, &s->volatile_cap, end);
    if (off > s->volatile_len) {
        memset(s->volatile_buf + s->volatile_len, 0, off - s->volatile_len);
    }
    if (op->len > 0) {
        memcpy(s->volatile_buf + off, op->data, op->len);
    }
    if (end > s->volatile_len) {
        s->volatile_len = end;
    }
}

int simfault_crash(int mode, const char *path, uint64_t seed, uint64_t sector_idx, size_t good_bytes) {
    /* Freeze all pre-crash open handles immediately so cleanup/close cannot mutate post-crash disk */
    g_status.crash_gen++;

    int affected = 0;
    uint64_t rng = seed ? seed : 1;

    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        SimFileSlot *s = &g_files[i];
        if (!s->in_use) continue;

        /* Reclaim DELETEONCLOSE / anonymous temp files on power loss (never persist temp files) */
        if (s->delete_on_close) {
            if (s->open_refs == 0) {
                free_slot(s);
            } else {
                clear_pending(s);
                s->pending_delete = 1;
            }
            continue;
        }

        if (s->pending_delete) continue;
        if (path && path[0] != '\0' && strcmp(s->name, path) != 0) continue;

        if (mode == 0) {
            /* drop_unsynced: volatile reverts completely to durable */
            ensure_cap(&s->volatile_buf, &s->volatile_cap, s->durable_len);
            if (s->durable_len > 0) memcpy(s->volatile_buf, s->durable_buf, s->durable_len);
            s->volatile_len = s->durable_len;
            clear_pending(s);
            affected++;
        } else if (mode == 1) {
            /* reorder_subset: start from durable, select subset of pending ops, Fisher-Yates shuffle out of order, apply */
            ensure_cap(&s->volatile_buf, &s->volatile_cap, s->durable_len);
            if (s->durable_len > 0) memcpy(s->volatile_buf, s->durable_buf, s->durable_len);
            s->volatile_len = s->durable_len;

            if (s->pending_len > 0) {
                size_t *chosen = (size_t *)malloc(s->pending_len * sizeof(size_t));
                if (!chosen) abort();
                size_t n_chosen = 0;
                for (size_t k = 0; k < s->pending_len; k++) {
                    if ((splitmix64(&rng) & 1ULL) != 0) {
                        chosen[n_chosen++] = k;
                    }
                }
                for (size_t k = n_chosen; k > 1; k--) {
                    size_t j = (size_t)(splitmix64(&rng) % k);
                    size_t tmp = chosen[k - 1];
                    chosen[k - 1] = chosen[j];
                    chosen[j] = tmp;
                }
                for (size_t k = 0; k < n_chosen; k++) {
                    apply_pending_op(s, &s->pending[chosen[k]]);
                }
                free(chosen);
            }
            ensure_cap(&s->durable_buf, &s->durable_cap, s->volatile_len);
            if (s->volatile_len > 0) memcpy(s->durable_buf, s->volatile_buf, s->volatile_len);
            s->durable_len = s->volatile_len;
            clear_pending(s);
            affected++;
        } else if (mode == 2) {
            /* tear_sector: revert to durable, tear ONLY if good_bytes > 0 and a pending write overlaps sector_idx */
            size_t sec_start = (size_t)(sector_idx * SIMFAULT_SECTOR_SIZE);
            size_t sec_end = sec_start + SIMFAULT_SECTOR_SIZE;
            if (good_bytes > SIMFAULT_SECTOR_SIZE) good_bytes = SIMFAULT_SECTOR_SIZE;

            ensure_cap(&s->volatile_buf, &s->volatile_cap, s->durable_len);
            if (s->durable_len > 0) memcpy(s->volatile_buf, s->durable_buf, s->durable_len);
            s->volatile_len = s->durable_len;

            int tore = 0;
            if (good_bytes > 0) {
                for (size_t k = s->pending_len; k > 0; k--) {
                    PendingOp *pw = &s->pending[k - 1];
                    if (pw->kind != PEND_WRITE) continue;
                    size_t p_start = (size_t)pw->offset;
                    size_t p_end = p_start + pw->len;
                    if (p_end > sec_start && p_start < sec_end) {
                        size_t ov_start = (p_start > sec_start) ? p_start : sec_start;
                        size_t tear_limit = sec_start + good_bytes;
                        size_t ov_end = (p_end < tear_limit) ? p_end : tear_limit;
                        if (ov_end > ov_start) {
                            ensure_cap(&s->volatile_buf, &s->volatile_cap, ov_end);
                            if (ov_start > s->volatile_len) {
                                memset(s->volatile_buf + s->volatile_len, 0, ov_start - s->volatile_len);
                            }
                            memcpy(s->volatile_buf + ov_start, pw->data + (ov_start - p_start), ov_end - ov_start);
                            if (ov_end > s->volatile_len) s->volatile_len = ov_end;
                            tore = 1;
                        }
                        break;
                    }
                }
            }
            ensure_cap(&s->durable_buf, &s->durable_cap, s->volatile_len);
            if (s->volatile_len > 0) memcpy(s->durable_buf, s->volatile_buf, s->volatile_len);
            s->durable_len = s->volatile_len;
            clear_pending(s);
            if (tore) affected++;
        }
    }
    return affected;
}

static void print_json_str(FILE *out, const char *s) {
    fputc('"', out);
    for (const unsigned char *p = (const unsigned char *)s; *p; p++) {
        unsigned char c = *p;
        switch (c) {
            case '"':  fputs("\\\"", out); break;
            case '\\': fputs("\\\\", out); break;
            case '\b': fputs("\\b", out); break;
            case '\f': fputs("\\f", out); break;
            case '\n': fputs("\\n", out); break;
            case '\r': fputs("\\r", out); break;
            case '\t': fputs("\\t", out); break;
            default:
                if (c < 0x20) fprintf(out, "\\u%04x", (unsigned int)c);
                else fputc((int)c, out);
                break;
        }
    }
    fputc('"', out);
}

void simfault_print_files_json(FILE *out) {
    fputc('[', out);
    int first = 1;
    for (int i = 0; i < SIMFAULT_MAX_FILES; i++) {
        SimFileSlot *s = &g_files[i];
        if (!s->in_use || s->pending_delete) continue;
        if (!first) fputc(',', out);
        first = 0;
        fputs("{\"name\":", out);
        print_json_str(out, s->name);
        fprintf(out, ",\"durable_len\":%zu,\"volatile_len\":%zu,\"pending_writes\":%zu,\"delete_on_close\":%s,\"open_refs\":%d}",
                s->durable_len, s->volatile_len, s->pending_len,
                s->delete_on_close ? "true" : "false", s->open_refs);
    }
    fputc(']', out);
}

int simfault_read_durable(const char *path, uint8_t **out_buf, size_t *out_len) {
    SimFileSlot *s = find_slot(path);
    if (!s) return -1;
    uint8_t *copy = (uint8_t *)malloc(s->durable_len > 0 ? s->durable_len : 1);
    if (!copy) return -1;
    if (s->durable_len > 0) memcpy(copy, s->durable_buf, s->durable_len);
    *out_buf = copy;
    *out_len = s->durable_len;
    return 0;
}

int simfault_read_volatile(const char *path, uint8_t **out_buf, size_t *out_len) {
    SimFileSlot *s = find_slot(path);
    if (!s) return -1;
    uint8_t *copy = (uint8_t *)malloc(s->volatile_len > 0 ? s->volatile_len : 1);
    if (!copy) return -1;
    if (s->volatile_len > 0) memcpy(copy, s->volatile_buf, s->volatile_len);
    *out_buf = copy;
    *out_len = s->volatile_len;
    return 0;
}
