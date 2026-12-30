#!/usr/bin/env python3
"""Generate deterministic .tgeo v2 and .tasn v1 benchmark packs (zero external dependencies)."""

import hashlib
import struct
import sys


def build_tgeo(out_path: str) -> None:
    # Sorted uppercase: 8 ISO alpha-2 country codes + 2 non-alpha-2 buckets (CLOUDFLARE, PRIVATE)
    # so reverse_lookup_v4/v6(alpha2_only=true) exercises skipping non-alpha-2 entries.
    alpha2 = ["AU", "CN", "DE", "GB", "JP", "KR", "SG", "US"]
    codes = sorted(alpha2 + ["CLOUDFLARE", "PRIVATE"])
    categories = ["cat0", "cat1", "cat2", "cat3", "cat4", "cat5", "cat6", "cat7"]

    pool = bytearray()
    interned: dict[str, tuple[int, int]] = {}

    def intern(s: str) -> tuple[int, int]:
        if s in interned:
            return interned[s]
        b = s.encode("utf-8")
        off = len(pool)
        pool.extend(b)
        interned[s] = (off, len(b))
        return off, len(b)

    prov_rel = intern("geodata-bench-v2")
    code_rels = [intern(c) for c in codes]
    cat_rels = [intern(c) for c in categories]

    # GeoIP:
    # - 8 alpha-2 countries: 512 disjoint sorted IPv4 intervals + 256 disjoint sorted IPv6 intervals each
    # - 2 non-alpha-2 buckets (CLOUDFLARE, PRIVATE): 128 IPv4 + 64 IPv6 intervals each (overlapping US/AU to test alpha2_only)
    geoip_v4 = []
    geoip_v6 = []
    alpha2_idx = {c: idx for idx, c in enumerate(alpha2)}
    for c in codes:
        if c in alpha2_idx:
            ci = alpha2_idx[c]
            base_net = ((ci + 1) * 16) << 24
            r4 = []
            for j in range(512):
                start = base_net + j * 1024
                end = start + 255
                r4.append((start, end))
            r6 = []
            base_hi = 0x2001000000000000 + (ci << 40)
            for j in range(256):
                s_hi = base_hi + j * 4
                e_hi = s_hi + 1
                r6.append((s_hi, 0, e_hi, 0xFFFFFFFFFFFFFFFF))
            geoip_v4.append(r4)
            geoip_v6.append(r6)
        elif c == "CLOUDFLARE":
            # Overlaps first 128 intervals of US (ci=7) so alpha2_only=true skips CLOUDFLARE and hits US
            base_net = ((7 + 1) * 16) << 24
            r4 = [(base_net + j * 1024, base_net + j * 1024 + 255) for j in range(128)]
            base_hi = 0x2001000000000000 + (7 << 40)
            r6 = [(base_hi + j * 4, 0, base_hi + j * 4 + 1, 0xFFFFFFFFFFFFFFFF) for j in range(64)]
            geoip_v4.append(r4)
            geoip_v6.append(r6)
        else:
            # PRIVATE: RFC 1918 / ULA-like synthetic ranges disjoint from alpha-2
            base_net = 0xC6120000  # 198.18.0.0
            r4 = [(base_net + j * 1024, base_net + j * 1024 + 255) for j in range(128)]
            base_hi = 0xFC00000000000000
            r6 = [(base_hi + j * 4, 0, base_hi + j * 4 + 1, 0xFFFFFFFFFFFFFFFF) for j in range(64)]
            geoip_v4.append(r4)
            geoip_v6.append(r6)

    # GeoSite: 8 categories * 512 entries = 4,096 entries
    geosite_recs = []
    for ci in range(len(categories)):
        recs = []
        for j in range(512):
            kind = j % 3
            val = f"svc-{j:04d}.cat{ci}.example.com"
            attrs = ["cn"] if (j % 3 == 0) else (["!cn"] if (j % 3 == 1) else ["ads", "cn"])
            val_rel = intern(val)
            attr_rels = [intern(a) for a in attrs]
            recs.append((kind, val_rel, attr_rels))
        geosite_recs.append(recs)

    header_size = 32
    geoip_off = header_size
    geoip_table_size = len(codes) * 24
    geosite_off = geoip_off + geoip_table_size
    geosite_table_size = len(categories) * 20

    v4_off = geosite_off + geosite_table_size
    v4_total = sum(len(r) for r in geoip_v4) * 8

    v6_off = v4_off + v4_total
    v6_total = sum(len(r) for r in geoip_v6) * 32

    recs_off = v6_off + v6_total
    recs_total = sum(len(r) for r in geosite_recs) * 16

    attrs_off = recs_off + recs_total
    attrs_total = sum(len(a) for recs in geosite_recs for (_, _, a) in recs) * 8

    pool_off = attrs_off + attrs_total

    buf = bytearray()
    # Header (32B)
    buf.extend(b"TGEO\x02\x00")
    buf.extend(struct.pack("<H", 2))
    buf.extend(struct.pack("<II", pool_off + prov_rel[0], prov_rel[1]))
    buf.extend(struct.pack("<II", len(codes), geoip_off))
    buf.extend(struct.pack("<II", len(categories), geosite_off))

    # GeoIP index table
    cur_v4 = v4_off
    cur_v6 = v6_off
    for ci, rel in enumerate(code_rels):
        cnt4 = len(geoip_v4[ci])
        cnt6 = len(geoip_v6[ci])
        buf.extend(struct.pack("<IIIIII", pool_off + rel[0], rel[1], cur_v4, cnt4, cur_v6, cnt6))
        cur_v4 += cnt4 * 8
        cur_v6 += cnt6 * 32

    # GeoSite index table
    cur_rec = recs_off
    for ci, rel in enumerate(cat_rels):
        cnt = len(geosite_recs[ci])
        buf.extend(struct.pack("<IIIII", pool_off + rel[0], rel[1], cur_rec, cnt, 0))
        cur_rec += cnt * 16

    # GeoIP v4 intervals
    for ranges in geoip_v4:
        for s, e in ranges:
            buf.extend(struct.pack("<II", s, e))

    # GeoIP v6 intervals
    for ranges in geoip_v6:
        for s_hi, s_lo, e_hi, e_lo in ranges:
            buf.extend(struct.pack("<QQQQ", s_hi, s_lo, e_hi, e_lo))

    # GeoSite records + attr ref table
    attr_table = bytearray()
    cur_attr = attrs_off
    for recs in geosite_recs:
        for kind, val_rel, attr_rels in recs:
            a_off = cur_attr if attr_rels else 0
            buf.extend(struct.pack("<BBHIII", kind, len(attr_rels), 0, pool_off + val_rel[0], val_rel[1], a_off))
            for a_rel in attr_rels:
                attr_table.extend(struct.pack("<II", pool_off + a_rel[0], a_rel[1]))
                cur_attr += 8

    buf.extend(attr_table)
    buf.extend(pool)
    digest = hashlib.sha3_384(buf).digest()
    buf.extend(digest)

    with open(out_path, "wb") as f:
        f.write(buf)


def build_tasn(out_path: str) -> None:
    # Deterministic .tasn v1 pack:
    # - 16,384 IPv4 transitions: 8,192 assigned /17 blocks (width 32768) alternating with 8,192 unassigned /17 holes
    #   spanning [0x01000000, 0x21000000) -> 50% hit / 50% miss under uniform sampling.
    # - 8,192 IPv6 transitions: 4,096 assigned blocks (hi stride 4, width 2) alternating with 4,096 unassigned holes
    #   spanning hi in [0x2001000000000000, 0x2001000000004000) -> 50% hit / 50% miss under uniform sampling.
    v4_trans = []
    base4 = 0x01000000
    for i in range(8192):
        start = base4 + i * 65536
        asn = 13335 + (i % 60000)
        v4_trans.append((start, asn))
        v4_trans.append((start + 32768, 0))

    v6_trans = []
    base6_hi = 0x2001000000000000
    for i in range(4096):
        s_hi = base6_hi + i * 4
        asn = 15169 + (i % 60000)
        v6_trans.append((s_hi, 0, asn))
        v6_trans.append((s_hi + 2, 0, 0))

    prov = b"geodata-asn-bench-v1"
    v4_off = 32
    v6_off = v4_off + len(v4_trans) * 8
    prov_off = v6_off + len(v6_trans) * 20

    buf = bytearray()
    buf.extend(b"TASN\x01\x00\x00\x00")
    buf.extend(struct.pack("<IIIIII", v4_off, len(v4_trans), v6_off, len(v6_trans), prov_off, len(prov)))
    for s, asn in v4_trans:
        buf.extend(struct.pack("<II", s, asn))
    for hi, lo, asn in v6_trans:
        buf.extend(struct.pack("<QQI", hi, lo, asn))
    buf.extend(prov)
    digest = hashlib.sha3_384(buf).digest()
    buf.extend(digest)

    with open(out_path, "wb") as f:
        f.write(buf)


if __name__ == "__main__":
    build_tgeo(sys.argv[1])
    if len(sys.argv) >= 3:
        build_tasn(sys.argv[2])
