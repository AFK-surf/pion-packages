/- Models of functions of the package `resp`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Resp
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace resp

/-- Pion `resp::RespLimits`. -/
abbrev RespLimits := _root_.Pt.resp.RespLimits
@[match_pattern] abbrev RespLimits.mk := @_root_.Pt.resp.RespLimits.mk

/-- `fn:resp::crc16_bit_step` -/
def crc16_bit_step (crc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.I32.band crc 32768#i32) ≠ 0#i32 then
    let __t ← _root_.Pion.I32.shl crc 1#i32
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band (_root_.Pion.I32.bxor __t 4129#i32) 65535#i32)
  else
    let __t_1 ← _root_.Pion.I32.shl crc 1#i32
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t_1 65535#i32)

/-- `fn:resp::crc16_to_slot` -/
def crc16_to_slot (crc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band crc 16383#i32)

/-- `fn:resp::is_valid_cluster_slot` -/
def is_valid_cluster_slot (slot : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (slot >= 0#i32)) && (_root_.Decidable.decide (slot <= 16383#i32)))

/-- `fn:resp::i64_parse_will_overflow` -/
def i64_parse_will_overflow (acc : _root_.Aeneas.Std.I64) (d : _root_.Aeneas.Std.I64) (neg : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if neg then ((_root_.Decidable.decide (acc < (-922337203685477580)#i64)) || ((acc == (-922337203685477580)#i64) && (_root_.Decidable.decide (d > 8#i64)))) else ((_root_.Decidable.decide (acc > 922337203685477580#i64)) || ((acc == 922337203685477580#i64) && (_root_.Decidable.decide (d > 7#i64)))))

/-- `fn:resp::hex_nibble` -/
def hex_nibble (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (-1)#i32)))

/-- `fn:resp::is_inline_space` -/
def is_inline_space (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((c == 32#i32) || (c == 9#i32)) || (c == 10#i32)) || (c == 11#i32)) || (c == 12#i32)) || (c == 13#i32))

/-- `fn:resp::is_resp_prefix` -/
def is_resp_prefix (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((((((b == 43#i32) || (b == 45#i32)) || (b == 58#i32)) || (b == 36#i32)) || (b == 42#i32)) || (b == 95#i32)) || (b == 35#i32)) || (b == 44#i32)) || (b == 40#i32)) || (b == 33#i32)) || (b == 61#i32)) || (b == 37#i32)) || (b == 126#i32)) || (b == 124#i32)) || (b == 62#i32))

/-- `fn:resp::effective_max_buffer_bytes` -/
def effective_max_buffer_bytes (limits : _root_.resp.RespLimits) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (((_root_.Decidable.decide (limits.max_buffer_bytes >= limits.max_bulk_len)) && (_root_.Decidable.decide (limits.max_bulk_len <= (_root_.Pion.I32.sub 2147483647#i32 16#i32)))) && (_root_.Decidable.decide (limits.max_buffer_bytes < (_root_.Pion.I32.add limits.max_bulk_len 16#i32)))) then (_root_.Pion.I32.add limits.max_bulk_len 16#i32) else limits.max_buffer_bytes)

end resp
