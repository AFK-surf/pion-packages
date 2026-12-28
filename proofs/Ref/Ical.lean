import Reps.Ical
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.ical.epoch_day_weekday_mon0.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ical.epoch_day_weekday_mon0 x0) (Px.ical.epoch_day_weekday_mon0 x0) (Ok .none .none H) := by
  unfold _root_.ical.epoch_day_weekday_mon0 Px.ical.epoch_day_weekday_mon0; prefine
theorem _root_.Px.ical.floor_div_86400.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.ical.floor_div_86400 x0) (Px.ical.floor_div_86400 x0) (Ok .none .none H) := by
  unfold _root_.ical.floor_div_86400 Px.ical.floor_div_86400; prefine
theorem _root_.Px.ical.neg_ordinal_day.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ical.neg_ordinal_day x0 x1) (Px.ical.neg_ordinal_day x0 x1) (Ok .none .none H) := by
  unfold _root_.ical.neg_ordinal_day Px.ical.neg_ordinal_day; prefine
theorem _root_.Px.ical.week1_start_of.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ical.week1_start_of x0 x1) (Px.ical.week1_start_of x0 x1) (Ok .none .none H) := by
  unfold _root_.ical.week1_start_of Px.ical.week1_start_of; prefine
theorem _root_.Px.ical.jump_grid_to.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}  (hz : DivOk (Pion.I64.sub (Pion.I64.add (Pion.I64.sub x1 x0) x2) 1#i64) x2) :
    Refines Γ H (_root_.ical.jump_grid_to x0 x1 x2) (Px.ical.jump_grid_to x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.ical.jump_grid_to Px.ical.jump_grid_to; prefine
theorem _root_.Px.ical.ascii_upper_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ical.ascii_upper_byte x0) (Px.ical.ascii_upper_byte x0) (Ok .none .none H) := by
  unfold _root_.ical.ascii_upper_byte Px.ical.ascii_upper_byte; prefine
theorem _root_.Px.ical.is_ical_name_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ical.is_ical_name_byte x0) (Px.ical.is_ical_name_byte x0) (Ok .none .none H) := by
  unfold _root_.ical.is_ical_name_byte Px.ical.is_ical_name_byte; prefine
end Ref
