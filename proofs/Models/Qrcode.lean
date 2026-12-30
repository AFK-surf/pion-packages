/- Models of functions of the package `qrcode`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Qrcode
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace qrcode

@[match_pattern] abbrev _root_.Pt.qrcode.Mode.Byte := @_root_.Pt.qrcode.Mode.Byte_
/-- Pion `qrcode::Mode`. -/
abbrev Mode := _root_.Pt.qrcode.Mode
@[match_pattern] abbrev Mode.Numeric := @_root_.Pt.qrcode.Mode.Numeric
@[match_pattern] abbrev Mode.Alphanumeric := @_root_.Pt.qrcode.Mode.Alphanumeric
@[match_pattern] abbrev Mode.Byte := @_root_.Pt.qrcode.Mode.Byte_
@[match_pattern] abbrev Mode.Kanji := @_root_.Pt.qrcode.Mode.Kanji
@[match_pattern] abbrev Mode.Eci := @_root_.Pt.qrcode.Mode.Eci
deriving instance _root_.BEq for _root_.Pt.qrcode.Mode
instance : _root_.Pion.Eq Mode := { toBEq := _root_.inferInstance }

/-- `fn:qrcode::kanji_value` -/
def kanji_value (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((((_root_.Decidable.decide (b0 < 0#i32)) || (_root_.Decidable.decide (b0 > 255#i32))) || (_root_.Decidable.decide (b1 < 0#i32))) || (_root_.Decidable.decide (b1 > 255#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if (((_root_.Decidable.decide (b1 < 64#i32)) || (b1 == 127#i32)) || (_root_.Decidable.decide (b1 > 252#i32))) then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let __t ← _root_.Pion.I32.shl b0 8#i32
      let word := (_root_.Pion.I32.bor __t b1)
      if ((_root_.Decidable.decide (word >= 33088#i32)) && (_root_.Decidable.decide (word <= 40956#i32))) then
        let diff := (_root_.Pion.I32.sub word 33088#i32)
        let __t_1 ← _root_.Pion.I32.shr diff 8#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul __t_1 192#i32) (_root_.Pion.I32.band diff 255#i32))
      else
        if ((_root_.Decidable.decide (word >= 57408#i32)) && (_root_.Decidable.decide (word <= 60351#i32))) then
          let diff_1 := (_root_.Pion.I32.sub word 49472#i32)
          let __t_2 ← _root_.Pion.I32.shr diff_1 8#i32
          _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul __t_2 192#i32) (_root_.Pion.I32.band diff_1 255#i32))
        else
          _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:qrcode::kanji_from_value` -/
def kanji_from_value (kv : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (kv < 0#i32)) || (_root_.Decidable.decide (kv > 8191#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let hi ← _root_.Pion.I32.div kv 192#i32
    let lo ← _root_.Pion.I32.rem kv 192#i32
    if ((_root_.Decidable.decide (lo > 188#i32)) || (lo == 63#i32)) then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let b1 := (_root_.Pion.I32.add 64#i32 lo)
      if hi <= 30#i32 then
        let b0 := (_root_.Pion.I32.add 129#i32 hi)
        let __t_2 ← _root_.Pion.I32.shl b0 8#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_2 b1)
      else
        if hi <= 42#i32 then
          let b0_1 := (_root_.Pion.I32.add 193#i32 hi)
          if ((b0_1 == 235#i32) && (_root_.Decidable.decide (b1 > 191#i32))) then
            _root_.Aeneas.Std.Result.ok (-1)#i32
          else
            let __t_3 ← _root_.Pion.I32.shl b0_1 8#i32
            _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_3 b1)
        else
          _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:qrcode::ceil_sixths` -/
def ceil_sixths (cost : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div (_root_.Pion.I32.add cost 5#i32) 6#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul __t 6#i32)

/-- `fn:qrcode::raw_data_modules` -/
def raw_data_modules (version : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (version < 1#i32)) || (_root_.Decidable.decide (version > 40#i32))) then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let result := (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.I32.add (_root_.Pion.I32.mul 16#i32 version) 128#i32) version) 64#i32)
    if version >= 2#i32 then
      let __t ← _root_.Pion.I32.div version 7#i32
      let num_align := (_root_.Pion.I32.add __t 2#i32)
      let result1 := (_root_.Pion.I32.add (_root_.Pion.I32.sub result (_root_.Pion.I32.mul (_root_.Pion.I32.sub (_root_.Pion.I32.mul 25#i32 num_align) 10#i32) num_align)) 55#i32)
      if version >= 7#i32 then
        let result2 := (_root_.Pion.I32.sub result1 36#i32)
        _root_.Aeneas.Std.Result.ok result2
      else
        _root_.Aeneas.Std.Result.ok result1
    else
      _root_.Aeneas.Std.Result.ok result

/-- `fn:qrcode::total_codewords` -/
def total_codewords (version : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.qrcode.raw_data_modules version
  let __t_1 ← _root_.Pion.I32.div __t 8#i32
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:qrcode::char_count_bits` -/
def char_count_bits (version : _root_.Aeneas.Std.I32) (mode : _root_.qrcode.Mode) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let tier := (if version <= 9#i32 then 0#i32 else (if version <= 26#i32 then 1#i32 else 2#i32))
  match mode with
  | .Numeric =>
    _root_.Aeneas.Std.Result.ok (if tier = 0#i32 then 10#i32 else (if tier = 1#i32 then 12#i32 else 14#i32))
  | .Alphanumeric =>
    _root_.Aeneas.Std.Result.ok (if tier = 0#i32 then 9#i32 else (if tier = 1#i32 then 11#i32 else 13#i32))
  | .Byte =>
    _root_.Aeneas.Std.Result.ok (if tier = 0#i32 then 8#i32 else 16#i32)
  | .Kanji =>
    _root_.Aeneas.Std.Result.ok (if tier = 0#i32 then 8#i32 else (if tier = 1#i32 then 10#i32 else 12#i32))
  | .Eci =>
    _root_.Aeneas.Std.Result.ok 0#i32

end qrcode
