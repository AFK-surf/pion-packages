# `seep_webdav`

Pure Sans-IO RFC 4918 WebDAV HTTP request builder, XML `DAV:multistatus` parser, and directory/publish planner for Pion.

- **Zero `World`**, **zero C FFI**, **Wasm32-compatible**: produces `HttpRequestSpec` values and consumes `HttpResponseView` values with no socket or OS dependency.
- **Security defaults**: HTTPS-only and public-network-only by default; strict per-segment RFC 3986 encoding; `evaluate_redirect` enforces origin checks so cross-origin redirects never carry `Authorization`.
- **Operations**:
  - `plan_mkcol_requests` / `parse_mkcol_response` / `verify_collection_depth0` (RFC 4918 §9.3.1: `201` -> `Ready`, `405` -> `VerifyExisting` requiring `PROPFIND Depth: 0` collection confirmation, `409` -> `NeedsParent`)
  - `propfind_request` (`Depth: 0` / `Depth: 1`) / `parse_propfind_response` (namespace-aware `DAV:multistatus` parser; `Depth: 0` returns target itself; `Depth: 1` filters self and enforces direct-child membership; preserves Nextcloud mixed `200`/`404` `<propstat>` compatibility while reporting resource/all-propstat failures via `incomplete` & `failures`; `content_length: Option[Int64]` distinguishes unknown vs `Some(0L)`; `server_item_limit` detects 750-item truncation via `maybe_truncated`)
  - `exists_request` / `parse_exists_response` (`PROPFIND Depth: 0` on the file; `404`/`410` -> `false`, a collection or an unreadable answer -> error)
  - `plan_atomic_publish` (`PUT <temp_dir>/<tag>-<nonce>.part` -> `MOVE` with canonical `Destination` and `Overwrite`)
  - `get_request` / `parse_get_response` (RFC 9110 §15.3.7 single `Content-Range` verification, `Content-Length` match on `200`/`206`, `RangeSatisfaction::{Exact, EofTruncated, Partial}`, `max_bytes` cap)
  - `delete_request` / `parse_delete_response` (`200`/`204`/`404` -> `Deleted`; `202` -> `AcceptedPending`)
  - `bucketed_blob_path` (256-bucket uniform two-hex-prefix sharding helper)
  - Unified error classification including `Locked(423)` and `RateLimited(429/5xx)` preserving raw HTTP-date `Retry-After`.
