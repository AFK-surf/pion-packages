# mlkem_core

Shared pure Pion implementation of [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) for ML-KEM-768 and ML-KEM-1024. Applications can use the parameter-specific [mlkem768](../mlkem768) and [mlkem1024](../mlkem1024) packages for typed key pairs and encapsulation results.

`ParameterSet` selects one of the two fixed wire layouts. Both use centered binomial sampling with η₁ = η₂ = 2. Matrix entries are derived from the public seed on demand, one polynomial at a time. The core applies the FIPS 203 length, modulus and hash checks, and uses an arithmetic mask to choose the implicit-rejection secret after full re-encryption. Secret buffers owned by the core are overwritten before returning. The caller owns the seeds, private keys and returned shared secrets.

The arithmetic and parameter/selection functions are annotated with `#verify`. The parameter-specific packages exercise this core with official NIST ACVP vectors, Wasm32 smoke programs and Go standard library benchmarks.
