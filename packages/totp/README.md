# totp

Pure-Pion [RFC 4226](https://www.rfc-editor.org/rfc/rfc4226) HOTP, [RFC 6238](https://www.rfc-editor.org/rfc/rfc6238) TOTP (SHA-1 / SHA-256 / SHA-512, 6–8 digits), constant-time replay-resistant verification, and `otpauth://` Key URI codec.

- **Zero `World` dependencies**, zero C code, **Wasm32 compatible**
- Reuses `crypto` (HMAC-SHA1/256/512, `constant_time_eq`), `base64` (Base32), and `url`
- Covers all RFC 4226 Appendix D (10 vectors) and RFC 6238 Appendix B (18 vectors)

## Usage

```pion
import "totp"

let auth = totp::parse_otpauth_uri("otpauth://totp/Acme:alice@example.com?secret=JBSWY3DPEHPK3PXP")?
let code = auth.generate_totp(now_unix_sec)?
let step = totp::verify_totp_no_replay(auth.secret, code, now_unix_sec, 30, 6, totp::Algorithm::Sha1, 1, last_step)?
```
