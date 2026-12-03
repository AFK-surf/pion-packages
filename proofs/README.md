# WireguardNoiseProofs

The proof runner extracts the Lean definitions directly from this checkout. It stages the Lake project in a temporary directory.

Use Bash, Python 3 and elan. Build `pionc` from Pion commit
`22eabaa7debfd75c4d2342ea1e99343df854702b` (the revision pinned by this repository's CI) and
check out Aeneas at `1dc8ad31b1b062a77c50e29144a6c7bba955fa09`.

```sh
PIONC=/path/to/pionc PION_SOURCE=/path/to/pion AENEAS_SOURCE=/path/to/aeneas \
  bash proofs/run_proofs.sh
```

You can set `LEAN_PACKAGES` to the absolute path of an existing Lake package
cache matching Pion's Lean manifest. The runner prints timing and audits
every exported theorem's transitive axiom dependencies.

`Replay.lean` proves monotonic high-water acceptance, age and counter limits,
and rejection after any sequence of accept calls on a 128-block window.
`Protocol.lean` proves counter bounds, ordered handshake transitions, and
responder slot selection. Authentication precedes confirmation in the packet
receive path. The extracted slot selector models the subsequent rotation.
