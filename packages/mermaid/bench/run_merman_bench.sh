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
# rendered end to end (parse + layout + SVG). An untimed pass compares semantic counts,
# validates both SVGs, and records their SHA-256 digests. The timed commands still do the
# same render and print identical case receipts, checked by bench_compare.py.
#
# Outputs are written outside the repository, to OUT or a fresh temporary directory.
# Needs: pionc, cargo (Rust >= 1.95), python3, git. MERMAN_BIN can reuse a built reference.
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
BENCH_DIR="$ROOT_DIR/packages/mermaid/bench"
OUT=${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/mermaid-merman-bench.XXXXXXXX")}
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

if [ -n "${MERMAN_BIN:-}" ]; then
  RS="$MERMAN_BIN"
else
  echo "==> Building merman (Rust --release) harness"
  M="$MERMAN_DIR/crates"
  CARGO_TARGET_DIR="$OUT/cargo-target" cargo build --release --locked \
    --manifest-path "$BENCH_DIR/merman_rs/Cargo.toml" \
    --config "patch.'https://github.com/Latias94/merman.git'.merman.path='$M/merman'" \
    --config "patch.'https://github.com/Latias94/merman.git'.merman-core.path='$M/merman-core'" \
    --config "patch.'https://github.com/Latias94/merman.git'.merman-render.path='$M/merman-render'"
  RS="$OUT/cargo-target/release/merman_bench"
fi

echo "==> Building Pion Native (--release) harness"
"$PIONC" build --release "$BENCH_DIR/bench_merman" -o "$OUT/bench_merman"
PI="$OUT/bench_merman"
BA=""
if [ -n "$BASE_REF" ]; then
  echo "==> Building the checked-in baseline harness at $BASE_REF"
  BASE_SRC=$(mktemp -d "$OUT/base-src.XXXXXXXX")
  git -C "$ROOT_DIR" archive "$BASE_REF" packages/mermaid | tar -x -C "$BASE_SRC"
  "$PIONC" build --release "$BASE_SRC/packages/mermaid/bench/bench_merman" -o "$OUT/bench_merman_base"
  BA="$OUT/bench_merman_base"
fi

# The legacy workload stays fixed for v0.4.3 regression measurements. The full comparison
# also uses the restored namespace fixtures and one case for each added family.
LEGACY_CASES="flowchart_tiny flowchart_small flowchart_medium flowchart_large flowchart_asymmetric_components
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
CASES="$LEGACY_CASES class_nested_namespaces class_nested_namespaces_large
packet_medium kanban_medium radar_medium treemap_medium requirement_medium c4_medium"
make_corpus() {
  output=$1
  shift
  : > "$output"
  for case in "$@"; do
    printf '%%%%CASE %s\n' "$case" >> "$output"
    cat "$FIX/$case.mmd" >> "$output"
    printf '\n' >> "$output"
  done
}
CORPUS="$OUT/corpus.mmd"
LEGACY="$OUT/legacy.mmd"
make_corpus "$CORPUS" $CASES
make_corpus "$LEGACY" $LEGACY_CASES
BYTES=$(wc -c < "$CORPUS" | tr -d ' ')
echo "corpus: $(echo $CASES | wc -w | tr -d ' ') cases, $BYTES bytes"

echo "==> AST counts, finite geometry and Pion SVG safety"
mkdir -p "$OUT/snapshot/pion" "$OUT/snapshot/merman"
"$PI" "$CORPUS" --snapshot "$OUT/snapshot/pion" > "$OUT/snapshot/pion/counts.tsv"
"$RS" "$CORPUS" --snapshot "$OUT/snapshot/merman" > "$OUT/snapshot/merman/counts.tsv"
python3 "$BENCH_DIR/verify_snapshots.py" "$OUT/snapshot/merman" "$OUT/snapshot/pion" "$OUT/snapshots.json"

IMPLS_E2E="--impl merman-rs=$PIN $RS $CORPUS --iters $E2E_ITERS|--impl pion-mermaid=$PIN $PI $CORPUS --iters $E2E_ITERS"
IMPLS_COLD="--impl merman-rs=$PIN $RS $CORPUS --iters 1|--impl pion-mermaid=$PIN $PI $CORPUS --iters 1"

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

if [ -n "$BA" ]; then
  LEGACY_BYTES=$(wc -c < "$LEGACY" | tr -d ' ')
  LEGACY_IMPLS="--impl merman-rs=$PIN $RS $LEGACY --iters $E2E_ITERS|--impl pion-base=$PIN $BA $LEGACY --iters $E2E_ITERS|--impl pion-mermaid=$PIN $PI $LEGACY --iters $E2E_ITERS"
  run_compare "Mermaid legacy corpus ($E2E_ITERS x corpus)" $((LEGACY_BYTES * E2E_ITERS)) "$OUT/legacy-e2e.md" "$LEGACY_IMPLS"
fi

echo ""
echo "==> (3) Per case and stage (in-process, median of 5 batches of $STAGE_ITERS/5, best of $STAGE_RUNS runs)"
r=1
while [ "$r" -le "$STAGE_RUNS" ]; do
  $PIN "$RS" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/rs.out" 2> "$OUT/rs_$r.tsv"
  $PIN "$PI" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/pion.out" 2> "$OUT/pion_$r.tsv"
  cmp "$OUT/rs.out" "$OUT/pion.out"
  if [ -n "$BA" ]; then
    $PIN "$BA" "$LEGACY" --iters "$STAGE_ITERS" --timings > "$OUT/base.out" 2> "$OUT/base_$r.tsv"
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
    cells = [u(e(rs))] + ([u(ba[(c, "e2e")]) if (c, "e2e") in ba else "—"] if ba else []) + [u(e(pi)), "%.2fx" % (e(rs) / e(pi))]
    cells += ["%s / %s" % (u(rs[(c, s)]), u(pi[(c, s)])) for s in ("parse", "layout", "render")]
    print("| `%s` | %s |" % (c, " | ".join(cells)))
for s in ("parse", "layout", "render", "e2e"):
    t = lambda d: sum(v for k, v in d.items() if k[1] == s)
    cells = [u(t(rs))] + (["—"] if ba else []) + [u(t(pi)), "%.2fx" % (t(rs) / t(pi))]
    print("| **sum of %s** | %s | | | |" % (s, " | ".join(cells)))
PY
