# Seep filesystem sync core

`seep_fs` constructs causal deltas, projects concurrent versions, matches
`.seepignore` files, and plans local archives. The caller supplies the store,
logical clock, wall-clock milliseconds, and local inventory.

## Local operations

- `put` creates a new birth for every content or metadata edit. Pass the dot of
  the version that the edit was based on. The delta retires the observed
  versions that share its content. The caller reserves five consecutive sequence numbers from the supplied
  birth sequence and applies the whole delta with `apply_batch_checked`.
- `delete` retires the observed content group at the given path and birth.
  Pass the original entity path and projected birth to discard a conflict.
  An incomplete birth is retired individually.
- `rename` retires the source content group and creates a new birth at the
  destination in one delta. Pass `dest_base` to replace an observed destination
  content group. Concurrent destination writes remain available for projection.
- `keep_conflict` copies the selected version into a fresh birth with a clock
  above the current main version. It retires the selected and main content groups.

Each birth carries content, size, mtime in nanoseconds, and executable status.
The content field's type identifies a directory, symlink, or regular file.
Regular files retain a typed `dstate_sync::BlobRef` for transport and collection.
Every field has a fixed sequence offset under its birth. A partially received
version sets `Projection.complete` to false. The host must defer materializing
or deleting that path until projection is complete. A complete projection with
no winner represents an absent path.

## Local projection

Write origin ranks first, followed by logical clock, actor bytes, and sequence.
Each distinct losing content gets a read-only sibling named with its logical
clock, actor ID in hex, and sequence. Pass ordinary local paths, including
ignored paths, as `occupied`. The planner looks up each candidate in the store
and chooses a numbered suffix when the preferred name is occupied.

The caller tracks generated paths by their source path and birth, excludes them
from scanned edits, and materializes them with a no-replace file operation.
The caller also handles filesystem-specific path aliases and symlink behavior.
Conflict projection itself has no state mutation or replication side effects.

Entity keys are relative and slash-separated. Empty segments, dot segments,
NUL, backslashes, and colons are rejected. Reserved control names
`.seepignore`, `.seep-trash`, and `.seep-tmp-*` are excluded throughout the
tree. Ignore matching uses the glob package's Git-style parent rules, with one
rule file per directory.

## Trash

On a remote content replacement or deletion of a local file or symlink,
`plan_trash_move` returns a move into `.seep-trash/<millis>/<sequence>/`.
The caller reserves a durable unique sequence and records the archive after a
successful move. Given committed entries, `plan_trash_purge` returns expired
archive paths in sorted order. The default retention is exactly 30 days.

## Verification

```sh
sh scripts/verify.sh packages/seep_fs
pionc build --target wasm32 -o /path/to/output.wasm packages/seep_fs/wasm_smoke
```
