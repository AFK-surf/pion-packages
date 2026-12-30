# noise

Pure Pion implementations of `Noise_IK_25519_ChaChaPoly_BLAKE2s` and `Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s`. The caller supplies framing, prologue, long-term private keys, and fresh ephemeral private keys from a cryptographic random source. Pass a 32-byte PSK for IKpsk2 or `None` for IK.

The initiator writes then reads, and the responder reads then writes. Either message can carry an early payload. Responder applications can inspect the authenticated static key with `remote_static` before replying. A failed authentication preserves the receive step and transcript. After the second message, use `split` once for ordered transport with independent send and receive nonces. A datagram protocol with its own counter and replay policy can use `split_keys` once instead.

The package follows [Noise Revision 34](https://noiseprotocol.org/noise.html). Both profiles are tested against the complete matching [Cacophony vectors](https://github.com/haskell-cryptography/cacophony/tree/master/vectors), including the handshake transcript and alternating transport records. The nonce increment and exhaustion check can be extracted to Lean. Noise uses the shared BLAKE2s, HKDF and AEAD primitives from `crypto`.

## Hybrid IKhfs+psk2 (v0.2.0)

`Noise_IKhfs+psk2_25519+MLKEM768_ChaChaPoly_BLAKE2s` adds an ephemeral ML-KEM-768 key exchange (from `mlkem768`) to IKpsk2, as the hybrid WireGuard handshake of wireguard-go does. After `e, es` the initiator sends its fresh 1184-byte encapsulation key, encrypted under the `es` key with nonce 0, then its static key with nonce 1. After `e, ee` the responder sends the encrypted 1088-byte ciphertext and mixes the KEM shared secret into the chaining key before `se` and the PSK. Messages grow by 1200 and 1104 bytes. `HandshakeState::initiator_hfs` takes a fresh 64-byte ML-KEM seed, `responder_hfs` and `InitiatorProbe::finish_hfs` take 32 bytes of fresh encapsulation randomness, and `inspect_initiator_hfs` opens a hybrid first message. `is_hybrid` reports the pattern. The classic and hybrid constructions are domain separated, so neither side accepts the other's messages.

`split_keys` and `HandshakeState::wipe` zero the ephemeral X25519 key, the ML-KEM seed or randomness, the ML-KEM decapsulation key and the chaining key in place. Call `wipe` when abandoning a handshake. Long-term keys and the PSK belong to the caller and are not modified.

For device-level responder dispatch, `inspect_initiator` opens the initiator static key and returns an opaque transcript. `InitiatorProbe::finish` authenticates the early payload and prepares the response using the selected peer policy. The handshake transition function and nonce arithmetic are marked for Lean extraction.
