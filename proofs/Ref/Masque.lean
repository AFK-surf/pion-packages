import Reps.Masque
import Ref.Http3
import Ref.Quic
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.masque.ip_version.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.ip_version x0) (Px.masque.ip_version x0) (Ok .none .none H) := by
  unfold _root_.masque.ip_version Px.masque.ip_version; prefine
theorem _root_.Px.masque.ip_size.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.ip_size x0) (Px.masque.ip_size x0) (Ok .none .none H) := by
  unfold _root_.masque.ip_size Px.masque.ip_size; prefine
theorem _root_.Px.masque.valid_prefix.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.valid_prefix x0 x1) (Px.masque.valid_prefix y0 x1) (Ok .none .none H) := by
  unfold _root_.masque.valid_prefix Px.masque.valid_prefix; prefine
theorem _root_.Px.masque.map_quic_error.ref {H : Heap} {x0 : _root_.quic.QuicError}   :
    Refines Γ H (_root_.masque.map_quic_error x0) (Px.masque.map_quic_error x0) (Ok .none .none H) := by
  unfold _root_.masque.map_quic_error Px.masque.map_quic_error; prefine
theorem _root_.Px.masque.varint_len_u64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.masque.varint_len_u64 x0) (Px.masque.varint_len_u64 x0) (Ok .none .none H) := by
  unfold _root_.masque.varint_len_u64 Px.masque.varint_len_u64; prefine
theorem _root_.Px.masque.address_size.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.address_size x0 x1 x2) (Px.masque.address_size x0 y1 x2) (Ok .none .none H) := by
  unfold _root_.masque.address_size Px.masque.address_size; prefine
theorem _root_.Px.masque.write_varint_at.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.write_varint_at x0 x1 x2) (Px.masque.write_varint_at y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.masque.write_varint_at Px.masque.write_varint_at; prefine
theorem _root_.Px.masque.write_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.masque.write_bytes x0 x1 x2) (Px.masque.write_bytes y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.masque.write_bytes Px.masque.write_bytes; prefine
theorem _root_.Px.masque.write_address.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} {x4 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.masque.write_address x0 x1 x2 x3 x4) (Px.masque.write_address y0 x1 x2 y3 x4) (Ok F0 F0 H) := by
  unfold _root_.masque.write_address Px.masque.write_address; prefine
theorem _root_.Px.masque.read_varint_at.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.read_varint_at x0 x1 x2) (Px.masque.read_varint_at y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.masque.read_varint_at Px.masque.read_varint_at; prefine
theorem _root_.Px.masque.copy_range.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.copy_range x0 x1 x2) (Px.masque.copy_range y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.masque.copy_range Px.masque.copy_range; prefine
theorem _root_.Px.masque.read_address.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.read_address x0 x1) (Px.masque.read_address y0 x1) (Ok .none .none H) := by
  unfold _root_.masque.read_address Px.masque.read_address; prefine
theorem _root_.Px.masque.compare_ips.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.compare_ips x0 x1) (Px.masque.compare_ips y0 y1) (Ok .none .none H) := by
  unfold _root_.masque.compare_ips Px.masque.compare_ips; prefine
theorem _root_.Px.masque.range_size.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.IpAddressRange} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.range_size x0) (Px.masque.range_size y0) (Ok .none .none H) := by
  unfold _root_.masque.range_size Px.masque.range_size; prefine
theorem _root_.Px.masque.write_range.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : _root_.masque.IpAddressRange} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.masque.write_range x0 x1 x2) (Px.masque.write_range y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.masque.write_range Px.masque.write_range; prefine
theorem _root_.Px.masque.read_range.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.read_range x0 x1) (Px.masque.read_range y0 x1) (Ok .none .none H) := by
  unfold _root_.masque.read_range Px.masque.read_range; prefine
theorem _root_.Px.masque.ordered_routes.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.IpAddressRange} {y0 : _} {F1 : Locs} {x1 : _root_.masque.IpAddressRange} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.ordered_routes x0 x1) (Px.masque.ordered_routes y0 y1) (Ok .none .none H) := by
  unfold _root_.masque.ordered_routes Px.masque.ordered_routes; prefine
theorem _root_.Px.masque.valid_route_order.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.IpAddressRange)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.valid_route_order x0) (Px.masque.valid_route_order y0) (Ok .none .none H) := by
  unfold _root_.masque.valid_route_order Px.masque.valid_route_order; prefine
theorem _root_.Px.masque.overlaps_wildcard.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.IpAddressRange)} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : _root_.masque.IpAddressRange} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3)  :
    Refines Γ H (_root_.masque.overlaps_wildcard x0 x1 x2 x3) (Px.masque.overlaps_wildcard y0 x1 x2 y3) (Ok .none .none H) := by
  unfold _root_.masque.overlaps_wildcard Px.masque.overlaps_wildcard; prefine
theorem _root_.Px.masque.no_wildcard_overlap.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.IpAddressRange)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.no_wildcard_overlap x0) (Px.masque.no_wildcard_overlap y0) (Ok .none .none H) := by
  unfold _root_.masque.no_wildcard_overlap Px.masque.no_wildcard_overlap; prefine
theorem _root_.Px.masque.add_size.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.add_size x0 x1) (Px.masque.add_size x0 x1) (Ok .none .none H) := by
  unfold _root_.masque.add_size Px.masque.add_size; prefine
theorem _root_.Px.masque.valid_ip_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.valid_ip_datagram x0 x1 x2) (Px.masque.valid_ip_datagram x0 y1 x2) (Ok .none .none H) := by
  unfold _root_.masque.valid_ip_datagram Px.masque.valid_ip_datagram; prefine
theorem _root_.Px.masque.datagram_wire_size.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Datagram} {y0 : _} {x1 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.datagram_wire_size x0 x1) (Px.masque.datagram_wire_size y0 x1) (Ok .none .none H) := by
  unfold _root_.masque.datagram_wire_size Px.masque.datagram_wire_size; prefine
theorem _root_.Px.masque.capsule_body_size.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Capsule} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.capsule_body_size x0) (Px.masque.capsule_body_size y0) (Ok .none .none H) := by
  unfold _root_.masque.capsule_body_size Px.masque.capsule_body_size; prefine
theorem _root_.Px.masque.write_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : _root_.masque.Datagram} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.masque.write_datagram x0 x1 x2) (Px.masque.write_datagram y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.masque.write_datagram Px.masque.write_datagram; prefine
theorem _root_.Px.masque.int_as_u64.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.int_as_u64 x0) (Px.masque.int_as_u64 x0) (Ok .none .none H) := by
  unfold _root_.masque.int_as_u64 Px.masque.int_as_u64; prefine
theorem _root_.Px.masque.map_h3_error.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.H3Error} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.map_h3_error x0) (Px.masque.map_h3_error y0) (Ok .none .none H) := by
  unfold _root_.masque.map_h3_error Px.masque.map_h3_error; prefine
theorem _root_.Px.masque.encode_capsule.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Capsule} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.encode_capsule x0) (Px.masque.encode_capsule y0) (Ok .none .none H) := by
  unfold _root_.masque.encode_capsule Px.masque.encode_capsule; prefine
theorem _root_.Px.masque.decode_assignments.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_assignments x0) (Px.masque.decode_assignments y0) (Ok .none .none H) := by
  unfold _root_.masque.decode_assignments Px.masque.decode_assignments; prefine
theorem _root_.Px.masque.decode_requests.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_requests x0) (Px.masque.decode_requests y0) (Ok .none .none H) := by
  unfold _root_.masque.decode_requests Px.masque.decode_requests; prefine
theorem _root_.Px.masque.decode_routes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_routes x0) (Px.masque.decode_routes y0) (Ok .none .none H) := by
  unfold _root_.masque.decode_routes Px.masque.decode_routes; prefine
theorem _root_.Px.masque.read_datagram_with.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.read_datagram_with x0 x1 x2) (Px.masque.read_datagram_with y0 x1 x2) (Ok .none F0 H) := by
  unfold _root_.masque.read_datagram_with Px.masque.read_datagram_with; prefine
theorem _root_.Px.masque.decode_ip_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_ip_datagram x0) (Px.masque.decode_ip_datagram y0) (Ok .none F0 H) := by
  unfold _root_.masque.decode_ip_datagram Px.masque.decode_ip_datagram; prefine
theorem _root_.Px.masque.decode_body.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.decode_body x0 x1) (Px.masque.decode_body x0 y1) (Ok .none F1 H) := by
  unfold _root_.masque.decode_body Px.masque.decode_body; prefine
theorem _root_.Px.masque.CapsuleDecoder.new.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.CapsuleDecoder.new x0) (Px.masque.CapsuleDecoder.new x0) (Ok .none .none H) := by
  unfold _root_.masque.CapsuleDecoder.new Px.masque.CapsuleDecoder.new; prefine
theorem _root_.Px.masque.CapsuleDecoder.feed_step.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : (Pion.Array _root_.masque.Capsule)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h3 : H.rep F3 x3 y3) (d0_1 : F0.Disj F1) (d0_3 : F0.Disj F3) (d3_1 : F3.Disj F1) :
    Refines Γ H (_root_.masque.CapsuleDecoder.feed_step x0 x1 x2 x3) (Px.masque.CapsuleDecoder.feed_step y0 y1 x2 y3) (Ok (F0.or F3) (F0.or F3) H) := by
  unfold _root_.masque.CapsuleDecoder.feed_step Px.masque.CapsuleDecoder.feed_step; prefine
theorem _root_.Px.masque.CapsuleDecoder.take_capsules.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.masque.CapsuleDecoder.take_capsules x0 x1) (Px.masque.CapsuleDecoder.take_capsules y0 y1) (Ok F0 F0 H) := by
  unfold _root_.masque.CapsuleDecoder.take_capsules Px.masque.CapsuleDecoder.take_capsules; prefine
theorem _root_.Px.masque.CapsuleDecoder.feed.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.masque.CapsuleDecoder.feed x0 x1) (Px.masque.CapsuleDecoder.feed y0 y1) (Ok F0 F0 H) := by
  unfold _root_.masque.CapsuleDecoder.feed Px.masque.CapsuleDecoder.feed; prefine
theorem _root_.Px.masque.CapsuleDecoder.finish.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.CapsuleDecoder} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.CapsuleDecoder.finish x0) (Px.masque.CapsuleDecoder.finish y0) (Ok F0 F0 H) := by
  unfold _root_.masque.CapsuleDecoder.finish Px.masque.CapsuleDecoder.finish; prefine
theorem _root_.Px.masque.encode_varint.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.masque.encode_varint x0) (Px.masque.encode_varint x0) (Ok .none .none H) := by
  unfold _root_.masque.encode_varint Px.masque.encode_varint; prefine
theorem _root_.Px.masque.decode_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_varint x0) (Px.masque.decode_varint y0) (Ok .none .none H) := by
  unfold _root_.masque.decode_varint Px.masque.decode_varint; prefine
theorem _root_.Px.masque.encode_datagram_with.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Datagram} {y0 : _} {x1 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.encode_datagram_with x0 x1) (Px.masque.encode_datagram_with y0 x1) (Ok .none .none H) := by
  unfold _root_.masque.encode_datagram_with Px.masque.encode_datagram_with; prefine
theorem _root_.Px.masque.encode_ip_datagram.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Datagram} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.encode_ip_datagram x0) (Px.masque.encode_ip_datagram y0) (Ok .none .none H) := by
  unfold _root_.masque.encode_ip_datagram Px.masque.encode_ip_datagram; prefine
theorem _root_.Px.masque.encode_udp_datagram.ref {H : Heap} {F0 : Locs} {x0 : _root_.masque.Datagram} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.encode_udp_datagram x0) (Px.masque.encode_udp_datagram y0) (Ok .none .none H) := by
  unfold _root_.masque.encode_udp_datagram Px.masque.encode_udp_datagram; prefine
theorem _root_.Px.masque.decode_udp_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_udp_datagram x0) (Px.masque.decode_udp_datagram y0) (Ok .none F0 H) := by
  unfold _root_.masque.decode_udp_datagram Px.masque.decode_udp_datagram; prefine
theorem _root_.Px.masque.wrap_http3_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : _root_.masque.Datagram} {y1 : _} {x2 : Bool} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.wrap_http3_datagram x0 x1 x2) (Px.masque.wrap_http3_datagram x0 y1 x2) (Ok .none .none H) := by
  unfold _root_.masque.wrap_http3_datagram Px.masque.wrap_http3_datagram; prefine
theorem _root_.Px.masque.unwrap_http3_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.unwrap_http3_datagram x0 x1) (Px.masque.unwrap_http3_datagram y0 x1) (Ok .none F0 H) := by
  unfold _root_.masque.unwrap_http3_datagram Px.masque.unwrap_http3_datagram; prefine
theorem _root_.Px.masque.encode_http3_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : _root_.masque.Datagram} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.encode_http3_datagram x0 x1) (Px.masque.encode_http3_datagram x0 y1) (Ok .none .none H) := by
  unfold _root_.masque.encode_http3_datagram Px.masque.encode_http3_datagram; prefine
theorem _root_.Px.masque.decode_http3_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_http3_datagram x0) (Px.masque.decode_http3_datagram y0) (Ok .none F0 H) := by
  unfold _root_.masque.decode_http3_datagram Px.masque.decode_http3_datagram; prefine
theorem _root_.Px.masque.encode_http3_udp_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : _root_.masque.Datagram} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.masque.encode_http3_udp_datagram x0 x1) (Px.masque.encode_http3_udp_datagram x0 y1) (Ok .none F1 H) := by
  unfold _root_.masque.encode_http3_udp_datagram Px.masque.encode_http3_udp_datagram; prefine
theorem _root_.Px.masque.decode_http3_udp_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.decode_http3_udp_datagram x0) (Px.masque.decode_http3_udp_datagram y0) (Ok .none F0 H) := by
  unfold _root_.masque.decode_http3_udp_datagram Px.masque.decode_http3_udp_datagram; prefine
theorem _root_.Px.masque.digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.digit x0) (Px.masque.digit x0) (Ok .none .none H) := by
  unfold _root_.masque.digit Px.masque.digit; prefine
theorem _root_.Px.masque.unreserved.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.unreserved x0) (Px.masque.unreserved x0) (Ok .none .none H) := by
  unfold _root_.masque.unreserved Px.masque.unreserved; prefine
theorem _root_.Px.masque.sub_delimiter.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.sub_delimiter x0) (Px.masque.sub_delimiter x0) (Ok .none .none H) := by
  unfold _root_.masque.sub_delimiter Px.masque.sub_delimiter; prefine
theorem _root_.Px.masque.hex_upper.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.masque.hex_upper x0) (Px.masque.hex_upper x0) (Ok .none .none H) := by
  unfold _root_.masque.hex_upper Px.masque.hex_upper; prefine
theorem _root_.Px.masque.valid_ipproto.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.valid_ipproto x0) (Px.masque.valid_ipproto y0) (Ok .none .none H) := by
  unfold _root_.masque.valid_ipproto Px.masque.valid_ipproto; prefine
theorem _root_.Px.masque.all_digits_or_dots.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.masque.all_digits_or_dots x0) (Px.masque.all_digits_or_dots y0) (Ok .none .none H) := by
  unfold _root_.masque.all_digits_or_dots Px.masque.all_digits_or_dots; prefine
end Ref
