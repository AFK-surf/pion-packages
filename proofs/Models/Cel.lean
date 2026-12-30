/- Models of functions of the package `cel`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Cel
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace cel

/-- Pion enum `cel::CelType`. -/
inductive CelType where
  | Dyn
  | Null
  | Bool
  | Int
  | UInt
  | Double
  | String
  | Bytes
  | List (a0 : cel.CelType)
  | Map (a0 : cel.CelType) (a1 : cel.CelType)
  | Timestamp
  | Duration
  | «Type»

/-- `fn:cel::cel_type_eq` -/
def cel_type_eq (a : _root_.cel.CelType) (b : _root_.cel.CelType) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match a with
  | .Dyn =>
    match b with
    | .Dyn =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Null =>
    match b with
    | .Null =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Bool =>
    match b with
    | .Bool =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Int =>
    match b with
    | .Int =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .UInt =>
    match b with
    | .UInt =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Double =>
    match b with
    | .Double =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .String =>
    match b with
    | .String =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Bytes =>
    match b with
    | .Bytes =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Timestamp =>
    match b with
    | .Timestamp =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Duration =>
    match b with
    | .Duration =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .«Type» =>
    match b with
    | .«Type» =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .List x =>
    match b with
    | .List y =>
      let __t_13 ← cel.cel_type_eq x y
      _root_.Aeneas.Std.Result.ok __t_13
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Map k1 v1 =>
    match b with
    | .Map k2 v2 =>
      let __t_15 ← cel.cel_type_eq k1 k2
      if __t_15 then
        let __t_16 ← cel.cel_type_eq v1 v2
        _root_.Aeneas.Std.Result.ok __t_16
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
partial_fixpoint

/-- `fn:cel::is_assignable` -/
def is_assignable (actual : _root_.cel.CelType) (expected : _root_.cel.CelType) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match actual with
  | .Dyn =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | .List a =>
    match expected with
    | .Dyn =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | .List b =>
      let __t_2 ← cel.is_assignable a b
      _root_.Aeneas.Std.Result.ok __t_2
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Map k1 v1 =>
    match expected with
    | .Dyn =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | .Map k2 v2 =>
      let __t_4 ← cel.is_assignable k1 k2
      if __t_4 then
        let __t_5 ← cel.is_assignable v1 v2
        _root_.Aeneas.Std.Result.ok __t_5
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | _ =>
    match expected with
    | .Dyn =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      let __t_8 ← _root_.cel.cel_type_eq actual expected
      _root_.Aeneas.Std.Result.ok __t_8
partial_fixpoint

/-- `fn:cel::is_ident_start` -/
def is_ident_start (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32))) || ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32)))) || (b == 95#i32))

/-- `fn:cel::is_ident_cont` -/
def is_ident_cont (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.cel.is_ident_start b
  _root_.Aeneas.Std.Result.ok (__t || ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))))

/-- `fn:cel::is_digit` -/
def is_digit (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32)))

/-- `fn:cel::hex_val` -/
def hex_val (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.sub b 48#i32) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 70#i32))) then (_root_.Pion.I32.sub b 55#i32) else (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 102#i32))) then (_root_.Pion.I32.sub b 87#i32) else (-1)#i32)))

/-- `fn:cel::int_to_u64` -/
def int_to_u64 (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.reinterpret_as_uint64 (_root_.Pion.I32.to_int64 n))

/-- `fn:cel::i64_add_overflows` -/
def i64_add_overflows (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.sub 9223372036854775807#i64 b)))) || ((_root_.Decidable.decide (b < 0#i64)) && (_root_.Decidable.decide (a < (_root_.Pion.I64.sub (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) b)))))

/-- `fn:cel::i64_sub_overflows` -/
def i64_sub_overflows (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (b < 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.add 9223372036854775807#i64 b)))) || ((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a < (_root_.Pion.I64.add (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) b)))))

/-- `fn:cel::u64_add_overflows` -/
def u64_add_overflows (a : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (a > (_root_.Pion.U64.sub 18446744073709551615#u64 b)))

/-- `fn:cel::u64_mul_overflows` -/
def u64_mul_overflows (a : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((a != 0#u64) && (b != 0#u64)) then
    let __t ← _root_.Pion.U64.div 18446744073709551615#u64 b
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (a > __t))
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:cel::cmp_i64_u64` -/
def cmp_i64_u64 (i : _root_.Aeneas.Std.I64) (u : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if i < 0#i64 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let iu := (_root_.Pion.I64.reinterpret_as_uint64 i)
    _root_.Aeneas.Std.Result.ok (if iu < u then (-1)#i32 else (if iu > u then 1#i32 else 0#i32))

end cel
