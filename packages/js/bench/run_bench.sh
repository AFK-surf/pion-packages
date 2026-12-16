#!/bin/sh
# Head-to-head benchmark: Pion `packages/js` (--release) vs QuickJS-ng (-O2)
# Strictly interleaved via scripts/bench_compare.py with SHA-256 stdout verification.
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)"
PIONC="${PIONC:-pionc}"
QUICKJS_DIR="${QUICKJS_DIR:-}"
if [ -z "$QUICKJS_DIR" ] || [ ! -f "$QUICKJS_DIR/build/libqjs.a" ]; then
  echo "error: set QUICKJS_DIR to a built quickjs-ng checkout containing build/libqjs.a" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/pion-js-bench.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "==> Generating synthetic JS benchmark scripts in $TMP_DIR"

# 1. Recursive Fibonacci (function call & stack frame overhead)
cat > "$TMP_DIR/fib.js" << 'EOF'
function fib(n) {
  if (n <= 1) return n;
  return fib(n - 1) + fib(n - 2);
}
let total = 0;
for (let i = 0; i < 6; i++) {
  total += fib(28);
}
"fib28x6=" + total;
EOF

# 2. Dense Array + Merge Sort + HOF pipeline
cat > "$TMP_DIR/array_sort.js" << 'EOF'
let seed = 1234567;
function nextRand() {
  seed = (seed * 1103515245 + 12345) & 0x7fffffff;
  return seed;
}
let checksum = 0;
for (let r = 0; r < 8; r++) {
  let arr = [];
  for (let i = 0; i < 4000; i++) {
    arr.push(nextRand() % 10000);
  }
  arr.sort((a, b) => a - b);
  let sum = 0;
  for (let i = 0; i < arr.length; i++) {
    sum = (sum * 31 + arr[i]) % 1000000007;
  }
  checksum = (checksum + sum) % 1000000007;
}
"sort4000x8=" + checksum;
EOF

# 3. Object Shape IC + String + JSON roundtrip
cat > "$TMP_DIR/json_transform.js" << 'EOF'
let items = [];
for (let i = 0; i < 1000; i++) {
  items.push({
    id: i,
    name: "item_" + i,
    score: (i * 17) % 100,
    active: (i % 2) === 0
  });
}
let checksum = 0;
for (let r = 0; r < 15; r++) {
  let raw = JSON.stringify(items);
  let parsed = JSON.parse(raw);
  let acc = 0;
  for (let i = 0; i < parsed.length; i++) {
    let it = parsed[i];
    if (it.active) {
      acc += it.score + it.name.length;
    }
  }
  checksum += acc;
}
"json1000x15=" + checksum;
EOF

# 4. Closures + Bitwise + Method Calls (400,000 iterations)
cat > "$TMP_DIR/closure_bitwise.js" << 'EOF'
function makeAcc(seed) {
  let state = seed | 0;
  return {
    step(x) {
      state = ((state ^ x) + ((state << 5) | (state >>> 27))) | 0;
      return state;
    }
  };
}
const acc = makeAcc(0x12345678);
let out = 0;
for (let i = 0; i < 400000; i++) {
  out = (out + acc.step(i)) | 0;
}
"closure_bit400k=" + out;
EOF

# 5. Slice 3: Global RegExp replace on 20,000-tag HTML string
cat > "$TMP_DIR/regex_html_replace.js" << 'EOF'
const html = "<p>hello</p>".repeat(20000);
const out = html.replace(/<p>/g, "<div>").replace(/<\/p>/g, "</div>");
"regex_html=" + out.length;
EOF

# 6. Slice 3: O(1) Map 40,000 inserts + 40,000 lookups
cat > "$TMP_DIR/map_40k.js" << 'EOF'
const m = new Map();
for (let i = 0; i < 40000; i++) {
  m.set("k" + i, i);
}
let sum = 0;
for (let i = 0; i < 40000; i++) {
  sum += m.get("k" + i);
}
"map40k=" + m.size + ":" + sum;
EOF

echo "==> Building Pion Native benchmark (--release)"
"$PIONC" build --release -o "$TMP_DIR/pion_js_bench" "$REPO_ROOT/packages/js/bench/pion_js"

echo "==> Building C QuickJS-ng benchmark (-O2)"
cc -O2 -I"$QUICKJS_DIR" "$REPO_ROOT/packages/js/bench/c_quickjs/bench.c" "$QUICKJS_DIR/build/libqjs.a" -lm -lpthread -o "$TMP_DIR/c_qjs_bench"

echo ""
echo "=== 1. Recursive Fibonacci (fib(28) x 6) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js fib: fib(28) x 6" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/fib.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/fib.js"

echo ""
echo "=== 2. Dense Array + Merge Sort (4,000 ints x 8) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js array_sort: 4,000 ints x 8" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/array_sort.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/array_sort.js"

echo ""
echo "=== 3. Object Shape IC + JSON Roundtrip (1,000 objects x 15) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js json_transform: 1,000 objects x 15" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/json_transform.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/json_transform.js"

echo ""
echo "=== 4. Closures + Bitwise + Method Calls (400,000 iters) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js closure_bitwise: 400,000 iters" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/closure_bitwise.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/closure_bitwise.js"

echo ""
echo "=== 5. RegExp Global Replace on HTML (20,000 tags x 2) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js regex_html_replace: 20,000 tags x 2" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/regex_html_replace.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/regex_html_replace.js"

echo ""
echo "=== 6. Map Insert + Lookup (40,000 keys) ==="
python3 "$REPO_ROOT/scripts/bench_compare.py" \
  --title "js map_40k: 40,000 insert + lookup" \
  --warmup 1 --rounds 5 \
  --baseline quickjs_ng \
  --impl "pion=$TMP_DIR/pion_js_bench $TMP_DIR/map_40k.js" \
  --impl "quickjs_ng=$TMP_DIR/c_qjs_bench $TMP_DIR/map_40k.js"
