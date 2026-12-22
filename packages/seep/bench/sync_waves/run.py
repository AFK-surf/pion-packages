#!/usr/bin/env python3
"""Build both Seep implementations into one release executable and compare sync waves."""

import argparse
import hashlib
import io
import json
import math
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
import tarfile
import tempfile


HERE = Path(__file__).resolve().parent
REPO = HERE.parents[3]
PACKAGES = ("dstate_sync", "seep")
SIZES = (1000, 2000, 4000)
VARIANTS = ("baseline", "indexed")
BASELINE = "457fccec359abc9265f248d6acedebe094978b58"


MAIN = '''import "baseline_seep"
import "seep"

pub fn main(world : World) -> Int {
  let args = world_args(world)
  if args.length() != 4 { return 2 }
  let groups = match args[2] {
    "1000" => 1000
    "2000" => 2000
    "4000" => 4000
    _ => return 2
  }
  let start = clock_monotonic_us()
  let metrics = args[3] == "metrics"
  let digest = match args[1] {
    "baseline" => baseline_seep::sync_wave_benchmark(groups, metrics)
    "indexed" => seep::sync_wave_benchmark(groups, metrics)
    _ => return 2
  }
  let elapsed = clock_monotonic_us() - start
  io_println(world, digest + " " + elapsed.to_string())
  0
}
'''


METRICS = """struct WaveStats {
  mut prepared : Int
  mut fallback : Int
  mut fast_zero : Int
  mut zero_delta : Int
  mut zero_delta_us : Int64
  mut summary_count : Int
  mut summary_us : Int64
}

fn WaveStats::new() -> WaveStats {
  WaveStats::{ prepared: 0, fallback: 0, fast_zero: 0, zero_delta: 0, zero_delta_us: 0L, summary_count: 0, summary_us: 0L }
}

fn SeepEngine::track_zero_delta(self : SeepEngine, start : Int64) -> Unit {
  self.wave_stats.zero_delta = self.wave_stats.zero_delta + 1
  self.wave_stats.zero_delta_us = self.wave_stats.zero_delta_us + clock_monotonic_us() - start
}

fn wave_metrics(left : SeepEngine, right : SeepEngine) -> String {
  let a = left.wave_stats
  let b = right.wave_stats
  let (left_range, left_delta) = left.store.wave_scans()
  let (right_range, right_delta) = right.store.wave_scans()
  let counters = [
    (a.prepared + b.prepared).to_int64(), (a.fallback + b.fallback).to_int64(),
    (a.fast_zero + b.fast_zero).to_int64(), (a.zero_delta + b.zero_delta).to_int64(), a.zero_delta_us + b.zero_delta_us,
    (a.summary_count + b.summary_count).to_int64(), a.summary_us + b.summary_us,
    left_range + right_range, left_delta + right_delta,
  ]
  let output : Array[String] = []
  for value in counters { output.push(value.to_string()) }
  output.join(" ")
}
"""

SCAN_STATS = """
struct WaveScans {
  mut range : Int64
  mut delta : Int64
}

pub fn SyncStore::wave_scans(self : SyncStore) -> (Int64, Int64) {
  (self.wave_scans.range, self.wave_scans.delta)
}
"""

METRIC_FIELDS = (
    "prepared", "fallback", "fast_zero", "zero_delta", "zero_delta_us",
    "summary_count", "summary_us", "range_scanned", "delta_scanned",
)


def replace(text, old, new, count=1):
    if text.count(old) != count:
        raise ValueError(f"benchmark hook changed: {old!r}")
    return text.replace(old, new)


def instrument(packages, prefix):
    baseline = bool(prefix)
    seep = packages / f"{prefix}seep" / "src"
    crdt = packages / f"{prefix}dstate_sync" / "src"

    path = seep / "engine.pion"
    text = path.read_text()
    text = replace(text, "pub struct SeepEngine {", "pub struct SeepEngine {\n  priv wave_stats : WaveStats")
    text = replace(text, "SeepEngine::{", "SeepEngine::{ wave_stats: WaveStats::new(),")
    text = replace(text, "  let summary = state_summary", "  let start = clock_monotonic_us()\n  let summary = state_summary")
    text = replace(text, "  self.summary_cache = Some(summary)", """  self.wave_stats.summary_count = self.wave_stats.summary_count + 1
  self.wave_stats.summary_us = self.wave_stats.summary_us + clock_monotonic_us() - start
  self.summary_cache = Some(summary)""")
    path.write_text(text)

    path = seep / "sync.pion"
    text = path.read_text()
    start = text.index("fn SeepEngine::stage(")
    end = text.index("fn SeepEngine::finish_unchanged_delta(", start)
    body = text[start:end]
    body = replace(body, "  let token = self.allocate_id()?", "  let started = clock_monotonic_us()\n  let token = self.allocate_id()?")
    body = re.sub(r"(?m)^(\s*)return self.finish_unchanged_delta", r"\1self.track_zero_delta(started)\n\1return self.finish_unchanged_delta", body)
    body = body.replace("self.track_zero_delta(started)",
                        "self.wave_stats.fast_zero = self.wave_stats.fast_zero + 1\n      self.track_zero_delta(started)", 1)
    if baseline:
        marker = "    if append is Some(prepared) {"
        body = replace(body, marker, marker + "\n      self.wave_stats.prepared = self.wave_stats.prepared + 1", 2)
        body = replace(body, "  let new_store = self.store.clone()", "  self.wave_stats.fallback = self.wave_stats.fallback + 1\n  let new_store = self.store.clone()")
    else:
        body, matches = re.subn(r"(?m)^(\s*)guard self.store.prepare_(batch|range_delta)_checked", r"\1self.wave_stats.prepared = self.wave_stats.prepared + 1\n\1guard self.store.prepare_\2_checked", body)
        if matches != 4:
            raise ValueError("stage benchmark requires all four batch paths")
    path.write_text(text[:start] + body + text[end:])

    for path in (crdt / "crdt.pion", crdt / "reconcile.pion"):
        text = path.read_text().replace("SyncStore::{", "SyncStore::{ wave_scans: WaveScans::{ range: 0L, delta: 0L },")
        if path.name == "crdt.pion":
            text = replace(text, "pub struct SyncStore {", "pub struct SyncStore {\n  wave_scans : WaveScans")
            if baseline:
                text = replace(text, "WaveScans::{ range: 0L, delta: 0L }, entries, ctx: self.ctx.clone()",
                               "self.wave_scans, entries, ctx: self.ctx.clone()")
            text += SCAN_STATS
        else:
            delta = text.index("  for k in keys {", text.index("fn extract_delta_for_keys(" if not baseline else "pub fn extract_delta_ctx("))
            text = text[:delta] + "  store.wave_scans.delta = store.wave_scans.delta + keys.length().to_int64()\n" + text[delta:]
            range_ = text.index("  for key in ", text.index("fn extract_range_for_keys(" if not baseline else "pub fn extract_range_delta("))
            count = "store.entity_count()" if baseline else "keys.length()"
            text = text[:range_] + f"  store.wave_scans.range = store.wave_scans.range + {count}.to_int64()\n" + text[range_:]
        path.write_text(text)


def prepare(directory, baseline, metrics):
    packages = directory / "packages"
    packages.mkdir()
    current = REPO / "packages"
    for dependency in current.iterdir():
        if dependency.name not in PACKAGES:
            (packages / dependency.name).symlink_to(dependency, target_is_directory=True)

    paths = [f"packages/{name}/{part}" for name in PACKAGES for part in ("src", "pion.toml")]
    archive = subprocess.check_output(["git", "-C", str(REPO), "archive", baseline, *paths])
    snapshot = directory / "original"
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(snapshot, filter="data")

    for prefix, source in (("baseline_", snapshot / "packages"), ("", current)):
        for name in PACKAGES:
            target = packages / (prefix + name)
            target.mkdir()
            shutil.copytree(source / name / "src", target / "src")
            if name == "seep":
                driver = (HERE / "driver.pion").read_text()
                driver += METRICS if metrics else "\nfn wave_metrics(_left : SeepEngine, _right : SeepEngine) -> String { \"\" }\n"
                (target / "src" / "wave_driver.pion").write_text(driver)
            manifest = (source / name / "pion.toml").read_text().split("[dev-dependencies]", 1)[0]
            if prefix:
                manifest = manifest.replace(f'name = "{name}"', f'name = "{prefix}{name}"')
                manifest = manifest.replace('dstate_sync = { path = "../dstate_sync" }', 'baseline_dstate_sync = { path = "../baseline_dstate_sync" }')
                for path in (target / "src").glob("*.pion"):
                    text = path.read_text().replace('import "dstate_sync"', 'import "baseline_dstate_sync"')
                    path.write_text(re.sub(r"\bdstate_sync::", "baseline_dstate_sync::", text))
            (target / "pion.toml").write_text(manifest)
        if metrics:
            instrument(packages, prefix)

    (directory / "pion.toml").write_text('''[package]
name = "seep_sync_waves"
version = "0.1.0"

[dependencies]
baseline_seep = { path = "packages/baseline_seep" }
seep = { path = "packages/seep" }
''')
    (directory / "main.pion").write_text(MAIN)


def sample(binary, name, size, mode):
    with tempfile.TemporaryFile() as stdout:
        child = subprocess.Popen([binary, name, str(size), mode], stdout=stdout)
        _, status, usage = os.wait4(child.pid, 0)
        child.returncode = os.waitstatus_to_exitcode(status)
        if child.returncode:
            raise subprocess.CalledProcessError(child.returncode, child.args)
        stdout.seek(0)
        return stdout.read().split(), usage


def measure(binary, rounds, metrics):
    samples = []
    checksums = {}
    for round_ in range(rounds):
        for size in SIZES:
            order = VARIANTS if round_ % 2 == 0 else VARIANTS[::-1]
            for mode in order:
                values, usage = sample(binary, mode, size, "metrics" if metrics else "timing")
                checksum = hashlib.sha256(values[0]).hexdigest()
                if checksums.setdefault(size, checksum) != checksum:
                    raise ValueError(f"state summary differs at {size} groups")
                row = dict(round=round_, groups=size, variant=mode, output_sha256=checksum,
                           elapsed_us=int(values[-1]), cpu_us=round((usage.ru_utime + usage.ru_stime) * 1000000),
                           peak_rss_kb=usage.ru_maxrss // (1024 if os.uname().sysname == "Darwin" else 1))
                if metrics:
                    row.update(zip(METRIC_FIELDS, map(int, values[1:-1]), strict=True))
                    if mode == "indexed" and not 0 < row["fast_zero"] == row["zero_delta"]:
                        raise ValueError(f"retired context did not use the fast path: {row}")
                samples.append(row)
                print(json.dumps(row), flush=True)
    return samples


def summarize(samples):
    table = {}
    for name in VARIANTS:
        rows = {}
        for size in SIZES:
            values = [row for row in samples if row["variant"] == name and row["groups"] == size]
            times = sorted(row["elapsed_us"] for row in values)
            rows[size] = dict(min_us=times[0], p95_us=times[math.ceil(len(times) * 0.95) - 1],
                              median_us=statistics.median(times), peak_rss_kb=max(row["peak_rss_kb"] for row in values))
        table[name] = dict(sizes=rows, growth_2000_to_4000=rows[4000]["median_us"] / rows[2000]["median_us"])
    print(json.dumps(table, indent=2), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", default=BASELINE)
    parser.add_argument("--rounds", type=int, default=5)
    parser.add_argument("--metrics", action="store_true")
    args = parser.parse_args()
    if args.rounds < 1:
        parser.error("--rounds must be positive")
    pionc = os.environ.get("PIONC", "pionc")
    with tempfile.TemporaryDirectory(prefix="seep-waves-") as scratch:
        directory = Path(scratch)
        prepare(directory, args.baseline, args.metrics)
        binary = directory / "waves"
        subprocess.run([pionc, "build", "--release", "-o", binary, directory], check=True)
        print(f"Executable SHA-256 {hashlib.sha256(binary.read_bytes()).hexdigest()}", flush=True)
        if args.metrics:
            measure(binary, 1, True)
        else:
            measure(binary, 1, False)  # warmup
            print("Measured rounds", flush=True)
            summarize(measure(binary, args.rounds, False))


if __name__ == "__main__":
    main()
