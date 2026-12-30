import Reps.Sha3
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.sha3.keccak_f1600.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.U64)} {y0 : _} {F1 : Locs} {x1 : (Pion.ImmArray Aeneas.Std.U64)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.sha3.keccak_f1600 x0 x1) (Px.sha3.keccak_f1600 y0 y1) (Ok F0 F0 H) := by
  unfold _root_.sha3.keccak_f1600 Px.sha3.keccak_f1600; prefine
end Ref
