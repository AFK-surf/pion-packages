# `pdftext` replacement gate (W2)

<!-- docs:begin:folio_text_gate -->

## Current decision

**Frozen replacement gate — FAIL.** Design §7.3 and §8.3 require both the first-screen bundle
increment and cold first-press-to-selectable-word latency to be no worse than `pdftext`.
Selection behaviour and hayro text-event parity are reported alongside.
[Frozen rule and original decision](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L3-L15).

BR R2 (`dfe6d6fb`), the latest recorded run, adds **+94,531 B (+92.32 KiB, +2.60%)** to the integrated
Brotli-11 bundle. On the full 13-PDF cold first-press set it takes **0.865× Native** and
**4.076× Wasm32** versus `pdftext`.
Under the frozen rule, bundle size **fails**
(+94,531 B > 0 B) and Wasm32 cold first press
**fails** (4.076× > 1×).
Native cold first press **passes**
(0.865× ≤ 1×).

**Later integrated bundle budget — PASS for BR R2.** The separate **+100 KB** Brotli-11
budget allows up to 102,400 additional bytes in `application.wasm`.
The historical `37576d44` build adds +97,944 B (+95.65 KiB, +2.69%).
[Integrated budget and measurements](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L323-L335).

## Blockers and capability coverage

- **Wasm32 cold first press.** The BR three-way fresh-process run also measured 0.982×
  versus Folio base across all 13 PDFs. The two-way run versus Folio base took 0.804×
  across all 13, 0.746× on the 10 unencrypted PDFs and 0.693× for up
  to eight pages of those 10. Heavy-page ratios span 0.58×–0.85× across
  both runs. Timed first calls include lazy Wasm compilation. Earlier runs also identify syntax
  and xref repair costs, including on files without embedded fonts.
- **Native multipage.** For up to eight pages on 10 unencrypted PDFs, BR took
  1.250× the time of `pdftext` (+25.0%).
- **Predefined CJK CMaps.** The light configuration reports `MissingCMap` on the
  [CJK sample](gate/samples/cjk_unijis_utf16_h.pdf). `pdftext` shows text by guessing UTF-16 codes.
  Injecting `folio_cmaps` in the W2 probe grows the module from 131,873 B to 460,625 B Brotli-11.
- **Encrypted PDFs.** W2 recorded decryption as unported. In BP, Folio extracted text from the two
  empty-password files and refused the password-protected file. `pdftext` refused all three.
  Full-set cold ratios include refusal latency. Unencrypted cohorts are recorded separately.

## Historical results

| Run and evidence | Brotli-11 comparison | Native cold vs `pdftext` | Wasm32 cold vs `pdftext` |
|---|---|---:|---:|
| [W2](../../../docs/data/text/w2.json) · [original](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L1-L107) | Standalone module, +101,555 B (+99.17 KiB, +334.97%) | 1.17× | 1.6× |
| [BN](../../../docs/data/text/bn.json) · [original](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L108-L188) | Integrated bundle, +95,777 B (+93.53 KiB, +2.63%) | 1.391× | 2.25× |
| [BP, Xeon](../../../docs/data/text/bp.json) · [original](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L189-L316) | Candidate integrated size unmeasured | 1.057× | 1.83× |
| [BP, paravirtual CPU](../../../docs/data/text/bp.json) · [original](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L189-L316) | Candidate integrated size unmeasured | 2.05× | 2.248× |
| [BR R2](../../../docs/data/text/br.json) · [original](https://github.com/AFK-surf/pion-packages/blob/f7b653e7dd65509cd56ee07775a5babf2a252b54/packages/folio_text/bench/GATE.md#L317-L379) | Integrated bundle, +94,531 B (+92.32 KiB, +2.60%) | 0.865× | 4.076× |

W2 reports first press to a selectable word across 343 paired opens. BN times open plus first-page
text on 13 PDFs. BP and BR report fresh-process first word on the 13-file set. Each ratio uses its
own baseline, host and corpus. See the [data index](../../../docs/data/text/index.json) for the pinned source.

BR selection is byte-identical on 376/376 PDFs, and
render agrees on 839/839 rows. W2 reports 7,499/7,984
presses with matching word and rects and 343/360 PDFs byte-identical to hayro 0.9.0.
See the [selection](gate/expected_differences.txt) and [text-event](parity_expected.txt) expectations
for the frozen differences.
<!-- docs:end:folio_text_gate -->

## Reproduce

Run from the repository root. Use the revisions, corpus and host recorded for the run being reproduced.
Build the [selection harness](gate/native) once for each package, changing the import and package
dependency in the `pdftext` copy. Pass both binaries and the selected PDF inputs to
[`run_gate.py`](gate/run_gate.py). For Wasm32, pass each binary as a Node command with the Pion Wasm runtime.

Set `FOLIO_GATE` and `PDFTEXT_GATE` to those commands, `OUT` to a scratch directory, and the
shell arguments to the full selection corpus.

```sh
mkdir -p "$OUT"
python3 packages/folio_text/bench/gate/run_gate.py \
  --folio "$FOLIO_GATE" --pdftext "$PDFTEXT_GATE" --rounds 7 \
  --json "$OUT/selection.json" "$@"
```

For text-event parity, set `PIONC` to the recorded compiler and the shell arguments to just the extra
PDFs. The wrapper supplies the pinned hayro custom corpus and self-made PDFs and writes `parity.json`
via [`compare_text.py`](compare_text.py).

```sh
PIONC="$PIONC" sh packages/folio_text/bench/run_parity.sh "$OUT/parity" "$@"
```

For standalone size, build [the product-call probe](gate/wasm) for both packages and
[the CMap probe](gate/wasm_cmaps) for Folio with
`pionc build --release --target wasm32`. Apply Binaryen 125 `wasm-opt -Oz`, then compare the raw
files and the output of `gzip -9 -n -c` and `brotli -q 11 -c`. Measure the integrated bundle with the host
application's pinned toolchain and the same options for both builds.
