#!/bin/sh
# Head-to-head benchmark: packages/mermaid (Pion Native --release) vs Rust `merman` (--release).
#
#   sh packages/mermaid/bench/run_merman_bench.sh
#   BASE_REF=<git ref> sh packages/mermaid/bench/run_merman_bench.sh   # also time packages/mermaid at <ref>
#   CORE=<n> ...                                                          # pin every timed process to core n
#
# Prints: (1) steady state, whole corpus x E2E_ITERS per process, and (2) cold start, 1 x corpus
# (process start included), both through scripts/bench_compare.py with the SHA-256 check; then
# (3) per case and stage (parse / layout / render / e2e, in-process, best of STAGE_RUNS runs).
#
# Corpus: merman's own benchmark fixtures (crates/merman/benches/fixtures) at the pinned revision,
# one case per diagram kind both implementations support (see CASES below). Every case is
# rendered end to end (parse + layout + SVG). Both CLIs print `<case>\t<kind>\tok` per case, so
# `scripts/bench_compare.py` checks that both accepted the same diagrams as the same kinds; the
# SVG bytes themselves differ (different renderers) and are not compared.
#
# Outputs (nothing inside the repository): $OUT (default ${TMPDIR:-/tmp}/mermaid-merman-bench).
# Needs: pionc, cargo (Rust >= 1.95), python3, git.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
BENCH_DIR="$ROOT_DIR/packages/mermaid/bench"
OUT=${OUT:-${TMPDIR:-/tmp}/mermaid-merman-bench}
MERMAN_REV=e215ec6e6b1f846d507e62449f16a46a6395c9c6
MERMAN_DIR=${MERMAN_DIR:-$OUT/merman}
E2E_ITERS=${E2E_ITERS:-20}
STAGE_ITERS=${STAGE_ITERS:-200}
STAGE_RUNS=${STAGE_RUNS:-3}
BASE_REF=${BASE_REF:-}
PIN=""
if [ -n "${CORE:-}" ]; then PIN="taskset -c $CORE"; fi
PIONC=${PIONC:-pionc}
export PATH="$HOME/.pion/bin:$HOME/.cargo/bin:$PATH"
mkdir -p "$OUT"
OUT=$(CDPATH= cd -- "$OUT" && pwd)

if [ ! -d "$MERMAN_DIR/.git" ]; then
  git clone --filter=blob:none https://github.com/Latias94/merman.git "$MERMAN_DIR"
fi
git -C "$MERMAN_DIR" checkout -q "$MERMAN_REV"
FIX="$MERMAN_DIR/crates/merman/benches/fixtures"

echo "==> Building merman (Rust --release) harness"
M="$MERMAN_DIR/crates"
CARGO_TARGET_DIR="$OUT/cargo-target" cargo build --release --locked \
  --manifest-path "$BENCH_DIR/merman_rs/Cargo.toml" \
  --config "patch.'https://github.com/Latias94/merman.git'.merman.path='$M/merman'" \
  --config "patch.'https://github.com/Latias94/merman.git'.merman-core.path='$M/merman-core'" \
  --config "patch.'https://github.com/Latias94/merman.git'.merman-render.path='$M/merman-render'"
RS="$OUT/cargo-target/release/merman_bench"

echo "==> Building Pion Native (--release) harness"
"$PIONC" build --release "$BENCH_DIR/bench_merman" -o "$OUT/bench_merman"
PI="$OUT/bench_merman"
BA=""
if [ -n "$BASE_REF" ]; then
  echo "==> Building the same harness against packages/mermaid at $BASE_REF"
  rm -rf "$OUT/base-src" "$OUT/base-harness"
  mkdir -p "$OUT/base-src" "$OUT/base-harness"
  git -C "$ROOT_DIR" archive "$BASE_REF" packages/mermaid | tar -x -C "$OUT/base-src"
  cp -R "$BENCH_DIR/bench_merman/src" "$OUT/base-harness/"
  sed "s#path = \"../..\"#path = \"$OUT/base-src/packages/mermaid\"#" "$BENCH_DIR/bench_merman/pion.toml" > "$OUT/base-harness/pion.toml"
  "$PIONC" build --release "$OUT/base-harness" -o "$OUT/bench_merman_base"
  BA="$OUT/bench_merman_base"
fi

# merman fixtures both implementations render, as the same kind. Left out:
# class_nested_namespaces{,_large} (nested `namespace` blocks: packages/mermaid reports a parse
# error), frontmatter_indented (indented `---` front matter: merman's strict parse rejects it,
# packages/mermaid accepts it), error_basic (invalid on purpose) and the diagram kinds
# packages/mermaid does not implement.
CASES="flowchart_tiny flowchart_small flowchart_medium flowchart_large flowchart_asymmetric_components
flowchart_backedges_subgraphs flowchart_component_packing flowchart_direction_conflict
flowchart_fanout_returns flowchart_fanout_returns_dagre_classic flowchart_grid_feedback
flowchart_label_collision flowchart_lanes_crossfeed flowchart_long_edge_labels
flowchart_long_edge_labels_dagre_classic flowchart_medium_dagre_classic flowchart_nested_clusters
flowchart_nested_clusters_dagre_classic flowchart_parallel_label_stack flowchart_parallel_merges
flowchart_ports_heavy flowchart_ports_heavy_dagre_classic flowchart_selfloop_bidi
flowchart_sparse_components flowchart_svg_label_reuse flowchart_weave flowchart_weave_dagre_classic
class_tiny class_medium class_large state_tiny state_medium sequence_tiny sequence_medium
sequence_actor_only_control sequence_block_repeat_low sequence_block_repeat_medium
sequence_block_repeat_high sequence_block_unique_high er_medium er_large pie_medium mindmap_medium
journey_medium timeline_medium gantt_medium gitgraph_medium sankey_medium quadrant_medium
block_medium xychart_medium xychart_large frontmatter_basic frontmatter_deep_config frontmatter_large_body
stress_balanced_tree_009 stress_class_dense_namespaces_generics_001"
CORPUS="$OUT/corpus.mmd"
: > "$CORPUS"
for c in $CASES; do
  printf '%%%%CASE %s\n' "$c" >> "$CORPUS"
  cat "$FIX/$c.mmd" >> "$CORPUS"
  printf '\n' >> "$CORPUS"
done
BYTES=$(wc -c < "$CORPUS" | tr -d ' ')
echo "corpus: $(echo $CASES | wc -w | tr -d ' ') cases, $BYTES bytes"

IMPLS_E2E="--impl merman-rs=$PIN $RS $CORPUS --iters $E2E_ITERS"
IMPLS_COLD="--impl merman-rs=$PIN $RS $CORPUS --iters 1"
if [ -n "$BA" ]; then
  IMPLS_E2E="$IMPLS_E2E|--impl pion-base=$PIN $BA $CORPUS --iters $E2E_ITERS"
  IMPLS_COLD="$IMPLS_COLD|--impl pion-base=$PIN $BA $CORPUS --iters 1"
fi
IMPLS_E2E="$IMPLS_E2E|--impl pion-mermaid=$PIN $PI $CORPUS --iters $E2E_ITERS"
IMPLS_COLD="$IMPLS_COLD|--impl pion-mermaid=$PIN $PI $CORPUS --iters 1"

run_compare() { # run_compare <title> <bytes> <md-out> <"--impl name=cmd|--impl name=cmd|...">
  python3 - "$ROOT_DIR/scripts/bench_compare.py" "$1" "$2" "$3" "$4" <<'PY'
import subprocess, sys
script, title, nbytes, md, impls = sys.argv[1:6]
cmd = [sys.executable, script, "--title", title, "--baseline", "merman-rs", "--warmup", "1",
       "--rounds", "5", "--bytes", nbytes, "--md-out", md, "--json-out", md[:-3] + ".json"]
for spec in impls.split("|"):
    cmd += ["--impl", spec[len("--impl "):]]
sys.exit(subprocess.call(cmd))
PY
}

echo ""
echo "==> (1) Steady state: parse + layout + SVG of the whole corpus x $E2E_ITERS per process"
run_compare "Mermaid end to end vs merman ($E2E_ITERS x corpus)" $((BYTES * E2E_ITERS)) "$OUT/e2e.md" "$IMPLS_E2E"

echo ""
echo "==> (2) Cold start: 1 x corpus per process (process start included)"
run_compare "Mermaid cold start vs merman (1 x corpus)" "$BYTES" "$OUT/cold.md" "$IMPLS_COLD"

echo ""
echo "==> (3) Per case and stage (in-process, median of 5 batches of $STAGE_ITERS/5, best of $STAGE_RUNS runs)"
r=1
while [ "$r" -le "$STAGE_RUNS" ]; do
  $PIN "$RS" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/rs.out" 2> "$OUT/rs_$r.tsv"
  $PIN "$PI" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/pion.out" 2> "$OUT/pion_$r.tsv"
  cmp "$OUT/rs.out" "$OUT/pion.out"
  if [ -n "$BA" ]; then
    $PIN "$BA" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/base.out" 2> "$OUT/base_$r.tsv"
    cmp "$OUT/rs.out" "$OUT/base.out"
  fi
  r=$((r + 1))
done
python3 - "$OUT" "$STAGE_RUNS" "$BA" <<'PY'
import sys
out, runs, has_base = sys.argv[1], int(sys.argv[2]), sys.argv[3] != ""
def load(prefix):
    d, order = {}, []
    for r in range(1, runs + 1):
        for line in open(f"{out}/{prefix}_{r}.tsv"):
            f = line.rstrip("\n").split("\t")
            if f[0] == "T":
                k = (f[1], f[2])
                d[k] = min(d.get(k, float("inf")), float(f[3]))
                if f[1] not in order:
                    order.append(f[1])
    return d, order
rs, order = load("rs")
pi, _ = load("pion")
ba = load("base")[0] if has_base else None
u = lambda v: "%.1f" % (v / 1e3)
head = "| case | merman | " + ("Pion base | " if ba else "") + "Pion | merman / Pion | parse merman / Pion | layout merman / Pion | render merman / Pion |"
print(head)
print("|" + " --- |" + " ---: |" * (head.count("|") - 2))
for c in order:
    e = lambda d: d[(c, "e2e")]
    cells = [u(e(rs))] + ([u(e(ba))] if ba else []) + [u(e(pi)), "%.2fx" % (e(rs) / e(pi))]
    cells += ["%s / %s" % (u(rs[(c, s)]), u(pi[(c, s)])) for s in ("parse", "layout", "render")]
    print("| `%s` | %s |" % (c, " | ".join(cells)))
for s in ("parse", "layout", "render", "e2e"):
    t = lambda d: sum(v for k, v in d.items() if k[1] == s)
    cells = [u(t(rs))] + ([u(t(ba))] if ba else []) + [u(t(pi)), "%.2fx" % (t(rs) / t(pi))]
    print("| **sum of %s** | %s | | | |" % (s, " | ".join(cells)))
PY
