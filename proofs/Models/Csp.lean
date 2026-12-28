/- Models of functions of the package `csp`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Csp
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace csp

/-- `fn:csp::cors_is_unsafe_request_header_byte` -/
def cors_is_unsafe_request_header_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (((_root_.Decidable.decide (c < 32#i32)) && (c != 9#i32)) || (c == 127#i32)) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    _root_.Aeneas.Std.Result.ok (((((((((((((c == 34#i32) || (c == 40#i32)) || (c == 41#i32)) || (c == 58#i32)) || (c == 60#i32)) || (c == 62#i32)) || (c == 63#i32)) || (c == 64#i32)) || (c == 91#i32)) || (c == 92#i32)) || (c == 93#i32)) || (c == 123#i32)) || (c == 125#i32))

/-- `fn:csp::cors_is_language_byte` -/
def cors_is_language_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) || ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32)))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || (c == 32#i32)) || (c == 42#i32)) || (c == 44#i32)) || (c == 45#i32)) || (c == 46#i32)) || (c == 59#i32)) || (c == 61#i32))

/-- `fn:csp::cors_clamp_max_age` -/
def cors_clamp_max_age (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if v > 86400#i32 then 86400#i32 else (if v >= 0#i32 then v else 0#i32))

/-- `fn:csp::csp_is_ws` -/
def csp_is_ws (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((c == 32#i32) || (c == 9#i32)) || (c == 12#i32))

/-- `fn:csp::csp_is_alpha` -/
def csp_is_alpha (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))))

/-- `fn:csp::csp_is_digit` -/
def csp_is_digit (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))

/-- `fn:csp::csp_port_step` -/
def csp_port_step (acc : _root_.Aeneas.Std.I32) (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (c < 48#i32)) || (_root_.Decidable.decide (c > 57#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let next := (_root_.Pion.I32.add (_root_.Pion.I32.mul acc 10#i32) (_root_.Pion.I32.sub c 48#i32))
    _root_.Aeneas.Std.Result.ok (if next > 65535#i32 then (-1)#i32 else next)

/-- `fn:csp::csp_is_safe_serialized_byte` -/
def csp_is_safe_serialized_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (!((((_root_.Decidable.decide (c <= 32#i32)) || (_root_.Decidable.decide (c >= 127#i32))) || (c == 59#i32)) || (c == 44#i32)))

/-- `fn:csp::csp_is_safe_directive_byte` -/
def csp_is_safe_directive_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.csp.csp_is_alpha c
  if __t then
    let __t_2 := _root_.Bool.true
    _root_.Aeneas.Std.Result.ok (__t_2 || (c == 45#i32))
  else
    let __t_1 ← _root_.csp.csp_is_digit c
    let __t_21 := __t_1
    _root_.Aeneas.Std.Result.ok (__t_21 || (c == 45#i32))

/-- `fn:csp::csp_is_illegal_header_byte` -/
def csp_is_illegal_header_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((c == 0#i32) || (c == 10#i32)) || (c == 13#i32)) || (c == 127#i32)) || (((_root_.Decidable.decide (c < 32#i32)) && (c != 9#i32)) && (c != 12#i32)))

end csp
