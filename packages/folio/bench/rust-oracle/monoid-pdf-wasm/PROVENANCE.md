# Provenance

The files in this directory are copied without modification from
`client/pdf-wasm/` of <https://github.com/AFK-surf/monoid> at commit
`7674540fa23a24445ee431c5b5f2e890904a9f1c` (MIT License, see `LICENSE`, the
license file of that repository at the same commit):

| File | SHA-256 |
|---|---|
| `Cargo.toml` | `53f2650740114b1c5e0268c12436ed36234cee120227c81dd0f321417bc4c56b` |
| `Cargo.lock` | `b253b88810e33b4997ddae2153e4c6ca2f8ee544640ab19f3bb635b6da04ff8a` |
| `build.sh` | `1d67a43e15eee5e4c2c33f6604c447d00dd3cfa0751d61274857e3d175fb54f2` |
| `src/lib.rs` | `721786ead917a80fc83d260f3bb89f152b7518bd1c77131da05ae8bbd441f6b8` |

They are the product reference for Folio: do not edit them. To move the
reference to a newer product commit, replace all four files together, update
this table and `../Cargo.lock`, and regenerate every golden.

The only dependency is `hayro 0.9.0` (MIT OR Apache-2.0) with its default
features; upstream release source:
<https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def>.
