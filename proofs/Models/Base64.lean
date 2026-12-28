/- Models of functions of the package `base64`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Base64
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace base64

/-- `fn:base64::b32_tail_symbols` -/
def b32_tail_symbols (rem : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if rem = 0#i32 then 0#i32 else (if rem = 1#i32 then 2#i32 else (if rem = 2#i32 then 4#i32 else (if rem = 3#i32 then 5#i32 else 7#i32))))

/-- `fn:base64::b32_encoded_len` -/
def b32_encoded_len (n : _root_.Aeneas.Std.I32) (pad : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if n <= 0#i32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let n64 := (_root_.Pion.I32.to_int64 n)
    let full ← _root_.Pion.I64.div n64 5#i64
    let rem := (_root_.Pion.I64.to_int (_root_.Pion.I64.sub n64 (_root_.Pion.I64.mul full 5#i64)))
    let __t_1 ← _root_.base64.b32_tail_symbols rem
    let tail := (_root_.Pion.I32.to_int64 __t_1)
    let res := (if (pad && (rem != 0#i32)) then (_root_.Pion.I64.mul (_root_.Pion.I64.add full 1#i64) 8#i64) else (_root_.Pion.I64.add (_root_.Pion.I64.mul full 8#i64) tail))
    _root_.Aeneas.Std.Result.ok (if res > 2147483647#i64 then 2147483647#i32 else (_root_.Pion.I64.to_int res))

/-- `fn:base64::b32_tail_bytes` -/
def b32_tail_bytes (rem : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if rem = 0#i32 then 0#i32 else (if rem = 2#i32 then 1#i32 else (if rem = 4#i32 then 2#i32 else (if rem = 5#i32 then 3#i32 else (if rem = 7#i32 then 4#i32 else (-1)#i32)))))

/-- `fn:base64::encoded_len` -/
def encoded_len (n : _root_.Aeneas.Std.I32) (pad : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if n <= 0#i32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let n64 := (_root_.Pion.I32.to_int64 n)
    if pad then
      let __t ← _root_.Pion.I64.div (_root_.Pion.I64.add n64 2#i64) 3#i64
      let res := (_root_.Pion.I64.mul __t 4#i64)
      _root_.Aeneas.Std.Result.ok (if res > 2147483647#i64 then 2147483647#i32 else (_root_.Pion.I64.to_int res))
    else
      let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.add (_root_.Pion.I64.mul n64 4#i64) 2#i64) 3#i64
      let res1 := __t_1
      _root_.Aeneas.Std.Result.ok (if res1 > 2147483647#i64 then 2147483647#i32 else (_root_.Pion.I64.to_int res1))

/-- `fn:base64::b64_decoded_len` -/
def b64_decoded_len (unpadded_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if unpadded_len < 0#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let rem := (_root_.Pion.I32.band unpadded_len 3#i32)
    if rem = 1#i32 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let __t ← _root_.Pion.I32.shr unpadded_len 2#i32
      let __t_1 := (_root_.Pion.I32.mul __t 3#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t_1 (if rem = 0#i32 then 0#i32 else (_root_.Pion.I32.sub rem 1#i32)))

/-- `fn:base64::b64_pack3` -/
def b64_pack3 (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl b0 16#i32
  let __t_1 ← _root_.Pion.I32.shl b1 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t __t_1) b2)

/-- `fn:base64::b64_pack4_sextets` -/
def b64_pack4_sextets (s0 : _root_.Aeneas.Std.I32) (s1 : _root_.Aeneas.Std.I32) (s2 : _root_.Aeneas.Std.I32) (s3 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl s0 18#i32
  let __t_1 ← _root_.Pion.I32.shl s1 12#i32
  let __t_2 ← _root_.Pion.I32.shl s2 6#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t __t_1) __t_2) s3)

/-- `fn:base64::hex_encoded_len` -/
def hex_encoded_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if n <= 0#i32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let res := (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 n) 2#i64)
    _root_.Aeneas.Std.Result.ok (if res > 2147483647#i64 then 2147483647#i32 else (_root_.Pion.I64.to_int res))

/-- `fn:base64::hex_decoded_len` -/
def hex_decoded_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if n < 0#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if (_root_.Pion.I32.band n 1#i32) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let __t ← _root_.Pion.I32.shr n 1#i32
      _root_.Aeneas.Std.Result.ok __t

/-- `fn:base64::hex_pack_byte` -/
def hex_pack_byte (hi : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl hi 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t lo)

end base64
