# `dal`

Minimal, `World`-free, Wasm32-compatible Data Access Layer (DAL) core in pure Pion, designed for multi-device sync without bundling 60+ storage backends or coupling to E2EE/CRDT layers.

## Design

- **Zero `World`**, **zero C FFI**, **Wasm32-compatible**: core types, in-memory store, retry/timeout policies, and Sans-IO HTTP request/response codecs have no OS, socket, or clock dependency.
- **6 core verbs + explicit `Capabilities`**: `read` (with optional `ByteRange`), `write` (with optional `if_match`), `stat` (`Ok(None)` when missing), `list` (prefix + cursor pagination), `delete` (idempotent), and `capabilities` (`range_read`, `if_match`, `list_prefix`, `list_recursive`, `app_folder`).
- **Single path validator**: `validate_path` and `validate_prefix` reject empty strings, leading/trailing `/` (except normalized single trailing `/` on prefix), `//`, `.` and `..` segments, `\`, `\0`, and ASCII control characters.
- **Pure deterministic policies**: `RetryPolicy::next_delay_ms` computes exponential backoff for `RateLimited` (429), `Locked` (423), `ServerError` (5xx), and `Timeout`, honoring server `retry_after_ms` without calling `sleep` (returning `None` if `retry_after_ms > max_delay_ms` so callers do not retry early into another 429/503); `TimeoutPolicy` holds host `connect_ms` / `request_ms` values.
- **No `fs` backend here**: local filesystem access requires `World` (`std/fs`) and is intentionally left to host packages (such as `zan/sync/pion`) so `dal` remains 100% `World`-free.

## Backends

| Backend | `range_read` | `if_match` | `list_prefix` | `list_recursive` | `app_folder` | Notes |
| --- | :---: | :---: | :---: | :---: | :---: | --- |
| `MemoryStore` (`memory`) | `true` | `true` | `true` | `true` | `false` | Monotonic strong ETag counter, RFC 9110 `If-Match` (`*` or exact ETag), deterministic lexicographical cursor pagination, defensive byte copies on write and read (including ranges). |
| `webdav` (Sans-IO) | `true` | `true` | `true` | `false` | `false` | Directly reuses `seep_webdav` types (`HttpHeader`, `HttpRequestSpec`, `HttpResponseView`, `WebDavConfig`, `WebDavAuth`, `EndpointPolicy`, `PropfindLimits`) and request/XML parsers; adds conditional `PUT` (`If-Match`, rejecting weak `W/"..."` ETags) and open-ended `ByteRange` support, and delegates atomic `PUT -> MOVE` to `seep_webdav::plan_atomic_publish`. `list_recursive` is `false` (`PROPFIND Depth: 1` returns direct children only). Before writing nested paths, callers must create parent collections first (`seep_webdav::plan_mkcol_requests`). |
| `gdrive` (Sans-IO, API v3) | `true` | `false` | `true` | `true` | `true` | Targets `spaces=appDataFolder` (`drive.appdata` scope). Includes `GdrivePathIndex` (`path -> file_id` cache). **`if_match` is `false`**: Google Drive API v3 does not expose `etag` on File resources and does not enforce HTTP `If-Match` conditional updates on `files.update` (writes are last-write-wins; `version` / `md5Checksum` are observational only, and `parse_gdrive_read_response` always returns `etag: None`). `appDataFolder` permits duplicate file names: `parse_gdrive_stat_response` returns `Err(Conflict)` when duplicates exist, and `parse_gdrive_list_response` preserves all entries so callers building a `path -> file_id` index can resolve conflicts. Note that Drive `orderBy=name` uses server-side collation rather than strict UTF-8 byte order, so cross-page ordering is not guaranteed to match global byte order. |

## Verification

```sh
pionc fmt --check packages/dal
pionc check --json packages/dal
pionc test --json packages/dal
pionc build --target wasm32 -o /tmp/dal_wasm_smoke.wasm packages/dal/wasm_smoke
```
