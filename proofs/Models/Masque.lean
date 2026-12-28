/- Models of functions of the package `masque`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Masque
import Models.Http3
import Models.Quic
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace masque

/-- Pion struct `masque::IpAddressRange`. -/
structure IpAddressRange where
  start : _root_.Pion.Bytes
  «end» : _root_.Pion.Bytes
  protocol : _root_.Aeneas.Std.I32

/-- Pion struct `masque::AssignedAddress`. -/
structure AssignedAddress where
  id : _root_.Aeneas.Std.U64
  ip : _root_.Pion.Bytes
  «prefix» : _root_.Aeneas.Std.I32

/-- Pion struct `masque::RequestedAddress`. -/
structure RequestedAddress where
  id : _root_.Aeneas.Std.U64
  ip : _root_.Pion.Bytes
  «prefix» : _root_.Aeneas.Std.I32

/-- Pion struct `masque::Datagram`. -/
structure Datagram where
  context : _root_.Aeneas.Std.U64
  payload : _root_.Pion.Bytes

/-- Pion `masque::MasqueError`. -/
abbrev MasqueError := _root_.Pt.masque.MasqueError
@[match_pattern] abbrev MasqueError.Truncated := @_root_.Pt.masque.MasqueError.Truncated
@[match_pattern] abbrev MasqueError.Limit := @_root_.Pt.masque.MasqueError.Limit
@[match_pattern] abbrev MasqueError.Varint := @_root_.Pt.masque.MasqueError.Varint
@[match_pattern] abbrev MasqueError.Datagram := @_root_.Pt.masque.MasqueError.Datagram
@[match_pattern] abbrev MasqueError.Address := @_root_.Pt.masque.MasqueError.Address
@[match_pattern] abbrev MasqueError.Request := @_root_.Pt.masque.MasqueError.Request
@[match_pattern] abbrev MasqueError.Route := @_root_.Pt.masque.MasqueError.Route
@[match_pattern] abbrev MasqueError.Uri := @_root_.Pt.masque.MasqueError.Uri
@[match_pattern] abbrev MasqueError.Closed := @_root_.Pt.masque.MasqueError.Closed
deriving instance _root_.BEq for _root_.Pt.masque.MasqueError
instance : _root_.Pion.Eq MasqueError := { toBEq := _root_.inferInstance }

/-- Pion struct `masque::CapsuleDecoder`. -/
structure CapsuleDecoder where
  inner : _root_.http3.CapsuleDecoder
  failure : (_root_.Option _root_.masque.MasqueError)
  finished : _root_.Bool

/-- Pion enum `masque::Capsule`. -/
inductive Capsule where
  | Datagram (a0 : _root_.masque.Datagram)
  | AddressAssign (a0 : (_root_.Pion.Array _root_.masque.AssignedAddress))
  | AddressRequest (a0 : (_root_.Pion.Array _root_.masque.RequestedAddress))
  | RouteAdvertisement (a0 : (_root_.Pion.Array _root_.masque.IpAddressRange))

/-- `fn:masque::ip_version` -/
def ip_version (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if size = 4#i32 then 4#i32 else (if size = 16#i32 then 6#i32 else 0#i32))

/-- `fn:masque::ip_size` -/
def ip_size (version : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  _root_.Aeneas.Std.Result.ok (if version = 4#i32 then (_root_.Pion.Res.Ok 4#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)) else (if version = 6#i32 then (_root_.Pion.Res.Ok 16#i32 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)) else (_root_.Pion.Res.Err _root_.masque.MasqueError.Address : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))))

def valid_prefix_loop0.body (__t_3 : _root_.Aeneas.Std.I32) («prefix» : _root_.Aeneas.Std.I32) (ip : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t_3 then
    let __t_4 ← _root_.Pion.I32.shr «prefix» 3#i32
    let covered := (if i = __t_4 then (_root_.Pion.I32.band «prefix» 7#i32) else 0#i32)
    let __t_5 ← _root_.Pion.Bytes.get ip i
    let __t_6 ← _root_.Pion.I32.shl 1#i32 (_root_.Pion.I32.sub 8#i32 covered)
    if (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_5) (_root_.Pion.I32.sub __t_6 1#i32)) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def valid_prefix_loop0 (__t_3 : _root_.Aeneas.Std.I32) («prefix» : _root_.Aeneas.Std.I32) (ip : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.masque.valid_prefix_loop0.body __t_3 «prefix» ip i) i

/-- `fn:masque::valid_prefix` -/
def valid_prefix (ip : _root_.Pion.Bytes) («prefix» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let size ← _root_.Pion.Bytes.length ip
  let __t_1 ← _root_.masque.ip_version size
  if (((__t_1 == 0#i32) || (_root_.Decidable.decide («prefix» < 0#i32))) || (_root_.Decidable.decide («prefix» > (_root_.Pion.I32.mul size 8#i32)))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_2 ← _root_.Pion.I32.shr «prefix» 3#i32
    let __t_3 := size
    let i := __t_2
    let __s ← _root_.masque.valid_prefix_loop0 __t_3 «prefix» ip i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:masque::map_quic_error` -/
def map_quic_error (err : _root_.quic.QuicError) :
    _root_.Aeneas.Std.Result _root_.masque.MasqueError := do
  match err with
  | .Truncated =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Truncated
  | .VarintOverflow =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Varint
  | .BufferTooSmall =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Limit
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Varint

/-- `fn:masque::varint_len_u64` -/
def varint_len_u64 (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  let __t ← _root_.quic.varint_len value
  match __t with
  | .Ok width =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok width : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_quic_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))

/-- `fn:masque::address_size` -/
def address_size (id : _root_.Aeneas.Std.U64) (ip : _root_.Pion.Bytes) («prefix» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  let __t ← _root_.masque.varint_len_u64 id
  match __t with
  | .Ok __t_2 =>
    let width := __t_2
    let __t_4 ← _root_.masque.valid_prefix ip «prefix»
    if (!__t_4) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Address : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
    else
      let __t_5 ← _root_.Pion.Bytes.length ip
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add width 2#i32) __t_5) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))

/-- `fn:masque::write_varint_at` -/
def write_varint_at (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) × _root_.Pion.Bytes) := do
  let (__t_1, out1) ← _root_.quic.write_varint out offset value
  match __t_1 with
  | .Ok next =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok next : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out1)
  | .Err err =>
    let __t_3 ← _root_.masque.map_quic_error err
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out1)

def write_bytes_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_1 then
    let __t_2 := (_root_.Pion.I32.add start i)
    let __t_3 ← _root_.Pion.Bytes.get data i
    let out1 ← _root_.Pion.Bytes.set out __t_2 __t_3
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def write_bytes_loop0 (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.masque.write_bytes_loop0.body __t_1 start data i out) (i, out)

/-- `fn:masque::write_bytes` -/
def write_bytes (out : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.Bytes.length data
  let __t_1 := __t
  let i := 0#i32
  let (i1, out1) ← _root_.masque.write_bytes_loop0 __t_1 start data i out
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:masque::write_address` -/
def write_address (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (id : _root_.Aeneas.Std.U64) (ip : _root_.Pion.Bytes) («prefix» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) × _root_.Pion.Bytes) := do
  let (__t_1, out1) ← _root_.masque.write_varint_at out offset id
  match __t_1 with
  | .Ok __t_3 =>
    let start := __t_3
    let length ← _root_.Pion.Bytes.length ip
    let __t_6 := start
    let __t_7 ← _root_.masque.ip_version length
    let out2 ← _root_.Pion.Bytes.set out1 __t_6 (_root_.Pion.I32.to_byte __t_7)
    let out3 ← _root_.masque.write_bytes out2 (_root_.Pion.I32.add start 1#i32) ip
    let __t_10 := (_root_.Pion.I32.add (_root_.Pion.I32.add start 1#i32) length)
    let out4 ← _root_.Pion.Bytes.set out3 __t_10 (_root_.Pion.I32.to_byte «prefix»)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (_root_.Pion.I32.add (_root_.Pion.I32.add start length) 2#i32) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out4)
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out1)

/-- `fn:masque::read_varint_at` -/
def read_varint_at (wire : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) := do
  let __t ← _root_.quic.read_varint wire offset «end»
  match __t with
  | .Ok pair =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok pair : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_quic_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))

def copy_range_loop0.body (__t : _root_.Aeneas.Std.I32) (wire : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t then
    let __t_1 := i
    let __t_2 ← _root_.Pion.Bytes.get wire (_root_.Pion.I32.add start i)
    let out1 ← _root_.Pion.Bytes.set out __t_1 __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def copy_range_loop0 (__t : _root_.Aeneas.Std.I32) (wire : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.masque.copy_range_loop0.body __t wire start i out) (i, out)

/-- `fn:masque::copy_range` -/
def copy_range (wire : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (length : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out := (_root_.Pion.Bytes.new length)
  let __t := length
  let i := 0#i32
  let (i1, out1) ← _root_.masque.copy_range_loop0 __t wire start i out
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:masque::read_address` -/
def read_address (wire : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) := do
  let «end» ← _root_.Pion.Bytes.length wire
  let __t_1 ← _root_.masque.read_varint_at wire offset «end»
  match __t_1 with
  | .Ok __t_3 =>
    let __t_2 := __t_3
    let (id, «at») := __t_2
    if «at» >= «end» then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
    else
      let __t_5 ← _root_.Pion.Bytes.get wire «at»
      let __t_6 ← _root_.masque.ip_size (_root_.Pion.U8.to_int __t_5)
      match __t_6 with
      | .Ok __t_8 =>
        let length := __t_8
        if (_root_.Pion.I32.sub «end» «at») < (_root_.Pion.I32.add length 2#i32) then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Truncated : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
        else
          let ip ← _root_.masque.copy_range wire (_root_.Pion.I32.add «at» 1#i32) length
          let __t_11 ← _root_.Pion.Bytes.get wire (_root_.Pion.I32.add (_root_.Pion.I32.add «at» 1#i32) length)
          let «prefix» := (_root_.Pion.U8.to_int __t_11)
          let __t_12 ← _root_.masque.valid_prefix ip «prefix»
          if (!__t_12) then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Address : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
          else
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (id, ip, «prefix», (_root_.Pion.I32.add (_root_.Pion.I32.add «at» 2#i32) length)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
      | .Err __t_9 =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_9 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))

def compare_ips_loop0.body (__t_5 : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if i < __t_5 then
    let __t_6 ← _root_.Pion.Bytes.get a i
    let __t_7 ← _root_.Pion.Bytes.get b i
    let diff := (_root_.Pion.I32.sub (_root_.Pion.U8.to_int __t_6) (_root_.Pion.U8.to_int __t_7))
    if diff ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl diff))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def compare_ips_loop0 (__t_5 : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.masque.compare_ips_loop0.body __t_5 a b i) i

/-- `fn:masque::compare_ips` -/
def compare_ips (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.length a
  let __t_1 ← _root_.Pion.Bytes.length b
  if __t ≠ __t_1 then
    let __t_2 ← _root_.Pion.Bytes.length a
    let __t_3 ← _root_.Pion.Bytes.length b
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub __t_2 __t_3)
  else
    let __t_4 ← _root_.Pion.Bytes.length a
    let __t_5 := __t_4
    let i := 0#i32
    let __s ← _root_.masque.compare_ips_loop0 __t_5 a b i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:masque::range_size` -/
def range_size (route : _root_.masque.IpAddressRange) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  let size ← _root_.Pion.Bytes.length route.start
  let __t_1 ← _root_.Pion.Bytes.length route.«end»
  let __t_3 ← do
    if size ≠ __t_1 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.masque.ip_version size
      _root_.Aeneas.Std.Result.ok (__t_2 == 0#i32)
  let __t_5 ← do
    if ((__t_3 || (_root_.Decidable.decide (route.protocol < 0#i32))) || (_root_.Decidable.decide (route.protocol > 255#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_4 ← _root_.masque.compare_ips route.start route.«end»
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_4 > 0#i32))
  if __t_5 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Route : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add 2#i32 (_root_.Pion.I32.mul 2#i32 size)) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))

/-- `fn:masque::write_range` -/
def write_range (out : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (route : _root_.masque.IpAddressRange) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  let size ← _root_.Pion.Bytes.length route.start
  let __t_1 := offset
  let __t_2 ← _root_.masque.ip_version size
  let out1 ← _root_.Pion.Bytes.set out __t_1 (_root_.Pion.I32.to_byte __t_2)
  let out2 ← _root_.masque.write_bytes out1 (_root_.Pion.I32.add offset 1#i32) route.start
  let out3 ← _root_.masque.write_bytes out2 (_root_.Pion.I32.add (_root_.Pion.I32.add offset 1#i32) size) route.«end»
  let __t_6 := (_root_.Pion.I32.add (_root_.Pion.I32.add offset 1#i32) (_root_.Pion.I32.mul size 2#i32))
  let out4 ← _root_.Pion.Bytes.set out3 __t_6 (_root_.Pion.I32.to_byte route.protocol)
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.add (_root_.Pion.I32.add offset 2#i32) (_root_.Pion.I32.mul size 2#i32)), out4)

/-- `fn:masque::read_range` -/
def read_range (wire : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.masque.IpAddressRange × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) := do
  let __t ← _root_.Pion.Bytes.get wire offset
  let __t_1 ← _root_.masque.ip_size (_root_.Pion.U8.to_int __t)
  match __t_1 with
  | .Ok __t_3 =>
    let size := __t_3
    let length := (_root_.Pion.I32.add 2#i32 (_root_.Pion.I32.mul 2#i32 size))
    let __t_5 ← _root_.Pion.Bytes.length wire
    if (_root_.Pion.I32.sub __t_5 offset) < length then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Truncated : (_root_.Pion.Res (_root_.masque.IpAddressRange × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
    else
      let start ← _root_.masque.copy_range wire (_root_.Pion.I32.add offset 1#i32) size
      let «end» ← _root_.masque.copy_range wire (_root_.Pion.I32.add (_root_.Pion.I32.add offset 1#i32) size) size
      let __t_8 ← _root_.Pion.Bytes.get wire (_root_.Pion.I32.sub (_root_.Pion.I32.add offset length) 1#i32)
      let protocol := (_root_.Pion.U8.to_int __t_8)
      let __t_9 ← _root_.masque.compare_ips start «end»
      if __t_9 > 0#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Route : (_root_.Pion.Res (_root_.masque.IpAddressRange × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.masque.IpAddressRange.mk start «end» protocol), (_root_.Pion.I32.add offset length)) : (_root_.Pion.Res (_root_.masque.IpAddressRange × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res (_root_.masque.IpAddressRange × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))

/-- `fn:masque::ordered_routes` -/
def ordered_routes (a : _root_.masque.IpAddressRange) (b : _root_.masque.IpAddressRange) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let va ← _root_.Pion.Bytes.length a.start
  let vb ← _root_.Pion.Bytes.length b.start
  if va < vb then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    if va = vb then
      if a.protocol < b.protocol then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        if a.protocol = b.protocol then
          let __t_2 ← _root_.masque.compare_ips a.«end» b.start
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_2 < 0#i32))
        else
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

def valid_route_order_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t_1 then
    let __t_2 ← _root_.Pion.Array.get routes (_root_.Pion.I32.sub i 1#i32)
    let __t_3 ← _root_.Pion.Array.get routes i
    let __t_4 ← _root_.masque.ordered_routes __t_2 __t_3
    if (!__t_4) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def valid_route_order_loop0 (__t_1 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.masque.valid_route_order_loop0.body __t_1 routes i) i

/-- `fn:masque::valid_route_order` -/
def valid_route_order (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.Array.length routes
  let __t_1 := __t
  let i := 1#i32
  let __s ← _root_.masque.valid_route_order_loop0 __t_1 routes i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true

def overlaps_wildcard_loop0.body (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (route : _root_.masque.IpAddressRange) (low : _root_.Aeneas.Std.I32) (high : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if low < high then
    let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub high low) 1#i32
    let mid := (_root_.Pion.I32.add low __t)
    let __t_1 ← _root_.Pion.Array.get routes mid
    let __t_2 ← _root_.masque.compare_ips __t_1.«end» route.start
    if __t_2 < 0#i32 then
      let low1 := (_root_.Pion.I32.add mid 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (low1, high))
    else
      let high1 := mid
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (low, high1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (low, high))

def overlaps_wildcard_loop0 (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (route : _root_.masque.IpAddressRange) (low : _root_.Aeneas.Std.I32) (high : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (low, high) => _root_.masque.overlaps_wildcard_loop0.body routes route low high) (low, high)

/-- `fn:masque::overlaps_wildcard` -/
def overlaps_wildcard (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (first : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (route : _root_.masque.IpAddressRange) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let low := first
  let high := «end»
  let (low1, high1) ← _root_.masque.overlaps_wildcard_loop0 routes route low high
  if low1 < «end» then
    let __t_3 ← _root_.Pion.Array.get routes low1
    let __t_4 ← _root_.masque.compare_ips __t_3.start route.«end»
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_4 <= 0#i32))
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def no_wildcard_overlap_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (i : _root_.Aeneas.Std.I32) (family : _root_.Aeneas.Std.I32) (wildcard_first : _root_.Aeneas.Std.I32) (wildcard_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if i < __t_1 then
    let __t_2 ← _root_.Pion.Array.get routes i
    let width ← _root_.Pion.Bytes.length __t_2.start
    let (family1, wildcard_first1, wildcard_end1) ← do
      if width ≠ family then
        let family2 := width
        let wildcard_first2 := i
        let wildcard_end2 := i
        _root_.Aeneas.Std.Result.ok (family2, wildcard_first2, wildcard_end2)
      else
        _root_.Aeneas.Std.Result.ok (family, wildcard_first, wildcard_end)
    let __t_4 ← _root_.Pion.Array.get routes i
    let __s : (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) ← do
      if __t_4.protocol = 0#i32 then
        let wildcard_end3 := (_root_.Pion.I32.add i 1#i32)
        _root_.Aeneas.Std.Result.ok (.inr wildcard_end3)
      else
        let __t_5 ← _root_.Pion.Array.get routes i
        let __t_6 ← _root_.masque.overlaps_wildcard routes wildcard_first1 wildcard_end1 __t_5
        if __t_6 then
          _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
        else
          _root_.Aeneas.Std.Result.ok (.inr wildcard_end1)
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
    | .inr wildcard_end4 =>
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, family1, wildcard_first1, wildcard_end4))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, family, wildcard_first, wildcard_end)))

def no_wildcard_overlap_loop0 (__t_1 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (i : _root_.Aeneas.Std.I32) (family : _root_.Aeneas.Std.I32) (wildcard_first : _root_.Aeneas.Std.I32) (wildcard_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, family, wildcard_first, wildcard_end) => _root_.masque.no_wildcard_overlap_loop0.body __t_1 routes i family wildcard_first wildcard_end) (i, family, wildcard_first, wildcard_end)

/-- `fn:masque::no_wildcard_overlap` -/
def no_wildcard_overlap (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let wildcard_first := 0#i32
  let wildcard_end := 0#i32
  let family := 0#i32
  let __t ← _root_.Pion.Array.length routes
  let __t_1 := __t
  let i := 0#i32
  let __s ← _root_.masque.no_wildcard_overlap_loop0 __t_1 routes i family wildcard_first wildcard_end
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (i1, family1, wildcard_first1, wildcard_end1) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:masque::add_size` -/
def add_size (current : _root_.Aeneas.Std.I32) (extra : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  _root_.Aeneas.Std.Result.ok (if current > (_root_.Pion.I32.sub 2147483647#i32 extra) then (_root_.Pion.Res.Err _root_.masque.MasqueError.Limit : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)) else (_root_.Pion.Res.Ok (_root_.Pion.I32.add current extra) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)))

/-- `fn:masque::valid_ip_datagram` -/
def valid_ip_datagram (context : _root_.Aeneas.Std.U64) (payload : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if context ≠ 0#u64 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    let __t ← _root_.Pion.Bytes.length payload
    let size := (_root_.Pion.I32.sub __t start)
    if size = 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_1 ← _root_.Pion.Bytes.get payload start
      let version ← _root_.Pion.I32.shr (_root_.Pion.U8.to_int __t_1) 4#i32
      _root_.Aeneas.Std.Result.ok (((version == 4#i32) && (_root_.Decidable.decide (size >= 20#i32))) || ((version == 6#i32) && (_root_.Decidable.decide (size >= 40#i32))))

/-- `fn:masque::datagram_wire_size` -/
def datagram_wire_size (datagram : _root_.masque.Datagram) (check_ip : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) := do
  let __t ← _root_.masque.varint_len_u64 datagram.context
  match __t with
  | .Ok __t_2 =>
    let width := __t_2
    let plen ← _root_.Pion.Bytes.length datagram.payload
    let __s : (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) _root_.Unit) ← do
      if check_ip then
        let __t_5 ← _root_.masque.valid_ip_datagram datagram.context datagram.payload 0#i32
        if (!__t_5) then
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Datagram : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr ())
      else
        if ((datagram.context == 0#u64) && (_root_.Decidable.decide (plen > 65527#i32))) then
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Datagram : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr ())
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr () =>
      if plen > (_root_.Pion.I32.sub 2147483647#i32 width) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Limit : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I32.add width plen) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError))

def capsule_body_size_loop0.body (__t_5 : _root_.Aeneas.Std.I32) (addresses : (_root_.Pion.Array _root_.masque.AssignedAddress)) (__i : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if __i < __t_5 then
    let entry ← _root_.Pion.Array.get addresses __i
    let __t_6 ← _root_.masque.address_size entry.id entry.ip entry.«prefix»
    match __t_6 with
    | .Ok __t_8 =>
      let __t_7 := __t_8
      let __t_10 ← _root_.masque.add_size size __t_7
      match __t_10 with
      | .Ok __t_12 =>
        let __t_11 := __t_12
        let size1 := __t_11
        let __i1 := (_root_.Pion.I32.add __i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, size1))
      | .Err __t_13 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_13 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
    | .Err __t_9 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_9 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, size)))

def capsule_body_size_loop0 (__t_5 : _root_.Aeneas.Std.I32) (addresses : (_root_.Pion.Array _root_.masque.AssignedAddress)) (__i : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i, size) => _root_.masque.capsule_body_size_loop0.body __t_5 addresses __i size) (__i, size)

def capsule_body_size_loop1.body (__t_15 : _root_.Aeneas.Std.I32) (addresses_1 : (_root_.Pion.Array _root_.masque.RequestedAddress)) (__i_1 : _root_.Aeneas.Std.I32) (seen : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool)) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × _root_.Aeneas.Std.I32))) := do
  if __i_1 < __t_15 then
    let entry_1 ← _root_.Pion.Array.get addresses_1 __i_1
    if ((entry_1.id == 0#u64) || (_root_.Pion.Map.contains seen entry_1.id)) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Request : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
    else
      let seen1 := (_root_.Pion.Map.set seen entry_1.id _root_.Bool.true)
      let __t_16 ← _root_.masque.address_size entry_1.id entry_1.ip entry_1.«prefix»
      match __t_16 with
      | .Ok __t_18 =>
        let __t_17 := __t_18
        let __t_20 ← _root_.masque.add_size size __t_17
        match __t_20 with
        | .Ok __t_22 =>
          let __t_21 := __t_22
          let size1 := __t_21
          let __i_11 := (_root_.Pion.I32.add __i_1 1#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i_11, seen1, size1))
        | .Err __t_23 =>
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_23 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
      | .Err __t_19 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_19 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i_1, seen, size)))

def capsule_body_size_loop1 (__t_15 : _root_.Aeneas.Std.I32) (addresses_1 : (_root_.Pion.Array _root_.masque.RequestedAddress)) (__i_1 : _root_.Aeneas.Std.I32) (seen : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool)) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i_1, seen, size) => _root_.masque.capsule_body_size_loop1.body __t_15 addresses_1 __i_1 seen size) (__i_1, seen, size)

def capsule_body_size_loop2.body (__t_24 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (__i_2 : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if __i_2 < __t_24 then
    let route ← _root_.Pion.Array.get routes __i_2
    let __t_25 ← _root_.masque.range_size route
    match __t_25 with
    | .Ok __t_27 =>
      let __t_26 := __t_27
      let __t_29 ← _root_.masque.add_size size __t_26
      match __t_29 with
      | .Ok __t_31 =>
        let __t_30 := __t_31
        let size1 := __t_30
        let __i_21 := (_root_.Pion.I32.add __i_2 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i_21, size1))
      | .Err __t_32 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_32 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
    | .Err __t_28 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_28 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i_2, size)))

def capsule_body_size_loop2 (__t_24 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (__i_2 : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i_2, size) => _root_.masque.capsule_body_size_loop2.body __t_24 routes __i_2 size) (__i_2, size)

/-- `fn:masque::capsule_body_size` -/
def capsule_body_size (capsule : _root_.masque.Capsule) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) := do
  let size := 0#i32
  match capsule with
  | .Datagram data =>
    let __t_1 ← _root_.masque.datagram_wire_size data _root_.Bool.true
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (0#i32, __t_2) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .AddressAssign addresses =>
    let __i := 0#i32
    let __t_5 ← _root_.Pion.Array.length addresses
    let __s ← _root_.masque.capsule_body_size_loop0 __t_5 addresses __i size
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (__i1, size1) =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (1#i32, size1) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .AddressRequest addresses_1 =>
    let __t_14 ← _root_.Pion.Array.length addresses_1
    if __t_14 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Request : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
    else
      let seen := (_root_.Pion.Map.new : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool))
      let __i_1 := 0#i32
      let __t_15 ← _root_.Pion.Array.length addresses_1
      let __s1 ← _root_.masque.capsule_body_size_loop1 __t_15 addresses_1 __i_1 seen size
      match __s1 with
      | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
      | .inr (__i_11, seen1, size2) =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (2#i32, size2) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .RouteAdvertisement routes =>
    let __i_2 := 0#i32
    let __t_24 ← _root_.Pion.Array.length routes
    let __s2 ← _root_.masque.capsule_body_size_loop2 __t_24 routes __i_2 size
    match __s2 with
    | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
    | .inr (__i_21, size3) =>
      let __t_33 ← _root_.masque.valid_route_order routes
      let __t_35 ← do
        if (!__t_33) then
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        else
          let __t_34 ← _root_.masque.no_wildcard_overlap routes
          _root_.Aeneas.Std.Result.ok (!__t_34)
      if __t_35 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Route : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (3#i32, size3) : (_root_.Pion.Res (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))

/-- `fn:masque::write_datagram` -/
def write_datagram (out : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (datagram : _root_.masque.Datagram) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) × _root_.Pion.Bytes) := do
  let (__t_1, out1) ← _root_.masque.write_varint_at out start datagram.context
  match __t_1 with
  | .Ok __t_3 =>
    let next := __t_3
    let out2 ← _root_.masque.write_bytes out1 next datagram.payload
    let __t_6 ← _root_.Pion.Bytes.length datagram.payload
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok (_root_.Pion.I32.add next __t_6) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out2)
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), out1)

/-- `fn:masque::int_as_u64` -/
def int_as_u64 (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 value))

/-- `fn:masque::map_h3_error` -/
def map_h3_error (err : _root_.http3.H3Error) :
    _root_.Aeneas.Std.Result _root_.masque.MasqueError := do
  match err with
  | .LimitExceeded _ =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Limit
  | .Truncated =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Truncated
  | .InvalidState _ =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Closed
  | .InvalidStreamId =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Datagram
  | .CapsuleError _ =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Varint
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.masque.MasqueError.Datagram

def encode_capsule_loop0.body (__t_9 : _root_.Aeneas.Std.I32) (addresses : (_root_.Pion.Array _root_.masque.AssignedAddress)) (__i : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if __i < __t_9 then
    let entry ← _root_.Pion.Array.get addresses __i
    let (__t_11, body1) ← _root_.masque.write_address body «at» entry.id entry.ip entry.«prefix»
    match __t_11 with
    | .Ok __t_13 =>
      let __t_12 := __t_13
      let at1 := __t_12
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, body1, at1))
    | .Err __t_14 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_14 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, body, «at»)))

def encode_capsule_loop0 (__t_9 : _root_.Aeneas.Std.I32) (addresses : (_root_.Pion.Array _root_.masque.AssignedAddress)) (__i : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i, body, «at») => _root_.masque.encode_capsule_loop0.body __t_9 addresses __i body «at») (__i, body, «at»)

def encode_capsule_loop1.body (__t_15 : _root_.Aeneas.Std.I32) (addresses_1 : (_root_.Pion.Array _root_.masque.RequestedAddress)) (__i_1 : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if __i_1 < __t_15 then
    let entry_1 ← _root_.Pion.Array.get addresses_1 __i_1
    let (__t_17, body1) ← _root_.masque.write_address body «at» entry_1.id entry_1.ip entry_1.«prefix»
    match __t_17 with
    | .Ok __t_19 =>
      let __t_18 := __t_19
      let at1 := __t_18
      let __i_11 := (_root_.Pion.I32.add __i_1 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i_11, body1, at1))
    | .Err __t_20 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_20 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i_1, body, «at»)))

def encode_capsule_loop1 (__t_15 : _root_.Aeneas.Std.I32) (addresses_1 : (_root_.Pion.Array _root_.masque.RequestedAddress)) (__i_1 : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (__i_1, body, «at») => _root_.masque.encode_capsule_loop1.body __t_15 addresses_1 __i_1 body «at») (__i_1, body, «at»)

def encode_capsule_loop2.body (__t_21 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (__i_2 : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) := do
  if __i_2 < __t_21 then
    let route ← _root_.Pion.Array.get routes __i_2
    let (at1, body1) ← _root_.masque.write_range body «at» route
    let __i_21 := (_root_.Pion.I32.add __i_2 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i_21, body1, at1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i_2, body, «at»))

def encode_capsule_loop2 (__t_21 : _root_.Aeneas.Std.I32) (routes : (_root_.Pion.Array _root_.masque.IpAddressRange)) (__i_2 : _root_.Aeneas.Std.I32) (body : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (__i_2, body, «at») => _root_.masque.encode_capsule_loop2.body __t_21 routes __i_2 body «at») (__i_2, body, «at»)

/-- `fn:masque::encode_capsule` -/
def encode_capsule (capsule : _root_.masque.Capsule) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.capsule_body_size capsule
  match __t with
  | .Ok __t_2 =>
    let __t_1 := __t_2
    let (kind, size) := __t_1
    let body := (_root_.Pion.Bytes.new size)
    let «at» := 0#i32
    let __s : (_root_.Sum (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32)) ← do
      match capsule with
      | .Datagram datagram =>
        let (__t_5, body1) ← _root_.masque.write_datagram body 0#i32 datagram
        match __t_5 with
        | .Ok __t_7 =>
          _root_.Aeneas.Std.Result.ok (.inr (body1, «at»))
        | .Err __t_8 =>
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError)))
      | .AddressAssign addresses =>
        let __i := 0#i32
        let __t_9 ← _root_.Pion.Array.length addresses
        let __s1 ← _root_.masque.encode_capsule_loop0 __t_9 addresses __i body «at»
        match __s1 with
        | .inl __r => _root_.Aeneas.Std.Result.ok (.inl __r)
        | .inr (__i1, body2, at1) =>
          _root_.Aeneas.Std.Result.ok (.inr (body2, at1))
      | .AddressRequest addresses_1 =>
        let __i_1 := 0#i32
        let __t_15 ← _root_.Pion.Array.length addresses_1
        let __s2 ← _root_.masque.encode_capsule_loop1 __t_15 addresses_1 __i_1 body «at»
        match __s2 with
        | .inl __r1 => _root_.Aeneas.Std.Result.ok (.inl __r1)
        | .inr (__i_11, body3, at2) =>
          _root_.Aeneas.Std.Result.ok (.inr (body3, at2))
      | .RouteAdvertisement routes =>
        let __i_2 := 0#i32
        let __t_21 ← _root_.Pion.Array.length routes
        let (__i_21, body4, at3) ← _root_.masque.encode_capsule_loop2 __t_21 routes __i_2 body «at»
        _root_.Aeneas.Std.Result.ok (.inr (body4, at3))
    match __s with
    | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
    | .inr (body5, at4) =>
      let __t_24 ← _root_.masque.int_as_u64 kind
      let __t_25 ← _root_.http3.encode_capsule __t_24 body5
      match __t_25 with
      | .Ok wire =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok wire : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
      | .Err err =>
        let __t_27 ← _root_.masque.map_h3_error err
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_27 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))

def decode_assignments_loop0.body (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (values : (_root_.Pion.Array _root_.masque.AssignedAddress)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.AssignedAddress)) (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.AssignedAddress)))) := do
  let __t ← _root_.Pion.Bytes.length wire
  if «at» < __t then
    let __t_1 ← _root_.masque.read_address wire «at»
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      let (id, ip, «prefix», next) := __t_2
      let values1 := (_root_.Pion.Array.push values (_root_.masque.AssignedAddress.mk id ip «prefix»))
      let at1 := next
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (at1, values1))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr («at», values)))

def decode_assignments_loop0 (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (values : (_root_.Pion.Array _root_.masque.AssignedAddress)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.AssignedAddress))) :=
  _root_.Aeneas.Std.loop (fun («at», values) => _root_.masque.decode_assignments_loop0.body wire «at» values) («at», values)

/-- `fn:masque::decode_assignments` -/
def decode_assignments (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) := do
  let values := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.masque.AssignedAddress))
  let «at» := 0#i32
  let __s ← _root_.masque.decode_assignments_loop0 wire «at» values
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (at1, values1) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.Capsule.AddressAssign values1) : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))

def decode_requests_loop0.body (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (seen : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool)) (values : (_root_.Pion.Array _root_.masque.RequestedAddress)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × (_root_.Pion.Array _root_.masque.RequestedAddress)) (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × (_root_.Pion.Array _root_.masque.RequestedAddress)))) := do
  let __t_1 ← _root_.Pion.Bytes.length wire
  if «at» < __t_1 then
    let __t_2 ← _root_.masque.read_address wire «at»
    match __t_2 with
    | .Ok __t_4 =>
      let __t_3 := __t_4
      let (id, ip, «prefix», next) := __t_3
      if ((id == 0#u64) || (_root_.Pion.Map.contains seen id)) then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Request : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))))
      else
        let seen1 := (_root_.Pion.Map.set seen id _root_.Bool.true)
        let values1 := (_root_.Pion.Array.push values (_root_.masque.RequestedAddress.mk id ip «prefix»))
        let at1 := next
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (at1, seen1, values1))
    | .Err __t_5 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_5 : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr («at», seen, values)))

def decode_requests_loop0 (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (seen : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool)) (values : (_root_.Pion.Array _root_.masque.RequestedAddress)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool) × (_root_.Pion.Array _root_.masque.RequestedAddress))) :=
  _root_.Aeneas.Std.loop (fun («at», seen, values) => _root_.masque.decode_requests_loop0.body wire «at» seen values) («at», seen, values)

/-- `fn:masque::decode_requests` -/
def decode_requests (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) := do
  let __t ← _root_.Pion.Bytes.length wire
  if __t = 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Request : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))
  else
    let values := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.masque.RequestedAddress))
    let seen := (_root_.Pion.Map.new : (_root_.Pion.Map _root_.Aeneas.Std.U64 _root_.Bool))
    let «at» := 0#i32
    let __s ← _root_.masque.decode_requests_loop0 wire «at» seen values
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (at1, seen1, values1) =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.Capsule.AddressRequest values1) : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))

def decode_routes_loop0.body (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (values : (_root_.Pion.Array _root_.masque.IpAddressRange)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.IpAddressRange)) (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.IpAddressRange)))) := do
  let __t ← _root_.Pion.Bytes.length wire
  if «at» < __t then
    let __t_1 ← _root_.masque.read_range wire «at»
    match __t_1 with
    | .Ok __t_3 =>
      let __t_2 := __t_3
      let (range, next) := __t_2
      let values1 := (_root_.Pion.Array.push values range)
      let at1 := next
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (at1, values1))
    | .Err __t_4 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr («at», values)))

def decode_routes_loop0 (wire : _root_.Pion.Bytes) («at» : _root_.Aeneas.Std.I32) (values : (_root_.Pion.Array _root_.masque.IpAddressRange)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.masque.IpAddressRange))) :=
  _root_.Aeneas.Std.loop (fun («at», values) => _root_.masque.decode_routes_loop0.body wire «at» values) («at», values)

/-- `fn:masque::decode_routes` -/
def decode_routes (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) := do
  let values := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.masque.IpAddressRange))
  let «at» := 0#i32
  let __s ← _root_.masque.decode_routes_loop0 wire «at» values
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (at1, values1) =>
    let __t_5 ← _root_.masque.valid_route_order values1
    let __t_7 ← do
      if (!__t_5) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_6 ← _root_.masque.no_wildcard_overlap values1
        _root_.Aeneas.Std.Result.ok (!__t_6)
    if __t_7 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Route : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.Capsule.RouteAdvertisement values1) : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))

/-- `fn:masque::read_datagram_with` -/
def read_datagram_with (wire : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (check_ip : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError) := do
  let wlen ← _root_.Pion.Bytes.length wire
  let __t_1 ← _root_.masque.read_varint_at wire start wlen
  match __t_1 with
  | .Ok __t_3 =>
    let __t_2 := __t_3
    let (context, «at») := __t_2
    let plen := (_root_.Pion.I32.sub wlen «at»)
    let __s : (_root_.Sum (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError) _root_.Unit) ← do
      if check_ip then
        let __t_5 ← _root_.masque.valid_ip_datagram context wire «at»
        if (!__t_5) then
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Datagram : (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr ())
      else
        if ((context == 0#u64) && (_root_.Decidable.decide (plen > 65527#i32))) then
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.masque.MasqueError.Datagram : (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError)))
        else
          _root_.Aeneas.Std.Result.ok (.inr ())
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr () =>
      let __t_6 ← _root_.masque.copy_range wire «at» plen
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.Datagram.mk context __t_6) : (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError))
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError))

/-- `fn:masque::decode_ip_datagram` -/
def decode_ip_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError) := do
  let __t ← _root_.masque.read_datagram_with wire 0#i32 _root_.Bool.true
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::decode_body` -/
def decode_body (kind : _root_.Aeneas.Std.U64) (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError) := do
  if kind = 0#u64 then
    let __t ← _root_.masque.decode_ip_datagram wire
    match __t with
    | .Ok __t_2 =>
      let __t_1 := __t_2
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.Capsule.Datagram __t_1) : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))
    | .Err __t_3 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.masque.Capsule _root_.masque.MasqueError))
  else
    if kind = 1#u64 then
      let __t_4 ← _root_.masque.decode_assignments wire
      _root_.Aeneas.Std.Result.ok __t_4
    else
      if kind = 2#u64 then
        let __t_5 ← _root_.masque.decode_requests wire
        _root_.Aeneas.Std.Result.ok __t_5
      else
        let __t_6 ← _root_.masque.decode_routes wire
        _root_.Aeneas.Std.Result.ok __t_6

/-- `fn:masque::CapsuleDecoder::new` -/
def CapsuleDecoder.new (limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.CapsuleDecoder _root_.masque.MasqueError) := do
  let __t ← _root_.http3.CapsuleDecoder.with_policy limit (_root_.Option.some 3#u64 : (_root_.Option _root_.Aeneas.Std.U64)) _root_.Bool.true
  match __t with
  | .Ok decoder =>
    let inner := decoder
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.masque.CapsuleDecoder.mk inner (_root_.Option.none : (_root_.Option _root_.masque.MasqueError)) _root_.Bool.false) : (_root_.Pion.Res _root_.masque.CapsuleDecoder _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_h3_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.masque.CapsuleDecoder _root_.masque.MasqueError))

/-- `fn:masque::CapsuleDecoder::feed_step` -/
def CapsuleDecoder.feed_step (self : _root_.masque.CapsuleDecoder) (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.Array _root_.masque.Capsule)) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder × (_root_.Pion.Array _root_.masque.Capsule)) := do
  let (__t_1, __t) ← _root_.http3.CapsuleDecoder.feed_one self.inner chunk pos
  let self1 := { self with inner := __t }
  match __t_1 with
  | .Ok (next_pos, maybe_raw) =>
    match maybe_raw with
    | .some raw =>
      let __t_4 ← _root_.masque.decode_body raw.kind raw.payload
      match __t_4 with
      | .Ok cap =>
        let out1 := (_root_.Pion.Array.push out cap)
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok next_pos : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), self1, out1)
      | .Err err =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), self1, out)
    | .none =>
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok next_pos : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), self1, out)
  | .Err h3_err =>
    let __t_6 ← _root_.masque.map_h3_error h3_err
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.masque.MasqueError)), self1, out)

def CapsuleDecoder.take_capsules_loop0.body (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (failed : (_root_.Option _root_.masque.MasqueError)) (self : _root_.masque.CapsuleDecoder) (out : (_root_.Pion.Array _root_.masque.Capsule)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Option _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder × (_root_.Pion.Array _root_.masque.Capsule)) (_root_.Aeneas.Std.I32 × (_root_.Option _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder × (_root_.Pion.Array _root_.masque.Capsule))) := do
  let __t ← _root_.Pion.Bytes.length chunk
  if pos < __t then
    match failed with
    | .none =>
      let (__t_3, self1, out1) ← _root_.masque.CapsuleDecoder.feed_step self chunk pos out
      match __t_3 with
      | .Ok next_pos =>
        let pos1 := next_pos
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, failed, self1, out1))
      | .Err err =>
        let failed1 := (_root_.Option.some err : (_root_.Option _root_.masque.MasqueError))
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos, failed1, self1, out1))
    | _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, failed, self, out))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, failed, self, out))

def CapsuleDecoder.take_capsules_loop0 (chunk : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (failed : (_root_.Option _root_.masque.MasqueError)) (self : _root_.masque.CapsuleDecoder) (out : (_root_.Pion.Array _root_.masque.Capsule)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Option _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder × (_root_.Pion.Array _root_.masque.Capsule)) :=
  _root_.Aeneas.Std.loop (fun (pos, failed, self, out) => _root_.masque.CapsuleDecoder.take_capsules_loop0.body chunk pos failed self out) (pos, failed, self, out)

/-- `fn:masque::CapsuleDecoder::take_capsules` -/
def CapsuleDecoder.take_capsules (self : _root_.masque.CapsuleDecoder) (chunk : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder) := do
  let out := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.masque.Capsule))
  let pos := 0#i32
  let failed := (_root_.Option.none : (_root_.Option _root_.masque.MasqueError))
  let (pos1, failed1, self1, out1) ← _root_.masque.CapsuleDecoder.take_capsules_loop0 chunk pos failed self out
  match failed1 with
  | .some err_1 =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self1)
  | .none =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok out1 : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self1)

/-- `fn:masque::CapsuleDecoder::feed` -/
def CapsuleDecoder.feed (self : _root_.masque.CapsuleDecoder) (chunk : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder) := do
  let __t := self.failure
  match __t with
  | .some err =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self)
  | .none =>
    let __t_2 ← do
      if self.finished then
        let __t_1 ← _root_.Pion.Bytes.length chunk
        _root_.Aeneas.Std.Result.ok (__t_1 != 0#i32)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    if __t_2 then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.masque.MasqueError.Closed : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self)
    else
      let (__t_4, self1) ← _root_.masque.CapsuleDecoder.take_capsules self chunk
      match __t_4 with
      | .Ok out =>
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok out : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self1)
      | .Err err_1 =>
        let self2 := { self1 with failure := (_root_.Option.some err_1 : (_root_.Option _root_.masque.MasqueError)) }
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res (_root_.Pion.Array _root_.masque.Capsule) _root_.masque.MasqueError)), self2)

/-- `fn:masque::CapsuleDecoder::finish` -/
def CapsuleDecoder.finish (self : _root_.masque.CapsuleDecoder) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Unit _root_.masque.MasqueError) × _root_.masque.CapsuleDecoder) := do
  let __t := self.failure
  match __t with
  | .some err =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err : (_root_.Pion.Res _root_.Unit _root_.masque.MasqueError)), self)
  | .none =>
    let (__t_2, __t_1) ← _root_.http3.CapsuleDecoder.finish self.inner
    let self1 := { self with inner := __t_1 }
    match __t_2 with
    | .Ok _ =>
      let self2 := { self1 with finished := _root_.Bool.true }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.masque.MasqueError)), self2)
    | .Err h3_err =>
      let err_1 ← _root_.masque.map_h3_error h3_err
      let self3 := { self1 with failure := (_root_.Option.some err_1 : (_root_.Option _root_.masque.MasqueError)) }
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err err_1 : (_root_.Pion.Res _root_.Unit _root_.masque.MasqueError)), self3)

/-- `fn:masque::encode_varint` -/
def encode_varint (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.quic.encode_varint value
  match __t with
  | .Ok wire =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok wire : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_quic_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))

/-- `fn:masque::decode_varint` -/
def decode_varint (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError) := do
  let __t ← _root_.quic.decode_varint wire
  match __t with
  | .Ok pair =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok pair : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_quic_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.masque.MasqueError))

/-- `fn:masque::encode_datagram_with` -/
def encode_datagram_with (datagram : _root_.masque.Datagram) (check_ip : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.datagram_wire_size datagram check_ip
  match __t with
  | .Ok __t_2 =>
    let size := __t_2
    let out := (_root_.Pion.Bytes.new size)
    let (__t_5, out1) ← _root_.masque.write_datagram out 0#i32 datagram
    match __t_5 with
    | .Ok __t_7 =>
      let __u := __t_7
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))

/-- `fn:masque::encode_ip_datagram` -/
def encode_ip_datagram (datagram : _root_.masque.Datagram) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.encode_datagram_with datagram _root_.Bool.true
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::encode_udp_datagram` -/
def encode_udp_datagram (datagram : _root_.masque.Datagram) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.encode_datagram_with datagram _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::decode_udp_datagram` -/
def decode_udp_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.masque.Datagram _root_.masque.MasqueError) := do
  let __t ← _root_.masque.read_datagram_with wire 0#i32 _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::wrap_http3_datagram` -/
def wrap_http3_datagram (quarter_stream_id : _root_.Aeneas.Std.U64) (datagram : _root_.masque.Datagram) (check_ip : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  if quarter_stream_id > _root_.http3.quarter_stream_id_max then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.masque.MasqueError.Datagram : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
  else
    let __t ← _root_.masque.encode_datagram_with datagram check_ip
    match __t with
    | .Ok __t_2 =>
      let inner := __t_2
      let __t_4 ← _root_.http3.encode_quarter_datagram quarter_stream_id inner
      match __t_4 with
      | .Ok wire =>
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok wire : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
      | .Err err =>
        let __t_6 ← _root_.masque.map_h3_error err
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))
    | .Err __t_3 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError))

/-- `fn:masque::unwrap_http3_datagram` -/
def unwrap_http3_datagram (wire : _root_.Pion.Bytes) (check_ip : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError) := do
  let __t ← _root_.http3.decode_quarter_datagram wire
  match __t with
  | .Ok pair =>
    let __t_1 := pair
    let (quarter_stream_id, inner) := __t_1
    let __t_3 ← _root_.masque.read_datagram_with inner 0#i32 check_ip
    match __t_3 with
    | .Ok __t_5 =>
      let __t_4 := __t_5
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (quarter_stream_id, __t_4) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError))
    | .Err __t_6 =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_6 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError))
  | .Err err =>
    let __t_2 ← _root_.masque.map_h3_error err
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_2 : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError))

/-- `fn:masque::encode_http3_datagram` -/
def encode_http3_datagram (quarter_stream_id : _root_.Aeneas.Std.U64) (datagram : _root_.masque.Datagram) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.wrap_http3_datagram quarter_stream_id datagram _root_.Bool.true
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::decode_http3_datagram` -/
def decode_http3_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError) := do
  let __t ← _root_.masque.unwrap_http3_datagram wire _root_.Bool.true
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::encode_http3_udp_datagram` -/
def encode_http3_udp_datagram (quarter_stream_id : _root_.Aeneas.Std.U64) (datagram : _root_.masque.Datagram) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.masque.MasqueError) := do
  let __t ← _root_.masque.wrap_http3_datagram quarter_stream_id datagram _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::decode_http3_udp_datagram` -/
def decode_http3_udp_datagram (wire : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.masque.Datagram) _root_.masque.MasqueError) := do
  let __t ← _root_.masque.unwrap_http3_datagram wire _root_.Bool.false
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:masque::digit` -/
def digit (octet : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (octet >= 48#i32)) && (_root_.Decidable.decide (octet <= 57#i32)))

/-- `fn:masque::unreserved` -/
def unreserved (octet : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.masque.digit octet
  _root_.Aeneas.Std.Result.ok ((((((__t || ((_root_.Decidable.decide (octet >= 65#i32)) && (_root_.Decidable.decide (octet <= 90#i32)))) || ((_root_.Decidable.decide (octet >= 97#i32)) && (_root_.Decidable.decide (octet <= 122#i32)))) || (octet == 45#i32)) || (octet == 46#i32)) || (octet == 95#i32)) || (octet == 126#i32))

/-- `fn:masque::sub_delimiter` -/
def sub_delimiter (octet : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((((octet == 33#i32) || (octet == 36#i32)) || (octet == 38#i32)) || (octet == 39#i32)) || (octet == 40#i32)) || (octet == 41#i32)) || (octet == 42#i32)) || (octet == 43#i32)) || (octet == 44#i32)) || (octet == 59#i32)) || (octet == 61#i32))

/-- `fn:masque::hex_upper` -/
def hex_upper (digit1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte (if digit1 < 10#i32 then (_root_.Pion.I32.add digit1 48#i32) else (_root_.Pion.I32.add digit1 55#i32)))

def valid_ipproto_loop0.body (__t_3 : _root_.Aeneas.Std.I32) (ipproto : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if i < __t_3 then
    let __t_4 ← _root_.Pion.Bytes.get ipproto i
    let octet := (_root_.Pion.U8.to_int __t_4)
    let __t_5 ← _root_.masque.digit octet
    if (!__t_5) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let value1 := (_root_.Pion.I32.sub (_root_.Pion.I32.add (_root_.Pion.I32.mul value 10#i32) octet) 48#i32)
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, value1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, value)))

def valid_ipproto_loop0 (__t_3 : _root_.Aeneas.Std.I32) (ipproto : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, value) => _root_.masque.valid_ipproto_loop0.body __t_3 ipproto i value) (i, value)

/-- `fn:masque::valid_ipproto` -/
def valid_ipproto (ipproto : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let length ← _root_.Pion.Bytes.length ipproto
  let __t_2 ← do
    if length = 1#i32 then
      let __t_1 ← _root_.Pion.Bytes.get ipproto 0#i32
      _root_.Aeneas.Std.Result.ok (__t_1 == 42#u8)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_2 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    if ((length == 0#i32) || (_root_.Decidable.decide (length > 3#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let value := 0#i32
      let __t_3 := length
      let i := 0#i32
      let __s ← _root_.masque.valid_ipproto_loop0 __t_3 ipproto i value
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (i1, value1) =>
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (value1 <= 255#i32))

def all_digits_or_dots_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (raw : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t_1 then
    let __t_2 ← _root_.Pion.Bytes.get raw i
    let octet := (_root_.Pion.U8.to_int __t_2)
    let __t_3 ← _root_.masque.digit octet
    if ((!__t_3) && (octet != 46#i32)) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def all_digits_or_dots_loop0 (__t_1 : _root_.Aeneas.Std.I32) (raw : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.masque.all_digits_or_dots_loop0.body __t_1 raw i) i

/-- `fn:masque::all_digits_or_dots` -/
def all_digits_or_dots (raw : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length raw
  if n = 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_1 := n
    let i := 0#i32
    let __s ← _root_.masque.all_digits_or_dots_loop0 __t_1 raw i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

end masque
