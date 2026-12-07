#!/usr/bin/env python3
"""Measure the 15 W1 scenarios with the locked Rust worker and both Folio Wasm entry points."""
import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile


HERE = Path(__file__).resolve().parent
FOLIO = HERE.parent
FROZEN_RUST_SHA256 = "2a1daba9167998e79edbedc02dc53acd63093d1f48f012d578f2de1e0c004e80"
spec = importlib.util.spec_from_file_location("cli_bench_w1", FOLIO / "cli/bench/bench_w1.py")
w1 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(w1)


def take_sample(engine, command, entry, page, edge, pdf, golds, args, stats_path):
    stats_path.write_text("")
    run = subprocess.run(
        ["taskset", "-c", str(args.cpu), *command, "--timing", "--repeat", "3",
         "--px", str(edge), "--pages", f"{page}-{page}", str(pdf)],
        env={**os.environ, "PION_WASM_RT": str(args.runtime.resolve()), "FOLIO_WASM_STATS": str(stats_path)},
        capture_output=True, text=True, timeout=90,
    )
    is_cli = engine.startswith("cli_")
    stats = stats_path.read_text().strip() if is_cli else None
    problems, timings = w1.validate(
        "native" if is_cli else "wasm", "wasm", entry, page, edge, run.stdout, run.stderr,
        run.returncode, 3, golds, stats, str(pdf),
    )
    if problems:
        raise RuntimeError(f"{entry['id']} p{page} @ {edge}, {engine}: " + "; ".join(problems))
    sample = {"stdout": run.stdout.rstrip("\n")}
    for (phase, _, iteration), value in timings.items():
        sample.setdefault(phase, {})[iteration] = value
    if is_cli:
        fields = stats.split()
        sample["memory_pages"] = {2: int(fields[7])}
        sample["compile"] = {0: int(fields[1])}
        sample["instantiate"] = {0: int(fields[3])}
    return sample


def median_ms(samples, phases, iteration):
    return statistics.median(sum(s[p][iteration] for p in phases) for s in samples) / 1_000_000


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rust", type=Path, required=True)
    parser.add_argument("--rust-origin", choices=("frozen", "rebuild"), required=True,
                        help="Whether --rust is the frozen CI artifact or a build from its locked source")
    parser.add_argument("--worker", type=Path, required=True)
    parser.add_argument("--cli-before", type=Path, required=True)
    parser.add_argument("--cli-after", type=Path, required=True)
    parser.add_argument("--runtime", type=Path, required=True)
    parser.add_argument("--corpus", type=Path, required=True, help="Corpus cache containing sha256/")
    parser.add_argument("--samples", type=int, default=5)
    parser.add_argument("--cpu", type=int, help="CPU affinity (default: first allowed CPU)")
    parser.add_argument("--json", type=Path, required=True)
    args = parser.parse_args()
    if not hasattr(os, "sched_getaffinity"):
        parser.error("this benchmark requires Linux with taskset")
    if args.cpu is None:
        args.cpu = min(os.sched_getaffinity(0))
    if args.samples < 1:
        parser.error("--samples must be positive")
    host = FOLIO / "bench/rust-oracle/run_wasm.mjs"
    cli_host = FOLIO / "cli/bench/folio_run.mjs"
    engines = {
        "rust": ["node", str(host), str(args.rust.resolve())],
        "cli_before": ["node", str(cli_host), str(args.cli_before.resolve())],
        "cli_after": ["node", str(cli_host), str(args.cli_after.resolve())],
        "worker": ["node", str(host), str(args.worker.resolve())],
    }
    artifacts = {
        engine: {"sha256": hashlib.sha256(Path(command[-1]).read_bytes()).hexdigest()}
        for engine, command in engines.items()
    }
    artifacts["rust"]["origin"] = args.rust_origin
    if args.rust_origin == "frozen" and artifacts["rust"]["sha256"] != FROZEN_RUST_SHA256:
        parser.error("--rust differs from the frozen CI artifact")
    entries = w1.manifest()
    golds = {"wasm": w1.gold("wasm32-simd128.tsv")}
    records = []
    print("| W1 case | px | Rust pages | CLI before pages | CLI after pages | Worker pages | Rust cold ms | Worker cold ms | Rust steady render ms | Worker steady render ms |", flush=True)
    print("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|", flush=True)
    with tempfile.TemporaryDirectory(prefix="folio-worker-w1-") as temp:
        stats_path = Path(temp) / "stats.txt"
        for name, page in w1.SCEN:
            entry = entries[name]
            source = entry["source"]
            pdf = FOLIO / "bench/corpus" / source["path"] if source["kind"] == "selfmade" else args.corpus / "sha256" / entry["sha256"]
            if hashlib.sha256(pdf.read_bytes()).hexdigest() != entry["sha256"]:
                raise RuntimeError(f"fixture checksum mismatch: {name}")
            for edge in (256, 1024, 4096):
                samples = {engine: [] for engine in engines}
                order = list(engines)
                for round_index in range(args.samples + 1):
                    offset = round_index % len(order)
                    for engine in order[offset:] + order[:offset]:
                        sample = take_sample(engine, engines[engine], entry, page, edge, pdf.resolve(), golds, args, stats_path)
                        if round_index > 0:
                            samples[engine].append(sample)
                if len({sample["stdout"] for run in samples.values() for sample in run}) != 1:
                    raise RuntimeError(f"{name} p{page} @ {edge}, stdout differs across engines")
                pages = [max(max(s["memory_pages"].values()) for s in samples[e]) for e in order]
                cold = ("compile", "instantiate", "copy_in", "open", "render", "copy")
                latency = [median_ms(samples[e], cold, 0) for e in ("rust", "worker")]
                steady = [statistics.median(s["render"][i] for s in samples[e] for i in (1, 2)) / 1_000_000
                          for e in ("rust", "worker")]
                print(f"| {name} p{page} | {edge} | " + " | ".join(map(str, pages)) +
                      " | " + " | ".join(f"{v:.2f}" for v in latency + steady) + " |", flush=True)
                records.append({"id": name, "page": page, "edge": edge, "samples": samples})
    args.json.write_text(json.dumps({"artifacts": artifacts, "records": records}, indent=2) + "\n")


if __name__ == "__main__":
    main()
