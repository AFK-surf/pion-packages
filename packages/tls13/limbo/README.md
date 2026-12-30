# `C2SP/x509-limbo` Runner for `packages/tls13`

Standalone pure-Pion runner (outside the root workspace) that downloads the pinned `C2SP/x509-limbo` corpus into cache, verifies its SHA-256, and evaluates `tls13::verify_chain_with_anchor` (single-anchor cases) and `tls13::verify_server_chain` (multi-anchor cases) across the full corpus.

`limbo.json` is never committed to git.

## Pinned Corpus

- Repository: `C2SP/x509-limbo`
- Commit: `5a527272010712a5f27ba70eaacb3cc3e72f30cd`
- URL: `https://raw.githubusercontent.com/C2SP/x509-limbo/5a527272010712a5f27ba70eaacb3cc3e72f30cd/limbo.json`
- SHA-256: `5251fb2c621b3d3e46fb2ed618ee4a93097751479eb2d234306d487d99fac540`
- Size: 41,812,493 bytes (`version: 1`, `9810` testcases)

## Usage

```sh
# Strict full-corpus run (exits non-zero on any failure)
sh packages/tls13/limbo/run.sh --dump-failures

# CI gate against explicit known discrepancies (fails on new failures OR stale xfails)
sh packages/tls13/limbo/run.sh --xfail packages/tls13/limbo/xfail.txt
```

Environment variables:

- `PIONC`: path to `pionc` (defaults to `PATH` or `~/.pion/bin/pionc`)
- `X509_LIMBO_CACHE_DIR`: cache directory (defaults to `${PION_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}}/x509-limbo`)
- `X509_LIMBO_FILE`: explicit path to a pre-fetched `limbo.json` (still SHA-256 verified)

## Results (Full Corpus, `min_rsa_bits = 2048`)

Measured on Apple arm64 (`--release`, warm CAS):

| Run | `total` | `executed` | `passed` | `failed` (`false_accept` / `false_reject`) | `skipped` | `elapsed_s` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 9810 | 9766 | 9684 | 82 (51 / 31) | 44 | 4.185 (`hash_s=0.016`, `run_s=4.169`) |
| After fixes | 9810 | 9766 | 9721 | 45 (42 / 3) | 44 | 1.040 (`hash_s=0.015`, `run_s=1.024`) |

All `9491/9491` `bettertls::nameconstraints` cases and all `24/24` previously failing `bettertls::pathbuilding` cases pass.

## Explicit Skips (`44`)

| Rule | Count | Reason |
| --- | ---: | --- |
| `has-crl` | 22 | `tls13` does not implement CRL/OCSP revocation checking |
| `has-policy-constraints` | 1 | `tls13` does not implement PolicyConstraints (`2.5.29.36`) |
| `unsupported-mldsa-44-65` | 5 | `tls13` supports ML-DSA-87 only (`rfc9881::ml-dsa-87` is executed) |
| `max-chain-depth-param` | 5 | Verification API has no configurable `max_chain_depth` parameter |
| `client-email-nc` | 10 | `CLIENT` cases check `rfc822Name` NameConstraints against `expected_peer_names` |
| `missing-peer-name` | 1 | `SERVER` case with null `expected_peer_name` (directoryName NameConstraints) |

## Fixed X.509 / RFC 5280 Defects (`37` failures fixed)

Covered by adversarial unit tests in `packages/tls13/x509_limbo_regression_test.pion`:

1. **Bounded DFS backtracking path builder (`cert.pion`)** — 26 `false_reject`s (`bettertls::pathbuilding::tc2, tc23, tc30-32, tc35, tc50-54, tc56-68`, `rfc5280::nc::nc-forbids-{alternate,same}-chain-ica`). Replaced greedy non-backtracking loop with recursive DFS (`max_path_depth = 16`, `max_path_sig_checks = 256`, two-pass AKI→SKI ordering, cycle detection, cheap policy checks before signature verification, and anchor backtracking).
2. **Self-issued intermediate exemptions (`cert.pion`)** — 2 `false_reject`s (`pathlen::self-issued-certs-pathlen`, `rfc5280::nc::permitted-self-issued`). Track non-self-issued intermediates for `pathLenConstraint` (RFC 5280 §6.1.4(k)) and exempt non-leaf self-issued intermediates from `NameConstraints` (RFC 5280 §6.1.3(b)).
3. **Empty `GeneralSubtrees` in `NameConstraints` (`x509_policy.pion`)** — 3 `false_accept`s (`rfc5280::nc::permitted-empty-sequence-excluded-nonempty`, `rfc5280::nc::permitted-nonempty-excluded-empty-sequence`, `webpki::nc::intermediate-permitted-excluded-subtrees-both-empty-sequences`). Enforce `SEQUENCE SIZE (1..MAX)` (RFC 5280 §4.2.1.10).
4. **`NameConstraints` on leaf certificates (`cert.pion`, `x509_policy.pion`)** — 2 `false_accept`s (`rfc5280::nc::not-allowed-in-ee-{noncritical,critical}`). Reject per RFC 5280 §4.2.1.10.
5. **Malformed DNS SAN under `NameConstraints` (`x509_policy.pion`)** — 1 `false_accept` (`rfc5280::nc::nc-permits-invalid-dns-san`). Reject empty names, leading/trailing `.`, and `..` when DNS constraints are present.
6. **`keyCertSign` without `BasicConstraints.cA=TRUE` (`cert.pion`)** — 1 `false_accept` (`rfc5280::leaf-ku-keycertsign`). Reject per RFC 5280 §4.2.1.9.
7. **Quadratic `NameConstraints` comparison budget (`x509_policy.pion`)** — 2 `false_accept`s (`pathological::nc-dos-{1,2}`). Enforce an overflow-safe `250000` SAN × constraint comparison limit (matching Go `crypto/x509`).

## Known Remaining Discrepancies (`45`)

Tracked explicitly in [`xfail.txt`](xfail.txt) (42 `false_accept`, 3 `false_reject`), grouped into intentional verifier contracts / spec conflicts (5), pedantic RFC 5280 rules (13), and WebPKI-profile-only checks (27). Note that `peer_key_from_cert` rejects P-192, DSA, and RSA < 2048 during TLS handshake `CertificateVerify`, even though standalone chain verification accepts them when signing is not performed by the leaf.

## CI Integration

Wired into the existing `interop-and-vectors` job in `.github/workflows/ci.yml` (within the 3-minute timeout, no new job, `actions/cache/restore` + `main`-only `actions/cache/save`). Runs on pushes to `main` and on pull requests touching `packages/tls13/`, `packages/asn1/`, `packages/base64/`, `packages/crypto/`, `packages/crypto_accel/`, `packages/mldsa87/`, `packages/sha3/`, or `.github/workflows/ci.yml`.
