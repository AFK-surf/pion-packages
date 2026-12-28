/- Models of functions of the package `time`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Time
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace time

/-- Pion `time::Date`. -/
abbrev Date := _root_.Pt.time.Date
@[match_pattern] abbrev Date.mk := @_root_.Pt.time.Date.mk

/-- Pion struct `time::TimeError`. -/
structure TimeError where
  code : _root_.String
  message : _root_.String

/-- Pion `time::Time`. -/
abbrev Time := _root_.Pt.time.Time
@[match_pattern] abbrev Time.mk := @_root_.Pt.time.Time.mk

/-- Pion `time::DateTime`. -/
abbrev DateTime := _root_.Pt.time.DateTime
@[match_pattern] abbrev DateTime.mk := @_root_.Pt.time.DateTime.mk

/-- Pion `time::Timestamp`. -/
abbrev Timestamp := _root_.Pt.time.Timestamp
@[match_pattern] abbrev Timestamp.mk := @_root_.Pt.time.Timestamp.mk

/-- Pion `time::SignedDuration`. -/
abbrev SignedDuration := _root_.Pt.time.SignedDuration
@[match_pattern] abbrev SignedDuration.mk := @_root_.Pt.time.SignedDuration.mk

def min_epoch_days : _root_.Aeneas.Std.I32 := (-4371587)#i32

def max_epoch_days : _root_.Aeneas.Std.I32 := 2932896#i32

def i64_max : _root_.Aeneas.Std.I64 := 9223372036854775807#i64

/-- `fn:time::is_leap_year` -/
def is_leap_year (year : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (_root_.Pion.I32.band year 3#i32) ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t ← _root_.Pion.I32.rem year 25#i32
    _root_.Aeneas.Std.Result.ok ((__t != 0#i32) || ((_root_.Pion.I32.band year 15#i32) == 0#i32))

/-- `fn:time::days_in_month_of` -/
def days_in_month_of (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if month = 2#i32 then
    let __t ← _root_.time.is_leap_year year
    _root_.Aeneas.Std.Result.ok (if __t then 29#i32 else 28#i32)
  else
    let __t_1 ← _root_.Pion.I32.div month 8#i32
    let __t_2 ← _root_.Pion.I32.rem (_root_.Pion.I32.add month __t_1) 2#i32
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add 30#i32 __t_2)

/-- `fn:time::TimeError::new` -/
def TimeError.new (code : _root_.String) (message : _root_.String) :
    _root_.Aeneas.Std.Result _root_.time.TimeError := do
  _root_.Aeneas.Std.Result.ok (_root_.time.TimeError.mk code message)

/-- `fn:time::Date::from_epoch_days` -/
def Date.from_epoch_days (days : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.time.Date _root_.time.TimeError) := do
  if ((_root_.Decidable.decide (days < _root_.time.min_epoch_days)) || (_root_.Decidable.decide (days > _root_.time.max_epoch_days))) then
    let __t ← _root_.time.TimeError.new "OUT_OF_RANGE" ("epoch days out of range")
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t : (_root_.Pion.Res _root_.time.Date _root_.time.TimeError))
  else
    let n := (_root_.Pion.I32.add days 12699422#i32)
    let __t_1 ← _root_.Pion.I32.shl n 2#i32
    let n1 := (_root_.Pion.I32.add __t_1 3#i32)
    let __t_2 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 n1) 963315389#i64) 47#i32
    let c := (_root_.Pion.I64.to_int __t_2)
    let nc ← _root_.Pion.I32.shr (_root_.Pion.I32.sub n1 (_root_.Pion.I32.mul c 146097#i32)) 2#i32
    let __t_4 ← _root_.Pion.I32.shl nc 2#i32
    let n2 := (_root_.Pion.I32.add __t_4 3#i32)
    let p2 := (_root_.Pion.I64.mul 2939745#i64 (_root_.Pion.I32.to_int64 n2))
    let __t_5 ← _root_.Pion.I64.shr_i32 p2 32#i32
    let z := (_root_.Pion.I64.to_int __t_5)
    let __t_6 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.mul (_root_.Pion.I64.band p2 4294967295#i64) 1461#i64) 34#i32
    let ny := (_root_.Pion.I64.to_int __t_6)
    let y := (_root_.Pion.I32.add (_root_.Pion.I32.mul 100#i32 c) z)
    let n3 := (_root_.Pion.I32.add (_root_.Pion.I32.mul 2141#i32 ny) 197913#i32)
    let m ← _root_.Pion.I32.shr n3 16#i32
    let d ← _root_.Pion.I32.shr (_root_.Pion.I32.mul (_root_.Pion.I32.band n3 65535#i32) 31345#i32) 26#i32
    let j := (if ny >= 306#i32 then 1#i32 else 0#i32)
    let year := (_root_.Pion.I32.add (_root_.Pion.I32.sub y 32800#i32) j)
    let month := (if j = 1#i32 then (_root_.Pion.I32.sub m 12#i32) else m)
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.Date.mk year month (_root_.Pion.I32.add d 1#i32)) : (_root_.Pion.Res _root_.time.Date _root_.time.TimeError))

/-- `fn:time::Date::to_epoch_days` -/
def Date.to_epoch_days (self : _root_.time.Date) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let j := (if self.month <= 2#i32 then 1#i32 else 0#i32)
  let y := (_root_.Pion.I32.sub (_root_.Pion.I32.add self.year 32800#i32) j)
  let m := (if j = 1#i32 then (_root_.Pion.I32.add self.month 12#i32) else self.month)
  let d := (_root_.Pion.I32.sub self.day 1#i32)
  let c ← _root_.Pion.I32.shr (_root_.Pion.I32.mul y 41944#i32) 22#i32
  let __t_1 ← _root_.Pion.I32.shr (_root_.Pion.I32.mul 1461#i32 y) 2#i32
  let __t_2 ← _root_.Pion.I32.shr c 2#i32
  let y_star := (_root_.Pion.I32.add (_root_.Pion.I32.sub __t_1 c) __t_2)
  let m_star ← _root_.Pion.I32.shr (_root_.Pion.I32.sub (_root_.Pion.I32.mul 979#i32 m) 2919#i32) 5#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.add y_star m_star) d) 12699422#i32)

/-- `fn:time::Date::cmp` -/
def Date.cmp (self : _root_.time.Date) (other : _root_.time.Date) :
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
        _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:time::Time::to_second_of_day` -/
def Time.to_second_of_day (self : _root_.time.Time) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.mul self.hour 3600#i32) (_root_.Pion.I32.mul self.minute 60#i32)) self.second)

/-- `fn:time::Time::cmp` -/
def Time.cmp (self : _root_.time.Time) (other : _root_.time.Time) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let s1 ← _root_.time.Time.to_second_of_day self
  let s2 ← _root_.time.Time.to_second_of_day other
  if s1 ≠ s2 then
    _root_.Aeneas.Std.Result.ok (if s1 < s2 then (-1)#i32 else 1#i32)
  else
    if self.nanosecond ≠ other.nanosecond then
      _root_.Aeneas.Std.Result.ok (if self.nanosecond < other.nanosecond then (-1)#i32 else 1#i32)
    else
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:time::DateTime::cmp` -/
def DateTime.cmp (self : _root_.time.DateTime) (other : _root_.time.DateTime) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let dc ← _root_.time.Date.cmp self.date other.date
  if dc ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok dc
  else
    let __t_1 ← _root_.time.Time.cmp self.time other.time
    _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:time::checked_add_i64` -/
def checked_add_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I64) := do
  if ((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.sub _root_.time.i64_max b)))) then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
  else
    if ((_root_.Decidable.decide (b < 0#i64)) && (_root_.Decidable.decide (a < (_root_.Pion.I64.sub (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) b)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I64.add a b) : (_root_.Option _root_.Aeneas.Std.I64))

/-- `fn:time::checked_sub_i64` -/
def checked_sub_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I64) := do
  if ((_root_.Decidable.decide (b < 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.add _root_.time.i64_max b)))) then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
  else
    if ((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a < (_root_.Pion.I64.add (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) b)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I64.sub a b) : (_root_.Option _root_.Aeneas.Std.I64))

/-- `fn:time::Timestamp::cmp` -/
def Timestamp.cmp (self : _root_.time.Timestamp) (other : _root_.time.Timestamp) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if self.secs ≠ other.secs then
    _root_.Aeneas.Std.Result.ok (if self.secs < other.secs then (-1)#i32 else 1#i32)
  else
    if self.nanos ≠ other.nanos then
      _root_.Aeneas.Std.Result.ok (if self.nanos < other.nanos then (-1)#i32 else 1#i32)
    else
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:time::SignedDuration::new` -/
def SignedDuration.new (secs : _root_.Aeneas.Std.I64) (nanos : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) := do
  let s := secs
  let n := nanos
  let __s : (_root_.Sum (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I32)) ← do
    if ((_root_.Decidable.decide (n <= (-1000000000)#i32)) || (_root_.Decidable.decide (n >= 1000000000#i32))) then
      let __t ← _root_.Pion.I32.div n 1000000000#i32
      let add_s := (_root_.Pion.I32.to_int64 __t)
      let __t_1 ← _root_.time.checked_add_i64 s add_s
      match __t_1 with
      | .some v =>
        let s1 := v
        let n1 ← _root_.Pion.I32.rem n 1000000000#i32
        _root_.Aeneas.Std.Result.ok (.inr (s1, n1))
      | .none =>
        let __t_2 ← _root_.time.TimeError.new "OVERFLOW" ("duration seconds overflow")
        _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError)))
    else
      _root_.Aeneas.Std.Result.ok (.inr (s, n))
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (s2, n2) =>
    if ((n2 == 0#i32) || (s2 == 0#i64)) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s2 n2) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
    else
      if ((_root_.Decidable.decide (s2 < 0#i64)) && (_root_.Decidable.decide (n2 > 0#i32))) then
        let s3 := (_root_.Pion.I64.add s2 1#i64)
        let n3 := (_root_.Pion.I32.sub n2 1000000000#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s3 n3) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
      else
        if ((_root_.Decidable.decide (s2 > 0#i64)) && (_root_.Decidable.decide (n2 < 0#i32))) then
          let s4 := (_root_.Pion.I64.sub s2 1#i64)
          let n4 := (_root_.Pion.I32.add n2 1000000000#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s4 n4) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s2 n2) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))

/-- `fn:time::SignedDuration::checked_neg` -/
def SignedDuration.checked_neg (self : _root_.time.SignedDuration) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) := do
  if self.secs = (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) then
    let __t ← _root_.time.TimeError.new "OVERFLOW" ("cannot negate SignedDuration::min")
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk (_root_.Pion.I64.neg self.secs) (_root_.Pion.I32.neg self.nanos)) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))

/-- `fn:time::SignedDuration::checked_add` -/
def SignedDuration.checked_add (self : _root_.time.SignedDuration) (rhs : _root_.time.SignedDuration) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) := do
  let __t ← _root_.time.checked_add_i64 self.secs rhs.secs
  match __t with
  | .some v =>
    let s := v
    let n := (_root_.Pion.I32.add self.nanos rhs.nanos)
    let __s : (_root_.Sum (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64)) ← do
      if n >= 1000000000#i32 then
        let n1 := (_root_.Pion.I32.sub n 1000000000#i32)
        let __t_3 ← _root_.time.checked_add_i64 s 1#i64
        match __t_3 with
        | .some v_1 =>
          let s1 := v_1
          _root_.Aeneas.Std.Result.ok (.inr (n1, s1))
        | .none =>
          let __t_4 ← _root_.time.TimeError.new "OVERFLOW" ("duration add overflow")
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError)))
      else
        if n <= (-1000000000)#i32 then
          let n2 := (_root_.Pion.I32.add n 1000000000#i32)
          let __t_5 ← _root_.time.checked_add_i64 s (-1)#i64
          match __t_5 with
          | .some v_2 =>
            let s2 := v_2
            _root_.Aeneas.Std.Result.ok (.inr (n2, s2))
          | .none =>
            let __t_6 ← _root_.time.TimeError.new "OVERFLOW" ("duration add overflow")
            _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr (n, s))
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (n3, s3) =>
      if ((_root_.Decidable.decide (s3 < 0#i64)) && (_root_.Decidable.decide (n3 > 0#i32))) then
        let s4 := (_root_.Pion.I64.add s3 1#i64)
        let n4 := (_root_.Pion.I32.sub n3 1000000000#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s4 n4) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
      else
        if ((_root_.Decidable.decide (s3 > 0#i64)) && (_root_.Decidable.decide (n3 < 0#i32))) then
          let s5 := (_root_.Pion.I64.sub s3 1#i64)
          let n5 := (_root_.Pion.I32.add n3 1000000000#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s5 n5) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk s3 n3) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
  | .none =>
    let __t_2 ← _root_.time.TimeError.new "OVERFLOW" ("duration add overflow")
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))

/-- `fn:time::SignedDuration::checked_sub` -/
def SignedDuration.checked_sub (self : _root_.time.SignedDuration) (rhs : _root_.time.SignedDuration) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError) := do
  if rhs.secs = (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) then
    if ((self.secs == 0#i64) && (_root_.Decidable.decide (self.nanos < rhs.nanos))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.time.SignedDuration.mk _root_.time.i64_max (_root_.Pion.I32.sub (_root_.Pion.I32.add 1000000000#i32 self.nanos) rhs.nanos)) : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
    else
      let __t ← _root_.time.checked_sub_i64 self.secs rhs.secs
      match __t with
      | .some v =>
        let s1 := v
        let __t_3 ← _root_.time.SignedDuration.new s1 (_root_.Pion.I32.sub self.nanos rhs.nanos)
        _root_.Aeneas.Std.Result.ok __t_3
      | .none =>
        let __t_2 ← _root_.time.TimeError.new "OVERFLOW" ("duration sub overflow")
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.time.SignedDuration _root_.time.TimeError))
  else
    let __t_4 ← _root_.time.SignedDuration.checked_add self (_root_.time.SignedDuration.mk (_root_.Pion.I64.neg rhs.secs) (_root_.Pion.I32.neg rhs.nanos))
    _root_.Aeneas.Std.Result.ok __t_4

/-- `fn:time::SignedDuration::cmp` -/
def SignedDuration.cmp (self : _root_.time.SignedDuration) (other : _root_.time.SignedDuration) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if self.secs ≠ other.secs then
    _root_.Aeneas.Std.Result.ok (if self.secs < other.secs then (-1)#i32 else 1#i32)
  else
    if self.nanos ≠ other.nanos then
      _root_.Aeneas.Std.Result.ok (if self.nanos < other.nanos then (-1)#i32 else 1#i32)
    else
      _root_.Aeneas.Std.Result.ok 0#i32

end time
