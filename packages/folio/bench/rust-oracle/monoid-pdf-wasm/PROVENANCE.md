# Provenance

The files in this directory are copied without modification from
`client/pdf-wasm/` of <https://github.com/AFK-surf/monoid> at commit
`428e35b8d2111e1f10e1a00cb9c7914531b933e2` (MIT License, see `LICENSE`, the
license file of that repository at the same commit):

| File | SHA-256 |
|---|---|
| `Cargo.toml` | `f9da3a2e5feaaee02ce14918339f65e0b5459dceda5359e2f81809a06cd00ba3` |
| `Cargo.lock` | `b253b88810e33b4997ddae2153e4c6ca2f8ee544640ab19f3bb635b6da04ff8a` |
| `build.sh` | `ba584caf8d17a31aa03d06de23d1336d365616879b2bb03421036079d646e848` |
| `src/lib.rs` | `721786ead917a80fc83d260f3bb89f152b7518bd1c77131da05ae8bbd441f6b8` |

They are the product reference for Folio: do not edit them. To move the
reference to a newer product commit, replace all four files together, update
this table and `../Cargo.lock`, rebuild, and re-run the hash listings against
`../../goldens/`.

History of the pin:

- `7674540fa23a24445ee431c5b5f2e890904a9f1c`: first pin. `Cargo.lock` and
  `src/lib.rs` are the same bytes as today.
- `428e35b8d2111e1f10e1a00cb9c7914531b933e2` (current): the crate type became
  `["cdylib"]`, so the profile's `lto = "fat"` is really applied, and
  `build.sh` now requires `wasm-opt`. The rendered pixels did not change (see
  `../../goldens/README.md`); size and timing did.

The only dependency is `hayro 0.9.0` (MIT OR Apache-2.0) with its default
features; upstream release source:
<https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def>.
