import Reps.Effect
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.effect.ring_next_cap.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.ring_next_cap x0) (Px.effect.ring_next_cap x0) (Ok .none .none H) := by
  unfold _root_.effect.ring_next_cap Px.effect.ring_next_cap; prefine
theorem _root_.Px.effect.ring_slot_add.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}  (hz : DivOk (Pion.I32.add x0 x1) x2) :
    Refines Γ H (_root_.effect.ring_slot_add x0 x1 x2) (Px.effect.ring_slot_add x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.effect.ring_slot_add Px.effect.ring_slot_add; prefine
theorem _root_.Px.effect.ring_slot_prev.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}  (hz : DivOk (Pion.I32.add (Pion.I32.sub x0 1#i32) x1) x1) :
    Refines Γ H (_root_.effect.ring_slot_prev x0 x1) (Px.effect.ring_slot_prev x0 x1) (Ok .none .none H) := by
  unfold _root_.effect.ring_slot_prev Px.effect.ring_slot_prev; prefine
theorem _root_.Px.effect.rng_init_state.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.rng_init_state x0) (Px.effect.rng_init_state x0) (Ok .none .none H) := by
  unfold _root_.effect.rng_init_state Px.effect.rng_init_state; prefine
theorem _root_.Px.effect.rng_step_u32.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.effect.rng_step_u32 x0) (Px.effect.rng_step_u32 x0) (Ok .none .none H) := by
  unfold _root_.effect.rng_step_u32 Px.effect.rng_step_u32; prefine
theorem _root_.Px.effect.rng_below_val.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.rng_below_val x0 x1) (Px.effect.rng_below_val x0 x1) (Ok .none .none H) := by
  unfold _root_.effect.rng_below_val Px.effect.rng_below_val; prefine
theorem _root_.Px.effect.timer_before.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.timer_before x0 x1 x2 x3) (Px.effect.timer_before x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.effect.timer_before Px.effect.timer_before; prefine
theorem _root_.Px.effect.heap_parent.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.heap_parent x0) (Px.effect.heap_parent x0) (Ok .none .none H) := by
  unfold _root_.effect.heap_parent Px.effect.heap_parent; prefine
theorem _root_.Px.effect.heap_left.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.heap_left x0) (Px.effect.heap_left x0) (Ok .none .none H) := by
  unfold _root_.effect.heap_left Px.effect.heap_left; prefine
theorem _root_.Px.effect.heap_right.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.heap_right x0) (Px.effect.heap_right x0) (Ok .none .none H) := by
  unfold _root_.effect.heap_right Px.effect.heap_right; prefine
theorem _root_.Px.effect.heap_sift_up_should_swap.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.heap_sift_up_should_swap x0 x1 x2 x3) (Px.effect.heap_sift_up_should_swap x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.effect.heap_sift_up_should_swap Px.effect.heap_sift_up_should_swap; prefine
theorem _root_.Px.effect.heap_sift_down_pick.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I32} {x4 : Bool} {x5 : Aeneas.Std.I64} {x6 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.effect.heap_sift_down_pick x0 x1 x2 x3 x4 x5 x6) (Px.effect.heap_sift_down_pick x0 x1 x2 x3 x4 x5 x6) (Ok .none .none H) := by
  unfold _root_.effect.heap_sift_down_pick Px.effect.heap_sift_down_pick; prefine
end Ref
