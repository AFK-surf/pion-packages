#!/bin/sh
# Reproducible head-to-head benchmark runner for packages/markdown vs Rust pulldown-cmark.
# Build artifacts and generated corpora are kept outside the worktree.
set -eu

PKG_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
ROOT_DIR=$(CDPATH= cd -- "$PKG_DIR/../.." && pwd)
MODE=${1:-gfm}
case "$MODE" in
  gfm|math) ;;
  *) echo "usage: $0 [gfm|math]" >&2; exit 2 ;;
esac
TMP_DIR=${MARKDOWN_BENCH_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/pion-markdown-bench.XXXXXX")}
mkdir -p "$TMP_DIR/rust_src/src"

export PATH="${HOME}/.pion/bin:${HOME}/.cargo/bin:${PATH}"

echo "==> Building Pion native release benchmark"
"${PIONC:-pionc}" build --release -o "$TMP_DIR/bench_pion" "$PKG_DIR/bench/pion_bench"

echo "==> Building Rust pulldown-cmark release benchmark"
cp "$PKG_DIR/bench/rust_bench/Cargo.toml" "$TMP_DIR/rust_src/Cargo.toml"
cp "$PKG_DIR/bench/rust_bench/src/main.rs" "$TMP_DIR/rust_src/src/main.rs"
CARGO_TARGET_DIR="$TMP_DIR/rust_target" cargo build --release --manifest-path "$TMP_DIR/rust_src/Cargo.toml"
cp "$TMP_DIR/rust_target/release/rust_markdown_bench" "$TMP_DIR/bench_rust"

echo "==> Generating the $MODE benchmark corpus"
python3 - "$TMP_DIR/corpus.md" "$MODE" << 'PYEOF'
import sys
gfm_section = """# Release Notes & Architecture Review

This section exercises **bold**, *italic*, ~~deprecated~~, and `inline_code()` alongside [external links](https://example.com/docs/v1?a=1&b=2 "Documentation") and reference links [Pion][pion-lang].

## Performance Summary Table

| Component | Target | Median (ms) | Throughput (MB/s) | Status |
| :--- | :---: | ---: | ---: | :--- |
| Block Parser | `arm64_apple` | 12.4 | 198.4 | **Pass** |
| Inline Scanner | `arm64_apple` | 18.1 | 135.9 | **Pass** |
| HTML Renderer | `wasm32` | 4.2 | 585.7 | ~~Beta~~ Stable |

## Checklist

- [x] CommonMark 0.31.2 compliance (652/652)
- [x] GFM Tables, Strikethrough, Tasklists
- [ ] Streaming incremental parser
  - [x] Zero-copy byte index scanning
  - [x] Linear-time delimiter stack

> Blockquote with *nested emphasis*, `code`, and multiple lines
> continuing lazily across paragraphs to stress block continuation.

```rust
fn parse_markdown(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    for line in input.lines() {
        out.push_str(line);
        out.push('\n');
    }
    out
}
```

[pion-lang]: https://github.com/AFK-surf/pion "Pion Programming Language"
"""
if sys.argv[2] == "math":
    gfm_section += r"""
## Quadratic equations and variance

For $a \ne 0$, the roots of $ax^2 + bx + c = 0$ are
$$
x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}.
$$

For a random variable $X$ with mean $\mu$, the variance is
$$\operatorname{Var}(X) = \mathbb{E}[(X - \mu)^2].$$

| Quantity | Equation |
| :--- | ---: |
| Mean | $\mu = \mathbb{E}[X]$ |
| Standard deviation | $\sigma = \sqrt{\operatorname{Var}(X)}$ |

> The variance is nonnegative because $(X - \mu)^2 \ge 0$.
"""
gfm_section = gfm_section.encode("utf-8")
target_size = 16000000 if sys.argv[2] == "math" else 2500000
reps = (target_size // len(gfm_section)) + 1
open(sys.argv[1], "wb").write(b"\n".join([gfm_section] * reps))
PYEOF

cd "$TMP_DIR"
INPUT_BYTES=$(wc -c < corpus.md | tr -d ' ')
python3 "$ROOT_DIR/scripts/bench_compare.py" \
  --title "Markdown $MODE Parse + Render HTML" \
  --impl "rust_pulldown_cmark=./bench_rust corpus.md $MODE" \
  --impl "pion_markdown=./bench_pion corpus.md $MODE" \
  --baseline rust_pulldown_cmark \
  --warmup 1 --rounds 5 --bytes "$INPUT_BYTES" --json-out html.json

if test "$MODE" = math; then
  python3 "$ROOT_DIR/scripts/bench_compare.py" \
    --title "Markdown math Parse + Serialize" \
    --impl "pion_markdown=./bench_pion corpus.md roundtrip" \
    --warmup 1 --rounds 5 --bytes "$INPUT_BYTES" --json-out roundtrip.json
fi
printf 'Results: %s\n' "$TMP_DIR"
