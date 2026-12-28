/- Models of functions of the package `svg`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Svg
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace svg

/-- `fn:svg::hex_nibble_code` -/
def hex_nibble_code (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if n < 10#i32 then (_root_.Pion.I32.add 48#i32 n) else (_root_.Pion.I32.sub (_root_.Pion.I32.add 97#i32 n) 10#i32))

/-- `fn:svg::clamp_u8_int` -/
def clamp_u8_int (r : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if r < 0#i32 then 0#i32 else (if r > 255#i32 then 255#i32 else r))

/-- `fn:svg::hex_pair_to_byte` -/
def hex_pair_to_byte (hi : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl hi 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t lo)

/-- `fn:svg::is_svg_ws` -/
def is_svg_ws (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((c == 32#i32) || (c == 9#i32)) || (c == 10#i32)) || (c == 13#i32)) || (c == 12#i32))

/-- `fn:svg::is_xml_ws` -/
def is_xml_ws (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((c == 32#i32) || (c == 9#i32)) || (c == 10#i32)) || (c == 13#i32))

/-- `fn:svg::is_ascii_digit` -/
def is_ascii_digit (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))

/-- `fn:svg::hex_val` -/
def hex_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 65#i32) 10#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 97#i32) 10#i32) else (-1)#i32)))

/-- `fn:svg::is_number_start` -/
def is_number_start (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) || (c == 45#i32)) || (c == 43#i32)) || (c == 46#i32))

/-- `fn:svg::is_path_moveto` -/
def is_path_moveto (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((c == 77#i32) || (c == 109#i32))

/-- `fn:svg::is_path_closepath` -/
def is_path_closepath (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((c == 90#i32) || (c == 122#i32))

/-- `fn:svg::is_ident_char` -/
def is_ident_char (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) || ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))))

end svg
