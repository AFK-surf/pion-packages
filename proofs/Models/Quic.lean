/- Models of functions of the package `quic`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Quic
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace quic

/-- Pion `quic::AckRange`. -/
abbrev AckRange := _root_.Pt.quic.AckRange
@[match_pattern] abbrev AckRange.mk := @_root_.Pt.quic.AckRange.mk

/-- Pion `quic::EcnCounts`. -/
abbrev EcnCounts := _root_.Pt.quic.EcnCounts
@[match_pattern] abbrev EcnCounts.mk := @_root_.Pt.quic.EcnCounts.mk

/-- Pion struct `quic::AckFrame`. -/
structure AckFrame where
  largest_acked : _root_.Aeneas.Std.U64
  ack_delay : _root_.Aeneas.Std.U64
  first_ack_range : _root_.Aeneas.Std.U64
  ranges : (_root_.Pion.Array _root_.quic.AckRange)
  ecn : (_root_.Option _root_.quic.EcnCounts)

/-- Pion struct `quic::StreamFrame`. -/
structure StreamFrame where
  stream_id : _root_.Aeneas.Std.U64
  offset : _root_.Aeneas.Std.U64
  fin : _root_.Bool
  has_length : _root_.Bool
  data : _root_.Pion.Bytes

/-- Pion struct `quic::ConnectionCloseFrame`. -/
structure ConnectionCloseFrame where
  is_app : _root_.Bool
  error_code : _root_.Aeneas.Std.U64
  frame_type : _root_.Aeneas.Std.U64
  reason_phrase : _root_.Pion.Bytes

/-- Pion struct `quic::NewConnectionIdFrame`. -/
structure NewConnectionIdFrame where
  sequence_number : _root_.Aeneas.Std.U64
  retire_prior_to : _root_.Aeneas.Std.U64
  connection_id : _root_.Pion.Bytes
  stateless_reset_token : _root_.Pion.Bytes

/-- Pion struct `quic::ShortHeader`. -/
structure ShortHeader where
  first_byte : _root_.Aeneas.Std.I32
  dcid : _root_.Pion.Bytes
  pn_offset : _root_.Aeneas.Std.I32

/-- Pion struct `quic::VersionNegotiationPacket`. -/
structure VersionNegotiationPacket where
  dcid : _root_.Pion.Bytes
  scid : _root_.Pion.Bytes
  versions : (_root_.Pion.Array _root_.Aeneas.Std.U32)

/-- Pion struct `quic::RetryPacket`. -/
structure RetryPacket where
  version : _root_.Aeneas.Std.U32
  dcid : _root_.Pion.Bytes
  scid : _root_.Pion.Bytes
  token : _root_.Pion.Bytes
  integrity_tag : _root_.Pion.Bytes

/-- Pion `quic::LongPacketType`. -/
abbrev LongPacketType := _root_.Pt.quic.LongPacketType
@[match_pattern] abbrev LongPacketType.Initial := @_root_.Pt.quic.LongPacketType.Initial
@[match_pattern] abbrev LongPacketType.ZeroRtt := @_root_.Pt.quic.LongPacketType.ZeroRtt
@[match_pattern] abbrev LongPacketType.Handshake := @_root_.Pt.quic.LongPacketType.Handshake
@[match_pattern] abbrev LongPacketType.Retry := @_root_.Pt.quic.LongPacketType.Retry
deriving instance _root_.BEq for _root_.Pt.quic.LongPacketType
instance : _root_.Pion.Eq LongPacketType := { toBEq := _root_.inferInstance }

/-- Pion struct `quic::LongHeader`. -/
structure LongHeader where
  packet_type : _root_.quic.LongPacketType
  version : _root_.Aeneas.Std.U32
  dcid : _root_.Pion.Bytes
  scid : _root_.Pion.Bytes
  token : _root_.Pion.Bytes
  payload_len : _root_.Aeneas.Std.I32
  pn_offset : _root_.Aeneas.Std.I32
  packet_end : _root_.Aeneas.Std.I32
  first_byte : _root_.Aeneas.Std.I32

/-- Pion `quic::QuicError`. -/
abbrev QuicError := _root_.Pt.quic.QuicError
@[match_pattern] abbrev QuicError.Truncated := @_root_.Pt.quic.QuicError.Truncated
@[match_pattern] abbrev QuicError.VarintOverflow := @_root_.Pt.quic.QuicError.VarintOverflow
@[match_pattern] abbrev QuicError.BufferTooSmall := @_root_.Pt.quic.QuicError.BufferTooSmall
@[match_pattern] abbrev QuicError.InvalidPacket := @_root_.Pt.quic.QuicError.InvalidPacket
@[match_pattern] abbrev QuicError.InvalidPacketNumber := @_root_.Pt.quic.QuicError.InvalidPacketNumber
@[match_pattern] abbrev QuicError.InvalidFrame := @_root_.Pt.quic.QuicError.InvalidFrame
@[match_pattern] abbrev QuicError.FrameEncodingError := @_root_.Pt.quic.QuicError.FrameEncodingError
@[match_pattern] abbrev QuicError.FrameNotAllowedInLevel := @_root_.Pt.quic.QuicError.FrameNotAllowedInLevel
@[match_pattern] abbrev QuicError.TooManyAckRanges := @_root_.Pt.quic.QuicError.TooManyAckRanges
@[match_pattern] abbrev QuicError.DuplicateTransportParam := @_root_.Pt.quic.QuicError.DuplicateTransportParam
@[match_pattern] abbrev QuicError.InvalidTransportParam := @_root_.Pt.quic.QuicError.InvalidTransportParam
@[match_pattern] abbrev QuicError.TransportParamMismatch := @_root_.Pt.quic.QuicError.TransportParamMismatch
@[match_pattern] abbrev QuicError.CryptoFailed := @_root_.Pt.quic.QuicError.CryptoFailed
@[match_pattern] abbrev QuicError.AuthenticationFailed := @_root_.Pt.quic.QuicError.AuthenticationFailed
@[match_pattern] abbrev QuicError.InvalidReservedBits := @_root_.Pt.quic.QuicError.InvalidReservedBits
@[match_pattern] abbrev QuicError.UnsupportedVersion := @_root_.Pt.quic.QuicError.UnsupportedVersion
@[match_pattern] abbrev QuicError.ProtocolViolation := @_root_.Pt.quic.QuicError.ProtocolViolation
deriving instance _root_.BEq for _root_.Pt.quic.QuicError
instance : _root_.Pion.Eq QuicError := { toBEq := _root_.inferInstance }

/-- Pion `quic::RttEstimate`. -/
abbrev RttEstimate := _root_.Pt.quic.RttEstimate
@[match_pattern] abbrev RttEstimate.mk := @_root_.Pt.quic.RttEstimate.mk

/-- Pion struct `quic::PreferredAddress`. -/
structure PreferredAddress where
  ipv4_addr : _root_.Pion.Bytes
  ipv4_port : _root_.Aeneas.Std.I32
  ipv6_addr : _root_.Pion.Bytes
  ipv6_port : _root_.Aeneas.Std.I32
  connection_id : _root_.Pion.Bytes
  stateless_reset_token : _root_.Pion.Bytes

/-- Pion struct `quic::TransportParams`. -/
structure TransportParams where
  original_destination_connection_id : (_root_.Option _root_.Pion.Bytes)
  max_idle_timeout : _root_.Aeneas.Std.U64
  stateless_reset_token : (_root_.Option _root_.Pion.Bytes)
  max_udp_payload_size : _root_.Aeneas.Std.U64
  initial_max_data : _root_.Aeneas.Std.U64
  initial_max_stream_data_bidi_local : _root_.Aeneas.Std.U64
  initial_max_stream_data_bidi_remote : _root_.Aeneas.Std.U64
  initial_max_stream_data_uni : _root_.Aeneas.Std.U64
  initial_max_streams_bidi : _root_.Aeneas.Std.U64
  initial_max_streams_uni : _root_.Aeneas.Std.U64
  ack_delay_exponent : _root_.Aeneas.Std.U64
  max_ack_delay : _root_.Aeneas.Std.U64
  disable_active_migration : _root_.Bool
  preferred_address : (_root_.Option _root_.quic.PreferredAddress)
  active_connection_id_limit : _root_.Aeneas.Std.U64
  initial_source_connection_id : (_root_.Option _root_.Pion.Bytes)
  retry_source_connection_id : (_root_.Option _root_.Pion.Bytes)
  max_datagram_frame_size : (_root_.Option _root_.Aeneas.Std.U64)

/-- Pion `quic::BbrMode`. -/
abbrev BbrMode := _root_.Pt.quic.BbrMode
@[match_pattern] abbrev BbrMode.Startup := @_root_.Pt.quic.BbrMode.Startup
@[match_pattern] abbrev BbrMode.Drain := @_root_.Pt.quic.BbrMode.Drain
@[match_pattern] abbrev BbrMode.ProbeBw := @_root_.Pt.quic.BbrMode.ProbeBw
@[match_pattern] abbrev BbrMode.ProbeRtt := @_root_.Pt.quic.BbrMode.ProbeRtt
deriving instance _root_.BEq for _root_.Pt.quic.BbrMode
instance : _root_.Pion.Eq BbrMode := { toBEq := _root_.inferInstance }

/-- Pion `quic::PacketLevel`. -/
abbrev PacketLevel := _root_.Pt.quic.PacketLevel
@[match_pattern] abbrev PacketLevel.Initial := @_root_.Pt.quic.PacketLevel.Initial
@[match_pattern] abbrev PacketLevel.Handshake := @_root_.Pt.quic.PacketLevel.Handshake
@[match_pattern] abbrev PacketLevel.OneRtt := @_root_.Pt.quic.PacketLevel.OneRtt
deriving instance _root_.BEq for _root_.Pt.quic.PacketLevel
instance : _root_.Pion.Eq PacketLevel := { toBEq := _root_.inferInstance }

/-- Pion enum `quic::Frame`. -/
inductive Frame where
  | Padding (a0 : _root_.Aeneas.Std.I32)
  | Ping
  | Ack (a0 : _root_.quic.AckFrame)
  | ResetStream (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.Aeneas.Std.U64) (a2 : _root_.Aeneas.Std.U64)
  | StopSending (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.Aeneas.Std.U64)
  | Crypto (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.Pion.Bytes)
  | NewToken (a0 : _root_.Pion.Bytes)
  | Stream (a0 : _root_.quic.StreamFrame)
  | MaxData (a0 : _root_.Aeneas.Std.U64)
  | MaxStreamData (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.Aeneas.Std.U64)
  | MaxStreams (a0 : _root_.Bool) (a1 : _root_.Aeneas.Std.U64)
  | DataBlocked (a0 : _root_.Aeneas.Std.U64)
  | StreamDataBlocked (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.Aeneas.Std.U64)
  | StreamsBlocked (a0 : _root_.Bool) (a1 : _root_.Aeneas.Std.U64)
  | NewConnectionId (a0 : _root_.quic.NewConnectionIdFrame)
  | RetireConnectionId (a0 : _root_.Aeneas.Std.U64)
  | PathChallenge (a0 : _root_.Pion.Bytes)
  | PathResponse (a0 : _root_.Pion.Bytes)
  | ConnectionClose (a0 : _root_.quic.ConnectionCloseFrame)
  | HandshakeDone
  | Datagram (a0 : _root_.Bool) (a1 : _root_.Pion.Bytes)

/-- Pion enum `quic::ParsedHeader`. -/
inductive ParsedHeader where
  | Long (a0 : _root_.quic.LongHeader)
  | Short (a0 : _root_.quic.ShortHeader)
  | Retry (a0 : _root_.quic.RetryPacket)
  | VersionNegotiation (a0 : _root_.quic.VersionNegotiationPacket)

def varint_max : _root_.Aeneas.Std.U64 := 4611686018427387903#u64

/-- `fn:quic::varint_len` -/
def varint_len (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  _root_.Aeneas.Std.Result.ok (if v < 64#u64 then (_root_.Pion.Res.Ok 1#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if v < 16384#u64 then (_root_.Pion.Res.Ok 2#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if v < 1073741824#u64 then (_root_.Pion.Res.Ok 4#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if v <= _root_.quic.varint_max then (_root_.Pion.Res.Ok 8#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Err _root_.quic.QuicError.VarintOverflow : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))))))

def write_varint_loop0.body (__t_8 : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_8 then
    let shift := (_root_.Pion.I32.mul (_root_.Pion.I32.sub (_root_.Pion.I32.sub len 1#i32) i) 8#i32)
    let __t_9 := (_root_.Pion.I32.add offset i)
    let __t_10 ← _root_.Pion.U64.shr_i32 v shift
    let out1 ← _root_.Pion.Bytes.set out __t_9 (_root_.Pion.I32.to_byte (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 (_root_.Pion.U64.band __t_10 255#u64))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def write_varint_loop0 (__t_8 : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.quic.write_varint_loop0.body __t_8 len offset v i out) (i, out)

/-- `fn:quic::write_varint` -/
def write_varint (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let __t ← _root_.quic.varint_len v
  match __t with
  | .Ok __t_2 =>
    let len := __t_2
    let __t_5 ← do
      if offset < 0#i32 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_4 ← _root_.Pion.Bytes.length out
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (offset > __t_4))
    let __t_7 ← do
      if __t_5 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_6 ← _root_.Pion.Bytes.length out
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (len > (_root_.Pion.I32.sub __t_6 offset)))
    if __t_7 then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.BufferTooSmall : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out)
    else
      let __t_8 := len
      let i := 0#i32
      let (i1, out1) ← _root_.quic.write_varint_loop0 __t_8 len offset v i out
      let tag := (if len = 1#i32 then 0#i32 else (if len = 2#i32 then 64#i32 else (if len = 4#i32 then 128#i32 else 192#i32)))
      let __t_12 := offset
      let __t_13 ← _root_.Pion.Bytes.get out1 offset
      let out2 ← _root_.Pion.Bytes.set out1 __t_12 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bor (_root_.Pion.U8.to_int __t_13) tag))
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (_root_.Pion.I32.add offset len) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out2)
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out)

def read_varint_loop0.body (__t_5 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if i < __t_5 then
    let __t_6 ← _root_.Pion.U64.shl value 8#u64
    let __t_7 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset i)
    let value1 := (_root_.Pion.U64.bor __t_6 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_7) 255#i32))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, value1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, value))

def read_varint_loop0 (__t_5 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (i, value) => _root_.quic.read_varint_loop0.body __t_5 data offset i value) (i, value)

/-- `fn:quic::read_varint` -/
def read_varint (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (offset < 0#i32)) || (_root_.Decidable.decide («end» < offset))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length data
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if (__t_1 || (_root_.Decidable.decide (offset >= «end»))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  else
    let __t_2 ← _root_.Pion.Bytes.get data offset
    let b0 := (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_2) 255#i32)
    let __t_3 ← _root_.Pion.I32.shr b0 6#i32
    let width ← _root_.Pion.I32.shl 1#i32 __t_3
    if (_root_.Pion.I32.sub «end» offset) < width then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
    else
      let value := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band b0 63#i32)))
      let __t_5 := width
      let i := 1#i32
      let (i1, value1) ← _root_.quic.read_varint_loop0 __t_5 data offset i value
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (value1, (_root_.Pion.I32.add offset width)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

def bbr_max_bw_bps : _root_.Aeneas.Std.I64 := 1000000000000#i64

def bbr1_min_effective_rtt_us : _root_.Aeneas.Std.I64 := 1000#i64

def bbr_max_rtt_us : _root_.Aeneas.Std.I64 := 60000000#i64

def bbr_max_window : _root_.Aeneas.Std.I64 := 1073741824#i64

def bbr_high_gain_num : _root_.Aeneas.Std.I64 := 2885#i64

def bbr_high_gain_den : _root_.Aeneas.Std.I64 := 1000#i64

def recovery_time_max : _root_.Aeneas.Std.I64 := 4611686018427#i64

def packet_num_max : _root_.Aeneas.Std.U64 := 4611686018427387903#u64

def cubic_span_ms : _root_.Aeneas.Std.I64 := 30000#i64

def cubic_max_window : _root_.Aeneas.Std.I64 := 1073741824#i64

def max_ack_ranges : _root_.Aeneas.Std.I32 := 256#i32

def max_streams_limit : _root_.Aeneas.Std.U64 := 1152921504606846976#u64

def quic_v1_version : _root_.Aeneas.Std.U32 := 1#u32

def initial_rtt_us : _root_.Aeneas.Std.I64 := 333000#i64

def recovery_granularity_us : _root_.Aeneas.Std.I64 := 1000#i64

def grease_quic_bit_id : _root_.Aeneas.Std.U64 := 10930#u64

/-- `fn:quic::max_i64` -/
def max_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if a > b then a else b)

/-- `fn:quic::min_i64` -/
def min_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if a < b then a else b)

/-- `fn:quic::bbr_bandwidth_bps` -/
def bbr_bandwidth_bps (delivered_delta : _root_.Aeneas.Std.I64) (interval_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((_root_.Decidable.decide (delivered_delta <= 0#i64)) || (_root_.Decidable.decide (interval_us <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    let dt ← _root_.quic.max_i64 interval_us 1#i64
    let d ← _root_.quic.min_i64 delivered_delta 9000000000000#i64
    let __t_2 ← _root_.Pion.I64.div (_root_.Pion.I64.mul d 1000000#i64) dt
    let __t_3 ← _root_.quic.min_i64 __t_2 _root_.quic.bbr_max_bw_bps
    _root_.Aeneas.Std.Result.ok __t_3

/-- `fn:quic::bbr_sample_valid` -/
def bbr_sample_valid (btl_bw : _root_.Aeneas.Std.I64) (min_rtt_us : _root_.Aeneas.Std.I64) (delivered_delta : _root_.Aeneas.Std.I64) (interval_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (delivered_delta <= 0#i64)) || (_root_.Decidable.decide (interval_us <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if (((_root_.Decidable.decide (btl_bw > 0#i64)) && (_root_.Decidable.decide (min_rtt_us > 0#i64))) && (_root_.Decidable.decide (interval_us < min_rtt_us))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:quic::bbr1_effective_rtt_us` -/
def bbr1_effective_rtt_us (min_rtt_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if min_rtt_us <= 0#i64 then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    _root_.Aeneas.Std.Result.ok (if min_rtt_us < _root_.quic.bbr1_min_effective_rtt_us then _root_.quic.bbr1_min_effective_rtt_us else min_rtt_us)

/-- `fn:quic::bbr_bdp_bytes` -/
def bbr_bdp_bytes (btl_bw_bps : _root_.Aeneas.Std.I64) (min_rtt_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((_root_.Decidable.decide (btl_bw_bps <= 0#i64)) || (_root_.Decidable.decide (min_rtt_us <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    let bw ← _root_.quic.min_i64 btl_bw_bps _root_.quic.bbr_max_bw_bps
    let rtt ← _root_.quic.min_i64 min_rtt_us _root_.quic.bbr_max_rtt_us
    let __t_2 ← _root_.Pion.I64.div bw 1000000#i64
    let __t_3 ← _root_.Pion.I64.rem bw 1000000#i64
    let __t_4 ← _root_.Pion.I64.div (_root_.Pion.I64.mul __t_3 rtt) 1000000#i64
    let bdp := (_root_.Pion.I64.add (_root_.Pion.I64.mul __t_2 rtt) __t_4)
    let __t_5 ← _root_.quic.min_i64 bdp _root_.quic.bbr_max_window
    _root_.Aeneas.Std.Result.ok __t_5

/-- `fn:quic::bbr_inflight_bytes` -/
def bbr_inflight_bytes (btl_bw_bps : _root_.Aeneas.Std.I64) (min_rtt_us : _root_.Aeneas.Std.I64) (gain_num : _root_.Aeneas.Std.I64) (gain_den : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let floor := (_root_.Pion.I64.mul 4#i64 mtu)
  let bdp ← _root_.quic.bbr_bdp_bytes btl_bw_bps min_rtt_us
  if (((_root_.Decidable.decide (bdp <= 0#i64)) || (_root_.Decidable.decide (gain_num <= 0#i64))) || (_root_.Decidable.decide (gain_den <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok floor
  else
    let g_num ← _root_.quic.min_i64 gain_num 10000#i64
    let g_den ← _root_.quic.min_i64 gain_den 10000#i64
    let __t_3 ← _root_.Pion.I64.div (_root_.Pion.I64.mul bdp g_num) g_den
    let __t_4 ← _root_.quic.max_i64 floor __t_3
    let __t_5 ← _root_.quic.min_i64 __t_4 _root_.quic.bbr_max_window
    _root_.Aeneas.Std.Result.ok __t_5

/-- `fn:quic::bbr_target_cwnd` -/
def bbr_target_cwnd (bdp : _root_.Aeneas.Std.I64) (cwnd_gain_num : _root_.Aeneas.Std.I64) (cwnd_gain_den : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let floor := (_root_.Pion.I64.mul 4#i64 mtu)
  if (((_root_.Decidable.decide (bdp <= 0#i64)) || (_root_.Decidable.decide (cwnd_gain_num <= 0#i64))) || (_root_.Decidable.decide (cwnd_gain_den <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok floor
  else
    let clamped ← _root_.quic.min_i64 bdp _root_.quic.bbr_max_window
    let g_num ← _root_.quic.min_i64 cwnd_gain_num 10000#i64
    let g_den ← _root_.quic.min_i64 cwnd_gain_den 10000#i64
    let __t_3 ← _root_.Pion.I64.div (_root_.Pion.I64.mul clamped g_num) g_den
    let __t_4 ← _root_.quic.max_i64 floor (_root_.Pion.I64.add __t_3 (_root_.Pion.I64.mul 3#i64 mtu))
    let __t_5 ← _root_.quic.min_i64 __t_4 _root_.quic.bbr_max_window
    _root_.Aeneas.Std.Result.ok __t_5

/-- `fn:quic::bbr_pacing_gain` -/
def bbr_pacing_gain (mode : _root_.quic.BbrMode) (cycle_index : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64) := do
  match mode with
  | .Startup =>
    _root_.Aeneas.Std.Result.ok (_root_.quic.bbr_high_gain_num, _root_.quic.bbr_high_gain_den)
  | .Drain =>
    _root_.Aeneas.Std.Result.ok (_root_.quic.bbr_high_gain_den, _root_.quic.bbr_high_gain_num)
  | .ProbeBw =>
    _root_.Aeneas.Std.Result.ok (if cycle_index = 0#i32 then (5#i64, 4#i64) else (if cycle_index = 1#i32 then (3#i64, 4#i64) else (1#i64, 1#i64)))
  | .ProbeRtt =>
    _root_.Aeneas.Std.Result.ok (1#i64, 1#i64)

/-- `fn:quic::bbr_full_bw_grown` -/
def bbr_full_bw_grown (btl_bw : _root_.Aeneas.Std.I64) (full_bw : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.quic.max_i64 btl_bw 0#i64
  let bw ← _root_.quic.min_i64 __t _root_.quic.bbr_max_bw_bps
  let __t_2 ← _root_.quic.max_i64 full_bw 0#i64
  let base ← _root_.quic.min_i64 __t_2 _root_.quic.bbr_max_bw_bps
  if base <= 0#i64 then
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (bw > 0#i64))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I64.mul bw 4#i64) >= (_root_.Pion.I64.mul base 5#i64)))

def wipe_bytes_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_1 then
    let __t_2 := i
    let buf1 ← _root_.Pion.Bytes.set buf __t_2 (_root_.Pion.I32.to_byte 0#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, buf1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, buf))

def wipe_bytes_loop0 (__t_1 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, buf) => _root_.quic.wipe_bytes_loop0.body __t_1 i buf) (i, buf)

/-- `fn:quic::wipe_bytes` -/
def wipe_bytes (buf : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.Bytes.length buf
  let __t_1 := __t
  let i := 0#i32
  let (i1, buf1) ← _root_.quic.wipe_bytes_loop0 __t_1 i buf
  _root_.Aeneas.Std.Result.ok buf1

def copy_slice_loop0.body (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t then
    let __t_1 := i
    let __t_2 ← _root_.Pion.Bytes.get src (_root_.Pion.I32.add start i)
    let out1 ← _root_.Pion.Bytes.set out __t_1 __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def copy_slice_loop0 (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.quic.copy_slice_loop0.body __t src start i out) (i, out)

/-- `fn:quic::copy_slice` -/
def copy_slice (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out := (_root_.Pion.Bytes.new len)
  let __t := len
  let i := 0#i32
  let (i1, out1) ← _root_.quic.copy_slice_loop0 __t src start i out
  _root_.Aeneas.Std.Result.ok out1

def build_nonce_loop0.body (pn : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 8#i32 then
    let shift := (_root_.Pion.I32.mul (_root_.Pion.I32.sub 7#i32 i) 8#i32)
    let __t_2 ← _root_.Pion.U64.shr_i32 pn shift
    let b := (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 (_root_.Pion.U64.band __t_2 255#u64)))
    let __t_3 := (_root_.Pion.I32.add 4#i32 i)
    let __t_4 ← _root_.Pion.Bytes.get out (_root_.Pion.I32.add 4#i32 i)
    let out1 ← _root_.Pion.Bytes.set out __t_3 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bxor (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_4) 255#i32) b))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def build_nonce_loop0 (pn : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.quic.build_nonce_loop0.body pn i out) (i, out)

/-- `fn:quic::build_nonce` -/
def build_nonce (iv : _root_.Pion.Bytes) (pn : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) := do
  let __t ← _root_.Pion.Bytes.length iv
  if ((__t != 12#i32) || (_root_.Decidable.decide (pn > _root_.quic.packet_num_max))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.CryptoFailed : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))
  else
    let out ← _root_.quic.copy_slice iv 0#i32 12#i32
    let i := 0#i32
    let (i1, out1) ← _root_.quic.build_nonce_loop0 pn i out
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))

/-- `fn:quic::reserved_bits_valid` -/
def reserved_bits_valid (is_long : _root_.Bool) (first_byte : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if is_long then ((_root_.Pion.I32.band first_byte 12#i32) == 0#i32) else ((_root_.Pion.I32.band first_byte 24#i32) == 0#i32))

def apply_hp_mask_loop0.body (__t_7 : _root_.Aeneas.Std.I32) (pn_offset : _root_.Aeneas.Std.I32) (mask : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_7 then
    let __t_8 := (_root_.Pion.I32.add pn_offset i)
    let __t_9 ← _root_.Pion.Bytes.get packet (_root_.Pion.I32.add pn_offset i)
    let __t_10 ← _root_.Pion.Bytes.get mask (_root_.Pion.I32.add 1#i32 i)
    let packet1 ← _root_.Pion.Bytes.set packet __t_8 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bxor (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_9) 255#i32) (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_10) 255#i32)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, packet1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, packet))

def apply_hp_mask_loop0 (__t_7 : _root_.Aeneas.Std.I32) (pn_offset : _root_.Aeneas.Std.I32) (mask : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, packet) => _root_.quic.apply_hp_mask_loop0.body __t_7 pn_offset mask i packet) (i, packet)

/-- `fn:quic::apply_hp_mask` -/
def apply_hp_mask (is_long : _root_.Bool) (pn_len : _root_.Aeneas.Std.I32) (mask : _root_.Pion.Bytes) (packet : _root_.Pion.Bytes) (pn_offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Unit _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (pn_len < 1#i32)) || (_root_.Decidable.decide (pn_len > 4#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length mask
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t < 5#i32))
  let __t_3 ← do
    if (__t_1 || (_root_.Decidable.decide (pn_offset < 1#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.Pion.Bytes.length packet
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I32.sub __t_2 pn_offset) < pn_len))
  if __t_3 then
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.CryptoFailed : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)), packet)
  else
    let hdr_mask := (if is_long then 15#i32 else 31#i32)
    let __t_4 ← _root_.Pion.Bytes.get packet 0#i32
    let __t_5 ← _root_.Pion.Bytes.get mask 0#i32
    let packet1 ← _root_.Pion.Bytes.set packet 0#i32 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bxor (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_4) 255#i32) (_root_.Pion.I32.band (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_5) 255#i32) hdr_mask)))
    let __t_7 := pn_len
    let i := 0#i32
    let (i1, packet2) ← _root_.quic.apply_hp_mask_loop0 __t_7 pn_offset mask i packet1
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)), packet2)

def remove_hp_mask_loop0.body (__t_7 : _root_.Aeneas.Std.I32) (pn_offset : _root_.Aeneas.Std.I32) (mask : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_7 then
    let __t_8 := (_root_.Pion.I32.add pn_offset i)
    let __t_9 ← _root_.Pion.Bytes.get packet (_root_.Pion.I32.add pn_offset i)
    let __t_10 ← _root_.Pion.Bytes.get mask (_root_.Pion.I32.add 1#i32 i)
    let packet1 ← _root_.Pion.Bytes.set packet __t_8 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bxor (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_9) 255#i32) (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_10) 255#i32)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, packet1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, packet))

def remove_hp_mask_loop0 (__t_7 : _root_.Aeneas.Std.I32) (pn_offset : _root_.Aeneas.Std.I32) (mask : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, packet) => _root_.quic.remove_hp_mask_loop0.body __t_7 pn_offset mask i packet) (i, packet)

/-- `fn:quic::remove_hp_mask` -/
def remove_hp_mask (is_long : _root_.Bool) (mask : _root_.Pion.Bytes) (packet : _root_.Pion.Bytes) (pn_offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let __t ← _root_.Pion.Bytes.length mask
  let __t_2 ← do
    if ((_root_.Decidable.decide (__t < 5#i32)) || (_root_.Decidable.decide (pn_offset < 1#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.Bytes.length packet
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (pn_offset >= __t_1))
  if __t_2 then
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.CryptoFailed : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.quic.QuicError)), packet)
  else
    let hdr_mask := (if is_long then 15#i32 else 31#i32)
    let __t_3 ← _root_.Pion.Bytes.get packet 0#i32
    let __t_4 ← _root_.Pion.Bytes.get mask 0#i32
    let first := (_root_.Pion.I32.bxor (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_3) 255#i32) (_root_.Pion.I32.band (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_4) 255#i32) hdr_mask))
    let packet1 ← _root_.Pion.Bytes.set packet 0#i32 (_root_.Pion.I32.to_byte first)
    let pn_len := (_root_.Pion.I32.add (_root_.Pion.I32.band first 3#i32) 1#i32)
    let __t_6 ← _root_.Pion.Bytes.length packet1
    if (_root_.Pion.I32.sub __t_6 pn_offset) < pn_len then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.quic.QuicError)), packet1)
    else
      let __t_7 := pn_len
      let i := 0#i32
      let (i1, packet2) ← _root_.quic.remove_hp_mask_loop0 __t_7 pn_offset mask i packet1
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (first, pn_len) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.quic.QuicError)), packet2)

def cube_root_loop0.body (n : _root_.Aeneas.Std.I64) (lo : _root_.Aeneas.Std.I64) (hi : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64)) := do
  if lo < hi then
    let mid ← _root_.Pion.I64.div (_root_.Pion.I64.add (_root_.Pion.I64.add lo hi) 1#i64) 2#i64
    if (_root_.Pion.I64.mul (_root_.Pion.I64.mul mid mid) mid) <= n then
      let lo1 := mid
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (lo1, hi))
    else
      let hi1 := (_root_.Pion.I64.sub mid 1#i64)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (lo, hi1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (lo, hi))

def cube_root_loop0 (n : _root_.Aeneas.Std.I64) (lo : _root_.Aeneas.Std.I64) (hi : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (lo, hi) => _root_.quic.cube_root_loop0.body n lo hi) (lo, hi)

/-- `fn:quic::cube_root` -/
def cube_root (n : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if n <= 0#i64 then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    let lo := 0#i64
    let hi := 2000000#i64
    let (lo1, hi1) ← _root_.quic.cube_root_loop0 n lo hi
    _root_.Aeneas.Std.Result.ok lo1

/-- `fn:quic::cubic_k_ms` -/
def cubic_k_ms (w_max : _root_.Aeneas.Std.I64) (window : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if ((_root_.Decidable.decide (w_max <= window)) || (_root_.Decidable.decide (mtu <= 0#i64))) then
    _root_.Aeneas.Std.Result.ok 0#i64
  else
    let gap ← _root_.quic.min_i64 (_root_.Pion.I64.sub w_max window) 1000000000#i64
    let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.mul gap 25#i64) mtu
    let __t_2 ← _root_.quic.cube_root (_root_.Pion.I64.mul __t_1 100000000#i64)
    _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:quic::cubic_window` -/
def cubic_window (w_max : _root_.Aeneas.Std.I64) (k_ms : _root_.Aeneas.Std.I64) (t_ms : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.quic.min_i64 (_root_.Pion.I64.sub t_ms k_ms) _root_.quic.cubic_span_ms
  let d ← _root_.quic.max_i64 (_root_.Pion.I64.neg _root_.quic.cubic_span_ms) __t
  let cubic ← _root_.Pion.I64.div (_root_.Pion.I64.mul (_root_.Pion.I64.mul (_root_.Pion.I64.mul d d) d) mtu) 2500000000#i64
  let __t_3 ← _root_.quic.min_i64 (_root_.Pion.I64.add w_max cubic) _root_.quic.cubic_max_window
  let __t_4 ← _root_.quic.max_i64 (_root_.Pion.I64.mul 2#i64 mtu) __t_3
  _root_.Aeneas.Std.Result.ok __t_4

/-- `fn:quic::cubic_reduced_window` -/
def cubic_reduced_window (window : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.I64.div (_root_.Pion.I64.mul window 7#i64) 10#i64
  let __t_1 ← _root_.quic.max_i64 __t (_root_.Pion.I64.mul 2#i64 mtu)
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:quic::cubic_plateau` -/
def cubic_plateau (window : _root_.Aeneas.Std.I64) (w_max : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if window < w_max then
    let __t ← _root_.Pion.I64.div (_root_.Pion.I64.mul window 17#i64) 20#i64
    _root_.Aeneas.Std.Result.ok __t
  else
    _root_.Aeneas.Std.Result.ok window

/-- `fn:quic::frame_allowed_in_level` -/
def frame_allowed_in_level (frame_type : _root_.Aeneas.Std.U64) (level : _root_.quic.PacketLevel) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match level with
  | .Initial =>
    _root_.Aeneas.Std.Result.ok ((((((frame_type == 0#u64) || (frame_type == 1#u64)) || (frame_type == 2#u64)) || (frame_type == 3#u64)) || (frame_type == 6#u64)) || (frame_type == 28#u64))
  | .Handshake =>
    _root_.Aeneas.Std.Result.ok ((((((frame_type == 0#u64) || (frame_type == 1#u64)) || (frame_type == 2#u64)) || (frame_type == 3#u64)) || (frame_type == 6#u64)) || (frame_type == 28#u64))
  | .OneRtt =>
    _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (frame_type <= 30#u64)) || (frame_type == 48#u64)) || (frame_type == 49#u64))

/-- `fn:quic::frame_type_code` -/
def frame_type_code (frame : _root_.quic.Frame) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  match frame with
  | .Padding _ =>
    _root_.Aeneas.Std.Result.ok 0#u64
  | .Ping =>
    _root_.Aeneas.Std.Result.ok 1#u64
  | .Ack ack =>
    let __t_1 := ack.ecn
    match __t_1 with
    | .some _ =>
      _root_.Aeneas.Std.Result.ok 3#u64
    | .none =>
      _root_.Aeneas.Std.Result.ok 2#u64
  | .ResetStream _ _ _ =>
    _root_.Aeneas.Std.Result.ok 4#u64
  | .StopSending _ _ =>
    _root_.Aeneas.Std.Result.ok 5#u64
  | .Crypto _ _ =>
    _root_.Aeneas.Std.Result.ok 6#u64
  | .NewToken _ =>
    _root_.Aeneas.Std.Result.ok 7#u64
  | .Stream sf =>
    let __t_3 := (_root_.Pion.U64.bor 8#u64 (if sf.offset > 0#u64 then 4#u64 else 0#u64))
    let __t_4 := (_root_.Pion.U64.bor __t_3 (if sf.has_length then 2#u64 else 0#u64))
    _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.bor __t_4 (if sf.fin then 1#u64 else 0#u64))
  | .MaxData _ =>
    _root_.Aeneas.Std.Result.ok 16#u64
  | .MaxStreamData _ _ =>
    _root_.Aeneas.Std.Result.ok 17#u64
  | .MaxStreams bidi _ =>
    _root_.Aeneas.Std.Result.ok (if bidi then 18#u64 else 19#u64)
  | .DataBlocked _ =>
    _root_.Aeneas.Std.Result.ok 20#u64
  | .StreamDataBlocked _ _ =>
    _root_.Aeneas.Std.Result.ok 21#u64
  | .StreamsBlocked bidi_1 _ =>
    _root_.Aeneas.Std.Result.ok (if bidi_1 then 22#u64 else 23#u64)
  | .NewConnectionId _ =>
    _root_.Aeneas.Std.Result.ok 24#u64
  | .RetireConnectionId _ =>
    _root_.Aeneas.Std.Result.ok 25#u64
  | .PathChallenge _ =>
    _root_.Aeneas.Std.Result.ok 26#u64
  | .PathResponse _ =>
    _root_.Aeneas.Std.Result.ok 27#u64
  | .ConnectionClose cc =>
    _root_.Aeneas.Std.Result.ok (if cc.is_app then 29#u64 else 28#u64)
  | .HandshakeDone =>
    _root_.Aeneas.Std.Result.ok 30#u64
  | .Datagram has_len _ =>
    _root_.Aeneas.Std.Result.ok (if has_len then 49#u64 else 48#u64)

def validate_ack_loop0.body (__t_2 : _root_.Aeneas.Std.I32) (__t_1 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (smallest : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Sum (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64))) := do
  if __i < __t_2 then
    let r ← _root_.Pion.Array.get __t_1 __i
    if ((_root_.Decidable.decide (smallest < 2#u64)) || (_root_.Decidable.decide (r.gap > (_root_.Pion.U64.sub smallest 2#u64)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))))
    else
      let next_largest := (_root_.Pion.U64.sub (_root_.Pion.U64.sub smallest r.gap) 2#u64)
      if r.ack_range_len > next_largest then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))))
      else
        let smallest1 := (_root_.Pion.U64.sub next_largest r.ack_range_len)
        let __i1 := (_root_.Pion.I32.add __i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, smallest1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, smallest)))

def validate_ack_loop0 (__t_2 : _root_.Aeneas.Std.I32) (__t_1 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (smallest : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) :=
  _root_.Aeneas.Std.loop (fun (__i, smallest) => _root_.quic.validate_ack_loop0.body __t_2 __t_1 __i smallest) (__i, smallest)

/-- `fn:quic::validate_ack` -/
def validate_ack (ack : _root_.quic.AckFrame) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  let __t ← _root_.Pion.Array.length ack.ranges
  if __t > _root_.quic.max_ack_ranges then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TooManyAckRanges : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
  else
    if ack.first_ack_range > ack.largest_acked then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
    else
      let smallest := (_root_.Pion.U64.sub ack.largest_acked ack.first_ack_range)
      let __t_1 := ack.ranges
      let __i := 0#i32
      let __t_2 ← _root_.Pion.Array.length __t_1
      let __s ← _root_.quic.validate_ack_loop0 __t_2 __t_1 __i smallest
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (__i1, smallest1) =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::checked_add_int` -/
def checked_add_int (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  _root_.Aeneas.Std.Result.ok (if (((_root_.Decidable.decide (a < 0#i32)) || (_root_.Decidable.decide (b < 0#i32))) || (_root_.Decidable.decide (a > (_root_.Pion.I32.sub 2147483647#i32 b)))) then (_root_.Pion.Res.Err _root_.quic.QuicError.BufferTooSmall : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Ok (_root_.Pion.I32.add a b) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))

def frame_encoded_len_loop0.body (__t_27 : _root_.Aeneas.Std.I32) (__t_26 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (n_1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if __i < __t_27 then
    let r ← _root_.Pion.Array.get __t_26 __i
    let __t_28 ← _root_.quic.varint_len r.gap
    match __t_28 with
    | .Ok __t_30 =>
      let __t_29 := __t_30
      let __t_32 ← _root_.quic.varint_len r.ack_range_len
      match __t_32 with
      | .Ok __t_34 =>
        let __t_33 := __t_34
        let __t_36 ← _root_.quic.checked_add_int n_1 (_root_.Pion.I32.add __t_29 __t_33)
        match __t_36 with
        | .Ok __t_38 =>
          let __t_37 := __t_38
          let n_11 := __t_37
          let __i1 := (_root_.Pion.I32.add __i 1#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, n_11))
        | .Err __t_39 =>
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_39 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))))
      | .Err __t_35 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_35 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))))
    | .Err __t_31 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_31 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, n_1)))

def frame_encoded_len_loop0 (__t_27 : _root_.Aeneas.Std.I32) (__t_26 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (n_1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i, n_1) => _root_.quic.frame_encoded_len_loop0.body __t_27 __t_26 __i n_1) (__i, n_1)

/-- `fn:quic::frame_encoded_len` -/
def frame_encoded_len (frame : _root_.quic.Frame) (force_len : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  match frame with
  | .Padding n =>
    _root_.Aeneas.Std.Result.ok (if n < 1#i32 then (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidFrame : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Ok n : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
  | .Ping =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 1#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .HandshakeDone =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 1#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Ack ack =>
    let __t_1 ← _root_.quic.validate_ack ack
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      let __t_5 ← _root_.quic.varint_len ack.largest_acked
      match __t_5 with
      | .Ok __t_7 =>
        let __t_6 := __t_7
        let __t_9 ← _root_.quic.varint_len ack.ack_delay
        match __t_9 with
        | .Ok __t_11 =>
          let __t_10 := __t_11
          let n_1 := (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_6) __t_10)
          let __t_13 ← _root_.Pion.Array.length ack.ranges
          let __t_14 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_13))
          match __t_14 with
          | .Ok __t_16 =>
            let __t_15 := __t_16
            let __t_18 ← _root_.quic.varint_len ack.first_ack_range
            match __t_18 with
            | .Ok __t_20 =>
              let __t_19 := __t_20
              let __t_22 ← _root_.quic.checked_add_int n_1 (_root_.Pion.I32.add __t_15 __t_19)
              match __t_22 with
              | .Ok __t_24 =>
                let __t_23 := __t_24
                let n_11 := __t_23
                let __t_26 := ack.ranges
                let __i := 0#i32
                let __t_27 ← _root_.Pion.Array.length __t_26
                let __s ← _root_.quic.frame_encoded_len_loop0 __t_27 __t_26 __i n_11
                match __s with
                | .inl __r => _root_.Aeneas.Std.Result.ok __r
                | .inr (__i1, n_12) =>
                  let __t_40 := ack.ecn
                  match __t_40 with
                  | .some e =>
                    let __t_42 ← _root_.quic.varint_len e.ect0
                    match __t_42 with
                    | .Ok __t_44 =>
                      let __t_43 := __t_44
                      let __t_46 ← _root_.quic.varint_len e.ect1
                      match __t_46 with
                      | .Ok __t_48 =>
                        let __t_47 := __t_48
                        let __t_50 ← _root_.quic.varint_len e.ecn_ce
                        match __t_50 with
                        | .Ok __t_52 =>
                          let __t_51 := __t_52
                          let __t_54 ← _root_.quic.checked_add_int n_12 (_root_.Pion.I32.add (_root_.Pion.I32.add __t_43 __t_47) __t_51)
                          _root_.Aeneas.Std.Result.ok __t_54
                        | .Err __t_53 =>
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_53 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
                      | .Err __t_49 =>
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_49 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
                    | .Err __t_45 =>
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_45 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
                  | .none =>
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok n_12 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
              | .Err __t_25 =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_25 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
            | .Err __t_21 =>
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_21 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
          | .Err __t_17 =>
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_17 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
        | .Err __t_12 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_12 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_8 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .ResetStream sid code sz =>
    let __t_55 ← _root_.quic.varint_len sid
    match __t_55 with
    | .Ok __t_57 =>
      let __t_56 := __t_57
      let __t_59 ← _root_.quic.varint_len code
      match __t_59 with
      | .Ok __t_61 =>
        let __t_60 := __t_61
        let __t_63 ← _root_.quic.varint_len sz
        match __t_63 with
        | .Ok __t_65 =>
          let __t_64 := __t_65
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_56) __t_60) __t_64) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
        | .Err __t_66 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_66 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_62 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_62 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_58 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_58 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .StopSending sid_1 code_1 =>
    let __t_67 ← _root_.quic.varint_len sid_1
    match __t_67 with
    | .Ok __t_69 =>
      let __t_68 := __t_69
      let __t_71 ← _root_.quic.varint_len code_1
      match __t_71 with
      | .Ok __t_73 =>
        let __t_72 := __t_73
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_68) __t_72) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_74 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_74 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_70 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_70 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Crypto off data =>
    let __t_75 ← _root_.Pion.Bytes.length data
    let dlen := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_75))
    if ((_root_.Decidable.decide (off > _root_.quic.varint_max)) || (_root_.Decidable.decide (dlen > (_root_.Pion.U64.sub _root_.quic.varint_max off)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_76 ← _root_.quic.varint_len off
      match __t_76 with
      | .Ok __t_78 =>
        let __t_77 := __t_78
        let __t_80 ← _root_.quic.varint_len dlen
        match __t_80 with
        | .Ok __t_82 =>
          let __t_81 := __t_82
          let __t_84 ← _root_.Pion.Bytes.length data
          let __t_85 ← _root_.quic.checked_add_int (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_77) __t_81) __t_84
          _root_.Aeneas.Std.Result.ok __t_85
        | .Err __t_83 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_83 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_79 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_79 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .NewToken tok =>
    let __t_86 ← _root_.Pion.Bytes.length tok
    if __t_86 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_87 ← _root_.Pion.Bytes.length tok
      let __t_88 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_87))
      match __t_88 with
      | .Ok __t_90 =>
        let __t_89 := __t_90
        let __t_92 ← _root_.Pion.Bytes.length tok
        let __t_93 ← _root_.quic.checked_add_int (_root_.Pion.I32.add 1#i32 __t_89) __t_92
        _root_.Aeneas.Std.Result.ok __t_93
      | .Err __t_91 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_91 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Stream sf =>
    let __t_94 ← _root_.Pion.Bytes.length sf.data
    let dlen_1 := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_94))
    if ((_root_.Decidable.decide (sf.offset > _root_.quic.varint_max)) || (_root_.Decidable.decide (dlen_1 > (_root_.Pion.U64.sub _root_.quic.varint_max sf.offset)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_95 ← _root_.quic.varint_len sf.stream_id
      match __t_95 with
      | .Ok __t_97 =>
        let __t_96 := __t_97
        let n_2 := (_root_.Pion.I32.add 1#i32 __t_96)
        let __s1 : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) _root_.Aeneas.Std.I32) ← do
          if sf.offset > 0#u64 then
            let __t_99 ← _root_.quic.varint_len sf.offset
            match __t_99 with
            | .Ok __t_101 =>
              let __t_100 := __t_101
              let n_21 := (_root_.Pion.I32.add n_2 __t_100)
              _root_.Aeneas.Std.Result.ok (.inr n_21)
            | .Err __t_102 =>
              _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_102 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
          else
            _root_.Aeneas.Std.Result.ok (.inr n_2)
        match __s1 with
        | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
        | .inr n_22 =>
          let __s2 : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) _root_.Aeneas.Std.I32) ← do
            if (sf.has_length || force_len) then
              let __t_103 ← _root_.quic.varint_len dlen_1
              match __t_103 with
              | .Ok __t_105 =>
                let __t_104 := __t_105
                let n_23 := (_root_.Pion.I32.add n_22 __t_104)
                _root_.Aeneas.Std.Result.ok (.inr n_23)
              | .Err __t_106 =>
                _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_106 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
            else
              _root_.Aeneas.Std.Result.ok (.inr n_22)
          match __s2 with
          | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
          | .inr n_24 =>
            let __t_107 ← _root_.Pion.Bytes.length sf.data
            let __t_108 ← _root_.quic.checked_add_int n_24 __t_107
            _root_.Aeneas.Std.Result.ok __t_108
      | .Err __t_98 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_98 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .MaxData v =>
    let __t_109 ← _root_.quic.varint_len v
    match __t_109 with
    | .Ok __t_111 =>
      let __t_110 := __t_111
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 1#i32 __t_110) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_112 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_112 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .DataBlocked v_1 =>
    let __t_113 ← _root_.quic.varint_len v_1
    match __t_113 with
    | .Ok __t_115 =>
      let __t_114 := __t_115
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 1#i32 __t_114) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_116 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_116 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .RetireConnectionId v_2 =>
    let __t_117 ← _root_.quic.varint_len v_2
    match __t_117 with
    | .Ok __t_119 =>
      let __t_118 := __t_119
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 1#i32 __t_118) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_120 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_120 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .MaxStreamData sid_2 v_3 =>
    let __t_121 ← _root_.quic.varint_len sid_2
    match __t_121 with
    | .Ok __t_123 =>
      let __t_122 := __t_123
      let __t_125 ← _root_.quic.varint_len v_3
      match __t_125 with
      | .Ok __t_127 =>
        let __t_126 := __t_127
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_122) __t_126) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_128 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_128 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_124 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_124 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .StreamDataBlocked sid_3 v_4 =>
    let __t_129 ← _root_.quic.varint_len sid_3
    match __t_129 with
    | .Ok __t_131 =>
      let __t_130 := __t_131
      let __t_133 ← _root_.quic.varint_len v_4
      match __t_133 with
      | .Ok __t_135 =>
        let __t_134 := __t_135
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_130) __t_134) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_136 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_136 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_132 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_132 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .MaxStreams _ v_5 =>
    if v_5 > _root_.quic.max_streams_limit then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_137 ← _root_.quic.varint_len v_5
      match __t_137 with
      | .Ok __t_139 =>
        let __t_138 := __t_139
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 1#i32 __t_138) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_140 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_140 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .StreamsBlocked _ v_6 =>
    if v_6 > _root_.quic.max_streams_limit then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_141 ← _root_.quic.varint_len v_6
      match __t_141 with
      | .Ok __t_143 =>
        let __t_142 := __t_143
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 1#i32 __t_142) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_144 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_144 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .NewConnectionId ncid =>
    let clen ← _root_.Pion.Bytes.length ncid.connection_id
    let __t_147 ← do
      if (((_root_.Decidable.decide (ncid.retire_prior_to > ncid.sequence_number)) || (_root_.Decidable.decide (clen < 1#i32))) || (_root_.Decidable.decide (clen > 20#i32))) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_146 ← _root_.Pion.Bytes.length ncid.stateless_reset_token
        _root_.Aeneas.Std.Result.ok (__t_146 != 16#i32)
    if __t_147 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    else
      let __t_148 ← _root_.quic.varint_len ncid.sequence_number
      match __t_148 with
      | .Ok __t_150 =>
        let __t_149 := __t_150
        let __t_152 ← _root_.quic.varint_len ncid.retire_prior_to
        match __t_152 with
        | .Ok __t_154 =>
          let __t_153 := __t_154
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add 1#i32 __t_149) __t_153) 1#i32) clen) 16#i32) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
        | .Err __t_155 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_155 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_151 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_151 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .PathChallenge d =>
    let __t_156 ← _root_.Pion.Bytes.length d
    _root_.Aeneas.Std.Result.ok (if __t_156 ≠ 8#i32 then (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Ok 9#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
  | .PathResponse d_1 =>
    let __t_157 ← _root_.Pion.Bytes.length d_1
    _root_.Aeneas.Std.Result.ok (if __t_157 ≠ 8#i32 then (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Ok 9#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
  | .ConnectionClose cc =>
    let __t_158 ← _root_.quic.varint_len cc.error_code
    match __t_158 with
    | .Ok __t_160 =>
      let __t_159 := __t_160
      let n_3 := (_root_.Pion.I32.add 1#i32 __t_159)
      let __s3 : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) _root_.Aeneas.Std.I32) ← do
        if (!cc.is_app) then
          let __t_162 ← _root_.quic.varint_len cc.frame_type
          match __t_162 with
          | .Ok __t_164 =>
            let __t_163 := __t_164
            let n_31 := (_root_.Pion.I32.add n_3 __t_163)
            _root_.Aeneas.Std.Result.ok (.inr n_31)
          | .Err __t_165 =>
            _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_165 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr n_3)
      match __s3 with
      | .inl __r3 => _root_.Aeneas.Std.Result.ok __r3
      | .inr n_32 =>
        let __t_166 ← _root_.Pion.Bytes.length cc.reason_phrase
        let __t_167 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_166))
        match __t_167 with
        | .Ok __t_169 =>
          let __t_168 := __t_169
          let __t_171 ← _root_.quic.checked_add_int n_32 __t_168
          match __t_171 with
          | .Ok __t_173 =>
            let __t_172 := __t_173
            let n_33 := __t_172
            let __t_175 ← _root_.Pion.Bytes.length cc.reason_phrase
            let __t_176 ← _root_.quic.checked_add_int n_33 __t_175
            _root_.Aeneas.Std.Result.ok __t_176
          | .Err __t_174 =>
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_174 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
        | .Err __t_170 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_170 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_161 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_161 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Datagram has_len d_2 =>
    let n_4 := 1#i32
    let __s4 : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) _root_.Aeneas.Std.I32) ← do
      if (has_len || force_len) then
        let __t_177 ← _root_.Pion.Bytes.length d_2
        let __t_178 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_177))
        match __t_178 with
        | .Ok __t_180 =>
          let __t_179 := __t_180
          let n_41 := (_root_.Pion.I32.add n_4 __t_179)
          _root_.Aeneas.Std.Result.ok (.inr n_41)
        | .Err __t_181 =>
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_181 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))
      else
        _root_.Aeneas.Std.Result.ok (.inr n_4)
    match __s4 with
    | .inl __r4 => _root_.Aeneas.Std.Result.ok __r4
    | .inr n_42 =>
      let __t_182 ← _root_.Pion.Bytes.length d_2
      let __t_183 ← _root_.quic.checked_add_int n_42 __t_182
      _root_.Aeneas.Std.Result.ok __t_183

def write_slice_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_1 then
    let __t_2 := (_root_.Pion.I32.add offset i)
    let __t_3 ← _root_.Pion.Bytes.get src i
    let dst1 ← _root_.Pion.Bytes.set dst __t_2 __t_3
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, dst1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, dst))

def write_slice_loop0 (__t_1 : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, dst) => _root_.quic.write_slice_loop0.body __t_1 offset src i dst) (i, dst)

/-- `fn:quic::write_slice` -/
def write_slice (dst : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.Bytes.length src
  let __t_1 := __t
  let i := 0#i32
  let (i1, dst1) ← _root_.quic.write_slice_loop0 __t_1 offset src i dst
  _root_.Aeneas.Std.Result.ok dst1

def write_frame_loop0.body (__t : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t then
    let __t_1 := (_root_.Pion.I32.add p i)
    let out1 ← _root_.Pion.Bytes.set out __t_1 (_root_.Pion.I32.to_byte 0#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def write_frame_loop0 (__t : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.quic.write_frame_loop0.body __t p i out) (i, out)

def write_frame_loop1.body (__t_38 : _root_.Aeneas.Std.I32) (__t_37 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if __i < __t_38 then
    let r ← _root_.Pion.Array.get __t_37 __i
    let (__t_40, out1) ← _root_.quic.write_varint out p r.gap
    match __t_40 with
    | .Ok __t_42 =>
      let __t_41 := __t_42
      let p1 := __t_41
      let (__t_45, out2) ← _root_.quic.write_varint out1 p1 r.ack_range_len
      match __t_45 with
      | .Ok __t_47 =>
        let __t_46 := __t_47
        let p2 := __t_46
        let __i1 := (_root_.Pion.I32.add __i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, out2, p2))
      | .Err __t_48 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((_root_.Pion.Res.Err __t_48 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out2)))
    | .Err __t_43 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((_root_.Pion.Res.Err __t_43 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out1)))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, out, p)))

def write_frame_loop1 (__t_38 : _root_.Aeneas.Std.I32) (__t_37 : (_root_.Pion.Array _root_.quic.AckRange)) (__i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i, out, p) => _root_.quic.write_frame_loop1.body __t_38 __t_37 __i out p) (__i, out, p)

/-- `fn:quic::write_frame` -/
def write_frame (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (frame : _root_.quic.Frame) (force_len : _root_.Bool) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let p := offset
  match frame with
  | .Padding n =>
    let __t := n
    let i := 0#i32
    let (i1, out1) ← _root_.quic.write_frame_loop0 __t p i out
    let p1 := (_root_.Pion.I32.add p n)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p1 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out1)
  | .Ping =>
    let __t_3 := p
    let out2 ← _root_.Pion.Bytes.set out __t_3 (_root_.Pion.I32.to_byte 1#i32)
    let p2 := (_root_.Pion.I32.add p 1#i32)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p2 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out2)
  | .HandshakeDone =>
    let __t_5 := p
    let out3 ← _root_.Pion.Bytes.set out __t_5 (_root_.Pion.I32.to_byte 30#i32)
    let p3 := (_root_.Pion.I32.add p 1#i32)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out3)
  | .Ack ack =>
    let __t_7 := out
    let __t_8 := p
    let __t_9 := ack.ecn
    let __t_10 ← do
      match __t_9 with
      | .some _ =>
        _root_.Aeneas.Std.Result.ok 3#u64
      | .none =>
        _root_.Aeneas.Std.Result.ok 2#u64
    let (__t_12, out4) ← _root_.quic.write_varint __t_7 __t_8 __t_10
    match __t_12 with
    | .Ok __t_14 =>
      let __t_13 := __t_14
      let p4 := __t_13
      let (__t_17, out5) ← _root_.quic.write_varint out4 p4 ack.largest_acked
      match __t_17 with
      | .Ok __t_19 =>
        let __t_18 := __t_19
        let p5 := __t_18
        let (__t_22, out6) ← _root_.quic.write_varint out5 p5 ack.ack_delay
        match __t_22 with
        | .Ok __t_24 =>
          let __t_23 := __t_24
          let p6 := __t_23
          let __t_26 ← _root_.Pion.Array.length ack.ranges
          let (__t_28, out7) ← _root_.quic.write_varint out6 p6 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_26))
          match __t_28 with
          | .Ok __t_30 =>
            let __t_29 := __t_30
            let p7 := __t_29
            let (__t_33, out8) ← _root_.quic.write_varint out7 p7 ack.first_ack_range
            match __t_33 with
            | .Ok __t_35 =>
              let __t_34 := __t_35
              let p8 := __t_34
              let __t_37 := ack.ranges
              let __i := 0#i32
              let __t_38 ← _root_.Pion.Array.length __t_37
              let __s ← _root_.quic.write_frame_loop1 __t_38 __t_37 __i out8 p8
              match __s with
              | .inl __r => _root_.Aeneas.Std.Result.ok __r
              | .inr (__i1, out9, p9) =>
                let __t_49 := ack.ecn
                match __t_49 with
                | .some e =>
                  let (__t_51, out10) ← _root_.quic.write_varint out9 p9 e.ect0
                  match __t_51 with
                  | .Ok __t_53 =>
                    let __t_52 := __t_53
                    let p10 := __t_52
                    let (__t_56, out11) ← _root_.quic.write_varint out10 p10 e.ect1
                    match __t_56 with
                    | .Ok __t_58 =>
                      let __t_57 := __t_58
                      let p11 := __t_57
                      let (__t_61, out12) ← _root_.quic.write_varint out11 p11 e.ecn_ce
                      match __t_61 with
                      | .Ok __t_63 =>
                        let __t_62 := __t_63
                        let p12 := __t_62
                        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p12 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out12)
                      | .Err __t_64 =>
                        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_64 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out12)
                    | .Err __t_59 =>
                      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_59 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out11)
                  | .Err __t_54 =>
                    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_54 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out10)
                | .none =>
                  _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p9 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out9)
            | .Err __t_36 =>
              _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_36 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out8)
          | .Err __t_31 =>
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_31 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out7)
        | .Err __t_25 =>
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_25 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out6)
      | .Err __t_20 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_20 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out5)
    | .Err __t_15 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_15 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out4)
  | .ResetStream sid code sz =>
    let __t_65 := p
    let out13 ← _root_.Pion.Bytes.set out __t_65 (_root_.Pion.I32.to_byte 4#i32)
    let (__t_68, out14) ← _root_.quic.write_varint out13 (_root_.Pion.I32.add p 1#i32) sid
    match __t_68 with
    | .Ok __t_70 =>
      let __t_69 := __t_70
      let p13 := __t_69
      let (__t_73, out15) ← _root_.quic.write_varint out14 p13 code
      match __t_73 with
      | .Ok __t_75 =>
        let __t_74 := __t_75
        let p14 := __t_74
        let (__t_78, out16) ← _root_.quic.write_varint out15 p14 sz
        match __t_78 with
        | .Ok __t_80 =>
          let __t_79 := __t_80
          let p15 := __t_79
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p15 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out16)
        | .Err __t_81 =>
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_81 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out16)
      | .Err __t_76 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_76 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out15)
    | .Err __t_71 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_71 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out14)
  | .StopSending sid_1 code_1 =>
    let __t_82 := p
    let out17 ← _root_.Pion.Bytes.set out __t_82 (_root_.Pion.I32.to_byte 5#i32)
    let (__t_85, out18) ← _root_.quic.write_varint out17 (_root_.Pion.I32.add p 1#i32) sid_1
    match __t_85 with
    | .Ok __t_87 =>
      let __t_86 := __t_87
      let p16 := __t_86
      let (__t_90, out19) ← _root_.quic.write_varint out18 p16 code_1
      match __t_90 with
      | .Ok __t_92 =>
        let __t_91 := __t_92
        let p17 := __t_91
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p17 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out19)
      | .Err __t_93 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_93 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out19)
    | .Err __t_88 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_88 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out18)
  | .Crypto off d =>
    let __t_94 := p
    let out20 ← _root_.Pion.Bytes.set out __t_94 (_root_.Pion.I32.to_byte 6#i32)
    let (__t_97, out21) ← _root_.quic.write_varint out20 (_root_.Pion.I32.add p 1#i32) off
    match __t_97 with
    | .Ok __t_99 =>
      let __t_98 := __t_99
      let p18 := __t_98
      let __t_101 ← _root_.Pion.Bytes.length d
      let (__t_103, out22) ← _root_.quic.write_varint out21 p18 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_101))
      match __t_103 with
      | .Ok __t_105 =>
        let __t_104 := __t_105
        let p19 := __t_104
        let out23 ← _root_.quic.write_slice out22 p19 d
        let __t_108 ← _root_.Pion.Bytes.length d
        let p20 := (_root_.Pion.I32.add p19 __t_108)
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p20 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out23)
      | .Err __t_106 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_106 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out22)
    | .Err __t_100 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_100 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out21)
  | .NewToken tok =>
    let __t_109 := p
    let out24 ← _root_.Pion.Bytes.set out __t_109 (_root_.Pion.I32.to_byte 7#i32)
    let __t_111 ← _root_.Pion.Bytes.length tok
    let (__t_113, out25) ← _root_.quic.write_varint out24 (_root_.Pion.I32.add p 1#i32) (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_111))
    match __t_113 with
    | .Ok __t_115 =>
      let __t_114 := __t_115
      let p21 := __t_114
      let out26 ← _root_.quic.write_slice out25 p21 tok
      let __t_118 ← _root_.Pion.Bytes.length tok
      let p22 := (_root_.Pion.I32.add p21 __t_118)
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p22 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out26)
    | .Err __t_116 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_116 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out25)
  | .Stream sf =>
    let emit_len := (sf.has_length || force_len)
    let __t_119 := (_root_.Pion.I32.bor 8#i32 (if sf.offset > 0#u64 then 4#i32 else 0#i32))
    let __t_120 := (_root_.Pion.I32.bor __t_119 (if emit_len then 2#i32 else 0#i32))
    let tag := (_root_.Pion.I32.bor __t_120 (if sf.fin then 1#i32 else 0#i32))
    let __t_121 := p
    let out27 ← _root_.Pion.Bytes.set out __t_121 (_root_.Pion.I32.to_byte tag)
    let (__t_124, out28) ← _root_.quic.write_varint out27 (_root_.Pion.I32.add p 1#i32) sf.stream_id
    match __t_124 with
    | .Ok __t_126 =>
      let __t_125 := __t_126
      let p23 := __t_125
      let __s1 : (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
        if sf.offset > 0#u64 then
          let (__t_129, out29) ← _root_.quic.write_varint out28 p23 sf.offset
          match __t_129 with
          | .Ok __t_131 =>
            let __t_130 := __t_131
            let p24 := __t_130
            _root_.Aeneas.Std.Result.ok (.inr (out29, p24))
          | .Err __t_132 =>
            _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err __t_132 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out29))
        else
          _root_.Aeneas.Std.Result.ok (.inr (out28, p23))
      match __s1 with
      | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
      | .inr (out30, p25) =>
        let __s2 : (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
          if emit_len then
            let __t_133 ← _root_.Pion.Bytes.length sf.data
            let (__t_135, out31) ← _root_.quic.write_varint out30 p25 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_133))
            match __t_135 with
            | .Ok __t_137 =>
              let __t_136 := __t_137
              let p26 := __t_136
              _root_.Aeneas.Std.Result.ok (.inr (out31, p26))
            | .Err __t_138 =>
              _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err __t_138 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out31))
          else
            _root_.Aeneas.Std.Result.ok (.inr (out30, p25))
        match __s2 with
        | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
        | .inr (out32, p27) =>
          let out33 ← _root_.quic.write_slice out32 p27 sf.data
          let __t_140 ← _root_.Pion.Bytes.length sf.data
          let p28 := (_root_.Pion.I32.add p27 __t_140)
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p28 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out33)
    | .Err __t_127 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_127 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out28)
  | .MaxData v =>
    let __t_141 := p
    let out34 ← _root_.Pion.Bytes.set out __t_141 (_root_.Pion.I32.to_byte 16#i32)
    let (__t_144, out35) ← _root_.quic.write_varint out34 (_root_.Pion.I32.add p 1#i32) v
    match __t_144 with
    | .Ok __t_146 =>
      let __t_145 := __t_146
      let p29 := __t_145
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p29 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out35)
    | .Err __t_147 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_147 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out35)
  | .DataBlocked v_1 =>
    let __t_148 := p
    let out36 ← _root_.Pion.Bytes.set out __t_148 (_root_.Pion.I32.to_byte 20#i32)
    let (__t_151, out37) ← _root_.quic.write_varint out36 (_root_.Pion.I32.add p 1#i32) v_1
    match __t_151 with
    | .Ok __t_153 =>
      let __t_152 := __t_153
      let p30 := __t_152
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p30 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out37)
    | .Err __t_154 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_154 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out37)
  | .RetireConnectionId v_2 =>
    let __t_155 := p
    let out38 ← _root_.Pion.Bytes.set out __t_155 (_root_.Pion.I32.to_byte 25#i32)
    let (__t_158, out39) ← _root_.quic.write_varint out38 (_root_.Pion.I32.add p 1#i32) v_2
    match __t_158 with
    | .Ok __t_160 =>
      let __t_159 := __t_160
      let p31 := __t_159
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p31 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out39)
    | .Err __t_161 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_161 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out39)
  | .MaxStreamData sid_2 v_3 =>
    let __t_162 := p
    let out40 ← _root_.Pion.Bytes.set out __t_162 (_root_.Pion.I32.to_byte 17#i32)
    let (__t_165, out41) ← _root_.quic.write_varint out40 (_root_.Pion.I32.add p 1#i32) sid_2
    match __t_165 with
    | .Ok __t_167 =>
      let __t_166 := __t_167
      let p32 := __t_166
      let (__t_170, out42) ← _root_.quic.write_varint out41 p32 v_3
      match __t_170 with
      | .Ok __t_172 =>
        let __t_171 := __t_172
        let p33 := __t_171
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p33 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out42)
      | .Err __t_173 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_173 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out42)
    | .Err __t_168 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_168 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out41)
  | .StreamDataBlocked sid_3 v_4 =>
    let __t_174 := p
    let out43 ← _root_.Pion.Bytes.set out __t_174 (_root_.Pion.I32.to_byte 21#i32)
    let (__t_177, out44) ← _root_.quic.write_varint out43 (_root_.Pion.I32.add p 1#i32) sid_3
    match __t_177 with
    | .Ok __t_179 =>
      let __t_178 := __t_179
      let p34 := __t_178
      let (__t_182, out45) ← _root_.quic.write_varint out44 p34 v_4
      match __t_182 with
      | .Ok __t_184 =>
        let __t_183 := __t_184
        let p35 := __t_183
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p35 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out45)
      | .Err __t_185 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_185 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out45)
    | .Err __t_180 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_180 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out44)
  | .MaxStreams bidi v_5 =>
    let __t_186 := p
    let out46 ← _root_.Pion.Bytes.set out __t_186 (_root_.Pion.I32.to_byte (if bidi then 18#i32 else 19#i32))
    let (__t_189, out47) ← _root_.quic.write_varint out46 (_root_.Pion.I32.add p 1#i32) v_5
    match __t_189 with
    | .Ok __t_191 =>
      let __t_190 := __t_191
      let p36 := __t_190
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p36 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out47)
    | .Err __t_192 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_192 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out47)
  | .StreamsBlocked bidi_1 v_6 =>
    let __t_193 := p
    let out48 ← _root_.Pion.Bytes.set out __t_193 (_root_.Pion.I32.to_byte (if bidi_1 then 22#i32 else 23#i32))
    let (__t_196, out49) ← _root_.quic.write_varint out48 (_root_.Pion.I32.add p 1#i32) v_6
    match __t_196 with
    | .Ok __t_198 =>
      let __t_197 := __t_198
      let p37 := __t_197
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p37 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out49)
    | .Err __t_199 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_199 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out49)
  | .NewConnectionId ncid =>
    let __t_200 := p
    let out50 ← _root_.Pion.Bytes.set out __t_200 (_root_.Pion.I32.to_byte 24#i32)
    let (__t_203, out51) ← _root_.quic.write_varint out50 (_root_.Pion.I32.add p 1#i32) ncid.sequence_number
    match __t_203 with
    | .Ok __t_205 =>
      let __t_204 := __t_205
      let p38 := __t_204
      let (__t_208, out52) ← _root_.quic.write_varint out51 p38 ncid.retire_prior_to
      match __t_208 with
      | .Ok __t_210 =>
        let __t_209 := __t_210
        let p39 := __t_209
        let __t_212 := p39
        let __t_213 ← _root_.Pion.Bytes.length ncid.connection_id
        let out53 ← _root_.Pion.Bytes.set out52 __t_212 (_root_.Pion.I32.to_byte __t_213)
        let out54 ← _root_.quic.write_slice out53 (_root_.Pion.I32.add p39 1#i32) ncid.connection_id
        let __t_216 ← _root_.Pion.Bytes.length ncid.connection_id
        let p40 := (_root_.Pion.I32.add (_root_.Pion.I32.add p39 1#i32) __t_216)
        let out55 ← _root_.quic.write_slice out54 p40 ncid.stateless_reset_token
        let p41 := (_root_.Pion.I32.add p40 16#i32)
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p41 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out55)
      | .Err __t_211 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_211 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out52)
    | .Err __t_206 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_206 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out51)
  | .PathChallenge d_1 =>
    let __t_218 := p
    let out56 ← _root_.Pion.Bytes.set out __t_218 (_root_.Pion.I32.to_byte 26#i32)
    let out57 ← _root_.quic.write_slice out56 (_root_.Pion.I32.add p 1#i32) d_1
    let p42 := (_root_.Pion.I32.add p 9#i32)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p42 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out57)
  | .PathResponse d_2 =>
    let __t_221 := p
    let out58 ← _root_.Pion.Bytes.set out __t_221 (_root_.Pion.I32.to_byte 27#i32)
    let out59 ← _root_.quic.write_slice out58 (_root_.Pion.I32.add p 1#i32) d_2
    let p43 := (_root_.Pion.I32.add p 9#i32)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p43 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out59)
  | .ConnectionClose cc =>
    let __t_224 := p
    let out60 ← _root_.Pion.Bytes.set out __t_224 (if cc.is_app then (_root_.Pion.I32.to_byte 29#i32) else (_root_.Pion.I32.to_byte 28#i32))
    let (__t_227, out61) ← _root_.quic.write_varint out60 (_root_.Pion.I32.add p 1#i32) cc.error_code
    match __t_227 with
    | .Ok __t_229 =>
      let __t_228 := __t_229
      let p44 := __t_228
      let __s3 : (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
        if (!cc.is_app) then
          let (__t_232, out62) ← _root_.quic.write_varint out61 p44 cc.frame_type
          match __t_232 with
          | .Ok __t_234 =>
            let __t_233 := __t_234
            let p45 := __t_233
            _root_.Aeneas.Std.Result.ok (.inr (out62, p45))
          | .Err __t_235 =>
            _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err __t_235 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out62))
        else
          _root_.Aeneas.Std.Result.ok (.inr (out61, p44))
      match __s3 with
      | .inl __r3 => _root_.Aeneas.Std.Result.ok __r3
      | .inr (out63, p46) =>
        let __t_236 ← _root_.Pion.Bytes.length cc.reason_phrase
        let (__t_238, out64) ← _root_.quic.write_varint out63 p46 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_236))
        match __t_238 with
        | .Ok __t_240 =>
          let __t_239 := __t_240
          let p47 := __t_239
          let out65 ← _root_.quic.write_slice out64 p47 cc.reason_phrase
          let __t_243 ← _root_.Pion.Bytes.length cc.reason_phrase
          let p48 := (_root_.Pion.I32.add p47 __t_243)
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p48 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out65)
        | .Err __t_241 =>
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_241 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out64)
    | .Err __t_230 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_230 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out61)
  | .Datagram has_len d_3 =>
    let emit_len_1 := (has_len || force_len)
    let __t_244 := p
    let out66 ← _root_.Pion.Bytes.set out __t_244 (if emit_len_1 then (_root_.Pion.I32.to_byte 49#i32) else (_root_.Pion.I32.to_byte 48#i32))
    let p49 := (_root_.Pion.I32.add p 1#i32)
    let __s4 : (_root_.Sum ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
      if emit_len_1 then
        let __t_246 ← _root_.Pion.Bytes.length d_3
        let (__t_248, out67) ← _root_.quic.write_varint out66 p49 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_246))
        match __t_248 with
        | .Ok __t_250 =>
          let __t_249 := __t_250
          let p50 := __t_249
          _root_.Aeneas.Std.Result.ok (.inr (out67, p50))
        | .Err __t_251 =>
          _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err __t_251 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out67))
      else
        _root_.Aeneas.Std.Result.ok (.inr (out66, p49))
    match __s4 with
    | .inl __r4 => _root_.Aeneas.Std.Result.ok __r4
    | .inr (out68, p51) =>
      let out69 ← _root_.quic.write_slice out68 p51 d_3
      let __t_253 ← _root_.Pion.Bytes.length d_3
      let p52 := (_root_.Pion.I32.add p51 __t_253)
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok p52 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out69)

/-- `fn:quic::encode_frame` -/
def encode_frame (frame : _root_.quic.Frame) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) := do
  let __t ← _root_.quic.frame_encoded_len frame _root_.Bool.false
  match __t with
  | .Ok __t_2 =>
    let len := __t_2
    let out := (_root_.Pion.Bytes.new len)
    let (__t_5, out1) ← _root_.quic.write_frame out 0#i32 frame _root_.Bool.false
    match __t_5 with
    | .Ok __t_7 =>
      let __u := __t_7
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))

def encode_frames_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (count : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (total : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if i < __t_1 then
    let __t_2 ← _root_.Pion.Array.get frames i
    let __t_3 ← _root_.quic.frame_encoded_len __t_2 (_root_.Decidable.decide ((_root_.Pion.I32.add i 1#i32) < count))
    match __t_3 with
    | .Ok __t_5 =>
      let __t_4 := __t_5
      let __t_7 ← _root_.quic.checked_add_int total __t_4
      match __t_7 with
      | .Ok __t_9 =>
        let __t_8 := __t_9
        let total1 := __t_8
        let i1 := (_root_.Pion.I32.add i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, total1))
      | .Err __t_10 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_10 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))))
    | .Err __t_6 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, total)))

def encode_frames_loop0 (__t_1 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (count : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (total : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, total) => _root_.quic.encode_frames_loop0.body __t_1 frames count i total) (i, total)

def encode_frames_loop1.body (__t_11 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (count : _root_.Aeneas.Std.I32) (i_1 : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if i_1 < __t_11 then
    let __t_12 ← _root_.Pion.Array.get frames i_1
    let (__t_14, out1) ← _root_.quic.write_frame out p __t_12 (_root_.Decidable.decide ((_root_.Pion.I32.add i_1 1#i32) < count))
    match __t_14 with
    | .Ok __t_16 =>
      let __t_15 := __t_16
      let p1 := __t_15
      let i_11 := (_root_.Pion.I32.add i_1 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, out1, p1))
    | .Err __t_17 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_17 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i_1, out, p)))

def encode_frames_loop1 (__t_11 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (count : _root_.Aeneas.Std.I32) (i_1 : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i_1, out, p) => _root_.quic.encode_frames_loop1.body __t_11 frames count i_1 out p) (i_1, out, p)

/-- `fn:quic::encode_frames` -/
def encode_frames (frames : (_root_.Pion.Array _root_.quic.Frame)) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) := do
  let count ← _root_.Pion.Array.length frames
  let total := 0#i32
  let __t_1 := count
  let i := 0#i32
  let __s ← _root_.quic.encode_frames_loop0 __t_1 frames count i total
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (i1, total1) =>
    let out := (_root_.Pion.Bytes.new total1)
    let p := 0#i32
    let __t_11 := count
    let i_1 := 0#i32
    let __s1 ← _root_.quic.encode_frames_loop1 __t_11 frames count i_1 out p
    match __s1 with
    | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
    | .inr (i_11, out1, p1) =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))

def decode_ack_frame_loop0.body (__t_16 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) («end» : _root_.Aeneas.Std.I32) (_i : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (ranges : (_root_.Pion.Array _root_.quic.AckRange)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.AckRange)) (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.AckRange)))) := do
  if _i < __t_16 then
    let __t_17 ← _root_.quic.read_varint data p «end»
    match __t_17 with
    | .Ok __t_19 =>
      let __t_18 := __t_19
      let (gap, gp) := __t_18
      let __t_21 ← _root_.quic.read_varint data gp «end»
      match __t_21 with
      | .Ok __t_23 =>
        let __t_22 := __t_23
        let (rlen, rp) := __t_22
        let ranges1 := (_root_.Pion.Array.push ranges (_root_.quic.AckRange.mk gap rlen))
        let p1 := rp
        let _i1 := (_root_.Pion.I32.add _i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (_i1, p1, ranges1))
      | .Err __t_24 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_24 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))))
    | .Err __t_20 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_20 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (_i, p, ranges)))

def decode_ack_frame_loop0 (__t_16 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) («end» : _root_.Aeneas.Std.I32) (_i : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (ranges : (_root_.Pion.Array _root_.quic.AckRange)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.AckRange))) :=
  _root_.Aeneas.Std.loop (fun (_i, p, ranges) => _root_.quic.decode_ack_frame_loop0.body __t_16 data «end» _i p ranges) (_i, p, ranges)

/-- `fn:quic::decode_ack_frame` -/
def decode_ack_frame (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (has_ecn : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t ← _root_.quic.read_varint data start «end»
  match __t with
  | .Ok __t_2 =>
    let __t_1 := __t_2
    let (largest_acked, p1) := __t_1
    let __t_4 ← _root_.quic.read_varint data p1 «end»
    match __t_4 with
    | .Ok __t_6 =>
      let __t_5 := __t_6
      let (ack_delay, p2) := __t_5
      let __t_8 ← _root_.quic.read_varint data p2 «end»
      match __t_8 with
      | .Ok __t_10 =>
        let __t_9 := __t_10
        let (range_cnt_u64, p3) := __t_9
        if range_cnt_u64 > (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 _root_.quic.max_ack_ranges)) then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TooManyAckRanges : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
        else
          let __t_12 ← _root_.quic.read_varint data p3 «end»
          match __t_12 with
          | .Ok __t_14 =>
            let __t_13 := __t_14
            let (first_ack_range, p4) := __t_13
            let p := p4
            let range_cnt := (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 range_cnt_u64))
            let ranges := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.quic.AckRange))
            let __t_16 := range_cnt
            let _i := 0#i32
            let __s ← _root_.quic.decode_ack_frame_loop0 __t_16 data «end» _i p ranges
            match __s with
            | .inl __r => _root_.Aeneas.Std.Result.ok __r
            | .inr (_i1, p5, ranges1) =>
              let __s1 : (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) ((_root_.Option _root_.quic.EcnCounts) × _root_.Aeneas.Std.I32)) ← do
                if has_ecn then
                  let __t_25 ← _root_.quic.read_varint data p5 «end»
                  match __t_25 with
                  | .Ok __t_27 =>
                    let __t_26 := __t_27
                    let (ect0, ep1) := __t_26
                    let __t_29 ← _root_.quic.read_varint data ep1 «end»
                    match __t_29 with
                    | .Ok __t_31 =>
                      let __t_30 := __t_31
                      let (ect1, ep2) := __t_30
                      let __t_33 ← _root_.quic.read_varint data ep2 «end»
                      match __t_33 with
                      | .Ok __t_35 =>
                        let __t_34 := __t_35
                        let (ce, ep3) := __t_34
                        let p6 := ep3
                        _root_.Aeneas.Std.Result.ok (.inr ((_root_.Option.some (_root_.quic.EcnCounts.mk ect0 ect1 ce) : (_root_.Option _root_.quic.EcnCounts)), p6))
                      | .Err __t_36 =>
                        _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_36 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                    | .Err __t_32 =>
                      _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_32 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                  | .Err __t_28 =>
                    _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_28 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                else
                  _root_.Aeneas.Std.Result.ok (.inr ((_root_.Option.none : (_root_.Option _root_.quic.EcnCounts)), p5))
              match __s1 with
              | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
              | .inr (ecn, p7) =>
                let ack := (_root_.quic.AckFrame.mk largest_acked ack_delay first_ack_range ranges1 ecn)
                let __t_38 ← _root_.quic.validate_ack ack
                match __t_38 with
                | .Ok __t_40 =>
                  let __t_39 := __t_40
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.Ack ack), p7) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                | .Err __t_41 =>
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_41 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
          | .Err __t_15 =>
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_15 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
      | .Err __t_11 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_11 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
    | .Err __t_7 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_7 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

/-- `fn:quic::u64_len_fits` -/
def u64_len_fits (len : _root_.Aeneas.Std.U64) (remaining : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (remaining < 0#i32)) || (_root_.Decidable.decide (len > (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 remaining))))) then (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Ok (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 len)) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)))

def decode_frame_loop0.body («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) (cnt : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  let __t_5 ← do
    if p < «end» then
      let __t_4 ← _root_.Pion.Bytes.get data p
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_4) == 0#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_5 then
    let cnt1 := (_root_.Pion.I32.add cnt 1#i32)
    let p1 := (_root_.Pion.I32.add p 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (p1, cnt1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (p, cnt))

def decode_frame_loop0 («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) (cnt : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (p, cnt) => _root_.quic.decode_frame_loop0.body «end» data p cnt) (p, cnt)

/-- `fn:quic::decode_frame` -/
def decode_frame (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t ← _root_.quic.read_varint data offset «end»
  match __t with
  | .Ok __t_2 =>
    let __t_1 := __t_2
    let (ftype, p0) := __t_1
    let p := p0
    if ftype = 0#u64 then
      let cnt := 1#i32
      let (p1, cnt1) ← _root_.quic.decode_frame_loop0 «end» data p cnt
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.Padding cnt1), p1) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
    else
      if ftype = 1#u64 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.Frame.Ping, p) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
      else
        if ((ftype == 2#u64) || (ftype == 3#u64)) then
          let __t_6 ← _root_.quic.decode_ack_frame data p «end» (ftype == 3#u64)
          _root_.Aeneas.Std.Result.ok __t_6
        else
          if ftype = 4#u64 then
            let __t_7 ← _root_.quic.read_varint data p «end»
            match __t_7 with
            | .Ok __t_9 =>
              let __t_8 := __t_9
              let (sid, p11) := __t_8
              let __t_11 ← _root_.quic.read_varint data p11 «end»
              match __t_11 with
              | .Ok __t_13 =>
                let __t_12 := __t_13
                let (code, p2) := __t_12
                let __t_15 ← _root_.quic.read_varint data p2 «end»
                match __t_15 with
                | .Ok __t_17 =>
                  let __t_16 := __t_17
                  let (sz, p3) := __t_16
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.ResetStream sid code sz), p3) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                | .Err __t_18 =>
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_18 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
              | .Err __t_14 =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_14 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
            | .Err __t_10 =>
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_10 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
          else
            if ftype = 5#u64 then
              let __t_19 ← _root_.quic.read_varint data p «end»
              match __t_19 with
              | .Ok __t_21 =>
                let __t_20 := __t_21
                let (sid_1, p1_1) := __t_20
                let __t_23 ← _root_.quic.read_varint data p1_1 «end»
                match __t_23 with
                | .Ok __t_25 =>
                  let __t_24 := __t_25
                  let (code_1, p2_1) := __t_24
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.StopSending sid_1 code_1), p2_1) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                | .Err __t_26 =>
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_26 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
              | .Err __t_22 =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_22 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
            else
              if ftype = 6#u64 then
                let __t_27 ← _root_.quic.read_varint data p «end»
                match __t_27 with
                | .Ok __t_29 =>
                  let __t_28 := __t_29
                  let (off, p1_2) := __t_28
                  let __t_31 ← _root_.quic.read_varint data p1_2 «end»
                  match __t_31 with
                  | .Ok __t_33 =>
                    let __t_32 := __t_33
                    let (dlen_u64, p2_2) := __t_32
                    if dlen_u64 > (_root_.Pion.U64.sub _root_.quic.varint_max off) then
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                    else
                      let __t_35 ← _root_.quic.u64_len_fits dlen_u64 (_root_.Pion.I32.sub «end» p2_2)
                      match __t_35 with
                      | .Ok __t_37 =>
                        let dlen := __t_37
                        let __t_39 ← _root_.quic.copy_slice data p2_2 dlen
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.Crypto off __t_39), (_root_.Pion.I32.add p2_2 dlen)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                      | .Err __t_38 =>
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_38 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                  | .Err __t_34 =>
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_34 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                | .Err __t_30 =>
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_30 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
              else
                if ftype = 7#u64 then
                  let __t_40 ← _root_.quic.read_varint data p «end»
                  match __t_40 with
                  | .Ok __t_42 =>
                    let __t_41 := __t_42
                    let (tlen_u64, p1_3) := __t_41
                    if tlen_u64 = 0#u64 then
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                    else
                      let __t_44 ← _root_.quic.u64_len_fits tlen_u64 (_root_.Pion.I32.sub «end» p1_3)
                      match __t_44 with
                      | .Ok __t_46 =>
                        let tlen := __t_46
                        let __t_48 ← _root_.quic.copy_slice data p1_3 tlen
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.NewToken __t_48), (_root_.Pion.I32.add p1_3 tlen)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                      | .Err __t_47 =>
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_47 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                  | .Err __t_43 =>
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_43 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                else
                  if ((_root_.Decidable.decide (ftype >= 8#u64)) && (_root_.Decidable.decide (ftype <= 15#u64))) then
                    let __t_49 ← _root_.quic.read_varint data p «end»
                    match __t_49 with
                    | .Ok __t_51 =>
                      let __t_50 := __t_51
                      let (sid_2, p1_4) := __t_50
                      let p4 := p1_4
                      let __s : (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32)) ← do
                        if (_root_.Pion.U64.band ftype 4#u64) ≠ 0#u64 then
                          let __t_53 ← _root_.quic.read_varint data p4 «end»
                          match __t_53 with
                          | .Ok __t_55 =>
                            let __t_54 := __t_55
                            let (o, p2_3) := __t_54
                            let p5 := p2_3
                            _root_.Aeneas.Std.Result.ok (.inr (o, p5))
                          | .Err __t_56 =>
                            _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_56 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                        else
                          _root_.Aeneas.Std.Result.ok (.inr (0#u64, p4))
                      match __s with
                      | .inl __r => _root_.Aeneas.Std.Result.ok __r
                      | .inr (off_1, p6) =>
                        let has_len := ((_root_.Pion.U64.band ftype 2#u64) != 0#u64)
                        let __s1 : (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) ← do
                          if has_len then
                            let __t_58 ← _root_.quic.read_varint data p6 «end»
                            match __t_58 with
                            | .Ok __t_60 =>
                              let __t_59 := __t_60
                              let (dl_u64, p3_1) := __t_59
                              let p7 := p3_1
                              let __t_62 ← _root_.quic.u64_len_fits dl_u64 (_root_.Pion.I32.sub «end» p7)
                              match __t_62 with
                              | .Ok __t_64 =>
                                _root_.Aeneas.Std.Result.ok (.inr (__t_64, p7))
                              | .Err __t_65 =>
                                _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_65 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                            | .Err __t_61 =>
                              _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_61 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                          else
                            _root_.Aeneas.Std.Result.ok (.inr ((_root_.Pion.I32.sub «end» p6), p6))
                        match __s1 with
                        | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
                        | .inr (dlen_1, p8) =>
                          if (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 dlen_1)) > (_root_.Pion.U64.sub _root_.quic.varint_max off_1) then
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                          else
                            let __t_67 ← _root_.quic.copy_slice data p8 dlen_1
                            let sf := (_root_.quic.StreamFrame.mk sid_2 off_1 ((_root_.Pion.U64.band ftype 1#u64) != 0#u64) has_len __t_67)
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.Stream sf), (_root_.Pion.I32.add p8 dlen_1)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                    | .Err __t_52 =>
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_52 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                  else
                    if (((ftype == 16#u64) || (ftype == 20#u64)) || (ftype == 25#u64)) then
                      let __t_68 ← _root_.quic.read_varint data p «end»
                      match __t_68 with
                      | .Ok __t_70 =>
                        let __t_69 := __t_70
                        let (v, p1_5) := __t_69
                        if ftype = 16#u64 then
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.MaxData v), p1_5) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                        else
                          if ftype = 20#u64 then
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.DataBlocked v), p1_5) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                          else
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.RetireConnectionId v), p1_5) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                      | .Err __t_71 =>
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_71 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                    else
                      if ((ftype == 17#u64) || (ftype == 21#u64)) then
                        let __t_72 ← _root_.quic.read_varint data p «end»
                        match __t_72 with
                        | .Ok __t_74 =>
                          let __t_73 := __t_74
                          let (sid_3, p1_6) := __t_73
                          let __t_76 ← _root_.quic.read_varint data p1_6 «end»
                          match __t_76 with
                          | .Ok __t_78 =>
                            let __t_77 := __t_78
                            let (v_1, p2_4) := __t_77
                            if ftype = 17#u64 then
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.MaxStreamData sid_3 v_1), p2_4) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                            else
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.StreamDataBlocked sid_3 v_1), p2_4) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                          | .Err __t_79 =>
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_79 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                        | .Err __t_75 =>
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_75 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                      else
                        if ((((ftype == 18#u64) || (ftype == 19#u64)) || (ftype == 22#u64)) || (ftype == 23#u64)) then
                          let __t_80 ← _root_.quic.read_varint data p «end»
                          match __t_80 with
                          | .Ok __t_82 =>
                            let __t_81 := __t_82
                            let (v_2, p1_7) := __t_81
                            if v_2 > _root_.quic.max_streams_limit then
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                            else
                              let bidi := ((ftype == 18#u64) || (ftype == 22#u64))
                              if ftype <= 19#u64 then
                                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.MaxStreams bidi v_2), p1_7) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                              else
                                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.StreamsBlocked bidi v_2), p1_7) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                          | .Err __t_83 =>
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_83 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                        else
                          if ftype = 24#u64 then
                            let __t_84 ← _root_.quic.read_varint data p «end»
                            match __t_84 with
                            | .Ok __t_86 =>
                              let __t_85 := __t_86
                              let (seq, p1_8) := __t_85
                              let __t_88 ← _root_.quic.read_varint data p1_8 «end»
                              match __t_88 with
                              | .Ok __t_90 =>
                                let __t_89 := __t_90
                                let (retire, p2_5) := __t_89
                                if ((_root_.Decidable.decide (retire > seq)) || (_root_.Decidable.decide (p2_5 >= «end»))) then
                                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (if p2_5 >= «end» then _root_.quic.QuicError.Truncated else _root_.quic.QuicError.FrameEncodingError) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                else
                                  let __t_92 ← _root_.Pion.Bytes.get data p2_5
                                  let clen := (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_92) 255#i32)
                                  if ((_root_.Decidable.decide (clen < 1#i32)) || (_root_.Decidable.decide (clen > 20#i32))) then
                                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.FrameEncodingError : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                  else
                                    if (_root_.Pion.I32.sub «end» (_root_.Pion.I32.add p2_5 1#i32)) < (_root_.Pion.I32.add clen 16#i32) then
                                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                    else
                                      let cid ← _root_.quic.copy_slice data (_root_.Pion.I32.add p2_5 1#i32) clen
                                      let tok ← _root_.quic.copy_slice data (_root_.Pion.I32.add (_root_.Pion.I32.add p2_5 1#i32) clen) 16#i32
                                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.NewConnectionId (_root_.quic.NewConnectionIdFrame.mk seq retire cid tok)), (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add p2_5 1#i32) clen) 16#i32)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                              | .Err __t_91 =>
                                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_91 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                            | .Err __t_87 =>
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_87 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                          else
                            if ((ftype == 26#u64) || (ftype == 27#u64)) then
                              if (_root_.Pion.I32.sub «end» p) < 8#i32 then
                                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                              else
                                let d ← _root_.quic.copy_slice data p 8#i32
                                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((if ftype = 26#u64 then (_root_.quic.Frame.PathChallenge d) else (_root_.quic.Frame.PathResponse d)), (_root_.Pion.I32.add p 8#i32)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                            else
                              if ((ftype == 28#u64) || (ftype == 29#u64)) then
                                let is_app := (ftype == 29#u64)
                                let __t_96 ← _root_.quic.read_varint data p «end»
                                match __t_96 with
                                | .Ok __t_98 =>
                                  let __t_97 := __t_98
                                  let (code_2, p1_9) := __t_97
                                  let p9 := p1_9
                                  let ft := 0#u64
                                  let __s2 : (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32)) ← do
                                    if (!is_app) then
                                      let __t_100 ← _root_.quic.read_varint data p9 «end»
                                      match __t_100 with
                                      | .Ok __t_102 =>
                                        let __t_101 := __t_102
                                        let (f_t, p2_6) := __t_101
                                        let ft1 := f_t
                                        let p10 := p2_6
                                        _root_.Aeneas.Std.Result.ok (.inr (ft1, p10))
                                      | .Err __t_103 =>
                                        _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_103 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                                    else
                                      _root_.Aeneas.Std.Result.ok (.inr (ft, p9))
                                  match __s2 with
                                  | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
                                  | .inr (ft2, p12) =>
                                    let __t_104 ← _root_.quic.read_varint data p12 «end»
                                    match __t_104 with
                                    | .Ok __t_106 =>
                                      let __t_105 := __t_106
                                      let (rlen_u64, p3_2) := __t_105
                                      let __t_108 ← _root_.quic.u64_len_fits rlen_u64 (_root_.Pion.I32.sub «end» p3_2)
                                      match __t_108 with
                                      | .Ok __t_110 =>
                                        let rlen := __t_110
                                        let __t_112 ← _root_.quic.copy_slice data p3_2 rlen
                                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.ConnectionClose (_root_.quic.ConnectionCloseFrame.mk is_app code_2 ft2 __t_112)), (_root_.Pion.I32.add p3_2 rlen)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                      | .Err __t_111 =>
                                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_111 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                    | .Err __t_107 =>
                                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_107 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                | .Err __t_99 =>
                                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_99 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                              else
                                if ftype = 30#u64 then
                                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.Frame.HandshakeDone, p) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                else
                                  if ((ftype == 48#u64) || (ftype == 49#u64)) then
                                    let has_len_1 := (ftype == 49#u64)
                                    let __s3 : (_root_.Sum (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) ← do
                                      if has_len_1 then
                                        let __t_113 ← _root_.quic.read_varint data p «end»
                                        match __t_113 with
                                        | .Ok __t_115 =>
                                          let __t_114 := __t_115
                                          let (dl_u64_1, p1_10) := __t_114
                                          let p13 := p1_10
                                          let __t_117 ← _root_.quic.u64_len_fits dl_u64_1 (_root_.Pion.I32.sub «end» p13)
                                          match __t_117 with
                                          | .Ok __t_119 =>
                                            _root_.Aeneas.Std.Result.ok (.inr (__t_119, p13))
                                          | .Err __t_120 =>
                                            _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_120 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                                        | .Err __t_116 =>
                                          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_116 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError)))
                                      else
                                        _root_.Aeneas.Std.Result.ok (.inr ((_root_.Pion.I32.sub «end» p), p))
                                    match __s3 with
                                    | .inl __r3 => _root_.Aeneas.Std.Result.ok __r3
                                    | .inr (dlen_2, p14) =>
                                      let __t_122 ← _root_.quic.copy_slice data p14 dlen_2
                                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.quic.Frame.Datagram has_len_1 __t_122), (_root_.Pion.I32.add p14 dlen_2)) : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
                                  else
                                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidFrame : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res (_root_.quic.Frame × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

def decode_frames_loop0.body («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.Array _root_.quic.Frame)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.Frame)) (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.Frame)))) := do
  if pos < «end» then
    let __t_1 ← _root_.quic.decode_frame data pos «end»
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      let (f, next) := __t_2
      let out1 := (_root_.Pion.Array.push out f)
      let pos1 := next
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, out1))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (pos, out)))

def decode_frames_loop0 («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.Array _root_.quic.Frame)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.quic.Frame))) :=
  _root_.Aeneas.Std.loop (fun (pos, out) => _root_.quic.decode_frames_loop0.body «end» data pos out) (pos, out)

/-- `fn:quic::decode_frames` -/
def decode_frames (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) := do
  let out := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.quic.Frame))
  let pos := 0#i32
  let «end» ← _root_.Pion.Bytes.length data
  let __s ← _root_.quic.decode_frames_loop0 «end» data pos out
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (pos1, out1) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))

def decode_frames_for_level_loop0.body (__t_5 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (level : _root_.quic.PacketLevel) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) _root_.Aeneas.Std.I32)) := do
  if __i < __t_5 then
    let f ← _root_.Pion.Array.get frames __i
    let __t_6 ← _root_.quic.frame_type_code f
    let __t_7 ← _root_.quic.frame_allowed_in_level __t_6 level
    if (!__t_7) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.quic.QuicError.FrameNotAllowedInLevel : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def decode_frames_for_level_loop0 (__t_5 : _root_.Aeneas.Std.I32) (frames : (_root_.Pion.Array _root_.quic.Frame)) (level : _root_.quic.PacketLevel) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.quic.decode_frames_for_level_loop0.body __t_5 frames level __i) __i

/-- `fn:quic::decode_frames_for_level` -/
def decode_frames_for_level (data : _root_.Pion.Bytes) (level : _root_.quic.PacketLevel) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError) := do
  let __t ← _root_.quic.decode_frames data
  match __t with
  | .Ok __t_2 =>
    let frames := __t_2
    let __t_4 ← _root_.Pion.Array.length frames
    if __t_4 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.ProtocolViolation : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))
    else
      let __i := 0#i32
      let __t_5 ← _root_.Pion.Array.length frames
      let __s ← _root_.quic.decode_frames_for_level_loop0 __t_5 frames level __i
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr __i1 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok frames : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res (_root_.Pion.Array _root_.quic.Frame) _root_.quic.QuicError))

/-- `fn:quic::validate_packet_fixed_bit` -/
def validate_packet_fixed_bit (b0 : _root_.Aeneas.Std.I32) (allow_greased_fixed_bit : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  if ((!allow_greased_fixed_bit) && ((_root_.Pion.I32.band b0 64#i32) == 0#i32)) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::read_u32_be` -/
def read_u32_be (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.Bytes.get data offset
  let b0 := (_root_.Pion.I32.to_uint (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t) 255#i32))
  let __t_1 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset 1#i32)
  let b1 := (_root_.Pion.I32.to_uint (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_1) 255#i32))
  let __t_2 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset 2#i32)
  let b2 := (_root_.Pion.I32.to_uint (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_2) 255#i32))
  let __t_3 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset 3#i32)
  let b3 := (_root_.Pion.I32.to_uint (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_3) 255#i32))
  let __t_4 ← _root_.Pion.U32.shl b0 24#u32
  let __t_5 ← _root_.Pion.U32.shl b1 16#u32
  let __t_6 ← _root_.Pion.U32.shl b2 8#u32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.bor (_root_.Pion.U32.bor (_root_.Pion.U32.bor __t_4 __t_5) __t_6) b3)

def parse_packet_header_with_grease_loop0.body («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) (versions : (_root_.Pion.Array _root_.Aeneas.Std.U32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.U32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.U32))) := do
  if p < «end» then
    let __t_15 ← _root_.quic.read_u32_be packet p
    let versions1 := (_root_.Pion.Array.push versions __t_15)
    let p1 := (_root_.Pion.I32.add p 4#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (p1, versions1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (p, versions))

def parse_packet_header_with_grease_loop0 («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (p : _root_.Aeneas.Std.I32) (versions : (_root_.Pion.Array _root_.Aeneas.Std.U32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.U32)) :=
  _root_.Aeneas.Std.loop (fun (p, versions) => _root_.quic.parse_packet_header_with_grease_loop0.body «end» packet p versions) (p, versions)

/-- `fn:quic::parse_packet_header_with_grease` -/
def parse_packet_header_with_grease (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (short_dcid_len : _root_.Aeneas.Std.I32) (grease : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide («end» < start))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length packet
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if ((__t_1 || (_root_.Decidable.decide (short_dcid_len < 0#i32))) || (_root_.Decidable.decide (short_dcid_len > 20#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
  else
    if start >= «end» then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
    else
      let __t_2 ← _root_.Pion.Bytes.get packet start
      let b0 := (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_2) 255#i32)
      if (_root_.Pion.I32.band b0 128#i32) = 0#i32 then
        let __t_3 ← _root_.quic.validate_packet_fixed_bit b0 grease
        match __t_3 with
        | .Ok __t_5 =>
          let __t_4 := __t_5
          if (_root_.Pion.I32.sub «end» (_root_.Pion.I32.add start 1#i32)) < short_dcid_len then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
          else
            let __t_7 ← _root_.quic.copy_slice packet (_root_.Pion.I32.add start 1#i32) short_dcid_len
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.ParsedHeader.Short (_root_.quic.ShortHeader.mk b0 __t_7 (_root_.Pion.I32.add (_root_.Pion.I32.add start 1#i32) short_dcid_len))) : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
        | .Err __t_6 =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
      else
        if (_root_.Pion.I32.sub «end» start) < 7#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
        else
          let version ← _root_.quic.read_u32_be packet (_root_.Pion.I32.add start 1#i32)
          let __t_9 ← _root_.Pion.Bytes.get packet (_root_.Pion.I32.add start 5#i32)
          let dcid_len := (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_9) 255#i32)
          let p := (_root_.Pion.I32.add start 6#i32)
          if (_root_.Pion.I32.sub «end» p) < (_root_.Pion.I32.add dcid_len 1#i32) then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
          else
            let dcid ← _root_.quic.copy_slice packet p dcid_len
            let p1 := (_root_.Pion.I32.add p dcid_len)
            let __t_11 ← _root_.Pion.Bytes.get packet p1
            let scid_len := (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_11) 255#i32)
            let p2 := (_root_.Pion.I32.add p1 1#i32)
            if (_root_.Pion.I32.sub «end» p2) < scid_len then
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
            else
              let scid ← _root_.quic.copy_slice packet p2 scid_len
              let p3 := (_root_.Pion.I32.add p2 scid_len)
              if version = 0#u32 then
                let rem := (_root_.Pion.I32.sub «end» p3)
                let __t_14 ← do
                  if rem < 4#i32 then
                    _root_.Aeneas.Std.Result.ok _root_.Bool.true
                  else
                    let __t_13 ← _root_.Pion.I32.rem rem 4#i32
                    _root_.Aeneas.Std.Result.ok (__t_13 != 0#i32)
                if __t_14 then
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                else
                  let versions := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.Aeneas.Std.U32))
                  let (p4, versions1) ← _root_.quic.parse_packet_header_with_grease_loop0 «end» packet p3 versions
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.ParsedHeader.VersionNegotiation (_root_.quic.VersionNegotiationPacket.mk dcid scid versions1)) : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
              else
                let __t_16 ← _root_.quic.validate_packet_fixed_bit b0 grease
                match __t_16 with
                | .Ok __t_18 =>
                  let __t_17 := __t_18
                  if version ≠ _root_.quic.quic_v1_version then
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.UnsupportedVersion : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                  else
                    if ((_root_.Decidable.decide (dcid_len > 20#i32)) || (_root_.Decidable.decide (scid_len > 20#i32))) then
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                    else
                      let __t_20 ← _root_.Pion.I32.shr b0 4#i32
                      let ptype := (_root_.Pion.I32.band __t_20 3#i32)
                      if ptype = 3#i32 then
                        if (_root_.Pion.I32.sub «end» p3) < 16#i32 then
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                        else
                          let tok_len := (_root_.Pion.I32.sub (_root_.Pion.I32.sub «end» p3) 16#i32)
                          if tok_len = 0#i32 then
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                          else
                            let __t_21 ← _root_.quic.copy_slice packet p3 tok_len
                            let __t_22 ← _root_.quic.copy_slice packet (_root_.Pion.I32.add p3 tok_len) 16#i32
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.ParsedHeader.Retry (_root_.quic.RetryPacket.mk version dcid scid __t_21 __t_22)) : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                      else
                        let __s : (_root_.Sum (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
                          if ptype = 0#i32 then
                            let __t_23 ← _root_.quic.read_varint packet p3 «end»
                            match __t_23 with
                            | .Ok __t_25 =>
                              let __t_24 := __t_25
                              let (tlen_u64, tp) := __t_24
                              let __t_27 ← _root_.quic.u64_len_fits tlen_u64 (_root_.Pion.I32.sub «end» tp)
                              match __t_27 with
                              | .Ok __t_29 =>
                                let tlen := __t_29
                                let p5 := (_root_.Pion.I32.add tp tlen)
                                let __t_31 ← _root_.quic.copy_slice packet tp tlen
                                _root_.Aeneas.Std.Result.ok (.inr (__t_31, p5))
                              | .Err __t_30 =>
                                _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_30 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError)))
                            | .Err __t_26 =>
                              _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_26 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError)))
                          else
                            _root_.Aeneas.Std.Result.ok (.inr ((_root_.Pion.Bytes.new 0#i32), p3))
                        match __s with
                        | .inl __r => _root_.Aeneas.Std.Result.ok __r
                        | .inr (token, p6) =>
                          let __t_33 ← _root_.quic.read_varint packet p6 «end»
                          match __t_33 with
                          | .Ok __t_35 =>
                            let __t_34 := __t_35
                            let (plen_u64, pn_offset) := __t_34
                            let __t_37 ← _root_.quic.u64_len_fits plen_u64 (_root_.Pion.I32.sub «end» pn_offset)
                            match __t_37 with
                            | .Ok __t_39 =>
                              let plen := __t_39
                              let pkt_type := (if ptype = 0#i32 then _root_.quic.LongPacketType.Initial else (if ptype = 1#i32 then _root_.quic.LongPacketType.ZeroRtt else _root_.quic.LongPacketType.Handshake))
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.quic.ParsedHeader.Long (_root_.quic.LongHeader.mk pkt_type version dcid scid token plen pn_offset (_root_.Pion.I32.add pn_offset plen) b0)) : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                            | .Err __t_40 =>
                              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_40 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                          | .Err __t_36 =>
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_36 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))
                | .Err __t_19 =>
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_19 : (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError))

/-- `fn:quic::parse_packet_header` -/
def parse_packet_header (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (short_dcid_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.quic.ParsedHeader _root_.quic.QuicError) := do
  let __t ← _root_.quic.parse_packet_header_with_grease packet start «end» short_dcid_len _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:quic::next_coalesced_packet_with_grease` -/
def next_coalesced_packet_with_grease (datagram : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (short_dcid_len : _root_.Aeneas.Std.I32) (grease : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let «end» ← _root_.Pion.Bytes.length datagram
  if ((_root_.Decidable.decide (offset < 0#i32)) || (_root_.Decidable.decide (offset >= «end»))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  else
    let __t_1 ← _root_.quic.parse_packet_header_with_grease datagram offset «end» short_dcid_len grease
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      match __t_2 with
      | .Long lh =>
        if lh.packet_end <= offset then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacket : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((offset, lh.packet_end), lh.packet_end) : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
      | .Short _ =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((offset, «end»), «end») : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
      | .Retry _ =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((offset, «end»), «end») : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
      | .VersionNegotiation _ =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((offset, «end»), «end») : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

/-- `fn:quic::next_coalesced_packet` -/
def next_coalesced_packet (datagram : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (short_dcid_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res ((_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t ← _root_.quic.next_coalesced_packet_with_grease datagram offset short_dcid_len _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:quic::packet_number_encoded_len` -/
def packet_number_encoded_len (full_pn : _root_.Aeneas.Std.U64) (largest_acked : (_root_.Option _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  if full_pn > _root_.quic.packet_num_max then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  else
    match largest_acked with
    | .none =>
      if full_pn <= 255#u64 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 1#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      else
        if full_pn <= 65535#u64 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 2#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
        else
          if full_pn <= 16777215#u64 then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 3#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
          else
            if full_pn <= 4294967295#u64 then
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 4#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
            else
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .some la =>
      if la > full_pn then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      else
        let num_unacked := (_root_.Pion.U64.sub full_pn la)
        _root_.Aeneas.Std.Result.ok (if num_unacked < 128#u64 then (_root_.Pion.Res.Ok 1#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if num_unacked < 32768#u64 then (_root_.Pion.Res.Ok 2#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if num_unacked < 8388608#u64 then (_root_.Pion.Res.Ok 3#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (if num_unacked < 2147483648#u64 then (_root_.Pion.Res.Ok 4#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)) else (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))))))

/-- `fn:quic::encode_packet_number` -/
def encode_packet_number (full_pn : _root_.Aeneas.Std.U64) (largest_acked : (_root_.Option _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t ← _root_.quic.packet_number_encoded_len full_pn largest_acked
  match __t with
  | .Ok __t_2 =>
    let len := __t_2
    let mask := (if len = 1#i32 then 255#u64 else (if len = 2#i32 then 65535#u64 else (if len = 3#i32 then 16777215#u64 else 4294967295#u64)))
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.Pion.U64.band full_pn mask), len) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

/-- `fn:quic::decode_packet_number` -/
def decode_packet_number (largest_pn : (_root_.Option _root_.Aeneas.Std.U64)) (truncated_pn : _root_.Aeneas.Std.U64) (pn_nbits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError) := do
  if ((((pn_nbits != 8#i32) && (pn_nbits != 16#i32)) && (pn_nbits != 24#i32)) && (pn_nbits != 32#i32)) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))
  else
    let pn_win ← _root_.Pion.U64.shl_i32 1#u64 pn_nbits
    if truncated_pn >= pn_win then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))
    else
      let __s : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError) _root_.Aeneas.Std.U64) ← do
        match largest_pn with
        | .none =>
          _root_.Aeneas.Std.Result.ok (.inr 0#u64)
        | .some lp =>
          if lp > _root_.quic.packet_num_max then
            _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError)))
          else
            _root_.Aeneas.Std.Result.ok (.inr (_root_.Pion.U64.add lp 1#u64))
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr expected_pn =>
        let pn_hwin ← _root_.Pion.U64.shr pn_win 1#u64
        let pn_mask := (_root_.Pion.U64.sub pn_win 1#u64)
        let pn_upper_limit := (_root_.Pion.U64.add _root_.quic.packet_num_max 1#u64)
        let candidate := (_root_.Pion.U64.bor (_root_.Pion.U64.band expected_pn (_root_.Pion.U64.bxor pn_mask 18446744073709551615#u64)) truncated_pn)
        let result := candidate
        let result1 ← do
          if (((_root_.Decidable.decide (expected_pn >= pn_hwin)) && (_root_.Decidable.decide (candidate <= (_root_.Pion.U64.sub expected_pn pn_hwin)))) && (_root_.Decidable.decide (candidate < (_root_.Pion.U64.sub pn_upper_limit pn_win)))) then
            let result2 := (_root_.Pion.U64.add candidate pn_win)
            _root_.Aeneas.Std.Result.ok result2
          else
            if ((_root_.Decidable.decide (candidate > (_root_.Pion.U64.add expected_pn pn_hwin))) && (_root_.Decidable.decide (candidate >= pn_win))) then
              let result3 := (_root_.Pion.U64.sub candidate pn_win)
              _root_.Aeneas.Std.Result.ok result3
            else
              _root_.Aeneas.Std.Result.ok result
        if result1 > _root_.quic.packet_num_max then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok result1 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))

def write_packet_number_loop0.body (__t_6 : _root_.Aeneas.Std.I32) (pn_len : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (truncated_pn : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_6 then
    let shift := (_root_.Pion.I32.mul (_root_.Pion.I32.sub (_root_.Pion.I32.sub pn_len 1#i32) i) 8#i32)
    let __t_7 := (_root_.Pion.I32.add offset i)
    let __t_8 ← _root_.Pion.U64.shr_i32 truncated_pn shift
    let out1 ← _root_.Pion.Bytes.set out __t_7 (_root_.Pion.I32.to_byte (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 (_root_.Pion.U64.band __t_8 255#u64))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def write_packet_number_loop0 (__t_6 : _root_.Aeneas.Std.I32) (pn_len : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (truncated_pn : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.quic.write_packet_number_loop0.body __t_6 pn_len offset truncated_pn i out) (i, out)

/-- `fn:quic::write_packet_number` -/
def write_packet_number (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (truncated_pn : _root_.Aeneas.Std.U64) (pn_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (pn_len < 1#i32)) || (_root_.Decidable.decide (pn_len > 4#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.U64.shl_i32 1#u64 (_root_.Pion.I32.mul pn_len 8#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (truncated_pn >= __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out)
  else
    let __t_3 ← do
      if offset < 0#i32 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_2 ← _root_.Pion.Bytes.length out
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (offset > __t_2))
    let __t_5 ← do
      if __t_3 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_4 ← _root_.Pion.Bytes.length out
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (pn_len > (_root_.Pion.I32.sub __t_4 offset)))
    if __t_5 then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.quic.QuicError.BufferTooSmall : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out)
    else
      let __t_6 := pn_len
      let i := 0#i32
      let (i1, out1) ← _root_.quic.write_packet_number_loop0 __t_6 pn_len offset truncated_pn i out
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (_root_.Pion.I32.add offset pn_len) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out1)

def read_packet_number_loop0.body (__t_2 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if i < __t_2 then
    let __t_3 ← _root_.Pion.U64.shl v 8#u64
    let __t_4 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset i)
    let v1 := (_root_.Pion.U64.bor __t_3 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_4) 255#i32))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, v1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, v))

def read_packet_number_loop0 (__t_2 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (i, v) => _root_.quic.read_packet_number_loop0.body __t_2 data offset i v) (i, v)

/-- `fn:quic::read_packet_number` -/
def read_packet_number (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (pn_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  if ((_root_.Decidable.decide (pn_len < 1#i32)) || (_root_.Decidable.decide (pn_len > 4#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidPacketNumber : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
  else
    let __t_1 ← do
      if ((_root_.Decidable.decide (offset < 0#i32)) || (_root_.Decidable.decide («end» < offset))) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t ← _root_.Pion.Bytes.length data
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
    if (__t_1 || (_root_.Decidable.decide ((_root_.Pion.I32.sub «end» offset) < pn_len))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))
    else
      let v := 0#u64
      let __t_2 := pn_len
      let i := 0#i32
      let (i1, v1) ← _root_.quic.read_packet_number_loop0 __t_2 data offset i v
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (v1, (_root_.Pion.I32.add offset pn_len)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError))

/-- `fn:quic::min_u64` -/
def min_u64 (a : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok (if a < b then a else b)

/-- `fn:quic::RttEstimate::initial` -/
def RttEstimate.initial :
    _root_.Aeneas.Std.Result _root_.quic.RttEstimate := do
  let __t ← _root_.Pion.I64.div _root_.quic.initial_rtt_us 2#i64
  _root_.Aeneas.Std.Result.ok (_root_.quic.RttEstimate.mk 0#i64 0#i64 _root_.quic.initial_rtt_us __t)

/-- `fn:quic::RttEstimate::sample` -/
def RttEstimate.sample (self : _root_.quic.RttEstimate) (measured_us : _root_.Aeneas.Std.I64) (ack_delay_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.quic.RttEstimate := do
  let __t ← _root_.quic.max_i64 measured_us 1#i64
  let latest ← _root_.quic.min_i64 __t _root_.quic.recovery_time_max
  if self.latest_rtt_us = 0#i64 then
    let __t_2 ← _root_.Pion.I64.div latest 2#i64
    _root_.Aeneas.Std.Result.ok (_root_.quic.RttEstimate.mk latest latest latest __t_2)
  else
    let minimum ← _root_.quic.min_i64 self.min_rtt_us latest
    let delay ← _root_.quic.max_i64 0#i64 ack_delay_us
    let adjusted := (if delay <= (_root_.Pion.I64.sub latest minimum) then (_root_.Pion.I64.sub latest delay) else latest)
    let delta ← _root_.quic.max_i64 (_root_.Pion.I64.sub self.smoothed_rtt_us adjusted) (_root_.Pion.I64.sub adjusted self.smoothed_rtt_us)
    let __t_6 ← _root_.Pion.I64.div (_root_.Pion.I64.add (_root_.Pion.I64.mul 7#i64 self.smoothed_rtt_us) adjusted) 8#i64
    let __t_7 ← _root_.Pion.I64.div (_root_.Pion.I64.add (_root_.Pion.I64.mul 3#i64 self.rttvar_us) delta) 4#i64
    _root_.Aeneas.Std.Result.ok (_root_.quic.RttEstimate.mk latest minimum __t_6 __t_7)

/-- `fn:quic::RttEstimate::loss_delay_us` -/
def RttEstimate.loss_delay_us (self : _root_.quic.RttEstimate) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.quic.max_i64 self.latest_rtt_us self.smoothed_rtt_us
  let __t_1 ← _root_.Pion.I64.div (_root_.Pion.I64.mul 9#i64 __t) 8#i64
  let __t_2 ← _root_.quic.max_i64 _root_.quic.recovery_granularity_us __t_1
  _root_.Aeneas.Std.Result.ok __t_2

def RttEstimate.pto_us_loop0.body (backoff : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (duration : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64)) := do
  if ((_root_.Decidable.decide (i < backoff)) && (_root_.Decidable.decide (duration < _root_.quic.recovery_time_max))) then
    let duration1 ← _root_.quic.min_i64 (_root_.Pion.I64.mul 2#i64 duration) _root_.quic.recovery_time_max
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, duration1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, duration))

def RttEstimate.pto_us_loop0 (backoff : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (duration : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (i, duration) => _root_.quic.RttEstimate.pto_us_loop0.body backoff i duration) (i, duration)

/-- `fn:quic::RttEstimate::pto_us` -/
def RttEstimate.pto_us (self : _root_.quic.RttEstimate) (max_ack_delay_us : _root_.Aeneas.Std.I64) (backoff : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.quic.max_i64 (_root_.Pion.I64.mul 4#i64 self.rttvar_us) _root_.quic.recovery_granularity_us
  let __t_1 ← _root_.quic.max_i64 max_ack_delay_us 0#i64
  let __t_2 ← _root_.quic.min_i64 __t_1 _root_.quic.recovery_time_max
  let base := (_root_.Pion.I64.add (_root_.Pion.I64.add self.smoothed_rtt_us __t) __t_2)
  let duration ← _root_.quic.min_i64 base _root_.quic.recovery_time_max
  let i := 0#i32
  let (i1, duration1) ← _root_.quic.RttEstimate.pto_us_loop0 backoff i duration
  _root_.Aeneas.Std.Result.ok duration1

/-- `fn:quic::recovery_packet_lost` -/
def recovery_packet_lost (number : _root_.Aeneas.Std.U64) (largest_acked : _root_.Aeneas.Std.U64) (elapsed_us : _root_.Aeneas.Std.I64) (threshold_us : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (number <= largest_acked)) && ((_root_.Decidable.decide ((_root_.Pion.U64.sub largest_acked number) >= 3#u64)) || (_root_.Decidable.decide (elapsed_us >= threshold_us))))

/-- `fn:quic::flow_credit` -/
def flow_credit (stream_used : _root_.Aeneas.Std.U64) (stream_limit : _root_.Aeneas.Std.U64) (connection_used : _root_.Aeneas.Std.U64) (connection_limit : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  if ((_root_.Decidable.decide (stream_used >= stream_limit)) || (_root_.Decidable.decide (connection_used >= connection_limit))) then
    _root_.Aeneas.Std.Result.ok 0#u64
  else
    let __t ← _root_.quic.min_u64 (_root_.Pion.U64.sub stream_limit stream_used) (_root_.Pion.U64.sub connection_limit connection_used)
    _root_.Aeneas.Std.Result.ok __t

/-- `fn:quic::initial_window` -/
def initial_window (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.quic.max_i64 (_root_.Pion.I64.mul 2#i64 mtu) 14720#i64
  let __t_1 ← _root_.quic.min_i64 (_root_.Pion.I64.mul 10#i64 mtu) __t
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:quic::window_limited` -/
def window_limited (window : _root_.Aeneas.Std.I64) (threshold : _root_.Aeneas.Std.I64) (in_flight : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) (has_more_data : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (_root_.Pion.I64.sub window in_flight) < (_root_.Pion.I64.mul 3#i64 mtu) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    if (has_more_data && (_root_.Decidable.decide (window < threshold))) then
      let __t ← _root_.Pion.I64.div window 2#i64
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (in_flight >= __t))
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:quic::reno_reduced_window` -/
def reno_reduced_window (window : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.I64.div window 2#i64
  let __t_1 ← _root_.quic.max_i64 __t (_root_.Pion.I64.mul 2#i64 mtu)
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:quic::reno_ack_window` -/
def reno_ack_window (window : _root_.Aeneas.Std.I64) (threshold : _root_.Aeneas.Std.I64) (mtu : _root_.Aeneas.Std.I64) (acked : _root_.Aeneas.Std.I64) (credit : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I64 × _root_.Aeneas.Std.I64) := do
  if window < threshold then
    let __t ← _root_.quic.min_i64 (_root_.Pion.I64.add window acked) _root_.quic.recovery_time_max
    _root_.Aeneas.Std.Result.ok (__t, 0#i64)
  else
    let numerator := (_root_.Pion.I64.add credit (_root_.Pion.I64.mul mtu acked))
    let __t_1 ← _root_.Pion.I64.div numerator window
    let __t_2 ← _root_.quic.min_i64 (_root_.Pion.I64.add window __t_1) _root_.quic.recovery_time_max
    let __t_3 ← _root_.Pion.I64.rem numerator window
    _root_.Aeneas.Std.Result.ok (__t_2, __t_3)

/-- `fn:quic::TransportParams::default` -/
def TransportParams.default :
    _root_.Aeneas.Std.Result _root_.quic.TransportParams := do
  _root_.Aeneas.Std.Result.ok (_root_.quic.TransportParams.mk (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)) 0#u64 (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)) 65527#u64 0#u64 0#u64 0#u64 0#u64 0#u64 0#u64 3#u64 25#u64 _root_.Bool.false (_root_.Option.none : (_root_.Option _root_.quic.PreferredAddress)) 2#u64 (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)) (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)) (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)))

/-- `fn:quic::validate_cid_opt` -/
def validate_cid_opt (opt : (_root_.Option _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  match opt with
  | .some c =>
    let __t_1 ← _root_.Pion.Bytes.length c
    _root_.Aeneas.Std.Result.ok (if __t_1 > 20#i32 then (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)) else (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)))
  | .none =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::validate_preferred_addr` -/
def validate_preferred_addr (pa : _root_.quic.PreferredAddress) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  let __t ← _root_.Pion.Bytes.length pa.ipv4_addr
  let __t_2 ← do
    if __t ≠ 4#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.Bytes.length pa.ipv6_addr
      _root_.Aeneas.Std.Result.ok (__t_1 != 16#i32)
  let __t_4 ← do
    if __t_2 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_3 ← _root_.Pion.Bytes.length pa.stateless_reset_token
      _root_.Aeneas.Std.Result.ok (__t_3 != 16#i32)
  if __t_4 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
  else
    if ((((_root_.Decidable.decide (pa.ipv4_port < 0#i32)) || (_root_.Decidable.decide (pa.ipv4_port > 65535#i32))) || (_root_.Decidable.decide (pa.ipv6_port < 0#i32))) || (_root_.Decidable.decide (pa.ipv6_port > 65535#i32))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
    else
      let __t_5 ← _root_.Pion.Bytes.length pa.connection_id
      let __t_7 ← do
        if __t_5 < 1#i32 then
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        else
          let __t_6 ← _root_.Pion.Bytes.length pa.connection_id
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_6 > 20#i32))
      if __t_7 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::tp_varint_size` -/
def tp_varint_size (id : _root_.Aeneas.Std.U64) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  let __t ← _root_.quic.varint_len v
  match __t with
  | .Ok __t_2 =>
    let vlen := __t_2
    let __t_4 ← _root_.quic.varint_len id
    match __t_4 with
    | .Ok __t_6 =>
      let __t_5 := __t_6
      let __t_8 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 vlen))
      match __t_8 with
      | .Ok __t_10 =>
        let __t_9 := __t_10
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add __t_5 __t_9) vlen) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
      | .Err __t_11 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_11 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_7 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_7 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))

/-- `fn:quic::tp_bytes_size` -/
def tp_bytes_size (id : _root_.Aeneas.Std.U64) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) := do
  let __t ← _root_.quic.varint_len id
  match __t with
  | .Ok __t_2 =>
    let __t_1 := __t_2
    let __t_4 ← _root_.Pion.Bytes.length b
    let __t_5 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_4))
    match __t_5 with
    | .Ok __t_7 =>
      let __t_6 := __t_7
      let __t_9 ← _root_.Pion.Bytes.length b
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add __t_1 __t_6) __t_9) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError))

/-- `fn:quic::write_tp_varint` -/
def write_tp_varint (out : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (id : _root_.Aeneas.Std.U64) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let __t ← _root_.quic.varint_len v
  match __t with
  | .Ok __t_2 =>
    let vlen := __t_2
    let (__t_5, out1) ← _root_.quic.write_varint out pos id
    match __t_5 with
    | .Ok __t_7 =>
      let p1 := __t_7
      let (__t_10, out2) ← _root_.quic.write_varint out1 p1 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 vlen))
      match __t_10 with
      | .Ok __t_12 =>
        let p2 := __t_12
        let (__t_15, out3) ← _root_.quic.write_varint out2 p2 v
        _root_.Aeneas.Std.Result.ok (__t_15, out3)
      | .Err __t_13 =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_13 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out2)
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out1)
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out)

/-- `fn:quic::write_tp_bytes` -/
def write_tp_bytes (out : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (id : _root_.Aeneas.Std.U64) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError) × _root_.Pion.Bytes) := do
  let (__t_1, out1) ← _root_.quic.write_varint out pos id
  match __t_1 with
  | .Ok __t_3 =>
    let p1 := __t_3
    let __t_5 ← _root_.Pion.Bytes.length b
    let (__t_7, out2) ← _root_.quic.write_varint out1 p1 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 __t_5))
    match __t_7 with
    | .Ok __t_9 =>
      let p2 := __t_9
      let out3 ← _root_.quic.write_slice out2 p2 b
      let __t_12 ← _root_.Pion.Bytes.length b
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (_root_.Pion.I32.add p2 __t_12) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out3)
    | .Err __t_10 =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_10 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out2)
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.quic.QuicError)), out1)

/-- `fn:quic::write_u16_be` -/
def write_u16_be (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t := offset
  let __t_1 ← _root_.Pion.I32.shr v 8#i32
  let out1 ← _root_.Pion.Bytes.set out __t (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_1 255#i32))
  let __t_3 := (_root_.Pion.I32.add offset 1#i32)
  let out2 ← _root_.Pion.Bytes.set out1 __t_3 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band v 255#i32))
  _root_.Aeneas.Std.Result.ok out2

/-- `fn:quic::read_exact_tp_varint` -/
def read_exact_tp_varint (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (param_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError) := do
  let __t ← _root_.quic.read_varint data start param_end
  match __t with
  | .Ok r =>
    let __t_1 := r
    let (v, next) := __t_1
    if next ≠ param_end then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok v : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))
  | .Err _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.quic.QuicError))

/-- `fn:quic::decode_grease_quic_bit` -/
def decode_grease_quic_bit (id : _root_.Aeneas.Std.U64) (plen : _root_.Aeneas.Std.I32) (advertised : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Bool _root_.quic.QuicError) := do
  if id ≠ _root_.quic.grease_quic_bit_id then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok advertised : (_root_.Pion.Res _root_.Bool _root_.quic.QuicError))
  else
    if plen ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.InvalidTransportParam : (_root_.Pion.Res _root_.Bool _root_.quic.QuicError))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok _root_.Bool.true : (_root_.Pion.Res _root_.Bool _root_.quic.QuicError))

/-- `fn:quic::read_u16_be` -/
def read_u16_be (data : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.get data offset
  let __t_1 ← _root_.Pion.I32.shl (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t) 255#i32) 8#i32
  let __t_2 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add offset 1#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_1 (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_2) 255#i32))

def bytes_equal_loop0.body (__t_3 : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t_3 then
    let __t_4 ← _root_.Pion.Bytes.get a i
    let __t_5 ← _root_.Pion.Bytes.get b i
    if __t_4 ≠ __t_5 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def bytes_equal_loop0 (__t_3 : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.quic.bytes_equal_loop0.body __t_3 a b i) i

/-- `fn:quic::bytes_equal` -/
def bytes_equal (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.Bytes.length a
  let __t_1 ← _root_.Pion.Bytes.length b
  if __t ≠ __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_2 ← _root_.Pion.Bytes.length a
    let __t_3 := __t_2
    let i := 0#i32
    let __s ← _root_.quic.bytes_equal_loop0 __t_3 a b i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:quic::validate_server_cid_params` -/
def validate_server_cid_params (tp : _root_.quic.TransportParams) (expected_original_dcid : _root_.Pion.Bytes) (expected_initial_scid : _root_.Pion.Bytes) (expected_retry_scid : (_root_.Option _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  let __t := tp.original_destination_connection_id
  match __t with
  | .some odcid =>
    let __t_1 ← _root_.quic.bytes_equal odcid expected_original_dcid
    if (!__t_1) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
    else
      let __t_2 := tp.initial_source_connection_id
      match __t_2 with
      | .some scid =>
        let __t_3 ← _root_.quic.bytes_equal scid expected_initial_scid
        if (!__t_3) then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
        else
          match expected_retry_scid with
          | .some exp_r =>
            let __t_4 := tp.retry_source_connection_id
            match __t_4 with
            | .some got_r =>
              let __t_5 ← _root_.quic.bytes_equal got_r exp_r
              if (!__t_5) then
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
              else
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
            | .none =>
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
          | .none =>
            let __t_6 := tp.retry_source_connection_id
            match __t_6 with
            | .some _ =>
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
            | _ =>
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
      | .none =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))
  | .none =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::validate_client_cid_params` -/
def validate_client_cid_params (tp : _root_.quic.TransportParams) (expected_initial_scid : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Unit _root_.quic.QuicError) := do
  let __t := tp.initial_source_connection_id
  match __t with
  | .some scid =>
    let __t_2 ← _root_.quic.bytes_equal scid expected_initial_scid
    _root_.Aeneas.Std.Result.ok (if __t_2 then (_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)) else (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError)))
  | .none =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.quic.QuicError.TransportParamMismatch : (_root_.Pion.Res _root_.Unit _root_.quic.QuicError))

/-- `fn:quic::quic_error_eq` -/
def quic_error_eq (a : _root_.quic.QuicError) (b : _root_.quic.QuicError) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := (a, b)
  match __t with
  | (.Truncated, .Truncated) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.VarintOverflow, .VarintOverflow) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.BufferTooSmall, .BufferTooSmall) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.InvalidPacket, .InvalidPacket) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.InvalidPacketNumber, .InvalidPacketNumber) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.InvalidFrame, .InvalidFrame) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.FrameEncodingError, .FrameEncodingError) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.FrameNotAllowedInLevel, .FrameNotAllowedInLevel) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.TooManyAckRanges, .TooManyAckRanges) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.DuplicateTransportParam, .DuplicateTransportParam) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.InvalidTransportParam, .InvalidTransportParam) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.TransportParamMismatch, .TransportParamMismatch) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.CryptoFailed, .CryptoFailed) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.AuthenticationFailed, .AuthenticationFailed) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.InvalidReservedBits, .InvalidReservedBits) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.UnsupportedVersion, .UnsupportedVersion) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.ProtocolViolation, .ProtocolViolation) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:quic::encode_varint` -/
def encode_varint (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError) := do
  let __t ← _root_.quic.varint_len v
  match __t with
  | .Ok __t_2 =>
    let len := __t_2
    let out := (_root_.Pion.Bytes.new len)
    let (__t_5, out1) ← _root_.quic.write_varint out 0#i32 v
    match __t_5 with
    | .Ok __t_7 =>
      let __u := __t_7
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.quic.QuicError))

/-- `fn:quic::decode_varint` -/
def decode_varint (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.quic.QuicError) := do
  let __t ← _root_.Pion.Bytes.length data
  let __t_1 ← _root_.quic.read_varint data 0#i32 __t
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:quic::write_u32_be` -/
def write_u32_be (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t := offset
  let __t_1 ← _root_.Pion.U32.shr v 24#u32
  let out1 ← _root_.Pion.Bytes.set out __t (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_1 255#u32)))
  let __t_3 := (_root_.Pion.I32.add offset 1#i32)
  let __t_4 ← _root_.Pion.U32.shr v 16#u32
  let out2 ← _root_.Pion.Bytes.set out1 __t_3 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_4 255#u32)))
  let __t_6 := (_root_.Pion.I32.add offset 2#i32)
  let __t_7 ← _root_.Pion.U32.shr v 8#u32
  let out3 ← _root_.Pion.Bytes.set out2 __t_6 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_7 255#u32)))
  let __t_9 := (_root_.Pion.I32.add offset 3#i32)
  let out4 ← _root_.Pion.Bytes.set out3 __t_9 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band v 255#u32)))
  _root_.Aeneas.Std.Result.ok out4

end quic
