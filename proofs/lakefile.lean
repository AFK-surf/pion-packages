import Lake
open Lake DSL

require aeneas from "./.deps/aeneas"

package «pionlean» where
  leanOptions := #[⟨`weak.linter.dupNamespace, false⟩]

lean_lib PionLean
lean_lib Wireguard
lean_lib Noise
lean_lib Netaddr
lean_lib Disco
lean_lib DiscoProofs
lean_lib Quic
lean_lib QuicProofs
lean_lib Netstack
lean_lib NetstackProofs
lean_lib Huffman
lean_lib Http3
lean_lib Http3Proofs
lean_lib Masque
lean_lib MasqueProofs
lean_lib MlkemCore
lean_lib MlkemProofs
lean_lib Mldsa65
lean_lib Mldsa65Proofs
lean_lib Dns
lean_lib DnsProofs
lean_lib Hpke
lean_lib HpkeProofs
lean_lib Tls13
lean_lib TlsProofs

@[default_target] lean_lib WireguardNoiseProofs
