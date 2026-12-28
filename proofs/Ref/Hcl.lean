import Reps.Hcl
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.hcl.is_hcl_ident_start.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.is_hcl_ident_start x0) (Px.hcl.is_hcl_ident_start x0) (Ok .none .none H) := by
  unfold _root_.hcl.is_hcl_ident_start Px.hcl.is_hcl_ident_start; prefine
theorem _root_.Px.hcl.is_hcl_ident_cont.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.is_hcl_ident_cont x0) (Px.hcl.is_hcl_ident_cont x0) (Ok .none .none H) := by
  unfold _root_.hcl.is_hcl_ident_cont Px.hcl.is_hcl_ident_cont; prefine
theorem _root_.Px.hcl.is_hcl_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.is_hcl_digit x0) (Px.hcl.is_hcl_digit x0) (Ok .none .none H) := by
  unfold _root_.hcl.is_hcl_digit Px.hcl.is_hcl_digit; prefine
theorem _root_.Px.hcl.hcl_hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.hcl_hex_val x0) (Px.hcl.hcl_hex_val x0) (Ok .none .none H) := by
  unfold _root_.hcl.hcl_hex_val Px.hcl.hcl_hex_val; prefine
theorem _root_.Px.hcl.hcl_effective_max_depth.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.hcl_effective_max_depth x0) (Px.hcl.hcl_effective_max_depth x0) (Ok .none .none H) := by
  unfold _root_.hcl.hcl_effective_max_depth Px.hcl.hcl_effective_max_depth; prefine
theorem _root_.Px.hcl.is_unicode_space.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.is_unicode_space x0) (Px.hcl.is_unicode_space x0) (Ok .none .none H) := by
  unfold _root_.hcl.is_unicode_space Px.hcl.is_unicode_space; prefine
theorem _root_.Px.hcl.unicode_cp_to_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.unicode_cp_to_lower x0) (Px.hcl.unicode_cp_to_lower x0) (Ok .none .none H) := by
  unfold _root_.hcl.unicode_cp_to_lower Px.hcl.unicode_cp_to_lower; prefine
theorem _root_.Px.hcl.unicode_cp_to_upper.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hcl.unicode_cp_to_upper x0) (Px.hcl.unicode_cp_to_upper x0) (Ok .none .none H) := by
  unfold _root_.hcl.unicode_cp_to_upper Px.hcl.unicode_cp_to_upper; prefine
end Ref
