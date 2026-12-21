# Seep 0.1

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
  `BlindReplica::pull` (accepted for both active `ReadWrite` and `ReadOnly`
  members without requiring local blob chunks to be registered first). Hosts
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

- **Application domain.** SHA-256 of the ASCII protocol name `seep/1`, UTF-8
  application ID, and fixed-width big-endian major version. This domain binds
  group IDs, invitations, the TLS exporter, device signatures, and offline
  object names and keys. Every application uses ALPN `seep/1` and SNI `seep.local`.
- **Membership.** The genesis public key and group ID anchor one linear,
  single-owner `SignedRoster` hash chain (`predecessor == tip`). Only the
  current `owner` can sign membership operations; any operation signed by a
  non-owner (whether read-write or read-only) is rejected with
  `Authentication`. Ownership moves explicitly via `TransferOwner` to an
  active read-write member (the current owner cannot revoke itself directly).
  Operation IDs commit to canonical signed content (`SHA-256(op.bytes)`), so
  re-signing the same change is idempotent; two distinct valid operations
  signed by the same owner on the same predecessor trigger equivocation
  detection, truncating to the common prefix and permanently freezing the
  roster fail-closed (`forked = true`, persisted by `encode`/`decode`).
  A revocation suspends use of the current epoch until a new epoch is
  published. During that window raw-key mutual TLS only carries signed roster
  catch-up. Read-only members can relay signed roster operations. Content
  exchange requires proof of the current epoch.
  - **Retired/former owner key & signing discipline:** Because equivocation
    detection freezes any node that observes two distinct valid operations by
    the owner at a given predecessor, an old owner key that already transferred
    ownership can still cause nodes receiving a conflicting back-signed
    operation on a historical predecessor to freeze permanently (`forked = true`),
    preventing silent takeover or split-brain. **Retired devices** must destroy
    their old signing key; **devices that remain in the group after transferring
    ownership** (each device holds a single identity key) must never back-sign
    conflicting operations against historical predecessors. Recovering from a frozen roster
    requires creating a new group. Likewise, the host must apply and durably
    persist each locally signed roster change before signing the next one, and
    must never hand a locally signed roster change to any peer, pairing session,
    or passive storage before local durability completes.
  - **Active `ReadWrite` trust boundary:** All active `ReadWrite` members share
    a common trust boundary over CRDT data writes and causal context
    (`DotContext`). Enforcing write revocation relies on revoking the member
    and advancing the epoch (`Revoke` + `EpochAdvance`), not on unsigned causal
    context validation between active writers. Any compromised active
    `ReadWrite` member can forge future sequence numbers for another actor,
    causing the victim device's subsequent local writes to fail loud with
    `SeepError::State` (note that re-submitting an older `LocalDelta` already
    superseded by a newer local write also triggers `SeepError::State`, as it
    is indistinguishable in final state from a future-sequence swallow); even
    after revoking the compromised member, those forged future sequence numbers
    remain in the causal context, so full recovery requires the victim device
    to rejoin with a fresh device identity.
- **Invitation.** A distinct four-character application prefix identifies the
  role. The remaining 95 characters encode 71 bytes using unpadded base64url.
  Byte 0 holds the endpoint kind and bytes 1–32 hold the secret. Kinds 1 and 2
  carry an IPv4 or IPv6 address followed by a big-endian port. Kind 3 carries a
  relay slot in bytes 33–64. Unused bytes in kinds 1–3 are zero. Kind 4 carries
  a relay slot in bytes 33–64, a nonzero IPv4 address in bytes 65–68, and a
  big-endian port in bytes 69–70. Older decoders reject kind 4. A relay URL is
  configured separately by the host. `PairingSession` authenticates possession
  of both raw public keys, exchanges four commit and reveal messages bound to
  the TLS exporter, then presents a six-digit code. A confirmed issuer sends the
  signed roster and epoch key in an encrypted Welcome. The applicant verifies
  the issuer, its invitation redemption and role, and its envelope for a new
  epoch before opening a sync engine.
- **Synchronization.** A 16-byte keyed summary covers ordered live-entry
  commitments, the complete causal context (including holes), roster tip, and
  epoch ID. `Offer` advertises what is durable. `Want` requests an exact range,
  a complete-context follow-up, blob bytes, or a paged catalog. State fragments
  and signed storage segments are capped at 4 MiB. `Data` fulfils
  that request. Range leases are disjoint locally and never update causal state
  on their own. A complete-context follow-up removes versions that are outside
  the fetched ranges. Each frame is at most 65,536 bytes including its
  four-byte length and continuation bit. A reassembled message is capped at
  16 MiB.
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
their own new epoch envelope.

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
