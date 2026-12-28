import Reps.Mime
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.mime.qp_hi_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.qp_hi_nibble x0) (Px.mime.qp_hi_nibble x0) (Ok .none .none H) := by
  unfold _root_.mime.qp_hi_nibble Px.mime.qp_hi_nibble; prefine
theorem _root_.Px.mime.qp_lo_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.qp_lo_nibble x0) (Px.mime.qp_lo_nibble x0) (Ok .none .none H) := by
  unfold _root_.mime.qp_lo_nibble Px.mime.qp_lo_nibble; prefine
theorem _root_.Px.mime.qp_pack_hex_byte.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.qp_pack_hex_byte x0 x1) (Px.mime.qp_pack_hex_byte x0 x1) (Ok .none .none H) := by
  unfold _root_.mime.qp_pack_hex_byte Px.mime.qp_pack_hex_byte; prefine
theorem _root_.Px.mime.qp_decode_allowed_literal.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.qp_decode_allowed_literal x0) (Px.mime.qp_decode_allowed_literal x0) (Ok .none .none H) := by
  unfold _root_.mime.qp_decode_allowed_literal Px.mime.qp_decode_allowed_literal; prefine
theorem _root_.Px.mime.qp_encode_is_literal.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.mime.qp_encode_is_literal x0 x1) (Px.mime.qp_encode_is_literal x0 x1) (Ok .none .none H) := by
  unfold _root_.mime.qp_encode_is_literal Px.mime.qp_encode_is_literal; prefine
theorem _root_.Px.mime.qp_needs_soft_wrap.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.qp_needs_soft_wrap x0 x1) (Px.mime.qp_needs_soft_wrap x0 x1) (Ok .none .none H) := by
  unfold _root_.mime.qp_needs_soft_wrap Px.mime.qp_needs_soft_wrap; prefine
theorem _root_.Px.mime.is_tchar_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.is_tchar_byte x0) (Px.mime.is_tchar_byte x0) (Ok .none .none H) := by
  unfold _root_.mime.is_tchar_byte Px.mime.is_tchar_byte; prefine
theorem _root_.Px.mime.is_attr_char_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.is_attr_char_byte x0) (Px.mime.is_attr_char_byte x0) (Ok .none .none H) := by
  unfold _root_.mime.is_attr_char_byte Px.mime.is_attr_char_byte; prefine
theorem _root_.Px.mime.is_bchar_nospace_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.is_bchar_nospace_byte x0) (Px.mime.is_bchar_nospace_byte x0) (Ok .none .none H) := by
  unfold _root_.mime.is_bchar_nospace_byte Px.mime.is_bchar_nospace_byte; prefine
theorem _root_.Px.mime.hex_nibble_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.hex_nibble_val x0) (Px.mime.hex_nibble_val x0) (Ok .none .none H) := by
  unfold _root_.mime.hex_nibble_val Px.mime.hex_nibble_val; prefine
theorem _root_.Px.mime.hex_upper_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.hex_upper_digit x0) (Px.mime.hex_upper_digit x0) (Ok .none .none H) := by
  unfold _root_.mime.hex_upper_digit Px.mime.hex_upper_digit; prefine
theorem _root_.Px.mime.ascii_lower_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mime.ascii_lower_byte x0) (Px.mime.ascii_lower_byte x0) (Ok .none .none H) := by
  unfold _root_.mime.ascii_lower_byte Px.mime.ascii_lower_byte; prefine
end Ref
