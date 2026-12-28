import Reps.Graph
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.graph.forward_half_edge.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.graph.forward_half_edge x0) (Px.graph.forward_half_edge x0) (Ok .none .none H) := by
  unfold _root_.graph.forward_half_edge Px.graph.forward_half_edge; prefine
theorem _root_.Px.graph.residual_twin.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.graph.residual_twin x0) (Px.graph.residual_twin x0) (Ok .none .none H) := by
  unfold _root_.graph.residual_twin Px.graph.residual_twin; prefine
theorem _root_.Px.graph.heap_parent.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.graph.heap_parent x0) (Px.graph.heap_parent x0) (Ok .none .none H) := by
  unfold _root_.graph.heap_parent Px.graph.heap_parent; prefine
theorem _root_.Px.graph.heap_left_child.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.graph.heap_left_child x0) (Px.graph.heap_left_child x0) (Ok .none .none H) := by
  unfold _root_.graph.heap_left_child Px.graph.heap_left_child; prefine
theorem _root_.Px.graph.i64_to_radix_key.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.graph.i64_to_radix_key x0) (Px.graph.i64_to_radix_key x0) (Ok .none .none H) := by
  unfold _root_.graph.i64_to_radix_key Px.graph.i64_to_radix_key; prefine
theorem _root_.Px.graph.fits_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.graph.fits_i64 x0 x1) (Px.graph.fits_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.graph.fits_i64 Px.graph.fits_i64; prefine
theorem _root_.Px.graph.i64_sign_hi.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.graph.i64_sign_hi x0) (Px.graph.i64_sign_hi x0) (Ok .none .none H) := by
  unfold _root_.graph.i64_sign_hi Px.graph.i64_sign_hi; prefine
theorem _root_.Px.graph.i128_add_carry.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.graph.i128_add_carry x0 x1) (Px.graph.i128_add_carry x0 x1) (Ok .none .none H) := by
  unfold _root_.graph.i128_add_carry Px.graph.i128_add_carry; prefine
theorem _root_.Px.graph.i128_lt.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.graph.i128_lt x0 x1 x2 x3) (Px.graph.i128_lt x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.graph.i128_lt Px.graph.i128_lt; prefine
theorem _root_.Px.graph.checked_add_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.graph.checked_add_i64 x0 x1) (Px.graph.checked_add_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.graph.checked_add_i64 Px.graph.checked_add_i64; prefine
end Ref
