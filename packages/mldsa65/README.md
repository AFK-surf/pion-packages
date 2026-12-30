# ML-DSA-65

Pure Pion implementation of [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) ML-DSA-65 for native and Wasm32. The library uses SHAKE from `sha3` and constant-time byte comparison from `crypto`.

```pion
import "mldsa65"

///|
fn sign_and_verify(seed : Bytes, rnd : Bytes, msg : Bytes, ctx : Bytes) -> Result[Bool, mldsa65::MlDsaError] {
  let (pk, sk) = mldsa65::keygen(seed)?
  let sig = mldsa65::sign_with_rnd(msg, sk, rnd, ctx)?
  Ok(mldsa65::verify(msg, sig, pk, ctx))
}
```

| API | Input and output |
| --- | --- |
| `keygen(seed)` | 32-byte seed to a 1,952-byte public key and 4,032-byte secret key |
| `sign_with_rnd(msg, sk, rnd, ctx)` | Secret key and 32 fresh random bytes to a 3,309-byte hedged signature |
| `sign_deterministic(msg, sk, ctx)` | Secret key to a 3,309-byte signature using an all-zero randomness string |
| `verify(msg, sig, pk, ctx)` | Returns `false` for malformed inputs and invalid signatures |

The caller supplies cryptographically secure key-generation entropy and manages the lifetime of the seed, secret key and signing randomness. Signing wipes its owned intermediate buffers, including on rejection-loop exhaustion. The optional context defaults to empty and accepts up to 255 bytes. Signing runs a variable number of rejection attempts. See FIPS 204 §3.4 for the side-channel considerations of deterministic signing.

The public signing and verification functions use pure ML-DSA's message formatting. With `@noble/post-quantum` 0.7.1, pass `extraEntropy: false` to match `sign_deterministic` or pass the same 32 bytes to match `sign_with_rnd`.

Tests cover all 70 NIST ACVP ML-DSA-65 vectors for key generation and pure external signing and verification, plus boundary and rejection cases. The [benchmark comparison](BENCHMARKS.md) uses Noble 0.7.1.

```sh
pionc test --release --only-pkg packages/mldsa65
pionc test --release --target wasm32 --only-pkg packages/mldsa65
pionc build --target wasm32 -o /tmp/mldsa65.wasm packages/mldsa65/wasm_smoke
```
