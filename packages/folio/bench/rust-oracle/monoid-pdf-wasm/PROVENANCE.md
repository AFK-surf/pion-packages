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

## Known difference from the fixed product build

This copy predates a product fix. At the pinned commit the crate declares
`crate-type = ["cdylib", "rlib"]`, and cargo then does not apply the profile's
`lto = "fat"` (the rustc command has no `-C lto`; the wasm is linked from
per-crate objects). The product is changing to `crate-type = ["cdylib"]`,
which enables fat LTO and gives a smaller wasm. Page hashes do not depend on
it: a fat-LTO build of these sources produced the same 156 page hashes as the
build from this copy. Size and timing do. Once the fix is merged, re-pin this
directory to the fixed commit (all four files, this table, `../Cargo.lock`)
and re-measure sizes and timings against the new wasm; do not edit the copied
files by hand.

The only dependency is `hayro 0.9.0` (MIT OR Apache-2.0) with its default
features; upstream release source:
<https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def>.
