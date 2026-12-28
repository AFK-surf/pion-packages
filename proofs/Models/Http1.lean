/- Models of functions of the package `http1`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Http1
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace http1

/-- Pion `http1::Version`. -/
abbrev Version := _root_.Pt.http1.Version
@[match_pattern] abbrev Version.Http10 := @_root_.Pt.http1.Version.Http10
@[match_pattern] abbrev Version.Http11 := @_root_.Pt.http1.Version.Http11
deriving instance _root_.BEq for _root_.Pt.http1.Version
instance : _root_.Pion.Eq Version := { toBEq := _root_.inferInstance }

/-- Pion `http1::Framing`. -/
abbrev Framing := _root_.Pt.http1.Framing
@[match_pattern] abbrev Framing.None := @_root_.Pt.http1.Framing.None
@[match_pattern] abbrev Framing.ContentLength := @_root_.Pt.http1.Framing.ContentLength
@[match_pattern] abbrev Framing.Chunked := @_root_.Pt.http1.Framing.Chunked

/-- `fn:http1::chunk_size_hex_step` -/
def chunk_size_hex_step (size : _root_.Aeneas.Std.I64) (digits : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((((_root_.Decidable.decide (digits < 0#i32)) || (_root_.Decidable.decide (digits >= 16#i32))) || (_root_.Decidable.decide (v < 0#i32))) || (_root_.Decidable.decide (v > 15#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i64
  else
    let max_div16 := 576460752303423487#i64
    if (((_root_.Decidable.decide (size < 0#i64)) || (_root_.Decidable.decide (size > max_div16))) || ((size == max_div16) && (_root_.Decidable.decide (v > 15#i32)))) then
      _root_.Aeneas.Std.Result.ok (-2)#i64
    else
      let __t ← _root_.Pion.I64.shl_i32 size 4#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor __t (_root_.Pion.I32.to_int64 v))

/-- `fn:http1::is_tchar_byte` -/
def is_tchar_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((((((((((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) || ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32)))) || ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32)))) || (b == 33#i32)) || (b == 35#i32)) || (b == 36#i32)) || (b == 37#i32)) || (b == 38#i32)) || (b == 39#i32)) || (b == 42#i32)) || (b == 43#i32)) || (b == 45#i32)) || (b == 46#i32)) || (b == 94#i32)) || (b == 95#i32)) || (b == 96#i32)) || (b == 124#i32)) || (b == 126#i32))

/-- `fn:http1::is_header_val_byte` -/
def is_header_val_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((b == 9#i32) || ((_root_.Decidable.decide (b >= 32#i32)) && (_root_.Decidable.decide (b <= 126#i32)))) || ((_root_.Decidable.decide (b >= 128#i32)) && (_root_.Decidable.decide (b <= 255#i32))))

/-- `fn:http1::is_crlf_or_nul_byte` -/
def is_crlf_or_nul_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((b == 13#i32) || (b == 10#i32)) || (b == 0#i32))

/-- `fn:http1::hex_digit_value` -/
def hex_digit_value (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.sub b 48#i32) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 70#i32))) then (_root_.Pion.I32.sub b 55#i32) else (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 102#i32))) then (_root_.Pion.I32.sub b 87#i32) else (-1)#i32)))

/-- `fn:http1::ascii_lower_byte` -/
def ascii_lower_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32))) then (_root_.Pion.I32.add b 32#i32) else b)

/-- `fn:http1::u63_decimal_step` -/
def u63_decimal_step (acc : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((_root_.Decidable.decide (b < 48#i32)) || (_root_.Decidable.decide (b > 57#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i64
  else
    let max_div10 := 922337203685477580#i64
    let d := (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub b 48#i32))
    if (((_root_.Decidable.decide (acc < 0#i64)) || (_root_.Decidable.decide (acc > max_div10))) || ((acc == max_div10) && (_root_.Decidable.decide (d > 7#i64)))) then
      _root_.Aeneas.Std.Result.ok (-1)#i64
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.add (_root_.Pion.I64.mul acc 10#i64) d)

/-- `fn:http1::te_coding_step` -/
def te_coding_step (prev_state : _root_.Aeneas.Std.I32) (is_chunked : _root_.Bool) (is_known_non_chunked : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if prev_state = 1#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if is_chunked then
      _root_.Aeneas.Std.Result.ok 1#i32
    else
      if is_known_non_chunked then
        _root_.Aeneas.Std.Result.ok 0#i32
      else
        _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:http1::parse_status_digits` -/
def parse_status_digits (d0 : _root_.Aeneas.Std.I32) (d1 : _root_.Aeneas.Std.I32) (d2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((((((_root_.Decidable.decide (d0 < 48#i32)) || (_root_.Decidable.decide (d0 > 57#i32))) || (_root_.Decidable.decide (d1 < 48#i32))) || (_root_.Decidable.decide (d1 > 57#i32))) || (_root_.Decidable.decide (d2 < 48#i32))) || (_root_.Decidable.decide (d2 > 57#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.I32.sub d0 48#i32) 100#i32) (_root_.Pion.I32.mul (_root_.Pion.I32.sub d1 48#i32) 10#i32)) (_root_.Pion.I32.sub d2 48#i32))

/-- `fn:http1::version_eq` -/
def version_eq (a : _root_.http1.Version) (b : _root_.http1.Version) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := (a, b)
  match __t with
  | (.Http10, .Http10) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.Http11, .Http11) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:http1::is_bodyless_status` -/
def is_bodyless_status (status : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (status < 200#i32)) || (status == 204#i32)) || (status == 304#i32))

/-- `fn:http1::effective_response_framing` -/
def effective_response_framing (status : _root_.Aeneas.Std.I32) (framing : _root_.http1.Framing) :
    _root_.Aeneas.Std.Result _root_.http1.Framing := do
  let __t ← _root_.http1.is_bodyless_status status
  _root_.Aeneas.Std.Result.ok (if __t then _root_.http1.Framing.None else framing)

/-- `fn:http1::check_framing_cl` -/
def check_framing_cl (has_te : _root_.Bool) (has_cl : _root_.Bool) (cl_v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if has_te then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    if (has_cl || (_root_.Decidable.decide (cl_v < 0#i64))) then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:http1::check_framing_te` -/
def check_framing_te (has_cl : _root_.Bool) (version : _root_.http1.Version) (next_te : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if has_cl then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    let __t ← _root_.http1.version_eq version _root_.http1.Version.Http10
    if (__t || (_root_.Decidable.decide (next_te < 0#i32))) then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:http1::check_framing_host` -/
def check_framing_host (host_count : _root_.Aeneas.Std.I32) (host_valid : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (host_count >= 1#i32)) || (!host_valid)) then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:http1::check_framing_finalize` -/
def check_framing_finalize (has_cl : _root_.Bool) (has_te : _root_.Bool) (te_state : _root_.Aeneas.Std.I32) (host_count : _root_.Aeneas.Std.I32) (is_request : _root_.Bool) (version : _root_.http1.Version) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t_1 ← do
    if is_request then
      let __t ← _root_.http1.version_eq version _root_.http1.Version.Http11
      _root_.Aeneas.Std.Result.ok __t
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if (__t_1 && (host_count == 0#i32)) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if has_te then
      if (is_request && (te_state != 1#i32)) then
        _root_.Aeneas.Std.Result.ok (-2)#i32
      else
        if te_state = 1#i32 then
          _root_.Aeneas.Std.Result.ok 2#i32
        else
          _root_.Aeneas.Std.Result.ok 0#i32
    else
      if has_cl then
        _root_.Aeneas.Std.Result.ok 1#i32
      else
        _root_.Aeneas.Std.Result.ok 0#i32

end http1
