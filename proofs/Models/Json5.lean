/- Models of functions of the package `json5`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Json5
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace json5

/-- `fn:json5::hash_needs_grow` -/
def hash_needs_grow (len : _root_.Aeneas.Std.I32) (cap : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I32.mul len 8#i32) >= (_root_.Pion.I32.mul cap 5#i32)))

/-- `fn:json5::hash_next_slot` -/
def hash_next_slot (slot : _root_.Aeneas.Std.I32) (mask : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band (_root_.Pion.I32.add slot 1#i32) mask)

/-- `fn:json5::is_high_surrogate` -/
def is_high_surrogate (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (cp >= 55296#i32)) && (_root_.Decidable.decide (cp <= 56319#i32)))

/-- `fn:json5::is_low_surrogate` -/
def is_low_surrogate (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (cp >= 56320#i32)) && (_root_.Decidable.decide (cp <= 57343#i32)))

/-- `fn:json5::decode_surrogate_pair` -/
def decode_surrogate_pair (hi : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.sub hi 55296#i32) 10#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add 65536#i32 __t) (_root_.Pion.I32.sub lo 56320#i32))

/-- `fn:json5::pack_hex2` -/
def pack_hex2 (h0 : _root_.Aeneas.Std.I32) (h1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl h0 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t h1)

/-- `fn:json5::pointer_escape_suffix` -/
def pointer_escape_suffix (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if b = 126#i32 then 48#i32 else (if b = 47#i32 then 49#i32 else (-1)#i32))

/-- `fn:json5::pointer_unescape_byte` -/
def pointer_unescape_byte (next : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if next = 48#i32 then 126#i32 else (if next = 49#i32 then 47#i32 else (-1)#i32))

/-- `fn:json5::ascii_lut_flags` -/
def ascii_lut_flags (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let f1 := (if ((((((i == 9#i32) || (i == 10#i32)) || (i == 11#i32)) || (i == 12#i32)) || (i == 13#i32)) || (i == 32#i32)) then 1#i32 else 0#i32)
  let f2 := (if ((((i == 9#i32) || (i == 10#i32)) || (i == 13#i32)) || (i == 32#i32)) then 2#i32 else 0#i32)
  let f3 := (if (((((_root_.Decidable.decide (i >= 65#i32)) && (_root_.Decidable.decide (i <= 90#i32))) || ((_root_.Decidable.decide (i >= 97#i32)) && (_root_.Decidable.decide (i <= 122#i32)))) || (i == 95#i32)) || (i == 36#i32)) then 12#i32 else 0#i32)
  let f4 := (if ((_root_.Decidable.decide (i >= 48#i32)) && (_root_.Decidable.decide (i <= 57#i32))) then 24#i32 else 0#i32)
  let f5 := (if (((_root_.Decidable.decide (i < 32#i32)) || (i == 34#i32)) || (i == 92#i32)) then 32#i32 else 0#i32)
  let f6 := (if (((_root_.Decidable.decide (i < 32#i32)) || (i == 39#i32)) || (i == 92#i32)) then 64#i32 else 0#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor f1 f2) f3) f4) f5) f6)

/-- `fn:json5::is_unicode_j5_ws` -/
def is_unicode_j5_ws (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((cp == 160#i32) || (cp == 65279#i32)) || (cp == 8232#i32)) || (cp == 8233#i32)) || (cp == 5760#i32)) || ((_root_.Decidable.decide (cp >= 8192#i32)) && (_root_.Decidable.decide (cp <= 8202#i32)))) || (cp == 8239#i32)) || (cp == 8287#i32)) || (cp == 12288#i32))

end json5
