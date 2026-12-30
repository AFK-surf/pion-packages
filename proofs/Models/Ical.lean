/- Models of functions of the package `ical`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Ical
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace ical

/-- `fn:ical::epoch_day_weekday_mon0` -/
def epoch_day_weekday_mon0 (ed : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let r ← _root_.Pion.I32.rem (_root_.Pion.I32.add ed 3#i32) 7#i32
  _root_.Aeneas.Std.Result.ok (if r < 0#i32 then (_root_.Pion.I32.add r 7#i32) else r)

/-- `fn:ical::floor_div_86400` -/
def floor_div_86400 (sec : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if sec >= 0#i64 then
    let __t ← _root_.Pion.I64.div sec 86400#i64
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int __t)
  else
    let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.sub sec 86399#i64) 86400#i64
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int __t_1)

/-- `fn:ical::neg_ordinal_day` -/
def neg_ordinal_day (day : _root_.Aeneas.Std.I32) (total : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub (_root_.Pion.I32.sub day total) 1#i32)

/-- `fn:ical::week1_start_of` -/
def week1_start_of (jan1 : _root_.Aeneas.Std.I32) (wkst_mon0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let jan1_wd ← _root_.ical.epoch_day_weekday_mon0 jan1
  let offset ← _root_.Pion.I32.rem (_root_.Pion.I32.add (_root_.Pion.I32.sub jan1_wd wkst_mon0) 7#i32) 7#i32
  _root_.Aeneas.Std.Result.ok (if (_root_.Pion.I32.sub 7#i32 offset) >= 4#i32 then (_root_.Pion.I32.sub jan1 offset) else (_root_.Pion.I32.add jan1 (_root_.Pion.I32.sub 7#i32 offset)))

/-- `fn:ical::jump_grid_to` -/
def jump_grid_to (cur_sec : _root_.Aeneas.Std.I64) (target_sec : _root_.Aeneas.Std.I64) (step : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if target_sec <= cur_sec then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.add cur_sec step)
  else
    let diff := (_root_.Pion.I64.sub target_sec cur_sec)
    let steps ← _root_.Pion.I64.div (_root_.Pion.I64.sub (_root_.Pion.I64.add diff step) 1#i64) step
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.add cur_sec (_root_.Pion.I64.mul steps step))

/-- `fn:ical::ascii_upper_byte` -/
def ascii_upper_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) then (_root_.Pion.I32.sub c 32#i32) else c)

/-- `fn:ical::is_ical_name_byte` -/
def is_ical_name_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))) || (c == 45#i32))

end ical
