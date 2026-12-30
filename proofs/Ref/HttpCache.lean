import Reps.HttpCache
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.http_cache.is_leap_year.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http_cache.is_leap_year x0) (Px.http_cache.is_leap_year x0) (Ok .none .none H) := by
  unfold _root_.http_cache.is_leap_year Px.http_cache.is_leap_year; prefine
theorem _root_.Px.http_cache.days_in_month.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http_cache.days_in_month x0 x1) (Px.http_cache.days_in_month x0 x1) (Ok .none .none H) := by
  unfold _root_.http_cache.days_in_month Px.http_cache.days_in_month; prefine
theorem _root_.Px.http_cache.clamped_add_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http_cache.clamped_add_i64 x0 x1) (Px.http_cache.clamped_add_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.http_cache.clamped_add_i64 Px.http_cache.clamped_add_i64; prefine
theorem _root_.Px.http_cache.clamped_sub_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http_cache.clamped_sub_i64 x0 x1) (Px.http_cache.clamped_sub_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.http_cache.clamped_sub_i64 Px.http_cache.clamped_sub_i64; prefine
theorem _root_.Px.http_cache.compute_initial_age_core.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http_cache.compute_initial_age_core x0 x1 x2 x3) (Px.http_cache.compute_initial_age_core x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.http_cache.compute_initial_age_core Px.http_cache.compute_initial_age_core; prefine
theorem _root_.Px.http_cache.compute_current_age_core.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http_cache.compute_current_age_core x0 x1 x2) (Px.http_cache.compute_current_age_core x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http_cache.compute_current_age_core Px.http_cache.compute_current_age_core; prefine
theorem _root_.Px.http_cache.is_heuristically_cacheable_status.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http_cache.is_heuristically_cacheable_status x0) (Px.http_cache.is_heuristically_cacheable_status x0) (Ok .none .none H) := by
  unfold _root_.http_cache.is_heuristically_cacheable_status Px.http_cache.is_heuristically_cacheable_status; prefine
theorem _root_.Px.http_cache.is_understood_status.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http_cache.is_understood_status x0) (Px.http_cache.is_understood_status x0) (Ok .none .none H) := by
  unfold _root_.http_cache.is_understood_status Px.http_cache.is_understood_status; prefine
end Ref
