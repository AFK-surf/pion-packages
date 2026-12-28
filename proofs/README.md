# Package security proofs

A theorem here is about a **model** of a function: a pure Lean function of plain values.
A second theorem says that the program refines the model. It is about the program as compiled code starts from it, which `pionc extract-lean` translates with its heap, threads and external calls.

| Where | What |
|---|---|
| `Models/<Pkg>.lean` | the models of a package's functions |
| `Reps/<Pkg>.lean` | how a value of each of its types lies in a program's heap |
| `Ref/<Pkg>.lean` | `Px.<pkg>.<fn>.ref`: started where the heap holds the arguments, `<fn>` does nothing undefined, and if it returns, it returns what its model says and leaves the heap as the model says |
| `*Proofs/`, `packages/*/proofs/` | the theorems about the models |
| `packages/*/proofs/EvalDiff.lean`, `native.pion` | the same calls, evaluated on the models and run natively |
| `sqlite/` | the same for `sqlite_verify_core` ([README](sqlite/README.md)) |

`ref` is partial correctness: a program that panics or does not end refines every model.
A theorem that a model returns therefore does not say that the program does.
Where a function changes one of its arguments, `ref` has the premise that this argument shares no memory with the others (`Locs.Disj`). A call that passes one buffer as both is not covered.
Five have the premise `DivOk`: the divisor is not zero, and it is not the smallest number divided by -1. Without it the program has no meaning.
They are `effect.ring_slot_add`, `effect.ring_slot_prev`, `ical.jump_grid_to`, `quic.reno_ack_window` and `sqlite_verify_core.pending_byte_page`.
`ref` is about one function, not about who calls it: `crypto.blake3_g` has one, but the compression function of BLAKE3 has its own copy of those steps.

## Running them

```sh
export PIONC=/path/to/pionc PION_SOURCE=/path/to/pion AENEAS_SOURCE=/path/to/aeneas
bash proofs/run_proofs.sh            # all packages but sqlite_verify_core
bash proofs/run_proofs.sh tar time   # what rests on these
python3 proofs/mutate.py regex       # do the proofs notice the faults in mutants.toml?
```

`pionc` and the Pion checkout are those of `PROOFS_PION_REV` in `.github/workflows/ci.yml`, Aeneas is the revision in `proofs.yml`, and Lean comes through elan.
[`build.py`](build.py) names the other variables that it reads and what it checks.
It works in a temporary directory; with `--work <directory>` a second run builds only what changed.

## Changing a function that has a model

Change the model in the same way. If `prefine` still walks through both, `ref` is proved again, and the theorems about the model show whether they still hold.
A new function has no model until a theorem needs one: write the model, add the types it needs to `Reps` and its `ref` to `Ref`.
`build.py` fails for a model without a `ref`, and for a `ref` that takes anything else for granted than what this page says.
It cannot tell whether a model or an entry of `Reps` says what was meant: these are for people to read.

## The compiled proofs CI starts from

The jobs of `proofs.yml` unpack the build directory of an earlier tree, so that Lake builds only the modules that differ.
Make a new one when a change makes the jobs slow, above all with a new `PROOFS_PION_REV` that changes `lean/PionLean`:

```sh
bash proofs/run_proofs.sh   # and proofs/sqlite/run.sh, both with build.py's --work <directory>, on Linux x86_64
tar -C <directory>/proj/.lake/build -c . | zstd -T0 -19 > proofs-seed-linux-x86_64.tar.zst
```

Publish the file as the release `proofs-seed-v<n>` and put its name and SHA-256 into both jobs.

A seed is trusted. Lake compares the hash of every source and import with what the module was built from, and then takes the compiled module as it is: nothing checks again that the proofs in it are the ones in the source.
Whoever can publish a release and change the digest could make a wrong proof pass. A pull request that changes the digest therefore says which commit the seed was built from, and its reviewer runs both scripts of that commit without `LEAN_SEED`: then Lean checks every proof from its source.
That takes much longer than the three minutes a job may take.

## What is proved

`Replay.lean` proves monotonic high-water acceptance, age and counter limits,
rejection after any sequence of accept calls on a 128-block window, and
acceptance of fresh counters and unmarked counters that are still in range.
`Protocol.lean` proves counter bounds, ordered handshake transitions, and
responder slot selection. Authentication precedes confirmation in the packet
receive path. The slot selector models the subsequent rotation.

`DiscoProofs` proves that a change caused by a Pong selects the target of its
matching in-flight probe, that a DERP Pong preserves the best path, and that
consuming a distinct transaction ID leaves a repeat reply with no matching
entry. `step_best_safety` ties a new path to a matching UDP reply and a probe
already in flight before the step. The CallMeMaybe contracts cover the
DERP gate and preservation or withdrawal of the selected path. The ping
accounting contract ties clearing the pending bit to recording the transaction
and emitting its UDP action. `new_bounded` and `step_bounded` establish the
32-ping and 64-endpoint limits at initialization and across every event.

`QuicProofs` covers the `quic` wire and recovery arithmetic. `varint_roundtrip`
shows that every value below `2^62` encodes to its minimal RFC 9000 §16 width and
decodes back to the same value and length, and `encode_varint_injective` follows
from it. `decode_packet_number_window` proves RFC 9000 Appendix A.3 reconstruction
for 8-, 16-, 24- and 32-bit truncations inside the half-window around the expected
number, and `packet_number_roundtrip` composes it with the sender's encoding.
`handshake_level_frames` and `decode_frames_for_level_sound` show that Initial and
Handshake packets admit only PADDING, PING, ACK, CRYPTO and transport
CONNECTION_CLOSE frames. `remove_hp_mask_safe` shows that header-protection removal
stays in bounds for any packet bytes and offset, and the reserved-bit theorems
characterize the first-byte check. The recovery theorems give the exact flow-control
credit and bound RTT, loss-delay and PTO values for arbitrary host clock input;
`pto_closed_form` gives the PTO as `min(base · 2^backoff, recovery_time_max)`, and
`pto_backoff_monotone` shows that a larger backoff never shortens it.
These are total-correctness results (`Spec`) about the models: a model returns
normally, without overflow or bounds failures, and satisfies the postcondition.

`Http3Proofs` covers the `http3` pure Sans-IO protocol core. `field_section_bounds`
proves checked `Int` accounting (`cur_size + name_len + val_len + 32` and field-count
limits) without signed 32-bit overflow. `qpack_static_table_length` and
`static_index_valid` tie the 99-entry immutable QPACK static table in
`qpack_static_table` to `qpack_static_lookup`. `settings_unique` proves the
control stream state machine (`H3_MISSING_SETTINGS` before initial `SETTINGS`,
`H3_FRAME_UNEXPECTED` on duplicate `SETTINGS` or stream/forbidden frames).
`request_quarter_id_roundtrip`, `quarter_id_stream_roundtrip` and
`request_quarter_id_invalid` prove the lossless RFC 9297 bidirectional stream-to-Quarter-Stream-ID
bijection for valid client-initiated bidirectional streams (`id % 4 == 0` and
within QUIC varint bounds) and rejection of all other stream IDs.
`Capsule.lean` proves bounded buffering, error latching, finished-stream handling,
and chunk-splitting equivalence for the shared incremental `http3.CapsuleDecoder`
(`capsule_decoder_with_policy_inv`, `capsule_decoder_new_inv`, `capsule_take_step_spec`,
`capsule_take_capsules_spec`, `capsule_feed_error_latching`, `capsule_feed_finished_spec`,
`capsule_feed_bounds`, `capsule_feed_split_equiv`, `capsule_finish_spec`), together
with single-capsule advancement without batch-array collection (`capsule_feed_one_contract`,
covering offset progression, framing buffer bounds, decoder state, and `run_bytes` semantics)
and chunk-level equivalence against `feed` (`capsule_feed_one_matches_feed`).

`MasqueProofs` covers the `masque` RFC 9297/9298 UDP datagram wire codecs and
capsule-decoder delegation. `udp_datagram_roundtrip` and `udp_context0_roundtrip`
prove RFC 9298 UDP datagram roundtrips (`0x00 || payload` for Context ID 0 payloads up
to `65,527 B` (`65535 - 8`), and opaque extension contexts up to `2^62 - 1`), while
`udp_context0_payload_overflow`, `udp_datagram_context_overflow`, and
`http3_datagram_quarter_id_overflow` prove Context 0 `> 65,527 B` rejection, context
ID `>= 2^62` overflow rejection, and RFC 9297 Quarter Stream ID `>= 2^60` overflow
rejection via the shared `quic` varint and `http3` helpers. `Capsule.lean` adds
wrapper contracts for `masque.CapsuleDecoder` (`masque_decoder_inv_bounded`,
`masque_capsule_decoder_new_inv`, `masque_capsule_feed_error_latching`,
`masque_capsule_feed_finished_spec`, `masque_capsule_finish_spec`,
`masque_capsule_feed_bounds`, `masque_capsule_causal_first_error_sticky`, and
`masque_capsule_feed_split_equiv`), taking semantic body decoding
(`masque.decode_body raw.kind raw.payload = ok res`) as an explicit `DecodeRawSeq`
premise over arrived complete `http3.RawCapsule`s up to and including the first error
without modeling termination of the inner body parser loops. Note that
`masque_capsule_causal_first_error_sticky` assumes shared HTTP/3 framing succeeds across
the whole chunk to yield `raw1 ++ raw2`; prefix invariance across an arbitrary malformed or
oversized HTTP/3 framing suffix is outside this slice and deferred.

The `Ensures` theorems establish partial correctness for successful returns,
and `pong_consumes_tx` and `pong_replay` assume distinct in-flight transaction
IDs (`Nodup`).

`MlkemProofs` checks the ML-KEM-768 and ML-KEM-1024 parameter sets,
the bounds and coverage of the key and ciphertext slices, and both outcomes of
the arithmetic word selection used for implicit rejection.

`TlsProofs` covers the predicates used by the shared TLS handshake. It proves
the conjunction of the applicable pin checks and trust-anchor verdict, that
signing requires all three server-authentication checks, and that a signature
result requires a pending request with the same generation, credential,
scheme and transcript token.

For Encrypted ClientHello (RFC 9849), `ech_config_list_bounds` and `ech_layout_bounds` show that the
ECHConfigList parser returns for every input without a bounds failure, and that the entries and
fields it accepts are complete, ordered and inside the buffer. The state theorems cover the two
functions that decide the handshake. `ech_retry_configs_authenticated` shows that a rejection is
reported exactly when the chain, CertificateVerify and Finished checks for the public name have all
succeeded. `ech_rejected_never_connects` and `ech_offer_connects_only_confirmed` show that a client
that offered ECH reaches application data only if every ServerHello and HelloRetryRequest confirmed
it. `ech_padding_hides_name` shows that names up to `maximum_name_length` give the same padded length.
The theorems take the results of the cryptographic checks as Boolean inputs. The tests and the Go
interoperability cases cover how the handshake computes them.

`HpkeProofs` covers the framing of RFC 9180. Each message advances the sequence number by one, the
last number is refused, and `sequence_unique` with `nonce_injective` shows that one context never
uses a nonce twice. `labeled_input_exact` and `labeled_input_bounded` show that the labeled HKDF
inputs are the exact concatenation of their parts, or refused when they cannot be allocated.

`DnsProofs` covers the SvcParams layout of RFC 9460. `svc_params_bounds` shows that the check returns
for every input, and accepts only complete parameters with strictly increasing keys that fill the
RDATA exactly. `min_ttl_bounds` bounds the TTL of a combined answer, and `recognized_keys` lists the
parameters that can satisfy `mandatory`.
