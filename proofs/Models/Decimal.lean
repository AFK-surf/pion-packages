/- Models of functions of the package `decimal`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Decimal
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace decimal

/-- Pion `decimal::Decimal`. -/
abbrev Decimal := _root_.Pt.decimal.Decimal
@[match_pattern] abbrev Decimal.mk := @_root_.Pt.decimal.Decimal.mk

/-- Pion `decimal::DecimalError`. -/
abbrev DecimalError := _root_.Pt.decimal.DecimalError
@[match_pattern] abbrev DecimalError.EmptyData := @_root_.Pt.decimal.DecimalError.EmptyData
@[match_pattern] abbrev DecimalError.InvalidCharacter := @_root_.Pt.decimal.DecimalError.InvalidCharacter
@[match_pattern] abbrev DecimalError.InvalidLeadingChar := @_root_.Pt.decimal.DecimalError.InvalidLeadingChar
@[match_pattern] abbrev DecimalError.DuplicatedDecimalPoint := @_root_.Pt.decimal.DecimalError.DuplicatedDecimalPoint
@[match_pattern] abbrev DecimalError.NoDigits := @_root_.Pt.decimal.DecimalError.NoDigits
@[match_pattern] abbrev DecimalError.Overflow := @_root_.Pt.decimal.DecimalError.Overflow
@[match_pattern] abbrev DecimalError.Underflow := @_root_.Pt.decimal.DecimalError.Underflow
@[match_pattern] abbrev DecimalError.DivisionByZero := @_root_.Pt.decimal.DecimalError.DivisionByZero
@[match_pattern] abbrev DecimalError.ScaleExceedsMaximumPrecision := @_root_.Pt.decimal.DecimalError.ScaleExceedsMaximumPrecision
@[match_pattern] abbrev DecimalError.ScientificBaseNotFound := @_root_.Pt.decimal.DecimalError.ScientificBaseNotFound
@[match_pattern] abbrev DecimalError.ScientificExpNotFound := @_root_.Pt.decimal.DecimalError.ScientificExpNotFound
@[match_pattern] abbrev DecimalError.UnsupportedRadix := @_root_.Pt.decimal.DecimalError.UnsupportedRadix
@[match_pattern] abbrev DecimalError.InvalidDomain := @_root_.Pt.decimal.DecimalError.InvalidDomain

def SIGN_MASK : _root_.Aeneas.Std.U32 := 2147483648#u32

def SCALE_MASK : _root_.Aeneas.Std.U32 := 16711680#u32

def MAX_SCALE : _root_.Aeneas.Std.U32 := 28#u32

/-- `fn:decimal::Decimal::scale` -/
def Decimal.scale (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.U32.shr (_root_.Pion.U32.band self.flags _root_.decimal.SCALE_MASK) 16#u32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:decimal::pow10_u32` -/
def pow10_u32 (k : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  _root_.Aeneas.Std.Result.ok (if k < 5#i32 then (if k < 2#i32 then (if k <= 0#i32 then 1#u32 else 10#u32) else (if k = 2#i32 then 100#u32 else (if k = 3#i32 then 1000#u32 else 10000#u32))) else (if k < 7#i32 then (if k = 5#i32 then 100000#u32 else 1000000#u32) else (if k = 7#i32 then 10000000#u32 else (if k = 8#i32 then 100000000#u32 else 1000000000#u32))))

/-- `fn:decimal::pow10_u64` -/
def pow10_u64 (k : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  if k < 10#i32 then
    let __t ← _root_.decimal.pow10_u32 k
    _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.to_uint64 __t)
  else
    _root_.Aeneas.Std.Result.ok (if k < 15#i32 then (if k < 12#i32 then (if k = 10#i32 then 10000000000#u64 else 100000000000#u64) else (if k = 12#i32 then 1000000000000#u64 else (if k = 13#i32 then 10000000000000#u64 else 100000000000000#u64))) else (if k < 17#i32 then (if k = 15#i32 then 1000000000000000#u64 else 10000000000000000#u64) else (if k = 17#i32 then 100000000000000000#u64 else (if k = 18#i32 then 1000000000000000000#u64 else 10000000000000000000#u64))))

/-- `fn:decimal::u64_mul_wide` -/
def u64_mul_wide (a : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  let a_lo := (_root_.Pion.U64.band a 4294967295#u64)
  let a_hi ← _root_.Pion.U64.shr a 32#u64
  let b_lo := (_root_.Pion.U64.band b 4294967295#u64)
  let b_hi ← _root_.Pion.U64.shr b 32#u64
  let p0 := (_root_.Pion.U64.mul a_lo b_lo)
  let p1 := (_root_.Pion.U64.mul a_lo b_hi)
  let p2 := (_root_.Pion.U64.mul a_hi b_lo)
  let p3 := (_root_.Pion.U64.mul a_hi b_hi)
  let __t_2 ← _root_.Pion.U64.shr p0 32#u64
  let mid := (_root_.Pion.U64.add (_root_.Pion.U64.add __t_2 (_root_.Pion.U64.band p1 4294967295#u64)) (_root_.Pion.U64.band p2 4294967295#u64))
  let __t_3 ← _root_.Pion.U64.shl mid 32#u64
  let lo := (_root_.Pion.U64.bor (_root_.Pion.U64.band p0 4294967295#u64) __t_3)
  let __t_4 ← _root_.Pion.U64.shr p1 32#u64
  let __t_5 ← _root_.Pion.U64.shr p2 32#u64
  let __t_6 ← _root_.Pion.U64.shr mid 32#u64
  let hi := (_root_.Pion.U64.add (_root_.Pion.U64.add (_root_.Pion.U64.add p3 __t_4) __t_5) __t_6)
  _root_.Aeneas.Std.Result.ok (lo, hi)

def cmp_magnitude_loop0.body (diff : _root_.Aeneas.Std.I32) (b_lo : _root_.Aeneas.Std.U64) (b_hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32) (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32))) := do
  if diff > 0#i32 then
    let step := (if diff >= 9#i32 then 9#i32 else diff)
    let __t_4 ← _root_.decimal.pow10_u32 step
    let power := (_root_.Pion.U32.to_uint64 __t_4)
    let tmp_lo := (_root_.Pion.U64.mul (_root_.Pion.U64.band b_lo 4294967295#u64) power)
    let __t_5 ← _root_.Pion.U64.shr b_lo 32#u64
    let __t_6 ← _root_.Pion.U64.shr tmp_lo 32#u64
    let tmp := (_root_.Pion.U64.add (_root_.Pion.U64.mul __t_5 power) __t_6)
    let __t_7 ← _root_.Pion.U64.shl tmp 32#u64
    let b_lo1 := (_root_.Pion.U64.bor (_root_.Pion.U64.band tmp_lo 4294967295#u64) __t_7)
    let __t_8 ← _root_.Pion.U64.shr tmp 32#u64
    let tmp1 := (_root_.Pion.U64.add __t_8 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 b_hi) power))
    if tmp1 > 4294967295#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (-1)#i32))
    else
      let b_hi1 := (_root_.Pion.U64.to_uint tmp1)
      let diff1 := (_root_.Pion.I32.sub diff step)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (diff1, b_lo1, b_hi1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (diff, b_lo, b_hi)))

def cmp_magnitude_loop0 (diff : _root_.Aeneas.Std.I32) (b_lo : _root_.Aeneas.Std.U64) (b_hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32)) :=
  _root_.Aeneas.Std.loop (fun (diff, b_lo, b_hi) => _root_.decimal.cmp_magnitude_loop0.body diff b_lo b_hi) (diff, b_lo, b_hi)

def cmp_magnitude_loop1.body (diff_1 : _root_.Aeneas.Std.I32) (a_lo : _root_.Aeneas.Std.U64) (a_hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32) (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32))) := do
  if diff_1 > 0#i32 then
    let step_1 := (if diff_1 >= 9#i32 then 9#i32 else diff_1)
    let __t_11 ← _root_.decimal.pow10_u32 step_1
    let power_1 := (_root_.Pion.U32.to_uint64 __t_11)
    let tmp_lo_1 := (_root_.Pion.U64.mul (_root_.Pion.U64.band a_lo 4294967295#u64) power_1)
    let __t_12 ← _root_.Pion.U64.shr a_lo 32#u64
    let __t_13 ← _root_.Pion.U64.shr tmp_lo_1 32#u64
    let tmp_1 := (_root_.Pion.U64.add (_root_.Pion.U64.mul __t_12 power_1) __t_13)
    let __t_14 ← _root_.Pion.U64.shl tmp_1 32#u64
    let a_lo1 := (_root_.Pion.U64.bor (_root_.Pion.U64.band tmp_lo_1 4294967295#u64) __t_14)
    let __t_15 ← _root_.Pion.U64.shr tmp_1 32#u64
    let tmp_11 := (_root_.Pion.U64.add __t_15 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 a_hi) power_1))
    if tmp_11 > 4294967295#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl 1#i32))
    else
      let a_hi1 := (_root_.Pion.U64.to_uint tmp_11)
      let diff_11 := (_root_.Pion.I32.sub diff_1 step_1)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (diff_11, a_lo1, a_hi1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (diff_1, a_lo, a_hi)))

def cmp_magnitude_loop1 (diff_1 : _root_.Aeneas.Std.I32) (a_lo : _root_.Aeneas.Std.U64) (a_hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32)) :=
  _root_.Aeneas.Std.loop (fun (diff_1, a_lo, a_hi) => _root_.decimal.cmp_magnitude_loop1.body diff_1 a_lo a_hi) (diff_1, a_lo, a_hi)

/-- `fn:decimal::cmp_magnitude` -/
def cmp_magnitude (a : _root_.decimal.Decimal) (b : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.decimal.Decimal.scale a
  let s1 := (_root_.Pion.U32.to_int __t)
  let __t_1 ← _root_.decimal.Decimal.scale b
  let s2 := (_root_.Pion.U32.to_int __t_1)
  let a_lo := a.lo64
  let a_hi := a.hi
  let b_lo := b.lo64
  let b_hi := b.hi
  if s1 ≠ s2 then
    if s1 > s2 then
      let diff := (_root_.Pion.I32.sub s1 s2)
      if ((b_hi == 0#u32) && (_root_.Decidable.decide (diff <= 19#i32))) then
        let __t_2 ← _root_.decimal.pow10_u64 diff
        let __t_3 ← _root_.decimal.u64_mul_wide b_lo __t_2
        let (nl, nh) := __t_3
        if nh > 4294967295#u64 then
          _root_.Aeneas.Std.Result.ok (-1)#i32
        else
          let b_lo1 := nl
          let b_hi1 := (_root_.Pion.U64.to_uint nh)
          _root_.Aeneas.Std.Result.ok (if a_hi < b_hi1 then (-1)#i32 else (if a_hi > b_hi1 then 1#i32 else (if a_lo < b_lo1 then (-1)#i32 else (if a_lo > b_lo1 then 1#i32 else 0#i32))))
      else
        let __s ← _root_.decimal.cmp_magnitude_loop0 diff b_lo b_hi
        match __s with
        | .inl __r => _root_.Aeneas.Std.Result.ok __r
        | .inr (diff1, b_lo2, b_hi2) =>
          _root_.Aeneas.Std.Result.ok (if a_hi < b_hi2 then (-1)#i32 else (if a_hi > b_hi2 then 1#i32 else (if a_lo < b_lo2 then (-1)#i32 else (if a_lo > b_lo2 then 1#i32 else 0#i32))))
    else
      let diff_1 := (_root_.Pion.I32.sub s2 s1)
      if ((a_hi == 0#u32) && (_root_.Decidable.decide (diff_1 <= 19#i32))) then
        let __t_9 ← _root_.decimal.pow10_u64 diff_1
        let __t_10 ← _root_.decimal.u64_mul_wide a_lo __t_9
        let (nl_1, nh_1) := __t_10
        if nh_1 > 4294967295#u64 then
          _root_.Aeneas.Std.Result.ok 1#i32
        else
          let a_lo1 := nl_1
          let a_hi1 := (_root_.Pion.U64.to_uint nh_1)
          _root_.Aeneas.Std.Result.ok (if a_hi1 < b_hi then (-1)#i32 else (if a_hi1 > b_hi then 1#i32 else (if a_lo1 < b_lo then (-1)#i32 else (if a_lo1 > b_lo then 1#i32 else 0#i32))))
      else
        let __s1 ← _root_.decimal.cmp_magnitude_loop1 diff_1 a_lo a_hi
        match __s1 with
        | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
        | .inr (diff_11, a_lo2, a_hi2) =>
          _root_.Aeneas.Std.Result.ok (if a_hi2 < b_hi then (-1)#i32 else (if a_hi2 > b_hi then 1#i32 else (if a_lo2 < b_lo then (-1)#i32 else (if a_lo2 > b_lo then 1#i32 else 0#i32))))
  else
    _root_.Aeneas.Std.Result.ok (if a_hi < b_hi then (-1)#i32 else (if a_hi > b_hi then 1#i32 else (if a_lo < b_lo then (-1)#i32 else (if a_lo > b_lo then 1#i32 else 0#i32))))

/-- `fn:decimal::Decimal::is_sign_negative` -/
def Decimal.is_sign_negative (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.U32.band self.flags _root_.decimal.SIGN_MASK) != 0#u32)

/-- `fn:decimal::Decimal::compare` -/
def Decimal.compare (self : _root_.decimal.Decimal) (other : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let z1 := ((self.lo64 == 0#u64) && (self.hi == 0#u32))
  let z2 := ((other.lo64 == 0#u64) && (other.hi == 0#u32))
  if z2 then
    if z1 then
      _root_.Aeneas.Std.Result.ok 0#i32
    else
      let __t ← _root_.decimal.Decimal.is_sign_negative self
      _root_.Aeneas.Std.Result.ok (if __t then (-1)#i32 else 1#i32)
  else
    if z1 then
      let __t_1 ← _root_.decimal.Decimal.is_sign_negative other
      _root_.Aeneas.Std.Result.ok (if __t_1 then 1#i32 else (-1)#i32)
    else
      let n1 ← _root_.decimal.Decimal.is_sign_negative self
      let n2 ← _root_.decimal.Decimal.is_sign_negative other
      if n1 ≠ n2 then
        _root_.Aeneas.Std.Result.ok (if n1 then (-1)#i32 else 1#i32)
      else
        if self.flags = other.flags then
          let mag := (if self.hi < other.hi then (-1)#i32 else (if self.hi > other.hi then 1#i32 else (if self.lo64 < other.lo64 then (-1)#i32 else (if self.lo64 > other.lo64 then 1#i32 else 0#i32))))
          _root_.Aeneas.Std.Result.ok (if n1 then (_root_.Pion.I32.neg mag) else mag)
        else
          let mag_1 ← _root_.decimal.cmp_magnitude self other
          _root_.Aeneas.Std.Result.ok (if n1 then (_root_.Pion.I32.neg mag_1) else mag_1)

/-- `fn:decimal::Decimal::serialize` -/
def Decimal.serialize (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out := (_root_.Pion.Bytes.new 16#i32)
  let f := self.flags
  let lo := (_root_.Pion.U64.to_uint self.lo64)
  let __t ← _root_.Pion.U64.shr self.lo64 32#u64
  let mid := (_root_.Pion.U64.to_uint __t)
  let hi := self.hi
  let out1 ← _root_.Pion.Bytes.set out 0#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band f 255#u32)))
  let __t_2 ← _root_.Pion.U32.shr f 8#u32
  let out2 ← _root_.Pion.Bytes.set out1 1#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_2 255#u32)))
  let __t_4 ← _root_.Pion.U32.shr f 16#u32
  let out3 ← _root_.Pion.Bytes.set out2 2#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_4 255#u32)))
  let __t_6 ← _root_.Pion.U32.shr f 24#u32
  let out4 ← _root_.Pion.Bytes.set out3 3#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_6 255#u32)))
  let out5 ← _root_.Pion.Bytes.set out4 4#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band lo 255#u32)))
  let __t_9 ← _root_.Pion.U32.shr lo 8#u32
  let out6 ← _root_.Pion.Bytes.set out5 5#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_9 255#u32)))
  let __t_11 ← _root_.Pion.U32.shr lo 16#u32
  let out7 ← _root_.Pion.Bytes.set out6 6#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_11 255#u32)))
  let __t_13 ← _root_.Pion.U32.shr lo 24#u32
  let out8 ← _root_.Pion.Bytes.set out7 7#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_13 255#u32)))
  let out9 ← _root_.Pion.Bytes.set out8 8#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band mid 255#u32)))
  let __t_16 ← _root_.Pion.U32.shr mid 8#u32
  let out10 ← _root_.Pion.Bytes.set out9 9#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_16 255#u32)))
  let __t_18 ← _root_.Pion.U32.shr mid 16#u32
  let out11 ← _root_.Pion.Bytes.set out10 10#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_18 255#u32)))
  let __t_20 ← _root_.Pion.U32.shr mid 24#u32
  let out12 ← _root_.Pion.Bytes.set out11 11#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_20 255#u32)))
  let out13 ← _root_.Pion.Bytes.set out12 12#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band hi 255#u32)))
  let __t_23 ← _root_.Pion.U32.shr hi 8#u32
  let out14 ← _root_.Pion.Bytes.set out13 13#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_23 255#u32)))
  let __t_25 ← _root_.Pion.U32.shr hi 16#u32
  let out15 ← _root_.Pion.Bytes.set out14 14#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_25 255#u32)))
  let __t_27 ← _root_.Pion.U32.shr hi 24#u32
  let out16 ← _root_.Pion.Bytes.set out15 15#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_27 255#u32)))
  _root_.Aeneas.Std.Result.ok out16

/-- `fn:decimal::read_u32_le` -/
def read_u32_le (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.Bytes.get b off
  let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add off 1#i32)
  let __t_2 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.U8.to_int __t_1)) 8#u32
  let __t_3 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add off 2#i32)
  let __t_4 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.U8.to_int __t_3)) 16#u32
  let __t_5 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add off 3#i32)
  let __t_6 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.U8.to_int __t_5)) 24#u32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.bor (_root_.Pion.U32.bor (_root_.Pion.U32.bor (_root_.Pion.I32.to_uint (_root_.Pion.U8.to_int __t)) __t_2) __t_4) __t_6)

/-- `fn:decimal::make_flags` -/
def make_flags (negative : _root_.Bool) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let s ← _root_.Pion.U32.shl (_root_.Pion.U32.band scale 255#u32) 16#u32
  _root_.Aeneas.Std.Result.ok (if negative then (_root_.Pion.U32.bor s _root_.decimal.SIGN_MASK) else s)

/-- `fn:decimal::Decimal::deserialize` -/
def Decimal.deserialize (bytes : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError) := do
  let __t ← _root_.Pion.Bytes.length bytes
  if __t ≠ 16#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.decimal.DecimalError.EmptyData : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
  else
    let __t_1 ← _root_.decimal.read_u32_le bytes 0#i32
    let raw_flags := (_root_.Pion.U32.band __t_1 2149515264#u32)
    let lo ← _root_.decimal.read_u32_le bytes 4#i32
    let mid ← _root_.decimal.read_u32_le bytes 8#i32
    let hi ← _root_.decimal.read_u32_le bytes 12#i32
    let neg := ((_root_.Pion.U32.band raw_flags _root_.decimal.SIGN_MASK) != 0#u32)
    let raw_scale ← _root_.Pion.U32.shr (_root_.Pion.U32.band raw_flags _root_.decimal.SCALE_MASK) 16#u32
    if raw_scale <= _root_.decimal.MAX_SCALE then
      let __t_6 ← _root_.Pion.U64.shl (_root_.Pion.U32.to_uint64 mid) 32#u64
      let lo64 := (_root_.Pion.U64.bor (_root_.Pion.U32.to_uint64 lo) __t_6)
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.decimal.Decimal.mk lo64 hi raw_flags) : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
    else
      let div64 := (if raw_scale = 29#u32 then 10#u64 else (if raw_scale = 30#u32 then 100#u64 else 1000#u64))
      let c2 := (_root_.Pion.U32.to_uint64 hi)
      let __t_7 ← _root_.Pion.U64.div c2 div64
      let q2 := (_root_.Pion.U64.to_uint __t_7)
      let r2 := (_root_.Pion.U64.sub c2 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 q2) div64))
      let __t_8 ← _root_.Pion.U64.shl r2 32#u64
      let c1 := (_root_.Pion.U64.bor __t_8 (_root_.Pion.U32.to_uint64 mid))
      let __t_9 ← _root_.Pion.U64.div c1 div64
      let q1 := (_root_.Pion.U64.to_uint __t_9)
      let r1 := (_root_.Pion.U64.sub c1 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 q1) div64))
      let __t_10 ← _root_.Pion.U64.shl r1 32#u64
      let c0 := (_root_.Pion.U64.bor __t_10 (_root_.Pion.U32.to_uint64 lo))
      let __t_11 ← _root_.Pion.U64.div c0 div64
      let q0 := (_root_.Pion.U64.to_uint __t_11)
      let rem := (_root_.Pion.U64.to_uint (_root_.Pion.U64.sub c0 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 q0) div64)))
      let (q01, q11, q21) ← do
        if rem >= 5#u32 then
          let s0 := (_root_.Pion.U64.add (_root_.Pion.U32.to_uint64 q0) 1#u64)
          let q02 := (_root_.Pion.U64.to_uint s0)
          if s0 > 4294967295#u64 then
            let s1 := (_root_.Pion.U64.add (_root_.Pion.U32.to_uint64 q1) 1#u64)
            let q12 := (_root_.Pion.U64.to_uint s1)
            if s1 > 4294967295#u64 then
              let q22 := (_root_.Pion.U32.add q2 1#u32)
              _root_.Aeneas.Std.Result.ok (q02, q12, q22)
            else
              _root_.Aeneas.Std.Result.ok (q02, q12, q2)
          else
            _root_.Aeneas.Std.Result.ok (q02, q1, q2)
        else
          _root_.Aeneas.Std.Result.ok (q0, q1, q2)
      let __t_12 ← _root_.Pion.U64.shl (_root_.Pion.U32.to_uint64 q11) 32#u64
      let lo64_1 := (_root_.Pion.U64.bor (_root_.Pion.U32.to_uint64 q01) __t_12)
      let __t_13 ← _root_.decimal.make_flags neg _root_.decimal.MAX_SCALE
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.decimal.Decimal.mk lo64_1 q21 __t_13) : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))

/-- `fn:decimal::Decimal::neg` -/
def Decimal.neg (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  if ((self.lo64 == 0#u64) && (self.hi == 0#u32)) then
    _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk 0#u64 0#u32 (_root_.Pion.U32.bxor self.flags _root_.decimal.SIGN_MASK))
  else
    _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk self.lo64 self.hi (_root_.Pion.U32.bxor self.flags _root_.decimal.SIGN_MASK))

/-- `fn:decimal::Decimal::abs` -/
def Decimal.abs (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk self.lo64 self.hi (_root_.Pion.U32.band self.flags 2147483647#u32))

/-- `fn:decimal::reduce_scale_overflow96` -/
def reduce_scale_overflow96 (lo64_in : _root_.Aeneas.Std.U64) (hi_in : _root_.Aeneas.Std.U32) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32) := do
  let __t ← _root_.Pion.U64.shl 1#u64 32#u64
  let num := (_root_.Pion.U64.add (_root_.Pion.U32.to_uint64 hi_in) __t)
  let __t_1 ← _root_.Pion.U64.div num 10#u64
  let hi := (_root_.Pion.U64.to_uint __t_1)
  let __t_2 ← _root_.Pion.U64.shl (_root_.Pion.U64.sub num (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 hi) 10#u64)) 32#u64
  let __t_3 ← _root_.Pion.U64.shr lo64_in 32#u64
  let num1 := (_root_.Pion.U64.add __t_2 __t_3)
  let __t_4 ← _root_.Pion.U64.div num1 10#u64
  let div_ := (_root_.Pion.U64.to_uint __t_4)
  let __t_5 ← _root_.Pion.U64.shl (_root_.Pion.U64.sub num1 (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 div_) 10#u64)) 32#u64
  let num2 := (_root_.Pion.U64.add __t_5 (_root_.Pion.U64.band lo64_in 4294967295#u64))
  let lo64 ← _root_.Pion.U64.shl (_root_.Pion.U32.to_uint64 div_) 32#u64
  let __t_7 ← _root_.Pion.U64.div num2 10#u64
  let div_1 := (_root_.Pion.U64.to_uint __t_7)
  let lo641 := (_root_.Pion.U64.add lo64 (_root_.Pion.U32.to_uint64 div_1))
  let rem := (_root_.Pion.U32.sub (_root_.Pion.U64.to_uint num2) (_root_.Pion.U32.mul div_1 10#u32))
  if ((_root_.Decidable.decide (rem >= 5#u32)) && ((_root_.Decidable.decide (rem > 5#u32)) || ((_root_.Pion.U64.band lo641 1#u64) != 0#u64))) then
    let lo642 := (_root_.Pion.U64.add lo641 1#u64)
    if lo642 = 0#u64 then
      let hi1 := (_root_.Pion.U32.add hi 1#u32)
      _root_.Aeneas.Std.Result.ok (lo642, hi1, (_root_.Pion.U32.sub scale 1#u32))
    else
      _root_.Aeneas.Std.Result.ok (lo642, hi, (_root_.Pion.U32.sub scale 1#u32))
  else
    _root_.Aeneas.Std.Result.ok (lo641, hi, (_root_.Pion.U32.sub scale 1#u32))

/-- `fn:decimal::make_decimal_nonzero_sign` -/
def make_decimal_nonzero_sign (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) (negative : _root_.Bool) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  let neg := (if ((lo64 == 0#u64) && (hi == 0#u32)) then _root_.Bool.false else negative)
  let __t ← _root_.decimal.make_flags neg scale
  _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk lo64 hi __t)

/-- `fn:decimal::aligned_add_96` -/
def aligned_add_96 (a_lo : _root_.Aeneas.Std.U64) (a_hi : _root_.Aeneas.Std.U32) (b_lo : _root_.Aeneas.Std.U64) (b_hi : _root_.Aeneas.Std.U32) (negative : _root_.Bool) (scale : _root_.Aeneas.Std.U32) (subtract : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError) := do
  if subtract then
    let a_ge_b := (if a_hi ≠ b_hi then (_root_.Decidable.decide (a_hi > b_hi)) else (_root_.Decidable.decide (a_lo >= b_lo)))
    if a_ge_b then
      let borrow := (if a_lo < b_lo then 1#u32 else 0#u32)
      let lo := (_root_.Pion.U64.sub a_lo b_lo)
      let hi := (_root_.Pion.U32.sub (_root_.Pion.U32.sub a_hi b_hi) borrow)
      let __t ← _root_.decimal.make_decimal_nonzero_sign lo hi negative scale
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
    else
      let borrow_1 := (if b_lo < a_lo then 1#u32 else 0#u32)
      let lo_1 := (_root_.Pion.U64.sub b_lo a_lo)
      let hi_1 := (_root_.Pion.U32.sub (_root_.Pion.U32.sub b_hi a_hi) borrow_1)
      let __t_1 ← _root_.decimal.make_decimal_nonzero_sign lo_1 hi_1 (!negative) scale
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_1 : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
  else
    let lo_2 := (_root_.Pion.U64.add a_lo b_lo)
    let carry := (if lo_2 < a_lo then 1#u64 else 0#u64)
    let hi64 := (_root_.Pion.U64.add (_root_.Pion.U64.add (_root_.Pion.U32.to_uint64 a_hi) (_root_.Pion.U32.to_uint64 b_hi)) carry)
    if hi64 > 4294967295#u64 then
      if scale = 0#u32 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.decimal.DecimalError.Overflow : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
      else
        let __t_3 ← _root_.decimal.reduce_scale_overflow96 lo_2 (_root_.Pion.U64.to_uint hi64) scale
        let (rlo, rhi, rscale) := __t_3
        let __t_4 ← _root_.decimal.make_decimal_nonzero_sign rlo rhi negative rscale
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_4 : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
    else
      let __t_5 ← _root_.decimal.make_decimal_nonzero_sign lo_2 (_root_.Pion.U64.to_uint hi64) negative scale
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_5 : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))

/-- `fn:decimal::inc96` -/
def inc96 (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32 × _root_.Bool) := do
  let nlo := (_root_.Pion.U64.add lo64 1#u64)
  if nlo ≠ 0#u64 then
    _root_.Aeneas.Std.Result.ok (nlo, hi, _root_.Bool.false)
  else
    let nhi := (_root_.Pion.U32.add hi 1#u32)
    if nhi ≠ 0#u32 then
      _root_.Aeneas.Std.Result.ok (0#u64, nhi, _root_.Bool.false)
    else
      _root_.Aeneas.Std.Result.ok (0#u64, 0#u32, _root_.Bool.true)

/-- `fn:decimal::mul10_add96` -/
def mul10_add96 (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) (digit : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32 × _root_.Bool) := do
  let lo_part := (_root_.Pion.U64.add (_root_.Pion.U64.mul (_root_.Pion.U64.band lo64 4294967295#u64) 10#u64) digit)
  let __t ← _root_.Pion.U64.shr lo64 32#u64
  let __t_1 ← _root_.Pion.U64.shr lo_part 32#u64
  let mid_part := (_root_.Pion.U64.add (_root_.Pion.U64.mul __t 10#u64) __t_1)
  let __t_2 ← _root_.Pion.U64.shr mid_part 32#u64
  let hi_part := (_root_.Pion.U64.add (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 hi) 10#u64) __t_2)
  if hi_part > 4294967295#u64 then
    _root_.Aeneas.Std.Result.ok (lo64, hi, _root_.Bool.true)
  else
    let __t_3 ← _root_.Pion.U64.shl mid_part 32#u64
    let nlo64 := (_root_.Pion.U64.bor (_root_.Pion.U64.band lo_part 4294967295#u64) __t_3)
    _root_.Aeneas.Std.Result.ok (nlo64, (_root_.Pion.U64.to_uint hi_part), _root_.Bool.false)

/-- `fn:decimal::make_decimal` -/
def make_decimal (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) (negative : _root_.Bool) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  let __t ← _root_.decimal.make_flags negative scale
  _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk lo64 hi __t)

def scale_up_96_loop0.body (target : _root_.Aeneas.Std.U32) (cur_scale : _root_.Aeneas.Std.U32) (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32) (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32)) := do
  if cur_scale < target then
    let t_lo := (_root_.Pion.U64.mul (_root_.Pion.U64.band lo64 4294967295#u64) 10#u64)
    let __t ← _root_.Pion.U64.shr lo64 32#u64
    let __t_1 ← _root_.Pion.U64.shr t_lo 32#u64
    let t_mid := (_root_.Pion.U64.add (_root_.Pion.U64.mul __t 10#u64) __t_1)
    let __t_2 ← _root_.Pion.U64.shr t_mid 32#u64
    let t_hi := (_root_.Pion.U64.add (_root_.Pion.U64.mul (_root_.Pion.U32.to_uint64 hi) 10#u64) __t_2)
    if t_hi > 4294967295#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (cur_scale, lo64, hi))
    else
      let __t_3 ← _root_.Pion.U64.shl t_mid 32#u64
      let lo641 := (_root_.Pion.U64.bor (_root_.Pion.U64.band t_lo 4294967295#u64) __t_3)
      let hi1 := (_root_.Pion.U64.to_uint t_hi)
      let cur_scale1 := (_root_.Pion.U32.add cur_scale 1#u32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (cur_scale1, lo641, hi1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (cur_scale, lo64, hi))

def scale_up_96_loop0 (target : _root_.Aeneas.Std.U32) (cur_scale : _root_.Aeneas.Std.U32) (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U32) :=
  _root_.Aeneas.Std.loop (fun (cur_scale, lo64, hi) => _root_.decimal.scale_up_96_loop0.body target cur_scale lo64 hi) (cur_scale, lo64, hi)

/-- `fn:decimal::scale_up_96` -/
def scale_up_96 (lo64_in : _root_.Aeneas.Std.U64) (hi_in : _root_.Aeneas.Std.U32) (old_scale : _root_.Aeneas.Std.U32) (target : _root_.Aeneas.Std.U32) (negative : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  let lo64 := lo64_in
  let hi := hi_in
  let cur_scale := old_scale
  let (cur_scale1, lo641, hi1) ← _root_.decimal.scale_up_96_loop0 target cur_scale lo64 hi
  let __t_4 ← _root_.decimal.make_decimal lo641 hi1 negative cur_scale1
  _root_.Aeneas.Std.Result.ok __t_4

/-- `fn:decimal::Decimal::set_scale` -/
def Decimal.set_scale (self : _root_.decimal.Decimal) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError) := do
  if scale > _root_.decimal.MAX_SCALE then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.decimal.DecimalError.ScaleExceedsMaximumPrecision scale) : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
  else
    let __t ← _root_.decimal.Decimal.is_sign_negative self
    let __t_1 ← _root_.decimal.make_decimal self.lo64 self.hi __t scale
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_1 : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))

def truncate_core_loop0.body (drop : _root_.Aeneas.Std.I32) (q2 : _root_.Aeneas.Std.U32) (q1 : _root_.Aeneas.Std.U32) (q0 : _root_.Aeneas.Std.U32) (had_rem_1 : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Bool) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Bool)) := do
  if drop > 0#i32 then
    let step := (if drop > 9#i32 then 9#i32 else drop)
    let __t_6 ← _root_.decimal.pow10_u32 step
    let div64 := (_root_.Pion.U32.to_uint64 __t_6)
    let c2 := (_root_.Pion.U32.to_uint64 q2)
    let n2 ← _root_.Pion.U64.div c2 div64
    let r2 := (_root_.Pion.U64.sub c2 (_root_.Pion.U64.mul n2 div64))
    let q21 := (_root_.Pion.U64.to_uint n2)
    let __t_8 ← _root_.Pion.U64.shl r2 32#u64
    let c1 := (_root_.Pion.U64.bor __t_8 (_root_.Pion.U32.to_uint64 q1))
    let n1 ← _root_.Pion.U64.div c1 div64
    let r1 := (_root_.Pion.U64.sub c1 (_root_.Pion.U64.mul n1 div64))
    let q11 := (_root_.Pion.U64.to_uint n1)
    let __t_10 ← _root_.Pion.U64.shl r1 32#u64
    let c0 := (_root_.Pion.U64.bor __t_10 (_root_.Pion.U32.to_uint64 q0))
    let n0 ← _root_.Pion.U64.div c0 div64
    let r0 := (_root_.Pion.U64.sub c0 (_root_.Pion.U64.mul n0 div64))
    let q01 := (_root_.Pion.U64.to_uint n0)
    let had_rem_11 ← do
      if r0 ≠ 0#u64 then
        let had_rem_12 := _root_.Bool.true
        _root_.Aeneas.Std.Result.ok had_rem_12
      else
        _root_.Aeneas.Std.Result.ok had_rem_1
    let drop1 := (_root_.Pion.I32.sub drop step)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (drop1, q21, q11, q01, had_rem_11))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (drop, q2, q1, q0, had_rem_1))

def truncate_core_loop0 (drop : _root_.Aeneas.Std.I32) (q2 : _root_.Aeneas.Std.U32) (q1 : _root_.Aeneas.Std.U32) (q0 : _root_.Aeneas.Std.U32) (had_rem_1 : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Bool) :=
  _root_.Aeneas.Std.loop (fun (drop, q2, q1, q0, had_rem_1) => _root_.decimal.truncate_core_loop0.body drop q2 q1 q0 had_rem_1) (drop, q2, q1, q0, had_rem_1)

/-- `fn:decimal::truncate_core` -/
def truncate_core (self : _root_.decimal.Decimal) (target_scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.decimal.Decimal × _root_.Bool) := do
  let cur_scale ← _root_.decimal.Decimal.scale self
  if cur_scale <= target_scale then
    _root_.Aeneas.Std.Result.ok (self, _root_.Bool.false)
  else
    let drop := (_root_.Pion.U32.to_int (_root_.Pion.U32.sub cur_scale target_scale))
    if ((self.hi == 0#u32) && (_root_.Decidable.decide (drop <= 19#i32))) then
      let pow ← _root_.decimal.pow10_u64 drop
      let q ← _root_.Pion.U64.div self.lo64 pow
      let had_rem := ((_root_.Pion.U64.sub self.lo64 (_root_.Pion.U64.mul q pow)) != 0#u64)
      let __t_3 ← _root_.decimal.Decimal.is_sign_negative self
      let __t_4 ← _root_.decimal.make_decimal q 0#u32 __t_3 target_scale
      _root_.Aeneas.Std.Result.ok (__t_4, had_rem)
    else
      let q0 := (_root_.Pion.U64.to_uint self.lo64)
      let __t_5 ← _root_.Pion.U64.shr self.lo64 32#u64
      let q1 := (_root_.Pion.U64.to_uint __t_5)
      let q2 := self.hi
      let had_rem_1 := _root_.Bool.false
      let (drop1, q21, q11, q01, had_rem_11) ← _root_.decimal.truncate_core_loop0 drop q2 q1 q0 had_rem_1
      let __t_12 ← _root_.Pion.U64.shl (_root_.Pion.U32.to_uint64 q11) 32#u64
      let lo64 := (_root_.Pion.U64.bor (_root_.Pion.U32.to_uint64 q01) __t_12)
      let __t_13 ← _root_.decimal.Decimal.is_sign_negative self
      let __t_14 ← _root_.decimal.make_decimal lo64 q21 __t_13 target_scale
      _root_.Aeneas.Std.Result.ok (__t_14, had_rem_11)

/-- `fn:decimal::Decimal::trunc` -/
def Decimal.trunc (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  let __t ← _root_.decimal.truncate_core self 0#u32
  let (d, __u) := __t
  _root_.Aeneas.Std.Result.ok d

/-- `fn:decimal::make_decimal_raw` -/
def make_decimal_raw (lo64 : _root_.Aeneas.Std.U64) (hi : _root_.Aeneas.Std.U32) (flags : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.decimal.Decimal := do
  _root_.Aeneas.Std.Result.ok (_root_.decimal.Decimal.mk lo64 hi flags)

/-- `fn:decimal::Decimal::from_parts` -/
def Decimal.from_parts (lo : _root_.Aeneas.Std.U32) (mid : _root_.Aeneas.Std.U32) (hi : _root_.Aeneas.Std.U32) (negative : _root_.Bool) (scale : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError) := do
  if scale > _root_.decimal.MAX_SCALE then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.decimal.DecimalError.ScaleExceedsMaximumPrecision scale) : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))
  else
    let __t ← _root_.Pion.U64.shl (_root_.Pion.U32.to_uint64 mid) 32#u64
    let lo64 := (_root_.Pion.U64.bor (_root_.Pion.U32.to_uint64 lo) __t)
    let __t_1 ← _root_.decimal.make_flags negative scale
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.decimal.Decimal.mk lo64 hi __t_1) : (_root_.Pion.Res _root_.decimal.Decimal _root_.decimal.DecimalError))

/-- `fn:decimal::Decimal::is_zero` -/
def Decimal.is_zero (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((self.lo64 == 0#u64) && (self.hi == 0#u32))

/-- `fn:decimal::Decimal::lo` -/
def Decimal.lo (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_uint self.lo64)

/-- `fn:decimal::Decimal::mid` -/
def Decimal.mid (self : _root_.decimal.Decimal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.U64.shr self.lo64 32#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_uint __t)

def u96_cmp_loop0.body (a : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) (b : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if i >= 0#i32 then
    let __t ← _root_.Pion.FixedArray.get a i
    let __t_1 ← _root_.Pion.FixedArray.get b i
    if __t < __t_1 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (-1)#i32))
    else
      let __t_2 ← _root_.Pion.FixedArray.get a i
      let __t_3 ← _root_.Pion.FixedArray.get b i
      if __t_2 > __t_3 then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl 1#i32))
      else
        let i1 := (_root_.Pion.I32.sub i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def u96_cmp_loop0 (a : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) (b : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.decimal.u96_cmp_loop0.body a b i) i

/-- `fn:decimal::u96_cmp` -/
def u96_cmp (a : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) (b : (_root_.Pion.FixedArray _root_.Aeneas.Std.U32)) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let i := 2#i32
  let __s ← _root_.decimal.u96_cmp_loop0 a b i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok 0#i32

end decimal
