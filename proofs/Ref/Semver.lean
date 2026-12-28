import Reps.Semver
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.semver.cmp_core.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64} {x4 : Aeneas.Std.U64} {x5 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.semver.cmp_core x0 x1 x2 x3 x4 x5) (Px.semver.cmp_core x0 x1 x2 x3 x4 x5) (Ok .none .none H) := by
  unfold _root_.semver.cmp_core Px.semver.cmp_core; prefine
theorem _root_.Px.semver.cmp_pre_segment_order.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32} {x2 : Bool} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.semver.cmp_pre_segment_order x0 x1 x2 x3 x4) (Px.semver.cmp_pre_segment_order x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.semver.cmp_pre_segment_order Px.semver.cmp_pre_segment_order; prefine
theorem _root_.Px.semver.cmp_precedence_core.ref {H : Heap} {F0 : Locs} {x0 : _root_.semver.Version} {y0 : _} {F1 : Locs} {x1 : _root_.semver.Version} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.semver.cmp_precedence_core x0 x1) (Px.semver.cmp_precedence_core y0 y1) (Ok .none .none H) := by
  unfold _root_.semver.cmp_precedence_core Px.semver.cmp_precedence_core; prefine
theorem _root_.Px.semver.matches_release.ref {H : Heap} {F0 : Locs} {x0 : _root_.semver.Comparator} {y0 : _} {F1 : Locs} {x1 : _root_.semver.Version} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.semver.matches_release x0 x1) (Px.semver.matches_release y0 y1) (Ok .none .none H) := by
  unfold _root_.semver.matches_release Px.semver.matches_release; prefine
theorem _root_.Px.semver.pre_is_compatible.ref {H : Heap} {F0 : Locs} {x0 : _root_.semver.Comparator} {y0 : _} {F1 : Locs} {x1 : _root_.semver.Version} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.semver.pre_is_compatible x0 x1) (Px.semver.pre_is_compatible y0 y1) (Ok .none .none H) := by
  unfold _root_.semver.pre_is_compatible Px.semver.pre_is_compatible; prefine
end Ref
