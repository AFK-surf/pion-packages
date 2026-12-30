# mlkem1024

Pure Pion [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) ML-KEM-1024, backed by [mlkem_core](../mlkem_core). The library needs no `World` and works on Native and Wasm32.

| Parameter | Value |
| --- | --- |
| `k`, `η1`, `η2`, `du`, `dv` | 4, 2, 2, 11, 5 |
| Encapsulation key | 1568 bytes |
| Decapsulation key | 3168 bytes |
| Ciphertext | 1568 bytes |
| Shared secret | 32 bytes |

```pion
import "mlkem1024"

let kp = mlkem1024::keygen(seed64)?                     // seed64 = d || z
let enc = mlkem1024::encapsulate(kp.encapsulation_key, m32)?
let k = mlkem1024::decapsulate(kp.decapsulation_key, enc.ciphertext)?
```

Generate each 32-byte seed `d` and `z` and encapsulation randomness `m32` with an approved random bit generator. `keygen_internal(d, z)` accepts the two seeds separately for deterministic use and known-answer tests. The caller owns and must protect the seeds, decapsulation key and shared secrets.

`check_encapsulation_key` checks the length and every encoded coefficient against the modulus (FIPS 203 §7.2). `check_decapsulation_key` checks the length and the stored hash of the embedded encapsulation key (§7.3). Decapsulation returns distinct errors for invalid input lengths or a decapsulation-key hash mismatch. An equal-length ciphertext that fails re-encryption yields the 32-byte secret `J(z || c)` through an arithmetic mask.

The test suite covers every ML-KEM-1024 case in the pinned NIST ACVP FIPS203 corpus: 25 key-generation, 25 encapsulation, 10 decapsulation and 20 key-check cases. The smoke program exercises the public API and implicit rejection. The benchmark compares deterministic key generation and decapsulation with Go’s `crypto/mlkem`.
