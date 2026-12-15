# `pdftext` replacement gate (W2)

Question: can the host application switch its PDF text import from `pdftext` (the reference package repository `packages/pdftext` at `6c36c04`, the
revision the host application pins) to `folio_text`? The frozen rule (design §7.3, §8.3): the first-screen bundle increment and the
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

Re-measured on `main` at `e8df8d0a` (`PION_REV` `5b57c979`) against `pdftext` at the reference package repository `main` (whose `zip`
now shares `flate` / `crypto` with Folio). Changes, none of which changes what `folio_text` extracts:

- `folio_font::FontOptions::text()` (used by `page_text`, `page_view` and `Doc::open`) carries no glyph ID source
  (`glyph_ids: None`). Glyph IDs of Type 1, TrueType and composite fonts are `-1`; Type 3 fonts keep theirs. The program
  of a composite font, and its `CIDToGIDMap`, is read only when the text depends on it: without `ToUnicode` in a
  collection with a UCS-2 CMap, where an unreadable program makes the font fall back to that CMap. A program or
  `CIDToGIDMap` over the stream limit therefore no longer fails a page under `text()` when the text does not need it.
- The glyph ID lookups (`map_code` of every font kind, the AGL scalar-to-name table), the binary CMap decoder (reached
  only through a `CMapBundle`) and the search of shown strings in the page content (only without a `GlyphSink`) sit
  behind trait objects that the builds that never use them do not link.
- `Doc` keeps one `folio_interpret::FontCache` for its pages. The cache key is the raw bytes of the font dictionary
  (`d.data().to_string()`), matching `hayro-font 0.5.0`'s `CacheKey for Dict` (`hash128(self.data())`), independent
  of indirect object number and xref location. Fonts whose dictionary bytes differ reload after xref repair, while
  dictionaries with identical bytes or `/F*` names already cached in the same stream keep the cached font, matching
  `hayro 0.9.0`. Previously extracted page views keep their original text.
- The text-event `bench/dump` shares one cache across pages. `folio_cmaps::text_options()` supplies the predefined
  CMaps lazily and omits the glyph ID source for text callers.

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

In the product's own web bundle (the host application at `1a9f464e`, its toolchain, `pionc build --release --target
wasm32 the web application` with Binaryen 125, `pdftext` swapped for `folio_text` by path in the application and
`sfbase`; Folio brings its own `flate` / `crypto`, so those are counted twice as before):

| `application.wasm` | raw | gzip -9 | brotli -q 11 |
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

## W4 Track BP: cold selection and font cache repair

This run compares the candidate with Folio at `efc6e3c4` and Invar's `pdftext` at `cf8cbf46`. The three builds
use Pion `5b57c979`, with the comparison harness pointed at local package copies. The `pdftext` build uses the
baseline tree's shared `flate`, `crypto`, `ordered_collections` and `utf16` packages.

Each sample uses a fresh process pinned to one Linux CPU. The three engines rotate through the run order after one
discarded round. The cold-first interval begins after reading the PDF bytes and ends after `Doc::open`, `Doc::page(0)`
and the first word query at normalized point `(0.5, 0.5)`. The multi-page interval sums the page calls for up to eight
pages and includes that first word query. It excludes opening the document. Wasm32 uses Node and the Pion Wasm runtime,
so the timed calls include the lazy compilation they trigger. Process start, eager module initialization and PDF
file I/O fall outside these intervals.

The three encrypted inputs test different work. `pdftext` rejects all three. Folio extracts the two with an empty
password and rejects the password-protected PDF. An em dash represents a result with no page timing. The full set
includes refusal latency, and the unencrypted row excludes all three. Ratios use geometric means of per-file medians.
Both Folio builds must print byte-identical selection output on every sample.

The workspace passed 9,282 Native tests. The six affected packages passed 397 tests on each of Native and Wasm32.
Text output matched byte-for-byte on 376/376 PDFs across all eight checks. The checks cover `page_text` with and
without predefined CMaps, selection views with each of those font configurations, selection views with separate
`Doc` instances and reverse page traversal, the first-page selection view, and the text-event dump with the
document-wide font cache. The corpus is the 56 manifest files, the CJK sample and 319 hayro custom PDFs.
The render gate matched 839/839 rows. It checks 638 Native first-page results at 256 and 1024 px against the base
(616 rendered, 10 partial, 12 expected decryption failures) and 201 production worker results at 256, 1024 and
4096 px against both the base and the frozen Wasm32 golden (198 rendered, 3 expected decryption failures).

Both official workers passed the ABI v1 tests. Sizes are from `worker/build.sh` with Binaryen 125 (`-Oz`).

| `pdf-worker.wasm` | Raw | gzip -9 | Brotli -11 |
|---|---:|---:|---:|
| Base | 2,067,846 B | 1,052,195 B | 913,135 B |
| Candidate | 2,067,964 B (+118 B, +0.006%) | 1,052,411 B (+216 B, +0.021%) | 913,384 B (+249 B, +0.027%) |
| `main@37576d44` (pre-#221) | 2,070,179 B | 1,053,477 B | 914,069 B |
| `#221` (`d.data()` font key) | 2,069,921 B (-258 B, -0.012%) | 1,053,440 B (-37 B, -0.004%) | 913,702 B (-367 B, -0.040%) |

Worker timing used Node 22.23.5 on Linux x86-64, pinned to one CPU, with 10 manifest pages at 1024 px.
After one discarded round, each worker ran in eight fresh alternating processes per page. The cold and steady
measurements include the render call and output copy. Steady is the median of frames two through five.

| Worker phase | Base (ms) | Candidate (ms) | Candidate / base | Per-page range |
|---|---:|---:|---:|---:|
| Open | 4.683 | 4.600 | 0.9824x (-1.76%) | 0.9662–1.0009x |
| Cold frame | 83.818 | 84.698 | 1.0105x (+1.05%) | 0.9792–1.0403x |
| Steady frame | 26.335 | 26.115 | 0.9916x (-0.84%) | 0.9307–1.0278x |

The table uses geometric means of the per-page medians. The largest observed cold-frame increase is
`cropbox_rotate_2page` p1 at 1024 px (11.639 to 12.108 ms, +4.03%).

### Text timing on Intel Xeon x86-64

Node 24.22.0 and Binaryen 125 were used for the Wasm32 build. There were 12 measured Native rounds and 6 measured
Wasm32 rounds. The geometric mean cold-first time was 0.302 to 0.282 ms on Native (-6.5% against the Folio base)
and 10.459 to 10.015 ms on Wasm32 (-4.2%). The 13-file Native ratio against `pdftext` was **1.057x**, above the
**1.00x** target. On the ten unencrypted files the Native ratio was **0.820x**. Wasm32 still took **1.830x** across
all 13 or **1.328x** on the unencrypted files.

| Target | Metric | PDFs | Base / pdftext | Head / pdftext | Head / base |
|---|---|---:|---:|---:|---:|
| Native | Cold first, full set | 13 | 1.130x | 1.057x | 0.935x |
| Native | Cold first, unencrypted | 10 | 0.877x | 0.820x | 0.934x |
| Native | Up to 8 pages, unencrypted | 10 | 1.369x | 1.253x | 0.915x |
| Native | Up to 8 pages, Folio opens | 12 | — | — | 0.909x |
| Wasm32 | Cold first, full set | 13 | 1.911x | 1.830x | 0.958x |
| Wasm32 | Cold first, unencrypted | 10 | 1.394x | 1.328x | 0.953x |
| Wasm32 | Up to 8 pages, unencrypted | 10 | 1.928x | 1.774x | 0.920x |
| Wasm32 | Up to 8 pages, Folio opens | 12 | — | — | 0.927x |

The following cells show the median in ms in the order `pdftext` / Folio base / candidate.

| PDF | Native first | Native up to 8 pages | Wasm32 first | Wasm32 up to 8 pages |
|---|---:|---:|---:|---:|
| `cjk_unijis_utf16_h` | 0.069 / 0.046 / 0.047 | 0.026 / 0.022 / 0.023 | 3.369 / 5.649 / 5.481 | 1.764 / 3.603 / 3.514 |
| `cropbox_rotate_2page` | 0.092 / 0.084 / 0.074 | 0.044 / 0.062 / 0.053 | 3.627 / 8.134 / 7.744 | 2.113 / 6.112 / 5.797 |
| `encrypted_aes_256` | 0.047 / 0.203 / 0.194 | — / 0.131 / 0.119 | 1.451 / 9.838 / 9.501 | — / 5.027 / 4.856 |
| `encrypted_rc4_rev2` | 0.035 / 0.107 / 0.097 | — / 0.069 / 0.059 | 1.232 / 8.784 / 8.497 | — / 5.796 / 5.553 |
| `font_cid_2` | 0.231 / 0.183 / 0.172 | 0.242 / 0.448 / 0.355 | 4.342 / 9.425 / 9.118 | 7.005 / 12.556 / 9.210 |
| `font_truetype_7` | 3.237 / 3.372 / 3.131 | 16.174 / 15.505 / 14.394 | 30.903 / 32.181 / 31.791 | 63.641 / 75.995 / 74.705 |
| `font_type1_10` | 2.224 / 2.179 / 2.095 | 11.752 / 11.341 / 10.928 | 21.595 / 17.415 / 17.012 | 52.475 / 57.873 / 55.722 |
| `font_vertical` | 0.576 / 0.782 / 0.612 | 0.444 / 0.748 / 0.578 | 10.681 / 16.227 / 12.690 | 8.580 / 13.829 / 10.361 |
| `image_cmyk_icc_jpg` | 0.084 / 0.059 / 0.059 | 0.018 / 0.027 / 0.028 | 2.736 / 5.814 / 5.653 | 0.959 / 3.679 / 3.634 |
| `password_encrypted_aes_128` | 0.081 / 0.109 / 0.104 | — / — / — | 1.534 / 5.180 / 5.130 | — / — / — |
| `pdfjs_freeculture` | 11.969 / 2.934 / 2.979 | 4.114 / 6.691 / 6.492 | 48.188 / 19.802 / 19.796 | 24.203 / 50.611 / 49.703 |
| `text_standard14` | 0.217 / 0.359 / 0.287 | 0.169 / 0.327 / 0.262 | 7.070 / 8.918 / 8.618 | 5.553 / 6.868 / 6.645 |
| `xref_invalid_offsets` | 0.203 / 0.291 / 0.302 | 0.101 / 0.146 / 0.150 | 4.095 / 9.905 / 9.617 | 2.159 / 6.865 / 6.612 |

### Text timing on the Linux paravirtual CPU

The repeat used the same Node and Binaryen versions and round counts. It measured Native cold first at 3.639 to
4.043 ms (+11.1% against the Folio base) and Wasm32 at 51.746 to 51.133 ms (-1.2%). The much longer absolute
times and the change in direction for Native make the across-host Native speedup inconclusive. The full-set
Native target remains unmet on both hosts.

| Target | Metric | PDFs | Base / pdftext | Head / pdftext | Head / base |
|---|---|---:|---:|---:|---:|
| Native | Cold first, full set | 13 | 1.845x | 2.050x | 1.111x |
| Native | Cold first, unencrypted | 10 | 1.548x | 1.721x | 1.112x |
| Native | Up to 8 pages, unencrypted | 10 | 2.048x | 2.195x | 1.072x |
| Native | Up to 8 pages, Folio opens | 12 | — | — | 1.077x |
| Wasm32 | Cold first, full set | 13 | 2.275x | 2.248x | 0.988x |
| Wasm32 | Cold first, unencrypted | 10 | 1.578x | 1.502x | 0.952x |
| Wasm32 | Up to 8 pages, unencrypted | 10 | 2.230x | 2.124x | 0.953x |
| Wasm32 | Up to 8 pages, Folio opens | 12 | — | — | 0.981x |

The cells again give median ms in the order `pdftext` / Folio base / candidate.

| PDF | Native first | Native up to 8 pages | Wasm32 first | Wasm32 up to 8 pages |
|---|---:|---:|---:|---:|
| `cjk_unijis_utf16_h` | 0.614 / 1.141 / 1.448 | 0.285 / 0.625 / 1.191 | 12.770 / 28.680 / 35.243 | 7.905 / 23.307 / 29.093 |
| `cropbox_rotate_2page` | 0.913 / 1.958 / 1.936 | 0.423 / 1.214 / 1.101 | 14.279 / 36.154 / 30.276 | 9.357 / 30.732 / 25.486 |
| `encrypted_aes_256` | 0.424 / 2.147 / 2.613 | — / 1.452 / 1.577 | 5.232 / 38.029 / 54.548 | — / 12.603 / 15.400 |
| `encrypted_rc4_rev2` | 0.268 / 1.613 / 1.702 | — / 1.188 / 1.337 | 3.796 / 41.538 / 44.437 | — / 12.803 / 13.582 |
| `font_cid_2` | 1.002 / 1.369 / 3.003 | 1.706 / 2.397 / 3.071 | 30.968 / 43.358 / 39.160 | 27.723 / 42.290 / 37.154 |
| `font_truetype_7` | 21.192 / 42.038 / 39.688 | 68.109 / 86.429 / 86.430 | 181.388 / 187.630 / 182.764 | 253.428 / 333.886 / 334.808 |
| `font_type1_10` | 27.577 / 46.327 / 45.169 | 112.837 / 110.617 / 107.195 | 160.875 / 118.936 / 101.617 | 285.024 / 303.897 / 270.704 |
| `font_vertical` | 2.647 / 6.687 / 4.763 | 1.837 / 5.686 / 4.369 | 40.967 / 51.562 / 49.484 | 35.236 / 44.542 / 43.022 |
| `image_cmyk_icc_jpg` | 0.633 / 0.859 / 1.187 | 0.141 / 0.258 / 0.265 | 10.558 / 40.383 / 38.702 | 5.321 / 34.870 / 33.309 |
| `password_encrypted_aes_128` | 0.439 / 0.521 / 0.555 | — / — / — | 4.827 / 27.790 / 25.492 | — / — / — |
| `pdfjs_freeculture` | 70.775 / 20.577 / 20.037 | 28.058 / 53.408 / 51.486 | 235.332 / 134.901 / 132.391 | 96.781 / 205.240 / 199.084 |
| `text_standard14` | 2.556 / 5.478 / 5.884 | 2.045 / 5.172 / 5.328 | 17.803 / 36.489 / 39.761 | 13.321 / 31.017 / 33.819 |
| `xref_invalid_offsets` | 1.379 / 2.817 / 3.108 | 0.462 / 1.995 / 2.381 | 15.198 / 42.254 / 33.795 | 9.205 / 33.001 / 25.602 |

The standalone text modules measured 110,894 B raw and 35,524 B Brotli-11 for `pdftext`, 443,019 B raw and
130,950 B Brotli-11 for the Folio base, and 442,609 B raw and 131,425 B Brotli-11 for the candidate. The
candidate is 410 B smaller raw and 475 B larger Brotli-11 than the Folio base. The integrated web bundle
size in Track BN above comes from the earlier product build. The candidate's integrated size still needs
measurement against the 100 KB Brotli budget.

## W4 Track BR: `TextSink` direct selection path, `selection.pion` hot path, and `application.wasm` size

Measured at R2 commit `dfe6d6fb` against merge base `AFK-surf/pion-packages` `main@92a8a387` (and historical
`main@37576d44` / `the reference package repository` `pdftext@9616c33d`) with Pion `5b57c979` and Binaryen 125 (`-Oz`) on Linux x86_64
(x86-64 Linux, single core `taskset -c 1`, Node v24.22.0).

### Integrated `application.wasm` marginal delta (the archived Rust reference)

Built with the host application's pinned Pion toolchain (`267d18c8`) and Binaryen 125 `-Oz`, compressed with `gzip -9 -n` and
`brotli -q 11` CLI:

| `application.wasm` | Raw | `gzip -9 -n` | `brotli -q 11` |
|---|---:|---:|---:|
| `invar/pdftext` (as shipped) | 15,941,376 B | 5,090,772 B | 3,641,941 B |
| `folio_text` (`main@37576d44`) | 16,322,053 B (+371.75 KB, +2.39%) | 5,230,494 B (+136.45 KB, +2.74%) | 3,739,885 B (+95.65 KB, +2.69%) |
| `folio_text` (Track BR R2 `dfe6d6fb`) | 16,312,520 B (+362.45 KB, +2.33%) | 5,227,808 B (+133.82 KB, +2.69%) | 3,736,472 B (+94,531 B / +92.32 KiB, +2.60%) |

Both `main@37576d44` (`+95.65 KB`) and Track BR R2 `dfe6d6fb` (`+94,531 B` / `+92.32 KiB`, `-3.33 KiB` vs
`37576d44`) stay within the `+100 KB` Brotli-11 budget.

### Standalone module and worker sizes (`pion@5b57c979` + Binaryen 125 `-Oz`)

Measured at merge base `main@92a8a387` vs Track BR R2 `dfe6d6fb` with `gzip -9 -n` and `brotli -q 11` CLI
(`pdf-worker.wasm` built via official `packages/folio/worker/build.sh`):

| Artifact | Base (`main@92a8a387`) raw / `gzip -9 -n` / `brotli -q 11` | Track BR R2 (`dfe6d6fb`) raw / `gzip -9 -n` / `brotli -q 11` |
|---|---|---|
| `gate/wasm` (`folio_text`) | 444,819 B / 165,207 B / 131,918 B | 435,667 B (-9,152 B) / 162,054 B / 129,503 B (-2,415 B) |
| `gate/wasm_cmaps` (`text_options()`) | 990,865 B / 510,110 B / 436,483 B | 966,352 B (-24,513 B) / 495,148 B / 427,149 B (-9,334 B) |
| `pdf-worker.wasm` (`worker/build.sh`) | 2,069,921 B / 1,053,440 B / 913,702 B | 2,070,394 B (+473 B) / 1,053,520 B (+80 B) / 914,643 B (+941 B) |

Note: `pdf-worker.wasm` has a small net increase vs `main@92a8a387` (`+473 B` raw / `+80 B` `gzip -9 -n` /
`+941 B` `brotli -q 11`, not `-316 B`); historical `main@37576d44` measured `2,070,179 B` / `1,053,477 B` /
`914,069 B`.

### Changes

- `folio_interpret`: add `TextSink` + `interpret_page_text_sink` and dispatch `Tj`/`TJ` behind an internal
  `TextDriver` trait object (`DeviceTextDriver` / `GlyphSinkDriver` / `TextSinkDriver`), so builds that use only
  one mode (`pdf-worker.wasm` or `application.wasm`) dead-strip the other modes. Under `interpret_page_text_sink`,
  no `PageSource` offset scan, `GlyphCode`, `PositionedGlyph`, `GlyphRun`, image/shading/marked-content events, or
  form clip/group events are created.
- `folio_text`: route `page_view` / `Doc::page` through `SelSink` implementing `TextSink` (projecting `bounds`
  directly to `SelGlyph` without `quad` or `advance`/`hypot`), add an ASCII fast path in `plain_text`, merge
  `placed` into one pass without an intermediate `sorted` array, and replace closure-based merge sorts in
  `selection.pion` with direct key-array merge sorts.
- `gate/wasm_cmaps/src/main.pion`: switch from `folio_cmaps::font_options(None)` to `folio_cmaps::text_options()`.

### Verification and timing (Linux x86_64 single core `taskset -c 1`)

- All six affected packages (`folio_syntax`, `folio_font`, `folio_cmaps`, `folio_interpret`, `folio_text`,
  `folio_text/options_test`) pass `pionc test` on both Native and Wasm32, plus `scripts/test_folio_checks.py` and
  `packages/folio_text/bench/tests/test_bench_scripts.py`.
- Selection output is byte-identical on **376/376** PDFs (56 manifest + 1 CJK sample + 319 hayro custom).
- Render output matches **839/839** rows (**201/201** production worker rows against frozen `wasm32-simd128.tsv`
  and **638/638** Native custom first-page rows at 256/1024 px); `pdf-worker.wasm` passes ABI v1 checks and 10-page
  steady-frame timing is `0.9751x` (open `1.1350x`, cold `1.0559x`, within Linux paravirtual jitter).
- Warm `Doc::page()` geomean across the 10 unencrypted PDFs: **0.833x (-16.7%) Native** and **0.869x (-13.1%) Wasm32**
  (e.g. `font_type1_10` 8.78 -> 4.81 ms Native / 16.43 -> 12.89 ms Wasm32; `font_truetype_7` 14.73 -> 9.97 ms Native /
  31.08 -> 22.03 ms Wasm32; `font_cid_2` 2.50 -> 1.59 ms Wasm32).
- 3-way fresh-process paired benchmark (`pdftext` / Folio base `37576d44` / Track BR, 9 Native rounds, 5 Wasm32 rounds):
  - Native cold first (all 13): **0.865x vs `pdftext`**, **0.754x vs Folio base (-24.6%)**; unencrypted 10: **0.713x vs `pdftext`**, **0.717x vs Folio base**; up to 8 pages (unencrypted 10): **1.250x vs `pdftext`**, **0.713x vs Folio base (-28.7%)**.
  - Wasm32 cold first (all 13): **4.076x vs `pdftext`**, **0.982x vs Folio base** (2-way paired run: **0.804x** all 13, **0.746x** unencrypted 10, **0.693x** 8-page unencrypted; heavy-page speedups consistent at `0.58–0.85x` across both runs).
