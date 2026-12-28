/- Models of functions of the package `mime`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Mime
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace mime

/-- `fn:mime::qp_hi_nibble` -/
def qp_hi_nibble (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr c 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 15#i32)

/-- `fn:mime::qp_lo_nibble` -/
def qp_lo_nibble (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band c 15#i32)

/-- `fn:mime::qp_pack_hex_byte` -/
def qp_pack_hex_byte (hi : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl hi 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t lo)

/-- `fn:mime::qp_decode_allowed_literal` -/
def qp_decode_allowed_literal (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((c == 9#i32) || ((_root_.Decidable.decide (c >= 32#i32)) && (_root_.Decidable.decide (c <= 126#i32)))) || (c == 13#i32)) || (_root_.Decidable.decide (c >= 128#i32)))

/-- `fn:mime::qp_encode_is_literal` -/
def qp_encode_is_literal (c : _root_.Aeneas.Std.I32) (is_last_before_eol : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let is_ws := ((c == 32#i32) || (c == 9#i32))
  _root_.Aeneas.Std.Result.ok ((!is_last_before_eol) && (is_ws || (((_root_.Decidable.decide (c >= 33#i32)) && (_root_.Decidable.decide (c <= 126#i32))) && (c != 61#i32))))

/-- `fn:mime::qp_needs_soft_wrap` -/
def qp_needs_soft_wrap (col : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I32.add col width) > 75#i32))

/-- `fn:mime::is_tchar_byte` -/
def is_tchar_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((((((((((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) || ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32)))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || (c == 33#i32)) || (c == 35#i32)) || (c == 36#i32)) || (c == 37#i32)) || (c == 38#i32)) || (c == 39#i32)) || (c == 42#i32)) || (c == 43#i32)) || (c == 45#i32)) || (c == 46#i32)) || (c == 94#i32)) || (c == 95#i32)) || (c == 96#i32)) || (c == 124#i32)) || (c == 126#i32))

/-- `fn:mime::is_attr_char_byte` -/
def is_attr_char_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((((((((((((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) || ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32)))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || (c == 33#i32)) || (c == 35#i32)) || (c == 36#i32)) || (c == 38#i32)) || (c == 43#i32)) || (c == 45#i32)) || (c == 46#i32)) || (c == 94#i32)) || (c == 95#i32)) || (c == 96#i32)) || (c == 124#i32)) || (c == 126#i32))

/-- `fn:mime::is_bchar_nospace_byte` -/
def is_bchar_nospace_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((((((((((((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) || ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32)))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32)))) || (c == 39#i32)) || (c == 40#i32)) || (c == 41#i32)) || (c == 43#i32)) || (c == 44#i32)) || (c == 45#i32)) || (c == 46#i32)) || (c == 47#i32)) || (c == 58#i32)) || (c == 61#i32)) || (c == 63#i32)) || (c == 95#i32))

/-- `fn:mime::hex_nibble_val` -/
def hex_nibble_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (-1)#i32)))

/-- `fn:mime::hex_upper_digit` -/
def hex_upper_digit (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if n < 10#i32 then (_root_.Pion.I32.add 48#i32 n) else (_root_.Pion.I32.add 55#i32 n))

/-- `fn:mime::ascii_lower_byte` -/
def ascii_lower_byte (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.add c 32#i32) else c)

end mime
