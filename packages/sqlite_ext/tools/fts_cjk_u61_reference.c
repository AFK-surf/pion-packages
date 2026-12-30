/*
 * Document and query stream oracle for the cjk_u61 Phase 1 contract.
 * clang -O2 -DSQLITE_ENABLE_FTS5 -I"$sqlite" fts_cjk_u61_reference.c \
 *   "$sqlite/sqlite3.c" -lm -o oracle
 * ./oracle emits TSV: case, mode, raw bytes; then tagged key, position, start, end.
 * Query rows use qcase, label, mode, prefix, raw bytes; then key, relative
 * position, start, end, prefix, optional trailing unigram.
 * Use the SQLite 3.55.0 public-domain amalgamation pinned by gen_unicode61.py.
 */
#include <assert.h>
#include <locale.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <uchar.h>
#include "sqlite3.h"

static int is_cjk(char32_t c) {
    static const char32_t ranges[][2] = {
        {0x3005, 0x3007}, {0x3041, 0x3096}, {0x309d, 0x309f}, {0x30a1, 0x30fa},
        {0x30fc, 0x30ff}, {0x31f0, 0x31ff},
        {0x3400, 0x4dbf}, {0x4e00, 0x9fff}, {0xf900, 0xfaff}, {0xff66, 0xff9f},
        {0x20000, 0x323af},
    };
    for (size_t i = 0; i < sizeof(ranges) / sizeof(*ranges); ++i)
        if (c >= ranges[i][0] && c <= ranges[i][1]) return 1;
    return 0;
}

enum { INVALID, OTHER, CJK };

static int classify(const char *text, int remaining, int *width) {
    if (remaining == 0) return INVALID;
    mbstate_t state = {0};
    char32_t cp;
    size_t n = mbrtoc32(&cp, text, (size_t)remaining, &state);
    if (n >= (size_t)-3 || cp > 0x10ffff || (cp >= 0xd800 && cp <= 0xdfff)) {
        *width = 1;
        return INVALID;
    }
    *width = n ? (int)n : 1;
    return is_cjk(cp) ? CJK : OTHER;
}

static void hex(const char *text, int n) {
    for (int i = 0; i < n; ++i) printf("%02x", (unsigned char)text[i]);
}

static void token(int tag, const char *text, int n, int pos, int start, int end) {
    printf("%02x", tag);
    hex(text, n);
    printf("\t%d\t%d\t%d\n", pos, start, end);
}

typedef void (*emit_token)(void *, int, const char *, int, int, int, int);

struct spans { int base, pos; emit_token emit; void *context; };

static void document_token(void *context, int tag, const char *key, int n, int pos, int start, int end) {
    (void)context;
    token(tag, key, n, pos, start, end);
}

static int word(void *opaque, int flags, const char *term, int n, int start, int end) {
    struct spans *s = opaque;
    assert(flags == 0);
    s->emit(s->context, 3, term, n, s->pos++, s->base + start, s->base + end);
    return SQLITE_OK;
}

static int count_word(void *opaque, int flags, const char *term, int n, int start, int end) {
    (void)term;
    assert(flags == 0 && n > 0 && start == 0 && end > start);
    ++*(int *)opaque;
    return SQLITE_OK;
}

static void check_cjk_ranges(fts5_tokenizer *api, Fts5Tokenizer *u61) {
    assert(!is_cjk(0x30fb) && !is_cjk(0x30a0));
    for (char32_t cp = 0x3099; cp <= 0x309c; ++cp) assert(!is_cjk(cp));
    unsigned checked = 0;
    for (char32_t cp = 0; cp <= 0x10ffff; ++cp) {
        if (!is_cjk(cp)) continue;
        char utf8[4];
        mbstate_t state = {0};
        size_t n = c32rtomb(utf8, cp, &state);
        assert(n > 0 && n <= sizeof(utf8));
        int words = 0;
        assert(api->xTokenize(u61, &words, FTS5_TOKENIZE_DOCUMENT, utf8, (int)n, count_word) == SQLITE_OK);
        assert(words == 1);
        ++checked;
    }
    fprintf(stderr, "C_ORACLE_CJK_WORD_SCALARS=%u\n", checked);
}

static void scan(fts5_tokenizer *api, Fts5Tokenizer *u61, const char *text, int n,
                 int flags, emit_token emit, void *context) {
    struct spans s = {0, 0, emit, context};
    for (int i = 0; i < n;) {
        int width;
        int kind = classify(text + i, n - i, &width);
        if (kind == CJK) {
            int after = i + width;
            int next;
            emit(context, 1, text + i, width, s.pos, i, after);
            if (classify(text + after, n - after, &next) == CJK)
                emit(context, 2, text + i, width + next, s.pos, i, after + next);
            ++s.pos;
            i = after;
        } else if (kind == OTHER) {
            s.base = i;
            do {
                i += width;
            } while (classify(text + i, n - i, &width) == OTHER);
            int rc = api->xTokenize(u61, &s, flags, text + s.base, i - s.base, word);
            assert(rc == SQLITE_OK);
        } else {
            i += width;
        }
    }
}

struct query {
    int tag, n, pos, start, end, optional, preceding_bigram_end;
    char *key;
};

static void flush_query(const struct query *q, int prefix) {
    if (!q->tag) return;
    printf("%02x", q->tag);
    hex(q->key, q->n);
    printf("\t%d\t%d\t%d\t%d\t%d\n", q->pos, q->start, q->end,
           prefix && q->tag == 3, q->optional);
}

/* Project SQLite-backed document positions onto the query stream. A colocated
 * B replaces the pending U. A U after a B is redundant only if their ends match. */
static void query_token(void *context, int tag, const char *key, int n, int pos, int start, int end) {
    struct query *q = context;
    if (tag == 2) {
        assert(q->tag == 1 && q->pos == pos && q->start == start);
    } else {
        flush_query(q, 0);
    }
    char *copy = sqlite3_realloc(q->key, n);
    assert(copy);
    memcpy(copy, key, n);
    int optional = tag == 1 && end == q->preceding_bigram_end;
    int preceding_bigram_end = tag == 2 ? end : -1;
    *q = (struct query){tag, n, pos, start, end, optional, preceding_bigram_end, copy};
}

static void query_fixture(fts5_tokenizer *api, Fts5Tokenizer *u61, int mode, const char *label,
                          const char *text, int n, int prefix) {
    printf("qcase\t%s\t%d\t%d\t", label, mode, prefix);
    hex(text, n);
    putchar('\n');
    struct query q = {.preceding_bigram_end = -1};
    int flags = FTS5_TOKENIZE_QUERY | (prefix ? FTS5_TOKENIZE_PREFIX : 0);
    scan(api, u61, text, n, flags, query_token, &q);
    flush_query(&q, prefix);
    sqlite3_free(q.key);
}

static void fixture(fts5_tokenizer *api, Fts5Tokenizer *u61, int mode, const char *label, const char *text, int n) {
    printf("case\t%s\t%d\t", label, mode);
    hex(text, n);
    putchar('\n');
    scan(api, u61, text, n, FTS5_TOKENIZE_DOCUMENT, document_token, NULL);
    int prefix = strcmp(label, "rs-kmp") == 0;
    query_fixture(api, u61, mode, label, text, prefix ? n - 1 : n, prefix);
}

/* Exercise SQLite's phrase parser, which marks the last token as a prefix
 * after tokenization, including when a quoted phrase ends in separators. */
static void check_fts5_prefix(sqlite3 *db) {
    const char *setup = "CREATE VIRTUAL TABLE prefix_probe USING fts5(body);"
        "INSERT INTO prefix_probe(rowid, body) VALUES "
        "(1,'KMPextended'), (2,'KMP'), (3,'KMPext HTTPext'), (4,'KMP HTTPext'), (5,'x');";
    assert(sqlite3_exec(db, setup, NULL, NULL, NULL) == SQLITE_OK);
    sqlite3_stmt *query;
    assert(sqlite3_prepare_v2(db, "SELECT rowid FROM prefix_probe WHERE prefix_probe MATCH ? ORDER BY rowid",
                             -1, &query, NULL) == SQLITE_OK);
    const char *phrases[] = {"KMP*", "\"KMP \"*", "\"KMP、\"*", "\"KMP \"", "\"KMP HTTP \"*"};
    const int rows[][3] = {{1, 2, 3}, {1, 2, 3}, {1, 2, 3}, {2, 4, 0}, {4, 0, 0}};
    for (int i = 0; i < 5; ++i) {
        assert(sqlite3_bind_text(query, 1, phrases[i], -1, SQLITE_STATIC) == SQLITE_OK);
        int j = 0;
        int rc;
        while ((rc = sqlite3_step(query)) == SQLITE_ROW) {
            /* Row 4 also matches each single-word prefix. */
            int expected = j < 3 ? rows[i][j] : (i < 3 && j == 3 ? 4 : 0);
            assert(expected && sqlite3_column_int(query, 0) == expected);
            ++j;
        }
        assert(rc == SQLITE_DONE && j == (i < 3 ? 4 : i == 3 ? 2 : 1));
        assert(sqlite3_reset(query) == SQLITE_OK);
    }
    assert(sqlite3_finalize(query) == SQLITE_OK);
    fprintf(stderr, "C_ORACLE_FTS5_PREFIX_CASES=5\n");
}

int main(void) {
    assert(setlocale(LC_CTYPE, "C.UTF-8"));
    assert(sqlite3_libversion_number() == 3055000);
    sqlite3 *db;
    sqlite3_stmt *stmt;
    fts5_api *fts = NULL;
    assert(sqlite3_open(":memory:", &db) == SQLITE_OK);
    assert(sqlite3_prepare_v2(db, "SELECT fts5(?1)", -1, &stmt, NULL) == SQLITE_OK);
    assert(sqlite3_bind_pointer(stmt, 1, &fts, "fts5_api_ptr", NULL) == SQLITE_OK);
    assert(sqlite3_step(stmt) == SQLITE_ROW && fts);
    assert(sqlite3_finalize(stmt) == SQLITE_OK);

    fts5_tokenizer api;
    void *context;
    assert(fts->xFindTokenizer(fts, "unicode61", &context, &api) == SQLITE_OK);
    Fts5Tokenizer *u61;
    const char *args[] = {"remove_diacritics", "1"};
    assert(api.xCreate(context, args, 2, &u61) == SQLITE_OK);
    check_cjk_ranges(&api, u61);
    check_fts5_prefix(db);
#define CASE(label, text) fixture(&api, u61, 1, label, text, sizeof(text) - 1)
    CASE("rs-self", "自己");
    CASE("rs-time", "时候");
    CASE("rs-none", "没有");
    CASE("rs-life", "一生");
    CASE("rs-astronomy", "天文");
    CASE("rs-steins-gate", "命运石之门");
    CASE("rs-time-machine", "时间机器");
    CASE("rs-world", "不可思议的世界");
    CASE("rs-thanks", "ありがとう");
    CASE("rs-name", "俺の名前");
    CASE("rs-dragon", "龙");
    CASE("rs-http", "HTTP/2");
    CASE("rs-kmp", "KMP*");
    CASE("rs-quantum", "量子 观测");
    CASE("rs-rare", "不存在的罕见测试词999");
    CASE("traditional", "繁體中文");
    CASE("kana", "かなカナーㇰｶﾀｶﾅﾞ 々〆〇");
    CASE("ranges", "\u3041\u3096\u309d\u309f\u30a1\u30fa\u30fc\u30ff\u31f0\u31ff \u3400\u4dbf\u4e00\u9fff \uf900\ufaff \uff66\uff9f "
                   "\U00020000\U0002ebf0\U0002f800\U0002fa1f\U00030000\U000323af");
    CASE("katakana-sep", "シュタインズ・ゲート ジャン゠ポール あ゛ー セ\u309aヌ");
    CASE("nonchar", "甲\ufffe乙 nonchar\ufffe" "split\uffff" "end");
    CASE("mixed", "HTTP/2標KMP第12章 café.ＡBC123 Ёж µm 한국어");
    CASE("punctuation", "甲、乙!丙—丁。戊\000己　庚\n辛");
    CASE("empty", "");
    CASE("only-punctuation", "… !?。\t、");
    CASE("invalid", "甲\x80" "乙\xc0\xaf" "丙\xed\xa0\x80" "丁\xf4\x90\x80\x80"
                    "GO\xff" "CD\xc2" "甲\xe4\xb8");
#define PREFIX(label, text) query_fixture(&api, u61, 1, label, text, sizeof(text) - 1, 1)
    PREFIX("prefix-after-cjk", "量子 KMP");
    PREFIX("prefix-before-cjk", "KMP 龙");
    PREFIX("prefix-cjk-only", "命运");
    PREFIX("prefix-cjk-single", "龙");
    PREFIX("prefix-last-word", "KMP HTTP ");
    PREFIX("prefix-trailing-space", "KMP ");
    PREFIX("prefix-trailing-punctuation", "KMP、");
    PREFIX("prefix-empty", "、");
    api.xDelete(u61);
#undef PREFIX
#undef CASE

    const char accents[] = "\u0301ÉcoLE café naïve cafe\u0301 ộ \u0301猫ê";
    for (int mode = 0; mode <= 2; ++mode) {
        const char value[] = {(char)('0' + mode), '\0'};
        args[1] = value;
        assert(api.xCreate(context, args, 2, &u61) == SQLITE_OK);
        fixture(&api, u61, mode, "accents", accents, sizeof(accents) - 1);
        api.xDelete(u61);
    }

    args[1] = "1";
    assert(api.xCreate(context, args, 2, &u61) == SQLITE_OK);
    char long_text[4096 * 3];
    for (size_t i = 0; i < sizeof(long_text); i += 3)
        memcpy(long_text + i, i % 2 ? "乙" : "甲", 3);
    fixture(&api, u61, 1, "long", long_text, sizeof(long_text));
    api.xDelete(u61);
    assert(sqlite3_close(db) == SQLITE_OK);
    return 0;
}
