import Reps.Regex
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.regex.dfa_look_holds.ref {H : Heap} {x0 : _root_.regex.LookKind} {x1 : Bool} {x2 : Bool} {x3 : Bool} {x4 : Bool} {x5 : Bool} {x6 : Bool}   :
    Refines Γ H (_root_.regex.dfa_look_holds x0 x1 x2 x3 x4 x5 x6) (Px.regex.dfa_look_holds x0 x1 x2 x3 x4 x5 x6) (Ok .none .none H) := by
  unfold _root_.regex.dfa_look_holds Px.regex.dfa_look_holds; prefine
theorem _root_.Px.regex.reverse_look_kind.ref {H : Heap} {x0 : _root_.regex.LookKind}   :
    Refines Γ H (_root_.regex.reverse_look_kind x0) (Px.regex.reverse_look_kind x0) (Ok .none .none H) := by
  unfold _root_.regex.reverse_look_kind Px.regex.reverse_look_kind; prefine
theorem _root_.Px.regex.onepass_can_compile.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.onepass_can_compile x0 x1 x2) (Px.regex.onepass_can_compile x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.regex.onepass_can_compile Px.regex.onepass_can_compile; prefine
theorem _root_.Px.regex.onepass_mask_add_slot.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.onepass_mask_add_slot x0 x1 x2) (Px.regex.onepass_mask_add_slot x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.regex.onepass_mask_add_slot Px.regex.onepass_mask_add_slot; prefine
theorem _root_.Px.regex.is_regex_ws_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.is_regex_ws_byte x0) (Px.regex.is_regex_ws_byte x0) (Ok .none .none H) := by
  unfold _root_.regex.is_regex_ws_byte Px.regex.is_regex_ws_byte; prefine
theorem _root_.Px.regex.hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.hex_val x0) (Px.regex.hex_val x0) (Ok .none .none H) := by
  unfold _root_.regex.hex_val Px.regex.hex_val; prefine
theorem _root_.Px.regex.pike_look_holds.ref {H : Heap} {x0 : _root_.regex.LookKind} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Bool} {x6 : Bool} {x7 : Bool}   :
    Refines Γ H (_root_.regex.pike_look_holds x0 x1 x2 x3 x4 x5 x6 x7) (Px.regex.pike_look_holds x0 x1 x2 x3 x4 x5 x6 x7) (Ok .none .none H) := by
  unfold _root_.regex.pike_look_holds Px.regex.pike_look_holds; prefine
theorem _root_.Px.regex.is_regex_meta_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.is_regex_meta_byte x0) (Px.regex.is_regex_meta_byte x0) (Ok .none .none H) := by
  unfold _root_.regex.is_regex_meta_byte Px.regex.is_regex_meta_byte; prefine
theorem _root_.Px.regex.captures_slot_valid.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.captures_slot_valid x0 x1) (Px.regex.captures_slot_valid x0 x1) (Ok .none .none H) := by
  unfold _root_.regex.captures_slot_valid Px.regex.captures_slot_valid; prefine
theorem _root_.Px.regex.is_utf8_cont_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.regex.is_utf8_cont_byte x0) (Px.regex.is_utf8_cont_byte x0) (Ok .none .none H) := by
  unfold _root_.regex.is_utf8_cont_byte Px.regex.is_utf8_cont_byte; prefine
theorem _root_.Px.regex.char_range_le.ref {H : Heap} {x0 : _root_.regex.CharRange} {x1 : _root_.regex.CharRange}   :
    Refines Γ H (_root_.regex.char_range_le x0 x1) (Px.regex.char_range_le x0 x1) (Ok .none .none H) := by
  unfold _root_.regex.char_range_le Px.regex.char_range_le; prefine
theorem _root_.Px.regex.char_range_intersect.ref {H : Heap} {x0 : _root_.regex.CharRange} {x1 : _root_.regex.CharRange}   :
    Refines Γ H (_root_.regex.char_range_intersect x0 x1) (Px.regex.char_range_intersect x0 x1) (Ok .none .none H) := by
  unfold _root_.regex.char_range_intersect Px.regex.char_range_intersect; prefine
theorem _root_.Px.regex.char_range_can_merge.ref {H : Heap} {x0 : _root_.regex.CharRange} {x1 : _root_.regex.CharRange}   :
    Refines Γ H (_root_.regex.char_range_can_merge x0 x1) (Px.regex.char_range_can_merge x0 x1) (Ok .none .none H) := by
  unfold _root_.regex.char_range_can_merge Px.regex.char_range_can_merge; prefine
theorem _root_.Px.regex.char_range_merge.ref {H : Heap} {x0 : _root_.regex.CharRange} {x1 : _root_.regex.CharRange}   :
    Refines Γ H (_root_.regex.char_range_merge x0 x1) (Px.regex.char_range_merge x0 x1) (Ok .none .none H) := by
  unfold _root_.regex.char_range_merge Px.regex.char_range_merge; prefine
end Ref
