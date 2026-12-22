#!/usr/bin/env python3
"""Handshakes between packages/dtls and OpenSSL in both directions (see run.sh).

Every positive case checks, on both sides: the handshake completes, one line of application data
arrives, `use_srtp` agrees and the 60 bytes of EXTRACTOR-dtls_srtp keying material are identical.
"""
import json
import os
import random
import re
import socket
import subprocess
import sys
import threading
import time

PION, OUT = sys.argv[1], sys.argv[2]
OPENSSL = os.environ.get("OPENSSL", "openssl")
PROFILES = {"0": None, "1": "SRTP_AES128_CM_SHA1_80", "7": "SRTP_AEAD_AES_128_GCM"}
OFFER = "SRTP_AEAD_AES_128_GCM:SRTP_AES128_CM_SHA1_80"


def openssl(*args):
    return subprocess.run([OPENSSL, *args], check=True, capture_output=True).stdout


def make_certificates():
    for name, alg in (("ec", ["EC", "-pkeyopt", "ec_paramgen_curve:P-256"]),
                      ("p384", ["EC", "-pkeyopt", "ec_paramgen_curve:P-384"]),
                      ("ed", ["ED25519"]), ("rsa", ["RSA", "-pkeyopt", "rsa_keygen_bits:2048"])):
        key, crt = path(name + ".key"), path(name + ".crt")
        openssl("genpkey", "-algorithm", *alg, "-out", key)
        openssl("req", "-x509", "-key", key, "-subj", "/CN=interop", "-days", "2", "-out", crt)
        openssl("pkcs8", "-topk8", "-nocrypt", "-in", key, "-outform", "DER", "-out", path(name + ".key.der"))
        openssl("x509", "-in", crt, "-outform", "DER", "-out", path(name + ".crt.der"))


def path(name):
    return os.path.join(OUT, name)


def fingerprint(name):
    text = openssl("x509", "-in", path(name + ".crt"), "-noout", "-fingerprint", "-sha256").decode()
    return "sha-256 " + text.strip().split("=", 1)[1]


def free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class Relay(threading.Thread):
    """Forwards datagrams to `target`, dropping, duplicating and swapping handshake traffic. Application
    data passes: nobody retransmits it."""

    def __init__(self, target, seed):
        super().__init__(daemon=True)
        self.rng = random.Random(seed)
        self.target = ("127.0.0.1", target)
        self.front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.front.bind(("127.0.0.1", 0))
        self.port = self.front.getsockname()[1]
        self.back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.back.bind(("127.0.0.1", 0))
        self.client = None
        self.seen = self.dropped = self.largest = 0
        self.held = {}

    def forward(self, up, data):
        self.seen += 1
        self.largest = max(self.largest, len(data))
        send = (lambda d: self.back.sendto(d, self.target)) if up else (lambda d: self.front.sendto(d, self.client))
        roll = self.rng.random() if data[0] != 23 else 1.0
        if roll < 0.25:
            self.dropped += 1
            return
        if roll < 0.35 and up not in self.held:
            self.held[up] = data
            return
        send(data)
        if roll < 0.45:
            send(data)
        if up in self.held:
            send(self.held.pop(up))

    def run(self):
        import select
        while True:
            for s in select.select([self.front, self.back], [], [])[0]:
                try:
                    data, peer = s.recvfrom(65536)
                    if s is self.front:
                        self.client = peer
                    self.forward(s is self.front, data)
                except OSError:
                    pass


def wait_for_udp(port):
    """Until something is bound to `port` (Linux and macOS)."""
    for _ in range(200):
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            try:
                s.bind(("127.0.0.1", port))
            except OSError:
                return
        time.sleep(0.02)
    raise SystemExit("server did not bind")


def run_case(case):
    pion_is_client = case["pion"] == "client"
    cert, peer = case.get("pion_cert", "ec"), case.get("peer_cert", "ec")
    port = free_port()
    relay = Relay(port, case["loss"]) if "loss" in case else None
    if relay:
        relay.start()
    to = relay.port if relay else port
    pion = [PION, case["pion"], str(to if pion_is_client else port), "cert=" + path(cert + ".crt.der"),
            "key=" + path(cert + ".key.der"), "peer=" + case.get("pin", fingerprint(peer)), *case.get("pion_args", [])]
    ossl = [OPENSSL]
    if pion_is_client:
        ossl += ["s_server", "-accept", "127.0.0.1:%d" % port, "-naccept", "1"]
    else:
        ossl += ["s_client", "-connect", "127.0.0.1:%d" % to]
    ossl += ["-dtls1_2", "-cert", path(peer + ".crt"), "-key", path(peer + ".key"), "-use_srtp", OFFER,
             "-keymatexport", "EXTRACTOR-dtls_srtp", "-keymatexportlen", "60", *case.get("openssl_args", [])]
    first, second = (ossl, pion) if pion_is_client else (pion, ossl)
    started = time.time()
    procs = []
    outputs = {}
    for argv in (first, second):
        p = subprocess.Popen(argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        procs.append(p)
        if argv is first:
            wait_for_udp(port)

    def collect(p, name):
        try:
            outputs[name] = p.stdout.read().decode("latin-1")
        except ValueError:
            outputs[name] = ""

    names = ("openssl", "pion") if pion_is_client else ("pion", "openssl")
    threads = [threading.Thread(target=collect, args=(p, n)) for p, n in zip(procs, names)]
    for t in threads:
        t.start()
    pion_proc = procs[names.index("pion")]
    ossl_proc = procs[names.index("openssl")]
    deadline = time.time() + 40
    # Input that s_server reads before the handshake is over makes it skip its connection report.
    time.sleep(case.get("linger", 0.3))
    if ossl_proc.poll() is None:
        ossl_proc.stdin.write(b"hello from openssl\n")
        ossl_proc.stdin.flush()
    if not pion_is_client and "fail" not in case:
        # OpenSSL's client closes when its input ends; give the data time to arrive first.
        time.sleep(0.5)
        ossl_proc.stdin.close()
    try:
        pion_proc.wait(max(1, deadline - time.time()))
    except subprocess.TimeoutExpired:
        pion_proc.kill()
    try:
        ossl_proc.wait(3)
    except subprocess.TimeoutExpired:
        ossl_proc.kill()
    for t in threads:
        t.join(5)
    return outputs.get("pion", ""), outputs.get("openssl", ""), time.time() - started, relay


def redact(text):
    """Logs outlive a run: keep exported keys and the master secret out of them."""
    return re.sub(r"(?m)^(KEYS |.*(?:Keying material|Master-Key|PSK): *)[0-9A-Fa-f]+", r"\1<redacted>", text)


def judge(case, ours, theirs):
    if "fail" in case:
        want_ours, want_theirs = case["fail"]
        problems = []
        if want_ours not in ours:
            problems.append("expected Pion output %r" % want_ours)
        if want_theirs not in theirs:
            problems.append("expected OpenSSL output %r" % want_theirs)
        return problems
    problems = []
    field = lambda pattern, text: (re.search(pattern, text, re.M) or [None, None])[1]
    keys, want_keys = field(r"^KEYS ([0-9a-f]+)$", ours), field(r"Keying material: ([0-9A-F]+)", theirs)
    if not keys or not want_keys or keys.upper() != want_keys:
        problems.append("keying material differs or is missing (%d / %d hex digits)" % (len(keys or ""), len(want_keys or "")))
    if "DATA hello from openssl" not in ours:
        problems.append("Pion received no data")
    if "hello from pion" not in theirs:
        problems.append("OpenSSL received no data")
    suite = "49199" if case.get("server_rsa") else "49195"
    if field(r"^SUITE (\d+)", ours) != suite:
        problems.append("cipher suite")
    if field(r"GROUP (\d+)", ours) != case.get("group", "29"):
        problems.append("group")
    srtp = field(r"^SRTP (\d+)$", ours)
    theirs_srtp = field(r"SRTP Extension negotiated, profile=(\S+)", theirs)
    if srtp != case.get("srtp", "7") or PROFILES.get(srtp, "?") != theirs_srtp:
        problems.append("SRTP profile %s / %s" % (srtp, theirs_srtp))
    if field(r"^PEER (.*)$", ours) != fingerprint(case.get("peer_cert", "ec")):
        problems.append("peer certificate")
    return problems


def cases():
    alpn = ",".join("protocol-%04d-%s" % (i, "x" * 40) for i in range(40))
    yield {"name": "Pion client, ECDSA server", "pion": "client"}
    yield {"name": "Pion client, ECDSA server that requires a client certificate", "pion": "client", "openssl_args": ["-Verify", "1"]}
    yield {"name": "Pion client with an RSA certificate, RSA server", "pion": "client", "pion_cert": "rsa", "peer_cert": "rsa", "server_rsa": 1, "openssl_args": ["-Verify", "1"]}
    yield {"name": "Pion client, stateless cookie", "pion": "client", "openssl_args": ["-listen"]}
    yield {"name": "Pion client, P-256 key exchange", "pion": "client", "group": "23", "openssl_args": ["-groups", "P-256"]}
    yield {"name": "Pion client, SRTP_AES128_CM_SHA1_80", "pion": "client", "srtp": "1", "pion_args": ["srtp=1"]}
    yield {"name": "Pion client, no use_srtp", "pion": "client", "srtp": "0", "pion_args": ["srtp=0"]}
    yield {"name": "Pion client, both sides fragment to 256 bytes", "pion": "client", "pion_args": ["mtu=256"], "openssl_args": ["-mtu", "256", "-Verify", "1"]}
    yield {"name": "Pion server, ECDSA", "pion": "server"}
    yield {"name": "Pion server with an RSA certificate, RSA client", "pion": "server", "pion_cert": "rsa", "peer_cert": "rsa", "server_rsa": 1}
    yield {"name": "Pion server, P-384 client certificate", "pion": "server", "peer_cert": "p384"}
    yield {"name": "Pion server, Ed25519 client certificate", "pion": "server", "peer_cert": "ed"}
    yield {"name": "Pion server, stateless cookie", "pion": "server", "pion_args": ["cookie=1"]}
    yield {"name": "Pion server, P-256 key exchange", "pion": "server", "group": "23", "openssl_args": ["-groups", "P-256"]}
    yield {"name": "Pion server, SRTP_AES128_CM_SHA1_80", "pion": "server", "srtp": "1", "pion_args": ["srtp=1"]}
    yield {"name": "Pion server, both sides fragment to 256 bytes", "pion": "server", "pion_args": ["mtu=256"], "openssl_args": ["-mtu", "256"]}
    yield {"name": "Pion server, 2 KB ClientHello in several datagrams", "pion": "server", "openssl_args": ["-mtu", "1200", "-alpn", alpn]}
    yield {"name": "Pion server, 2 KB ClientHello and cookie", "pion": "server", "pion_args": ["cookie=1"], "openssl_args": ["-mtu", "1200", "-alpn", alpn]}
    for seed in range(3):
        yield {"name": "Pion client, 25%% loss (seed %d)" % seed, "pion": "client", "loss": seed, "linger": 12, "pion_args": ["ms=60000"], "openssl_args": ["-Verify", "1", "-mtu", "600"]}
        yield {"name": "Pion server, 25%% loss (seed %d)" % seed, "pion": "server", "loss": 10 + seed, "linger": 12, "pion_args": ["ms=60000", "mtu=600", "cookie=1"]}
    other = "sha-256 " + ":".join(["AB"] * 32)
    yield {"name": "Pion client refuses another fingerprint", "pion": "client", "pin": other, "fail": ("FAILED peer certificate does not match", "alert bad certificate")}
    yield {"name": "Pion server refuses another fingerprint", "pion": "server", "pin": other, "fail": ("FAILED peer certificate does not match", "alert bad certificate")}
    # OpenSSL's own client is refused the same way: a P-384 certificate needs the P-384 group in the
    # offer, and s_server picks no cipher suite for an Ed25519 certificate over DTLS 1.2.
    for cert, name in (("p384", "P-384"), ("ed", "Ed25519")):
        yield {"name": "OpenSSL server cannot use its %s certificate" % name, "pion": "client", "peer_cert": cert, "fail": ("FAILED peer alert: handshake_failure", "no shared cipher")}
    yield {"name": "Pion server refuses a client without extended master secret", "pion": "server", "openssl_args": ["-no_ems"], "fail": ("FAILED handshake_failure: no extended master secret", "alert handshake failure")}


def main():
    version = openssl("version").decode().strip()
    print(version)
    make_certificates()
    results, failed = [], 0
    for case in cases():
        ours, theirs, seconds, relay = run_case(case)
        problems = judge(case, ours, theirs)
        extra = " (%d of %d datagrams lost)" % (relay.dropped, relay.seen) if relay else ""
        print("%s %s%s %.2fs" % ("FAIL" if problems else "ok  ", case["name"], extra, seconds), flush=True)
        if problems:
            failed += 1
            print("  " + "; ".join(problems) + "\n--- pion\n" + redact(ours)[-1500:] + "\n--- openssl\n" + redact(theirs)[-2500:])
        results.append({"name": case["name"], "ok": not problems})
    with open(path("result.json"), "w") as f:
        json.dump({"openssl": version, "cases": results}, f, indent=1)
    print("%d of %d cases passed" % (len(results) - failed, len(results)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
