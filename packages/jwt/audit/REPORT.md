# Red-team audit: `packages/jwt` (`feat/pkg-jwt` @ `e1ed360`)

<!-- docs:begin:audit_reports -->
**Historical audit** · [Report at the source commit](https://github.com/AFK-surf/pion-packages/blob/8bcc1542de1d596eb613f1315722947586a76b39/packages/jwt/audit/REPORT.md) · Audited revision: `e1ed360`

- Findings by severity: p1: 3, p2: 6. Recorded status: unspecified: 9.
- Disposition: no later disposition recorded for 9 findings at the audited revision (see body)
- Recorded review rounds: 0
<!-- docs:end:audit_reports -->

Target: pure-Pion `packages/jwt` (HS256/384/512 JWS, JWT validation, `oct` JWK, SHA-2,
HMAC, Base64URL, strict JSON). References: Rust `jsonwebtoken` **12.0.0** (RustCrypto
`sha2` 0.11.1 / `hmac` 0.13.0 / `base64` 0.23.1 / `serde_json` 1.0.154, `--release`) and
Go `golang-jwt/jwt/v5` **v5.3.1** (Go 1.27 stdlib `crypto/*`, `encoding/base64`,
`encoding/json`). Platform: Darwin arm64 (Apple Silicon), `pionc 0.1.0`, node for wasm32.

Main source was only read. Everything below sits in `packages/jwt/audit/` and runs with:


(artefacts go to `$AUDIT_OUT`, default `${TMPDIR:-/tmp}/pion-jwt-audit`; the worktree stays clean.)

| Piece | What it is |
| --- | --- |
| `tests/findings_test.pion` | One test per finding, written as the **correct** behaviour: FAIL now, PASS once fixed. |
| `tests/control_test.pion` | 17 `control_*` tests for attack surface that held up; they PASS now and catch regressions. |
| `oracle/` | Pion CLI oracle (`vectors`, `sign`, `bench`, `parse`, `deep`, `deepjwt`), built native **and** wasm32. |
| `diff/rust`, `diff/go` | The same oracle CLI on jsonwebtoken 12.0.0 / golang-jwt v5.3.1. |
| `diff/gen_vectors.py` | 270,128 crypto/Base64URL vectors + 184-token JWT attack corpus (signed with Python `hmac`). |
| `diff/gen_adv_bench.py` | 7 adversarial token shapes for the head-to-head benchmark. |
| `diff/compare.py` | Three-way verdict diff, classifying every divergence. |

## Verdict

**No P0.** No forgery, signature bypass, algorithm confusion, claim smuggling or
memory-safety bug is reachable with default settings. The SHA-2/HMAC/Base64URL primitives
match RustCrypto **byte for byte on all 270,128 vectors**, and wasm32 output matches native
on every corpus.

The weaknesses are **unsafe defaults compared with jsonwebtoken (3 × P1)** and **numeric/JSON
fidelity, interop and recursion-hardening issues (6 × P2)**. Current suite:
`pionc test -p jwt_redteam_audit` gives **32 tests: 17 PASS (all controls), 15 FAIL (all findings)**.

| ID | Sev | Finding | Evidence (test / diff row) |
| --- | --- | --- | --- |
| F1 | **P1** | Empty HMAC secret is accepted by `encode`, `decode`, `Signer/Verifier::hmac` and `Jwk::from_json({"k":""})` | `p1_empty_hmac_key_*`, `p1_empty_jwk_k_*`; diff `key/empty_key_signed_empty`: pion=OK, rust=ERR |
| F2 | **P1** | `Validation::new()` does not require `exp`: tokens that never expire are accepted | `p1_default_validation_must_require_exp` |
| F3 | **P1** | A token that names an `aud` is accepted when the verifier configured no audience (RFC 7519 §4.1.3 "MUST be rejected") | `p1_default_validation_must_reject_unexpected_aud` |
| F4 | P2 | Out-of-range numbers (`1e400`) are accepted as `inf`; the serializer writes bare `inf` / `nan`, so a token Pion signs cannot be verified by anyone, Pion included | `p2_number_out_of_double_range_*`, `p2_serializer_must_not_emit_invalid_json_*`; diff `json/big_custom_1e400`: the only PION_ONLY_ACCEPTS row; interop `pion_sign/float/f_inf`, `f_nan` |
| F5 | P2 | Float parsing is not correctly rounded (`0.3` → 0.30000000000000004, DBL_MAX mis-read), `-0.0` loses its sign, `Float(1.0)` round-trips as `Int` | `p2_float_parsing_*`, `p2_float_must_roundtrip_as_float` |
| F6 | P2 | A custom claim with an integer outside Int64 (`u64` ids, `2^63`) makes the whole token fail | `p2_custom_claim_integer_beyond_i64_*`; interop `rust_sign/custom_u64_max`, `go_sign/custom_u64_max`: pion=ERR, rust=OK, go=OK |
| F7 | P2 | Non-integer NumericDate (`exp: 4000000000.5`, `4e9`) is rejected, although RFC 7519 §2 allows it and both references accept it | `p2_non_integer_numericdate_*`; interop `rust_sign/exp_fractional`, `go_sign/exp_fractional` |
| F8 | P2 | `now_unix + leeway` overflows Int64: a huge leeway turns every token with an `nbf` into `ImmatureSignature` | `p2_leeway_arithmetic_must_not_overflow` |
| F9 | P2 | No hard nesting cap, and both parsing and freeing `JsonValue` recurse: native SIGSEGV at about 80k levels; **wasm32 crashes at 2,000 levels**, which fits inside a default 16 KiB token once `max_json_depth` ≥ 2000 | `p2_json_parse_must_enforce_a_hard_depth_cap`; `run_audit.sh probe` |

---

## P1 findings

### F1: Empty HMAC secret accepted everywhere

`hmac_for_alg` / `Signer::hmac` / `Verifier::hmac` / `encode` / `decode` take `key : Bytes`
without checking its length. `Jwk::from_json("{\"kty\":\"oct\",\"k\":\"\"}")` returns a JWK whose
`to_secret_bytes()` is empty. jsonwebtoken 12 refuses this:
`EncodingKey::from_secret(&[])` / `DecodingKey::from_secret(&[])` →
`ErrorKind::InvalidKeyFormat` (`src/encoding.rs:35`, `src/decoding.rs:96`). golang-jwt
accepts it, as Pion does.

Why P1: the usual way this happens is `secret = env("JWT_SECRET").to_bytes()` with the variable
unset. Anyone can then mint tokens. The diff row and the forging test:

```
key/empty_key_signed_empty   pion=OK sub=616c696365   rust=ERR   go=OK
pion_sign/empty_key          pion=OK                  rust=ERR   go=OK
```

Fix: return `Err(InvalidKey…)` for an empty key in `encode`, `decode`, `Signer::hmac` and
`Verifier::hmac` (these need a `Result`, or a check inside `sign_fn`/`verify_fn`), and in
`Jwk::from_json` / `to_secret_bytes`. Optionally add a minimum length (RFC 7518 §3.2:
key ≥ hash output size).

### F2: `exp` is not required by default

`Validation::new` / `with_algorithms` set `required_spec_claims: []`. jsonwebtoken 12
`Validation::new` sets `required_spec_claims = {"exp"}` (`src/validation.rs:120-131`).
`decode(tok("{\"sub\":\"admin\"}"), …, Validation::new(HS256), now)` succeeds, so a token
from a debug tool or a buggy issuer stays valid forever. Fix: default `["exp"]`.

### F3: Unexpected `aud` accepted

With `validation.aud = None`, Pion skips audience processing completely. jsonwebtoken 12
defaults to `validate_aud: true` and rejects a token that has `aud` when the verifier
names none (`(TryParse::Parsed(_), None) => InvalidAudience`, `src/validation.rs:322-345`),
as RFC 7519 §4.1.3 requires. With Pion, a token minted for `billing-service` can be
replayed against any other service that shares the HMAC key. Fix: add
`validate_aud : Bool = true`; when it is set and `aud` is present but `validation.aud` is
`None`, return `InvalidAudience`.

## P2 findings

### F4: Non-finite floats (`1e400` → `inf`; serializer writes `inf` / `nan`)

`parse_double_simple` multiplies by 10.0 up to 1000 times, so `1e400` becomes `+inf` and
the token is accepted. This is the **only** PION_ONLY_ACCEPTS row in the whole corpus;
serde_json and encoding/json both reject "number out of range". `write_json_value` prints
`Float` with `Double::to_string`, which emits `inf`, `-inf` and `nan`. `encode` therefore
signs payloads that are not JSON. `run_audit.sh interop` prints them:

```
pion_sign/float/f_inf        {"sub":"f_inf","exp":4000000000,"f":inf}
pion_sign/float/f_nan        {"sub":"f_nan","exp":4000000000,"f":nan}
```

All three verifiers reject these tokens, Pion's own `decode` included. Fix: reject
non-finite values in `parse_number` and in `encode` / `json_stringify` (return `Err`),
or emit `null` as serde_json does.

### F5: Float parsing is not correctly rounded

`parse_double_simple` accumulates the fraction as `acc + d * scale` with `scale *= 0.1`
and applies the exponent by repeated multiplication:

| input | Pion | correct (serde_json / Go / IEEE) |
| --- | --- | --- |
| `0.3` | `0.30000000000000004` | `0.3` |
| `1.7976931348623157e308` | `1.7976931348623145e+308` | `1.7976931348623157e+308` |
| `-0.0` | `0` (sign lost) | `-0.0` |
| `Float(1.0)` → stringify → parse | `"1"` → `Int(1)` | `1.0` → float |

(`2.675` and `1e23` happen to be exact; they are kept as `control_float_parse_*`.)
Custom claims that carry money, scores or coordinates change value after a decode and
re-encode. Fix: a correctly rounded parser (Eisel-Lemire with a big-decimal fallback,
or fall back to the runtime's `strtod`) and a float printer that always keeps a `.0`
or an exponent.

### F6: Integers outside Int64 in custom claims reject the token

`parse_number` returns `InvalidJson("integer overflow")` for any integer above
`i64::MAX`, also inside custom claims. Tokens that jsonwebtoken and golang-jwt themselves
sign with a `u64` id (`"id":18446744073709551615`) fail Pion verification:

```
rust_sign/custom_u64_max   pion=ERR   rust=OK sub=753634   go=OK sub=753634
go_sign/custom_u64_max     pion=ERR   rust=OK sub=753634   go=OK sub=753634
```

Keep the strict Int64 rule for `exp`/`nbf`/`iat`. That rule is correct and covered by
`control_numericdate_int64_edges`. For custom claims, fall back to `Float` (or add a
`BigInt`/raw-number variant) instead of failing.

### F7: Non-integer NumericDate rejected

RFC 7519 §2 says NumericDate is a JSON numeric value and that "non-integer values can be
represented". jsonwebtoken rounds such values (`visit_f64`, `src/validation.rs:376-384`).
golang-jwt parses them as float. Pion returns `InvalidClaims("'exp' must be an integer NumericDate")`:

```
rust_sign/exp_fractional   pion=ERR   rust=OK   go=OK
time/exp_float_exp_form    pion=ERR   rust=OK   go=OK      (exp: 4e9)
time/nbf_float_past        pion=ERR   rust=OK   go=OK
```

This fails closed, but it breaks interop with issuers that emit millisecond-derived floats.
Accept finite floats in range, apply floor/ceil conservatively (floor for `exp`, ceil for
`nbf`), and keep rejecting non-finite values and values outside Int64.

### F8: `now_unix + leeway` overflow

`validate_claims` clamps a negative leeway to 0 (correct, see `control_leeway_semantics`)
but evaluates `now_unix + leeway < nbf_ts` with wrapping arithmetic. With
`leeway = i64::MAX` the sum wraps negative, so a token with `nbf = 1000000000` gets
`ImmatureSignature`. This fails closed, but it is a real arithmetic bug and makes the
behaviour of "disable time checks with a huge leeway" depend on the sign of the
wrapped sum. The `exp` side (`now - leeway`) does not wrap for `now ≥ 0`, as the control
test shows. Fix: saturating add/sub, or compare `nbf_ts - now_unix > leeway` in a
form that cannot overflow.

### F9: No hard depth cap; recursive parse **and** drop

`max_json_depth` / `json_parse(_, max_depth)` take any value, and both `parse_value` and
the destructor of the resulting `JsonValue` recurse. serde_json hard-caps at 128 and Go
`encoding/json` at 10,000, whatever the configuration. Output of `run_audit.sh probe`:

```
native json_parse nest=50000  max_depth=1e9       rc=0
native json_parse nest=80000  max_depth=1e9       rc=139  (parse returns OK, SIGSEGV while freeing)
native decode()   nest=100000 max_json_depth=1e9  rc=139
native decode()   nest=200000 default depth       rc=0    (JsonDepthExceeded — defaults are safe)
wasm32 json_parse nest=1500   max_depth=1e9       rc=0
wasm32 json_parse nest=2000   max_depth=1e9       rc=1    RangeError: Maximum call stack size exceeded (during drop)
wasm32 json_parse nest=3000   max_depth=1e9       rc=1    RangeError (during parse)
wasm32 decode()   nest=4000   max_json_depth=1e9  rc=1    RangeError  — 4000 levels = ~11 KiB token, under the 16 KiB default
wasm32 decode()   nest=4000   default depth       rc=0
```

The defaults (`max_json_depth: 32`, `max_token_bytes: 16384`) are safe. But on wasm32,
an operator who raises `max_json_depth` to a value that looks harmless (2000–10000)
lets a single unauthenticated header, or a signed payload, crash the process, because
the header is parsed before the signature is checked. Fix: clamp `max_depth` to a hard
cap (≤ 128 is plenty for JWT) inside `json_parse` / `parse_*_json`, and/or make
`parse_value` iterative.

### Smaller gaps (no test; API completeness against jsonwebtoken 12)

- `crit: ["b64"]` (RFC 7797 unencoded payload) is rejected. jsonwebtoken supports it
  (`crit/b64_true`: pion=ERR, rust=OK). Rejecting is the safe choice; the feature is missing.
- No `reject_tokens_expiring_in_less_than`, no `iss` array claim support (jsonwebtoken
  `Issuer::Multiple`), and `validate_nbf` is on by default (jsonwebtoken: off). These are
  policy differences, not bugs.
- `decode_header` hard-codes 16 KiB / depth 32 and ignores `Validation`. That is fine for
  safety but inconsistent.
- `Jwk.alg` / `use` are free strings and are not checked against the supported algorithms.
  They are not used for verification, so this is cosmetic.
- At `exp == now`, Pion rejects the token. That is RFC 7519 §4.1.4 ("MUST be before"), and Go
  does the same; jsonwebtoken accepts it (`exp < now - leeway`). Pion is right here; this
  is noted so nobody "fixes" it.
