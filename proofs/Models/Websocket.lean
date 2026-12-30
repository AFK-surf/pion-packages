/- Models of functions of the package `websocket`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Websocket
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace websocket

/-- Pion `websocket::Opcode`. -/
abbrev Opcode := _root_.Pt.websocket.Opcode
@[match_pattern] abbrev Opcode.Continuation := @_root_.Pt.websocket.Opcode.Continuation
@[match_pattern] abbrev Opcode.Text := @_root_.Pt.websocket.Opcode.Text
@[match_pattern] abbrev Opcode.Binary := @_root_.Pt.websocket.Opcode.Binary
@[match_pattern] abbrev Opcode.Close := @_root_.Pt.websocket.Opcode.Close
@[match_pattern] abbrev Opcode.Ping := @_root_.Pt.websocket.Opcode.Ping
@[match_pattern] abbrev Opcode.Pong := @_root_.Pt.websocket.Opcode.Pong
deriving instance _root_.BEq for _root_.Pt.websocket.Opcode
instance : _root_.Pion.Eq Opcode := { toBEq := _root_.inferInstance }

/-- `fn:websocket::mask_byte_xor` -/
def mask_byte_xor (b : _root_.Aeneas.Std.I32) (m : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bxor b m)

/-- `fn:websocket::mask_key_byte` -/
def mask_key_byte (mask_key : _root_.Aeneas.Std.U32) (idx : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let lane := (_root_.Pion.I32.band idx 3#i32)
  let shift := (_root_.Pion.I32.mul (_root_.Pion.I32.sub 3#i32 lane) 8#i32)
  let __t ← _root_.Pion.U32.shr_i32 mask_key shift
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t 255#u32))

/-- `fn:websocket::encoded_ext_len` -/
def encoded_ext_len (plen : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if plen < 126#i32 then 0#i32 else (if plen <= 65535#i32 then 2#i32 else 8#i32))

/-- `fn:websocket::encoded_header_len` -/
def encoded_header_len (plen : _root_.Aeneas.Std.I32) (masked : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.websocket.encoded_ext_len plen
  let __t_1 := (_root_.Pion.I32.add 2#i32 __t)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t_1 (if masked then 4#i32 else 0#i32))

/-- `fn:websocket::opcode_to_int` -/
def opcode_to_int (op : _root_.websocket.Opcode) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match op with
  | .Continuation =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .Text =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .Binary =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .Close =>
    _root_.Aeneas.Std.Result.ok 8#i32
  | .Ping =>
    _root_.Aeneas.Std.Result.ok 9#i32
  | .Pong =>
    _root_.Aeneas.Std.Result.ok 10#i32

/-- `fn:websocket::opcode_from_int` -/
def opcode_from_int (raw : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.websocket.Opcode) := do
  let __t_1 := raw
  if __t_1 = 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Continuation : (_root_.Option _root_.websocket.Opcode))
  else
    let __t_3 := raw
    if __t_3 = 1#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Text : (_root_.Option _root_.websocket.Opcode))
    else
      let __t_5 := raw
      if __t_5 = 2#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Binary : (_root_.Option _root_.websocket.Opcode))
      else
        let __t_7 := raw
        if __t_7 = 8#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Close : (_root_.Option _root_.websocket.Opcode))
        else
          let __t_9 := raw
          if __t_9 = 9#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Ping : (_root_.Option _root_.websocket.Opcode))
          else
            let __t_11 := raw
            if __t_11 = 10#i32 then
              _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.websocket.Opcode.Pong : (_root_.Option _root_.websocket.Opcode))
            else
              let __t_12 := (_root_.Option.none : (_root_.Option _root_.websocket.Opcode))
              _root_.Aeneas.Std.Result.ok __t_12

/-- `fn:websocket::check_ext_len64` -/
def check_ext_len64 (h2 : _root_.Aeneas.Std.I32) (len64 : _root_.Aeneas.Std.I64) (max_message_size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.I32.band h2 128#i32) ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    if len64 < 65536#i64 then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      if len64 > (_root_.Pion.I32.to_int64 max_message_size) then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:websocket::utf8_dfa_step` -/
def utf8_dfa_step (st : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if st < 0#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    _root_.Aeneas.Std.Result.ok (if st = 0#i32 then (if ((_root_.Decidable.decide (b >= 0#i32)) && (_root_.Decidable.decide (b < 128#i32))) then 0#i32 else (if ((_root_.Decidable.decide (b >= 194#i32)) && (_root_.Decidable.decide (b <= 223#i32))) then 1#i32 else (if b = 224#i32 then 3#i32 else (if (((_root_.Decidable.decide (b >= 225#i32)) && (_root_.Decidable.decide (b <= 236#i32))) || ((_root_.Decidable.decide (b >= 238#i32)) && (_root_.Decidable.decide (b <= 239#i32)))) then 2#i32 else (if b = 237#i32 then 4#i32 else (if b = 240#i32 then 5#i32 else (if ((_root_.Decidable.decide (b >= 241#i32)) && (_root_.Decidable.decide (b <= 243#i32))) then 6#i32 else (if b = 244#i32 then 7#i32 else (-1)#i32)))))))) else (if st = 1#i32 then (if (_root_.Pion.I32.band b 192#i32) ≠ 128#i32 then (-1)#i32 else 0#i32) else (if st = 2#i32 then (if (_root_.Pion.I32.band b 192#i32) ≠ 128#i32 then (-1)#i32 else 1#i32) else (if st = 3#i32 then (if ((_root_.Decidable.decide (b < 160#i32)) || (_root_.Decidable.decide (b > 191#i32))) then (-1)#i32 else 1#i32) else (if st = 4#i32 then (if ((_root_.Decidable.decide (b < 128#i32)) || (_root_.Decidable.decide (b > 159#i32))) then (-1)#i32 else 1#i32) else (if st = 5#i32 then (if ((_root_.Decidable.decide (b < 144#i32)) || (_root_.Decidable.decide (b > 191#i32))) then (-1)#i32 else 2#i32) else (if st = 6#i32 then (if (_root_.Pion.I32.band b 192#i32) ≠ 128#i32 then (-1)#i32 else 2#i32) else (if st = 7#i32 then (if ((_root_.Decidable.decide (b < 128#i32)) || (_root_.Decidable.decide (b > 143#i32))) then (-1)#i32 else 2#i32) else (-1)#i32))))))))

end websocket
