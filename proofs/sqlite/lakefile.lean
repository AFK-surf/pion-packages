import Lake
open Lake DSL

require aeneas from "./.deps/aeneas"

package «pionlean» where
  leanOptions := #[⟨`weak.linter.dupNamespace, false⟩]

lean_lib PionLean
lean_lib SqliteVerifyCore

@[default_target] lean_lib SqliteProofs where
  roots := #[`ProofSupport, `CodecProofs, `JournalProofs, `PageProofs, `VarintProofs, `ValueOrdProofs,
    `BtreeBalanceProofs, `WalProofs, `IndexUsableProofs, `FastPathProofs, `SqliteProofs]
