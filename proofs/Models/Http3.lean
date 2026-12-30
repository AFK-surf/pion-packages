/- Models of functions of the package `http3`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Http3
import Models.Quic
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace http3

/-- Pion enum `http3::H3Error`. -/
inductive H3Error where
  | ProtocolError (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.String)
  | QpackError (a0 : _root_.Aeneas.Std.U64) (a1 : _root_.String)
  | SettingsError (a0 : _root_.String)
  | FrameError (a0 : _root_.String)
  | MessageError (a0 : _root_.String)
  | LimitExceeded (a0 : _root_.String)
  | Truncated
  | InvalidState (a0 : _root_.String)
  | ConnectNotEnabled
  | InvalidStreamId
  | CapsuleError (a0 : _root_.String)

/-- Pion struct `http3::CapsuleDecoder`. -/
structure CapsuleDecoder where
  limit : _root_.Aeneas.Std.I32
  max_known_kind : (_root_.Option _root_.Aeneas.Std.U64)
  skip_oversized_datagram : _root_.Bool
  header : (_root_.Pion.Array _root_.Aeneas.Std.U8)
  used : _root_.Aeneas.Std.I32
  kind : _root_.Aeneas.Std.U64
  remaining : _root_.Aeneas.Std.U64
  skip_body : _root_.Bool
  payload : (_root_.Pion.Array _root_.Aeneas.Std.U8)
  failure : (_root_.Option _root_.http3.H3Error)
  finished : _root_.Bool

/-- Pion struct `http3::RawCapsule`. -/
structure RawCapsule where
  kind : _root_.Aeneas.Std.U64
  payload : _root_.Pion.Bytes

/-- Pion struct `http3::StaticEntry`. -/
structure StaticEntry where
  «name» : _root_.String
  value : _root_.String

def quarter_stream_id_max : _root_.Aeneas.Std.U64 := 1152921504606846975#u64

def frame_settings : _root_.Aeneas.Std.U64 := 4#u64

def h3_missing_settings : _root_.Aeneas.Std.U64 := 266#u64

def h3_frame_unexpected : _root_.Aeneas.Std.U64 := 261#u64

def frame_data : _root_.Aeneas.Std.U64 := 0#u64

def frame_headers : _root_.Aeneas.Std.U64 := 1#u64

def frame_push_promise : _root_.Aeneas.Std.U64 := 5#u64

def frame_max_push_id : _root_.Aeneas.Std.U64 := 13#u64

/-- `fn:http3::request_quarter_id` -/
def request_quarter_id (stream_id : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error) := do
  if ((_root_.Decidable.decide (stream_id > _root_.quic.varint_max)) || ((_root_.Pion.U64.band stream_id 3#u64) != 0#u64)) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error))
  else
    let __t ← _root_.Pion.U64.shr stream_id 2#u64
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error))

/-- `fn:http3::stream_id_from_quarter_id` -/
def stream_id_from_quarter_id (quarter_id : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error) := do
  if quarter_id > _root_.http3.quarter_stream_id_max then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error))
  else
    let __t ← _root_.Pion.U64.shl quarter_id 2#u64
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.http3.H3Error))

def encode_quarter_datagram_loop0.body (payload : _root_.Pion.Bytes) (qlen : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  let __t_6 ← _root_.Pion.Bytes.length payload
  if i < __t_6 then
    let __t_7 := (_root_.Pion.I32.add qlen i)
    let __t_8 ← _root_.Pion.Bytes.get payload i
    let out1 ← _root_.Pion.Bytes.set out __t_7 __t_8
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def encode_quarter_datagram_loop0 (payload : _root_.Pion.Bytes) (qlen : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.http3.encode_quarter_datagram_loop0.body payload qlen i out) (i, out)

/-- `fn:http3::encode_quarter_datagram` -/
def encode_quarter_datagram (quarter_id : _root_.Aeneas.Std.U64) (payload : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error) := do
  if quarter_id > _root_.http3.quarter_stream_id_max then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
  else
    let __t ← _root_.quic.varint_len quarter_id
    match __t with
    | .Ok n =>
      let qlen := n
      let __t_2 ← _root_.Pion.Bytes.length payload
      if __t_2 > (_root_.Pion.I32.sub 2147483647#i32 qlen) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("datagram payload overflow")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
      else
        let __t_3 ← _root_.Pion.Bytes.length payload
        let out := (_root_.Pion.Bytes.new (_root_.Pion.I32.add qlen __t_3))
        let (__t_5, out1) ← _root_.quic.write_varint out 0#i32 quarter_id
        match __t_5 with
        | .Ok _ =>
          let i := 0#i32
          let (i1, out2) ← _root_.http3.encode_quarter_datagram_loop0 payload qlen i out1
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out2 : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
        | .Err _ =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
    | .Err _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))

def copy_slice_loop0.body (len : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < len then
    let __t_4 := i
    let __t_5 ← _root_.Pion.Bytes.get src (_root_.Pion.I32.add start i)
    let out1 ← _root_.Pion.Bytes.set out __t_4 __t_5
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def copy_slice_loop0 (len : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.http3.copy_slice_loop0.body len src start i out) (i, out)

/-- `fn:http3::copy_slice` -/
def copy_slice (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (len <= 0#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length src
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (start > __t))
  let __t_3 ← do
    if __t_1 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.Pion.Bytes.length src
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (len > (_root_.Pion.I32.sub __t_2 start)))
  if __t_3 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Bytes.new 0#i32)
  else
    let out := (_root_.Pion.Bytes.new len)
    let i := 0#i32
    let (i1, out1) ← _root_.http3.copy_slice_loop0 len src start i out
    _root_.Aeneas.Std.Result.ok out1

/-- `fn:http3::decode_quarter_datagram` -/
def decode_quarter_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error) := do
  let __t ← _root_.Pion.Bytes.length wire
  let __t_1 ← _root_.quic.read_varint wire 0#i32 __t
  match __t_1 with
  | .Ok v =>
    let __t_2 := v
    let (qid, «at») := __t_2
    if qid > _root_.http3.quarter_stream_id_max then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.InvalidStreamId : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))
    else
      let __t_3 ← _root_.Pion.Bytes.length wire
      let __t_4 ← _root_.http3.copy_slice wire «at» (_root_.Pion.I32.sub __t_3 «at»)
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (qid, __t_4) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))
  | .Err _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.http3.H3Error.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))

/-- `fn:http3::encode_http3_datagram` -/
def encode_http3_datagram (stream_id : _root_.Aeneas.Std.U64) (payload : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error) := do
  let __t ← _root_.http3.request_quarter_id stream_id
  match __t with
  | .Ok __t_2 =>
    let qid := __t_2
    let __t_4 ← _root_.http3.encode_quarter_datagram qid payload
    _root_.Aeneas.Std.Result.ok __t_4
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))

/-- `fn:http3::decode_http3_datagram` -/
def decode_http3_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error) := do
  let __t ← _root_.http3.decode_quarter_datagram wire
  match __t with
  | .Ok __t_2 =>
    let __t_1 := __t_2
    let (qid, payload) := __t_1
    let __t_4 ← _root_.http3.stream_id_from_quarter_id qid
    match __t_4 with
    | .Ok __t_6 =>
      let sid := __t_6
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (sid, payload) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))
    | .Err __t_7 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_7 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes) _root_.http3.H3Error))

def encode_capsule_loop0.body (plen : _root_.Aeneas.Std.I32) (p2 : _root_.Aeneas.Std.I32) (payload : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < plen then
    let __t_11 := (_root_.Pion.I32.add p2 i)
    let __t_12 ← _root_.Pion.Bytes.get payload i
    let out1 ← _root_.Pion.Bytes.set out __t_11 __t_12
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def encode_capsule_loop0 (plen : _root_.Aeneas.Std.I32) (p2 : _root_.Aeneas.Std.I32) (payload : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.http3.encode_capsule_loop0.body plen p2 payload i out) (i, out)

/-- `fn:http3::encode_capsule` -/
def encode_capsule (kind : _root_.Aeneas.Std.U64) (payload : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error) := do
  let __t ← _root_.quic.varint_len kind
  match __t with
  | .Ok n =>
    let klen := n
    let plen ← _root_.Pion.Bytes.length payload
    let __t_3 ← _root_.quic.varint_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 plen))
    match __t_3 with
    | .Ok n_1 =>
      let llen := n_1
      if plen > (_root_.Pion.I32.sub (_root_.Pion.I32.sub 2147483647#i32 klen) llen) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("capsule total length overflow")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
      else
        let out := (_root_.Pion.Bytes.new (_root_.Pion.I32.add (_root_.Pion.I32.add klen llen) plen))
        let (__t_6, out1) ← _root_.quic.write_varint out 0#i32 kind
        match __t_6 with
        | .Ok p =>
          let p1 := p
          let (__t_9, out2) ← _root_.quic.write_varint out1 p1 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 plen))
          match __t_9 with
          | .Ok p_1 =>
            let p2 := p_1
            let i := 0#i32
            let (i1, out3) ← _root_.http3.encode_capsule_loop0 plen p2 payload i out2
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
          | .Err _ =>
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("capsule length write failed")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
        | .Err _ =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("capsule type write failed")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
    | .Err _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("capsule length overflow")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))
  | .Err _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("capsule type varint overflow")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.http3.H3Error))

/-- `fn:http3::CapsuleDecoder::with_policy` -/
def CapsuleDecoder.with_policy (limit : _root_.Aeneas.Std.I32) (max_known_kind : (_root_.Option _root_.Aeneas.Std.U64)) (skip_oversized_datagram : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.http3.CapsuleDecoder _root_.http3.H3Error) := do
  if limit < 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("negative capsule limit")) : (_root_.Pion.Res _root_.http3.CapsuleDecoder _root_.http3.H3Error))
  else
    let payload := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.Aeneas.Std.U8))
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.http3.CapsuleDecoder.mk limit max_known_kind skip_oversized_datagram (_root_.Pion.Array.make 16#i32 (_root_.Pion.I32.to_byte 0#i32) : (_root_.Pion.Array _root_.Aeneas.Std.U8)) 0#i32 0#u64 0#u64 _root_.Bool.false payload (_root_.Option.none : (_root_.Option _root_.http3.H3Error)) _root_.Bool.false) : (_root_.Pion.Res _root_.http3.CapsuleDecoder _root_.http3.H3Error))

/-- `fn:http3::CapsuleDecoder::new` -/
def CapsuleDecoder.new (limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.http3.CapsuleDecoder _root_.http3.H3Error) := do
  let __t ← _root_.http3.CapsuleDecoder.with_policy limit (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)) _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

def bytes_from_array_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (src : (_root_.Pion.Array _root_.Aeneas.Std.U8)) (i : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_1 then
    let __t_2 := i
    let __t_3 ← _root_.Pion.Array.get src i
    let body1 ← _root_.Pion.Bytes.set body __t_2 __t_3
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, body1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, body))

def bytes_from_array_loop0 (__t_1 : _root_.Aeneas.Std.I32) (src : (_root_.Pion.Array _root_.Aeneas.Std.U8)) (i : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, body) => _root_.http3.bytes_from_array_loop0.body __t_1 src i body) (i, body)

/-- `fn:http3::bytes_from_array` -/
def bytes_from_array (src : (_root_.Pion.Array _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let length ← _root_.Pion.Array.length src
  let body := (_root_.Pion.Bytes.new length)
  let __t_1 := length
  let i := 0#i32
  let (i1, body1) ← _root_.http3.bytes_from_array_loop0 __t_1 src i body
  _root_.Aeneas.Std.Result.ok body1

/-- `fn:http3::CapsuleDecoder::take_header_byte` -/
def CapsuleDecoder.take_header_byte (self : _root_.http3.CapsuleDecoder) (octet : _root_.Aeneas.Std.U8) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Bool _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  if self.used >= 16#i32 then
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("capsule header overflow")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self)
  else
    let __t := self.used
    let __t_1 ← _root_.Pion.Array.set self.header __t octet
    let self1 := { self with header := __t_1 }
    let self2 := { self1 with used := (_root_.Pion.I32.add self1.used 1#i32) }
    let __t_2 ← _root_.Pion.Array.get self2.header 0#i32
    let __t_3 ← _root_.Pion.I32.shr (_root_.Pion.U8.to_int __t_2) 6#i32
    let kind_width ← _root_.Pion.I32.shl 1#i32 __t_3
    if self2.used <= kind_width then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok _root_.Bool.false : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self2)
    else
      let __t_5 ← _root_.Pion.Array.get self2.header kind_width
      let __t_6 ← _root_.Pion.I32.shr (_root_.Pion.U8.to_int __t_5) 6#i32
      let len_width ← _root_.Pion.I32.shl 1#i32 __t_6
      if self2.used < (_root_.Pion.I32.add kind_width len_width) then
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok _root_.Bool.false : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self2)
      else
        let hdr ← _root_.http3.bytes_from_array self2.header
        let __t_9 ← _root_.quic.read_varint hdr 0#i32 kind_width
        match __t_9 with
        | .Ok v =>
          let __t_10 := v
          let (kind, «at») := __t_10
          let __t_11 ← _root_.quic.read_varint hdr «at» self2.used
          match __t_11 with
          | .Ok v_1 =>
            let __t_12 := v_1
            let (length, __u) := __t_12
            let __t_13 := self2.max_known_kind
            let unknown ← do
              match __t_13 with
              | .some max_k =>
                _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (kind > max_k))
              | .none =>
                _root_.Aeneas.Std.Result.ok _root_.Bool.false
            let oversized := (_root_.Decidable.decide (length > (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 self2.limit))))
            let skip_dg := ((self2.skip_oversized_datagram && (kind == 0#u64)) && oversized)
            if (((!unknown) && (!skip_dg)) && oversized) then
              _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("capsule payload exceeds configured limit")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self2)
            else
              let self3 := { self2 with kind := kind }
              let self4 := { self3 with remaining := length }
              let self5 := { self4 with skip_body := (unknown || skip_dg) }
              let self6 := { self5 with used := 0#i32 }
              _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok _root_.Bool.true : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self6)
          | .Err _ =>
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("invalid capsule length varint")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self2)
        | .Err _ =>
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.CapsuleError ("invalid capsule type varint")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)), self2)

def CapsuleDecoder.append_payload_loop0.body (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (self : _root_.http3.CapsuleDecoder) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.http3.CapsuleDecoder) (_root_.Aeneas.Std.I32 × _root_.http3.CapsuleDecoder)) := do
  if i < __t then
    let __t_1 ← _root_.Pion.Bytes.get src (_root_.Pion.I32.add pos i)
    let self1 := { self with payload := (_root_.Pion.Array.push self.payload __t_1) }
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, self))

def CapsuleDecoder.append_payload_loop0 (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (self : _root_.http3.CapsuleDecoder) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.http3.CapsuleDecoder) :=
  _root_.Aeneas.Std.loop (fun (i, self) => _root_.http3.CapsuleDecoder.append_payload_loop0.body __t src pos i self) (i, self)

/-- `fn:http3::CapsuleDecoder::append_payload` -/
def CapsuleDecoder.append_payload (self : _root_.http3.CapsuleDecoder) (src : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (take : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.http3.CapsuleDecoder := do
  let __t := take
  let i := 0#i32
  let (i1, self1) ← _root_.http3.CapsuleDecoder.append_payload_loop0 __t src pos i self
  _root_.Aeneas.Std.Result.ok self1

/-- `fn:http3::CapsuleDecoder::take_step` -/
def CapsuleDecoder.take_step (self : _root_.http3.CapsuleDecoder) (chunk : _root_.Pion.Bytes) (pos0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  let pos := pos0
  let __s : (_root_.Sum ((_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) (_root_.http3.CapsuleDecoder × _root_.Aeneas.Std.I32)) ← do
    if self.remaining = 0#u64 then
      let __t ← _root_.Pion.Bytes.get chunk pos
      let (__t_2, self1) ← _root_.http3.CapsuleDecoder.take_header_byte self __t
      match __t_2 with
      | .Ok __t_4 =>
        let complete := __t_4
        let pos1 := (_root_.Pion.I32.add pos 1#i32)
        if (!complete) then
          _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Ok (pos1, (_root_.Option.none : (_root_.Option _root_.http3.RawCapsule))) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self1))
        else
          if self1.remaining = 0#u64 then
            let emitted := (if (!self1.skip_body) then (_root_.Option.some (_root_.http3.RawCapsule.mk self1.kind (_root_.Pion.Bytes.new 0#i32)) : (_root_.Option _root_.http3.RawCapsule)) else (_root_.Option.none : (_root_.Option _root_.http3.RawCapsule)))
            _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Ok (pos1, emitted) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self1))
          else
            _root_.Aeneas.Std.Result.ok (.inr (self1, pos1))
      | .Err __t_5 =>
        _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err __t_5 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self1))
    else
      _root_.Aeneas.Std.Result.ok (.inr (self, pos))
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (self2, pos2) =>
    let __t_6 ← _root_.Pion.Bytes.length chunk
    let available := (_root_.Pion.I32.sub __t_6 pos2)
    let avail_u64 := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 available))
    let complete_1 := (_root_.Decidable.decide (self2.remaining <= avail_u64))
    let take := (if complete_1 then (_root_.Pion.I64.to_int (_root_.Pion.U64.to_int64 self2.remaining)) else available)
    let emitted_1 := (_root_.Option.none : (_root_.Option _root_.http3.RawCapsule))
    let __s1 : (_root_.Sum ((_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) ((_root_.Option _root_.http3.RawCapsule) × _root_.http3.CapsuleDecoder)) ← do
      if (!self2.skip_body) then
        let __t_8 ← do
          if complete_1 then
            let __t_7 ← _root_.Pion.Array.length self2.payload
            _root_.Aeneas.Std.Result.ok (__t_7 == 0#i32)
          else
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
        if __t_8 then
          let __t_9 ← _root_.http3.copy_slice chunk pos2 take
          let emitted_11 := (_root_.Option.some (_root_.http3.RawCapsule.mk self2.kind __t_9) : (_root_.Option _root_.http3.RawCapsule))
          _root_.Aeneas.Std.Result.ok (.inr (emitted_11, self2))
        else
          let __t_10 ← _root_.Pion.Array.length self2.payload
          if __t_10 > (_root_.Pion.I32.sub self2.limit take) then
            _root_.Aeneas.Std.Result.ok (.inl ((_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("capsule buffered bytes exceed limit")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self2))
          else
            let self3 ← _root_.http3.CapsuleDecoder.append_payload self2 chunk pos2 take
            if complete_1 then
              let body ← _root_.http3.bytes_from_array self3.payload
              let emitted_12 := (_root_.Option.some (_root_.http3.RawCapsule.mk self3.kind body) : (_root_.Option _root_.http3.RawCapsule))
              let self4 := { self3 with payload := (_root_.Pion.Array.clear self3.payload) }
              _root_.Aeneas.Std.Result.ok (.inr (emitted_12, self4))
            else
              _root_.Aeneas.Std.Result.ok (.inr (emitted_1, self3))
      else
        _root_.Aeneas.Std.Result.ok (.inr (emitted_1, self2))
    match __s1 with
    | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
    | .inr (emitted_13, self5) =>
      let self6 := { self5 with remaining := (_root_.Pion.U64.sub self5.remaining (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 take))) }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok ((_root_.Pion.I32.add pos2 take), emitted_13) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self6)

def CapsuleDecoder.take_capsules_loop0.body (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (failed : (_root_.Option _root_.http3.H3Error)) (self : _root_.http3.CapsuleDecoder) (out : (_root_.Pion.Array _root_.http3.RawCapsule)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder × (_root_.Pion.Array _root_.http3.RawCapsule)) (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder × (_root_.Pion.Array _root_.http3.RawCapsule))) := do
  let __t ← _root_.Pion.Bytes.length chunk
  if pos < __t then
    match failed with
    | .none =>
      let (__t_2, self1) ← _root_.http3.CapsuleDecoder.take_step self chunk pos
      match __t_2 with
      | .Ok (next_pos, .some cap) =>
        let pos1 := next_pos
        let out1 := (_root_.Pion.Array.push out cap)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, failed, self1, out1))
      | .Ok (next_pos_1, .none) =>
        let pos2 := next_pos_1
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos2, failed, self1, out))
      | .Err err =>
        let failed1 := (_root_.Option.some err : (_root_.Option _root_.http3.H3Error))
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos, failed1, self1, out))
    | _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, failed, self, out))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, failed, self, out))

def CapsuleDecoder.take_capsules_loop0 (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (failed : (_root_.Option _root_.http3.H3Error)) (self : _root_.http3.CapsuleDecoder) (out : (_root_.Pion.Array _root_.http3.RawCapsule)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder × (_root_.Pion.Array _root_.http3.RawCapsule)) :=
  _root_.Aeneas.Std.loop (fun (pos, failed, self, out) => _root_.http3.CapsuleDecoder.take_capsules_loop0.body chunk pos failed self out) (pos, failed, self, out)

/-- `fn:http3::CapsuleDecoder::take_capsules` -/
def CapsuleDecoder.take_capsules (self : _root_.http3.CapsuleDecoder) (chunk : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  let out := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.http3.RawCapsule))
  let pos := 0#i32
  let failed := (_root_.Option.none : (_root_.Option _root_.http3.H3Error))
  let (pos1, failed1, self1, out1) ← _root_.http3.CapsuleDecoder.take_capsules_loop0 chunk pos failed self out
  match failed1 with
  | .some err_1 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self1)
  | .none =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok out1 : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self1)

def CapsuleDecoder.feed_one_loop0.body (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (emitted : (_root_.Option _root_.http3.RawCapsule)) (failed : (_root_.Option _root_.http3.H3Error)) (self : _root_.http3.CapsuleDecoder) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule) × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule) × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder)) := do
  let __t_4 ← _root_.Pion.Bytes.length chunk
  if pos < __t_4 then
    match emitted with
    | .none =>
      match failed with
      | .none =>
        let (__t_6, self1) ← _root_.http3.CapsuleDecoder.take_step self chunk pos
        match __t_6 with
        | .Ok (next_pos, cap) =>
          let pos1 := next_pos
          let emitted1 := cap
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, emitted1, failed, self1))
        | .Err err_2 =>
          let failed1 := (_root_.Option.some err_2 : (_root_.Option _root_.http3.H3Error))
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos, emitted, failed1, self1))
      | _ =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, emitted, failed, self))
    | _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, emitted, failed, self))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, emitted, failed, self))

def CapsuleDecoder.feed_one_loop0 (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (emitted : (_root_.Option _root_.http3.RawCapsule)) (failed : (_root_.Option _root_.http3.H3Error)) (self : _root_.http3.CapsuleDecoder) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule) × (_root_.Option _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) :=
  _root_.Aeneas.Std.loop (fun (pos, emitted, failed, self) => _root_.http3.CapsuleDecoder.feed_one_loop0.body chunk pos emitted failed self) (pos, emitted, failed, self)

/-- `fn:http3::CapsuleDecoder::feed_one` -/
def CapsuleDecoder.feed_one (self : _root_.http3.CapsuleDecoder) (chunk : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  let __t := self.failure
  match __t with
  | .some err =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self)
  | .none =>
    let __t_2 ← do
      if offset < 0#i32 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_1 ← _root_.Pion.Bytes.length chunk
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (offset > __t_1))
    if __t_2 then
      let err_1 := (_root_.http3.H3Error.CapsuleError ("capsule chunk offset out of bounds"))
      let self1 := { self with failure := (_root_.Option.some err_1 : (_root_.Option _root_.http3.H3Error)) }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self1)
    else
      if self.finished then
        let __t_3 ← _root_.Pion.Bytes.length chunk
        if offset < __t_3 then
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.InvalidState ("capsule stream already finished")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self)
        else
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (offset, (_root_.Option.none : (_root_.Option _root_.http3.RawCapsule))) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self)
      else
        let pos := offset
        let emitted := (_root_.Option.none : (_root_.Option _root_.http3.RawCapsule))
        let failed := (_root_.Option.none : (_root_.Option _root_.http3.H3Error))
        let (pos1, emitted1, failed1, self2) ← _root_.http3.CapsuleDecoder.feed_one_loop0 chunk pos emitted failed self
        match failed1 with
        | .some err_3 =>
          let self3 := { self2 with failure := (_root_.Option.some err_3 : (_root_.Option _root_.http3.H3Error)) }
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_3 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self3)
        | .none =>
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (pos1, emitted1) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × (_root_.Option _root_.http3.RawCapsule)) _root_.http3.H3Error)), self2)

/-- `fn:http3::CapsuleDecoder::feed` -/
def CapsuleDecoder.feed (self : _root_.http3.CapsuleDecoder) (chunk : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  let __t := self.failure
  match __t with
  | .some err =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self)
  | .none =>
    let __t_2 ← do
      if self.finished then
        let __t_1 ← _root_.Pion.Bytes.length chunk
        _root_.Aeneas.Std.Result.ok (__t_1 != 0#i32)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    if __t_2 then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err (_root_.http3.H3Error.InvalidState ("capsule stream already finished")) : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self)
    else
      let (__t_4, self1) ← _root_.http3.CapsuleDecoder.take_capsules self chunk
      match __t_4 with
      | .Ok capsules =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok capsules : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self1)
      | .Err err_1 =>
        let self2 := { self1 with failure := (_root_.Option.some err_1 : (_root_.Option _root_.http3.H3Error)) }
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res (_root_.Pion.Array _root_.http3.RawCapsule) _root_.http3.H3Error)), self2)

/-- `fn:http3::CapsuleDecoder::finish` -/
def CapsuleDecoder.finish (self : _root_.http3.CapsuleDecoder) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Unit _root_.http3.H3Error) × _root_.http3.CapsuleDecoder) := do
  let __t := self.failure
  match __t with
  | .some err =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res _root_.Unit _root_.http3.H3Error)), self)
  | .none =>
    if ((self.used != 0#i32) || (self.remaining != 0#u64)) then
      let self1 := { self with failure := (_root_.Option.some _root_.http3.H3Error.Truncated : (_root_.Option _root_.http3.H3Error)) }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.http3.H3Error.Truncated : (_root_.Pion.Res _root_.Unit _root_.http3.H3Error)), self1)
    else
      let self2 := { self with finished := _root_.Bool.true }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.http3.H3Error)), self2)

/-- `fn:http3::accept_control_frame` -/
def accept_control_frame (settings_received : _root_.Bool) (ftype : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Bool _root_.http3.H3Error) := do
  _root_.Aeneas.Std.Result.ok (if (!settings_received) then (if ftype = _root_.http3.frame_settings then (_root_.Pion.Res.Ok _root_.Bool.true : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)) else (_root_.Pion.Res.Err (_root_.http3.H3Error.ProtocolError _root_.http3.h3_missing_settings ("first frame on control stream must be SETTINGS")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error))) else (if ftype = _root_.http3.frame_settings then (_root_.Pion.Res.Err (_root_.http3.H3Error.ProtocolError _root_.http3.h3_frame_unexpected ("duplicate SETTINGS frame")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)) else (if ((((ftype == _root_.http3.frame_data) || (ftype == _root_.http3.frame_headers)) || (ftype == _root_.http3.frame_push_promise)) || (ftype == _root_.http3.frame_max_push_id)) then (_root_.Pion.Res.Err (_root_.http3.H3Error.ProtocolError _root_.http3.h3_frame_unexpected ("unexpected frame on control stream")) : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)) else (_root_.Pion.Res.Ok _root_.Bool.true : (_root_.Pion.Res _root_.Bool _root_.http3.H3Error)))))

/-- `fn:http3::is_forbidden_h2_frame_type` -/
def is_forbidden_h2_frame_type (ftype : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((ftype == 2#u64) || (ftype == 6#u64)) || (ftype == 8#u64)) || (ftype == 9#u64))

/-- `fn:http3::is_reserved_h2_setting_id` -/
def is_reserved_h2_setting_id (id : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((id == 0#u64) || (id == 2#u64)) || (id == 3#u64)) || (id == 4#u64)) || (id == 5#u64))

/-- `fn:http3::field_section_add_size` -/
def field_section_add_size (cur_size : _root_.Aeneas.Std.I32) (name_len : _root_.Aeneas.Std.I32) (val_len : _root_.Aeneas.Std.I32) (max_size : _root_.Aeneas.Std.I32) (cur_count : _root_.Aeneas.Std.I32) (max_count : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error) := do
  if ((((((_root_.Decidable.decide (cur_size < 0#i32)) || (_root_.Decidable.decide (name_len < 0#i32))) || (_root_.Decidable.decide (val_len < 0#i32))) || (_root_.Decidable.decide (max_size < 0#i32))) || (_root_.Decidable.decide (cur_count < 0#i32))) || (_root_.Decidable.decide (max_count < 0#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("negative header accounting bound")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error))
  else
    if cur_count >= max_count then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("max header field count exceeded")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error))
    else
      if ((_root_.Decidable.decide (name_len > (_root_.Pion.I32.sub 2147483647#i32 32#i32))) || (_root_.Decidable.decide (val_len > (_root_.Pion.I32.sub (_root_.Pion.I32.sub 2147483647#i32 32#i32) name_len)))) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("header field size overflow")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error))
      else
        let entry_size := (_root_.Pion.I32.add (_root_.Pion.I32.add name_len val_len) 32#i32)
        if cur_size > (_root_.Pion.I32.sub max_size entry_size) then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.http3.H3Error.LimitExceeded ("max field section size exceeded")) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.Pion.I32.add cur_size entry_size), (_root_.Pion.I32.add cur_count 1#i32)) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.http3.H3Error))

/-- `fn:http3::qpack_static_table` -/
def qpack_static_table :
    _root_.Aeneas.Std.Result (_root_.Pion.ImmArray _root_.http3.StaticEntry) := do
  let entries := (_root_.Pion.Array.ofList [(_root_.http3.StaticEntry.mk ":authority" ""), (_root_.http3.StaticEntry.mk ":path" "/"), (_root_.http3.StaticEntry.mk "age" "0"), (_root_.http3.StaticEntry.mk "content-disposition" ""), (_root_.http3.StaticEntry.mk "content-length" "0"), (_root_.http3.StaticEntry.mk "cookie" ""), (_root_.http3.StaticEntry.mk "date" ""), (_root_.http3.StaticEntry.mk "etag" ""), (_root_.http3.StaticEntry.mk "if-modified-since" ""), (_root_.http3.StaticEntry.mk "if-none-match" ""), (_root_.http3.StaticEntry.mk "last-modified" ""), (_root_.http3.StaticEntry.mk "link" ""), (_root_.http3.StaticEntry.mk "location" ""), (_root_.http3.StaticEntry.mk "referer" ""), (_root_.http3.StaticEntry.mk "set-cookie" ""), (_root_.http3.StaticEntry.mk ":method" "CONNECT"), (_root_.http3.StaticEntry.mk ":method" "DELETE"), (_root_.http3.StaticEntry.mk ":method" "GET"), (_root_.http3.StaticEntry.mk ":method" "HEAD"), (_root_.http3.StaticEntry.mk ":method" "OPTIONS"), (_root_.http3.StaticEntry.mk ":method" "POST"), (_root_.http3.StaticEntry.mk ":method" "PUT"), (_root_.http3.StaticEntry.mk ":scheme" "http"), (_root_.http3.StaticEntry.mk ":scheme" "https"), (_root_.http3.StaticEntry.mk ":status" "103"), (_root_.http3.StaticEntry.mk ":status" "200"), (_root_.http3.StaticEntry.mk ":status" "304"), (_root_.http3.StaticEntry.mk ":status" "404"), (_root_.http3.StaticEntry.mk ":status" "503"), (_root_.http3.StaticEntry.mk "accept" "*/*"), (_root_.http3.StaticEntry.mk "accept" "application/dns-message"), (_root_.http3.StaticEntry.mk "accept-encoding" ("gzip, deflate, br")), (_root_.http3.StaticEntry.mk "accept-ranges" "bytes"), (_root_.http3.StaticEntry.mk "access-control-allow-headers" "cache-control"), (_root_.http3.StaticEntry.mk "access-control-allow-headers" "content-type"), (_root_.http3.StaticEntry.mk "access-control-allow-origin" "*"), (_root_.http3.StaticEntry.mk "cache-control" "max-age=0"), (_root_.http3.StaticEntry.mk "cache-control" "max-age=2592000"), (_root_.http3.StaticEntry.mk "cache-control" "max-age=604800"), (_root_.http3.StaticEntry.mk "cache-control" "no-cache"), (_root_.http3.StaticEntry.mk "cache-control" "no-store"), (_root_.http3.StaticEntry.mk "cache-control" ("public, max-age=31536000")), (_root_.http3.StaticEntry.mk "content-encoding" "br"), (_root_.http3.StaticEntry.mk "content-encoding" "gzip"), (_root_.http3.StaticEntry.mk "content-type" "application/dns-message"), (_root_.http3.StaticEntry.mk "content-type" "application/javascript"), (_root_.http3.StaticEntry.mk "content-type" "application/json"), (_root_.http3.StaticEntry.mk "content-type" "application/x-www-form-urlencoded"), (_root_.http3.StaticEntry.mk "content-type" "image/gif"), (_root_.http3.StaticEntry.mk "content-type" "image/jpeg"), (_root_.http3.StaticEntry.mk "content-type" "image/png"), (_root_.http3.StaticEntry.mk "content-type" "text/css"), (_root_.http3.StaticEntry.mk "content-type" ("text/html; charset=utf-8")), (_root_.http3.StaticEntry.mk "content-type" "text/plain"), (_root_.http3.StaticEntry.mk "content-type" "text/plain;charset=utf-8"), (_root_.http3.StaticEntry.mk "range" "bytes=0-"), (_root_.http3.StaticEntry.mk "strict-transport-security" "max-age=31536000"), (_root_.http3.StaticEntry.mk "strict-transport-security" ("max-age=31536000; includesubdomains")), (_root_.http3.StaticEntry.mk "strict-transport-security" ("max-age=31536000; includesubdomains; preload")), (_root_.http3.StaticEntry.mk "vary" "accept-encoding"), (_root_.http3.StaticEntry.mk "vary" "origin"), (_root_.http3.StaticEntry.mk "x-content-type-options" "nosniff"), (_root_.http3.StaticEntry.mk "x-xss-protection" ("1; mode=block")), (_root_.http3.StaticEntry.mk ":status" "100"), (_root_.http3.StaticEntry.mk ":status" "204"), (_root_.http3.StaticEntry.mk ":status" "206"), (_root_.http3.StaticEntry.mk ":status" "302"), (_root_.http3.StaticEntry.mk ":status" "400"), (_root_.http3.StaticEntry.mk ":status" "403"), (_root_.http3.StaticEntry.mk ":status" "421"), (_root_.http3.StaticEntry.mk ":status" "425"), (_root_.http3.StaticEntry.mk ":status" "500"), (_root_.http3.StaticEntry.mk "accept-language" ""), (_root_.http3.StaticEntry.mk "access-control-allow-credentials" "FALSE"), (_root_.http3.StaticEntry.mk "access-control-allow-credentials" "TRUE"), (_root_.http3.StaticEntry.mk "access-control-allow-headers" "*"), (_root_.http3.StaticEntry.mk "access-control-allow-methods" "get"), (_root_.http3.StaticEntry.mk "access-control-allow-methods" ("get, post, options")), (_root_.http3.StaticEntry.mk "access-control-allow-methods" "options"), (_root_.http3.StaticEntry.mk "access-control-expose-headers" "content-length"), (_root_.http3.StaticEntry.mk "access-control-request-headers" "content-type"), (_root_.http3.StaticEntry.mk "access-control-request-method" "get"), (_root_.http3.StaticEntry.mk "access-control-request-method" "post"), (_root_.http3.StaticEntry.mk "alt-svc" "clear"), (_root_.http3.StaticEntry.mk "authorization" ""), (_root_.http3.StaticEntry.mk "content-security-policy" ("script-src 'none'; object-src 'none'; base-uri 'none'")), (_root_.http3.StaticEntry.mk "early-data" "1"), (_root_.http3.StaticEntry.mk "expect-ct" ""), (_root_.http3.StaticEntry.mk "forwarded" ""), (_root_.http3.StaticEntry.mk "if-range" ""), (_root_.http3.StaticEntry.mk "origin" ""), (_root_.http3.StaticEntry.mk "purpose" "prefetch"), (_root_.http3.StaticEntry.mk "server" ""), (_root_.http3.StaticEntry.mk "timing-allow-origin" "*"), (_root_.http3.StaticEntry.mk "upgrade-insecure-requests" "1"), (_root_.http3.StaticEntry.mk "user-agent" ""), (_root_.http3.StaticEntry.mk "x-forwarded-for" ""), (_root_.http3.StaticEntry.mk "x-frame-options" "deny"), (_root_.http3.StaticEntry.mk "x-frame-options" "sameorigin")] : (_root_.Pion.Array _root_.http3.StaticEntry))
  _root_.Aeneas.Std.Result.ok (_root_.Pion.ImmArray.from_array entries)

/-- `fn:http3::static_index_valid` -/
def static_index_valid (tbl : (_root_.Pion.ImmArray _root_.http3.StaticEntry)) (idx : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if idx >= 0#i32 then
    let __t ← _root_.Pion.ImmArray.length tbl
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (idx < __t))
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:http3::qpack_static_lookup` -/
def qpack_static_lookup (tbl : (_root_.Pion.ImmArray _root_.http3.StaticEntry)) (idx : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.http3.StaticEntry) := do
  let __t ← _root_.http3.static_index_valid tbl idx
  if __t then
    let __t_1 ← _root_.Pion.ImmArray.get tbl idx
    _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_1 : (_root_.Option _root_.http3.StaticEntry))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.http3.StaticEntry))

def bytes_equal_loop0.body (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < n then
    let __t_2 ← _root_.Pion.Bytes.get a i
    let __t_3 ← _root_.Pion.Bytes.get b i
    if __t_2 ≠ __t_3 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def bytes_equal_loop0 (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.http3.bytes_equal_loop0.body n a b i) i

/-- `fn:http3::bytes_equal` -/
def bytes_equal (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length a
  let __t_1 ← _root_.Pion.Bytes.length b
  if n ≠ __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let i := 0#i32
    let __s ← _root_.http3.bytes_equal_loop0 n a b i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

end http3
