"""Real QUIC v1 UDP interoperability between the Pion client and an aioquic server.

The Python process owns both localhost UDP sockets and runs the aioquic server on
its own event loop thread. The Pion child owns QUIC client state and supplies the
only protocol timer. The line protocol matches ../go/main.go, so the same Pion
driver (../pion) runs against both reference implementations.
"""

import argparse
import asyncio
import datetime
import hashlib
import os
import random
import select
import socket
import subprocess
import sys
import threading
import time

from aioquic.asyncio import QuicConnectionProtocol, serve
from aioquic.quic import crypto as quic_crypto
from aioquic.quic.configuration import QuicConfiguration
from aioquic.quic.events import (
    ConnectionTerminated,
    DatagramFrameReceived,
    StreamDataReceived,
)
from cryptography import x509
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ed25519
from cryptography.x509.oid import ExtendedKeyUsageOID, NameOID

ALPN = "pion-quic-test"
X25519 = 0x001D
X25519MLKEM768 = 0x11EC
DEADLINE_SECONDS = 60.0

# Count peer-initiated 1-RTT key updates observed by aioquic.
remote_key_updates = 0
_update_key = quic_crypto.CryptoPair._update_key


def _counting_update_key(self, trigger):
    global remote_key_updates
    if trigger == "remote_update":
        remote_key_updates += 1
    _update_key(self, trigger)


quic_crypto.CryptoPair._update_key = _counting_update_key


def new_certificate():
    key = ed25519.Ed25519PrivateKey.generate()
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "localhost")])
    now = datetime.datetime.now(datetime.timezone.utc)
    cert = (
        x509.CertificateBuilder()
        .subject_name(name)
        .issuer_name(name)
        .public_key(key.public_key())
        .serial_number(1)
        .not_valid_before(now - datetime.timedelta(hours=1))
        .not_valid_after(now + datetime.timedelta(hours=1))
        .add_extension(x509.SubjectAlternativeName([x509.DNSName("localhost")]), critical=False)
        .add_extension(
            x509.KeyUsage(True, False, False, False, False, False, False, False, False),
            critical=True,
        )
        .add_extension(x509.ExtendedKeyUsage([ExtendedKeyUsageOID.SERVER_AUTH]), critical=False)
        .sign(key, None)
    )
    der = cert.public_bytes(serialization.Encoding.DER)
    return cert, key, der


class EchoProtocol(QuicConnectionProtocol):
    """Echo bidirectional streams in place, client unidirectional streams on a
    server unidirectional stream, and DATAGRAM frames."""

    terminated = None

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.uni_replies = {}

    def quic_event_received(self, event):
        quic = self._quic
        if isinstance(event, StreamDataReceived):
            sid = event.stream_id
            if sid % 4 == 0:
                quic.send_stream_data(sid, event.data, end_stream=event.end_stream)
            elif sid % 4 == 2:
                reply = self.uni_replies.get(sid)
                if reply is None:
                    reply = quic.get_next_available_stream_id(is_unidirectional=True)
                    self.uni_replies[sid] = reply
                quic.send_stream_data(reply, event.data, end_stream=event.end_stream)
            self.transmit()
        elif isinstance(event, DatagramFrameReceived):
            quic.send_datagram_frame(event.data)
            self.transmit()
        elif isinstance(event, ConnectionTerminated):
            if EchoProtocol.terminated is None:
                EchoProtocol.terminated = event


class Server:
    def __init__(self, scenario, cert, key):
        config = QuicConfiguration(
            is_client=False,
            alpn_protocols=[ALPN],
            max_datagram_frame_size=65536,
            max_data=64 * 1024,
            max_stream_data=32 * 1024,
            idle_timeout=30.0,
        )
        config.certificate = cert
        config.private_key = key
        self.config = config
        self.retry = scenario["retry"]
        self.loop = asyncio.new_event_loop()
        self.ready = threading.Event()
        self.port = None
        self.thread = threading.Thread(target=self._run, daemon=True)
        self.thread.start()
        if not self.ready.wait(10):
            raise RuntimeError("aioquic server did not start")

    def _run(self):
        asyncio.set_event_loop(self.loop)

        async def start():
            self.server = await serve(
                "127.0.0.1",
                0,
                configuration=self.config,
                create_protocol=EchoProtocol,
                retry=self.retry,
            )
            self.port = self.server._transport.get_extra_info("sockname")[1]
            self.ready.set()

        self.loop.run_until_complete(start())
        self.loop.run_forever()

    def close(self):
        self.loop.call_soon_threadsafe(self.server.close)
        self.loop.call_soon_threadsafe(self.loop.stop)
        self.thread.join(5)


class Stream:
    def __init__(self, source_id, length):
        self.source_id = source_id
        self.length = length
        self.written = 0
        self.received = 0
        self.fin = False


class Driver:
    def __init__(self, pion, udp, loss):
        self.proc = subprocess.Popen(
            ["stdbuf", "-oL", pion],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
        )
        self.out_fd = self.proc.stdout.fileno()
        self.out_buf = b""
        self.udp = udp
        self.base = time.monotonic()
        self.deadline = self.base + DEADLINE_SECONDS
        self.timer = None
        self.random = random.Random(7441)
        self.loss = loss
        self.sent = [0, 0]
        self.read = [0, 0]
        self.retries = 0
        self.tls = ""
        self.confirmed = False
        self.verify = ""
        self.open = -1
        self.accepted = -1
        self.key_updated = False
        self.closing = False
        self.closed = False
        self.datagram = ""
        self.streams = {}

    def drop(self, counts):
        counts[0] += 1
        if self.loss > 0 and self.random.randrange(100) < self.loss:
            counts[1] += 1
            return True
        return False

    def read_line(self, command):
        """Read one line from the Pion driver, bounded by the run deadline."""
        while b"\n" not in self.out_buf:
            remaining = self.deadline - time.monotonic()
            if remaining <= 0:
                raise RuntimeError(f"interop deadline exceeded waiting for {command!r}")
            ready, _, _ = select.select([self.out_fd], [], [], remaining)
            if not ready:
                raise RuntimeError(f"interop deadline exceeded waiting for {command!r}")
            chunk = os.read(self.out_fd, 65536)
            if not chunk:
                raise RuntimeError(f"Pion driver exited during {command!r}")
            self.out_buf += chunk
        line, _, self.out_buf = self.out_buf.partition(b"\n")
        return line.decode()

    def call(self, command, *args):
        if time.monotonic() > self.deadline:
            raise RuntimeError("interop deadline exceeded")
        now_ms = int((time.monotonic() - self.base) * 1000)
        line = " ".join([command, str(now_ms), *map(str, args)])
        self.proc.stdin.write((line + "\n").encode())
        self.proc.stdin.flush()
        self.timer = None
        self.accepted = -1
        while True:
            out = self.read_line(command)
            if out == "END":
                return
            self.effect(out.split(" ", 1))

    def effect(self, effect):
        kind = effect[0]
        if kind == "TX":
            if not self.drop(self.sent):
                self.udp.send(bytes.fromhex(effect[1]))
        elif kind == "TIMER":
            self.timer = self.base + int(effect[1]) / 1000.0
        elif kind == "TLS":
            self.tls = effect[1]
        elif kind == "CONFIRMED":
            self.confirmed = True
        elif kind == "VERIFY":
            self.verify = effect[1]
        elif kind == "OPEN":
            self.open = int(effect[1])
        elif kind == "ACCEPTED":
            self.accepted = int(effect[1])
        elif kind == "DATAGRAM":
            self.datagram = effect[1]
        elif kind == "KEY":
            self.key_updated = True
        elif kind == "KEY_WAIT":
            pass
        elif kind == "STREAM":
            sid, fin, data = effect[1].split(" ", 2)
            self.receive_stream(int(sid), bytes.fromhex(data), fin == "1")
        elif kind == "CLOSED":
            if not self.closing or effect[1] != "42 0":
                raise RuntimeError("unexpected QUIC close " + effect[1])
            self.closed = True
        else:
            raise RuntimeError("unexpected Pion effect: " + " ".join(effect))

    def receive_stream(self, sid, data, fin):
        s = self.streams.get(sid)
        if s is None or s.fin:
            raise RuntimeError(f"unexpected data on stream {sid}")
        for i, b in enumerate(data):
            offset = s.received + i
            expected = (offset * 31 + offset // 257 + s.source_id * 17) % 256
            if b != expected:
                raise RuntimeError(f"stream {sid} offset {offset}: got {b:x}, expected {expected:x}")
        s.received += len(data)
        if s.received > s.length or (fin and s.received != s.length):
            raise RuntimeError(f"stream {sid} final size: received {s.received}, expected {s.length}")
        s.fin = fin

    def step(self):
        deadline = self.deadline
        if self.timer is not None and self.timer < deadline:
            deadline = self.timer
        while True:
            self.udp.settimeout(max(deadline - time.monotonic(), 0.0001))
            try:
                packet = self.udp.recv(65536)
            except socket.timeout:
                self.call("TICK")
                return
            if self.drop(self.read):
                continue
            if len(packet) >= 7 and packet[0] & 0xF0 == 0xF0:
                self.retries += 1
            self.call("RX", packet.hex())
            return

    def transfer(self, count, length):
        ids = []
        for _ in range(count):
            self.call("OPEN", "bidi")
            ids.append(self.open)
            self.streams[self.open] = Stream(self.open, length)
        while True:
            done = True
            progress = False
            for sid in ids:
                s = self.streams[sid]
                if not s.fin:
                    done = False
                if s.written < s.length:
                    n = min(32 * 1024, s.length - s.written)
                    fin = 1 if s.written + n == s.length else 0
                    self.call("WRITE", sid, s.written, n, fin)
                    if self.accepted < 0 or self.accepted > n:
                        raise RuntimeError("invalid write result")
                    s.written += self.accepted
                    progress = progress or self.accepted > 0
            if done:
                return
            if not progress:
                self.step()

    def transfer_uni(self):
        self.call("OPEN", "uni")
        sid = self.open
        if sid != 2:
            raise RuntimeError("unexpected first client uni ID")
        s = Stream(sid, 8192)
        self.streams[3] = s
        while s.written < s.length:
            self.call("WRITE", sid, s.written, s.length - s.written, 1)
            if self.accepted <= 0:
                self.step()
            else:
                s.written += self.accepted
        while not s.fin:
            self.step()

    def finish(self):
        try:
            self.proc.stdin.close()
        except OSError:
            pass
        try:
            self.proc.wait(5)
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()


def run(pion, s):
    global remote_key_updates
    remote_key_updates = 0
    EchoProtocol.terminated = None
    cert, key, der = new_certificate()
    pin = hashlib.sha256(der).hexdigest()
    server = Server(s, cert, key)
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1024 * 1024)
    udp.connect(("127.0.0.1", server.port))
    d = Driver(pion, udp, s["loss"])
    try:
        group = "hybrid" if s["group"] == X25519MLKEM768 else "classic"
        host_verify = s["name"] == "hybrid"
        d.call(
            "START",
            group,
            "-" if host_verify else pin,
            os.urandom(32).hex(),
            os.urandom(32).hex(),
            os.urandom(64).hex(),
            os.urandom(8).hex(),
            os.urandom(8).hex(),
        )
        verified = False
        while not d.confirmed:
            d.step()
            if d.verify:
                if not host_verify or verified:
                    raise RuntimeError("unexpected TLS host verification")
                server_name, leaf_hex = d.verify.split(" ", 1)
                leaf = x509.load_der_x509_certificate(bytes.fromhex(leaf_hex))
                # The test root is the self-signed leaf: check identity, name and signature.
                if bytes.fromhex(leaf_hex) != der or server_name != "localhost":
                    raise RuntimeError("host verification received an unexpected certificate")
                leaf.public_key().verify(leaf.signature, leaf.tbs_certificate_bytes)
                d.verify = ""
                d.call("VERIFY")
                verified = True
                print(f"{s['name']} TLS certificate verified through the host effect")
        if verified != host_verify:
            raise RuntimeError("missing TLS host verification")
        if d.tls != f"{s['group']} {ALPN}" or s["retry"] != (d.retries > 0):
            raise RuntimeError(f"handshake mismatch: TLS={d.tls!r} Retry={d.retries}")
        print(f"{s['name']} TLS 1.3 group={group} (0x{s['group']:04x}) ALPN={ALPN} Retry={d.retries}")
        d.transfer(3, s["length"])
        print(f"{s['name']} 3 concurrent bidi streams byte-exact: {3 * s['length']} bytes in each direction")
        if s["loss"] > 0:
            if d.sent[1] == 0 or d.read[1] == 0:
                raise RuntimeError("loss run did not exercise both directions")
            print(
                f"{s['name']} seeded UDP loss p={s['loss']}%: client->server {d.sent[1]}/{d.sent[0]} dropped, "
                f"server->client {d.read[1]}/{d.read[0]} dropped"
            )
            d.loss = 0
        payload = "646174616772616d"
        d.call("DATAGRAM", payload)
        while not d.datagram:
            d.step()
        if d.datagram != payload:
            raise RuntimeError("DATAGRAM echo mismatch")
        print(f"{s['name']} DATAGRAM byte-exact echo")
        if s["key"]:
            d.transfer_uni()
            print(f"{s['name']} uni streams byte-exact: 8192 bytes in each direction")
            d.call("PING")
            while not d.key_updated:
                d.call("KEY")
                if not d.key_updated:
                    d.step()
            d.transfer(1, 65536)
            if remote_key_updates == 0:
                raise RuntimeError("aioquic did not observe the peer key update")
            print(f"{s['name']} 1-RTT Key Update observed by aioquic, 65536 more bytes in each direction")
        d.closing = True
        d.call("CLOSE")
        end = time.monotonic() + 10
        while EchoProtocol.terminated is None and time.monotonic() < end:
            time.sleep(0.01)
        close = EchoProtocol.terminated
        if close is None or close.error_code != 42 or close.reason_phrase != "done" or close.frame_type is not None:
            raise RuntimeError(f"graceful peer CONNECTION_CLOSE: {close!r}")
        print(f"{s['name']} graceful CONNECTION_CLOSE code=42")
    finally:
        d.finish()
        udp.close()
        server.close()


SCENARIOS = [
    {"name": "classic", "group": X25519, "length": 1024 * 1024, "loss": 0, "retry": False, "key": True},
    {"name": "hybrid", "group": X25519MLKEM768, "length": 16384, "loss": 0, "retry": False, "key": False},
    {"name": "loss", "group": X25519, "length": 1024 * 1024, "loss": 10, "retry": False, "key": False},
    {"name": "retry", "group": X25519MLKEM768, "length": 16384, "loss": 0, "retry": True, "key": False},
]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pion", required=True, help="path to the Pion interop driver")
    parser.add_argument("--scenario", default="", help="run one of classic, hybrid, loss, retry")
    args = parser.parse_args()
    ran = False
    for s in SCENARIOS:
        if not args.scenario or args.scenario == s["name"]:
            run(args.pion, s)
            ran = True
    if not ran:
        print("unknown scenario:", args.scenario, file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    main()
