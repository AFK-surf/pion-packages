# quic

Pure-Pion QUIC v1 (RFC 9000 / RFC 9001 / RFC 9221) wire format, transport parameter, and packet-protection core.

- Variable-length integer codec (`varint.pion`, `#verify`)
- Packet number truncation and window reconstruction (`packet_num.pion`, `#verify`)
- Core QUIC frames, RFC 9221 `DATAGRAM`, and Table 3 level checks (`frame.pion`, `#verify`)
- Transport parameters TLV codec, role/bounds checks, and CID triple validation (`transport_params.pion`, `#verify`)
- QUIC v1 headers, coalesced splitting, key derivation, header protection, AEAD packet protection, and Retry integrity tags (`packet_header.pion`, `crypto_packet.pion`)
