# crypto_accel

Cached AES-128-GCM, AES-256-GCM and ChaCha20-Poly1305 keys. Each key supports
`seal`, `open`, and in-place forms with the same ranges, errors and 16-byte
appended tag as `crypto`. Authentication failure leaves the input buffer
unchanged. Call `key.wipe()` with exclusive access to erase the key and
invalidate its aliases. Allocate a separate ChaCha20-Poly1305 key per
concurrent direction because each instance owns working storage.

For a 12-byte nonce, the AES keys use AES-NI and PCLMULQDQ when the x86-64
CPU reports them. On Apple arm64, or Linux and Android arm64 with AES and PMULL,
they use the corresponding ARM instructions. Backend selection runs once per
key, and unsupported CPUs, Windows arm64, RV64 and Wasm32 use `crypto`. Other
AES nonce lengths and all ChaCha20-Poly1305 operations also use `crypto`.
`new_software_only` is available for backend parity tests.

The [Wycheproof](https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1)
fixtures include all 316 AES-GCM and 325 ChaCha20-Poly1305 records at that revision.
The 103 AES-192 records exercise rejection of unsupported key lengths. The
remaining records exercise their algorithm's nonce and authentication contract
on both default dispatch and forced software. See the
[Wycheproof license](testdata/WYCHEPROOF-LICENSE).

Run the Go standard library comparison with
`sh packages/crypto_accel/bench/run_bench.sh /tmp/crypto-accel-bench` from the
repository root on a supported native machine.
