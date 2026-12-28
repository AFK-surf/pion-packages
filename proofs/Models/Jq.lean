/- Models of functions of the package `jq`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Jq
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace jq

/-- `fn:jq::hex_val` -/
def hex_val (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.sub b 48#i32) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 70#i32))) then (_root_.Pion.I32.sub b 55#i32) else (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 102#i32))) then (_root_.Pion.I32.sub b 87#i32) else (-1)#i32)))

/-- `fn:jq::sanitize_utf8_cp` -/
def sanitize_utf8_cp (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (((_root_.Decidable.decide (cp < 0#i32)) || (_root_.Decidable.decide (cp > 1114111#i32))) || ((_root_.Decidable.decide (cp >= 55296#i32)) && (_root_.Decidable.decide (cp <= 57343#i32)))) then 65533#i32 else cp)

/-- `fn:jq::is_high_surrogate` -/
def is_high_surrogate (u : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (u >= 55296#i32)) && (_root_.Decidable.decide (u <= 56319#i32)))

/-- `fn:jq::is_low_surrogate` -/
def is_low_surrogate (u : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (u >= 56320#i32)) && (_root_.Decidable.decide (u <= 57343#i32)))

/-- `fn:jq::decode_surrogate_pair` -/
def decode_surrogate_pair (hi : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.sub hi 55296#i32) 10#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add 65536#i32 __t) (_root_.Pion.I32.sub lo 56320#i32))

/-- `fn:jq::clamp_slice_idx` -/
def clamp_slice_idx (idx : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let i := idx
  let i1 ← do
    if i < 0#i32 then
      let i2 := (_root_.Pion.I32.add len i)
      _root_.Aeneas.Std.Result.ok i2
    else
      _root_.Aeneas.Std.Result.ok i
  let i3 ← do
    if i1 < 0#i32 then
      let i4 := 0#i32
      _root_.Aeneas.Std.Result.ok i4
    else
      _root_.Aeneas.Std.Result.ok i1
  if i3 > len then
    let i5 := len
    _root_.Aeneas.Std.Result.ok i5
  else
    _root_.Aeneas.Std.Result.ok i3

/-- `fn:jq::clamp_slice_i64` -/
def clamp_slice_i64 (i : _root_.Aeneas.Std.I64) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if i < (-2147483648)#i64 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    if i > 2147483647#i64 then
      _root_.Aeneas.Std.Result.ok len
    else
      let __t ← _root_.jq.clamp_slice_idx (_root_.Pion.I64.to_int i) len
      _root_.Aeneas.Std.Result.ok __t

end jq
