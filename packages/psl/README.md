# psl

Pure-Pion Mozilla Public Suffix List (ICANN + Private sections, wildcards `*`, exceptions `!`, RFC 3492 Punycode, UTS #46 canonicalization, IP literal detection, and O(log N) read-only binary-search lookup).

- **Zero dependencies**, **zero `World`**, zero mutable global state, **Wasm32 compatible**
- Extracted from `packages/cookie`'s red-team audited PSL engine (10,472 rules); `packages/cookie` now depends on `psl` and re-exports its API
- License: `MIT AND MPL-2.0` (embedded Mozilla Public Suffix List data under MPL-2.0; see root `THIRD_PARTY_NOTICES.md`)
- Exposes `public_suffix()`, `public_suffix_icann()`, `public_suffix_info()`, `registrable_domain()`, `registrable_domain_icann()`, `is_public_suffix()`, `is_public_suffix_icann()`, `is_ip_address()`, `is_same_site()`, and `is_same_site_icann()`

## Usage

```pion
import "psl"

let etld1 = psl::registrable_domain("www.example.co.uk") // Some("example.co.uk")
let ps = psl::public_suffix("alice.github.io")           // Some("github.io")
let same = psl::is_same_site("a.example.com", "b.example.com") // true
```

### `is_same_site` Semantics

`is_same_site(host_a, host_b, include_private)` compares the canonical Punycode ASCII registrable domains (`eTLD+1`) of both hosts. It is **fail-closed** for non-registrable hosts: IPv4/IPv6 literals (e.g. `127.0.0.1`, `[::1]`), single-label hostnames (e.g. `localhost`), bare public suffixes, and invalid domains always return `false` (even when `host_a == host_b`). Callers needing exact-host matching for IP literals or `localhost` should compare hosts explicitly.
