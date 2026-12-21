#include <inttypes.h>
#include <sqlite3.h>
#include <stdio.h>
#include <stdlib.h>

static void check(int rc, int expected, sqlite3 *db) {
    if (rc != expected) {
        fprintf(stderr, "SQLite error %d: %s\n", rc, sqlite3_errmsg(db));
        exit(1);
    }
}

static sqlite3_stmt *prepare(sqlite3 *db, const char *sql) {
    sqlite3_stmt *statement = NULL;
    check(sqlite3_prepare_v2(db, sql, -1, &statement, NULL), SQLITE_OK, db);
    return statement;
}

static void reset(sqlite3_stmt *statement, sqlite3 *db) {
    check(sqlite3_reset(statement), SQLITE_OK, db);
}

int main(void) {
    sqlite3 *db = NULL;
    check(sqlite3_open(":memory:", &db), SQLITE_OK, db);
    if (sqlite3_libversion_number() != 3055000) return 2;

    sqlite3_stmt *json = prepare(db,
        "WITH t(b) AS MATERIALIZED (SELECT jsonb(?1)) SELECT length(b) + json_extract(b, '$.id') FROM t");
    int64_t json_total = 0;
    char text[256];
    for (int i = 0; i < 10000; ++i) {
        snprintf(text, sizeof(text),
            "{event:'page_open',id:%d,meta:{durations:[4,12,30],source:'mobile'},valid:true}", i);
        check(sqlite3_bind_text(json, 1, text, -1, SQLITE_TRANSIENT), SQLITE_OK, db);
        check(sqlite3_step(json), SQLITE_ROW, db);
        json_total += sqlite3_column_int64(json, 0);
        reset(json, db);
    }
    sqlite3_finalize(json);

    check(sqlite3_exec(db, "CREATE VIRTUAL TABLE search USING fts5(body);"
        "CREATE VIRTUAL TABLE spatial USING rtree_i32(id, x_lo, x_hi, y_lo, y_hi); BEGIN;",
        NULL, NULL, NULL), SQLITE_OK, db);
    sqlite3_stmt *insert_fts = prepare(db, "INSERT INTO search(rowid, body) VALUES(?1, ?2)");
    for (int id = 1; id <= 1200; ++id) {
        const char *doc = id % 7 == 0
            ? "Café noir light espresso and toasted barley"
            : "Fresh herbal tea and toasted barley";
        check(sqlite3_bind_int(insert_fts, 1, id), SQLITE_OK, db);
        check(sqlite3_bind_text(insert_fts, 2, doc, -1, SQLITE_STATIC), SQLITE_OK, db);
        check(sqlite3_step(insert_fts), SQLITE_DONE, db);
        reset(insert_fts, db);
    }
    sqlite3_finalize(insert_fts);
    int64_t fts_total = 0;
    sqlite3_stmt *search = prepare(db, "SELECT rowid FROM search WHERE search MATCH ?1 ORDER BY bm25(search), rowid");
    for (int i = 0; i < 80; ++i) {
        const char *query = i % 2 == 0 ? "NEAR(cafe espresso, 3)" : "\"herbal tea\" NOT espresso";
        check(sqlite3_bind_text(search, 1, query, -1, SQLITE_STATIC), SQLITE_OK, db);
        int rc;
        while ((rc = sqlite3_step(search)) == SQLITE_ROW) {
            fts_total += sqlite3_column_int64(search, 0);
        }
        check(rc, SQLITE_DONE, db);
        reset(search, db);
    }
    sqlite3_finalize(search);

    sqlite3_stmt *insert_spatial = prepare(db, "INSERT INTO spatial VALUES(?1, ?2, ?3, ?4, ?5)");
    for (int id = 1; id <= 4400; ++id) {
        int x = id % 100, y = id / 100;
        check(sqlite3_bind_int(insert_spatial, 1, id), SQLITE_OK, db);
        check(sqlite3_bind_int(insert_spatial, 2, x), SQLITE_OK, db);
        check(sqlite3_bind_int(insert_spatial, 3, x + 4), SQLITE_OK, db);
        check(sqlite3_bind_int(insert_spatial, 4, y), SQLITE_OK, db);
        check(sqlite3_bind_int(insert_spatial, 5, y + 3), SQLITE_OK, db);
        check(sqlite3_step(insert_spatial), SQLITE_DONE, db);
        reset(insert_spatial, db);
    }
    sqlite3_finalize(insert_spatial);
    int64_t spatial_total = 0;
    sqlite3_stmt *spatial = prepare(db,
        "SELECT id FROM spatial WHERE x_lo<=?1 AND x_hi>=?1 AND y_lo<=?2 AND y_hi>=?2");
    for (int i = 0; i < 150; ++i) {
        check(sqlite3_bind_int(spatial, 1, i % 100), SQLITE_OK, db);
        check(sqlite3_bind_int(spatial, 2, i / 7), SQLITE_OK, db);
        int rc;
        while ((rc = sqlite3_step(spatial)) == SQLITE_ROW) {
            spatial_total += sqlite3_column_int64(spatial, 0);
        }
        check(rc, SQLITE_DONE, db);
        reset(spatial, db);
    }
    sqlite3_finalize(spatial);
    check(sqlite3_exec(db, "COMMIT", NULL, NULL, NULL), SQLITE_OK, db);
    sqlite3_close(db);
    printf("%" PRId64 " %" PRId64 " %" PRId64 "\n", json_total, fts_total, spatial_total);
    return 0;
}
