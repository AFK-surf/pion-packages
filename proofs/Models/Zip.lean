/- Models of functions of the package `zip`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Zip
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace zip

/-- Pion `zip::DosDateTime`. -/
abbrev DosDateTime := _root_.Pt.zip.DosDateTime
@[match_pattern] abbrev DosDateTime.mk := @_root_.Pt.zip.DosDateTime.mk

/-- `fn:zip::ascii_upper` -/
def ascii_upper (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) then (_root_.Pion.I32.sub c 32#i32) else c)

/-- `fn:zip::in_range64` -/
def in_range64 (off : _root_.Aeneas.Std.I64) (size : _root_.Aeneas.Std.I64) (limit : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (off >= 0#i64)) && (_root_.Decidable.decide (size >= 0#i64))) && (_root_.Decidable.decide (limit >= 0#i64))) && (_root_.Decidable.decide (size <= limit))) && (_root_.Decidable.decide (off <= (_root_.Pion.I64.sub limit size))))

/-- `fn:zip::clamp_int` -/
def clamp_int (v : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) (hi : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if v < lo then lo else (if v > hi then hi else v))

/-- `fn:zip::days_in_month` -/
def days_in_month (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if month = 2#i32 then
    let __t ← _root_.Pion.I32.rem year 4#i32
    let __t_2 ← do
      if __t = 0#i32 then
        let __t_1 ← _root_.Pion.I32.rem year 100#i32
        _root_.Aeneas.Std.Result.ok (__t_1 != 0#i32)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    if __t_2 then
      let __t_4 := _root_.Bool.true
      _root_.Aeneas.Std.Result.ok (if __t_4 then 29#i32 else 28#i32)
    else
      let __t_3 ← _root_.Pion.I32.rem year 400#i32
      let __t_41 := (__t_3 == 0#i32)
      _root_.Aeneas.Std.Result.ok (if __t_41 then 29#i32 else 28#i32)
  else
    _root_.Aeneas.Std.Result.ok (if ((((month == 4#i32) || (month == 6#i32)) || (month == 9#i32)) || (month == 11#i32)) then 30#i32 else 31#i32)

/-- `fn:zip::DosDateTime::new` -/
def DosDateTime.new (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) (day : _root_.Aeneas.Std.I32) (hour : _root_.Aeneas.Std.I32) (minute : _root_.Aeneas.Std.I32) (second : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.zip.DosDateTime := do
  if year < 1980#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.zip.DosDateTime.mk 1980#i32 1#i32 1#i32 0#i32 0#i32 0#i32)
  else
    if year > 2107#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.zip.DosDateTime.mk 2107#i32 12#i32 31#i32 23#i32 59#i32 58#i32)
    else
      let m ← _root_.zip.clamp_int month 1#i32 12#i32
      let max_d ← _root_.zip.days_in_month year m
      let __t_2 ← _root_.zip.clamp_int day 1#i32 max_d
      let __t_3 ← _root_.zip.clamp_int hour 0#i32 23#i32
      let __t_4 ← _root_.zip.clamp_int minute 0#i32 59#i32
      let __t_5 ← _root_.zip.clamp_int second 0#i32 58#i32
      _root_.Aeneas.Std.Result.ok (_root_.zip.DosDateTime.mk year m __t_2 __t_3 __t_4 (_root_.Pion.I32.band __t_5 254#i32))

/-- `fn:zip::DosDateTime::from_dos` -/
def DosDateTime.from_dos (dos_date : _root_.Aeneas.Std.U32) (dos_time : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.zip.DosDateTime := do
  let __t ← _root_.Pion.U32.shr dos_date 9#u32
  let y := (_root_.Pion.I32.add (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t 127#u32)) 1980#i32)
  let __t_1 ← _root_.Pion.U32.shr dos_date 5#u32
  let m ← _root_.zip.clamp_int (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_1 15#u32)) 1#i32 12#i32
  let __t_3 ← _root_.zip.days_in_month y m
  let d ← _root_.zip.clamp_int (_root_.Pion.U32.to_int (_root_.Pion.U32.band dos_date 31#u32)) 1#i32 __t_3
  let __t_5 ← _root_.Pion.U32.shr dos_time 11#u32
  let h ← _root_.zip.clamp_int (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_5 31#u32)) 0#i32 23#i32
  let __t_7 ← _root_.Pion.U32.shr dos_time 5#u32
  let min ← _root_.zip.clamp_int (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_7 63#u32)) 0#i32 59#i32
  let s ← _root_.zip.clamp_int (_root_.Pion.I32.mul (_root_.Pion.U32.to_int (_root_.Pion.U32.band dos_time 31#u32)) 2#i32) 0#i32 58#i32
  _root_.Aeneas.Std.Result.ok (_root_.zip.DosDateTime.mk y m d h min s)

/-- `fn:zip::DosDateTime::to_dos` -/
def DosDateTime.to_dos (self : _root_.zip.DosDateTime) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32) := do
  let dt ← _root_.zip.DosDateTime.new self.year self.month self.day self.hour self.minute self.second
  let y := (_root_.Pion.I32.sub dt.year 1980#i32)
  let s ← _root_.Pion.I32.shr dt.second 1#i32
  let __t_2 ← _root_.Pion.I32.shl y 9#i32
  let __t_3 ← _root_.Pion.I32.shl dt.month 5#i32
  let dos_date := (_root_.Pion.I32.to_uint (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_2 __t_3) dt.day))
  let __t_4 ← _root_.Pion.I32.shl dt.hour 11#i32
  let __t_5 ← _root_.Pion.I32.shl dt.minute 5#i32
  let dos_time := (_root_.Pion.I32.to_uint (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_4 __t_5) s))
  _root_.Aeneas.Std.Result.ok (dos_date, dos_time)

end zip
