# Provenance

This directory preserves the Folio benchmark's historical MIT-licensed Rust PDF
worker. The license and implementation accompany the source. The crate and its
artifact use Folio-specific names in this repository. The Cargo dependency
versions and worker ABI are preserved.

| File | SHA-256 |
|---|---|
| `Cargo.toml` | `4641f6b8153f369a620989aa8ae0c474fd190b43219da9edee0610e2d5b77faa` |
| `Cargo.lock` | `706bae69b22bd6adde34dea72b5095ebf3d950f611d3ee2d04f8342b093456c9` |
| `build.sh` | `a399f5ce759aedf2f7887e41ce0efd89d58e5dff7d5915f013e532c6ed062c3b` |
| `src/lib.rs` | `721786ead917a80fc83d260f3bb89f152b7518bd1c77131da05ae8bbd441f6b8` |

The crate uses Hayro 0.9.0 (MIT OR Apache-2.0) with its default features.
See the [Hayro release source](https://github.com/LaurenzV/hayro/tree/3f3825c3e50bb41ed6ec6c3f4b6007978bd13def).
Historical report hashes refer to the recorded builds. Compare current rendering
output with [the golden listings](../../goldens/README.md).
