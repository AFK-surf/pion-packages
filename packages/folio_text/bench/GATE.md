# `pdftext` replacement gate (W2)

Question: can `monoid` switch its PDF text import from `pdftext` (AFK-surf/invar `packages/pdftext` at `6c36c04`, the
revision `monoid` pins) to `folio_text`? The frozen rule (design §7.3, §8.3): the first-screen bundle increment and the
first-press-to-selectable-word latency must both be no worse than `pdftext`. Selection behaviour and hayro text-event
parity are reported alongside.

**Verdict: the gate does not pass yet.** On the corpus below, selection and text are equal or better wherever they
differ (each difference on a corpus file is a case where `folio_text` matches hayro and `pdftext` does not). That claim
is limited to that corpus and to fonts the light configuration can read: a font with a predefined CJK CMap (see
[`gate/samples/cjk_unijis_utf16_h.pdf`](gate/samples/cjk_unijis_utf16_h.pdf)) is a reported capability gap
(`MissingCMap`) without `folio_cmaps`, where `pdftext` guesses UTF-16 codes and shows text; with `folio_cmaps` the
module is far larger (table below). Warm latency is on par, but the module is about
4.3x larger and the cold first press is 1.17x (native) / 1.60x (wasm32) slower by geometric mean. Details and the levers
that remain are below.

## Method

- Inputs: 358 PDFs = the CJK sample [`gate/samples/cjk_unijis_utf16_h.pdf`](gate/samples/cjk_unijis_utf16_h.pdf), the
  3 self-made files, 35 of the 41 files of `packages/folio/bench/corpus/manifest.json`
  (3 could not be fetched on the run host) and the 319 PDFs of hayro's `tests/pdfs/custom` at the pinned commit
  `3f3825c`. Every file is run; failures count.
- Harness: [`gate/native/src/main.pion`](gate/native/src/main.pion), built once against `folio_text` and once against
  `pdftext` (only the import line differs). It makes the product's calls in the product's order (`Doc::open`,
  `Doc::page`, then `nearest`, `word_at`, `words`, `rects` for a 4x4 grid of presses on up to 8 pages) and prints the
  results; [`gate/run_gate.py`](gate/run_gate.py) compares the two outputs and the timings. First press = `open +
  page(0) + first word` in a fresh process (cold) and the median over 6 further rounds (warm).
- Size: [`gate/wasm/src/main.pion`](gate/wasm/src/main.pion) (all product calls on one embedded page), same import
  swap, `pionc build --release --target wasm32` with Binaryen `wasm-opt` version_125 (`-Oz`), gzip -9 -n, brotli -q 11.
- Hosts: size on apple-m4 (arm64 macOS, same `pionc` `2a516be` as CI); latency on x86_64-linux (x86-64 Linux, 4
  cores, load average 0.3 at the start of the run), native and wasm32 in Node 24.22.1 (`pion_wasm_rt.mjs`), with
  `FontOptions::text_only()` on both builds (the product's light entry).
- Checks: `run_gate.py` fails on any missing, duplicate or malformed press or timing, on a crash or timeout, and on a
  selection difference not frozen in [`gate/expected_differences.txt`](gate/expected_differences.txt) (33 files by
  SHA-256, each with its kind); counterexamples in [`tests/`](tests).

## Size (wasm32 module carrying every product call)

| | raw | gzip -9 | brotli -q 11 | code section | data section |
|---|---:|---:|---:|---:|---:|
| `pdftext` | 91,798 B (89.6 KB) | 36,673 B (35.8 KB) | 30,318 B (29.6 KB) | 82,780 B | 8,040 B |
| `folio_text` | 456,810 B (446.1 KB) | 166,758 B (162.8 KB) | 131,873 B (128.8 KB) | 284,502 B | 170,415 B |
| ratio | 4.98x | 4.55x | 4.35x | 3.44x | 21.2x |
| `folio_text` + `folio_cmaps` (predefined CMaps injected, [`gate/wasm_cmaps`](gate/wasm_cmaps)) | 1,022,518 B (998.6 KB) | 514,818 B (502.8 KB) | 460,625 B (449.8 KB) | | |
| ratio | 11.1x | 14.0x | 15.2x | | |

Where `folio_text` spends it (wasm-opt'd smoke builds of each layer): `folio_syntax` alone (xref and repair,
object streams, all byte filters including inflate and LZW) is 111 KB of code, more than all of `pdftext`; the font layer
adds the full Adobe Glyph List + TeX names + 12 Standard 14 width sets + encodings (about 150 KB of static tables after
compaction from 258 KB) and the CMap, Type 1, CFF and SFNT readers; the interpreter adds about 64 KB. The predefined
CMaps, the standard font programs and the glyph outline interpreters are not in the text build (separate packages /
injected through `FontOptions`).

## Latency (first press to a selectable word)

| | native cold p50 | native cold p95 | native warm p50 | wasm32 cold p50 | wasm32 cold p95 | wasm32 warm p50 |
|---|---:|---:|---:|---:|---:|---:|
| `pdftext` | 0.212 ms | 7.16 ms | 0.155 ms | 4.85 ms | 28.7 ms | 0.554 ms |
| `folio_text` | 0.227 ms | 10.6 ms | 0.146 ms | 8.10 ms | 41.6 ms | 0.522 ms |

Paired per file (343 files where both opened): native cold ratio geometric mean 1.17x (median 1.13x, folio faster on
137/343), warm 1.10x (median 1.05x, faster on 158/343); wasm32 cold 1.60x (median 1.62x, faster on 19/343), warm
1.12x (median 1.09x, faster on 148/343). Sums over the corpus: native cold 774 ms vs 639 ms, wasm32 cold 4.83 s vs
3.33 s.

The cold wasm32 gap follows the module size (Node compiles a 4.5x larger module lazily on first calls). The largest
native gaps are (a) the hayro repair scan of `folio_syntax::open` on broken files (e.g. `flate_predictor_bpc_1.pdf`,
a 3 MB file without a usable xref: 10 ms vs 0.09 ms), (b) embedded font programs decoded and parsed at font load as
hayro does (an ASCIIHex-filtered TrueType program spends most of `font_truetype_7.pdf` in `folio_syntax`'s hex decoder),
(c) per-glyph work of the full graphics state.

## Selection compared with `pdftext`

7,984 presses, paired by `(page, u, v)`: the same word and the same rects on 7,499 (93.9%), the same word on 7,644
(95.7%); whole outputs identical on 306 of 358 files. The 52 others are all frozen in
[`gate/expected_differences.txt`](gate/expected_differences.txt) with the kind `run_gate.py` observes:
- 14 encrypted or password-protected files neither side opens (`both_open_failed`, never counted as a match);
- on 24 distinct corpus files (38 with the duplicates between the corpora) `folio_text`'s glyph events are
  byte-identical to hayro's (next section) and `pdftext` differs: 6 where it drops glyphs (Type 0 / CID and vertical
  fonts; two where it finds none), 1 where it shows 5 extra glyphs (`literal_string_raw_eol.pdf`: raw end-of-line
  bytes in a string), the rest with the same glyphs but different Unicode or boxes (built-in encodings of embedded
  Type 1 / CFF fonts, ToUnicode, TrueType cmaps, standard-font fallbacks);
- the CJK sample, a reported `MissingCMap` gap of the light configuration (above).

## Text events compared with hayro 0.9.0

[`hayro-text-oracle`](hayro-text-oracle) prints every glyph of every `Device::draw_glyph_run` call (draw mode, character
code, Unicode, the glyph transform and the CTM as f64 bit patterns); [`dump`](dump) prints the same from
`folio_interpret` with hayro's default font data ([`folio_cmaps`](../../folio_cmaps); the standard font programs only
change glyph IDs, which are not printed). [`run_parity.sh`](run_parity.sh) on the same 360 files exits 0: **343 byte-identical**; every one of the 1,085,066
glyph lines `folio_text` emits matches hayro (hayro emits 1,085,235: the difference is the encrypted files). The 17
others are frozen in [`parity_expected.txt`](parity_expected.txt): 10 (8 distinct) encrypted files `folio_syntax`
rejects at open (`folio_open_failed`, decryption is not ported) and 7 (6 distinct) password-protected files neither
opens without the password (`both_open_failed`, never counted as a match). Both dumps report `open` and each page's
completion; a page that stops early, a malformed line or an unlisted difference fails the run.

## What would close the gate


1. Size: trim what text extraction never reaches from the syntax layer (image-only filter code that stays linked
   through shared dispatch) and store the Adobe Glyph List as a delta-coded trie (about a third of today's 66 KB).
   Even with both, 30 KB brotli is not realistic for a hayro-faithful engine (ToUnicode/CMap, CID fonts, built-in
   encodings and xref repair are what the selection gains come from), so the rule may need a size budget for that
   correctness instead of "no larger than `pdftext`". That is a decision for the reviewers.
2. Cold latency: make font programs lazy for text (parse an embedded program only when a width or glyph ID needs it),
   speed up `folio_syntax`'s hex decoding and repair scan, and drop the per-glyph graphics-state copies on the text path.

## W4 Track BN: text font options and a document-wide font cache

Re-measured on `main` at `e8df8d0a` (`PION_REV` `5b57c979`) against `pdftext` at AFK-surf/invar `main` (whose `zip`
now shares `flate` / `crypto` with Folio). Changes, none of which changes what `folio_text` extracts:

- `folio_font::FontOptions::text()` (used by `page_text`, `page_view` and `Doc::open`) carries no glyph ID source
  (`glyph_ids: None`). Glyph IDs of Type 1, TrueType and composite fonts are `-1`; Type 3 fonts keep theirs. The program
  of a composite font, and its `CIDToGIDMap`, is read only when the text depends on it: without `ToUnicode` in a
  collection with a UCS-2 CMap, where an unreadable program makes the font fall back to that CMap. A program or
  `CIDToGIDMap` over the stream limit therefore no longer fails a page under `text()` when the text does not need it.
- The glyph ID lookups (`map_code` of every font kind, the AGL scalar-to-name table), the binary CMap decoder (reached
  only through a `CMapBundle`) and the search of shown strings in the page content (only without a `GlyphSink`) sit
  behind trait objects that the builds that never use them do not link.
- `Doc` keeps one `folio_interpret::FontCache` for its pages (`interpret_page_cached`): a font used on several pages is
  loaded once. The cache key of a font dictionary now names the indirect object it belongs to, so places in different
  buffers cannot collide.

Checks: the product-path glyph dump (`page_text` with every field as bit patterns, plus each `Doc` page's selection
view) and the hayro-parity dump (`bench/dump`, full font data) are byte-identical before and after on 376/376 files
(the 56 files of `packages/folio/bench/corpus/manifest.json`, the CJK sample and hayro's 319 custom files); render output is identical on every manifest page
at 256/1024/4096 px with the wasm32 worker (201/201) and on manifest and custom first pages at 256/1024 px natively.

| wasm32 `-Oz` (Binaryen 125) | raw | gzip -9 |
|---|---:|---:|
| product-call module, `pdftext` | 109,988 B | 43,554 B |
| product-call module, `folio_text` before | 459,291 B | 179,376 B |
| product-call module, `folio_text` after | 437,363 B (-21.4 KB, -4.8%) | 166,386 B (-12.7 KB, -7.2%) |
| `pdf-worker.wasm` before | 2,070,421 B | 1,053,269 B |
| `pdf-worker.wasm` after | 2,067,846 B (-2.5 KB) | 1,052,195 B (-1.0 KB) |

The render worker's speed is unchanged within noise: `pdf-worker.wasm` before and after, alternating fresh Node
processes on one core, 7 rounds over 10 manifest pages (open, cold first render, median of later renders in the one
instance) gives geomean ratios of 0.997x / 1.031x / 0.996x; reruns of the pages that moved (21 rounds; 60 renders per
instance) give 0.984x / 0.999x / 0.992x and 1.038x / 1.020x / 1.003x, the direction of each page flipping between runs.

In the product's own web bundle (AFK-surf/monoid `main` at `1a9f464e`, its toolchain, `pionc build --release --target
wasm32 pion/app/packages/stillfail_web` with Binaryen 125, `pdftext` swapped for `folio_text` by path in `sfapp` and
`sfbase`; Folio brings its own `flate` / `crypto`, so those are counted twice as before):

| `stillfail_web.wasm` | raw | gzip -9 | brotli -q 11 |
|---|---:|---:|---:|
| `pdftext` (as shipped) | 15,971,602 B | 5,098,469 B | 3,644,518 B |
| `folio_text` before | 16,370,057 B (+389.1 KB, +2.49%) | 5,248,144 B (+146.2 KB, +2.94%) | 3,751,538 B (+104.5 KB, +2.94%) |
| `folio_text` after | 16,347,901 B (+367.5 KB, +2.36%) | 5,234,999 B (+133.3 KB, +2.68%) | 3,740,295 B (+93.5 KB, +2.63%) |

The size rule ("no larger than `pdftext`", whose own share Track BA measured at 50.1 KB raw) still does not pass: what
remains is the hayro-faithful engine itself (syntax layer with xref repair and every filter, the interpreter, the CMap,
Type 1, CFF and SFNT readers the text depends on, and the glyph-name tables), not code text extraction never reaches.

Latency of the 13 PDFs of Track BA (fresh process per sample, one core, 7 alternating rounds, medians; "first" is open
plus the first page's text, "8 pages" is the text of up to the first 8 pages; `pdftext` and `before` / `after` columns
come from two paired runs, each against the same `after` build):

| geomean `after` / … | native first | native 8 pages | wasm32 first | wasm32 8 pages |
|---|---:|---:|---:|---:|
| `folio_text` before | 0.766x (10/13 faster) | 0.717x | 0.948x | 0.878x |
| `pdftext` | 1.391x | 1.771x | 2.250x | 1.852x |

| PDF | native first ms: pdftext / before / after | native 8 pages ms | wasm32 first ms | wasm32 8 pages ms |
|---|---|---|---|---|
| text_standard14 | 0.73 / 1.85 / 1.73 | 0.57 / 1.75 / 1.61 | 14.27 / 24.45 / 23.98 | 8.73 / 13.79 / 13.62 |
| cropbox_rotate_2page | 0.28 / 0.48 / 0.47 | 0.13 / 0.32 / 0.29 | 10.93 / 21.99 / 21.25 | 5.93 / 11.47 / 11.24 |
| font_type1_10 | 7.34 / 12.11 / 10.07 | 35.01 / 39.83 / 34.96 | 74.73 / 53.33 / 59.41 | 158.37 / 155.26 / 139.93 |
| font_truetype_7 | 8.96 / 12.32 / 12.24 | 38.14 / 42.86 / 37.39 | 93.81 / 94.22 / 97.27 | 161.26 / 200.63 / 186.32 |
| font_vertical | 1.28 / 5.20 / 2.08 | 0.93 / 5.04 / 1.99 | 25.07 / 59.02 / 38.44 | 17.63 / 47.36 / 26.93 |
| font_cid_2 | 0.55 / 2.82 / 0.66 | 0.66 / 5.07 / 1.32 | 11.93 / 32.26 / 22.84 | 13.78 / 34.65 / 24.55 |
| encrypted_aes_256 | 0.21 / 0.76 / 0.65 | — / 0.47 / 0.38 | 4.45 / 24.79 / 24.98 | — / 12.03 / 11.96 |
| encrypted_rc4_rev2 | 0.12 / 0.54 / 0.45 | — / 0.36 / 0.33 | 3.83 / 22.32 / 21.88 | — / 10.46 / 10.43 |
| password_encrypted_aes_128 | 0.20 / 0.27 / 0.26 | — | 4.33 / 13.57 / 14.00 | — |
| xref_invalid_offsets | 0.56 / 1.06 / 0.90 | 0.27 / 0.77 / 0.55 | 10.57 / 29.29 / 27.20 | 5.08 / 16.27 / 13.30 |
| pdfjs_freeculture | 29.73 / 7.67 / 8.04 | 11.08 / 24.45 / 18.95 | 132.63 / 60.52 / 59.92 | 48.39 / 132.52 / 111.08 |
| image_cmyk_icc_jpg | 0.29 / 0.37 / 0.35 | 0.07 / 0.13 / 0.13 | 6.88 / 17.37 / 18.54 | 2.59 / 6.03 / 5.97 |
| cjk_unijis_utf16_h | 0.26 / 0.38 / 0.29 | 0.10 / 0.30 / 0.20 | 8.54 / 14.62 / 14.51 | 3.90 / 6.03 / 5.80 |

`pdftext` reads no text from the encrypted files ("—"). Files with no embedded fonts (the encrypted ones, `cropbox_rotate_2page`,
`image_cmyk_icc_jpg`) still open 2-5x slower on wasm32 than with `pdftext`, so the cold gap that remains sits in module
start-up and the syntax layer, not in font programs.
