import Reps.Protobuf
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.protobuf.wire_type_code.ref {H : Heap} {x0 : _root_.protobuf.WireType}   :
    Refines Γ H (_root_.protobuf.wire_type_code x0) (Px.protobuf.wire_type_code x0) (Ok .none .none H) := by
  unfold _root_.protobuf.wire_type_code Px.protobuf.wire_type_code; prefine
theorem _root_.Px.protobuf.wire_type_from_code.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.protobuf.wire_type_from_code x0) (Px.protobuf.wire_type_from_code x0) (Ok .none .none H) := by
  unfold _root_.protobuf.wire_type_from_code Px.protobuf.wire_type_from_code; prefine
theorem _root_.Px.protobuf.zigzag_encode_i32.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.protobuf.zigzag_encode_i32 x0) (Px.protobuf.zigzag_encode_i32 x0) (Ok .none .none H) := by
  unfold _root_.protobuf.zigzag_encode_i32 Px.protobuf.zigzag_encode_i32; prefine
theorem _root_.Px.protobuf.zigzag_decode_i32.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.protobuf.zigzag_decode_i32 x0) (Px.protobuf.zigzag_decode_i32 x0) (Ok .none .none H) := by
  unfold _root_.protobuf.zigzag_decode_i32 Px.protobuf.zigzag_decode_i32; prefine
theorem _root_.Px.protobuf.zigzag_encode_i64.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.protobuf.zigzag_encode_i64 x0) (Px.protobuf.zigzag_encode_i64 x0) (Ok .none .none H) := by
  unfold _root_.protobuf.zigzag_encode_i64 Px.protobuf.zigzag_encode_i64; prefine
theorem _root_.Px.protobuf.zigzag_decode_i64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.protobuf.zigzag_decode_i64 x0) (Px.protobuf.zigzag_decode_i64 x0) (Ok .none .none H) := by
  unfold _root_.protobuf.zigzag_decode_i64 Px.protobuf.zigzag_decode_i64; prefine
theorem _root_.Px.protobuf.varint_len_u64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.protobuf.varint_len_u64 x0) (Px.protobuf.varint_len_u64 x0) (Ok .none .none H) := by
  unfold _root_.protobuf.varint_len_u64 Px.protobuf.varint_len_u64; prefine
theorem _root_.Px.protobuf.encode_tag_raw.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : _root_.protobuf.WireType}   :
    Refines Γ H (_root_.protobuf.encode_tag_raw x0 x1) (Px.protobuf.encode_tag_raw x0 x1) (Ok .none .none H) := by
  unfold _root_.protobuf.encode_tag_raw Px.protobuf.encode_tag_raw; prefine
theorem _root_.Px.protobuf.decode_tag_wire_type.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.protobuf.decode_tag_wire_type x0) (Px.protobuf.decode_tag_wire_type x0) (Ok .none .none H) := by
  unfold _root_.protobuf.decode_tag_wire_type Px.protobuf.decode_tag_wire_type; prefine
theorem _root_.Px.protobuf.decode_tag_field_num.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.protobuf.decode_tag_field_num x0) (Px.protobuf.decode_tag_field_num x0) (Ok .none .none H) := by
  unfold _root_.protobuf.decode_tag_field_num Px.protobuf.decode_tag_field_num; prefine
end Ref
