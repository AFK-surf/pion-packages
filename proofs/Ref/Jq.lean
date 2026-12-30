import Reps.Jq
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.jq.hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.hex_val x0) (Px.jq.hex_val x0) (Ok .none .none H) := by
  unfold _root_.jq.hex_val Px.jq.hex_val; prefine
theorem _root_.Px.jq.sanitize_utf8_cp.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.sanitize_utf8_cp x0) (Px.jq.sanitize_utf8_cp x0) (Ok .none .none H) := by
  unfold _root_.jq.sanitize_utf8_cp Px.jq.sanitize_utf8_cp; prefine
theorem _root_.Px.jq.is_high_surrogate.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.is_high_surrogate x0) (Px.jq.is_high_surrogate x0) (Ok .none .none H) := by
  unfold _root_.jq.is_high_surrogate Px.jq.is_high_surrogate; prefine
theorem _root_.Px.jq.is_low_surrogate.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.is_low_surrogate x0) (Px.jq.is_low_surrogate x0) (Ok .none .none H) := by
  unfold _root_.jq.is_low_surrogate Px.jq.is_low_surrogate; prefine
theorem _root_.Px.jq.decode_surrogate_pair.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.decode_surrogate_pair x0 x1) (Px.jq.decode_surrogate_pair x0 x1) (Ok .none .none H) := by
  unfold _root_.jq.decode_surrogate_pair Px.jq.decode_surrogate_pair; prefine
theorem _root_.Px.jq.clamp_slice_idx.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.clamp_slice_idx x0 x1) (Px.jq.clamp_slice_idx x0 x1) (Ok .none .none H) := by
  unfold _root_.jq.clamp_slice_idx Px.jq.clamp_slice_idx; prefine
theorem _root_.Px.jq.clamp_slice_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jq.clamp_slice_i64 x0 x1) (Px.jq.clamp_slice_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.jq.clamp_slice_i64 Px.jq.clamp_slice_i64; prefine
end Ref
