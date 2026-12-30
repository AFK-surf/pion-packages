# sha3

Pure Pion [FIPS 202](https://csrc.nist.gov/pubs/fips/202/final) SHA-3 and SHAKE: the Keccak-f[1600] permutation, the sponge construction, the fixed-length hashes SHA3-224 / 256 / 384 / 512 and the extendable-output functions SHAKE128 / SHAKE256. No `World`, no C, Wasm32 compatible.

```pion
import "sha3"

let digest = sha3::sha3_256(data)          // 32 bytes
let wide = sha3::sha3_512(data)            // 64 bytes
let stream = sha3::shake128(seed, 504)     // any output length

// Incremental absorb, then squeeze straight into a caller buffer (no extra copy).
let xof = sha3::Shake128::new()
xof.absorb(rho)
xof.absorb_byte(j)
xof.absorb_byte(i)
let block = Bytes::new(168)
let _ = xof.squeeze_into(block, 0, 168)
```

`Sha3::new_224/256/384/512` give a streaming hasher (`update` / `update_slice` / `finalize`, which resets it for reuse). `Shake128` / `Shake256` absorb incrementally and may squeeze any number of times; absorbing after the first squeeze is ignored. `Sponge` exposes the generic construction for other rates and domain bytes.

`keccak_f1600(mut state, keccak_round_constants)` is the whole 24-round permutation over 25 `UInt64` lanes, written as straight-line θ / ρ / π / χ / ι arithmetic with no data-dependent branches or memory indices; its proofs are about the translation that `pionc extract-lean` gives.

Tests cover the NIST FIPS 202 example messages (empty, `abc`, 448 / 896-bit, 1600-bit `0xA3`, one million `a`) for every instance, inputs one byte below, at and above each rate boundary, long SHAKE outputs crossing several squeeze blocks, the Keccak-f[1600] zero-state permutation vector, and streaming / split-squeeze equivalence.
