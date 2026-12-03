import Lake
open Lake DSL

require aeneas from "./.deps/aeneas"

package «pionlean» where
  leanOptions := #[⟨`weak.linter.dupNamespace, false⟩]

lean_lib PionLean
lean_lib Wireguard
lean_lib Noise

@[default_target] lean_lib WireguardNoiseProofs
