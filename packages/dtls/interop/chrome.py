#!/usr/bin/env python3
"""A real WebRTC handshake between a headless Chrome and packages/dtls, in both `setup` roles.

  python3 -B interop/chrome.py <dtls_interop binary> <directory with ec.crt.der and ec.key.der>
                               [--hello FILE] [--chrome PATH]

Chrome offers audio and a data channel. This script answers as an ICE-lite peer on loopback: it
answers STUN itself and passes DTLS between Chrome and the Pion endpoint, which checks the
fingerprint of Chrome's offer while Chrome checks ours. `OUT_DIR=dir sh interop/run.sh` makes both arguments.
`--hello` saves the datagrams of Chrome's ClientHello as hex lines.
"""
import argparse
import binascii
import hashlib
import hmac
import http.server
import json
import os
import select
import socket
import struct
import subprocess
import tempfile
import threading

SRTP = {"SRTP_AEAD_AES_128_GCM": "SRTP 7", "SRTP_AES128_CM_SHA1_80": "SRTP 1", "SRTP_AES128_CM_HMAC_SHA1_80": "SRTP 1"}
PWD = b"interop-password-0123456789"
PAGE = """<!doctype html><script>
(async () => {
  const setup = new URLSearchParams(location.search).get("setup");
  const pc = new RTCPeerConnection({bundlePolicy: "max-bundle"});
  pc.addTransceiver("audio");
  pc.createDataChannel("interop");
  await pc.setLocalDescription(await pc.createOffer());
  const answer = await (await fetch("/offer?" + setup, {method: "POST", body: pc.localDescription.sdp})).text();
  await pc.setRemoteDescription({type: "answer", sdp: answer});
  let last = {};
  for (let i = 0; i < 60; i++) {
    (await pc.getStats()).forEach(s => { if (s.type === "transport") last = s; });
    if (last.dtlsState === "connected" || last.dtlsState === "failed") break;
    await new Promise(r => setTimeout(r, 100));
  }
  await fetch("/done", {method: "POST", body: JSON.stringify(last)});
})().catch(e => fetch("/done", {method: "POST", body: JSON.stringify({error: String(e)})}));
</script>"""


def attribute(kind, value):
    return struct.pack("!HH", kind, len(value)) + value + bytes(-len(value) % 4)


def stun_answer(request, peer):
    """Binding success response with XOR-MAPPED-ADDRESS, MESSAGE-INTEGRITY and FINGERPRINT."""
    xored = bytes(a ^ b for a, b in zip(socket.inet_aton(peer[0]), b"\x21\x12\xa4\x42"))
    body = attribute(0x0020, struct.pack("!BBH", 0, 1, peer[1] ^ 0x2112) + xored)
    head = lambda n: struct.pack("!HH", 0x0101, n) + request[4:20]
    body += attribute(0x0008, hmac.new(PWD, head(len(body) + 24) + body, hashlib.sha1).digest())
    crc = binascii.crc32(head(len(body) + 8) + body) ^ 0x5354554E
    return head(len(body) + 8) + body + attribute(0x8028, struct.pack("!I", crc))


def value(sdp, name):
    return next(l.split(":", 1)[1] for l in sdp.splitlines() if l.startswith("a=" + name + ":"))


def answer(sdp, port, fingerprint, setup):
    mids = [l.split(":", 1)[1] for l in sdp.splitlines() if l.startswith("a=mid:")]
    out = ["v=0", "o=- 1 1 IN IP4 127.0.0.1", "s=-", "t=0 0", "a=group:BUNDLE " + " ".join(mids), "a=ice-lite"]
    transport = ["c=IN IP4 127.0.0.1", "a=ice-ufrag:interop", "a=ice-pwd:" + PWD.decode(),
                 "a=fingerprint:" + fingerprint, "a=setup:" + setup,
                 "a=candidate:1 1 udp 2130706431 127.0.0.1 %d typ host" % port]
    out += ["m=audio %d UDP/TLS/RTP/SAVPF 111" % port, *transport, "a=mid:" + mids[0], "a=recvonly", "a=rtcp-mux", "a=rtpmap:111 opus/48000/2"]
    out += ["m=application %d UDP/DTLS/SCTP webrtc-datachannel" % port, *transport, "a=mid:" + mids[1], "a=sctp-port:5000"]
    return "\r\n".join(out) + "\r\n"


class Session:
    def __init__(self, args, setup):
        self.args, self.setup = args, setup
        self.front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        for s in (self.front, self.back):
            s.bind(("127.0.0.1", 0))
        self.chrome = None
        self.from_chrome = []
        self.pion = None
        self.done = threading.Event()
        self.stats = {}

    def offer(self, sdp):
        with open(os.path.join(self.args.certs, "ec.crt.der"), "rb") as f:
            digest = hashlib.sha256(f.read()).hexdigest().upper()
        own = "sha-256 " + ":".join(digest[i:i + 2] for i in range(0, 64, 2))
        if self.setup == "passive":
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
                s.bind(("127.0.0.1", 0))
                port = s.getsockname()[1]
            self.to_pion = ("127.0.0.1", port)
        else:
            port = self.back.getsockname()[1]
            self.to_pion = None
        self.pion = subprocess.Popen(
            [self.args.pion, "server" if self.setup == "passive" else "client", str(port), "ms=6000", "stay=1",
             "cert=" + os.path.join(self.args.certs, "ec.crt.der"), "key=" + os.path.join(self.args.certs, "ec.key.der"),
             "peer=" + value(sdp, "fingerprint")], stdout=subprocess.PIPE)
        threading.Thread(target=self.relay, daemon=True).start()
        return answer(sdp, self.front.getsockname()[1], own, self.setup)

    def relay(self):
        waiting = []
        while True:
            for s in select.select([self.front, self.back], [], [])[0]:
                data, peer = s.recvfrom(65536)
                if s is self.back:
                    self.to_pion = peer
                    waiting.append(data)
                elif data[0] < 4:
                    if data[:2] == b"\x00\x01":
                        self.front.sendto(stun_answer(data, peer), peer)
                        self.chrome = peer
                elif 20 <= data[0] <= 63:
                    self.from_chrome.append(data)
                    self.back.sendto(data, self.to_pion)
                while waiting and self.chrome:
                    self.front.sendto(waiting.pop(0), self.chrome)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("pion")
    p.add_argument("certs")
    p.add_argument("--hello")
    p.add_argument("--chrome", default="google-chrome")
    args = p.parse_args()
    print(subprocess.run([args.chrome, "--version"], capture_output=True, text=True).stdout.strip())
    failed = 0
    for setup in ("passive", "active"):
        session = Session(args, setup)

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *_):
                pass

            def reply(self, body, kind="text/plain"):
                self.send_response(200)
                self.send_header("Content-Type", kind)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def do_GET(self):
                self.reply(PAGE.encode(), "text/html")

            def do_POST(self):
                body = self.rfile.read(int(self.headers["Content-Length"])).decode()
                if self.path.startswith("/offer"):
                    self.reply(session.offer(body).encode())
                else:
                    session.stats = json.loads(body)
                    self.reply(b"")
                    session.done.set()

        web = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        threading.Thread(target=web.serve_forever, daemon=True).start()
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
            chrome = subprocess.Popen(
                [args.chrome, "--headless=new", "--no-sandbox", "--no-first-run", "--disable-gpu",
                 "--allow-loopback-in-peer-connection", "--disable-features=WebRtcHideLocalIpsWithMdns",
                 "--user-data-dir=" + profile, "http://127.0.0.1:%d/?setup=%s" % (web.server_port, setup)],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            session.done.wait(30)
            ours = session.pion.communicate()[0].decode("latin-1") if session.pion else ""
            chrome.terminate()
            chrome.wait()
        stats = {k: session.stats.get(k) for k in ("dtlsState", "tlsVersion", "dtlsCipher", "srtpCipher", "dtlsRole", "error") if session.stats.get(k)}
        hello = [d for d in session.from_chrome if d[0] == 22 and d[13] == 1]
        ok = stats.get("dtlsState") == "connected" and stats.get("tlsVersion") == "FEFD" and SRTP.get(stats.get("srtpCipher")) in ours.splitlines()
        failed += not ok
        print("%s setup:%s Chrome %s" % ("ok  " if ok else "FAIL", setup, json.dumps(stats)))
        if hello:
            total = int.from_bytes(hello[0][14:17], "big")
            print("     Chrome's ClientHello: %d bytes in datagrams of %s" % (total, [len(d) for d in hello]))
            if args.hello:
                with open(args.hello, "w") as f:
                    f.writelines(d.hex() + "\n" for d in hello)
        print("     Pion: " + "; ".join(l for l in ours.splitlines() if l.startswith(("SUITE", "PEER", "SRTP", "FAILED", "CLOSED"))))
        web.shutdown()
    return failed


if __name__ == "__main__":
    raise SystemExit(main())
