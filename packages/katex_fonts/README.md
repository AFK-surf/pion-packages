# katex_fonts

Twenty unmodified KaTeX TrueType faces as immutable Pion bytes. The package
has zero runtime dependencies and needs no system fonts or filesystem access.

```pion
import "katex_fonts"

pub fn main_font() -> ImmBytes {
  katex_fonts::main_regular()
}
```

Each face has a dedicated getter. Call the getters for the faces you use so the
linker can discard the others. For example, applications using
[`texmath_outline`](../texmath_outline) can pass
`katex_fonts::main_regular().to_bytes()` to
`FontRegistry::register_bytes("Main-Regular", ...)` and register additional
faces as needed.

`face_by_name(name)` accepts exact case-sensitive names such as
`"Main-Regular"` and returns `None` for unknown names. The dynamic lookup links
all 20 faces. `all_face_names()` lists the accepted names in lexicographical
order.

### Source and license

The TTFs are byte-identical to [KaTeX/katex-fonts 0.0.4](https://github.com/KaTeX/katex-fonts/tree/56e79c93c88c9054b017cc92e496b383e0bf82d7/fonts)
at commit `56e79c93c88c9054b017cc92e496b383e0bf82d7`. Include the
[OFL-1.1 license and Reserved Font Names](LICENSE) when redistributing the
embedded fonts. The per-font SHA-256 manifest is listed in the
[third-party notices](../../THIRD_PARTY_NOTICES.md#katex-truetype-fonts-packageskatex_fonts).

### Link size

Linux x86-64, Pion `d73fd5ed`, GCC 14.2.0, Binaryen `wasm-opt` 123.
All values are bytes. The release probe strips the ELF and uses Pion's
Wasm release optimizer.

| Getters linked | TTF payload | Stripped ELF | ELF `.rodata` | Wasm32 |
| --- | ---: | ---: | ---: | ---: |
| None (control) | 0 | 18,840 | 960 | 5,005 |
| Main Regular | 68,880 | 88,536 | 69,856 | 75,687 |
| 13 `texmath` core faces | 428,700 | 453,752 | 429,728 | 435,659 |
| All 20 faces | 643,384 | 671,224 | 644,448 | 650,581 |

The probe checks the exact bytes of each included and omitted face in ELF
`.rodata` and initialized Wasm memory. The single-getter build drops the other
19 faces in both targets.

### Verification

```sh
python3 packages/katex_fonts/tools/verify_fonts.py --check
pionc test --json packages/katex_fonts
pionc test --target wasm32 --json packages/katex_fonts
PIONC=pionc PION_WASM_RT=/path/to/pion_wasm_rt.mjs \
  python3 -B packages/katex_fonts/tools/measure_sizes.py
```

Five tests cover parsing all 20 fonts, exact face lookup and rendering three
formulas to outline SVG. The Native and Wasm32 debug and release smoke programs
produce the same stdout SHA-256,
`4761625451e15f35fc90d8ed70412550121d1e9f32bc8dc35f327205d202ae64`.
The thread smoke reports `threads=8 rounds=40 wrong=0`.

The [lookup benchmark](../../BENCHMARKS.md#katex_fonts) measures a median
18.00 ns per call over all 20 hits and one miss per cycle.
