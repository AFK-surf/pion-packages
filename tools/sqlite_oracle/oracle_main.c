#include "sqlite3.h"
#include "sim_fault_vfs.h"

#include <ctype.h>
#include <inttypes.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* --- Dynamic string buffer --- */

typedef struct {
    char *data;
    size_t len;
    size_t cap;
} StrBuf;

static void sb_init(StrBuf *sb) {
    sb->cap = 128;
    sb->len = 0;
    sb->data = (char *)malloc(sb->cap);
    if (!sb->data) abort();
    sb->data[0] = '\0';
}

static void sb_reserve(StrBuf *sb, size_t extra) {
    if (sb->len + extra + 1 <= sb->cap) return;
    size_t next = sb->cap;
    while (next < sb->len + extra + 1) next *= 2;
    sb->data = (char *)realloc(sb->data, next);
    if (!sb->data) abort();
    sb->cap = next;
}

static void sb_putc(StrBuf *sb, char c) {
    sb_reserve(sb, 1);
    sb->data[sb->len++] = c;
    sb->data[sb->len] = '\0';
}

static void sb_puts(StrBuf *sb, const char *s) {
    size_t n = strlen(s);
    sb_reserve(sb, n);
    memcpy(sb->data + sb->len, s, n);
    sb->len += n;
    sb->data[sb->len] = '\0';
}

static void sb_free(StrBuf *sb) {
    free(sb->data);
    sb->data = NULL;
    sb->len = sb->cap = 0;
}

/* --- Strict UTF-8 validation --- */

static size_t utf8_char_len(const unsigned char *s, size_t rem) {
    if (rem == 0) return 0;
    unsigned char b0 = s[0];
    if (b0 < 0x80) return 1;
    if ((b0 & 0xE0) == 0xC0) {
        if (rem < 2 || (s[1] & 0xC0) != 0x80) return 0;
        uint32_t cp = ((uint32_t)(b0 & 0x1F) << 6) | (uint32_t)(s[1] & 0x3F);
        return (cp >= 0x80) ? 2 : 0;
    }
    if ((b0 & 0xF0) == 0xE0) {
        if (rem < 3 || (s[1] & 0xC0) != 0x80 || (s[2] & 0xC0) != 0x80) return 0;
        uint32_t cp = ((uint32_t)(b0 & 0x0F) << 12) | ((uint32_t)(s[1] & 0x3F) << 6) | (uint32_t)(s[2] & 0x3F);
        return (cp >= 0x800 && !(cp >= 0xD800 && cp <= 0xDFFF)) ? 3 : 0;
    }
    if ((b0 & 0xF8) == 0xF0) {
        if (rem < 4 || (s[1] & 0xC0) != 0x80 || (s[2] & 0xC0) != 0x80 || (s[3] & 0xC0) != 0x80) return 0;
        uint32_t cp = ((uint32_t)(b0 & 0x07) << 18) | ((uint32_t)(s[1] & 0x3F) << 12)
                    | ((uint32_t)(s[2] & 0x3F) << 6) | (uint32_t)(s[3] & 0x3F);
        return (cp >= 0x10000 && cp <= 0x10FFFF) ? 4 : 0;
    }
    return 0;
}

static int is_valid_utf8(const unsigned char *s, size_t len) {
    size_t i = 0;
    while (i < len) {
        size_t n = utf8_char_len(s + i, len - i);
        if (n == 0) return 0;
        i += n;
    }
    return 1;
}

/* --- JSON output helpers (100% valid UTF-8 guaranteed) --- */

static void sb_json_escaped(StrBuf *sb, const char *s, size_t len) {
    sb_putc(sb, '"');
    const unsigned char *u = (const unsigned char *)s;
    size_t i = 0;
    while (i < len) {
        unsigned char c = u[i];
        if (c < 0x80) {
            switch (c) {
                case '"':  sb_puts(sb, "\\\""); break;
                case '\\': sb_puts(sb, "\\\\"); break;
                case '\b': sb_puts(sb, "\\b"); break;
                case '\f': sb_puts(sb, "\\f"); break;
                case '\n': sb_puts(sb, "\\n"); break;
                case '\r': sb_puts(sb, "\\r"); break;
                case '\t': sb_puts(sb, "\\t"); break;
                default:
                    if (c < 0x20) {
                        char esc[8];
                        snprintf(esc, sizeof(esc), "\\u%04x", (unsigned int)c);
                        sb_puts(sb, esc);
                    } else {
                        sb_putc(sb, (char)c);
                    }
                    break;
            }
            i++;
        } else {
            size_t clen = utf8_char_len(u + i, len - i);
            if (clen > 0) {
                sb_reserve(sb, clen);
                memcpy(sb->data + sb->len, u + i, clen);
                sb->len += clen;
                sb->data[sb->len] = '\0';
                i += clen;
            } else {
                /* Replace any stray invalid UTF-8 byte in metadata/errmsg with U+FFFD */
                sb_puts(sb, "\\ufffd");
                i++;
            }
        }
    }
    sb_putc(sb, '"');
}

static void sb_json_hex(StrBuf *sb, const uint8_t *data, size_t len) {
    static const char hex[] = "0123456789abcdef";
    sb_reserve(sb, len * 2 + 2);
    sb_putc(sb, '"');
    for (size_t i = 0; i < len; i++) {
        sb->data[sb->len++] = hex[data[i] >> 4];
        sb->data[sb->len++] = hex[data[i] & 0x0f];
    }
    sb->data[sb->len] = '\0';
    sb_putc(sb, '"');
}

static void sb_json_value(StrBuf *sb, sqlite3_stmt *stmt, int col) {
    int t = sqlite3_column_type(stmt, col);
    char num[128];
    switch (t) {
        case SQLITE_NULL:
            sb_puts(sb, "{\"t\":\"null\"}");
            break;
        case SQLITE_INTEGER: {
            sqlite3_int64 v = sqlite3_column_int64(stmt, col);
            snprintf(num, sizeof(num), "{\"t\":\"int\",\"v\":%" PRId64 "}", (int64_t)v);
            sb_puts(sb, num);
            break;
        }
        case SQLITE_FLOAT: {
            double d = sqlite3_column_double(stmt, col);
            uint64_t bits = 0;
            memcpy(&bits, &d, sizeof(bits));
            if (isnan(d) || isinf(d)) {
                snprintf(num, sizeof(num), "{\"t\":\"real\",\"bits\":\"%016" PRIx64 "\",\"v\":null}", bits);
            } else {
                snprintf(num, sizeof(num), "{\"t\":\"real\",\"bits\":\"%016" PRIx64 "\",\"v\":%.17g}", bits, d);
            }
            sb_puts(sb, num);
            break;
        }
        case SQLITE_TEXT: {
            const unsigned char *txt = sqlite3_column_text(stmt, col);
            int n = sqlite3_column_bytes(stmt, col);
            size_t len = (size_t)(n > 0 ? n : 0);
            if (is_valid_utf8(txt ? txt : (const unsigned char *)"", len)) {
                sb_puts(sb, "{\"t\":\"text\",\"v\":");
                sb_json_escaped(sb, txt ? (const char *)txt : "", len);
                sb_putc(sb, '}');
            } else {
                sb_puts(sb, "{\"t\":\"text\",\"utf8\":false,\"hex\":");
                sb_json_hex(sb, txt, len);
                sb_putc(sb, '}');
            }
            break;
        }
        case SQLITE_BLOB: {
            const uint8_t *blob = (const uint8_t *)sqlite3_column_blob(stmt, col);
            int n = sqlite3_column_bytes(stmt, col);
            sb_puts(sb, "{\"t\":\"blob\",\"hex\":");
            sb_json_hex(sb, blob, (size_t)(n > 0 ? n : 0));
            sb_putc(sb, '}');
            break;
        }
        default:
            sb_puts(sb, "{\"t\":\"unknown\"}");
            break;
    }
}

static void json_print_escaped(FILE *out, const char *s, size_t len) {
    StrBuf sb;
    sb_init(&sb);
    sb_json_escaped(&sb, s, len);
    fwrite(sb.data, 1, sb.len, out);
    sb_free(&sb);
}

static void json_print_cstr(FILE *out, const char *s) {
    if (!s) fputs("null", out);
    else json_print_escaped(out, s, strlen(s));
}

static void json_print_hex(FILE *out, const uint8_t *data, size_t len) {
    StrBuf sb;
    sb_init(&sb);
    sb_json_hex(&sb, data, len);
    fwrite(sb.data, 1, sb.len, out);
    sb_free(&sb);
}

/* --- Strict full-line JSON validator & parser --- */

static const char *skip_ws(const char *p) {
    while (*p && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')) p++;
    return p;
}

static int parse_hex4(const char *p, uint32_t *out) {
    uint32_t v = 0;
    for (int i = 0; i < 4; i++) {
        char h = p[i];
        v <<= 4;
        if (h >= '0' && h <= '9') v |= (uint32_t)(h - '0');
        else if (h >= 'a' && h <= 'f') v |= (uint32_t)(h - 'a' + 10);
        else if (h >= 'A' && h <= 'F') v |= (uint32_t)(h - 'A' + 10);
        else return 0;
    }
    *out = v;
    return 1;
}

static int append_utf8_cp(StrBuf *sb, uint32_t cp) {
    if (cp == 0) return 0; /* Reject embedded NUL */
    if (cp < 0x80) {
        sb_putc(sb, (char)cp);
    } else if (cp < 0x800) {
        sb_putc(sb, (char)(0xC0 | (cp >> 6)));
        sb_putc(sb, (char)(0x80 | (cp & 0x3F)));
    } else if (cp < 0x10000) {
        sb_putc(sb, (char)(0xE0 | (cp >> 12)));
        sb_putc(sb, (char)(0x80 | ((cp >> 6) & 0x3F)));
        sb_putc(sb, (char)(0x80 | (cp & 0x3F)));
    } else if (cp <= 0x10FFFF) {
        sb_putc(sb, (char)(0xF0 | (cp >> 18)));
        sb_putc(sb, (char)(0x80 | ((cp >> 12) & 0x3F)));
        sb_putc(sb, (char)(0x80 | ((cp >> 6) & 0x3F)));
        sb_putc(sb, (char)(0x80 | (cp & 0x3F)));
    } else {
        return 0;
    }
    return 1;
}

static int parse_json_string(const char **pp, char **out_str, size_t *out_len) {
    const char *p = skip_ws(*pp);
    if (*p != '"') return 0;
    p++;
    StrBuf sb;
    sb_init(&sb);
    while (*p && *p != '"') {
        unsigned char c = (unsigned char)*p++;
        if (c < 0x20) {
            sb_free(&sb);
            return 0;
        }
        if (c == '\\') {
            if (!*p) {
                sb_free(&sb);
                return 0;
            }
            char esc = *p++;
            switch (esc) {
                case '"':  sb_putc(&sb, '"'); break;
                case '\\': sb_putc(&sb, '\\'); break;
                case '/':  sb_putc(&sb, '/'); break;
                case 'b':  sb_putc(&sb, '\b'); break;
                case 'f':  sb_putc(&sb, '\f'); break;
                case 'n':  sb_putc(&sb, '\n'); break;
                case 'r':  sb_putc(&sb, '\r'); break;
                case 't':  sb_putc(&sb, '\t'); break;
                case 'u': {
                    uint32_t u1 = 0;
                    if (!parse_hex4(p, &u1)) {
                        sb_free(&sb);
                        return 0;
                    }
                    p += 4;
                    uint32_t cp = u1;
                    if (u1 >= 0xD800 && u1 <= 0xDBFF) {
                        if (p[0] != '\\' || p[1] != 'u') {
                            sb_free(&sb);
                            return 0;
                        }
                        uint32_t u2 = 0;
                        if (!parse_hex4(p + 2, &u2) || u2 < 0xDC00 || u2 > 0xDFFF) {
                            sb_free(&sb);
                            return 0;
                        }
                        p += 6;
                        cp = 0x10000 + (((u1 - 0xD800) << 10) | (u2 - 0xDC00));
                    } else if (u1 >= 0xDC00 && u1 <= 0xDFFF) {
                        sb_free(&sb);
                        return 0;
                    }
                    if (!append_utf8_cp(&sb, cp)) {
                        sb_free(&sb);
                        return 0;
                    }
                    break;
                }
                default:
                    sb_free(&sb);
                    return 0;
            }
        } else {
            sb_putc(&sb, (char)c);
        }
    }
    if (*p != '"') {
        sb_free(&sb);
        return 0;
    }
    p++;
    *pp = p;
    if (out_str) {
        *out_str = sb.data;
    } else {
        sb_free(&sb);
    }
    if (out_len) *out_len = sb.len;
    return 1;
}

static const char *validate_json_value(const char *p, int depth) {
    if (depth > 64) return NULL;
    p = skip_ws(p);
    if (!*p) return NULL;
    if (*p == '"') {
        if (!parse_json_string(&p, NULL, NULL)) return NULL;
        return p;
    }
    if (*p == '{') {
        p = skip_ws(p + 1);
        if (*p == '}') return p + 1;
        while (1) {
            if (!parse_json_string(&p, NULL, NULL)) return NULL;
            p = skip_ws(p);
            if (*p != ':') return NULL;
            p = validate_json_value(p + 1, depth + 1);
            if (!p) return NULL;
            p = skip_ws(p);
            if (*p == '}') return p + 1;
            if (*p != ',') return NULL;
            p = skip_ws(p + 1);
        }
    }
    if (*p == '[') {
        p = skip_ws(p + 1);
        if (*p == ']') return p + 1;
        while (1) {
            p = validate_json_value(p, depth + 1);
            if (!p) return NULL;
            p = skip_ws(p);
            if (*p == ']') return p + 1;
            if (*p != ',') return NULL;
            p = skip_ws(p + 1);
        }
    }
    if (strncmp(p, "true", 4) == 0) return p + 4;
    if (strncmp(p, "false", 5) == 0) return p + 5;
    if (strncmp(p, "null", 4) == 0) return p + 4;
    if (*p == '-' || isdigit((unsigned char)*p)) {
        if (*p == '-') p++;
        if (*p == '0') {
            p++;
        } else if (isdigit((unsigned char)*p)) {
            while (isdigit((unsigned char)*p)) p++;
        } else {
            return NULL;
        }
        if (*p == '.') {
            p++;
            if (!isdigit((unsigned char)*p)) return NULL;
            while (isdigit((unsigned char)*p)) p++;
        }
        if (*p == 'e' || *p == 'E') {
            p++;
            if (*p == '+' || *p == '-') p++;
            if (!isdigit((unsigned char)*p)) return NULL;
            while (isdigit((unsigned char)*p)) p++;
        }
        return p;
    }
    return NULL;
}

static int validate_whole_json_object(const char *line) {
    const char *p = skip_ws(line);
    if (*p != '{') return 0;
    const char *end = validate_json_value(p, 0);
    if (!end) return 0;
    end = skip_ws(end);
    return (*end == '\0');
}

static const char *json_find_key(const char *obj, const char *key) {
    const char *p = skip_ws(obj);
    if (*p != '{') return NULL;
    p++;
    while (*p) {
        p = skip_ws(p);
        if (*p == '}') return NULL;
        char *k = NULL;
        if (!parse_json_string(&p, &k, NULL)) return NULL;
        p = skip_ws(p);
        if (*p != ':') {
            free(k);
            return NULL;
        }
        p = skip_ws(p + 1);
        if (strcmp(k, key) == 0) {
            free(k);
            return p;
        }
        free(k);
        p = validate_json_value(p, 0);
        if (!p) return NULL;
        p = skip_ws(p);
        if (*p == ',') p++;
        else if (*p != '}') return NULL;
    }
    return NULL;
}

static int json_get_string_strict(const char *obj, const char *key, char **out_str) {
    *out_str = NULL;
    const char *v = json_find_key(obj, key);
    if (!v) return 0;
    if (*v != '"') return -1;
    if (!parse_json_string(&v, out_str, NULL)) return -1;
    return 1;
}

static int64_t json_get_int(const char *obj, const char *key, int64_t def_val) {
    const char *v = json_find_key(obj, key);
    if (!v) return def_val;
    if (*v == '-' || isdigit((unsigned char)*v)) {
        return strtoll(v, NULL, 10);
    }
    return def_val;
}

static int json_get_bool(const char *obj, const char *key, int def_val) {
    const char *v = json_find_key(obj, key);
    if (!v) return def_val;
    if (strncmp(v, "true", 4) == 0) return 1;
    if (strncmp(v, "false", 5) == 0) return 0;
    return def_val;
}

/* --- SQL Execution --- */

static int cmp_cstr_ptr(const void *a, const void *b) {
    const char *sa = *(const char *const *)a;
    const char *sb = *(const char *const *)b;
    return strcmp(sa, sb);
}

static int exec_sql_json(FILE *out, sqlite3 *db, const char *sql, int sort_rows) {
    const char *tail = sql;
    fputs("[", out);
    int first_stmt = 1;
    int overall_rc = SQLITE_OK;

    while (tail && *tail) {
        while (*tail && isspace((unsigned char)*tail)) tail++;
        if (!*tail) break;

        sqlite3_stmt *stmt = NULL;
        const char *next_tail = NULL;
        int rc = sqlite3_prepare_v2(db, tail, -1, &stmt, &next_tail);
        if (!first_stmt) fputc(',', out);
        first_stmt = 0;

        if (rc != SQLITE_OK) {
            overall_rc = rc;
            int ext_rc = sqlite3_extended_errcode(db);
            fprintf(out, "{\"rc\":%d,\"extended_rc\":%d,\"errmsg\":", rc & 0xff, ext_rc);
            json_print_cstr(out, sqlite3_errmsg(db));
            fprintf(out, ",\"columns\":[],\"rows\":[],\"changes\":%" PRId64 ",\"total_changes\":%" PRId64 ",\"last_insert_rowid\":%" PRId64 ",\"autocommit\":%d}",
                    (int64_t)sqlite3_changes64(db),
                    (int64_t)sqlite3_total_changes64(db),
                    (int64_t)sqlite3_last_insert_rowid(db),
                    sqlite3_get_autocommit(db));
            break;
        }
        if (!stmt) {
            fprintf(out, "{\"rc\":0,\"extended_rc\":0,\"errmsg\":null,\"columns\":[],\"rows\":[],\"changes\":0,\"total_changes\":%" PRId64 ",\"last_insert_rowid\":%" PRId64 ",\"autocommit\":%d}",
                    (int64_t)sqlite3_total_changes64(db),
                    (int64_t)sqlite3_last_insert_rowid(db),
                    sqlite3_get_autocommit(db));
            tail = next_tail;
            continue;
        }

        int ncols = sqlite3_column_count(stmt);
        fputs("{\"columns\":[", out);
        for (int c = 0; c < ncols; c++) {
            if (c > 0) fputc(',', out);
            json_print_cstr(out, sqlite3_column_name(stmt, c));
        }
        fputs("],\"rows\":[", out);

        int step_rc = SQLITE_DONE;
        if (sort_rows) {
            char **rows = NULL;
            size_t nrows = 0, rcap = 0;
            while ((step_rc = sqlite3_step(stmt)) == SQLITE_ROW) {
                StrBuf rsb;
                sb_init(&rsb);
                sb_putc(&rsb, '[');
                for (int c = 0; c < ncols; c++) {
                    if (c > 0) sb_putc(&rsb, ',');
                    sb_json_value(&rsb, stmt, c);
                }
                sb_putc(&rsb, ']');
                if (nrows == rcap) {
                    rcap = (rcap == 0) ? 16 : rcap * 2;
                    rows = (char **)realloc(rows, rcap * sizeof(char *));
                    if (!rows) abort();
                }
                rows[nrows++] = rsb.data;
            }
            if (nrows > 1) {
                qsort(rows, nrows, sizeof(char *), cmp_cstr_ptr);
            }
            for (size_t i = 0; i < nrows; i++) {
                if (i > 0) fputc(',', out);
                fputs(rows[i], out);
                free(rows[i]);
            }
            free(rows);
        } else {
            int first_row = 1;
            while ((step_rc = sqlite3_step(stmt)) == SQLITE_ROW) {
                if (!first_row) fputc(',', out);
                first_row = 0;
                StrBuf rsb;
                sb_init(&rsb);
                sb_putc(&rsb, '[');
                for (int c = 0; c < ncols; c++) {
                    if (c > 0) sb_putc(&rsb, ',');
                    sb_json_value(&rsb, stmt, c);
                }
                sb_putc(&rsb, ']');
                fwrite(rsb.data, 1, rsb.len, out);
                sb_free(&rsb);
            }
        }
        fputc(']', out);

        int fin_rc = sqlite3_finalize(stmt);
        int final_rc = (step_rc == SQLITE_DONE) ? fin_rc : step_rc;
        int ext_rc = (final_rc == SQLITE_OK) ? SQLITE_OK : sqlite3_extended_errcode(db);
        const char *errmsg = (final_rc == SQLITE_OK) ? NULL : sqlite3_errmsg(db);

        fprintf(out, ",\"rc\":%d,\"extended_rc\":%d,\"errmsg\":", final_rc & 0xff, ext_rc);
        json_print_cstr(out, errmsg);
        fprintf(out, ",\"changes\":%" PRId64 ",\"total_changes\":%" PRId64 ",\"last_insert_rowid\":%" PRId64 ",\"autocommit\":%d}",
                (int64_t)sqlite3_changes64(db),
                (int64_t)sqlite3_total_changes64(db),
                (int64_t)sqlite3_last_insert_rowid(db),
                sqlite3_get_autocommit(db));

        if (final_rc != SQLITE_OK) {
            overall_rc = final_rc;
            break;
        }
        tail = next_tail;
    }
    fputs("]", out);
    return overall_rc;
}

static void sb_append_quoted_ident(StrBuf *sb, const char *ident) {
    sb_putc(sb, '"');
    for (const char *p = ident; *p; p++) {
        if (*p == '"') sb_puts(sb, "\"\"");
        else sb_putc(sb, *p);
    }
    sb_putc(sb, '"');
}

static const char *table_rowid_alias(sqlite3 *db, const char *tname, int *err_out) {
    *err_out = 0;
    if (strcmp(tname, "sqlite_sequence") == 0) return NULL;

    /* 1. Determine WITHOUT ROWID via PRAGMA main.table_list (col 1 = name, col 4 = wr) */
    sqlite3_stmt *tl = NULL;
    int rc = sqlite3_prepare_v2(db, "PRAGMA main.table_list;", -1, &tl, NULL);
    if (rc != SQLITE_OK) {
        *err_out = 1;
        return NULL;
    }
    int found = 0;
    int is_wr = 0;
    int step_rc;
    while ((step_rc = sqlite3_step(tl)) == SQLITE_ROW) {
        const char *name = (const char *)sqlite3_column_text(tl, 1);
        if (name && strcmp(name, tname) == 0) {
            found = 1;
            is_wr = sqlite3_column_int(tl, 4);
            break;
        }
    }
    int fin_rc = sqlite3_finalize(tl);
    if ((step_rc != SQLITE_ROW && step_rc != SQLITE_DONE) || fin_rc != SQLITE_OK) {
        *err_out = 1;
        return NULL;
    }
    if (!found || is_wr) return NULL;

    /* 2. Check PRAGMA main.table_xinfo("tname") (includes GENERATED virtual/stored columns) for shadowed rowid aliases */
    StrBuf q;
    sb_init(&q);
    sb_puts(&q, "PRAGMA main.table_xinfo(");
    sb_append_quoted_ident(&q, tname);
    sb_puts(&q, ");");
    sqlite3_stmt *ti = NULL;
    rc = sqlite3_prepare_v2(db, q.data, -1, &ti, NULL);
    sb_free(&q);
    if (rc != SQLITE_OK) {
        *err_out = 1;
        return NULL;
    }
    int has_rowid = 0, has_urowid = 0, has_oid = 0;
    while ((step_rc = sqlite3_step(ti)) == SQLITE_ROW) {
        const char *cname = (const char *)sqlite3_column_text(ti, 1);
        if (!cname) continue;
        if (sqlite3_stricmp(cname, "rowid") == 0) has_rowid = 1;
        else if (sqlite3_stricmp(cname, "_rowid_") == 0) has_urowid = 1;
        else if (sqlite3_stricmp(cname, "oid") == 0) has_oid = 1;
    }
    fin_rc = sqlite3_finalize(ti);
    if (step_rc != SQLITE_DONE || fin_rc != SQLITE_OK) {
        *err_out = 1;
        return NULL;
    }
    if (!has_rowid) return "rowid";
    if (!has_urowid) return "_rowid_";
    if (!has_oid) return "oid";
    return NULL;
}

static void inspect_db_json(FILE *out, const char *path, const char *vfs, int readonly) {
    sqlite3 *db = NULL;
    int flags = readonly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE;
    const char *vfs_name = (vfs && strcmp(vfs, "default") != 0 && vfs[0] != '\0') ? vfs : NULL;
    int is_simfault = (vfs_name && strcmp(vfs_name, "simfault") == 0);
    uint64_t faults_before = 0;
    if (is_simfault) {
        SimFaultStatus st0;
        simfault_get_status(&st0);
        faults_before = st0.injected_faults;
    }
    int rc = sqlite3_open_v2(path, &db, flags, vfs_name);
    if (rc != SQLITE_OK) {
        fprintf(out, "{\"ok\":false,\"dump_ok\":false,\"rc\":%d,\"errmsg\":", rc & 0xff);
        json_print_cstr(out, db ? sqlite3_errmsg(db) : "open failed");
        fputs("}\n", out);
        if (db) sqlite3_close(db);
        return;
    }
    sqlite3_extended_result_codes(db, 1);

    /* Enumerate user tables AND sqlite_sequence (if present) using literal prefix check */
    char **tnames = NULL;
    size_t ntables = 0, tcap = 0;
    sqlite3_stmt *tbl_stmt = NULL;
    int enum_rc = sqlite3_prepare_v2(
        db,
        "SELECT name FROM sqlite_schema WHERE type='table' "
        "AND (substr(name, 1, 7) != 'sqlite_' OR name = 'sqlite_sequence') ORDER BY name;",
        -1, &tbl_stmt, NULL);
    if (enum_rc != SQLITE_OK) {
        fprintf(out, "{\"ok\":false,\"dump_ok\":false,\"rc\":%d,\"errmsg\":", enum_rc & 0xff);
        json_print_cstr(out, sqlite3_errmsg(db));
        fputs("}\n", out);
        sqlite3_close(db);
        return;
    }
    int step_rc;
    while ((step_rc = sqlite3_step(tbl_stmt)) == SQLITE_ROW) {
        const char *tn = (const char *)sqlite3_column_text(tbl_stmt, 0);
        if (!tn) continue;
        if (ntables == tcap) {
            tcap = (tcap == 0) ? 16 : tcap * 2;
            tnames = (char **)realloc(tnames, tcap * sizeof(char *));
            if (!tnames) abort();
        }
        tnames[ntables++] = strdup(tn);
    }
    int fin_rc = sqlite3_finalize(tbl_stmt);
    int final_enum_rc = (step_rc == SQLITE_DONE) ? fin_rc : step_rc;
    if (final_enum_rc != SQLITE_OK) {
        for (size_t i = 0; i < ntables; i++) free(tnames[i]);
        free(tnames);
        fprintf(out, "{\"ok\":false,\"dump_ok\":false,\"rc\":%d,\"errmsg\":", final_enum_rc & 0xff);
        json_print_cstr(out, sqlite3_errmsg(db));
        fputs("}\n", out);
        sqlite3_close(db);
        return;
    }

    int dump_err = 0;
    fputs("{\"ok\":true,\"integrity_check\":", out);
    if (exec_sql_json(out, db, "PRAGMA integrity_check;", 0) != SQLITE_OK) dump_err = 1;
    fputs(",\"foreign_key_check\":", out);
    if (exec_sql_json(out, db, "PRAGMA foreign_key_check;", 0) != SQLITE_OK) dump_err = 1;
    fputs(",\"user_version\":", out);
    if (exec_sql_json(out, db, "PRAGMA user_version;", 0) != SQLITE_OK) dump_err = 1;
    fputs(",\"application_id\":", out);
    if (exec_sql_json(out, db, "PRAGMA application_id;", 0) != SQLITE_OK) dump_err = 1;
    fputs(",\"schema\":", out);
    if (exec_sql_json(out, db,
            "SELECT type, name, tbl_name, sql FROM sqlite_schema "
            "WHERE substr(name, 1, 7) != 'sqlite_' OR name = 'sqlite_sequence' ORDER BY type, name;", 0) != SQLITE_OK) {
        dump_err = 1;
    }

    fputs(",\"tables\":{", out);
    for (size_t i = 0; i < ntables; i++) {
        if (i > 0) fputc(',', out);
        json_print_cstr(out, tnames[i]);
        fputc(':', out);

        StrBuf q;
        sb_init(&q);
        int meta_err = 0;
        const char *rw_alias = table_rowid_alias(db, tnames[i], &meta_err);
        if (meta_err) dump_err = 1;
        if (rw_alias) {
            sb_puts(&q, "SELECT ");
            sb_puts(&q, rw_alias);
            sb_puts(&q, " AS ");
            sb_puts(&q, rw_alias);
            sb_puts(&q, ", * FROM ");
        } else {
            sb_puts(&q, "SELECT * FROM ");
        }
        sb_append_quoted_ident(&q, tnames[i]);
        sb_putc(&q, ';');
        if (exec_sql_json(out, db, q.data, 1) != SQLITE_OK) {
            dump_err = 1;
        }
        sb_free(&q);
        free(tnames[i]);
    }
    free(tnames);
    if (is_simfault) {
        SimFaultStatus st1;
        simfault_get_status(&st1);
        if (st1.injected_faults > faults_before) dump_err = 1;
    }
    fprintf(out, "},\"dump_ok\":%s}\n", dump_err ? "false" : "true");
    sqlite3_close(db);
}

int main(void) {
    if (simfault_vfs_register() != SQLITE_OK) {
        fprintf(stderr, "failed to register simfault VFS\n");
        return 1;
    }

    sqlite3 *db = NULL;
    int db_is_simfault = 0;
    size_t line_cap = 65536;
    char *line = (char *)malloc(line_cap);
    if (!line) return 1;

    while (1) {
        size_t len = 0;
        int ch;
        int saw_nul = 0;
        while ((ch = fgetc(stdin)) != EOF) {
            if (ch == '\n') break;
            if (ch == '\0') saw_nul = 1;
            if (len + 2 > line_cap) {
                line_cap *= 2;
                line = (char *)realloc(line, line_cap);
                if (!line) abort();
            }
            line[len++] = (char)ch;
        }
        if (ch == EOF && len == 0) break;
        line[len] = '\0';
        if (saw_nul) {
            fputs("{\"ok\":false,\"errmsg\":\"embedded NUL byte in request\"}\n", stdout);
            fflush(stdout);
            continue;
        }
        if (!is_valid_utf8((const unsigned char *)line, len)) {
            fputs("{\"ok\":false,\"errmsg\":\"invalid UTF-8 in request\"}\n", stdout);
            fflush(stdout);
            continue;
        }
        const char *p = skip_ws(line);
        if (*p == '\0') continue;

        /* Strict whole-line JSON pre-validation BEFORE executing any command (zero side effects on malformed JSON) */
        if (!validate_whole_json_object(p)) {
            fputs("{\"ok\":false,\"errmsg\":\"malformed JSON request\"}\n", stdout);
            fflush(stdout);
            continue;
        }

        char *cmd = NULL;
        if (json_get_string_strict(p, "cmd", &cmd) != 1 || !cmd) {
            fputs("{\"ok\":false,\"errmsg\":\"missing or invalid cmd\"}\n", stdout);
            fflush(stdout);
            free(cmd);
            continue;
        }

        if (strcmp(cmd, "version") == 0) {
            fputs("{\"ok\":true,\"version\":", stdout);
            json_print_cstr(stdout, sqlite3_libversion());
            fprintf(stdout, ",\"version_number\":%d,\"source_id\":", sqlite3_libversion_number());
            json_print_cstr(stdout, sqlite3_sourceid());
            fputs(",\"compile_options\":[", stdout);
            for (int i = 0; ; i++) {
                const char *opt = sqlite3_compileoption_get(i);
                if (!opt) break;
                if (i > 0) fputc(',', stdout);
                json_print_cstr(stdout, opt);
            }
            fputs("]}\n", stdout);
        } else if (strcmp(cmd, "open") == 0) {
            char *path = NULL, *vfs = NULL, *flags_s = NULL;
            if (json_get_string_strict(p, "path", &path) < 0 ||
                json_get_string_strict(p, "vfs", &vfs) < 0 ||
                json_get_string_strict(p, "flags", &flags_s) < 0) {
                fputs("{\"ok\":false,\"errmsg\":\"malformed open parameter\"}\n", stdout);
            } else {
                if (db) {
                    sqlite3_close(db);
                    db = NULL;
                    db_is_simfault = 0;
                }
                int flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE;
                if (flags_s && strcmp(flags_s, "ro") == 0) flags = SQLITE_OPEN_READONLY;
                else if (flags_s && strcmp(flags_s, "rw") == 0) flags = SQLITE_OPEN_READWRITE;
                const char *vfs_name = (vfs && strcmp(vfs, "default") != 0 && vfs[0] != '\0') ? vfs : NULL;
                int rc = sqlite3_open_v2(path ? path : ":memory:", &db, flags, vfs_name);
                if (rc != SQLITE_OK) {
                    fprintf(stdout, "{\"ok\":false,\"rc\":%d,\"errmsg\":", rc & 0xff);
                    json_print_cstr(stdout, db ? sqlite3_errmsg(db) : "open failed");
                    fputs("}\n", stdout);
                    if (db) {
                        sqlite3_close(db);
                        db = NULL;
                    }
                } else {
                    sqlite3_extended_result_codes(db, 1);
                    db_is_simfault = (vfs_name && strcmp(vfs_name, "simfault") == 0) ? 1 : 0;
                    fputs("{\"ok\":true}\n", stdout);
                }
            }
            free(path);
            free(vfs);
            free(flags_s);
        } else if (strcmp(cmd, "close") == 0) {
            if (db) {
                int rc = sqlite3_close(db);
                db = NULL;
                db_is_simfault = 0;
                fprintf(stdout, "{\"ok\":%s,\"rc\":%d}\n", rc == SQLITE_OK ? "true" : "false", rc & 0xff);
            } else {
                fputs("{\"ok\":true,\"rc\":0}\n", stdout);
            }
        } else if (strcmp(cmd, "exec") == 0) {
            char *sql = NULL;
            int sr = json_get_string_strict(p, "sql", &sql);
            if (!db) {
                fputs("{\"ok\":false,\"errmsg\":\"no database open\"}\n", stdout);
            } else if (sr != 1) {
                fputs("{\"ok\":false,\"errmsg\":\"missing or invalid sql\"}\n", stdout);
            } else {
                fputs("{\"ok\":true,\"results\":", stdout);
                exec_sql_json(stdout, db, sql, 0);
                fputs("}\n", stdout);
            }
            free(sql);
        } else if (strcmp(cmd, "exec_batch") == 0) {
            if (!db) {
                fputs("{\"ok\":false,\"errmsg\":\"no database open\"}\n", stdout);
            } else {
                const char *arr = json_find_key(p, "stmts");
                if (!arr || *arr != '[') {
                    fputs("{\"ok\":false,\"errmsg\":\"missing stmts array\"}\n", stdout);
                } else {
                    arr++;
                    char **stmts = NULL;
                    size_t nstmts = 0, scap = 0;
                    int parse_ok = 1;
                    while (1) {
                        arr = skip_ws(arr);
                        if (*arr == ']') {
                            arr++;
                            break;
                        }
                        char *s = NULL;
                        if (!parse_json_string(&arr, &s, NULL)) {
                            parse_ok = 0;
                            break;
                        }
                        if (nstmts == scap) {
                            scap = (scap == 0) ? 16 : scap * 2;
                            stmts = (char **)realloc(stmts, scap * sizeof(char *));
                            if (!stmts) abort();
                        }
                        stmts[nstmts++] = s;
                        arr = skip_ws(arr);
                        if (*arr == ',') arr++;
                        else if (*arr != ']') {
                            parse_ok = 0;
                            break;
                        }
                    }
                    if (!parse_ok) {
                        fputs("{\"ok\":false,\"errmsg\":\"stmts must be an array of strings\"}\n", stdout);
                    } else {
                        fputs("{\"ok\":true,\"batch\":[", stdout);
                        for (size_t i = 0; i < nstmts; i++) {
                            if (i > 0) fputc(',', stdout);
                            exec_sql_json(stdout, db, stmts[i], 0);
                        }
                        fputs("]}\n", stdout);
                    }
                    for (size_t i = 0; i < nstmts; i++) free(stmts[i]);
                    free(stmts);
                }
            }
        } else if (strcmp(cmd, "inspect_db") == 0) {
            char *path = NULL, *vfs = NULL;
            int pr = json_get_string_strict(p, "path", &path);
            int vr = json_get_string_strict(p, "vfs", &vfs);
            int readonly = json_get_bool(p, "readonly", 0);
            if (pr != 1 || vr < 0) {
                fputs("{\"ok\":false,\"errmsg\":\"missing or invalid path/vfs\"}\n", stdout);
            } else if (vfs && strcmp(vfs, "simfault") == 0 && (db_is_simfault || simfault_has_open_handles())) {
                fputs("{\"ok\":false,\"errmsg\":\"cannot inspect_db on simfault while a simfault connection is open\"}\n", stdout);
            } else {
                inspect_db_json(stdout, path, vfs, readonly);
            }
            free(path);
            free(vfs);
        } else if (strcmp(cmd, "simfault_reset") == 0) {
            if (db != NULL || simfault_has_open_handles()) {
                fputs("{\"ok\":false,\"errmsg\":\"cannot reset simfault while connection or VFS handles are open\"}\n", stdout);
            } else if (simfault_reset() != 0) {
                fputs("{\"ok\":false,\"errmsg\":\"cannot reset simfault while VFS handles are open\"}\n", stdout);
            } else {
                fputs("{\"ok\":true}\n", stdout);
            }
        } else if (strcmp(cmd, "simfault_config") == 0) {
            uint64_t fail_at = (uint64_t)json_get_int(p, "fail_at_io", 0);
            char *op_s = NULL, *err_s = NULL;
            if (json_get_string_strict(p, "fail_op", &op_s) < 0 ||
                json_get_string_strict(p, "fail_errno", &err_s) < 0) {
                fputs("{\"ok\":false,\"errmsg\":\"malformed simfault_config\"}\n", stdout);
            } else {
                SimFaultOp op = SIMFAULT_OP_ANY;
                int cfg_ok = 1;
                if (op_s) {
                    if (strcmp(op_s, "any") == 0) op = SIMFAULT_OP_ANY;
                    else if (strcmp(op_s, "read") == 0) op = SIMFAULT_OP_READ;
                    else if (strcmp(op_s, "write") == 0) op = SIMFAULT_OP_WRITE;
                    else if (strcmp(op_s, "sync") == 0) op = SIMFAULT_OP_SYNC;
                    else if (strcmp(op_s, "none") == 0) op = SIMFAULT_OP_NONE;
                    else cfg_ok = 0;
                }
                SimFaultErrno err = SIMFAULT_ERR_EIO;
                if (err_s) {
                    if (strcmp(err_s, "EIO") == 0) err = SIMFAULT_ERR_EIO;
                    else if (strcmp(err_s, "ENOSPC") == 0) err = SIMFAULT_ERR_ENOSPC;
                    else cfg_ok = 0;
                }
                if (!cfg_ok) {
                    fputs("{\"ok\":false,\"errmsg\":\"unknown fail_op or fail_errno\"}\n", stdout);
                } else {
                    simfault_set_fault(fail_at, op, err);
                    fputs("{\"ok\":true}\n", stdout);
                }
            }
            free(op_s);
            free(err_s);
        } else if (strcmp(cmd, "simfault_crash") == 0) {
            char *mode_s = NULL, *path = NULL;
            if (json_get_string_strict(p, "mode", &mode_s) < 0 ||
                json_get_string_strict(p, "path", &path) < 0) {
                fputs("{\"ok\":false,\"errmsg\":\"malformed simfault_crash\"}\n", stdout);
            } else {
                uint64_t seed = (uint64_t)json_get_int(p, "seed", 1);
                uint64_t sector = (uint64_t)json_get_int(p, "sector", 0);
                size_t good_bytes = (size_t)json_get_int(p, "good_bytes", 256);
                int mode = 0;
                int mode_ok = 1;
                if (mode_s) {
                    if (strcmp(mode_s, "drop_unsynced") == 0) mode = 0;
                    else if (strcmp(mode_s, "reorder_subset") == 0) mode = 1;
                    else if (strcmp(mode_s, "tear_sector") == 0) mode = 2;
                    else mode_ok = 0;
                }
                if (!mode_ok) {
                    fputs("{\"ok\":false,\"errmsg\":\"unknown crash mode\"}\n", stdout);
                } else {
                    /* 1. Freeze disk & apply power-loss crash FIRST (detaches all open VFS handles) */
                    int affected = simfault_crash(mode, path, seed, sector, good_bytes);
                    /* 2. Tear down pre-crash connection so it can never commit; recovery must open a fresh conn */
                    if (db) {
                        sqlite3_close_v2(db);
                        db = NULL;
                        db_is_simfault = 0;
                    }
                    fprintf(stdout, "{\"ok\":true,\"affected\":%d}\n", affected);
                }
            }
            free(mode_s);
            free(path);
        } else if (strcmp(cmd, "simfault_read_durable") == 0 || strcmp(cmd, "simfault_read_volatile") == 0) {
            char *path = NULL;
            if (json_get_string_strict(p, "path", &path) != 1) {
                fputs("{\"ok\":false,\"errmsg\":\"missing path\"}\n", stdout);
            } else {
                uint8_t *buf = NULL;
                size_t blen = 0;
                int r = (strcmp(cmd, "simfault_read_durable") == 0)
                    ? simfault_read_durable(path, &buf, &blen)
                    : simfault_read_volatile(path, &buf, &blen);
                if (r != 0) {
                    fputs("{\"ok\":false,\"errmsg\":\"file not found\"}\n", stdout);
                } else {
                    fprintf(stdout, "{\"ok\":true,\"len\":%zu,\"hex\":", blen);
                    json_print_hex(stdout, buf, blen);
                    fputs("}\n", stdout);
                    free(buf);
                }
            }
            free(path);
        } else if (strcmp(cmd, "simfault_status") == 0) {
            SimFaultStatus st;
            simfault_get_status(&st);
            fprintf(stdout,
                "{\"ok\":true,\"io_count\":%" PRIu64 ",\"read_count\":%" PRIu64
                ",\"write_count\":%" PRIu64 ",\"sync_count\":%" PRIu64
                ",\"injected_faults\":%" PRIu64 ",\"open_handles\":%" PRIu64
                ",\"crash_gen\":%" PRIu64 ",\"outcome_unknown\":%s,\"files\":",
                st.io_count, st.read_count, st.write_count, st.sync_count,
                st.injected_faults, st.open_handles, st.crash_gen,
                st.outcome_unknown ? "true" : "false");
            simfault_print_files_json(stdout);
            fputs("}\n", stdout);
        } else {
            fputs("{\"ok\":false,\"errmsg\":\"unknown cmd\"}\n", stdout);
        }

        free(cmd);
        fflush(stdout);
    }

    if (db) sqlite3_close(db);
    free(line);
    return 0;
}
