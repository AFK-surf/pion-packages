/- Models of functions of the package `cron`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Cron
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace cron

/-- Pion struct `cron::Cron`. -/
structure Cron where
  seconds_mask : _root_.Aeneas.Std.U64
  minutes_mask : _root_.Aeneas.Std.U64
  hours_mask : _root_.Aeneas.Std.U64
  dom_mask : _root_.Aeneas.Std.U64
  months_mask : _root_.Aeneas.Std.U64
  dow_mask : _root_.Aeneas.Std.U64
  flags : _root_.Aeneas.Std.U32
  dom_last_offset_mask : _root_.Aeneas.Std.U64
  dom_nearest_weekday_mask : _root_.Aeneas.Std.U64
  dow_last_mask : _root_.Aeneas.Std.U32
  dow_nth_mask : _root_.Aeneas.Std.U64
  year_min : _root_.Aeneas.Std.I32
  year_max : _root_.Aeneas.Std.I32
  year_step : _root_.Aeneas.Std.I32
  year_spec : _root_.String
  year_bitmap : _root_.String

/-- Pion `cron::DateTime`. -/
abbrev DateTime := _root_.Pt.cron.DateTime
@[match_pattern] abbrev DateTime.mk := @_root_.Pt.cron.DateTime.mk

/-- Pion enum `cron::CronError`. -/
inductive CronError where
  | EmptyExpression
  | InvalidFieldCount (a0 : _root_.Aeneas.Std.I32)
  | InvalidSyntax (a0 : _root_.String)
  | InvalidValue (a0 : _root_.String)
  | OutOfRange (a0 : _root_.String)
  | InvalidStep (a0 : _root_.String)
  | InvalidRange (a0 : _root_.String)
  | UnsupportedMacro (a0 : _root_.String)
  | InvalidDateTime (a0 : _root_.String)
  | NoMatchingTime

def MIN_YEAR : _root_.Aeneas.Std.I32 := 1#i32

def MAX_YEAR : _root_.Aeneas.Std.I32 := 9999#i32

def MIN_UNIX_SECS : _root_.Aeneas.Std.I64 := (_root_.Pion.I64.sub 0#i64 62135596800#i64)

def MAX_UNIX_SECS : _root_.Aeneas.Std.I64 := 253402300799#i64

/-- `fn:cron::is_leap_year` -/
def is_leap_year (year : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (_root_.Pion.I32.band year 3#i32) ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t ← _root_.Pion.I32.rem year 25#i32
    _root_.Aeneas.Std.Result.ok ((__t != 0#i32) || ((_root_.Pion.I32.band year 15#i32) == 0#i32))

/-- `fn:cron::days_in_month` -/
def days_in_month (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if month = 2#i32 then
    let __t ← _root_.cron.is_leap_year year
    _root_.Aeneas.Std.Result.ok (if __t then 29#i32 else 28#i32)
  else
    let __t_1 ← _root_.Pion.I32.shr month 3#i32
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add 30#i32 (_root_.Pion.I32.band (_root_.Pion.I32.add month __t_1) 1#i32))

/-- `fn:cron::DateTime::is_valid` -/
def DateTime.is_valid (self : _root_.cron.DateTime) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (self.year < _root_.cron.MIN_YEAR)) || (_root_.Decidable.decide (self.year > _root_.cron.MAX_YEAR))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if ((_root_.Decidable.decide (self.month < 1#i32)) || (_root_.Decidable.decide (self.month > 12#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_1 ← do
        if self.day < 1#i32 then
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        else
          let __t ← _root_.cron.days_in_month self.year self.month
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (self.day > __t))
      if __t_1 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        if ((_root_.Decidable.decide (self.hour < 0#i32)) || (_root_.Decidable.decide (self.hour > 23#i32))) then
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
        else
          if ((_root_.Decidable.decide (self.minute < 0#i32)) || (_root_.Decidable.decide (self.minute > 59#i32))) then
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
          else
            _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (self.second >= 0#i32)) && (_root_.Decidable.decide (self.second <= 59#i32)))

/-- `fn:cron::matches_fixed_fields` -/
def matches_fixed_fields (cron1 : _root_.cron.Cron) (dt : _root_.cron.DateTime) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.cron.DateTime.is_valid dt
  if (!__t) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_1 ← _root_.Pion.U64.shr_i32 cron1.seconds_mask dt.second
    if (_root_.Pion.U64.band __t_1 1#u64) = 0#u64 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_2 ← _root_.Pion.U64.shr_i32 cron1.minutes_mask dt.minute
      if (_root_.Pion.U64.band __t_2 1#u64) = 0#u64 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        let __t_3 ← _root_.Pion.U64.shr_i32 cron1.hours_mask dt.hour
        if (_root_.Pion.U64.band __t_3 1#u64) = 0#u64 then
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
        else
          let __t_4 ← _root_.Pion.U64.shr_i32 cron1.months_mask dt.month
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.U64.band __t_4 1#u64) != 0#u64)

/-- `fn:cron::ctz64` -/
def ctz64 (x_in : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let x := x_in
  let n := 0#i32
  let (x1, n1) ← do
    if (_root_.Pion.U64.band x 4294967295#u64) = 0#u64 then
      let x2 ← _root_.Pion.U64.shr x 32#u64
      let n2 := (_root_.Pion.I32.add n 32#i32)
      _root_.Aeneas.Std.Result.ok (x2, n2)
    else
      _root_.Aeneas.Std.Result.ok (x, n)
  let (x3, n3) ← do
    if (_root_.Pion.U64.band x1 65535#u64) = 0#u64 then
      let x4 ← _root_.Pion.U64.shr x1 16#u64
      let n4 := (_root_.Pion.I32.add n1 16#i32)
      _root_.Aeneas.Std.Result.ok (x4, n4)
    else
      _root_.Aeneas.Std.Result.ok (x1, n1)
  let (x5, n5) ← do
    if (_root_.Pion.U64.band x3 255#u64) = 0#u64 then
      let x6 ← _root_.Pion.U64.shr x3 8#u64
      let n6 := (_root_.Pion.I32.add n3 8#i32)
      _root_.Aeneas.Std.Result.ok (x6, n6)
    else
      _root_.Aeneas.Std.Result.ok (x3, n3)
  let (x7, n7) ← do
    if (_root_.Pion.U64.band x5 15#u64) = 0#u64 then
      let x8 ← _root_.Pion.U64.shr x5 4#u64
      let n8 := (_root_.Pion.I32.add n5 4#i32)
      _root_.Aeneas.Std.Result.ok (x8, n8)
    else
      _root_.Aeneas.Std.Result.ok (x5, n5)
  let (x9, n9) ← do
    if (_root_.Pion.U64.band x7 3#u64) = 0#u64 then
      let x10 ← _root_.Pion.U64.shr x7 2#u64
      let n10 := (_root_.Pion.I32.add n7 2#i32)
      _root_.Aeneas.Std.Result.ok (x10, n10)
    else
      _root_.Aeneas.Std.Result.ok (x7, n7)
  if (_root_.Pion.U64.band x9 1#u64) = 0#u64 then
    let n11 := (_root_.Pion.I32.add n9 1#i32)
    _root_.Aeneas.Std.Result.ok n11
  else
    _root_.Aeneas.Std.Result.ok n9

/-- `fn:cron::msb64` -/
def msb64 (x_in : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let x := x_in
  let r := 0#i32
  let (x1, r1) ← do
    if (_root_.Pion.U64.band x 18446744069414584320#u64) ≠ 0#u64 then
      let x2 ← _root_.Pion.U64.shr x 32#u64
      let r2 := (_root_.Pion.I32.add r 32#i32)
      _root_.Aeneas.Std.Result.ok (x2, r2)
    else
      _root_.Aeneas.Std.Result.ok (x, r)
  let (x3, r3) ← do
    if (_root_.Pion.U64.band x1 4294901760#u64) ≠ 0#u64 then
      let x4 ← _root_.Pion.U64.shr x1 16#u64
      let r4 := (_root_.Pion.I32.add r1 16#i32)
      _root_.Aeneas.Std.Result.ok (x4, r4)
    else
      _root_.Aeneas.Std.Result.ok (x1, r1)
  let (x5, r5) ← do
    if (_root_.Pion.U64.band x3 65280#u64) ≠ 0#u64 then
      let x6 ← _root_.Pion.U64.shr x3 8#u64
      let r6 := (_root_.Pion.I32.add r3 8#i32)
      _root_.Aeneas.Std.Result.ok (x6, r6)
    else
      _root_.Aeneas.Std.Result.ok (x3, r3)
  let (x7, r7) ← do
    if (_root_.Pion.U64.band x5 240#u64) ≠ 0#u64 then
      let x8 ← _root_.Pion.U64.shr x5 4#u64
      let r8 := (_root_.Pion.I32.add r5 4#i32)
      _root_.Aeneas.Std.Result.ok (x8, r8)
    else
      _root_.Aeneas.Std.Result.ok (x5, r5)
  let (x9, r9) ← do
    if (_root_.Pion.U64.band x7 12#u64) ≠ 0#u64 then
      let x10 ← _root_.Pion.U64.shr x7 2#u64
      let r10 := (_root_.Pion.I32.add r7 2#i32)
      _root_.Aeneas.Std.Result.ok (x10, r10)
    else
      _root_.Aeneas.Std.Result.ok (x7, r7)
  if (_root_.Pion.U64.band x9 2#u64) ≠ 0#u64 then
    let r11 := (_root_.Pion.I32.add r9 1#i32)
    _root_.Aeneas.Std.Result.ok r11
  else
    _root_.Aeneas.Std.Result.ok r9

/-- `fn:cron::next_set_bit` -/
def next_set_bit (mask : _root_.Aeneas.Std.U64) («from» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if «from» >= 64#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let shifted ← do
      if «from» <= 0#i32 then
        _root_.Aeneas.Std.Result.ok mask
      else
        let __t ← _root_.Pion.U64.shr_i32 mask «from»
        _root_.Aeneas.Std.Result.ok __t
    if shifted = 0#u64 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let __t_2 ← _root_.cron.ctz64 shifted
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (if «from» <= 0#i32 then 0#i32 else «from») __t_2)

/-- `fn:cron::prev_set_bit` -/
def prev_set_bit (mask : _root_.Aeneas.Std.U64) («from» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if «from» < 0#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let masked ← do
      if «from» >= 63#i32 then
        _root_.Aeneas.Std.Result.ok mask
      else
        let __t ← _root_.Pion.U64.shl_i32 1#u64 (_root_.Pion.I32.add «from» 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.band mask (_root_.Pion.U64.sub __t 1#u64))
    if masked = 0#u64 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let __t_2 ← _root_.cron.msb64 masked
      _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:cron::days_from_civil` -/
def days_from_civil (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) (day : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let y := (if month <= 2#i32 then (_root_.Pion.I32.sub year 1#i32) else year)
  let era ← do
    if y >= 0#i32 then
      let __t ← _root_.Pion.I32.div y 400#i32
      _root_.Aeneas.Std.Result.ok __t
    else
      let __t_1 ← _root_.Pion.I32.div (_root_.Pion.I32.sub y 399#i32) 400#i32
      _root_.Aeneas.Std.Result.ok __t_1
  let yoe := (_root_.Pion.I32.sub y (_root_.Pion.I32.mul era 400#i32))
  let m_adj := (if month > 2#i32 then (_root_.Pion.I32.sub month 3#i32) else (_root_.Pion.I32.add month 9#i32))
  let __t_3 ← _root_.Pion.I32.div (_root_.Pion.I32.add (_root_.Pion.I32.mul 153#i32 m_adj) 2#i32) 5#i32
  let doy := (_root_.Pion.I32.sub (_root_.Pion.I32.add __t_3 day) 1#i32)
  let __t_4 ← _root_.Pion.I32.div yoe 4#i32
  let __t_5 ← _root_.Pion.I32.div yoe 100#i32
  let doe := (_root_.Pion.I32.add (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.mul yoe 365#i32) __t_4) __t_5) doy)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.mul era 146097#i32) doe) 719468#i32))

/-- `fn:cron::civil_from_days` -/
def civil_from_days (z_in : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) := do
  let z := (_root_.Pion.I64.add z_in 719468#i64)
  let era ← do
    if z >= 0#i64 then
      let __t ← _root_.Pion.I64.div z 146097#i64
      _root_.Aeneas.Std.Result.ok __t
    else
      let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.sub z 146096#i64) 146097#i64
      _root_.Aeneas.Std.Result.ok __t_1
  let doe := (_root_.Pion.I64.to_int (_root_.Pion.I64.sub z (_root_.Pion.I64.mul era 146097#i64)))
  let __t_3 ← _root_.Pion.I32.div doe 1460#i32
  let __t_4 ← _root_.Pion.I32.div doe 36524#i32
  let __t_5 ← _root_.Pion.I32.div doe 146096#i32
  let yoe ← _root_.Pion.I32.div (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.sub doe __t_3) __t_4) __t_5) 365#i32
  let y := (_root_.Pion.I32.add yoe (_root_.Pion.I32.mul (_root_.Pion.I64.to_int era) 400#i32))
  let __t_7 ← _root_.Pion.I32.div yoe 4#i32
  let __t_8 ← _root_.Pion.I32.div yoe 100#i32
  let doy := (_root_.Pion.I32.sub doe (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.mul 365#i32 yoe) __t_7) __t_8))
  let mp ← _root_.Pion.I32.div (_root_.Pion.I32.add (_root_.Pion.I32.mul 5#i32 doy) 2#i32) 153#i32
  let __t_10 ← _root_.Pion.I32.div (_root_.Pion.I32.add (_root_.Pion.I32.mul 153#i32 mp) 2#i32) 5#i32
  let d := (_root_.Pion.I32.add (_root_.Pion.I32.sub doy __t_10) 1#i32)
  let m := (if mp < 10#i32 then (_root_.Pion.I32.add mp 3#i32) else (_root_.Pion.I32.sub mp 9#i32))
  let yr := (if m <= 2#i32 then (_root_.Pion.I32.add y 1#i32) else y)
  _root_.Aeneas.Std.Result.ok (yr, m, d)

/-- `fn:cron::DateTime::from_unix_secs` -/
def DateTime.from_unix_secs (secs : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.cron.DateTime _root_.cron.CronError) := do
  if ((_root_.Decidable.decide (secs < _root_.cron.MIN_UNIX_SECS)) || (_root_.Decidable.decide (secs > _root_.cron.MAX_UNIX_SECS))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.cron.CronError.InvalidDateTime ("unix timestamp outside year 1..=9999")) : (_root_.Pion.Res _root_.cron.DateTime _root_.cron.CronError))
  else
    let days ← do
      if secs >= 0#i64 then
        let __t ← _root_.Pion.I64.div secs 86400#i64
        _root_.Aeneas.Std.Result.ok __t
      else
        let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.sub secs 86399#i64) 86400#i64
        _root_.Aeneas.Std.Result.ok __t_1
    let rem := (_root_.Pion.I64.to_int (_root_.Pion.I64.sub secs (_root_.Pion.I64.mul days 86400#i64)))
    let __t_3 ← _root_.cron.civil_from_days days
    let (year, month, day) := __t_3
    if ((_root_.Decidable.decide (year < _root_.cron.MIN_YEAR)) || (_root_.Decidable.decide (year > _root_.cron.MAX_YEAR))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.cron.CronError.InvalidDateTime ("unix timestamp outside year 1..=9999")) : (_root_.Pion.Res _root_.cron.DateTime _root_.cron.CronError))
    else
      let hour ← _root_.Pion.I32.div rem 3600#i32
      let rem2 := (_root_.Pion.I32.sub rem (_root_.Pion.I32.mul hour 3600#i32))
      let minute ← _root_.Pion.I32.div rem2 60#i32
      let second := (_root_.Pion.I32.sub rem2 (_root_.Pion.I32.mul minute 60#i32))
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.cron.DateTime.mk year month day hour minute second) : (_root_.Pion.Res _root_.cron.DateTime _root_.cron.CronError))

/-- `fn:cron::DateTime::to_unix_secs` -/
def DateTime.to_unix_secs (self : _root_.cron.DateTime) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.cron.days_from_civil self.year self.month self.day
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.add (_root_.Pion.I64.mul __t 86400#i64) (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.mul self.hour 3600#i32) (_root_.Pion.I32.mul self.minute 60#i32)) self.second)))

/-- `fn:cron::DateTime::cmp` -/
def DateTime.cmp (self : _root_.cron.DateTime) (other : _root_.cron.DateTime) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if self.year ≠ other.year then
    _root_.Aeneas.Std.Result.ok (if self.year < other.year then (-1)#i32 else 1#i32)
  else
    if self.month ≠ other.month then
      _root_.Aeneas.Std.Result.ok (if self.month < other.month then (-1)#i32 else 1#i32)
    else
      if self.day ≠ other.day then
        _root_.Aeneas.Std.Result.ok (if self.day < other.day then (-1)#i32 else 1#i32)
      else
        if self.hour ≠ other.hour then
          _root_.Aeneas.Std.Result.ok (if self.hour < other.hour then (-1)#i32 else 1#i32)
        else
          if self.minute ≠ other.minute then
            _root_.Aeneas.Std.Result.ok (if self.minute < other.minute then (-1)#i32 else 1#i32)
          else
            if self.second ≠ other.second then
              _root_.Aeneas.Std.Result.ok (if self.second < other.second then (-1)#i32 else 1#i32)
            else
              _root_.Aeneas.Std.Result.ok 0#i32

end cron
