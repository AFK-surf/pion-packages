#!/bin/sh
# Head-to-head benchmark: packages/mermaid (Pion Native --release) vs Rust `merman` (--release).
#
#   sh packages/mermaid/bench/run_merman_bench.sh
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
PIONC=${PIONC:-pionc}
export PATH="$HOME/.pion/bin:$HOME/.cargo/bin:$PATH"
mkdir -p "$OUT"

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

# merman fixtures both implementations accept. Left out: class_nested_namespaces{,_large}
# (nested `namespace` blocks are not supported by packages/mermaid yet), error_basic (an
# intentionally invalid input) and the diagram kinds packages/mermaid does not implement.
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
block_medium xychart_medium xychart_large"
CORPUS="$OUT/corpus.mmd"
: > "$CORPUS"
for c in $CASES; do
  printf '%%%%CASE %s\n' "$c" >> "$CORPUS"
  cat "$FIX/$c.mmd" >> "$CORPUS"
  printf '\n' >> "$CORPUS"
done
BYTES=$(wc -c < "$CORPUS" | tr -d ' ')
echo "corpus: $(echo $CASES | wc -w | tr -d ' ') cases, $BYTES bytes"

echo ""
echo "==> End to end (parse + layout + SVG), whole corpus x $E2E_ITERS per process"
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Mermaid end to end vs merman ($E2E_ITERS x corpus)" \
  --impl "merman-rs=$RS $CORPUS --iters $E2E_ITERS" \
  --impl "pion-mermaid=$PI $CORPUS --iters $E2E_ITERS" \
  --baseline merman-rs --warmup 1 --rounds 5 --bytes $((BYTES * E2E_ITERS)) \
  --md-out "$OUT/e2e.md" --json-out "$OUT/e2e.json"

echo ""
echo "==> Per case and stage (in-process, median of 5 batches, $STAGE_ITERS iterations)"
"$RS" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/rs.out" 2> "$OUT/rs.tsv"
"$PI" "$CORPUS" --iters "$STAGE_ITERS" --timings > "$OUT/pion.out" 2> "$OUT/pion.tsv"
cmp "$OUT/rs.out" "$OUT/pion.out"
python3 - "$OUT/rs.tsv" "$OUT/pion.tsv" <<'PY'
import sys
def load(p):
    d, order = {}, []
    for line in open(p):
        f = line.rstrip("\n").split("\t")
        if f[0] == "T":
            d[(f[1], f[2])] = float(f[3])
            if f[1] not in order:
                order.append(f[1])
    return d, order
rs, order = load(sys.argv[1])
pi, _ = load(sys.argv[2])
stages = ["parse", "layout", "render", "e2e"]
def us(v): return "%.1f" % (v / 1e3)
print("| case | " + " | ".join("%s merman / pion (us)" % s for s in stages) + " | e2e merman / pion |")
print("| --- |" + " ---: |" * (len(stages) + 1))
for c in order:
    cells = ["%s / %s" % (us(rs[(c, s)]), us(pi[(c, s)])) for s in stages]
    print("| `%s` | %s | %.2fx |" % (c, " | ".join(cells), rs[(c, "e2e")] / pi[(c, "e2e")]))
tot = {s: (sum(rs[(c, s)] for c in order), sum(pi[(c, s)] for c in order)) for s in stages}
print("| **total** | " + " | ".join("%s / %s" % (us(a), us(b)) for a, b in tot.values()) +
      " | %.2fx |" % (tot["e2e"][0] / tot["e2e"][1]))
PY
