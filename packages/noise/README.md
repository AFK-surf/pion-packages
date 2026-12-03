# noise

Pure Pion implementations of `Noise_IK_25519_ChaChaPoly_BLAKE2s` and `Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s`. The caller supplies framing, prologue, long-term private keys, and fresh ephemeral private keys from a cryptographic random source. Pass a 32-byte PSK for IKpsk2 or `None` for IK.

The initiator writes then reads, and the responder reads then writes. Either message can carry an early payload. Responder applications can inspect the authenticated static key with `remote_static` before replying. A failed authentication preserves the receive step and transcript. After the second message, use `split` once for ordered transport with independent send and receive nonces. A datagram protocol with its own counter and replay policy can use `split_keys` once instead.

The package follows [Noise Revision 34](https://noiseprotocol.org/noise.html). Both profiles are tested against the complete matching [Cacophony vectors](https://github.com/haskell-cryptography/cacophony/tree/master/vectors), including the handshake transcript and alternating transport records. The nonce increment and exhaustion check can be extracted to Lean. Noise uses the shared BLAKE2s, HKDF and AEAD primitives from `crypto`.

For device-level responder dispatch, `inspect_initiator` opens the initiator static key and returns an opaque transcript. `InitiatorProbe::finish` authenticates the early payload and prepares the response using the selected peer policy. The handshake transition function and nonce arithmetic are marked for Lean extraction.
