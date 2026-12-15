"""Regression tests for corpus/fetch.py mirror resolution, auth isolation, and hash verification."""
import hashlib
import http.client
import http.server
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest
import urllib.response

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import support  # noqa: E402

CORPUS_DIR = os.path.join(support.BENCH, "corpus")
sys.path.insert(0, CORPUS_DIR)
import fetch  # noqa: E402


class _FakeHTTPSHandler(fetch.urllib.request.HTTPSHandler):
    """In-memory HTTPS transport simulating same-origin, cross-origin, and downgrade redirects."""

    def __init__(self, routes):
        super().__init__()
        self.routes = routes
        self.seen = []

    def https_open(self, req):
        auth = req.get_header("Authorization")
        self.seen.append((req.full_url, auth))
        status, hdrs_dict, body = self.routes[req.full_url]
        hdrs = http.client.HTTPMessage()
        for k, v in hdrs_dict.items():
            hdrs[k] = v
        resp = urllib.response.addinfourl(io.BytesIO(body), hdrs, req.full_url, code=status)
        resp.msg = "Redirect" if 300 <= status < 400 else "OK"
        return resp


class _FakeHTTPHandler(fetch.urllib.request.HTTPHandler):
    """Records whether any plain-HTTP request ever happens after HTTPS->HTTP downgrade guard."""

    def __init__(self, body):
        super().__init__()
        self.body = body
        self.seen = []

    def http_open(self, req):
        self.seen.append((req.full_url, req.get_header("Authorization")))
        return urllib.response.addinfourl(io.BytesIO(self.body), {}, req.full_url, code=200)


class FetchCorpus(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="folio-fetch-test-")
        self.addCleanup(shutil.rmtree, self.tmp, True)

    def test_mirror_token_precedence_and_https_origin_scoping(self):
        old_env = {k: os.environ.get(k) for k in ("FOLIO_CORPUS_TOKEN", "GITHUB_TOKEN", "GH_TOKEN")}
        try:
            os.environ["FOLIO_CORPUS_TOKEN"] = "tok-folio"
            os.environ["GITHUB_TOKEN"] = "tok-gh"
            self.assertEqual(fetch.mirror_token("https://example.com/bucket"), "tok-folio")
            # Plain http:// mirror must never receive FOLIO_CORPUS_TOKEN or GitHub fallback tokens.
            self.assertEqual(fetch.mirror_token("http://example.com/bucket"), "")
            self.assertEqual(fetch.mirror_token("http://raw.githubusercontent.com/example-org/fixture-mirror/main"), "")
            self.assertEqual(fetch.mirror_token("ftp://raw.githubusercontent.com/example-org/fixture-mirror/main"), "")
            del os.environ["FOLIO_CORPUS_TOKEN"]
            self.assertEqual(fetch.mirror_token("https://example.com/bucket"), "")
            self.assertEqual(fetch.mirror_token("https://raw.githubusercontent.com/example-org/fixture-mirror/main"), "tok-gh")
        finally:
            for k, v in old_env.items():
                if v is None:
                    os.environ.pop(k, None)
                else:
                    os.environ[k] = v

    def test_direct_http_download_refuses_authorization(self):
        payload = b"%PDF-1.4\n%test\n"
        sha = hashlib.sha256(payload).hexdigest()
        entry = {"sha256": sha, "bytes": len(payload)}
        http_handler = _FakeHTTPHandler(payload)
        dest = os.path.join(self.tmp, "out.pdf")
        err = fetch.download(
            "http://mirror.example/sha256/" + sha,
            dest,
            entry,
            headers={"Authorization": "Bearer secret-token"},
            extra_handlers=(http_handler,),
        )
        self.assertIsNotNone(err)
        self.assertIn("non-HTTPS", err)
        self.assertEqual(http_handler.seen, [])
        self.assertFalse(os.path.exists(dest))

    def test_https_redirect_same_origin_keeps_cross_origin_strips_downgrade_refuses(self):
        payload = b"%PDF-1.4\n%redirect-test\n"
        sha = hashlib.sha256(payload).hexdigest()
        entry = {"sha256": sha, "bytes": len(payload)}
        auth_headers = {"Authorization": "Bearer top-secret"}

        # 1. Same-origin HTTPS redirect (same scheme, host, default port 443) keeps Authorization.
        same_routes = {
            f"https://raw.githubusercontent.com/mirror/sha256/{sha}": (
                302,
                {"Location": f"https://raw.githubusercontent.com:443/v2/sha256/{sha}"},
                b"",
            ),
            f"https://raw.githubusercontent.com:443/v2/sha256/{sha}": (200, {}, payload),
        }
        h_same = _FakeHTTPSHandler(same_routes)
        dest1 = os.path.join(self.tmp, "same.pdf")
        err1 = fetch.download(
            f"https://raw.githubusercontent.com/mirror/sha256/{sha}",
            dest1,
            entry,
            headers=auth_headers,
            extra_handlers=(h_same,),
        )
        self.assertIsNone(err1, err1)
        self.assertEqual(
            h_same.seen,
            [
                (f"https://raw.githubusercontent.com/mirror/sha256/{sha}", "Bearer top-secret"),
                (f"https://raw.githubusercontent.com:443/v2/sha256/{sha}", "Bearer top-secret"),
            ],
        )

        # 2. Cross-origin HTTPS redirect (different host or port) strips Authorization completely.
        cross_routes = {
            f"https://github.com/example-org/fixture-mirror/raw/main/sha256/{sha}": (
                302,
                {"Location": f"https://objects.githubusercontent.com/blob/{sha}"},
                b"",
            ),
            f"https://objects.githubusercontent.com/blob/{sha}": (200, {}, payload),
        }
        h_cross = _FakeHTTPSHandler(cross_routes)
        dest2 = os.path.join(self.tmp, "cross.pdf")
        err2 = fetch.download(
            f"https://github.com/example-org/fixture-mirror/raw/main/sha256/{sha}",
            dest2,
            entry,
            headers=auth_headers,
            extra_handlers=(h_cross,),
        )
        self.assertIsNone(err2, err2)
        self.assertEqual(
            h_cross.seen,
            [
                (f"https://github.com/example-org/fixture-mirror/raw/main/sha256/{sha}", "Bearer top-secret"),
                (f"https://objects.githubusercontent.com/blob/{sha}", None),
            ],
        )

        # 3. Authenticated HTTPS -> HTTP downgrade redirect is aborted before any HTTP request is made.
        downgrade_routes = {
            f"https://mirror.example/sha256/{sha}": (
                302,
                {"Location": f"http://mirror.example/sha256/{sha}"},
                b"",
            ),
        }
        h_https = _FakeHTTPSHandler(downgrade_routes)
        h_http = _FakeHTTPHandler(payload)
        dest3 = os.path.join(self.tmp, "downgrade.pdf")
        err3 = fetch.download(
            f"https://mirror.example/sha256/{sha}",
            dest3,
            entry,
            headers=auth_headers,
            extra_handlers=(h_https, h_http),
        )
        self.assertIsNotNone(err3)
        self.assertIn("non-HTTPS redirect", err3)
        self.assertEqual(h_http.seen, [])
        self.assertFalse(os.path.exists(dest3))

    def test_http_mirror_never_receives_token_and_hash_failure_cleans_up(self):
        payload = b"%PDF-1.4\n%test\n"
        sha = hashlib.sha256(payload).hexdigest()
        seen = []

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):  # noqa: N802
                seen.append((self.path, self.headers.get("Authorization")))
                if self.path in (f"/mirror/sha256/{sha}", "/upstream/sample.pdf"):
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

        # Plain http:// mirror with FOLIO_CORPUS_TOKEN must NOT receive Authorization.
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
        self.assertEqual(seen[-1], (f"/mirror/sha256/{sha}", None))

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

        # Corrupt/missing mirror payload with --mirror-only must fail and leave no file.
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
