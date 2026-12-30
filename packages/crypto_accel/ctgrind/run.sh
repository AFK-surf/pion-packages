#!/bin/sh
# Constant-time regression gate for the crypto_accel native kernels (x86-64 Linux).
#
# Builds ctgrind.c against native/{aes_gcm,curve25519,sha512,sha256,mlkem768}.c at -O2 and runs it under
# Valgrind memcheck with every secret input marked undefined: any branch or memory address that
# depends on a secret is an error, and the gate requires 0 errors. negative.c then checks the
# checker: a secret branch, a secret table index and an early-exit compare must each make
# Valgrind exit non-zero, or the gate fails.
#
#   sh packages/crypto_accel/ctgrind/run.sh        (needs valgrind and <valgrind/memcheck.h>)
#
# Binaries go to a temporary directory outside the worktree.
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
NATIVE="$HERE/../native"
CC=${CC:-cc}
OUT=$(mktemp -d "${TMPDIR:-/tmp}/ctgrind.XXXXXX")
trap 'rm -rf "$OUT"' EXIT INT TERM

command -v valgrind >/dev/null || { echo "ctgrind: valgrind not found" >&2; exit 1; }
VG="valgrind --tool=memcheck --error-exitcode=1 --exit-on-first-error=no --track-origins=yes --leak-check=no --quiet"

CFLAGS="-O2 -g -fno-omit-frame-pointer -I$NATIVE"
$CC $CFLAGS -c "$HERE/ct_aes.c" -o "$OUT/ct_aes.o"
$CC $CFLAGS -c "$HERE/ct_curve.c" -o "$OUT/ct_curve.o"
$CC $CFLAGS -c "$NATIVE/sha512.c" -o "$OUT/sha512.o"
$CC $CFLAGS -c "$NATIVE/sha256.c" -o "$OUT/sha256.o"
$CC $CFLAGS -c "$HERE/ctgrind.c" -o "$OUT/ctgrind.o"
$CC "$OUT"/ctgrind.o "$OUT"/ct_aes.o "$OUT"/ct_curve.o "$OUT"/sha512.o "$OUT"/sha256.o -o "$OUT/ctgrind"
$CC $CFLAGS "$HERE/negative.c" -o "$OUT/negative"
$CC $CFLAGS -DCTG_KEEP_TAG_SECRET -c "$HERE/ct_aes.c" -o "$OUT/ct_aes_tag.o"
$CC "$OUT"/ctgrind.o "$OUT"/ct_aes_tag.o "$OUT"/ct_curve.o "$OUT"/sha512.o "$OUT"/sha256.o -o "$OUT/ctgrind_tag"
FE64=$("$OUT/ctgrind" probe)
if [ "${CTGRIND_REQUIRE_FE64:-0}" = 1 ] && [ "$FE64" != 1 ]; then
    echo "ctgrind: FAIL: CTGRIND_REQUIRE_FE64=1 but the host has no BMI2+ADX" >&2
    exit 1
fi

echo "== negative self-test (each case must be reported)"
for case in branch index early_exit; do
    if $VG "$OUT/negative" "$case" > "$OUT/neg-$case.log" 2>&1; then
        cat "$OUT/neg-$case.log"
        echo "ctgrind: FAIL: negative case '$case' was not reported: the checker is blind" >&2
        exit 1
    fi
    n=$(grep -c 'uninitialised value' "$OUT/neg-$case.log" || true)
    if [ "$n" -lt 1 ]; then
        cat "$OUT/neg-$case.log"
        echo "ctgrind: FAIL: negative case '$case' failed without a memcheck report" >&2
        exit 1
    fi
    echo "negative '$case': reported ($n memcheck report lines), Valgrind exited non-zero as required"
done

# Positive control on the real kernels: with the AES-GCM tag mask left secret, the only
# reports allowed (and at least one required) are the tag verdict branches of open_fused.
if $VG "$OUT/ctgrind_tag" check "$FE64" > "$OUT/tag.log" 2>&1; then
    cat "$OUT/tag.log"
    echo "ctgrind: FAIL: secret AES-GCM tag verdict was not reported: key taint is lost" >&2
    exit 1
fi
verdict=$(grep -n 'if (!vec_equal(expected, load16(buf + n)))' "$NATIVE/aes_gcm.c" | cut -d: -f1 | sed 's/^/aes_gcm.c:/' | tr '\n' '|' | sed 's/|$//')
hits=$(grep -A1 'depends on uninitialised\|Use of uninitialised' "$OUT/tag.log" | grep -cE " at 0x.*pion_crypto_accel_open_fused \\(($verdict)\\)" || true)
other=$(grep -A1 'depends on uninitialised\|Use of uninitialised' "$OUT/tag.log" | grep ' at 0x' | grep -Ev "pion_crypto_accel_open_fused \(($verdict)\)" || true)
if [ -z "$verdict" ] || [ "$hits" -lt 1 ] || [ -n "$other" ]; then
    cat "$OUT/tag.log"
    echo "ctgrind: FAIL: positive control reported outside the tag verdict ($verdict)" >&2
    exit 1
fi
echo "positive control: secret tag verdict reported $hits time(s), only at $verdict, as required"

echo "== crypto_accel kernels with secret inputs (0 errors required)"
if ! $VG "$OUT/ctgrind" check "$FE64"; then
    echo "ctgrind: FAIL: secret-dependent branch or memory address (or wrong result) above" >&2
    exit 1
fi
$CC $CFLAGS "$HERE/ct_mlkem.c" -o "$OUT/ct_mlkem"
"$OUT/ct_mlkem"
$VG "$OUT/ct_mlkem"
echo "ctgrind: OK, 0 memcheck errors"
