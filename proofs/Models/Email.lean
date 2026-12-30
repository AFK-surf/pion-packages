/- Models of functions of the package `email`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Email
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace email

/-- `fn:email::addr_is_atext` -/
def addr_is_atext (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if c >= 128#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    if ((((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      _root_.Aeneas.Std.Result.ok (((((((((((((((((((c == 33#i32) || (c == 35#i32)) || (c == 36#i32)) || (c == 37#i32)) || (c == 38#i32)) || (c == 39#i32)) || (c == 42#i32)) || (c == 43#i32)) || (c == 45#i32)) || (c == 47#i32)) || (c == 61#i32)) || (c == 63#i32)) || (c == 94#i32)) || (c == 95#i32)) || (c == 96#i32)) || (c == 123#i32)) || (c == 124#i32)) || (c == 125#i32)) || (c == 126#i32))

/-- `fn:email::addr_is_dtext` -/
def addr_is_dtext (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (c >= 33#i32)) && (_root_.Decidable.decide (c <= 126#i32))) && (c != 91#i32)) && (c != 92#i32)) && (c != 93#i32))

/-- `fn:email::addr_is_qtext_char` -/
def addr_is_qtext_char (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (c >= 32#i32)) && (c != 127#i32))

/-- `fn:email::dt_is_digit` -/
def dt_is_digit (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))

/-- `fn:email::dt_is_valid_offset_seconds` -/
def dt_is_valid_offset_seconds (offset_seconds : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (offset_seconds >= (-86340)#i32)) && (_root_.Decidable.decide (offset_seconds <= 86340#i32)))

/-- `fn:email::dt_numeric_offset_seconds` -/
def dt_numeric_offset_seconds (sign : _root_.Aeneas.Std.I32) (hh : _root_.Aeneas.Std.I32) (mm : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let mag := (_root_.Pion.I32.add (_root_.Pion.I32.mul hh 3600#i32) (_root_.Pion.I32.mul mm 60#i32))
  _root_.Aeneas.Std.Result.ok (if sign = 45#i32 then (_root_.Pion.I32.neg mag) else mag)

/-- `fn:email::dt_epoch_floor_day` -/
def dt_epoch_floor_day (local_sec : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let days ← _root_.Pion.I64.div local_sec 86400#i64
  let rem ← _root_.Pion.I64.rem local_sec 86400#i64
  _root_.Aeneas.Std.Result.ok (if rem < 0#i64 then (_root_.Pion.I64.sub days 1#i64) else days)

/-- `fn:email::dt_epoch_rem_sec` -/
def dt_epoch_rem_sec (local_sec : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let rem ← _root_.Pion.I64.rem local_sec 86400#i64
  _root_.Aeneas.Std.Result.ok (if rem < 0#i64 then (_root_.Pion.I64.add rem 86400#i64) else rem)

/-- `fn:email::hdr_ascii_lower` -/
def hdr_ascii_lower (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.add c 32#i32) else c)

/-- `fn:email::email_is_ftext` -/
def email_is_ftext (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (c >= 33#i32)) && (_root_.Decidable.decide (c <= 126#i32))) && (c != 58#i32))

/-- `fn:email::email_is_injection_byte` -/
def email_is_injection_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((c == 0#i32) || (c == 10#i32)) || (c == 13#i32))

end email
