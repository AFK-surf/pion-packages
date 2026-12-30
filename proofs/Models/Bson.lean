/- Models of functions of the package `bson`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Bson
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace bson

/-- Pion `bson::BinarySubtype`. -/
abbrev BinarySubtype := _root_.Pt.bson.BinarySubtype
@[match_pattern] abbrev BinarySubtype.Generic := @_root_.Pt.bson.BinarySubtype.Generic
@[match_pattern] abbrev BinarySubtype.Function := @_root_.Pt.bson.BinarySubtype.Function
@[match_pattern] abbrev BinarySubtype.BinaryOld := @_root_.Pt.bson.BinarySubtype.BinaryOld
@[match_pattern] abbrev BinarySubtype.UuidOld := @_root_.Pt.bson.BinarySubtype.UuidOld
@[match_pattern] abbrev BinarySubtype.Uuid := @_root_.Pt.bson.BinarySubtype.Uuid
@[match_pattern] abbrev BinarySubtype.Md5 := @_root_.Pt.bson.BinarySubtype.Md5
@[match_pattern] abbrev BinarySubtype.Encrypted := @_root_.Pt.bson.BinarySubtype.Encrypted
@[match_pattern] abbrev BinarySubtype.Column := @_root_.Pt.bson.BinarySubtype.Column
@[match_pattern] abbrev BinarySubtype.Sensitive := @_root_.Pt.bson.BinarySubtype.Sensitive
@[match_pattern] abbrev BinarySubtype.Vector := @_root_.Pt.bson.BinarySubtype.Vector
@[match_pattern] abbrev BinarySubtype.Reserved := @_root_.Pt.bson.BinarySubtype.Reserved
@[match_pattern] abbrev BinarySubtype.UserDefined := @_root_.Pt.bson.BinarySubtype.UserDefined

/-- `fn:bson::u128_gt` -/
def u128_gt (a_hi : _root_.Aeneas.Std.U64) (a_lo : _root_.Aeneas.Std.U64) (b_hi : _root_.Aeneas.Std.U64) (b_lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if a_hi ≠ b_hi then (_root_.Decidable.decide (a_hi > b_hi)) else (_root_.Decidable.decide (a_lo > b_lo)))

/-- `fn:bson::ascii_lower` -/
def ascii_lower (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.add c 32#i32) else c)

/-- `fn:bson::dec128_hi_is_nan` -/
def dec128_hi_is_nan (hi : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.U64.shr hi 58#u64
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.U64.band __t 31#u64) == 31#u64)

/-- `fn:bson::dec128_hi_is_infinite` -/
def dec128_hi_is_infinite (hi : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.U64.shr hi 58#u64
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.U64.band __t 31#u64) == 30#u64)

/-- `fn:bson::dec128_pair_is_zero` -/
def dec128_pair_is_zero (hi : _root_.Aeneas.Std.U64) (lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.U64.shr hi 58#u64
  let comb5 := (_root_.Pion.U64.band __t 31#u64)
  if ((comb5 == 31#u64) || (comb5 == 30#u64)) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_1 ← _root_.Pion.U64.shr hi 61#u64
    if (_root_.Pion.U64.band __t_1 3#u64) = 3#u64 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let sig_hi := (_root_.Pion.U64.band hi 562949953421311#u64)
      let __t_2 ← _root_.bson.u128_gt sig_hi lo 542101086242752#u64 4003012203950112767#u64
      if __t_2 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        _root_.Aeneas.Std.Result.ok ((sig_hi == 0#u64) && (lo == 0#u64))

/-- `fn:bson::oid_hex_val` -/
def oid_hex_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (-1)#i32)))

/-- `fn:bson::BinarySubtype::from_byte` -/
def BinarySubtype.from_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.bson.BinarySubtype := do
  let v := (_root_.Pion.I32.band b 255#i32)
  _root_.Aeneas.Std.Result.ok (if v = 0#i32 then _root_.bson.BinarySubtype.Generic else (if v = 1#i32 then _root_.bson.BinarySubtype.Function else (if v = 2#i32 then _root_.bson.BinarySubtype.BinaryOld else (if v = 3#i32 then _root_.bson.BinarySubtype.UuidOld else (if v = 4#i32 then _root_.bson.BinarySubtype.Uuid else (if v = 5#i32 then _root_.bson.BinarySubtype.Md5 else (if v = 6#i32 then _root_.bson.BinarySubtype.Encrypted else (if v = 7#i32 then _root_.bson.BinarySubtype.Column else (if v = 8#i32 then _root_.bson.BinarySubtype.Sensitive else (if v = 9#i32 then _root_.bson.BinarySubtype.Vector else (if v >= 128#i32 then (_root_.bson.BinarySubtype.UserDefined v) else (_root_.bson.BinarySubtype.Reserved v))))))))))))

/-- `fn:bson::BinarySubtype::to_byte` -/
def BinarySubtype.to_byte (self : _root_.bson.BinarySubtype) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match self with
  | .Generic =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .Function =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .BinaryOld =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .UuidOld =>
    _root_.Aeneas.Std.Result.ok 3#i32
  | .Uuid =>
    _root_.Aeneas.Std.Result.ok 4#i32
  | .Md5 =>
    _root_.Aeneas.Std.Result.ok 5#i32
  | .Encrypted =>
    _root_.Aeneas.Std.Result.ok 6#i32
  | .Column =>
    _root_.Aeneas.Std.Result.ok 7#i32
  | .Sensitive =>
    _root_.Aeneas.Std.Result.ok 8#i32
  | .Vector =>
    _root_.Aeneas.Std.Result.ok 9#i32
  | .Reserved v =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band v 255#i32)
  | .UserDefined v_1 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band v_1 255#i32)

end bson
