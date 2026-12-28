/- Models of functions of the package `mqtt`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Mqtt
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace mqtt

/-- Pion `mqtt::QoS`. -/
abbrev QoS := _root_.Pt.mqtt.QoS
@[match_pattern] abbrev QoS.AtMostOnce := @_root_.Pt.mqtt.QoS.AtMostOnce
@[match_pattern] abbrev QoS.AtLeastOnce := @_root_.Pt.mqtt.QoS.AtLeastOnce
@[match_pattern] abbrev QoS.ExactlyOnce := @_root_.Pt.mqtt.QoS.ExactlyOnce
deriving instance _root_.BEq for _root_.Pt.mqtt.QoS
instance : _root_.Pion.Eq QoS := { toBEq := _root_.inferInstance }

/-- Pion `mqtt::PacketType`. -/
abbrev PacketType := _root_.Pt.mqtt.PacketType
@[match_pattern] abbrev PacketType.Connect := @_root_.Pt.mqtt.PacketType.Connect
@[match_pattern] abbrev PacketType.ConnAck := @_root_.Pt.mqtt.PacketType.ConnAck
@[match_pattern] abbrev PacketType.Publish := @_root_.Pt.mqtt.PacketType.Publish
@[match_pattern] abbrev PacketType.PubAck := @_root_.Pt.mqtt.PacketType.PubAck
@[match_pattern] abbrev PacketType.PubRec := @_root_.Pt.mqtt.PacketType.PubRec
@[match_pattern] abbrev PacketType.PubRel := @_root_.Pt.mqtt.PacketType.PubRel
@[match_pattern] abbrev PacketType.PubComp := @_root_.Pt.mqtt.PacketType.PubComp
@[match_pattern] abbrev PacketType.Subscribe := @_root_.Pt.mqtt.PacketType.Subscribe
@[match_pattern] abbrev PacketType.SubAck := @_root_.Pt.mqtt.PacketType.SubAck
@[match_pattern] abbrev PacketType.Unsubscribe := @_root_.Pt.mqtt.PacketType.Unsubscribe
@[match_pattern] abbrev PacketType.UnsubAck := @_root_.Pt.mqtt.PacketType.UnsubAck
@[match_pattern] abbrev PacketType.PingReq := @_root_.Pt.mqtt.PacketType.PingReq
@[match_pattern] abbrev PacketType.PingResp := @_root_.Pt.mqtt.PacketType.PingResp
@[match_pattern] abbrev PacketType.Disconnect := @_root_.Pt.mqtt.PacketType.Disconnect
@[match_pattern] abbrev PacketType.Auth := @_root_.Pt.mqtt.PacketType.Auth
deriving instance _root_.BEq for _root_.Pt.mqtt.PacketType
instance : _root_.Pion.Eq PacketType := { toBEq := _root_.inferInstance }

/-- `fn:mqtt::qos_to_int` -/
def qos_to_int (q : _root_.mqtt.QoS) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match q with
  | .AtMostOnce =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .AtLeastOnce =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .ExactlyOnce =>
    _root_.Aeneas.Std.Result.ok 2#i32

/-- `fn:mqtt::qos_from_int_opt` -/
def qos_from_int_opt (raw : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.mqtt.QoS) := do
  _root_.Aeneas.Std.Result.ok (if raw = 0#i32 then (_root_.Option.some _root_.mqtt.QoS.AtMostOnce : (_root_.Option _root_.mqtt.QoS)) else (if raw = 1#i32 then (_root_.Option.some _root_.mqtt.QoS.AtLeastOnce : (_root_.Option _root_.mqtt.QoS)) else (if raw = 2#i32 then (_root_.Option.some _root_.mqtt.QoS.ExactlyOnce : (_root_.Option _root_.mqtt.QoS)) else (_root_.Option.none : (_root_.Option _root_.mqtt.QoS)))))

/-- `fn:mqtt::packet_type_from_int_opt` -/
def packet_type_from_int_opt (raw : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.mqtt.PacketType) := do
  _root_.Aeneas.Std.Result.ok (if raw = 1#i32 then (_root_.Option.some _root_.mqtt.PacketType.Connect : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 2#i32 then (_root_.Option.some _root_.mqtt.PacketType.ConnAck : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 3#i32 then (_root_.Option.some _root_.mqtt.PacketType.Publish : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 4#i32 then (_root_.Option.some _root_.mqtt.PacketType.PubAck : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 5#i32 then (_root_.Option.some _root_.mqtt.PacketType.PubRec : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 6#i32 then (_root_.Option.some _root_.mqtt.PacketType.PubRel : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 7#i32 then (_root_.Option.some _root_.mqtt.PacketType.PubComp : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 8#i32 then (_root_.Option.some _root_.mqtt.PacketType.Subscribe : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 9#i32 then (_root_.Option.some _root_.mqtt.PacketType.SubAck : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 10#i32 then (_root_.Option.some _root_.mqtt.PacketType.Unsubscribe : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 11#i32 then (_root_.Option.some _root_.mqtt.PacketType.UnsubAck : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 12#i32 then (_root_.Option.some _root_.mqtt.PacketType.PingReq : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 13#i32 then (_root_.Option.some _root_.mqtt.PacketType.PingResp : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 14#i32 then (_root_.Option.some _root_.mqtt.PacketType.Disconnect : (_root_.Option _root_.mqtt.PacketType)) else (if raw = 15#i32 then (_root_.Option.some _root_.mqtt.PacketType.Auth : (_root_.Option _root_.mqtt.PacketType)) else (_root_.Option.none : (_root_.Option _root_.mqtt.PacketType)))))))))))))))))

/-- `fn:mqtt::vbi_encoded_len` -/
def vbi_encoded_len (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (value < 0#i32)) || (_root_.Decidable.decide (value > 268435455#i32))) then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    _root_.Aeneas.Std.Result.ok (if value < 128#i32 then 1#i32 else (if value < 16384#i32 then 2#i32 else (if value < 2097152#i32 then 3#i32 else 4#i32)))

/-- `fn:mqtt::vbi_decode_2` -/
def vbi_decode_2 (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl b1 7#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.band b0 127#i32) __t)

/-- `fn:mqtt::vbi_decode_3` -/
def vbi_decode_3 (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band b1 127#i32) 7#i32
  let __t_1 ← _root_.Pion.I32.shl b2 14#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.band b0 127#i32) __t) __t_1)

/-- `fn:mqtt::vbi_decode_4` -/
def vbi_decode_4 (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) (b3 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band b1 127#i32) 7#i32
  let __t_1 ← _root_.Pion.I32.shl (_root_.Pion.I32.band b2 127#i32) 14#i32
  let __t_2 ← _root_.Pion.I32.shl b3 21#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.band b0 127#i32) __t) __t_1) __t_2)

/-- `fn:mqtt::fixed_header_flags_err_code` -/
def fixed_header_flags_err_code (ptype : _root_.Aeneas.Std.I32) (flags : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (ptype < 1#i32)) || (_root_.Decidable.decide (ptype > 15#i32))) then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    if ptype = 3#i32 then
      let __t ← _root_.Pion.I32.shr flags 1#i32
      let qos := (_root_.Pion.I32.band __t 3#i32)
      if qos = 3#i32 then
        _root_.Aeneas.Std.Result.ok 2#i32
      else
        let dup := ((_root_.Pion.I32.band flags 8#i32) != 0#i32)
        if ((qos == 0#i32) && dup) then
          _root_.Aeneas.Std.Result.ok 3#i32
        else
          _root_.Aeneas.Std.Result.ok 0#i32
    else
      let expected := (if (((ptype == 6#i32) || (ptype == 8#i32)) || (ptype == 10#i32)) then 2#i32 else 0#i32)
      if flags ≠ expected then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:mqtt::is_utf8_cont_byte` -/
def is_utf8_cont_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band b 192#i32) == 128#i32)

end mqtt
