# Passive storage of `seep`

`BlindKeys` are built from the epoch id and `K_read`, so every member can read the
passive store; only active read-write members sign segments, and a reader's segment is
refused. Every name starts with `v4/`. The older layout under `g/` is neither read nor
written; once no member uses it, `remove_retired_layout` deletes the names under `g/`
and nothing else.

| Name | Object |
|---|---|
| `v4/p/<2hex>/<tag>` | data pack, at most 4 MiB of plaintext |
| `v4/m/<2hex>/<tag>` | manifest page or manifest root |
| `v4/tomb/{p,m}/<2hex>/<tag>` | delete marker of that object |
| `v4/k/<epoch tag>/<slot>` | keyring: the read keys of earlier epochs |
| `v4/e/<epoch tag>/…` | writer heads, roster handoff, rotation markers, writer registry, catalog and credentials of one epoch |

## Objects

**Content objects** do not belong to an epoch. Name and key derive from the read key of
the epoch that created the object, a retry number and the hash of the plaintext, so a
change of epoch uploads nothing again. A pack holds only the chunks the store does not
have yet: `BeginBlobFrom(manifest, bases)` takes the digests of earlier versions, and
the new manifest pages refer to their packs by reference, offset and length. If a name is
taken, the object is read back and compared, and a damaged one is replaced under
the next retry number. `NeedPack(job)` names the chunks of one pack; answer it with
`BlindKeys::seal_pack` or `seal_pack_buffer`. Read a blob with `begin_blob_verify`,
which streams one page or pack at a time.

**Segments** carry a causal delta batch plus pointers to the blobs it refers to.
They are Ed25519-signed, hash-linked, and start with a one-byte signature
algorithm (`sig_alg`, 0 = Ed25519; anything else fails verification). The fixed overhead
is 173 bytes, and 177 with an empty pointer table. `Publish` takes the committed delta batch, not the
whole store, and leaves out what other writers already published. The first publication in an epoch
is a checkpoint with pointers to all live content the replica knows.
`verified_batches` returns the `VerifiedBlindBatch` values which `BlindDelta` accepts;
nothing else can create one.

**Control objects.** Keys in a keyring are checked against the confirmations in the signed
roster (`confirms_epoch_keys`) and dropped if they do not match. Rotation and delete
markers are sealed with a key derived from `K_rw`, so read-only members cannot forge them.
Before its first publication, a writer marks the epochs it left as rotated and enters
itself in the registry of the new epoch, which tells collectors whose heads to read.

**Durable state** is a set of small rows. Before executing effects, store what
`BlindReplica::take_changes` and `BlindCollector::take_changes` return, both in
one transaction, and pass all rows to `restore` after a restart, together with the
keys of the current epoch. The keys of earlier epochs are among the rows, encrypted under a key
derived from the current read key and the device. A replica that met a conflicting head stays locked
across restarts and answers `BlindRescanRequired` until `scan_writer` succeeds.
Then send `Recheck` to resume unfinished checks. `now_ms` has to be
elapsed time that never goes back, also across restarts.

## Collection

`BlindCollector` deletes objects it saw become unreferenced, a grace period (24 hours by
default) later. It never deletes objects it did not see referenced. Collector and writers
meet through delete markers:

1. The collector stores a delete marker, then reads by name the rotation marker, the writer
   registry and the new heads of every writer. It deletes the object only if none of them
   referenced it and its own marker is still there. A rotation withdraws the markers. Anything
   unreadable stops the round, and so does a registered writer the collector's roster does not
   list as one.
2. A writer publishes a head, then looks for the marker (`Get`) and the object (`Exists`) of
   everything the head refers to. On a hit it stores the content under the next retry number,
   publishes the new pointer and looks again. It may skip objects that a *settled* pointer, one whose
   own check is done, referenced when the writer had caught up with every writer at
   most half a grace period ago.

The collector needs a store with `can_delete()`. All replicas of a group must use the same
grace period. The handshake assumes that a completed write is visible to reads by name, that
requests and deletions take effect within one grace period, and that clocks run at similar
rates. Listings may be stale: collection does not use them.

Known limits:

- An epoch has at most 4,096 registry, keyring and rotation marker slots each. Beyond that, writers cannot
  register (`Limit`) and collection stops.
- Objects that no head ever referenced (an upload abandoned before publication, or the
  first copy when a marked name was reused) are not collected.
- A writer that stops in the middle of a checkpoint, or before it checked a pointer, holds up
  the collection of what it may refer to until it returns or is removed from the roster.
- A writer that stays in the old epoch may refer to objects that a collector in the new epoch
  deletes. Its own check finds them missing once it follows, and it uploads them again.
- A removed writer still knows the write key of its old epoch and can forge markers for that epoch.
  Such markers cause extra uploads, not deletions.
- If the roster forks into two concurrent epochs, members of one cannot read objects created in the
  other until a later epoch joins both.
- Bringing back a blob right after its collection uploads its packs twice, because the marker of
  the old name is only found by the check after publication.

`SealedGen` retires the whole prefix of an earlier storage generation as an administrative reset.
It requires a durable checkpoint in the next one and an Ed25519 approval, also with
`sig_alg`, from every active read-write member.
