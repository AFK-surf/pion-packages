# `webpki_roots` — Mozilla WebPKI root certificates

The root CA certificates Mozilla trusts for websites, embedded as DER: zero
dependencies, Native and Wasm32, no `World`. The set is taken from Mozilla's
[CCADB included-roots report](https://ccadb.my.salesforce-sites.com/mozilla/IncludedCACertificateReportPEMCSV)
(the source of the Rust `webpki-roots` crate): every root with the *Websites* trust
bit, minus roots whose "Distrust for TLS After Date" had passed when the set was
generated (a static set cannot express "trusted only for certificates issued before").

| | |
| --- | --- |
| Generated | `generated_on` = 2026-12-14 |
| Roots | 109 (114,533 bytes of DER) |
| Constrained | 1 (Mozilla-applied `*.tr`) |

```pion
import "tls13"
import "webpki_roots"

let store = tls13::RootStore::empty()
for r in webpki_roots::roots() {
  let _ = store.add_constrained(r.der, r.permitted_dns)
}
let cfg = tls13::ClientConfig::{
  ..tls13::ClientConfig::new("example.com"),
  verify: tls13::VerifyPolicy::{ anchor: tls13::TrustAnchor::Roots(store), pin_sha256: [] },
  now_unix: now,
}
```

- `roots()` returns `WebPkiRoot { label, sha256, der, permitted_dns }` for every root
  (fresh copies of the DER), sorted by SHA-256 fingerprint; `root_ders()` returns only
  the DER; `count()` the number of roots.
- `permitted_dns` carries Mozilla-applied name constraints as `.suffix` entries (`*.tr`
  becomes `.tr`): every leaf DNS name must be a strict subdomain, and IP address names
  are not allowed. `tls13::RootStore::add_constrained` enforces them. `root_ders()`
  drops the constraints: do not build a trust store from it alone.
- `tls13::RootStore` indexes the anchors by subject name, so path building looks up a
  certificate's issuers directly instead of trying every root. `tls13` checks
  `github.com`, `www.google.com` and `letsencrypt.org` chains (RSA and ECDSA, a
  cross-signed root) against this set in pure Pion.

Regenerate with `scripts/gen_roots.py` (see its header), then run the tests: they
check DER framing, every SHA-256 fingerprint and the constraints.

## License

The code is MIT. The certificate data comes from the CCADB and is distributed under the
[Community Data License Agreement – Permissive 2.0](https://cdla.dev/permissive-2-0/),
as in the Rust `webpki-roots` crate.
