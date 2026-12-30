# `seep_s3`

Pure Sans-IO AWS S3-compatible HTTP request signer (AWS Signature Version 4) and strict XML response codec for Pion.

- **Zero `World`**, **zero C FFI**, **Wasm32-compatible**: emits plain `HttpRequestSpec` values and parses `HttpResponseView` values without touching sockets or OS APIs.
- **Security defaults**: HTTPS-only and public-network-only by default (plain HTTP and private/loopback/link-local hosts require explicit `EndpointPolicy` opt-in); `allow_redirects` is always `false`.
- **Operations**:
  - `list_objects_v2_request` / `parse_list_objects_v2_response` (strict `xml` DOM parsing, DTD disabled, depth/node/key limits, mandatory `<IsTruncated>`, non-duplicate & non-nested scalar elements, `<KeyCount>` equality, `requested_max_keys` bound, out-of-prefix key rejection, optional `start_after` / `delimiter` with `<CommonPrefixes>` returned as `common_prefixes` and counted in `KeyCount`, and single-page `A -> A` continuation-token loop guard; multi-page `A -> B -> A` cycle detection is delegated to the caller/runtime `seen_tokens` set)
  - `get_object_request` / `parse_get_object_response` (RFC 9110 §15.3.7 single `Content-Range` verification, `Content-Length` consistency on both `200` and `206`, `max_bytes` cap, and explicit `RangeSatisfaction::{Exact, EofTruncated, Partial}` classification)
  - `object_exists_request` / `parse_object_exists_response` (a signed `HEAD` request with empty body; `200` -> `true`, `404`/`410` -> `false` unless an XML error body reports `NoSuchBucket`; empty-body `HEAD` `404` cannot distinguish a missing bucket from a missing object, any other status -> error)
  - `put_object_request` (`create_only` sets `If-None-Match: *`) / `parse_put_object_response`
  - `delete_object_request` / `parse_delete_object_response` (`200`/`204`/`404` -> `Deleted`; `202` -> `AcceptedPending`)
  - `sigv4_sign_raw` (expects pre-encoded canonical URI) / `sigv4_uri_encode` / `sigv4_canonical_query`
- **Unified error classification**: `AuthFailed(401/403)`, `NotFound(404/410)`, `PreconditionFailed(412)`, `Conflict(409)`, `RateLimited(429/5xx, retry_after_ms, retry_after_raw)` (preserving raw HTTP-date strings), `QuotaExceeded(507)`, `InvalidResponse`, `SizeLimitExceeded`.
