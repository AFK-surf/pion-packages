# Package security proofs

The proof runner extracts the Lean definitions directly from this checkout. It stages the Lake project in a temporary directory.

The runner uses Bash, Python 3 and elan. Build `pionc` from Pion commit
`22eabaa7debfd75c4d2342ea1e99343df854702b` (the revision pinned by this repository's CI) and
check out Aeneas at `1dc8ad31b1b062a77c50e29144a6c7bba955fa09`.

```sh
PIONC=/path/to/pionc PION_SOURCE=/path/to/pion AENEAS_SOURCE=/path/to/aeneas \
  sh proofs/run_proofs.sh
```

You can set `LEAN_PACKAGES` to the absolute path of an existing Lake package
cache matching Pion's Lean manifest. The runner prints timing and audits
every exported theorem's transitive axiom dependencies.

`Replay.lean` proves monotonic high-water acceptance, age and counter limits,
rejection after any sequence of accept calls on a 128-block window, and
acceptance of fresh counters and unmarked counters that are still in range.
`Protocol.lean` proves counter bounds, ordered handshake transitions, and
responder slot selection. Authentication precedes confirmation in the packet
receive path. The extracted slot selector models the subsequent rotation.

`DiscoProofs` proves that a change caused by a Pong selects the target of its
matching in-flight probe, that a DERP Pong preserves the best path, and that
consuming a distinct transaction ID leaves a repeat reply with no matching
entry. `step_best_safety` ties a new path to a matching UDP reply and a probe
already in flight before the step. The CallMeMaybe contracts cover the
DERP gate and preservation or withdrawal of the selected path. The ping
accounting contract ties clearing the pending bit to recording the transaction
and emitting its UDP action. `new_bounded` and `step_bounded` establish the
32-ping and 64-endpoint limits at initialization and across every event.

The `Ensures` theorems establish partial correctness for successful returns,
and `pong_consumes_tx` and `pong_replay` assume distinct in-flight transaction
IDs (`Nodup`).
