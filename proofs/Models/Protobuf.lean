/- Models of functions of the package `protobuf`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Protobuf
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace protobuf

/-- Pion `protobuf::WireType`. -/
abbrev WireType := _root_.Pt.protobuf.WireType
@[match_pattern] abbrev WireType.Varint := @_root_.Pt.protobuf.WireType.Varint
@[match_pattern] abbrev WireType.Fixed64 := @_root_.Pt.protobuf.WireType.Fixed64
@[match_pattern] abbrev WireType.LengthDelimited := @_root_.Pt.protobuf.WireType.LengthDelimited
@[match_pattern] abbrev WireType.StartGroup := @_root_.Pt.protobuf.WireType.StartGroup
@[match_pattern] abbrev WireType.EndGroup := @_root_.Pt.protobuf.WireType.EndGroup
@[match_pattern] abbrev WireType.Fixed32 := @_root_.Pt.protobuf.WireType.Fixed32
deriving instance _root_.BEq for _root_.Pt.protobuf.WireType
instance : _root_.Pion.Eq WireType := { toBEq := _root_.inferInstance }

/-- `fn:protobuf::wire_type_code` -/
def wire_type_code (wt : _root_.protobuf.WireType) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match wt with
  | .Varint =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .Fixed64 =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .LengthDelimited =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .StartGroup =>
    _root_.Aeneas.Std.Result.ok 3#i32
  | .EndGroup =>
    _root_.Aeneas.Std.Result.ok 4#i32
  | .Fixed32 =>
    _root_.Aeneas.Std.Result.ok 5#i32

/-- `fn:protobuf::wire_type_from_code` -/
def wire_type_from_code (code : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.protobuf.WireType) := do
  let __t_1 := code
  if __t_1 = 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.Varint : (_root_.Option _root_.protobuf.WireType))
  else
    let __t_3 := code
    if __t_3 = 1#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.Fixed64 : (_root_.Option _root_.protobuf.WireType))
    else
      let __t_5 := code
      if __t_5 = 2#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.LengthDelimited : (_root_.Option _root_.protobuf.WireType))
      else
        let __t_7 := code
        if __t_7 = 3#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.StartGroup : (_root_.Option _root_.protobuf.WireType))
        else
          let __t_9 := code
          if __t_9 = 4#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.EndGroup : (_root_.Option _root_.protobuf.WireType))
          else
            let __t_11 := code
            if __t_11 = 5#i32 then
              _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.protobuf.WireType.Fixed32 : (_root_.Option _root_.protobuf.WireType))
            else
              let __t_12 := (_root_.Option.none : (_root_.Option _root_.protobuf.WireType))
              _root_.Aeneas.Std.Result.ok __t_12

/-- `fn:protobuf::zigzag_encode_i32` -/
def zigzag_encode_i32 (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 n) 32#i32
  let n32 ← _root_.Pion.I64.shr_i32 __t 32#i32
  let __t_2 ← _root_.Pion.I64.shl_i32 n32 1#i32
  let __t_3 ← _root_.Pion.I64.shr_i32 n32 63#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.band (_root_.Pion.I64.bxor __t_2 __t_3) 4294967295#i64)

/-- `fn:protobuf::zigzag_decode_i32` -/
def zigzag_decode_i32 (u : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let u32 := (_root_.Pion.I64.band u 4294967295#i64)
  let __t ← _root_.Pion.I64.shr_i32 u32 1#i32
  let v := (_root_.Pion.I64.bxor __t (_root_.Pion.I64.neg (_root_.Pion.I64.band u32 1#i64)))
  let __t_1 ← _root_.Pion.I64.shl_i32 v 32#i32
  let __t_2 ← _root_.Pion.I64.shr_i32 __t_1 32#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int __t_2)

/-- `fn:protobuf::zigzag_encode_i64` -/
def zigzag_encode_i64 (n : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let __t ← _root_.Pion.I64.shl_i32 n 1#i32
  let __t_1 ← _root_.Pion.I64.shr_i32 n 63#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_uint64 (_root_.Pion.I64.bxor __t __t_1))

/-- `fn:protobuf::zigzag_decode_i64` -/
def zigzag_decode_i64 (u : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.U64.shr u 1#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bxor (_root_.Pion.U64.to_int64 __t) (_root_.Pion.I64.neg (_root_.Pion.U64.to_int64 (_root_.Pion.U64.band u 1#u64))))

/-- `fn:protobuf::varint_len_u64` -/
def varint_len_u64 (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if v < 128#u64 then 1#i32 else (if v < 16384#u64 then 2#i32 else (if v < 2097152#u64 then 3#i32 else (if v < 268435456#u64 then 4#i32 else (if v < 34359738368#u64 then 5#i32 else (if v < 4398046511104#u64 then 6#i32 else (if v < 562949953421312#u64 then 7#i32 else (if v < 72057594037927936#u64 then 8#i32 else (if v < 9223372036854775808#u64 then 9#i32 else 10#i32)))))))))

/-- `fn:protobuf::encode_tag_raw` -/
def encode_tag_raw (field_number : _root_.Aeneas.Std.I32) (wire_type : _root_.protobuf.WireType) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let wt ← _root_.protobuf.wire_type_code wire_type
  let __t_1 ← _root_.Pion.U64.shl (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 field_number)) 3#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.bor __t_1 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 wt)))

/-- `fn:protobuf::decode_tag_wire_type` -/
def decode_tag_wire_type (raw : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_int (_root_.Pion.U64.band raw 7#u64))

/-- `fn:protobuf::decode_tag_field_num` -/
def decode_tag_field_num (raw : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.U64.shr raw 3#u64
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_int __t)

end protobuf
