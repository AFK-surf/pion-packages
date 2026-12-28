/- Models of functions of the package `http_cache`, kept by hand. -/
import Aeneas
import PionLean
import Pt.HttpCache
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace http_cache

/-- `fn:http_cache::is_leap_year` -/
def is_leap_year (year : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.I32.rem year 4#i32
  if __t = 0#i32 then
    let __t_1 ← _root_.Pion.I32.rem year 100#i32
    if __t_1 ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.Pion.I32.rem year 400#i32
      _root_.Aeneas.Std.Result.ok (__t_2 == 0#i32)
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:http_cache::days_in_month` -/
def days_in_month (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if month = 2#i32 then
    let __t ← _root_.http_cache.is_leap_year year
    _root_.Aeneas.Std.Result.ok (if __t then 29#i32 else 28#i32)
  else
    _root_.Aeneas.Std.Result.ok (if ((((month == 4#i32) || (month == 6#i32)) || (month == 9#i32)) || (month == 11#i32)) then 30#i32 else 31#i32)

/-- `fn:http_cache::clamped_add_i64` -/
def clamped_add_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.sub 2147483648#i64 b)))) then
    _root_.Aeneas.Std.Result.ok 2147483648#i64
  else
    let sum := (_root_.Pion.I64.add a b)
    _root_.Aeneas.Std.Result.ok (if sum > 2147483648#i64 then 2147483648#i64 else (if sum < 0#i64 then 0#i64 else sum))

/-- `fn:http_cache::clamped_sub_i64` -/
def clamped_sub_i64 (hi : _root_.Aeneas.Std.I64) (lo : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if hi <= lo then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    if ((_root_.Decidable.decide (lo < 0#i64)) && (_root_.Decidable.decide (hi > (_root_.Pion.I64.add 9223372036854775807#i64 lo)))) then
      _root_.Aeneas.Std.Result.ok 2147483648#i64
    else
      let diff := (_root_.Pion.I64.sub hi lo)
      _root_.Aeneas.Std.Result.ok (if diff > 2147483648#i64 then 2147483648#i64 else diff)

/-- `fn:http_cache::compute_initial_age_core` -/
def compute_initial_age_core (apparent_age : _root_.Aeneas.Std.I64) (age_value : _root_.Aeneas.Std.I64) (request_time : _root_.Aeneas.Std.I64) (response_time : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let response_delay ← _root_.http_cache.clamped_sub_i64 response_time request_time
  let corrected_age_value ← _root_.http_cache.clamped_add_i64 age_value response_delay
  _root_.Aeneas.Std.Result.ok (if apparent_age > corrected_age_value then apparent_age else corrected_age_value)

/-- `fn:http_cache::compute_current_age_core` -/
def compute_current_age_core (initial_age : _root_.Aeneas.Std.I64) (response_time : _root_.Aeneas.Std.I64) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let resident_time ← _root_.http_cache.clamped_sub_i64 now response_time
  let __t_1 ← _root_.http_cache.clamped_add_i64 initial_age resident_time
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:http_cache::is_heuristically_cacheable_status` -/
def is_heuristically_cacheable_status (status : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((status == 200#i32) || (status == 203#i32)) || (status == 204#i32)) || (status == 300#i32)) || (status == 301#i32)) || (status == 308#i32)) || (status == 404#i32)) || (status == 405#i32)) || (status == 410#i32)) || (status == 414#i32)) || (status == 501#i32))

/-- `fn:http_cache::is_understood_status` -/
def is_understood_status (status : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.http_cache.is_heuristically_cacheable_status status
  _root_.Aeneas.Std.Result.ok ((((((__t || (status == 201#i32)) || (status == 302#i32)) || (status == 303#i32)) || (status == 307#i32)) || (status == 403#i32)) || (status == 400#i32))

end http_cache
