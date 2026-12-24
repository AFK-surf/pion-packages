#!/bin/sh
# Head-to-head benchmark for packages/djvu.
#
# Every timed run, on either side, is one process that reads the given input document, decodes the
# requested page (or all pages in order) exactly once and writes binary PPM (P6, RGB24) to
# stdout. scripts/bench_compare.py interleaves the two sides, hashes every stdout and stops on
# the first run whose SHA-256 differs from the value recorded below.
#
#   sh packages/djvu/bench/run_bench.sh
#
#   PIONC           pionc binary (default: pionc)
#   DJVU_REF        reference page renderer found on PATH and run as a black box
#                   (default: ddjvu); "none" times the Pion side alone against the same SHA-256
#   DJVU_WARMUP     warmup rounds per side (default: 1)
#   DJVU_ROUNDS     measured interleaved rounds per side (default: 11)
#   DJVU_PIN        command prefix put in front of both sides, e.g. "taskset -c 2"
#   DJVU_BASELINE   optional prebuilt Pion benchmark driver for a same-round before/after comparison
#   DJVU_BENCH_OUT  directory that receives one bench_compare.py JSON report per case
#
# The input is written by gen_inputs.py (`gen_inputs.py --check inputs/mixed_5p.djvu`).
# Needs python3 and, for the reference side, the renderer installed on the machine.
set -eu
PIONC="${PIONC:-pionc}"
REF="${DJVU_REF:-ddjvu}"
WARMUP="${DJVU_WARMUP:-1}"
ROUNDS="${DJVU_ROUNDS:-11}"
PIN="${DJVU_PIN:-}"
BASELINE="${DJVU_BASELINE:-}"
OUT="${DJVU_BENCH_OUT:-}"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$DIR/../../.." && pwd)
INPUT="$DIR/inputs/mixed_5p.djvu"
INPUT_SHA256=ba581daf3c2e6786fc95710b5dca7ff903634b0db3553b1d8563b3d24038e6bc
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

check_input() {
  actual=$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1")
  if [ "$actual" != "$2" ]; then
    echo "unexpected input: $1 has SHA-256 $actual" >&2
    exit 1
  fi
}

check_input "$INPUT" "$INPUT_SHA256"
SHARED_INPUT="$DIR/inputs/shared_djbz_10p.djvu"
check_input "$SHARED_INPUT" 0927c385a22a5f978739fed0b6643d2f9e8d92babf3c8b7bfa9caf48cd419e56

if [ "$REF" != none ] && ! command -v "$REF" >/dev/null 2>&1; then
  echo "reference renderer '$REF' is not installed; set DJVU_REF=none to time Pion alone" >&2
  exit 1
fi

if [ -n "$BASELINE" ] && [ ! -x "$BASELINE" ]; then
  echo "baseline driver '$BASELINE' is not executable" >&2
  exit 1
fi

"$PIONC" build --release -o "$TMP/pion" "$DIR/pion"

# name, page argument, stdout bytes, stdout SHA-256
run_case() {
  name="$1"
  page="$2"
  bytes="$3"
  sha="$4"
  set -- --title "DjVu $name -> PPM RGB24" --warmup "$WARMUP" --rounds "$ROUNDS" \
    --bytes "$bytes" --expect-sha256 "$sha"
  if [ "$REF" != none ]; then
    if [ "$page" = all ]; then
      set -- "$@" --impl "ref=$PIN $REF -format=ppm $INPUT" --baseline ref
    else
      set -- "$@" --impl "ref=$PIN $REF -format=ppm -page=$page $INPUT" --baseline ref
    fi
  fi
  if [ -n "$BASELINE" ]; then
    set -- "$@" --impl "pion_before=$PIN $BASELINE $INPUT $page"
  fi
  set -- "$@" --impl "pion=$PIN $TMP/pion $INPUT $page"
  if [ -n "$OUT" ]; then
    set -- "$@" --json-out "$OUT/$name.json"
  fi
  python3 "$ROOT/scripts/bench_compare.py" "$@"
}

run_case bilevel_text_2480x3508 1 26099537 619ad9cd938b5538f8a64e4be98e6a37f95414b241337ae174073c41c0b530c1
run_case photo_color_1600x1200 2 5760017 539f4f9ed8e7bd14b27b7b6ced526baaa227ef1f092063f0a81a42f206325f27
run_case compound_fg44_1654x2339 3 11606135 4ce5771c25e866b4676118ec82d22aaad1a3f5b189a6b1d153ac6064822cd0c5
run_case compound_fgbz_1240x1754 4 6524897 ba203d92c5b6a8348d37348e70b1b5ad4655c1a49ce0b9d7c9b7b75c048d748a
run_case photo_gray_1024x1024 5 3145745 cdf5af35bdcdc5a46380a5a13e4e1cbea1d72a7a84d1f9e9dce6c0cd6bc08224
run_case all_pages_5 all 53136331 262d6f19cc57d742234a9430f5aeddd182818032433b359e41fbf7381e76745f
INPUT="$SHARED_INPUT"
run_case shared_djbz_10p all 236295 abff8d44fb046712622980f70ff0b5e4d2c59b66c6cd10a8d215e4d29aace37a
