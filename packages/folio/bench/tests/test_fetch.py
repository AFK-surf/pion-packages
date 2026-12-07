"""Regression tests for corpus/fetch.py mirror resolution, auth isolation, and hash verification."""
import hashlib
import http.server
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

CORPUS_DIR = os.path.join(support.BENCH, "corpus")
sys.path.insert(0, CORPUS_DIR)
import fetch  # noqa: E402


class FetchCorpus(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-fetch-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def test_mirror_token_precedence_and_host_scoping(self):
        old_env = {k: os.environ.get(k) for k in ("FOLIO_CORPUS_TOKEN", "GITHUB_TOKEN", "GH_TOKEN")}
        try:
            os.environ["FOLIO_CORPUS_TOKEN"] = "tok-folio"
            os.environ["GITHUB_TOKEN"] = "tok-gh"
            self.assertEqual(fetch.mirror_token("https://example.com/bucket"), "tok-folio")
            del os.environ["FOLIO_CORPUS_TOKEN"]
            self.assertEqual(fetch.mirror_token("https://example.com/bucket"), "")
            self.assertEqual(fetch.mirror_token("https://raw.githubusercontent.com/AFK-surf/folio-corpus/main"), "tok-gh")
        finally:
            for k, v in old_env.items():
                if v is None:
                    os.environ.pop(k, None)
                else:
                    os.environ[k] = v

    def test_mirror_only_and_auth_header_isolation(self):
        payload = b"%PDF-1.4\n%test\n"
        sha = hashlib.sha256(payload).hexdigest()
        seen = []

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):  # noqa: N802
                seen.append((self.path, self.headers.get("Authorization")))
                if self.path == f"/mirror/sha256/{sha}":
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(payload)
                elif self.path == "/upstream/sample.pdf":
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(payload)
                else:
                    self.send_response(404)
                    self.end_headers()

            def log_message(self, fmt, *args):
                return

        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(server.shutdown)
        self.addCleanup(server.server_close)
        port = server.server_address[1]

        manifest = os.path.join(self.tmp, "manifest.json")
        with open(manifest, "w", encoding="utf-8") as handle:
            json.dump({
                "entries": [{
                    "id": "sample",
                    "bucket": "vector",
                    "source": {"kind": "upstream-repo", "url": f"http://127.0.0.1:{port}/upstream/sample.pdf"},
                    "sha256": sha,
                    "bytes": len(payload),
                    "pages": {"first": 0, "last": 0},
                }],
            }, handle)

        cache1 = os.path.join(self.tmp, "cache1")
        env = dict(os.environ, FOLIO_CORPUS_TOKEN="secret-mirror-token")
        proc = subprocess.run(
            [sys.executable, os.path.join(CORPUS_DIR, "fetch.py"),
             "--manifest", manifest, "--cache", cache1,
             "--mirror", f"http://127.0.0.1:{port}/mirror", "--mirror-only"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
        self.assertIn("ok=0 fetched=1 failed=0 of 1", proc.stdout)
        self.assertEqual(seen[-1], (f"/mirror/sha256/{sha}", "Bearer secret-mirror-token"))

        # Without mirror, upstream fallback must not receive FOLIO_CORPUS_TOKEN.
        seen.clear()
        cache2 = os.path.join(self.tmp, "cache2")
        proc = subprocess.run(
            [sys.executable, os.path.join(CORPUS_DIR, "fetch.py"),
             "--manifest", manifest, "--cache", cache2],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env,
        )
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
        self.assertEqual(seen[-1], ("/upstream/sample.pdf", None))

        # Corrupt mirror payload with --mirror-only must fail and leave no file.
        cache3 = os.path.join(self.tmp, "cache3")
        proc = subprocess.run(
            [sys.executable, os.path.join(CORPUS_DIR, "fetch.py"),
             "--manifest", manifest, "--cache", cache3,
             "--mirror", f"http://127.0.0.1:{port}/bad-mirror", "--mirror-only"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env,
        )
        self.assertEqual(proc.returncode, 1)
        self.assertFalse(os.path.exists(os.path.join(cache3, "sha256", sha)))


if __name__ == "__main__":
    unittest.main()
