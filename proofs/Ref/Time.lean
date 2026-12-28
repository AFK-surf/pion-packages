import Reps.Time
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.time.min_epoch_days.eq_pure : Px.time.min_epoch_days = pure _root_.time.min_epoch_days := by
  first | rfl | (unfold Px.time.min_epoch_days _root_.time.min_epoch_days; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.time.max_epoch_days.eq_pure : Px.time.max_epoch_days = pure _root_.time.max_epoch_days := by
  first | rfl | (unfold Px.time.max_epoch_days _root_.time.max_epoch_days; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.time.i64_max.eq_pure : Px.time.i64_max = pure _root_.time.i64_max := by
  first | rfl | (unfold Px.time.i64_max _root_.time.i64_max; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.time.is_leap_year.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.time.is_leap_year x0) (Px.time.is_leap_year x0) (Ok .none .none H) := by
  unfold _root_.time.is_leap_year Px.time.is_leap_year; prefine
theorem _root_.Px.time.days_in_month_of.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.time.days_in_month_of x0 x1) (Px.time.days_in_month_of x0 x1) (Ok .none .none H) := by
  unfold _root_.time.days_in_month_of Px.time.days_in_month_of; prefine
theorem _root_.Px.time.TimeError.new.ref {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} {F1 : Locs} {x1 : String} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.time.TimeError.new x0 x1) (Px.time.TimeError.new y0 y1) (Ok .none .none H) := by
  unfold _root_.time.TimeError.new Px.time.TimeError.new; prefine
theorem _root_.Px.time.Date.from_epoch_days.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.time.Date.from_epoch_days x0) (Px.time.Date.from_epoch_days x0) (Ok .none .none H) := by
  unfold _root_.time.Date.from_epoch_days Px.time.Date.from_epoch_days; prefine
theorem _root_.Px.time.Date.to_epoch_days.ref {H : Heap} {x0 : _root_.time.Date}   :
    Refines Γ H (_root_.time.Date.to_epoch_days x0) (Px.time.Date.to_epoch_days x0) (Ok .none .none H) := by
  unfold _root_.time.Date.to_epoch_days Px.time.Date.to_epoch_days; prefine
theorem _root_.Px.time.Date.cmp.ref {H : Heap} {x0 : _root_.time.Date} {x1 : _root_.time.Date}   :
    Refines Γ H (_root_.time.Date.cmp x0 x1) (Px.time.Date.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.time.Date.cmp Px.time.Date.cmp; prefine
theorem _root_.Px.time.Time.to_second_of_day.ref {H : Heap} {x0 : _root_.time.Time}   :
    Refines Γ H (_root_.time.Time.to_second_of_day x0) (Px.time.Time.to_second_of_day x0) (Ok .none .none H) := by
  unfold _root_.time.Time.to_second_of_day Px.time.Time.to_second_of_day; prefine
theorem _root_.Px.time.Time.cmp.ref {H : Heap} {x0 : _root_.time.Time} {x1 : _root_.time.Time}   :
    Refines Γ H (_root_.time.Time.cmp x0 x1) (Px.time.Time.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.time.Time.cmp Px.time.Time.cmp; prefine
theorem _root_.Px.time.DateTime.cmp.ref {H : Heap} {x0 : _root_.time.DateTime} {x1 : _root_.time.DateTime}   :
    Refines Γ H (_root_.time.DateTime.cmp x0 x1) (Px.time.DateTime.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.time.DateTime.cmp Px.time.DateTime.cmp; prefine
theorem _root_.Px.time.checked_add_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.time.checked_add_i64 x0 x1) (Px.time.checked_add_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.time.checked_add_i64 Px.time.checked_add_i64; prefine
theorem _root_.Px.time.checked_sub_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.time.checked_sub_i64 x0 x1) (Px.time.checked_sub_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.time.checked_sub_i64 Px.time.checked_sub_i64; prefine
theorem _root_.Px.time.Timestamp.cmp.ref {H : Heap} {x0 : _root_.time.Timestamp} {x1 : _root_.time.Timestamp}   :
    Refines Γ H (_root_.time.Timestamp.cmp x0 x1) (Px.time.Timestamp.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.time.Timestamp.cmp Px.time.Timestamp.cmp; prefine
theorem _root_.Px.time.SignedDuration.new.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.time.SignedDuration.new x0 x1) (Px.time.SignedDuration.new x0 x1) (Ok .none .none H) := by
  unfold _root_.time.SignedDuration.new Px.time.SignedDuration.new; prefine
theorem _root_.Px.time.SignedDuration.checked_neg.ref {H : Heap} {x0 : _root_.time.SignedDuration}   :
    Refines Γ H (_root_.time.SignedDuration.checked_neg x0) (Px.time.SignedDuration.checked_neg x0) (Ok .none .none H) := by
  unfold _root_.time.SignedDuration.checked_neg Px.time.SignedDuration.checked_neg; prefine
theorem _root_.Px.time.SignedDuration.checked_add.ref {H : Heap} {x0 : _root_.time.SignedDuration} {x1 : _root_.time.SignedDuration}   :
    Refines Γ H (_root_.time.SignedDuration.checked_add x0 x1) (Px.time.SignedDuration.checked_add x0 x1) (Ok .none .none H) := by
  unfold _root_.time.SignedDuration.checked_add Px.time.SignedDuration.checked_add; prefine
theorem _root_.Px.time.SignedDuration.checked_sub.ref {H : Heap} {x0 : _root_.time.SignedDuration} {x1 : _root_.time.SignedDuration}   :
    Refines Γ H (_root_.time.SignedDuration.checked_sub x0 x1) (Px.time.SignedDuration.checked_sub x0 x1) (Ok .none .none H) := by
  unfold _root_.time.SignedDuration.checked_sub Px.time.SignedDuration.checked_sub; prefine
theorem _root_.Px.time.SignedDuration.cmp.ref {H : Heap} {x0 : _root_.time.SignedDuration} {x1 : _root_.time.SignedDuration}   :
    Refines Γ H (_root_.time.SignedDuration.cmp x0 x1) (Px.time.SignedDuration.cmp x0 x1) (Ok .none .none H) := by
  unfold _root_.time.SignedDuration.cmp Px.time.SignedDuration.cmp; prefine
end Ref
