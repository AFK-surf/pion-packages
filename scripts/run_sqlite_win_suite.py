"""Run a Windows SQLite test suite shard with dynamic chunk work-stealing."""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import secrets
import subprocess
import sys
import time
from typing import Any


def _sanitize_ascii_line(text: str, max_len: int = 180) -> str:
    cleaned = "".join(ch if 32 <= ord(ch) < 127 else "?" for ch in text)
    if len(cleaned) > max_len:
        return cleaned[: max_len - 3] + "..."
    return cleaned


def _format_test_name(entry: Any) -> str:
    if isinstance(entry, str):
        return entry
    if isinstance(entry, dict):
        return str(entry.get("name") or entry.get("id") or entry)
    return str(entry)


def parse_batch_tokens(raw_stdout: bytes, token: str) -> tuple[int, bool, str]:
    """Scan raw stdout for non-overlapping `<token>\\n` or `<token>\\r\\n` markers.

    Returns `(count, ended_with_tok, cleaned_stdout)`.
    """
    tok_lf = token.encode("ascii") + b"\n"
    tok_crlf = token.encode("ascii") + b"\r\n"
    pos = 0
    count = 0
    last_tok_end = -1
    parts: list[bytes] = []
    n = len(raw_stdout)
    while pos < n:
        idx_crlf = raw_stdout.find(tok_crlf, pos)
        idx_lf = raw_stdout.find(tok_lf, pos)
        if idx_crlf == -1 and idx_lf == -1:
            parts.append(raw_stdout[pos:])
            break
        if idx_crlf != -1 and (idx_lf == -1 or idx_crlf <= idx_lf):
            match_pos = idx_crlf
            match_end = idx_crlf + len(tok_crlf)
        else:
            match_pos = idx_lf
            match_end = idx_lf + len(tok_lf)
        parts.append(raw_stdout[pos:match_pos])
        count += 1
        last_tok_end = match_end
        pos = match_end
    ended_with_tok = count > 0 and last_tok_end == n
    cleaned = b"".join(parts).decode("utf-8", errors="replace").strip()
    return count, ended_with_tok, cleaned


def build_chunk_plan(
    total_tests: int,
    rem: int,
    mod: int,
    workers: int,
    chunk_size: int,
) -> tuple[list[int], list[list[int]], list[int]]:
    """Return `(indices, raw_chunks, submission_order)` for a shard."""
    if mod < 1 or not (0 <= rem < mod):
        raise ValueError(f"invalid shard rem={rem} mod={mod}")
    if workers < 1:
        raise ValueError(f"invalid workers={workers}")
    if chunk_size < 1:
        raise ValueError(f"invalid chunk_size={chunk_size}")
    if total_tests < 1:
        raise ValueError(f"invalid total_tests={total_tests}")

    indices = [i for i in range(total_tests) if i % mod == rem]
    raw_chunks = [indices[k : k + chunk_size] for k in range(0, len(indices), chunk_size)]
    order: list[int] = []
    lo, hi = 0, len(raw_chunks) - 1
    while lo < hi:
        order.append(hi)
        order.append(lo)
        lo += 1
        hi -= 1
    if lo == hi:
        order.append(lo)
    if sorted(order) != list(range(len(raw_chunks))):
        raise ValueError("submission order is not an exact permutation of chunk indices")
    return indices, raw_chunks, order


def run_suite(
    build_json_path: str,
    rem: int,
    mod: int,
    workers: int,
    chunk_size: int,
    build_s: str,
    top_slow: int = 8,
) -> int:
    if top_slow < 0:
        raise ValueError(f"invalid top_slow={top_slow}")

    with open(build_json_path, encoding="utf-8") as fh:
        doc = json.load(fh)
    if not isinstance(doc, dict) or doc.get("ok") is not True:
        raise ValueError(f"build json ok is not True: {doc!r}")
    binaries = doc.get("binaries")
    if not isinstance(binaries, list) or len(binaries) != 1:
        raise ValueError(f"expected exactly 1 binary in build json, got {binaries!r}")
    item = binaries[0]
    if not isinstance(item, dict):
        raise ValueError("malformed binary entry in build json")
    exe = item.get("binary")
    tests = item.get("tests")
    if not isinstance(exe, str) or not exe:
        raise ValueError("missing binary path in build json")
    if not isinstance(tests, list) or not tests:
        raise ValueError("empty or missing tests list in build json")

    env = os.environ.copy()
    extra_env = item.get("env", {})
    if not isinstance(extra_env, dict):
        raise ValueError("malformed env map in build json")
    env.update(extra_env)

    indices, raw_chunks, order = build_chunk_plan(len(tests), rem, mod, workers, chunk_size)

    def run_chunk(chunk_id: int, idxs: list[int]) -> dict[str, Any]:
        token = f"__PION_CHUNK_DONE_{secrets.token_hex(12)}__"
        expected_tokens = len(idxs) + 1
        t0 = time.monotonic()
        try:
            proc = subprocess.run(
                [exe, "-2", token] + [str(i) for i in idxs],
                env=env,
                capture_output=True,
                text=False,
            )
        except (OSError, subprocess.SubprocessError) as exc:
            elapsed_s = time.monotonic() - t0
            return {
                "chunk_id": chunk_id,
                "idxs": idxs,
                "rc": None,
                "ok": False,
                "error": str(exc),
                "tok_count": 0,
                "expected_tokens": expected_tokens,
                "ended_with_tok": False,
                "elapsed_s": elapsed_s,
                "stdout": "",
                "stderr": "",
            }
        elapsed_s = time.monotonic() - t0
        raw_out = proc.stdout or b""
        raw_err = proc.stderr or b""
        tok_count, ended_with_tok, cleaned_out = parse_batch_tokens(raw_out, token)
        cleaned_err = raw_err.decode("utf-8", errors="replace").strip()
        ok = proc.returncode == 0 and tok_count == expected_tokens and ended_with_tok
        return {
            "chunk_id": chunk_id,
            "idxs": idxs,
            "rc": proc.returncode,
            "ok": ok,
            "error": None,
            "tok_count": tok_count,
            "expected_tokens": expected_tokens,
            "ended_with_tok": ended_with_tok,
            "elapsed_s": elapsed_s,
            "stdout": cleaned_out,
            "stderr": cleaned_err,
        }

    results: list[dict[str, Any]] = []
    failed: list[dict[str, Any]] = []
    t_run0 = time.monotonic()
    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
        futures = [ex.submit(run_chunk, cid, raw_chunks[cid]) for cid in order]
        for fut in concurrent.futures.as_completed(futures):
            res = fut.result()
            results.append(res)
            if not res["ok"]:
                failed.append(res)
                if res["error"] is not None:
                    detail = f"rc=None error={res['error']}"
                elif res["rc"] != 0:
                    detail = f"rc={res['rc']}"
                else:
                    suspect = ""
                    if res["tok_count"] < len(res["idxs"]):
                        suspect = f" suspect_early_exit_index={res['idxs'][res['tok_count']]}"
                    detail = (
                        f"rc=0 incomplete completion tokens: "
                        f"got {res['tok_count']}/{res['expected_tokens']}, "
                        f"ended_with_tok={res['ended_with_tok']}{suspect}"
                    )
                lines = [
                    f"::error title=test chunk failed::suite {rem}/{mod} "
                    f"chunk={res['chunk_id']} indices={res['idxs']} {detail}"
                ]
                if res["stdout"]:
                    lines.append(f"[suite {rem}/{mod} chunk={res['chunk_id']} stdout]\n{res['stdout']}")
                if res["stderr"]:
                    lines.append(f"[suite {rem}/{mod} chunk={res['chunk_id']} stderr]\n{res['stderr']}")
                print("\n".join(lines), flush=True)
    run_s = time.monotonic() - t_run0

    executed = [idx for res in results for idx in res["idxs"]]
    if sorted(executed) != sorted(indices) or len(executed) != len(indices):
        raise ValueError("executed indices do not match expected shard indices exactly once")

    verified_ran = sum(len(res["idxs"]) for res in results if res["ok"])
    sum_s = sum(res["elapsed_s"] for res in results)
    print(
        f"windows-sqlite suite {rem}/{mod}: build_s={build_s}s run_s={run_s:.2f}s "
        f"workers={workers} chunk_size={chunk_size} chunks={len(raw_chunks)} "
        f"verified_ran={verified_ran} planned={len(indices)} total_pkg={len(tests)} "
        f"sum_chunk_s={sum_s:.2f}s failed_chunks={len(failed)}/{len(raw_chunks)}",
        flush=True,
    )

    if top_slow > 0 and results:
        slowest = sorted(results, key=lambda r: r["elapsed_s"], reverse=True)[:top_slow]
        print(f"windows-sqlite suite {rem}/{mod}: top {len(slowest)} slow chunks:", flush=True)
        for res in slowest:
            names = ",".join(_format_test_name(tests[i]) for i in res["idxs"])
            raw_line = (
                f"  chunk={res['chunk_id']} elapsed_s={res['elapsed_s']:.2f} "
                f"indices={res['idxs']} tests={names}"
            )
            print(_sanitize_ascii_line(raw_line, max_len=180), flush=True)

    return 1 if (failed or verified_ran != len(indices)) else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Run Windows SQLite test suite with dynamic work-stealing.")
    parser.add_argument("--build-json", required=True)
    parser.add_argument("--rem", type=int, required=True)
    parser.add_argument("--mod", type=int, required=True)
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--chunk-size", type=int, default=4)
    parser.add_argument("--build-s", required=True)
    parser.add_argument("--top-slow", type=int, default=8)
    args = parser.parse_args(argv)
    return run_suite(
        build_json_path=args.build_json,
        rem=args.rem,
        mod=args.mod,
        workers=args.workers,
        chunk_size=args.chunk_size,
        build_s=args.build_s,
        top_slow=args.top_slow,
    )


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
