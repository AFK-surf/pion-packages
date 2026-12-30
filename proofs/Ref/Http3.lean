import Reps.Http3
import Ref.Quic
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.http3.quarter_stream_id_max.eq_pure : Px.http3.quarter_stream_id_max = pure _root_.http3.quarter_stream_id_max := by
  first | rfl | (unfold Px.http3.quarter_stream_id_max _root_.http3.quarter_stream_id_max; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.frame_settings.eq_pure : Px.http3.frame_settings = pure _root_.http3.frame_settings := by
  first | rfl | (unfold Px.http3.frame_settings _root_.http3.frame_settings; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.h3_missing_settings.eq_pure : Px.http3.h3_missing_settings = pure _root_.http3.h3_missing_settings := by
  first | rfl | (unfold Px.http3.h3_missing_settings _root_.http3.h3_missing_settings; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.h3_frame_unexpected.eq_pure : Px.http3.h3_frame_unexpected = pure _root_.http3.h3_frame_unexpected := by
  first | rfl | (unfold Px.http3.h3_frame_unexpected _root_.http3.h3_frame_unexpected; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.frame_data.eq_pure : Px.http3.frame_data = pure _root_.http3.frame_data := by
  first | rfl | (unfold Px.http3.frame_data _root_.http3.frame_data; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.frame_headers.eq_pure : Px.http3.frame_headers = pure _root_.http3.frame_headers := by
  first | rfl | (unfold Px.http3.frame_headers _root_.http3.frame_headers; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.frame_push_promise.eq_pure : Px.http3.frame_push_promise = pure _root_.http3.frame_push_promise := by
  first | rfl | (unfold Px.http3.frame_push_promise _root_.http3.frame_push_promise; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.frame_max_push_id.eq_pure : Px.http3.frame_max_push_id = pure _root_.http3.frame_max_push_id := by
  first | rfl | (unfold Px.http3.frame_max_push_id _root_.http3.frame_max_push_id; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.http3.request_quarter_id.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.http3.request_quarter_id x0) (Px.http3.request_quarter_id x0) (Ok .none .none H) := by
  unfold _root_.http3.request_quarter_id Px.http3.request_quarter_id; prefine
theorem _root_.Px.http3.stream_id_from_quarter_id.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.http3.stream_id_from_quarter_id x0) (Px.http3.stream_id_from_quarter_id x0) (Ok .none .none H) := by
  unfold _root_.http3.stream_id_from_quarter_id Px.http3.stream_id_from_quarter_id; prefine
theorem _root_.Px.http3.encode_quarter_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.http3.encode_quarter_datagram x0 x1) (Px.http3.encode_quarter_datagram x0 y1) (Ok .none .none H) := by
  unfold _root_.http3.encode_quarter_datagram Px.http3.encode_quarter_datagram; prefine
theorem _root_.Px.http3.copy_slice.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.copy_slice x0 x1 x2) (Px.http3.copy_slice y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http3.copy_slice Px.http3.copy_slice; prefine
theorem _root_.Px.http3.decode_quarter_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.decode_quarter_datagram x0) (Px.http3.decode_quarter_datagram y0) (Ok .none F0 H) := by
  unfold _root_.http3.decode_quarter_datagram Px.http3.decode_quarter_datagram; prefine
theorem _root_.Px.http3.encode_http3_datagram.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.http3.encode_http3_datagram x0 x1) (Px.http3.encode_http3_datagram x0 y1) (Ok .none F1 H) := by
  unfold _root_.http3.encode_http3_datagram Px.http3.encode_http3_datagram; prefine
theorem _root_.Px.http3.decode_http3_datagram.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.decode_http3_datagram x0) (Px.http3.decode_http3_datagram y0) (Ok .none F0 H) := by
  unfold _root_.http3.decode_http3_datagram Px.http3.decode_http3_datagram; prefine
theorem _root_.Px.http3.encode_capsule.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.http3.encode_capsule x0 x1) (Px.http3.encode_capsule x0 y1) (Ok .none .none H) := by
  unfold _root_.http3.encode_capsule Px.http3.encode_capsule; prefine
theorem _root_.Px.http3.CapsuleDecoder.with_policy.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : (Option Aeneas.Std.U64)} {x2 : Bool}   :
    Refines Γ H (_root_.http3.CapsuleDecoder.with_policy x0 x1 x2) (Px.http3.CapsuleDecoder.with_policy x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http3.CapsuleDecoder.with_policy Px.http3.CapsuleDecoder.with_policy; prefine
theorem _root_.Px.http3.CapsuleDecoder.new.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http3.CapsuleDecoder.new x0) (Px.http3.CapsuleDecoder.new x0) (Ok .none .none H) := by
  unfold _root_.http3.CapsuleDecoder.new Px.http3.CapsuleDecoder.new; prefine
theorem _root_.Px.http3.bytes_from_array.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array Aeneas.Std.U8)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.bytes_from_array x0) (Px.http3.bytes_from_array y0) (Ok .none .none H) := by
  unfold _root_.http3.bytes_from_array Px.http3.bytes_from_array; prefine
theorem _root_.Px.http3.CapsuleDecoder.take_header_byte.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {x1 : Aeneas.Std.U8} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.CapsuleDecoder.take_header_byte x0 x1) (Px.http3.CapsuleDecoder.take_header_byte y0 x1) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.take_header_byte Px.http3.CapsuleDecoder.take_header_byte; prefine
theorem _root_.Px.http3.CapsuleDecoder.append_payload.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.http3.CapsuleDecoder.append_payload x0 x1 x2 x3) (Px.http3.CapsuleDecoder.append_payload y0 y1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.append_payload Px.http3.CapsuleDecoder.append_payload; prefine
theorem _root_.Px.http3.CapsuleDecoder.take_step.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.http3.CapsuleDecoder.take_step x0 x1 x2) (Px.http3.CapsuleDecoder.take_step y0 y1 x2) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.take_step Px.http3.CapsuleDecoder.take_step; prefine
theorem _root_.Px.http3.CapsuleDecoder.take_capsules.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.http3.CapsuleDecoder.take_capsules x0 x1) (Px.http3.CapsuleDecoder.take_capsules y0 y1) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.take_capsules Px.http3.CapsuleDecoder.take_capsules; prefine
theorem _root_.Px.http3.CapsuleDecoder.feed_one.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.http3.CapsuleDecoder.feed_one x0 x1 x2) (Px.http3.CapsuleDecoder.feed_one y0 y1 x2) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.feed_one Px.http3.CapsuleDecoder.feed_one; set_option prefine.weak true in prefine
theorem _root_.Px.http3.CapsuleDecoder.feed.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.http3.CapsuleDecoder.feed x0 x1) (Px.http3.CapsuleDecoder.feed y0 y1) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.feed Px.http3.CapsuleDecoder.feed; prefine
theorem _root_.Px.http3.CapsuleDecoder.finish.ref {H : Heap} {F0 : Locs} {x0 : _root_.http3.CapsuleDecoder} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.CapsuleDecoder.finish x0) (Px.http3.CapsuleDecoder.finish y0) (Ok F0 F0 H) := by
  unfold _root_.http3.CapsuleDecoder.finish Px.http3.CapsuleDecoder.finish; prefine
theorem _root_.Px.http3.accept_control_frame.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.http3.accept_control_frame x0 x1) (Px.http3.accept_control_frame x0 x1) (Ok .none .none H) := by
  unfold _root_.http3.accept_control_frame Px.http3.accept_control_frame; prefine
theorem _root_.Px.http3.is_forbidden_h2_frame_type.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.http3.is_forbidden_h2_frame_type x0) (Px.http3.is_forbidden_h2_frame_type x0) (Ok .none .none H) := by
  unfold _root_.http3.is_forbidden_h2_frame_type Px.http3.is_forbidden_h2_frame_type; prefine
theorem _root_.Px.http3.is_reserved_h2_setting_id.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.http3.is_reserved_h2_setting_id x0) (Px.http3.is_reserved_h2_setting_id x0) (Ok .none .none H) := by
  unfold _root_.http3.is_reserved_h2_setting_id Px.http3.is_reserved_h2_setting_id; prefine
theorem _root_.Px.http3.field_section_add_size.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http3.field_section_add_size x0 x1 x2 x3 x4 x5) (Px.http3.field_section_add_size x0 x1 x2 x3 x4 x5) (Ok .none .none H) := by
  unfold _root_.http3.field_section_add_size Px.http3.field_section_add_size; prefine
theorem _root_.Px.http3.qpack_static_table.ref {H : Heap}    :
    Refines Γ H (_root_.http3.qpack_static_table) (Px.http3.qpack_static_table) (Ok .none .none H) := by
  unfold _root_.http3.qpack_static_table Px.http3.qpack_static_table; prefine
theorem _root_.Px.http3.static_index_valid.ref {H : Heap} {F0 : Locs} {x0 : (Pion.ImmArray _root_.http3.StaticEntry)} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.static_index_valid x0 x1) (Px.http3.static_index_valid y0 x1) (Ok .none .none H) := by
  unfold _root_.http3.static_index_valid Px.http3.static_index_valid; prefine
theorem _root_.Px.http3.qpack_static_lookup.ref {H : Heap} {F0 : Locs} {x0 : (Pion.ImmArray _root_.http3.StaticEntry)} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.http3.qpack_static_lookup x0 x1) (Px.http3.qpack_static_lookup y0 x1) (Ok .none .none H) := by
  unfold _root_.http3.qpack_static_lookup Px.http3.qpack_static_lookup; prefine
theorem _root_.Px.http3.bytes_equal.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.http3.bytes_equal x0 x1) (Px.http3.bytes_equal y0 y1) (Ok .none .none H) := by
  unfold _root_.http3.bytes_equal Px.http3.bytes_equal; prefine
end Ref
