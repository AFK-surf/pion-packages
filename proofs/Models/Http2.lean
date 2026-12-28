/- Models of functions of the package `http2`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Http2
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace http2

/-- Pion `http2::StreamState`. -/
abbrev StreamState := _root_.Pt.http2.StreamState
@[match_pattern] abbrev StreamState.Idle := @_root_.Pt.http2.StreamState.Idle
@[match_pattern] abbrev StreamState.ReservedLocal := @_root_.Pt.http2.StreamState.ReservedLocal
@[match_pattern] abbrev StreamState.ReservedRemote := @_root_.Pt.http2.StreamState.ReservedRemote
@[match_pattern] abbrev StreamState.Open := @_root_.Pt.http2.StreamState.Open
@[match_pattern] abbrev StreamState.HalfClosedLocal := @_root_.Pt.http2.StreamState.HalfClosedLocal
@[match_pattern] abbrev StreamState.HalfClosedRemote := @_root_.Pt.http2.StreamState.HalfClosedRemote
@[match_pattern] abbrev StreamState.Closed := @_root_.Pt.http2.StreamState.Closed
deriving instance _root_.BEq for _root_.Pt.http2.StreamState
instance : _root_.Pion.Eq StreamState := { toBEq := _root_.inferInstance }

/-- `fn:http2::is_remote_stream_parity` -/
def is_remote_stream_parity (is_server : _root_.Bool) (stream_id : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if is_server then ((_root_.Pion.I32.band stream_id 1#i32) == 1#i32) else ((_root_.Pion.I32.band stream_id 1#i32) == 0#i32))

/-- `fn:http2::flow_window_add_ok` -/
def flow_window_add_ok (cur : _root_.Aeneas.Std.I64) (inc : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (inc > 0#i64)) && (_root_.Decidable.decide (cur <= (_root_.Pion.I64.sub 2147483647#i64 inc))))

/-- `fn:http2::can_recv_data_in_state` -/
def can_recv_data_in_state (st : _root_.http2.StreamState) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match st with
  | .Open =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .HalfClosedLocal =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .HalfClosedRemote =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .Closed =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | _ =>
    _root_.Aeneas.Std.Result.ok 2#i32

/-- `fn:http2::next_state_on_recv_end_stream` -/
def next_state_on_recv_end_stream (st : _root_.http2.StreamState) :
    _root_.Aeneas.Std.Result _root_.http2.StreamState := do
  match st with
  | .Open =>
    _root_.Aeneas.Std.Result.ok _root_.http2.StreamState.HalfClosedRemote
  | .HalfClosedLocal =>
    _root_.Aeneas.Std.Result.ok _root_.http2.StreamState.Closed
  | .ReservedRemote =>
    _root_.Aeneas.Std.Result.ok _root_.http2.StreamState.Closed
  | _ =>
    _root_.Aeneas.Std.Result.ok st

/-- `fn:http2::pack_u24_b0` -/
def pack_u24_b0 (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr v 16#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 255#i32)

/-- `fn:http2::pack_u24_b1` -/
def pack_u24_b1 (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr v 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 255#i32)

/-- `fn:http2::pack_u24_b2` -/
def pack_u24_b2 (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band v 255#i32)

/-- `fn:http2::unpack_u24_be` -/
def unpack_u24_be (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl b0 16#i32
  let __t_1 ← _root_.Pion.I32.shl b1 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t __t_1) b2)

/-- `fn:http2::pack_u31_b0` -/
def pack_u31_b0 (sid : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr sid 24#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 127#i32)

/-- `fn:http2::pack_u31_b1` -/
def pack_u31_b1 (sid : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr sid 16#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 255#i32)

/-- `fn:http2::pack_u31_b2` -/
def pack_u31_b2 (sid : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr sid 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 255#i32)

/-- `fn:http2::pack_u31_b3` -/
def pack_u31_b3 (sid : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band sid 255#i32)

/-- `fn:http2::unpack_u31_be` -/
def unpack_u31_be (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) (b3 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band b0 127#i32) 24#i32
  let __t_1 ← _root_.Pion.I32.shl b1 16#i32
  let __t_2 ← _root_.Pion.I32.shl b2 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t __t_1) __t_2) b3)

/-- `fn:http2::pack_priority_dep` -/
def pack_priority_dep (exclusive : _root_.Bool) (dep : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if exclusive then (_root_.Pion.I64.bor (_root_.Pion.I64.band (_root_.Pion.I32.to_int64 dep) 2147483647#i64) 2147483648#i64) else (_root_.Pion.I64.band (_root_.Pion.I32.to_int64 dep) 2147483647#i64))

/-- `fn:http2::unpack_priority_exclusive` -/
def unpack_priority_exclusive (raw : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I64.band raw 2147483648#i64) != 0#i64)

/-- `fn:http2::unpack_priority_dep` -/
def unpack_priority_dep (raw : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int (_root_.Pion.I64.band raw 2147483647#i64))

/-- `fn:http2::is_valid_h2_name_byte` -/
def is_valid_h2_name_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      _root_.Aeneas.Std.Result.ok (((((((((((((((b == 45#i32) || (b == 95#i32)) || (b == 46#i32)) || (b == 33#i32)) || (b == 35#i32)) || (b == 36#i32)) || (b == 37#i32)) || (b == 38#i32)) || (b == 39#i32)) || (b == 42#i32)) || (b == 43#i32)) || (b == 94#i32)) || (b == 96#i32)) || (b == 124#i32)) || (b == 126#i32))

/-- `fn:http2::is_h2_value_ctl` -/
def is_h2_value_ctl (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (b < 32#i32)) && (b != 9#i32)) || (b == 127#i32))

end http2
