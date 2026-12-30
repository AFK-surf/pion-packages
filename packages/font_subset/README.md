# font_subset

A pure Pion subsetter for single-face TrueType SFNT and OpenType CFF1 and CFF2 fonts.
It supports compact and preserved glyph IDs, Unicode cmap formats 4 and 12,
and SFNT checksum regeneration. The library has zero runtime dependencies,
uses no `World` capability, and works on Native and Wasm32.

```pion
import "font_subset"

fn subset_text(font : Bytes) -> Result[font_subset::SubsetResult, font_subset::SubsetError] {
  font_subset::subset_codepoints(font, [0x0041, 0x00E9, 0x6F22])
}
```

- `subset_glyphs` accepts GIDs and reports out-of-range IDs. `subset_codepoints`
  accepts Unicode scalar values and skips unmapped characters. Both retain
  `.notdef` at GID 0 and close over outline dependencies.
- `gid_map` lists retained original and output GIDs in ascending original GID
  order. `glyph_count` counts every slot in the output font. Compact mode is
  the default. `preserve_gids` keeps the original number of slots and leaves
  omitted glyphs empty.
- `keep_cmap` defaults to true. GID-based subsets keep Unicode mappings for
  every retained glyph. Codepoint-based subsets keep the requested mappings.
  Format 4 covers BMP mappings when they fit. Format 12 handles supplementary
  mappings and large BMP subsets.
- `check_fs_type` defaults to true. When an older font combines embedding
  permissions, preview/print or editable embedding takes precedence over
  restricted embedding. No-subsetting and bitmap-only flags still return
  `EmbeddingRestricted`. Set it to false to override the check. The output
  preserves the original embedding flags.
- `SubsetLimits` controls input bytes, input glyph count, TrueType composite
  nesting and CFF subroutine nesting. The implementation also bounds expanded
  composite sizes and executed CharString operations.
- TrueType subsets retain glyph hints, rebuild outline and metric tables and
  reduce `post` to format 3. CFF1 subsets preserve CIDs in CID-keyed fonts and
  SIDs in Name-keyed fonts. They prune the FDArray and subroutine programs
  while keeping live subroutine indices stable. Version 0.2.1 trims unused
  trailing slots without changing Type 2 bias. On Noto Sans CJK JP, five
  102-GID subsets took 9.345 ms per round, down from 15.578 ms. Output
  shrank from 44,388 to 21,688 bytes.
- CFF2 subsets preserve the variation store and axes (`fvar`, `avar`, `STAT`),
  remap advance and side-bearing variation indices in `HVAR`, and keep
  reachable subroutines at their original indices. They support both GID modes.
- The output targets font embedding and direct Unicode glyph access. Shaping
  and color tables are omitted. TrueType variable outlines use their default
  instance. TTC inputs and CFF1 Type 2 indices dependent on `random` return
  `UnsupportedFormat`. PDF 1.4 embedding accepts TrueType and CFF1.

The 31 tests cover Native and Wasm32.

```sh
pionc test packages/font_subset
pionc test --target wasm32 packages/font_subset
```

FontTools verified 2,180 exact comparisons of glyph outlines, bounding boxes,
and `hmtx` at five axis locations in both GID modes. The inputs were two
generated CFF2 fonts and Adobe Source Serif 4 Variable Roman.

On Linux x86-64, three Source Serif CFF2 subsets per round took a median of
6.615 ms in Pion and 1458.816 ms in FontTools 4.69.1. The outputs were
85.12 KB and 80.91 KB respectively. The Rust `subsetter` 0.2.6 variation
path converts CFF2 to static TrueType. See [the benchmark results](../../BENCHMARKS.md#font_subset)
and [reproduction commands](bench/README.md).

## Bare CFF1 for PDF

`check_embedding` validates the SFNT directory, outline container and embedding permissions. Pass `subset=false` to allow embedding a font whose license requires the full font program.

`cff_cid_program(font_bytes, [0, 4, 7, 4], "ExampleFont")` writes a bare Adobe-Identity CFF1 program for PDF `CIDFontType0C`. The array indexes specify CIDs, beginning at .notdef, and repeated GIDs allow distinct CIDs to share one outline. It rekeys both name-keyed and CID-keyed inputs, retaining Font DICTs and subroutine bias and flattening legacy `seac` composites into ordinary Type 2 outlines. `subset=false` retains all original glyphs and subroutines.
