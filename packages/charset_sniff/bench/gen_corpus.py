#!/usr/bin/env python3
"""Generate deterministic synthetic multi-encoding corpora for charset_sniff benchmarks."""

import os
import struct
import sys


def write_corpus(path: str, records: list[tuple[bytes, bytes]]) -> int:
    total_payload = 0
    with open(path, "wb") as f:
        f.write(struct.pack(">I", len(records)))
        for hdr, payload in records:
            f.write(struct.pack(">I", len(hdr)))
            f.write(hdr)
            f.write(struct.pack(">I", len(payload)))
            f.write(payload)
            total_payload += len(payload)
    return total_payload


def main() -> int:
    if len(sys.argv) != 2:
        print(f"usage: {sys.argv[0]} <out_dir>", file=sys.stderr)
        return 2
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)

    # W1: UTF-8 HTML documents with <meta charset="utf-8"> (~2 MB total)
    utf8_para = (
        "<p>Character encoding detection benchmark paragraph with mixed ASCII and "
        "中文内容测试：我们在标准文档中验证五级探测流水线的吞吐量与内存占用。</p>\n"
    )
    utf8_doc = (
        '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Bench</title></head><body>\n'
        + utf8_para * 60
        + "</body></html>\n"
    ).encode("utf-8")
    w1_bytes = write_corpus(os.path.join(out_dir, "w1_utf8_html.bin"), [(b"", utf8_doc)] * 200)

    # W2: Headerless GB18030 Simplified Chinese documents (~1 MB total)
    gb_para = (
        "我们在中国的大地上阅读这份合成测试文档，时间过得很快，大家都说这段示例很清晰，"
        "没有显式编码声明时需要通过无损解码与字频打分来准确识别简体中文字符集。\n"
    )
    gb_doc = (gb_para * 60).encode("gb18030")
    w2_bytes = write_corpus(os.path.join(out_dir, "w2_gb18030_heuristic.bin"), [(b"", gb_doc)] * 100)

    # W3: Mixed 5-level workload (BOM, HTTP header, HTML meta, UTF-8 strict, GB18030/Big5/Shift_JIS)
    bom_doc = b"\xef\xbb\xbf" + ("BOM prefixed UTF-8 document: 你好世界\n" * 80).encode("utf-8")
    http_doc = ("Привет мир! Тест кодировки windows-1251.\n" * 80).encode("windows-1251")
    meta_gbk_doc = (
        '<html><head><meta http-equiv="Content-Type" content="text/html; charset=gbk"></head><body>'
        + ("这是带有元标签声明的简体中文测试段落。\n" * 80)
        + "</body></html>"
    ).encode("gbk")
    b5_doc = (
        "這是一個繁體中文的合成文檔，我們在這裡測試編碼探測，時間過得很快，大家都說很清晰。\n" * 60
    ).encode("big5")
    sj_doc = (
        "静かな部屋の中で、彼女は古い文書を開いて読み始めた。これは日本語のテキストです。\n" * 60
    ).encode("shift_jis")

    mixed_unit = [
        (b"", bom_doc),
        (b"text/plain; charset=windows-1251", http_doc),
        (b"", meta_gbk_doc),
        (b"", utf8_doc),
        (b"", gb_doc),
        (b"", b5_doc),
        (b"", sj_doc),
    ]
    w3_bytes = write_corpus(os.path.join(out_dir, "w3_mixed_5level.bin"), mixed_unit * 30)

    print(f"W1={w1_bytes} W2={w2_bytes} W3={w3_bytes}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
