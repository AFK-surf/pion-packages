#!/bin/sh
# Keep fsync-heavy temporary databases in memory when the runner has room.
# Only the test command inherits TMPDIR. Leave the compiler cache on disk.
set -eu
if [ -w /dev/shm ] &&
   df -Pk /dev/shm | awk 'NR == 2 { enough = ($4 >= 1048576) } END { exit !enough }' &&
   SHM_TMP=$(mktemp -d /dev/shm/pion-test.XXXXXX); then
  trap 'rm -rf "$SHM_TMP"' EXIT HUP INT TERM
  TMPDIR="$SHM_TMP" "$@"
else
  "$@"
fi
