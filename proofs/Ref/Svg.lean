import Reps.Svg
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.svg.hex_nibble_code.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.hex_nibble_code x0) (Px.svg.hex_nibble_code x0) (Ok .none .none H) := by
  unfold _root_.svg.hex_nibble_code Px.svg.hex_nibble_code; prefine
theorem _root_.Px.svg.clamp_u8_int.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.clamp_u8_int x0) (Px.svg.clamp_u8_int x0) (Ok .none .none H) := by
  unfold _root_.svg.clamp_u8_int Px.svg.clamp_u8_int; prefine
theorem _root_.Px.svg.hex_pair_to_byte.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.hex_pair_to_byte x0 x1) (Px.svg.hex_pair_to_byte x0 x1) (Ok .none .none H) := by
  unfold _root_.svg.hex_pair_to_byte Px.svg.hex_pair_to_byte; prefine
theorem _root_.Px.svg.is_svg_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_svg_ws x0) (Px.svg.is_svg_ws x0) (Ok .none .none H) := by
  unfold _root_.svg.is_svg_ws Px.svg.is_svg_ws; prefine
theorem _root_.Px.svg.is_xml_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_xml_ws x0) (Px.svg.is_xml_ws x0) (Ok .none .none H) := by
  unfold _root_.svg.is_xml_ws Px.svg.is_xml_ws; prefine
theorem _root_.Px.svg.is_ascii_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_ascii_digit x0) (Px.svg.is_ascii_digit x0) (Ok .none .none H) := by
  unfold _root_.svg.is_ascii_digit Px.svg.is_ascii_digit; prefine
theorem _root_.Px.svg.hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.hex_val x0) (Px.svg.hex_val x0) (Ok .none .none H) := by
  unfold _root_.svg.hex_val Px.svg.hex_val; prefine
theorem _root_.Px.svg.is_number_start.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_number_start x0) (Px.svg.is_number_start x0) (Ok .none .none H) := by
  unfold _root_.svg.is_number_start Px.svg.is_number_start; prefine
theorem _root_.Px.svg.is_path_moveto.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_path_moveto x0) (Px.svg.is_path_moveto x0) (Ok .none .none H) := by
  unfold _root_.svg.is_path_moveto Px.svg.is_path_moveto; prefine
theorem _root_.Px.svg.is_path_closepath.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_path_closepath x0) (Px.svg.is_path_closepath x0) (Ok .none .none H) := by
  unfold _root_.svg.is_path_closepath Px.svg.is_path_closepath; prefine
theorem _root_.Px.svg.is_ident_char.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.svg.is_ident_char x0) (Px.svg.is_ident_char x0) (Ok .none .none H) := by
  unfold _root_.svg.is_ident_char Px.svg.is_ident_char; prefine
end Ref
