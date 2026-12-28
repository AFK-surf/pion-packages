import Reps.Netstack
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.netstack.udp_packet_size.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netstack.udp_packet_size x0 x1 x2) (Px.netstack.udp_packet_size x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.netstack.udp_packet_size Px.netstack.udp_packet_size; prefine
theorem _root_.Px.netstack.udp_checksum_field.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netstack.udp_checksum_field x0) (Px.netstack.udp_checksum_field x0) (Ok .none .none H) := by
  unfold _root_.netstack.udp_checksum_field Px.netstack.udp_checksum_field; prefine
theorem _root_.Px.netstack.ip_header_size.ref {H : Heap} {x0 : _root_.netstack.IpAddress} {x1 : _root_.netstack.IpAddress}   :
    Refines Γ H (_root_.netstack.ip_header_size x0 x1) (Px.netstack.ip_header_size x0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.ip_header_size Px.netstack.ip_header_size; prefine
theorem _root_.Px.netstack.put_u16.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.put_u16 x0 x1 x2) (Px.netstack.put_u16 y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.netstack.put_u16 Px.netstack.put_u16; prefine
theorem _root_.Px.netstack.put_u32.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.put_u32 x0 x1 x2) (Px.netstack.put_u32 y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.netstack.put_u32 Px.netstack.put_u32; prefine
theorem _root_.Px.netstack.put_address.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : _root_.netstack.IpAddress} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.put_address x0 x1 x2) (Px.netstack.put_address y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.netstack.put_address Px.netstack.put_address; prefine
theorem _root_.Px.netstack.wire_byte.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.wire_byte x0 x1) (Px.netstack.wire_byte y0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.wire_byte Px.netstack.wire_byte; prefine
theorem _root_.Px.netstack.wire_u16.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.wire_u16 x0 x1) (Px.netstack.wire_u16 y0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.wire_u16 Px.netstack.wire_u16; prefine
theorem _root_.Px.netstack.fold_checksum.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netstack.fold_checksum x0) (Px.netstack.fold_checksum x0) (Ok .none .none H) := by
  unfold _root_.netstack.fold_checksum Px.netstack.fold_checksum; prefine
theorem _root_.Px.netstack.checksum_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.checksum_bytes x0 x1 x2 x3) (Px.netstack.checksum_bytes y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.netstack.checksum_bytes Px.netstack.checksum_bytes; prefine
theorem _root_.Px.netstack.write_ip_header_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.netstack.IpAddress} {x2 : _root_.netstack.IpAddress} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.write_ip_header_into x0 x1 x2 x3 x4 x5) (Px.netstack.write_ip_header_into y0 x1 x2 x3 x4 x5) (Ok F0 F0 H) := by
  unfold _root_.netstack.write_ip_header_into Px.netstack.write_ip_header_into; prefine
theorem _root_.Px.netstack.address_word_sum.ref {H : Heap} {x0 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.netstack.address_word_sum x0) (Px.netstack.address_word_sum x0) (Ok .none .none H) := by
  unfold _root_.netstack.address_word_sum Px.netstack.address_word_sum; prefine
theorem _root_.Px.netstack.address_sum.ref {H : Heap} {x0 : _root_.netstack.IpAddress}   :
    Refines Γ H (_root_.netstack.address_sum x0) (Px.netstack.address_sum x0) (Ok .none .none H) := by
  unfold _root_.netstack.address_sum Px.netstack.address_sum; prefine
theorem _root_.Px.netstack.transport_checksum.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.netstack.IpHeader} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.transport_checksum x0 x1) (Px.netstack.transport_checksum y0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.transport_checksum Px.netstack.transport_checksum; prefine
theorem _root_.Px.netstack.encode_udp_headers.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.netstack.Endpoint} {x2 : _root_.netstack.Endpoint} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.encode_udp_headers x0 x1 x2) (Px.netstack.encode_udp_headers y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.netstack.encode_udp_headers Px.netstack.encode_udp_headers; prefine
theorem _root_.Px.netstack.wire_u32.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.wire_u32 x0 x1) (Px.netstack.wire_u32 y0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.wire_u32 Px.netstack.wire_u32; prefine
theorem _root_.Px.netstack.internet_checksum.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.internet_checksum x0 x1 x2) (Px.netstack.internet_checksum y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.netstack.internet_checksum Px.netstack.internet_checksum; prefine
theorem _root_.Px.netstack.parse_ipv4_at.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool} {F4 : Locs} {x4 : _root_.netstack.IpView} {y4 : _} (h0 : H.rep F0 x0 y0) (h4 : H.rep F4 x4 y4) (d4_0 : F4.Disj F0) :
    Refines Γ H (_root_.netstack.parse_ipv4_at x0 x1 x2 x3 x4) (Px.netstack.parse_ipv4_at y0 x1 x2 x3 y4) (Ok F4 F4 H) := by
  unfold _root_.netstack.parse_ipv4_at Px.netstack.parse_ipv4_at; prefine
theorem _root_.Px.netstack.read_address.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.read_address x0 x1 x2) (Px.netstack.read_address y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.netstack.read_address Px.netstack.read_address; prefine
theorem _root_.Px.netstack.check_ipv6_options.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.netstack.check_ipv6_options x0 x1 x2) (Px.netstack.check_ipv6_options y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.netstack.check_ipv6_options Px.netstack.check_ipv6_options; prefine
theorem _root_.Px.netstack.sequence_distance.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.netstack.sequence_distance x0 x1) (Px.netstack.sequence_distance x0 x1) (Ok .none .none H) := by
  unfold _root_.netstack.sequence_distance Px.netstack.sequence_distance; prefine
end Ref
