# argon2

Pure-Pion [RFC 9106](https://www.rfc-editor.org/rfc/rfc9106) Argon2id / Argon2i / Argon2d password hashing and PHC string format codec.

- **Zero `World` dependencies**, zero C code, **Wasm32 compatible**
- Reuses `crypto::Blake2b`, `crypto::constant_time_eq`, and `base64`
- Covers all RFC 9106 §5.1 (Argon2d), §5.2 (Argon2i), and §5.3 (Argon2id) official test vectors
- Configurable DoS limits (`Limits`) on memory, passes, parallelism, and output length before allocation
- Wipes internal memory matrix and intermediate hashes before returning

## Usage

```pion
import "argon2"

let phc = argon2::hash_password(
  "correct horse battery staple".to_bytes(),
  salt_bytes,
  argon2::Variant::Argon2id,
  argon2::Params::default(),
)?

let valid = argon2::verify_password("correct horse battery staple".to_bytes(), phc)?
```
