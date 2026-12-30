/- Models of functions of the package `cbor`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Cbor
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace cbor

/-- `fn:cbor::is_canonical_arg` -/
def is_canonical_arg (ai : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if ai = 24#i32 then (_root_.Decidable.decide (v >= 24#u64)) else (if ai = 25#i32 then (_root_.Decidable.decide (v > 255#u64)) else (if ai = 26#i32 then (_root_.Decidable.decide (v > 65535#u64)) else (if ai = 27#i32 then (_root_.Decidable.decide (v > 4294967295#u64)) else ((_root_.Decidable.decide (ai >= 0#i32)) && (_root_.Decidable.decide (ai < 24#i32)))))))

/-- `fn:cbor::head_size_u64` -/
def head_size_u64 (n : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if n < 24#u64 then 1#i32 else (if n <= 255#u64 then 2#i32 else (if n <= 65535#u64 then 3#i32 else (if n <= 4294967295#u64 then 5#i32 else 9#i32))))

/-- `fn:cbor::head_size_int` -/
def head_size_int (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if n < 24#i32 then 1#i32 else (if n <= 255#i32 then 2#i32 else (if n <= 65535#i32 then 3#i32 else 5#i32)))

def float16_to_double_bits_loop0.body (f : _root_.Aeneas.Std.I32) (e64 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if (_root_.Pion.I32.band f 1024#i32) = 0#i32 then
    let f1 ← _root_.Pion.I32.shl f 1#i32
    let e641 := (_root_.Pion.I32.sub e64 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (f1, e641))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (f, e64))

def float16_to_double_bits_loop0 (f : _root_.Aeneas.Std.I32) (e64 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (f, e64) => _root_.cbor.float16_to_double_bits_loop0.body f e64) (f, e64)

/-- `fn:cbor::float16_to_double_bits` -/
def float16_to_double_bits (bits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let h := (_root_.Pion.I32.band bits 65535#i32)
  let __t ← _root_.Pion.I32.shr h 15#i32
  let sign := (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band __t 1#i32))
  let __t_1 ← _root_.Pion.I32.shr h 10#i32
  let exp := (_root_.Pion.I32.band __t_1 31#i32)
  let frac := (_root_.Pion.I32.band h 1023#i32)
  if exp = 0#i32 then
    if frac = 0#i32 then
      let __t_2 ← _root_.Pion.I64.shl_i32 sign 63#i32
      _root_.Aeneas.Std.Result.ok __t_2
    else
      let f := frac
      let e64 := 1009#i32
      let (f1, e641) ← _root_.cbor.float16_to_double_bits_loop0 f e64
      let mant ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band f1 1023#i32)) 42#i32
      let __t_5 ← _root_.Pion.I64.shl_i32 sign 63#i32
      let __t_6 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 e641) 52#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_5 __t_6) mant)
  else
    if exp = 31#i32 then
      if frac = 0#i32 then
        let __t_7 ← _root_.Pion.I64.shl_i32 sign 63#i32
        let __t_8 ← _root_.Pion.I64.shl_i32 2047#i64 52#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor __t_7 __t_8)
      else
        let mant_1 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 frac) 42#i32
        let __t_10 ← _root_.Pion.I64.shl_i32 sign 63#i32
        let __t_11 ← _root_.Pion.I64.shl_i32 2047#i64 52#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_10 __t_11) mant_1)
    else
      let e64_1 := (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add exp 1008#i32))
      let mant_2 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 frac) 42#i32
      let __t_13 ← _root_.Pion.I64.shl_i32 sign 63#i32
      let __t_14 ← _root_.Pion.I64.shl_i32 e64_1 52#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_13 __t_14) mant_2)

/-- `fn:cbor::double_bits_to_float16_exact` -/
def double_bits_to_float16_exact (bits : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I32) := do
  let __t ← _root_.Pion.I64.shr_i32 bits 63#i32
  let sign := (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t 1#i64))
  let __t_1 ← _root_.Pion.I64.shr_i32 bits 52#i32
  let exp := (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t_1 2047#i64))
  let frac := (_root_.Pion.I64.band bits 4503599627370495#i64)
  if exp = 2047#i32 then
    if frac = 0#i64 then
      let __t_2 ← _root_.Pion.I32.shl sign 15#i32
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I32.bor __t_2 31744#i32) : (_root_.Option _root_.Aeneas.Std.I32))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Option.some 32256#i32 : (_root_.Option _root_.Aeneas.Std.I32))
  else
    if ((exp == 0#i32) && (frac == 0#i64)) then
      let __t_3 ← _root_.Pion.I32.shl sign 15#i32
      _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_3 : (_root_.Option _root_.Aeneas.Std.I32))
    else
      let e := (_root_.Pion.I32.sub exp 1023#i32)
      if ((_root_.Decidable.decide (e >= (-14)#i32)) && (_root_.Decidable.decide (e <= 15#i32))) then
        if (_root_.Pion.I64.band frac 4398046511103#i64) ≠ 0#i64 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
        else
          let __t_4 ← _root_.Pion.I32.shl sign 15#i32
          let __t_5 ← _root_.Pion.I32.shl (_root_.Pion.I32.add e 15#i32) 10#i32
          let __t_6 ← _root_.Pion.I64.shr_i32 frac 42#i32
          let h := (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_4 __t_5) (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t_6 1023#i64)))
          _root_.Aeneas.Std.Result.ok (_root_.Option.some h : (_root_.Option _root_.Aeneas.Std.I32))
      else
        if ((_root_.Decidable.decide (e >= (-24)#i32)) && (_root_.Decidable.decide (e <= (-15)#i32))) then
          let __t_7 ← _root_.Pion.I64.shl_i32 1#i64 52#i32
          let full_sig := (_root_.Pion.I64.bor __t_7 frac)
          let shift := (_root_.Pion.I32.sub 28#i32 e)
          let __t_8 ← _root_.Pion.I64.shl_i32 1#i64 shift
          let mask := (_root_.Pion.I64.sub __t_8 1#i64)
          if (_root_.Pion.I64.band full_sig mask) ≠ 0#i64 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
          else
            let __t_9 ← _root_.Pion.I32.shl sign 15#i32
            let __t_10 ← _root_.Pion.I64.shr_i32 full_sig shift
            let h_1 := (_root_.Pion.I32.bor __t_9 (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t_10 1023#i64)))
            _root_.Aeneas.Std.Result.ok (_root_.Option.some h_1 : (_root_.Option _root_.Aeneas.Std.I32))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))

end cbor
