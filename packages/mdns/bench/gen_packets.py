#!/usr/bin/env python3
"""Writes the mDNS benchmark corpus: N datagrams, each as a 2-byte big-endian
length and the packet. Peers announce on `_irohv1._udp.local.` the way
swarm-discovery does (SRV per port, TXT, A/AAAA additionals); one packet in
seven carries the addresses in the answers (an mDNS reflector), one in three
sets the cache-flush bit, one in fifty is a PTR query, and every 5,000
packets each peer's IPv4 addresses move (so some announcements change)."""
import struct
import sys


def name(labels):
    out = b""
    for l in labels:
        b = l.encode()
        out += bytes([len(b)]) + b
    return out + b"\x00"


class Writer:
    """Packet body with RFC 1035 name compression (whole-suffix pointers)."""

    def __init__(self):
        self.buf = bytearray(12)
        self.names = {}

    def name(self, labels):
        for k in range(len(labels)):
            suffix = tuple(labels[k:])
            if suffix in self.names:
                self.buf += struct.pack(">H", 0xC000 | self.names[suffix])
                return
            self.names[suffix] = len(self.buf)
            b = labels[k].encode()
            self.buf += bytes([len(b)]) + b
        self.buf += b"\x00"

    def rr(self, owner, rtype, rclass, ttl, rdata_fn):
        self.name(owner)
        self.buf += struct.pack(">HHI", rtype, rclass, ttl)
        at = len(self.buf)
        self.buf += b"\x00\x00"
        rdata_fn(self)
        struct.pack_into(">H", self.buf, at, len(self.buf) - at - 2)


SERVICE = ["_irohv1", "_udp", "local"]


def announce(i):
    peer = i % 1000
    version = i // 5000
    pid = "peer%04d" % peer + "a" * 44
    port1 = 1000 + peer
    port2 = port1 + 10000
    cls = 0x8001 if i % 3 == 0 else 1
    owner = [pid] + SERVICE
    reflect = i % 7 == 0
    w = Writer()
    addr_records = []
    for port in (port1, port2):
        target = ["%s-%d" % (pid, port), "local"]
        addr_records.append((target, 1, bytes([10, peer >> 8, peer & 255, version % 250 + 1])))
        if port == port1:
            addr_records.append((target, 28, bytes([0xFE, 0x80] + [0] * 10 + [0, 0, peer >> 8, peer & 255])))
    an = 0
    for port in (port1, port2):
        target = ["%s-%d" % (pid, port), "local"]

        def srv(w, port=port, target=target):
            w.buf += struct.pack(">HHH", 0, 0, port)
            w.name(target)

        w.rr(owner, 33, cls, 0, srv)
        an += 1

    def txt(w):
        for t in ("relay=https://relay.example.com", "user-data=v%d" % version):
            b = t.encode()
            w.buf += bytes([len(b)]) + b

    w.rr(owner, 16, cls, 0, txt)
    an += 1
    for target, rtype, data in addr_records:
        w.rr(target, rtype, cls, 0, lambda w, data=data: w.buf.extend(data))
    ar = 0 if reflect else len(addr_records)
    if reflect:
        an += len(addr_records)
    struct.pack_into(">HHHHHH", w.buf, 0, 0, 0x8400, 0, an, 0, ar)
    return bytes(w.buf)


def query():
    return struct.pack(">HHHHHH", 0, 0, 1, 0, 0, 0) + name(SERVICE) + struct.pack(">HH", 12, 1)


def main():
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 100000
    with open(sys.argv[1], "wb") as f:
        for i in range(n):
            p = query() if i % 50 == 49 else announce(i)
            f.write(struct.pack(">H", len(p)) + p)


if __name__ == "__main__":
    main()
