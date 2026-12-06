# RFC 7541 Static Huffman Codec

Shared pure Pion implementation of the RFC 7541 Appendix B canonical static Huffman encoder and decoder, verified with `#verify` for Lean 4 extraction and reused by both HTTP/2 HPACK and HTTP/3 QPACK.

- Uses a single unified 257-entry table (`huffman_table()`, codes 0..256 including EOS) and a 12-bit LUT + binary tree decoder (`huff_decode_tables`), with zero duplicated decode tables and zero external Lean axioms.
- Rejects premature EOS symbols (`256`) and invalid non-EOS padding (>7 bits or mismatching all-ones EOS prefix).

[RFC 7541 §5.2 & Appendix B](https://www.rfc-editor.org/rfc/rfc7541.html#appendix-B)
