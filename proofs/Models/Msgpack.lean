/- Models of functions of the package `msgpack`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Msgpack
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace msgpack

/-- `fn:msgpack::uint_encoded_size` -/
def uint_encoded_size (u : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if u <= 127#u64 then 1#i64 else (if u <= 255#u64 then 2#i64 else (if u <= 65535#u64 then 3#i64 else (if u <= 4294967295#u64 then 5#i64 else 9#i64))))

/-- `fn:msgpack::int_encoded_size` -/
def int_encoded_size (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if v >= 0#i64 then
    let __t ← _root_.msgpack.uint_encoded_size (_root_.Pion.I64.to_uint64 v)
    _root_.Aeneas.Std.Result.ok __t
  else
    _root_.Aeneas.Std.Result.ok (if v >= (-32)#i64 then 1#i64 else (if v >= (-128)#i64 then 2#i64 else (if v >= (-32768)#i64 then 3#i64 else (if v >= (-2147483648)#i64 then 5#i64 else 9#i64))))

def float32_to_double_bits_loop0.body (f : _root_.Aeneas.Std.I64) (e64 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I32)) := do
  if (_root_.Pion.I64.band f 8388608#i64) = 0#i64 then
    let f1 ← _root_.Pion.I64.shl_i32 f 1#i32
    let e641 := (_root_.Pion.I32.sub e64 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (f1, e641))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (f, e64))

def float32_to_double_bits_loop0 (f : _root_.Aeneas.Std.I64) (e64 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (f, e64) => _root_.msgpack.float32_to_double_bits_loop0.body f e64) (f, e64)

/-- `fn:msgpack::float32_to_double_bits` -/
def float32_to_double_bits (bits : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let u := (_root_.Pion.I64.band bits 4294967295#i64)
  let __t ← _root_.Pion.I64.shr_i32 u 31#i32
  let sign := (_root_.Pion.I64.band __t 1#i64)
  let __t_1 ← _root_.Pion.I64.shr_i32 u 23#i32
  let exp := (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t_1 255#i64))
  let frac := (_root_.Pion.I64.band u 8388607#i64)
  if exp = 0#i32 then
    if frac = 0#i64 then
      let __t_2 ← _root_.Pion.I64.shl_i32 sign 63#i32
      _root_.Aeneas.Std.Result.ok __t_2
    else
      let f := frac
      let e64 := 897#i32
      let (f1, e641) ← _root_.msgpack.float32_to_double_bits_loop0 f e64
      let mant ← _root_.Pion.I64.shl_i32 (_root_.Pion.I64.band f1 8388607#i64) 29#i32
      let __t_5 ← _root_.Pion.I64.shl_i32 sign 63#i32
      let __t_6 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 e641) 52#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_5 __t_6) mant)
  else
    if exp = 255#i32 then
      if frac = 0#i64 then
        let __t_7 ← _root_.Pion.I64.shl_i32 sign 63#i32
        let __t_8 ← _root_.Pion.I64.shl_i32 2047#i64 52#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor __t_7 __t_8)
      else
        let mant_1 ← _root_.Pion.I64.shl_i32 frac 29#i32
        let __t_10 ← _root_.Pion.I64.shl_i32 sign 63#i32
        let __t_11 ← _root_.Pion.I64.shl_i32 2047#i64 52#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_10 __t_11) mant_1)
    else
      let e64_1 := (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add exp 896#i32))
      let mant_2 ← _root_.Pion.I64.shl_i32 frac 29#i32
      let __t_13 ← _root_.Pion.I64.shl_i32 sign 63#i32
      let __t_14 ← _root_.Pion.I64.shl_i32 e64_1 52#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_13 __t_14) mant_2)

/-- `fn:msgpack::double_bits_to_float32_exact` -/
def double_bits_to_float32_exact (bits : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I64) := do
  let __t ← _root_.Pion.I64.shr_i32 bits 63#i32
  let sign := (_root_.Pion.I64.band __t 1#i64)
  let __t_1 ← _root_.Pion.I64.shr_i32 bits 52#i32
  let exp := (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t_1 2047#i64))
  let frac := (_root_.Pion.I64.band bits 4503599627370495#i64)
  if exp = 2047#i32 then
    if frac = 0#i64 then
      let __t_2 ← _root_.Pion.I64.shl_i32 sign 31#i32
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I64.bor __t_2 2139095040#i64) : (_root_.Option _root_.Aeneas.Std.I64))
    else
      if (_root_.Pion.I64.band frac 536870911#i64) ≠ 0#i64 then
        _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
      else
        let __t_3 ← _root_.Pion.I64.shr_i32 frac 29#i32
        let payload := (_root_.Pion.I64.band __t_3 8388607#i64)
        if payload = 0#i64 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
        else
          let __t_4 ← _root_.Pion.I64.shl_i32 sign 31#i32
          _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_4 2139095040#i64) payload) : (_root_.Option _root_.Aeneas.Std.I64))
  else
    if ((exp == 0#i32) && (frac == 0#i64)) then
      let __t_5 ← _root_.Pion.I64.shl_i32 sign 31#i32
      _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_5 : (_root_.Option _root_.Aeneas.Std.I64))
    else
      let e := (_root_.Pion.I32.sub exp 1023#i32)
      if ((_root_.Decidable.decide (e >= (-126)#i32)) && (_root_.Decidable.decide (e <= 127#i32))) then
        if (_root_.Pion.I64.band frac 536870911#i64) ≠ 0#i64 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
        else
          let __t_6 ← _root_.Pion.I64.shl_i32 sign 31#i32
          let __t_7 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add e 127#i32)) 23#i32
          let __t_8 ← _root_.Pion.I64.shr_i32 frac 29#i32
          let f32 := (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t_6 __t_7) (_root_.Pion.I64.band __t_8 8388607#i64))
          _root_.Aeneas.Std.Result.ok (_root_.Option.some f32 : (_root_.Option _root_.Aeneas.Std.I64))
      else
        if ((_root_.Decidable.decide (e >= (-149)#i32)) && (_root_.Decidable.decide (e <= (-127)#i32))) then
          let __t_9 ← _root_.Pion.I64.shl_i32 1#i64 52#i32
          let full_sig := (_root_.Pion.I64.bor __t_9 frac)
          let shift := (_root_.Pion.I32.sub (-97)#i32 e)
          let __t_10 ← _root_.Pion.I64.shl_i32 1#i64 shift
          let mask := (_root_.Pion.I64.sub __t_10 1#i64)
          if (_root_.Pion.I64.band full_sig mask) ≠ 0#i64 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
          else
            let __t_11 ← _root_.Pion.I64.shl_i32 sign 31#i32
            let __t_12 ← _root_.Pion.I64.shr_i32 full_sig shift
            let f32_1 := (_root_.Pion.I64.bor __t_11 (_root_.Pion.I64.band __t_12 8388607#i64))
            _root_.Aeneas.Std.Result.ok (_root_.Option.some f32_1 : (_root_.Option _root_.Aeneas.Std.I64))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))

end msgpack
