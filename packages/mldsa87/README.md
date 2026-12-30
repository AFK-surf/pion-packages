# ML-DSA-87

Pure Pion implementation of [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) ML-DSA-87 for native and Wasm32. The library uses SHAKE from `sha3` and constant-time byte comparison from `crypto`.

```pion
import "mldsa87"

///|
fn sign_and_verify(seed : Bytes, rnd : Bytes, msg : Bytes, ctx : Bytes) -> Result[Bool, mldsa87::MlDsaError] {
  let (pk, sk) = mldsa87::keygen(seed)?
  let sig = mldsa87::sign_with_rnd(msg, sk, rnd, ctx)?
  Ok(mldsa87::verify(msg, sig, pk, ctx))
}
```

| API | Input and output |
| --- | --- |
| `keygen(seed)` | 32-byte seed to a 2,592-byte public key and 4,896-byte secret key |
| `sign_with_rnd(msg, sk, rnd, ctx)` | Secret key and 32 fresh random bytes to a 4,627-byte hedged signature |
| `sign_deterministic(msg, sk, ctx)` | Secret key to a 4,627-byte signature using an all-zero randomness string |
| `verify(msg, sig, pk, ctx)` | Returns `false` for malformed inputs and invalid signatures |

The caller supplies cryptographically secure key-generation entropy and manages the lifetime of the seed, secret key and signing randomness. Signing wipes its owned intermediate buffers, including on rejection-loop exhaustion. The optional context defaults to empty and accepts up to 255 bytes. Signing runs a variable number of rejection attempts. See FIPS 204 §3.4 for the side-channel considerations of deterministic signing.

The public signing and verification functions use pure ML-DSA's message formatting. With `@noble/post-quantum` 0.7.1, pass `extraEntropy: false` to match `sign_deterministic` or pass the same 32 bytes to match `sign_with_rnd`.

Tests cover all 70 NIST ACVP ML-DSA-87 vectors for key generation and pure external signing and verification, plus boundary and rejection cases. The [benchmark comparison](../../BENCHMARKS.md#ml-dsa-87-010) uses Noble 0.7.1.

```sh
pionc test --release --only-pkg packages/mldsa87
pionc test --release --target wasm32 --only-pkg packages/mldsa87
pionc build --target wasm32 -o /tmp/mldsa87.wasm packages/mldsa87/wasm_smoke
```
