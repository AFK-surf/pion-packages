# Seep 0.2

Seep synchronizes causal state and content-addressed blobs across mutually authenticated
byte streams or through a passive object store. Use `SeepEngine::step` to drive
synchronization and `RelayCore::step` to drive a rendezvous relay. Both accept values,
return effects, and use a host-supplied monotonic clock.

## Host contract

- **Byte stream** — `read`, `write`, and `close` with `Ready(n)` for positive byte
  progress, `WouldBlock` for temporary lack of readiness, and `Eof` for closure.
  Preserve write order and keep partial writes until the transport is writable.
  `SeepEffect::Write` emits opaque TLS byte-stream segments that may exceed
  `65,536` bytes (e.g., `65,624` bytes for a full encrypted frame); message-oriented
  hosts (such as WebSocket transports) must split each `Write` into independent
  binary messages of at most `<= 32 KiB` (recommended `<= 16 KiB`), rather than
  RFC 6455 continuation fragments.
- **Dial and listen** — supply a connected stream and unique stream ID. A direct
  client starts with a TLS ClientHello. Candidate streams authenticate inside TLS
  before the engine selects a winner. Relay success only establishes a byte pipe.
- **Clock** — call `step(event, now_ms)` on readiness or when the deadline expires.
  An empty `next_deadline_ms()` lets the host wait indefinitely.
- **Randomness** — supply fresh CSPRNG output for identity creation, TLS handshakes,
  invitations, signing, and per-recipient epoch encapsulation.
- **Blob and object storage** — supply the verified manifest, durable chunk bits,
  and reads requested by the engine. Carry out `BlindEffect` operations through
  the four-method `BlindStore` interface.
- **Local durability** — incremental state updates (`Local`, `Blind`, `Range`, `Delta`,
  `DeltaPart`) emit `PersistDelta(token, batch)` for the host to apply in
  arrival order via `apply_batch_checked` and make durable, while full catalog
  reconciliation emits `PersistState(token, store)`. Use `SeepEvent::BlindDelta`
  only for offline batches already authenticated and decrypted via
  `BlindReplica::pull` (accepted for active full members and for legacy v1
  read-only members without requiring local blob chunks to be registered first). Hosts
  must handle both `PersistDelta` and `PersistState` (as well as `PersistChunk`,
  `PersistPartial`, and `PersistRoster`) and acknowledge the matching token with
  `DurableAck` only after the update is durable, otherwise the single durability
  fence never advances. At most one write is outstanding; until the positive
  ACK, the engine keeps the preceding state and chunk bits in its offers.

Core source is Pion. Its TLS dependency uses the package registry's native
acceleration backend on supported hosts and its Pion backend on Wasm32.
`SessionTicketScope` binds session resumption to the group and epoch.
Initial peer connections use full CNSA 2.0 ML-DSA-87 raw-public-key mutual TLS;
once bound in the current epoch, peers derive in-memory rolling TLS 1.3 External
PSKs (`psk_dhe_ke` with fresh ML-KEM-1024, no 0-RTT) from the TLS Exporter for
subsequent same-epoch reconnects and automatically clear them on restart, epoch
advance, member revocation, or roster freeze.

## Wire contracts

- **Application domain.** SHA-256 of the ASCII string `seep/1`, UTF-8
  application ID, and fixed-width big-endian major version. These identity
  bytes are frozen from v1, so existing device cards, fingerprints and group IDs
  stay valid. Protocol labels are versioned separately: v2 negotiates ALPN
  `seep/2` (SNI `seep.local`); the online engine also offers `seep/1` only to
  recognise a v1 peer and stop with `PeerUpgradeRequired`, and pairing offers
  `seep/2` alone. `ctrl_disc_key(group)` is a group-fixed control discovery key and
  `ctrl_slot(group, peer_fp)` gives every (historical) member its own control relay
  slot; neither depends on the epoch.
- **Membership (v2 equal-member causal roster).** Every active device has the
  same rights: read, write, invite, remove (including the founder), rotate and
  manage. There is no owner, transfer or read-only invitation. The roster is a
  DAG of signed operations
  `"SRO2" || group || signer_fp || signer_grant || parent_count u16 || sorted parents || kind || payload_len u32 || payload`
  (`op_id = SHA-256("seep/2/op\0" || domain || body)`, ML-DSA-87 over
  `"seep/2/sign\0" || domain || body`). Kinds: `0 Genesis` (founder card,
  first-epoch envelope, `confirm32`; its id is the founder grant and the first
  epoch), `1 Admit` (carries a Welcome envelope of the current epoch key: the
  device is active at once, no rotation), `2 Revoke(target_fp, target_grant)`,
  `3 Leave`, `4 EpochAdvance(envelopes sorted by fp, confirm32)` (recipients are
  exactly the active full members of the author's `Anc(op)`), `5 Promote`
  (legacy read-only to full member), `6 KeyShare` (the winning key for a member
  admitted concurrently with a rotation) and `7 ForkVote`. A tenure is
  `(fp, grant_id)`; `grant_id` is the admitting operation id.
  - **Evaluation** (`eval_roster(dag, local_pinned_epoch)`, pure). Rule V: an
    operation is valid only against its own ancestor closure, evaluated from the
    author tenure's anchor (the unique latest epoch that delivered a key to that
    `(fp, grant)`, whether or not its signer was revoked later; lines that lost a
    resolved dispute, and pending lines the author did not choose, never anchor);
    the signer must be an active full member there. Rule C: a pinned epoch `E` is
    a checkpoint. A tenure that existed in `Anc(E)` but is not one of `E`'s
    recipients stays out for good, and it and any tenure it admitted outside
    `Anc(E)` are cut off: their operations outside `Anc(E)` are ignored. Tenures admitted after `E` by `E`'s recipients are
    unaffected, and `E`'s recipients are not voided by a late revocation of
    their inviter. Stage 1 settles acyclic revocations source to sink: an
    operation of a removed device stays in force only if every effective
    revocation of it saw the operation. Stage 2 never picks a mutual-revocation
    winner by hash: a cycle is a `Dispute`; a party's operations before the fork
    stay in force, those after wait; pinned sides keep their own group
    (`MutualRevokeSplit`), an unaligned device sees `PendingDispute` and signs a
    `ForkVote`. The quorum `M_fork` is read from the DAG (full tenures in the
    common past of every competing revocation); only alive members of it vote,
    and a line with strictly more than half wins (`DisputeResolved`; a pin on a
    losing line moves to the winning epoch, never to no pin). Stage 3 picks the
    epoch: causally maximal epochs whose signer's operation is in force, smallest
    op id; with a pin only the pin or its descendants qualify (it stays on the pin
    with `needs_epoch_for_blind_write` rather than step back); while a dispute is
    pending the last pre-fork epoch stays. A removed, void or departed tenure that
    still holds the winning key (envelope, Welcome or KeyShare) sets
    `needs_epoch_for_blind_write`; members without the key appear in
    `missing_keyshare_targets`. Concurrent leaves keep the smallest leave op id.
    Concurrent epochs over the same members that a pin cannot follow merge: the
    side whose latest epoch has the larger id sets `needs_epoch_for_blind_write`
    and rotates over both. `MutualRevokeSplit` is a notice for the host (a
    cut-off device revoked a current member), not a fault.
  - **Keys.** Every envelope is ML-KEM-1024 + AES-256-GCM with AAD
    `(domain, group, parents frontier digest, peer fp)`. `confirm32 =
    HMAC-SHA384(derive(key, "seep/2/epoch-confirm", group), unsigned bytes)[..32]`
    is checked in constant time before a key is used. `EpochHealer` rate-limits
    self-healing (one new EpochAdvance per bad epoch, `SuspectEpochSigner` after
    two consecutive faults by one signer, counted per signer). Removal is `Revoke`
    followed by `EpochAdvance` in one local transaction. Before any rotation the
    host calls `reassert_targets` and signs a `Revoke` for each tenure it returns:
    the local pin may know an exclusion the graph does not prove yet, and
    `sign_epoch_advance` refuses to seal for a tenure the local view does not
    count as a member. When it receives history a device moves its pin to its
    own anchor (`adopt_anchor`): from no pin or the genesis, or forward along its
    pinned line, never onto an epoch that seals for a tenure its checkpoint excluded.
  - **v1 migration.** A v1 `roster.bin` (byte 32 is the v1 fork flag) is
    replayed by the isolated v1 verifier and becomes a zero-signature
    `MigratedV1Base`: former owner and read-write devices are equal full members,
    former read-only devices are `LegacyReadOnly` until a `Promote` or the first
    v2 `EpochAdvance` (which retires them). Forked v1 rosters are not migrated.
    The root node id is the v1 genesis id, so devices that upgraded at different
    v1 tips share a root; roster pages carry the missing v1 operations
    (a `"SRT1"` record with the sender's v1 tip, then `"SRO1"` records) and the
    longer non-forking v1 prefix is merged; blind handoff records carry them too.
  - **Storage.** `encode` writes one file:
    `group_id || 0x02 || base_kind || base || ops || pin`; v1 decoders reject it
    cleanly. A roster is at most 32 MiB and one operation at most 450,000 bytes;
    admissions stop locally at 12 MiB so removals always fit.
  - **Active member trust boundary:** All active members share a common trust
    boundary over CRDT data writes and causal context (`DotContext`). Enforcing
    write revocation relies on `Revoke` + `EpochAdvance`, not on unsigned causal
    context validation between active writers. Any compromised active member can
    forge future sequence numbers for another actor, causing the victim device's
    subsequent local writes to fail loud with `SeepError::State`; even after
    revoking the compromised member, those forged sequence numbers remain in the
    causal context, so full recovery requires the victim device to rejoin with a
    fresh device identity. Removal cannot recall plaintext already read, keys
    already delivered or cloud credentials already obtained.
- **Invitation.** The profile's four-character `invite_prefix` (for example
  `EXM2`) starts every v2 code; `legacy_invite_prefixes` (the old read-write and
  read-only prefixes) are rejected with `LegacyInvite`. The remaining 95
  characters encode 71 bytes using unpadded base64url. Byte 0 holds the endpoint
  kind and bytes 1–32 hold the secret. Kinds 1 and 2 carry an IPv4 or IPv6
  address followed by a big-endian port. Kind 3 carries a relay slot in bytes
  33–64. Unused bytes in kinds 1–3 are zero. Kind 4 carries a relay slot in bytes
  33–64, a nonzero IPv4 address in bytes 65–68, and a big-endian port in bytes
  69–70. `PairingSession` authenticates both raw public keys, then the initiator
  commits with its card; the responder answers with its commit and the Pre-SAS
  binding `group_id || issuer_grant`, which is mixed into its commitment and the
  six-digit code. The invitation id binds domain, group, issuer tenure and
  ticket. After confirmation the issuer signs an `Admit` and streams the roster
  as a paged Welcome (`WelcomeStart`, at most 64 pages of at most 1 MiB / 64 records,
  `WelcomeEnd` digest). No key travels in clear: the applicant opens it from its
  `Admit` envelope and checks `confirm32`.
- **Synchronization.** A 16-byte keyed summary covers ordered live-entry
  commitments, the complete causal context (including holes), roster tip, and
  epoch ID. `Offer` advertises what is durable. `Want` requests an exact range,
  a complete-context follow-up, blob bytes, or a paged catalog. State fragments
  and signed storage segments are capped at 4 MiB. `Data` fulfils
  that request. Range leases are disjoint locally and never update causal state
  on their own. A complete-context follow-up removes versions that are outside
  the fetched ranges. Each frame is at most 65,536 bytes including its
  four-byte length and continuation bit. A reassembled message is capped at
  16 MiB. Rosters never travel whole: `Want 7` (target tip, cursor, known heads)
  and `Data 8` (target, start, next, more, operations) page the canonical
  topological diff in pages of at most 1 MiB and 64 operations. A device that
  is no longer a member may still connect over a `HistoricalRosterOnly` stream:
  no data frames, a bounded number of pages, and only the history up to the
  epoch that removed it.
- **Blobs.** Values through 16 KiB can be inline. Blob manifests use BLAKE3 and
  256 KiB logical chunks, including the empty manifest. Stream pieces can
  resume within a chunk. Peers offer a chunk only after verification and durable
  acknowledgement. An origin stripes first copies over eligible writable
  peers. An idle origin makes missing chunks available directly when peers cannot
  complete the transfer over their other routes. Each peer has a six-chunk receive window and each receiver budgets
  16 MiB of chunk payload across peers.
- **Rendezvous.** TCP starts with
  `"SEEP" | 01 | l/d | flags | 00 | slot[32] | [mac[16]]`. WebSocket uses
  `/v1/meet/<64hex>?r=l|d[&m=<32hex>]` on an endpoint such as
  `wss://relay.example.net`. Bit 0 signals a MAC on TCP. A new listener replaces
  the old listener. With no waiting listener, an empty slot returns TCP
  `0x10` or HTTP 404, and an active splice returns conflict. A splice frees the
  waiting seat. The optional access MAC is the first 16 bytes of HMAC-SHA256
  over the ASCII label `seep/1/meet-mac`, a zero byte, and the raw 32-byte slot. Each splice gets two 64 KiB directions, pauses a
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

Within each authenticated storage generation prefix, the host uses paths `r/<op_tag>`, `w/<wtag>/<gen>/<seq>`,
and `b/<2hex>/<blob_tag>/{m,pack/<index>}`. Generations and segment numbers
use zero-padded decimal. List a generation directory one level at a time in
name order, and create immutable names with exclusive semantics. Publish an epoch change
in the preceding epoch namespace so offline members can authenticate it and open
their own new epoch envelope: `BlindKeys::seal_handoff` writes every signed
operation after the old epoch up to the new one (never a key in clear), and
`SignedRoster::apply_handoff` verifies one hop at a time.

A writer uploads content before publishing a reference. Supply one pack at a
time when requested by the replica. AES-GCM sealing keeps at most one 4 MiB
pack buffer. Packs with fewer than 16 bytes after the first chunk need a
temporary chunk buffer. Immutable log objects use
ChaCha20-Poly1305 with a per-object key.
The authenticated manifest carries the detached chunk tags. The same epoch
key, domain, and digest give the same derived blob key on retry. Signed,
hash-linked segments use the same causal delta encoding as stream
synchronization. A create collision reads and verifies the winning segment
before joining its state and checkpointing at the next generation. Export and
restore the replica checkpoint to retain writer sequence and scan progress.
The GC planner has its own authenticated checkpoint for the grace period and
retirement timestamps.

`SeepGcPlanner` uses every live concurrent reference and local pins. Remote
sweep eligibility requires an observed live-to-dead transition in verified,
durable remote state. Unknown listed objects remain protected. A missing
object referenced by a live state triggers a repair request. Whole-namespace
retirement requires a durable checkpoint in the next namespace and signed
approval from every active writer.

## Verification

```sh
pionc fmt --check packages/seep
pionc check --json --include-tests packages/seep
pionc test --json packages/seep
pionc build --target wasm32 -o /tmp/seep.wasm packages/seep/wasm_smoke
sh packages/seep/bench/run_bench.sh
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
