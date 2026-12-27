# Third-Party Notices and Provenance for `dal`

`packages/dal` is an original MIT-licensed pure-Pion implementation. No external source code or test suites were copied.

## Public Specifications & References

- **RFC 9110** (HTTP Semantics): `Range`, `Content-Range`, `Content-Length`, `ETag`, `If-Match` (§13.1.1), `Retry-After`, and status code semantics (`200`, `201`, `204`, `206`, `401`, `403`, `404`, `409`, `410`, `412`, `416`, `429`, `5xx`).
- **RFC 4918** (HTTP Extensions for Web Distributed Authoring and Versioning / WebDAV): `PROPFIND`, `PUT`, `MOVE`, `DELETE`, `423 Locked`, `507 Insufficient Storage` (reusing `packages/seep_webdav`).
- **Google Drive API v3 REST Reference**: `files.list`, `files.get` (`alt=media`), `files.create` (`uploadType=multipart`), `files.update` (`uploadType=media`), `files.delete`, and `appDataFolder` (`drive.appdata` scope).
- **Apache OpenDAL** (Apache-2.0): architectural inspiration for minimal capability-flagged storage abstraction (`Capabilities`, `read`/`write`/`stat`/`list`/`delete`, and truthful `if_match = false` capability reporting for `gdrive`).
