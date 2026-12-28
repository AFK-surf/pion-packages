import Reps.Cron
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.cron.MIN_YEAR.eq_pure : Px.cron.MIN_YEAR = pure _root_.cron.MIN_YEAR := by
  first | rfl | (unfold Px.cron.MIN_YEAR _root_.cron.MIN_YEAR; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.cron.MAX_YEAR.eq_pure : Px.cron.MAX_YEAR = pure _root_.cron.MAX_YEAR := by
  first | rfl | (unfold Px.cron.MAX_YEAR _root_.cron.MAX_YEAR; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.cron.MIN_UNIX_SECS.eq_pure : Px.cron.MIN_UNIX_SECS = pure _root_.cron.MIN_UNIX_SECS := by
  first | rfl | (unfold Px.cron.MIN_UNIX_SECS _root_.cron.MIN_UNIX_SECS; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.cron.MAX_UNIX_SECS.eq_pure : Px.cron.MAX_UNIX_SECS = pure _root_.cron.MAX_UNIX_SECS := by
  first | rfl | (unfold Px.cron.MAX_UNIX_SECS _root_.cron.MAX_UNIX_SECS; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.cron.is_leap_year.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cron.is_leap_year x0) (Px.cron.is_leap_year x0) (Ok .none .none H) := by
  unfold _root_.cron.is_leap_year Px.cron.is_leap_year; prefine
theorem _root_.Px.cron.days_in_month.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cron.days_in_month x0 x1) (Px.cron.days_in_month x0 x1) (Ok .none .none H) := by
  unfold _root_.cron.days_in_month Px.cron.days_in_month; prefine
theorem _root_.Px.cron.DateTime.is_valid.ref {H : Heap} {x0 : _root_.cron.DateTime}   :
    Refines Γ H (_root_.cron.DateTime.is_valid x0) (Px.cron.DateTime.is_valid x0) (Ok .none .none H) := by
  unfold _root_.cron.DateTime.is_valid Px.cron.DateTime.is_valid; prefine
theorem _root_.Px.cron.matches_fixed_fields.ref {H : Heap} {F0 : Locs} {x0 : _root_.cron.Cron} {y0 : _} {x1 : _root_.cron.DateTime} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.cron.matches_fixed_fields x0 x1) (Px.cron.matches_fixed_fields y0 x1) (Ok .none .none H) := by
  unfold _root_.cron.matches_fixed_fields Px.cron.matches_fixed_fields; prefine
theorem _root_.Px.cron.ctz64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cron.ctz64 x0) (Px.cron.ctz64 x0) (Ok .none .none H) := by
  unfold _root_.cron.ctz64 Px.cron.ctz64; prefine
theorem _root_.Px.cron.msb64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cron.msb64 x0) (Px.cron.msb64 x0) (Ok .none .none H) := by
  unfold _root_.cron.msb64 Px.cron.msb64; prefine
theorem _root_.Px.cron.next_set_bit.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cron.next_set_bit x0 x1) (Px.cron.next_set_bit x0 x1) (Ok .none .none H) := by
  unfold _root_.cron.next_set_bit Px.cron.next_set_bit; prefine
theorem _root_.Px.cron.prev_set_bit.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cron.prev_set_bit x0 x1) (Px.cron.prev_set_bit x0 x1) (Ok .none .none H) := by
  unfold _root_.cron.prev_set_bit Px.cron.prev_set_bit; prefine
theorem _root_.Px.cron.days_from_civil.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cron.days_from_civil x0 x1 x2) (Px.cron.days_from_civil x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.cron.days_from_civil Px.cron.days_from_civil; prefine
theorem _root_.Px.cron.civil_from_days.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.cron.civil_from_days x0) (Px.cron.civil_from_days x0) (Ok .none .none H) := by
  unfold _root_.cron.civil_from_days Px.cron.civil_from_days; prefine
theorem _root_.Px.cron.DateTime.from_unix_secs.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.cron.DateTime.from_unix_secs x0) (Px.cron.DateTime.from_unix_secs x0) (Ok .none .none H) := by
  unfold _root_.cron.DateTime.from_unix_secs Px.cron.DateTime.from_unix_secs; prefine
theorem _root_.Px.cron.DateTime.to_unix_secs.ref {H : Heap} {x0 : _root_.cron.DateTime}   :
    Refines Γ H (_root_.cron.DateTime.to_unix_secs x0) (Px.cron.DateTime.to_unix_secs x0) (Ok .none .none H) := by
  unfold _root_.cron.DateTime.to_unix_secs Px.cron.DateTime.to_unix_secs; prefine
theorem _root_.Px.cron.DateTime.cmp.ref {H : Heap} {x0 : _root_.cron.DateTime} {x1 : _root_.cron.DateTime}   :
    Refines Γ H (_root_.cron.DateTime.cmp x0 x1) (Px.cron.DateTime.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.cron.DateTime.cmp Px.cron.DateTime.cmp; prefine
end Ref
