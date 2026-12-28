/- Models of functions of the package `uuid`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Uuid
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace uuid

/-- Pion `uuid::Ulid`. -/
abbrev Ulid := _root_.Pt.uuid.Ulid
@[match_pattern] abbrev Ulid.mk := @_root_.Pt.uuid.Ulid.mk

/-- Pion `uuid::Uuid`. -/
abbrev Uuid := _root_.Pt.uuid.Uuid
@[match_pattern] abbrev Uuid.mk := @_root_.Pt.uuid.Uuid.mk

/-- Pion `uuid::UlidError`. -/
abbrev UlidError := _root_.Pt.uuid.UlidError
@[match_pattern] abbrev UlidError.InvalidLength := @_root_.Pt.uuid.UlidError.InvalidLength
@[match_pattern] abbrev UlidError.InvalidChar := @_root_.Pt.uuid.UlidError.InvalidChar
@[match_pattern] abbrev UlidError.Overflow := @_root_.Pt.uuid.UlidError.Overflow
@[match_pattern] abbrev UlidError.InvalidTimestamp := @_root_.Pt.uuid.UlidError.InvalidTimestamp
@[match_pattern] abbrev UlidError.InvalidBytesLength := @_root_.Pt.uuid.UlidError.InvalidBytesLength

/-- Pion `uuid::UuidError`. -/
abbrev UuidError := _root_.Pt.uuid.UuidError
@[match_pattern] abbrev UuidError.InvalidLength := @_root_.Pt.uuid.UuidError.InvalidLength
@[match_pattern] abbrev UuidError.InvalidChar := @_root_.Pt.uuid.UuidError.InvalidChar
@[match_pattern] abbrev UuidError.InvalidGroup := @_root_.Pt.uuid.UuidError.InvalidGroup
@[match_pattern] abbrev UuidError.InvalidPrefix := @_root_.Pt.uuid.UuidError.InvalidPrefix
@[match_pattern] abbrev UuidError.InvalidTimestamp := @_root_.Pt.uuid.UuidError.InvalidTimestamp
@[match_pattern] abbrev UuidError.InvalidBytesLength := @_root_.Pt.uuid.UuidError.InvalidBytesLength
@[match_pattern] abbrev UuidError.SequenceOverflow := @_root_.Pt.uuid.UuidError.SequenceOverflow

/-- Pion `uuid::UuidVariant`. -/
abbrev UuidVariant := _root_.Pt.uuid.UuidVariant
@[match_pattern] abbrev UuidVariant.Ncs := @_root_.Pt.uuid.UuidVariant.Ncs
@[match_pattern] abbrev UuidVariant.Rfc4122 := @_root_.Pt.uuid.UuidVariant.Rfc4122
@[match_pattern] abbrev UuidVariant.Microsoft := @_root_.Pt.uuid.UuidVariant.Microsoft
@[match_pattern] abbrev UuidVariant.Future := @_root_.Pt.uuid.UuidVariant.Future
deriving instance _root_.BEq for _root_.Pt.uuid.UuidVariant
instance : _root_.Pion.Eq UuidVariant := { toBEq := _root_.inferInstance }

/-- Pion `uuid::UuidVersion`. -/
abbrev UuidVersion := _root_.Pt.uuid.UuidVersion
@[match_pattern] abbrev UuidVersion.Nil := @_root_.Pt.uuid.UuidVersion.Nil
@[match_pattern] abbrev UuidVersion.Mac := @_root_.Pt.uuid.UuidVersion.Mac
@[match_pattern] abbrev UuidVersion.Dce := @_root_.Pt.uuid.UuidVersion.Dce
@[match_pattern] abbrev UuidVersion.Md5 := @_root_.Pt.uuid.UuidVersion.Md5
@[match_pattern] abbrev UuidVersion.Random := @_root_.Pt.uuid.UuidVersion.Random
@[match_pattern] abbrev UuidVersion.Sha1 := @_root_.Pt.uuid.UuidVersion.Sha1
@[match_pattern] abbrev UuidVersion.SortMac := @_root_.Pt.uuid.UuidVersion.SortMac
@[match_pattern] abbrev UuidVersion.SortRand := @_root_.Pt.uuid.UuidVersion.SortRand
@[match_pattern] abbrev UuidVersion.Custom := @_root_.Pt.uuid.UuidVersion.Custom
@[match_pattern] abbrev UuidVersion.Max := @_root_.Pt.uuid.UuidVersion.Max
@[match_pattern] abbrev UuidVersion.Unknown := @_root_.Pt.uuid.UuidVersion.Unknown

/-- `fn:uuid::Ulid::from_parts` -/
def Ulid.from_parts (ts_ms : _root_.Aeneas.Std.I64) (rand_hi : _root_.Aeneas.Std.I64) (rand_lo : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError) := do
  if ((_root_.Decidable.decide (ts_ms < 0#i64)) || (_root_.Decidable.decide (ts_ms > 281474976710655#i64))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.uuid.UlidError.InvalidTimestamp ts_ms) : (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError))
  else
    let __t ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 ts_ms) 16#u64
    let hi := (_root_.Pion.U64.bor __t (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 rand_hi) 65535#u64))
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.uuid.Ulid.mk (_root_.Pion.U64.to_int64 hi) rand_lo) : (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError))

/-- `fn:uuid::Ulid::timestamp_ms` -/
def Ulid.timestamp_ms (self : _root_.uuid.Ulid) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.U64.shr (_root_.Pion.I64.to_uint64 self.hi) 16#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_int64 __t)

/-- `fn:uuid::Ulid::random_parts` -/
def Ulid.random_parts (self : _root_.uuid.Ulid) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64) := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.U64.to_int64 (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 self.hi) 65535#u64)), self.lo)

/-- `fn:uuid::Ulid::compare` -/
def Ulid.compare (self : _root_.uuid.Ulid) (other : _root_.uuid.Ulid) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let a_hi := (_root_.Pion.I64.to_uint64 self.hi)
  let b_hi := (_root_.Pion.I64.to_uint64 other.hi)
  if a_hi < b_hi then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if a_hi > b_hi then
      _root_.Aeneas.Std.Result.ok 1#i32
    else
      let a_lo := (_root_.Pion.I64.to_uint64 self.lo)
      let b_lo := (_root_.Pion.I64.to_uint64 other.lo)
      _root_.Aeneas.Std.Result.ok (if a_lo < b_lo then (-1)#i32 else (if a_lo > b_lo then 1#i32 else 0#i32))

/-- `fn:uuid::Ulid::increment` -/
def Ulid.increment (self : _root_.uuid.Ulid) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError) := do
  let lo := (_root_.Pion.I64.to_uint64 self.lo)
  if lo = 18446744073709551615#u64 then
    let hi := (_root_.Pion.I64.to_uint64 self.hi)
    let rhi := (_root_.Pion.U64.band hi 65535#u64)
    if rhi = 65535#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.uuid.UlidError.Overflow : (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError))
    else
      let next_hi := (_root_.Pion.U64.bor (_root_.Pion.U64.band hi 18446744073709486080#u64) (_root_.Pion.U64.add rhi 1#u64))
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.uuid.Ulid.mk (_root_.Pion.U64.to_int64 next_hi) 0#i64) : (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.uuid.Ulid.mk self.hi (_root_.Pion.U64.to_int64 (_root_.Pion.U64.add lo 1#u64))) : (_root_.Pion.Res _root_.uuid.Ulid _root_.uuid.UlidError))

/-- `fn:uuid::hex_val_char` -/
def hex_val_char (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (-1)#i32)))

/-- `fn:uuid::hex_char_lower` -/
def hex_char_lower (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub 9#i32 d) 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte (_root_.Pion.I32.add (_root_.Pion.I32.add d 48#i32) (_root_.Pion.I32.band __t 39#i32)))

/-- `fn:uuid::hex_char_upper` -/
def hex_char_upper (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub 9#i32 d) 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte (_root_.Pion.I32.add (_root_.Pion.I32.add d 48#i32) (_root_.Pion.I32.band __t 7#i32)))

/-- `fn:uuid::ascii_lower` -/
def ascii_lower (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.add c 32#i32) else c)

/-- `fn:uuid::set_version_and_variant` -/
def set_version_and_variant (hi : _root_.Aeneas.Std.U64) (lo : _root_.Aeneas.Std.U64) (ver : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.uuid.Uuid := do
  let __t ← _root_.Pion.U64.shl (_root_.Pion.U64.band ver 15#u64) 12#u64
  let nh := (_root_.Pion.U64.bor (_root_.Pion.U64.band hi 18446744073709490175#u64) __t)
  let nl := (_root_.Pion.U64.bor (_root_.Pion.U64.band lo 4611686018427387903#u64) 9223372036854775808#u64)
  _root_.Aeneas.Std.Result.ok (_root_.uuid.Uuid.mk (_root_.Pion.U64.to_int64 nh) (_root_.Pion.U64.to_int64 nl))

/-- `fn:uuid::Uuid::nil` -/
def Uuid.nil :
    _root_.Aeneas.Std.Result _root_.uuid.Uuid := do
  _root_.Aeneas.Std.Result.ok (_root_.uuid.Uuid.mk 0#i64 0#i64)

/-- `fn:uuid::Uuid::max` -/
def Uuid.max :
    _root_.Aeneas.Std.Result _root_.uuid.Uuid := do
  _root_.Aeneas.Std.Result.ok (_root_.uuid.Uuid.mk (-1)#i64 (-1)#i64)

/-- `fn:uuid::Uuid::from_u64_pair` -/
def Uuid.from_u64_pair (hi : _root_.Aeneas.Std.U64) (lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.uuid.Uuid := do
  _root_.Aeneas.Std.Result.ok (_root_.uuid.Uuid.mk (_root_.Pion.U64.to_int64 hi) (_root_.Pion.U64.to_int64 lo))

/-- `fn:uuid::Uuid::as_u64_pair` -/
def Uuid.as_u64_pair (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I64.to_uint64 self.hi), (_root_.Pion.I64.to_uint64 self.lo))

/-- `fn:uuid::Uuid::from_bytes` -/
def Uuid.from_bytes (bytes : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError) := do
  let n ← _root_.Pion.Bytes.length bytes
  if n ≠ 16#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.uuid.UuidError.InvalidBytesLength n) : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))
  else
    let __t_1 ← _root_.Pion.Bytes.get bytes 0#i32
    let __t_2 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_1))) 56#u64
    let __t_3 ← _root_.Pion.Bytes.get bytes 1#i32
    let __t_4 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_3))) 48#u64
    let __t_5 ← _root_.Pion.Bytes.get bytes 2#i32
    let __t_6 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_5))) 40#u64
    let __t_7 ← _root_.Pion.Bytes.get bytes 3#i32
    let __t_8 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_7))) 32#u64
    let __t_9 ← _root_.Pion.Bytes.get bytes 4#i32
    let __t_10 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_9))) 24#u64
    let __t_11 ← _root_.Pion.Bytes.get bytes 5#i32
    let __t_12 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_11))) 16#u64
    let __t_13 ← _root_.Pion.Bytes.get bytes 6#i32
    let __t_14 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_13))) 8#u64
    let __t_15 ← _root_.Pion.Bytes.get bytes 7#i32
    let hi := (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor __t_2 __t_4) __t_6) __t_8) __t_10) __t_12) __t_14) (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_15))))
    let __t_16 ← _root_.Pion.Bytes.get bytes 8#i32
    let __t_17 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_16))) 56#u64
    let __t_18 ← _root_.Pion.Bytes.get bytes 9#i32
    let __t_19 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_18))) 48#u64
    let __t_20 ← _root_.Pion.Bytes.get bytes 10#i32
    let __t_21 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_20))) 40#u64
    let __t_22 ← _root_.Pion.Bytes.get bytes 11#i32
    let __t_23 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_22))) 32#u64
    let __t_24 ← _root_.Pion.Bytes.get bytes 12#i32
    let __t_25 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_24))) 24#u64
    let __t_26 ← _root_.Pion.Bytes.get bytes 13#i32
    let __t_27 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_26))) 16#u64
    let __t_28 ← _root_.Pion.Bytes.get bytes 14#i32
    let __t_29 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_28))) 8#u64
    let __t_30 ← _root_.Pion.Bytes.get bytes 15#i32
    let lo := (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor (_root_.Pion.U64.bor __t_17 __t_19) __t_21) __t_23) __t_25) __t_27) __t_29) (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_30))))
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.uuid.Uuid.mk (_root_.Pion.U64.to_int64 hi) (_root_.Pion.U64.to_int64 lo)) : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))

/-- `fn:uuid::Uuid::new_v7_from_parts` -/
def Uuid.new_v7_from_parts (unix_ts_ms : _root_.Aeneas.Std.I64) (rand_a : _root_.Aeneas.Std.I32) (rand_b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError) := do
  if ((_root_.Decidable.decide (unix_ts_ms < 0#i64)) || (_root_.Decidable.decide (unix_ts_ms > 281474976710655#i64))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.uuid.UuidError.InvalidTimestamp unix_ts_ms) : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))
  else
    let __t ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 unix_ts_ms) 16#u64
    let hi := (_root_.Pion.U64.bor (_root_.Pion.U64.bor __t 28672#u64) (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 rand_a)) 4095#u64))
    let lo := (_root_.Pion.U64.bor (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 rand_b) 4611686018427387903#u64) 9223372036854775808#u64)
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.uuid.Uuid.mk (_root_.Pion.U64.to_int64 hi) (_root_.Pion.U64.to_int64 lo)) : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))

/-- `fn:uuid::Uuid::new_v8` -/
def Uuid.new_v8 (custom : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError) := do
  let __t ← _root_.uuid.Uuid.from_bytes custom
  match __t with
  | .Ok u =>
    let __t_2 ← _root_.uuid.set_version_and_variant (_root_.Pion.I64.to_uint64 u.hi) (_root_.Pion.I64.to_uint64 u.lo) 8#u64
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_2 : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))
  | .Err e =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err e : (_root_.Pion.Res _root_.uuid.Uuid _root_.uuid.UuidError))

/-- `fn:uuid::Uuid::is_nil` -/
def Uuid.is_nil (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((self.hi == 0#i64) && (self.lo == 0#i64))

/-- `fn:uuid::Uuid::is_max` -/
def Uuid.is_max (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((self.hi == (-1)#i64) && (self.lo == (-1)#i64))

/-- `fn:uuid::Uuid::version_num` -/
def Uuid.version_num (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.U64.shr (_root_.Pion.I64.to_uint64 self.hi) 12#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t 15#u64))

/-- `fn:uuid::Uuid::variant` -/
def Uuid.variant (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.uuid.UuidVariant := do
  let __t ← _root_.Pion.U64.shr (_root_.Pion.I64.to_uint64 self.lo) 61#u64
  let top3 := (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t 7#u64))
  _root_.Aeneas.Std.Result.ok (if top3 < 4#i32 then _root_.uuid.UuidVariant.Ncs else (if top3 < 6#i32 then _root_.uuid.UuidVariant.Rfc4122 else (if top3 = 6#i32 then _root_.uuid.UuidVariant.Microsoft else _root_.uuid.UuidVariant.Future)))

/-- `fn:uuid::Uuid::version` -/
def Uuid.version (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.uuid.UuidVersion := do
  let __t ← _root_.uuid.Uuid.is_nil self
  if __t then
    _root_.Aeneas.Std.Result.ok _root_.uuid.UuidVersion.Nil
  else
    let __t_1 ← _root_.uuid.Uuid.is_max self
    if __t_1 then
      _root_.Aeneas.Std.Result.ok _root_.uuid.UuidVersion.Max
    else
      let v ← _root_.uuid.Uuid.version_num self
      _root_.Aeneas.Std.Result.ok (if v = 1#i32 then _root_.uuid.UuidVersion.Mac else (if v = 2#i32 then _root_.uuid.UuidVersion.Dce else (if v = 3#i32 then _root_.uuid.UuidVersion.Md5 else (if v = 4#i32 then _root_.uuid.UuidVersion.Random else (if v = 5#i32 then _root_.uuid.UuidVersion.Sha1 else (if v = 6#i32 then _root_.uuid.UuidVersion.SortMac else (if v = 7#i32 then _root_.uuid.UuidVersion.SortRand else (if v = 8#i32 then _root_.uuid.UuidVersion.Custom else (_root_.uuid.UuidVersion.Unknown v)))))))))

/-- `fn:uuid::Uuid::timestamp_ms` -/
def Uuid.timestamp_ms (self : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I64) := do
  let __t ← _root_.uuid.Uuid.version self
  match __t with
  | .SortRand =>
    let __t_2 ← _root_.Pion.U64.shr (_root_.Pion.I64.to_uint64 self.hi) 16#u64
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.U64.to_int64 __t_2) : (_root_.Option _root_.Aeneas.Std.I64))
  | .Mac =>
    let hi := (_root_.Pion.I64.to_uint64 self.hi)
    let __t_3 ← _root_.Pion.U64.shr hi 32#u64
    let time_low := (_root_.Pion.U64.band __t_3 4294967295#u64)
    let __t_4 ← _root_.Pion.U64.shr hi 16#u64
    let time_mid := (_root_.Pion.U64.band __t_4 65535#u64)
    let time_hi := (_root_.Pion.U64.band hi 4095#u64)
    let __t_5 ← _root_.Pion.U64.shl time_hi 48#u64
    let __t_6 ← _root_.Pion.U64.shl time_mid 32#u64
    let ticks := (_root_.Pion.U64.bor (_root_.Pion.U64.bor __t_5 __t_6) time_low)
    let unix_ticks := (_root_.Pion.U64.sub ticks 122192928000000000#u64)
    let __t_7 ← _root_.Pion.U64.div unix_ticks 10000#u64
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.U64.to_int64 __t_7) : (_root_.Option _root_.Aeneas.Std.I64))
  | .SortMac =>
    let hi_1 := (_root_.Pion.I64.to_uint64 self.hi)
    let __t_8 ← _root_.Pion.U64.shr hi_1 32#u64
    let __t_9 ← _root_.Pion.U64.shl __t_8 28#u64
    let __t_10 ← _root_.Pion.U64.shr hi_1 16#u64
    let __t_11 ← _root_.Pion.U64.shl (_root_.Pion.U64.band __t_10 65535#u64) 12#u64
    let ticks_1 := (_root_.Pion.U64.bor (_root_.Pion.U64.bor __t_9 __t_11) (_root_.Pion.U64.band hi_1 4095#u64))
    let unix_ticks_1 := (_root_.Pion.U64.sub ticks_1 122192928000000000#u64)
    let __t_12 ← _root_.Pion.U64.div unix_ticks_1 10000#u64
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.U64.to_int64 __t_12) : (_root_.Option _root_.Aeneas.Std.I64))
  | _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))

/-- `fn:uuid::Uuid::compare` -/
def Uuid.compare (self : _root_.uuid.Uuid) (other : _root_.uuid.Uuid) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let a_hi := (_root_.Pion.I64.to_uint64 self.hi)
  let b_hi := (_root_.Pion.I64.to_uint64 other.hi)
  if a_hi < b_hi then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if a_hi > b_hi then
      _root_.Aeneas.Std.Result.ok 1#i32
    else
      let a_lo := (_root_.Pion.I64.to_uint64 self.lo)
      let b_lo := (_root_.Pion.I64.to_uint64 other.lo)
      _root_.Aeneas.Std.Result.ok (if a_lo < b_lo then (-1)#i32 else (if a_lo > b_lo then 1#i32 else 0#i32))

end uuid
