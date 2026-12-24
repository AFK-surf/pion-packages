# Seep 0.3

Seep synchronizes causal state and content-addressed blobs across mutually authenticated
byte streams or through a passive object store. Use `SeepEngine::step` to drive
synchronization and `RelayCore::step` to drive a rendezvous relay. Both accept values,
return effects, and use a host-supplied monotonic clock.

## Cryptographic suite

Seep 3 has one suite and no negotiation:

| Use | Primitive |
|---|---|
| Record and blob AEAD | ChaCha20-Poly1305 (through `crypto_accel`: SIMD on native hosts, the same constant-time Pion code on Wasm32) |
| Content hash, record hash, KDF, MAC | BLAKE3 (hash, `derive_key`, keyed mode) |
| Key exchange and static envelopes | `X25519MLKEM768` (TLS group `0x11EC`): `ml-kem-768` key or ciphertext first, X25519 last |
| Roster (governance) signatures | ML-DSA-87 |
| TLS raw public keys, blind segments, seal approvals | Ed25519 |

TLS 1.3 keeps its own RFC 8446 key schedule (`TLS_CHACHA20_POLY1305_SHA256`). The
hybrid KEM protects recorded traffic and stored envelopes against a future quantum
adversary; Ed25519 authenticates live sessions and blind segments only, while
ML-DSA-87 keeps the roster verifiable by a device that was offline for years. The
measured AEAD choice is in `bench/aead` (native and Wasm32 p50/p95 for 32 B to
4 MiB).

## Host contract

- **Byte stream** — `read`, `write`, and `close` with `Ready(n)` for positive byte
  progress, `WouldBlock` for temporary lack of readiness, and `Eof` for closure.
  Preserve write order and keep partial writes until the transport is writable.
  `SeepEffect::Write` emits opaque TLS byte-stream segments that may exceed
  `65,536` bytes; message-oriented hosts (such as WebSocket transports) must split
  each `Write` into independent binary messages of at most `<= 32 KiB` (recommended
  `<= 16 KiB`), rather than RFC 6455 continuation fragments.
- **Dial and listen** — supply a connected stream and unique stream ID. A direct
  client starts with a TLS ClientHello. Candidate streams authenticate inside TLS
  before the engine selects a winner. A peer presenting the local identity is
  closed before `Authenticated` and reports `SeepError::SelfIdentity`. Relay
  success only establishes a byte pipe.
- **Clock** — call `step(event, now_ms)` on readiness or when the deadline expires.
  An empty `next_deadline_ms()` lets the host wait indefinitely.
- **Randomness** — supply fresh CSPRNG output for identity creation (a 32-byte
  Ed25519 seed, a 32-byte ML-DSA-87 seed and a 64-byte ML-KEM seed), TLS handshakes,
  invitations, roster signatures and per-recipient envelopes.
- **Keys** — `SignedRoster::open_epoch` returns `EpochKeys`. A read-write member holds
  `K_rw`; everyone derives `K_read` from it. Give the engine the opened keys and
  replace them with `SeepEvent::RosterChanged`. Persist the ID from
  `SeepEngine::keys_epoch_id` with the keys and restore it using `new_with_epoch`.
  If the roster knows a newer epoch, the engine pulls roster records over a
  control stream. After persisting the matching KeyShare and checkpoint, it
  can synchronize data on the next connection. Seal writable cloud credentials
  with `BlindKeys::seal_write_credential`, which uses `EpochKeys::rw_secret`.
  `SignedRoster::confirms_epoch_keys` checks `K_read` for the specified current or
  retained epoch. Current tenure and write authority require separate checks.
- **Blob and object storage** — reply to `LoadBlob(digest)` with
  `RegisterBlob(manifest, bits, originated)` when local storage has a verified
  manifest and durable chunk bits. Reply with `BlobUnavailable(digest)` when
  local storage cannot supply them, so 3.1 can request the manifest from a peer.
  Use `blob_manifest(digest)` to read a copy of the verified manifest after the
  engine finishes paging. A host can save it and its durable bitmap for restart.
  Reply to `ReadChunk` with the requested bytes in `ChunkRead`, or with an empty
  payload if the read fails. In 3.1 the engine clears stale availability and
  answers that peer request on the same stream. Use `ForgetBlob(digest)` to
  evict an in-memory seed when its data remains in storage for later reload.
  Carry out `BlindEffect` operations through the four-method `BlindStore` interface.
- **Local durability** — incremental state updates (`Local`, `Blind`, `Range`, `Delta`,
  `DeltaPart`) emit `PersistDelta(token, batch)` for the host to apply in
  arrival order via `apply_batch_checked` and make durable, while full catalog
  reconciliation emits `PersistState(token, store)`. `LocalDelta` is accepted only
  from an active read-write member holding `K_rw`. Use `SeepEvent::BlindDelta`
  only for offline batches already authenticated and decrypted via
  `BlindReplica::pull` (accepted for every active member without requiring local
  blob chunks to be registered first). Hosts must handle `PersistDelta`,
  `PersistState`, `PersistChunk`, `PersistPartial` and `PersistRoster` and
  acknowledge the matching token with `DurableAck` only after the update is
  durable. The control-plane fence serializes state and roster writes. A 3.1
  stream can emit several verified `PersistChunk` effects while that fence is
  pending. Hosts can fsync those writes together and then acknowledge each
  token. The preceding state and availability remain visible until their
  respective positive acknowledgements. Legacy stream pieces can still emit
  `PersistPartial`. For `PersistRoster` alone, use
  `RejectStaleRoster(token)` when the host discards an obsolete candidate before
  writing it. This clears the fence and lets queued persistence advance without
  changing the installed roster, keys or streams. Report storage failures with
  `DurableAck(token, false)`.

For idle decisions, `has_pending_work()` reports queued or active protocol and
durability work, including a short period after a 3.1 seed serves a manifest
or chunk. Use
`has_missing_chunks()` to check for locally missing registered chunks or a
scheduled swarm retry and decide when to reconnect independently.
`is_control_synchronized(stream)` checks that the peer's roster tip recorded at
binding matches the local tip and there is no outstanding roster pull. A removed
member can keep a different tip after receiving only its permitted history.
`is_stream_quiescent(stream)` checks that the stream is synchronized and its known
protocol work and local durability have drained. A quiescent stream can still
have a peer with missing blobs while blob offers are in flight, so the host also
checks `has_missing_chunks()`, its transport write queue, and its reconnect
policy before closing the stream.

Initial and later connections use full mutual Ed25519 raw-public-key TLS 1.3
with `X25519MLKEM768`; there is no session resumption or external PSK (a full
handshake is a few kilobytes). Sync offers `["seep/3.1", "seep/3"]` by default.
Call `set_alpn` to select either version alone or configure their preference
order for new streams. Pairing uses `seep/3`.

## Wire contracts

- **Application domain.** `BLAKE3-derive_key("seep/3 app domain", "seep/3" ||
  UTF-8 application ID || big-endian major version)`. Every label, group id,
  fingerprint and key of v3 is new: v1 and v2 identities, groups, rosters and
  invitations are not accepted. Both sync versions use the same identity domain
  and SNI `seep.local`. `ctrl_disc_key(group)` is a group-fixed control discovery key
  and `ctrl_slot(group, peer_fp)` gives every (historical) member its own control
  relay slot; neither depends on the epoch.
- **Identity.** `DeviceCard` is `ed25519 (32) || ml-dsa-87 (2,592) || ml-kem-768
  (1,184) || x25519 (32)` = 3,840 bytes, with no self-signature: TLS
  `CertificateVerify` proves the Ed25519 key online, pairing carries the card inside
  that channel, and the ML-DSA-87 signature of the admitting operation endorses the
  whole card. The fingerprint is `BLAKE3-derive_key("seep/3 device fingerprint",
  ed25519)` and the actor id its first 16 bytes. `identity.bin` is 161 bytes:
  `0x03 || domain id || ed25519 seed || ml-dsa-87 seed || kem seed`, checked against
  the domain before any key is derived.
- **Membership (v3 causal roster with explicit anchors).** The roster is a DAG of
  signed operations
  `"SRO3" || group || signer_fp || signer_grant || anchor_epoch[32] || parent_count u16 ||
  sorted parents || kind || payload_len u32 || payload` followed by an ML-DSA-87
  signature over `label("seep/3/sign") || domain || body` (`label` is a u32 big-endian
  length and the ASCII bytes)
  (`op_id = BLAKE3-derive_key("seep/3 roster op", domain || body)`). Kinds:
  `0 Genesis` (founder card, first-epoch envelope, `confirm32`; its id is the founder
  grant and the first epoch), `1 Admit(invite, role, card, Welcome envelope)` (the
  device is active at once, no rotation), `2 Revoke(target_fp, target_grant[, checkpoint])`,
  `3 Leave`, `4 EpochAdvance(count u16, role bitmap, envelopes sorted by fp,
  confirm32)` (recipients are exactly the alive members of the anchored view, both
  roles), `5 Promote(target_fp, target_grant, K_rw envelope)` and
  `6 KeyShare(target_fp, target_grant, epoch_id, role, envelope)`. A tenure is
  `(fp, grant_id)`; `grant_id` is the admitting operation id. Unknown kinds are
  refused.
  - **Roles.** `ReadWrite` members write state and blind segments and sign every
    operation. `ReadOnly` members read, sync and seed chunks in both directions, and
    sign only their own `Leave`; they never enter the revocation graph as signers.
    Roles only grow: `Promote` (anchored on the current epoch, carrying `K_rw`)
    opens a new read-write tenure for the same card whose grant is the Promote's
    id and whose issuer is the promoter; while that tenure is valid it replaces the
    read-only one, and it fails through the ordinary admission chain when its
    promoter's operation does not stand (a void Promote grants nothing). There is
    no demotion: revoke and invite again.
  - **Rule V (merge).** With `w = Eval(Anc(op), pin = anchor).epoch_id()`:
    (1) the Genesis is an anchor like every epoch; (2) `anchor_epoch` is an epoch of
    `Anc(op)` that delivered a key to exactly `(signer_fp, signer_grant)` (as a
    recipient, by the tenure's own Admit, a Promote or an effective KeyShare; a key
    delivered to an earlier tenure of the same device does not count); (3) no epoch
    after the anchor on the way to `w` delivered one to it (no stale anchors, yet a
    device waiting for a KeyShare keeps signing); (4) operations that seal the
    current key (`Admit`, `Promote`) need `anchor == w`; the signer must be a member
    of that anchored view, read-write for everything but `Leave`.
  - **Evaluation** (`eval_roster(dag, local_pinned_epoch)`, pure). Rule C: a pinned
    epoch `E` is a checkpoint. A tenure that existed in `Anc(E)` but is not one of
    `E`'s recipients stays out for good, and it and any tenure it admitted outside
    `Anc(E)` are cut off: their operations outside `Anc(E)` are ignored. Stage 1
    settles acyclic revocations source to sink: an operation of a removed device
    stays in force only if every effective revocation of it saw the operation.
    Stage 2 never picks a mutual-revocation winner: a cycle is a `Dispute`; a
    party's operations before the fork stay in force, those after wait; the outcome
    is `PendingDispute` until the device chooses a side with `pin_epoch`, and pinned
    sides keep their own group (`MutualRevokeSplit`). Stage 3 picks the epoch:
    causally maximal epochs whose signer's operation is in force, smallest op id;
    with a pin only the pin or its descendants qualify, never one that seals for a
    tenure the checkpoint excluded (`needs_epoch_for_blind_write` instead). A
    removed, void or departed tenure that still holds the winning key sets
    `needs_epoch_for_blind_write`; members whose key is missing or below their role
    (a reader promoted concurrently with a rotation) appear in
    `missing_keyshare_targets`. Concurrent leaves keep the smallest leave op id.
    Concurrent epochs over the same members that a pin cannot follow merge: the side
    whose latest epoch has the larger id sets `needs_epoch_for_blind_write`. Before
    any rotation the host calls `reassert_targets` and uses `sign_reassert` for
    the returned tenures. A reassertion can cite a checkpoint that kept the
    base tenure but cut its promotion, so it excludes only the promotion.
    `sign_epoch_advance` refuses while any exclusion needs reassertion. Concurrent admissions of one
    invitation, fingerprint or actor settle in op id order. Cards are decoded and
    signatures verified once, when an operation is ingested.
  - **Keys.** Every rotation samples `K_rw`; `K_read = BLAKE3-derive_key(
    "seep/3/epoch-read", group || K_rw)` and `K_rw_secret = BLAKE3-derive_key(
    "seep/3/rw-secret", group || K_rw)`. Writers receive `K_rw`, readers `K_read`.
    An envelope is the 1,120-byte `X25519MLKEM768` encapsulation to the card's KEM
    key and the ChaCha20-Poly1305 wrapped key (1,168 bytes); its key and nonce are
    derived from the 64-byte hybrid secret, the encapsulation, the recipient key and
    the AAD `(purpose, domain, group, parents frontier digest, recipient fp, key
    level, epoch id)`. `confirm32 = BLAKE3-keyed(derive(K_read, "epoch-confirm",
    group), unsigned bytes)` commits to every envelope and is checked in constant
    time before a key is used; a writer checks the `K_read` it derives. `EpochRepair`
    is a local limiter: one repair rotation per bad epoch and a cool-down for a
    signer whose epochs failed twice in a row. Removal is `Revoke` followed by
    `EpochAdvance` in one local transaction.
  - **Storage.** `encode` writes one file: `group_id || 0x03 || count u32 || ops ||
    pin` (Genesis first); older files are refused. A roster is at most 32 MiB and
    one operation at most 320,000 bytes; admissions stop locally at 12 MiB so
    removals always fit.
  - **Active member trust boundary:** All active writers share a common trust
    boundary over CRDT data writes and causal context (`DotContext`). Enforcing
    write revocation relies on `Revoke` + `EpochAdvance`, not on unsigned causal
    context validation between active writers. State is requested from and
    accepted from read-write peers only (readers seed chunks, never relay state),
    and every actor a received batch names (context ranges, entity births and
    tombstones, cell births and clocks) must belong to a tenure that validly held
    the read-write role. A read-only member therefore neither writes nor deletes.
    Writes are not signed per batch yet: a compromised writer can still forge
    sequence numbers for another actor, causing the victim device's subsequent local
    writes to fail loud with `SeepError::State`, and full recovery requires the
    victim device to rejoin with a fresh device identity. Removal cannot recall
    plaintext already read, keys already delivered or cloud credentials already
    obtained.
- **Invitation.** The profile's four-character `invite_prefix` (for example
  `EXM3`) starts every code; `legacy_invite_prefixes` (older protocol versions) are
  rejected with `LegacyInvite`. The remaining 95 characters encode 71 bytes using
  unpadded base64url. Byte 0 holds the endpoint kind and bytes 1–32 hold the
  secret. Kinds 1 and 2 carry an IPv4 or IPv6 address followed by a big-endian
  port. Kind 3 carries a relay slot in bytes 33–64. Unused bytes in kinds 1–3 are
  zero. Kind 4 carries a relay slot in bytes 33–64, a nonzero IPv4 address in bytes
  65–68, and a big-endian port in bytes 69–70. `PairingSession` authenticates both
  raw public keys, then the initiator commits with its card; the responder answers
  with its commit and the Pre-SAS binding `group_id || issuer_grant`, which is mixed
  into its commitment and the six-digit code. The invitation id binds domain,
  group, issuer tenure and ticket. After confirmation a read-write issuer signs an
  `Admit` with the role it chooses and streams the roster as a paged Welcome
  (`WelcomeStart` binds the target tip and epoch, then `RosterPage` carries
  canonical signed operations starting with Genesis). No key travels in clear:
  the applicant opens its key from its `Admit`
  envelope and checks `confirm32`.
- **Synchronization.** A 16-byte keyed summary (BLAKE3 under `K_read`) covers
  ordered live-entry commitments, the complete causal context (including holes),
  roster tip, and epoch ID. `Offer` advertises what is durable. `Want` requests an
  exact range, a complete-context follow-up or blob bytes. State fragments and
  signed storage segments are capped at 4 MiB. `Data` fulfils that request. Range
  leases are disjoint locally and never update causal state on their own. A
  complete-context follow-up removes versions that are outside the fetched ranges.
  Each frame is at most 65,536 bytes including its four-byte length and
  continuation bit. A reassembled message is capped at 16 MiB. Rosters never travel
  whole: `Want 7` (target tip, cursor, known heads) and `Data 8` (target, start,
  next, more, operations) page the canonical topological diff in pages of at most
  1 MiB and 64 operations. Pairing and sync share the same cursor and progress
  checks, with cumulative limits of 32 MiB and 8,192 operations per transfer.
  A control stream for a removed member carries only the history through its
  removal. A control stream for a current member waiting for keys carries
  its roster diff, including any signed KeyShare.
- **Blobs.** Values through 16 KiB can be inline. Blob manifests use BLAKE3 and
  256 KiB logical chunks, including the empty manifest. Peers advertise chunks
  after verification and durable acknowledgement. In 3.0 an origin stripes
  first copies across eligible peers, and stream pieces can resume within a
  chunk. The 3.0 stream window is six chunks.
  In 3.1 Offers carry an empty blob list. `ManifestQuery` (Want 8) requests an
  availability page and optional hashes. `ManifestPage` (Data 9) is at most
  256 KiB including its header. The engine verifies the ordered hashes against
  the BlobRef before using a new manifest. The manifest pull limit is 1,048,576
  chunks (256 GiB). A single request can transfer a full chunk in continuation
  frames. `set_swarm_limits` configures the 3.1 per-peer window from 32 to 64
  (default 32) and shared payload credit from 16 to 32 MiB (default 16 MiB).
  Both member roles can serve manifests and chunks.
- **Rendezvous.** TCP starts with
  `"SEEP" | 01 | l/d | flags | 00 | slot[32] | [mac[16]]`. WebSocket uses
  `/v1/meet/<64hex>?r=l|d[&m=<32hex>]` on an endpoint such as
  `wss://relay.example.net`. Bit 0 signals a MAC on TCP. A new listener replaces
  the old listener. With no waiting listener, an empty slot returns TCP
  `0x10` or HTTP 404, and an active splice returns conflict. A splice frees the
  waiting seat. The optional access MAC is the first 16 bytes of HMAC-SHA256
  over the ASCII label `seep/1/meet-mac`, a zero byte, and the raw 32-byte slot
  (unchanged in v3: it is the wire contract of deployed relays, outside the
  group's cryptography). Each splice gets two 64 KiB directions, pauses a
  source as its destination fills, warns at 120 MiB, and drains at 128 MiB.
  The idle limit is 60 seconds. Waiting `r=l` listeners receive a keepalive
  action after 45 seconds and must send a 1-byte `[0x00]` (`meet_keepalive_byte`)
  keepalive frame within every 120 seconds (recommended 45 seconds) to refresh
  the listening idle timeout. An IP can hold eight listeners. The defaults admit
  60 dials per rolling minute per IP and 256 streams. On
  `RelayAction::Reply(conn, RelayReply::Matched)`, both TCP and WebSocket hosts
  send a 1-byte binary readiness frame `[0x01]` (`meet_ready_byte`) to each
  endpoint before switching to transparent byte forwarding; client `meet/1`
  adapters consume `[0x01]` before feeding subsequent bytes to `SeepEngine` or
  `PairingSession` (which also strip any leading in-flight `[0x00]` keepalive
  bytes).

## Passive storage

`BlindKeys` are built from the epoch id and `K_read`, so every member can read the
passive store; only active read-write members sign segments, and a reader's
segment is refused. Blob manifests and packs are authenticated by `K_read` only,
which every reader also holds; writer signatures on manifests are part of the
next storage revision. Within each authenticated storage generation prefix,
the host uses `r/<op_tag>`, `w/<wtag>/<gen>/<seq>`, `c/<wtag>/<seq>`,
`c/credentials/<slot_tag>`, and `b/<2hex>/<blob_tag>/{m,pack/<index>}`.
Generations and segment numbers
use zero-padded decimal. List a generation directory one level at a time in
name order, and create immutable names with exclusive semantics. Publish an epoch change
in the preceding epoch namespace so offline members can authenticate it and open
their own new epoch envelope. `BlindKeys::seal_handoff` returns one object per
operation to create in the preceding namespace. `BlindKeys::catch_up` lists
those objects through `BlindStore`, verifies the signed graph and opens each
new epoch before following its prefix. Reuse its result to skip old ones.

A writer uploads content before publishing a reference. Supply one pack at a
time when requested. `BeginBlob` skips an available blob; to repair one, call
`observe_missing_blob` first. ChaCha20-Poly1305 keeps at most one
4 MiB pack buffer. Immutable log objects use
it with a per-object key.
The authenticated manifest carries the detached chunk tags. The same epoch
key, domain, and digest give the same derived blob key on retry. Ed25519-signed,
hash-linked segments (only from active read-write members; 172 bytes of overhead
around the encoded batch) use the same causal delta encoding as stream
synchronization. A create collision reads and verifies the winning segment
before joining its state and checkpointing at the next generation. Export and
restore the replica checkpoint to retain writer sequence and scan progress.
The GC planner has its own authenticated checkpoint for the grace period and
retirement timestamps.

`SeepGcPlanner` uses every live concurrent reference and local pins. Remote
sweep eligibility requires an observed live-to-dead transition in verified,
durable remote state. Unknown listed objects remain protected. A missing
object referenced by a live state triggers a repair request. Whole-namespace
retirement requires a durable checkpoint in the next namespace and an Ed25519
approval from every active read-write member. Retirement keeps the roster
handoff objects discoverable in the preceding namespace.

## Sharing

The transport-independent `seep/share-1` protocol uses one frame format for
main-group and guest peers. The host classifies peers after authenticating their
per-share Ed25519 pseudonyms. The 97-byte capability contains a version byte,
32-byte share ID, 32-byte bearer secret, and the publisher's 32-byte public key.
Share writers keep the matching signing seed in their protected credentials.
Each 157-byte `ShareHead` contains `SSH1`, flags, version, soft expiry in Unix
milliseconds, share ID, table size, BLAKE3 table digest and Ed25519 signature.
Integers are big-endian. Flag bit 0 indicates an expiry, and bit 1 is reserved.
The highest `(version, head digest)` wins. The table gives the length and all
256 KiB block digests for each object, sorted by object digest.

`ShareSwarm` reserves incoming guest data before requesting it, with an 8 MiB
pool and four blocks per guest. The host releases a reservation after storing or
discarding the verified block. Corruption disconnects and blacklists the sending
pseudonym. An incoming guest block on a main-group peer must match the host's
authenticated application root and block hash. The current unexpired head
provides the local GC roots. Application roster operations never contain share
heads or expiries. Encrypted peer exchange is limited to 32 addresses per peer
per 120 seconds, and LAN discovery tags rotate every five minutes.

Hosts use `ShareIdentity::tls_client` and `ShareIdentity::tls_server` with
`ConnectionEntropy` to negotiate mutual Ed25519 raw public keys on
`seep/share-1`. Both endpoints check the connected pseudonym and exchange
capability proofs computed with the TLS exporter before admitting the peer
to the swarm. A discovered server pseudonym can also be pinned in TLS.
`ShareCapability::bootstrap_slot` gives the share's independent meet/1 slot.

## Verification

```sh
pionc fmt --check packages/seep
pionc check --json --include-tests packages/seep
pionc test --json packages/seep
pionc build --target wasm32 -o /tmp/seep.wasm packages/seep/wasm_smoke
sh packages/seep/bench/run_bench.sh
pionc build --release -o /tmp/seep-aead packages/seep/bench/aead && /tmp/seep-aead
```

The readiness-driven memory host runs the full TLS and synchronization paths.
The native blocking host uses two threads and the same engine. The Node.js
benchmark reference performs the same TCP and WebSocket request round trip
on the same generated inputs. The runner checks the SHA-256 of every stdout
sample before reporting timings.

The upload probe can be built in release mode from `packages/seep/bench/upload`.
It drives 64 MiB through the one-pack effect interface with a sink that
acknowledges each write before requesting the next pack. Measure peak RSS
for the probe executable separately from compilation.
