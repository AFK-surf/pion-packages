import Reps.Jsonpath
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.jsonpath.rfc9535_normalize_index.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_normalize_index x0 x1) (Px.jsonpath.rfc9535_normalize_index x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_normalize_index Px.jsonpath.rfc9535_normalize_index; prefine
theorem _root_.Px.jsonpath.rfc9535_default_slice_start.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_default_slice_start x0 x1) (Px.jsonpath.rfc9535_default_slice_start x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_default_slice_start Px.jsonpath.rfc9535_default_slice_start; prefine
theorem _root_.Px.jsonpath.rfc9535_default_slice_end.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_default_slice_end x0 x1) (Px.jsonpath.rfc9535_default_slice_end x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_default_slice_end Px.jsonpath.rfc9535_default_slice_end; prefine
theorem _root_.Px.jsonpath.rfc9535_clamp_pos_slice.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_clamp_pos_slice x0 x1) (Px.jsonpath.rfc9535_clamp_pos_slice x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_clamp_pos_slice Px.jsonpath.rfc9535_clamp_pos_slice; prefine
theorem _root_.Px.jsonpath.rfc9535_clamp_neg_slice.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_clamp_neg_slice x0 x1) (Px.jsonpath.rfc9535_clamp_neg_slice x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_clamp_neg_slice Px.jsonpath.rfc9535_clamp_neg_slice; prefine
theorem _root_.Px.jsonpath.is_rfc9535_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jsonpath.is_rfc9535_ws x0) (Px.jsonpath.is_rfc9535_ws x0) (Ok .none .none H) := by
  unfold _root_.jsonpath.is_rfc9535_ws Px.jsonpath.is_rfc9535_ws; prefine
theorem _root_.Px.jsonpath.is_name_first.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jsonpath.is_name_first x0) (Px.jsonpath.is_name_first x0) (Ok .none .none H) := by
  unfold _root_.jsonpath.is_name_first Px.jsonpath.is_name_first; prefine
theorem _root_.Px.jsonpath.is_name_char.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jsonpath.is_name_char x0) (Px.jsonpath.is_name_char x0) (Ok .none .none H) := by
  unfold _root_.jsonpath.is_name_char Px.jsonpath.is_name_char; prefine
theorem _root_.Px.jsonpath.rfc9535_ijson_step_overflow.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jsonpath.rfc9535_ijson_step_overflow x0 x1) (Px.jsonpath.rfc9535_ijson_step_overflow x0 x1) (Ok .none .none H) := by
  unfold _root_.jsonpath.rfc9535_ijson_step_overflow Px.jsonpath.rfc9535_ijson_step_overflow; prefine
end Ref
