#!/usr/bin/env python3
"""Generate a deterministic .tgeo v2 benchmark pack (zero external dependencies)."""

import hashlib
import struct
import sys


def build_pack(out_path: str) -> None:
    countries = ["AU", "CN", "DE", "GB", "JP", "KR", "SG", "US"]
    categories = ["cat0", "cat1", "cat2", "cat3", "cat4", "cat5", "cat6", "cat7"]

    # Intern strings into pool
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

    prov_rel = intern("geodata-bench-v1")
    country_rels = [intern(c) for c in countries]
    cat_rels = [intern(c) for c in categories]

    # GeoIP: 8 countries * 512 disjoint sorted IPv4 intervals = 4,096 intervals
    geoip_v4 = []
    for ci in range(len(countries)):
        base_net = ((ci + 1) * 16) << 24
        ranges = []
        for j in range(512):
            start = base_net + j * 1024
            end = start + 255
            ranges.append((start, end))
        geoip_v4.append(ranges)

    # GeoSite: 8 categories * 512 entries = 4,096 entries
    geosite_recs = []
    for ci in range(len(categories)):
        recs = []
        for j in range(512):
            kind = j % 3  # 0=Exact, 1=Domain, 2=Keyword
            val = f"svc-{j:04d}.cat{ci}.example.com"
            attrs = ["cn"] if (j % 3 == 0) else (["!cn"] if (j % 3 == 1) else ["ads", "cn"])
            val_rel = intern(val)
            attr_rels = [intern(a) for a in attrs]
            recs.append((kind, val_rel, attr_rels))
        geosite_recs.append(recs)

    # Compute exact section offsets matching geopack_build.pion layout
    header_size = 32
    geoip_off = header_size
    geoip_table_size = len(countries) * 24
    geosite_off = geoip_off + geoip_table_size
    geosite_table_size = len(categories) * 20

    v4_off = geosite_off + geosite_table_size
    v4_total = sum(len(r) for r in geoip_v4) * 8

    recs_off = v4_off + v4_total
    recs_total = sum(len(r) for r in geosite_recs) * 16

    attrs_off = recs_off + recs_total
    attrs_total = sum(len(a) for recs in geosite_recs for (_, _, a) in recs) * 8

    pool_off = attrs_off + attrs_total

    buf = bytearray()
    # Header (32B)
    buf.extend(b"TGEO\x02\x00")
    buf.extend(struct.pack("<H", 2))
    buf.extend(struct.pack("<II", pool_off + prov_rel[0], prov_rel[1]))
    buf.extend(struct.pack("<II", len(countries), geoip_off))
    buf.extend(struct.pack("<II", len(categories), geosite_off))

    # GeoIP index table
    cur_v4 = v4_off
    for ci, rel in enumerate(country_rels):
        cnt = len(geoip_v4[ci])
        buf.extend(struct.pack("<IIIIII", pool_off + rel[0], rel[1], cur_v4, cnt, 0, 0))
        cur_v4 += cnt * 8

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


if __name__ == "__main__":
    build_pack(sys.argv[1])
