/- Models of functions of the package `netstack`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Netstack
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace netstack

/-- Pion `netstack::IpAddress`. -/
abbrev IpAddress := _root_.Pt.netstack.IpAddress
@[match_pattern] abbrev IpAddress.V4 := @_root_.Pt.netstack.IpAddress.V4
@[match_pattern] abbrev IpAddress.V6 := @_root_.Pt.netstack.IpAddress.V6

/-- Pion `netstack::Endpoint`. -/
abbrev Endpoint := _root_.Pt.netstack.Endpoint
@[match_pattern] abbrev Endpoint.mk := @_root_.Pt.netstack.Endpoint.mk

/-- Pion `netstack::IpHeader`. -/
abbrev IpHeader := _root_.Pt.netstack.IpHeader
@[match_pattern] abbrev IpHeader.mk := @_root_.Pt.netstack.IpHeader.mk

/-- Pion struct `netstack::IpView`. -/
structure IpView where
  version : _root_.Aeneas.Std.I32
  source_start : _root_.Aeneas.Std.I32
  destination_start : _root_.Aeneas.Std.I32
  protocol : _root_.Aeneas.Std.I32
  hop_limit : _root_.Aeneas.Std.I32
  payload_start : _root_.Aeneas.Std.I32
  packet_end : _root_.Aeneas.Std.I32

/-- Pion `netstack::PacketError`. -/
abbrev PacketError := _root_.Pt.netstack.PacketError
@[match_pattern] abbrev PacketError.Truncated := @_root_.Pt.netstack.PacketError.Truncated
@[match_pattern] abbrev PacketError.InvalidHeader := @_root_.Pt.netstack.PacketError.InvalidHeader
@[match_pattern] abbrev PacketError.InvalidChecksum := @_root_.Pt.netstack.PacketError.InvalidChecksum
@[match_pattern] abbrev PacketError.Unsupported := @_root_.Pt.netstack.PacketError.Unsupported
deriving instance _root_.BEq for _root_.Pt.netstack.PacketError
instance : _root_.Pion.Eq PacketError := { toBEq := _root_.inferInstance }

/-- `fn:netstack::udp_packet_size` -/
def udp_packet_size (ip_len : _root_.Aeneas.Std.I32) (payload_size : _root_.Aeneas.Std.I32) (mtu : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I32) := do
  if ((((((ip_len != 20#i32) && (ip_len != 40#i32)) || (_root_.Decidable.decide (mtu < (_root_.Pion.I32.add ip_len 8#i32)))) || (_root_.Decidable.decide (mtu > 65535#i32))) || (_root_.Decidable.decide (payload_size < 0#i32))) || (_root_.Decidable.decide (payload_size > (_root_.Pion.I32.sub (_root_.Pion.I32.sub mtu ip_len) 8#i32)))) then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I32.add (_root_.Pion.I32.add ip_len 8#i32) payload_size) : (_root_.Option _root_.Aeneas.Std.I32))

/-- `fn:netstack::udp_checksum_field` -/
def udp_checksum_field (checksum : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if checksum = 0#i32 then 65535#i32 else checksum)

/-- `fn:netstack::ip_header_size` -/
def ip_header_size (source : _root_.netstack.IpAddress) (destination : _root_.netstack.IpAddress) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match source with
  | .V4 _ =>
    match destination with
    | .V4 _ =>
      _root_.Aeneas.Std.Result.ok 20#i32
    | _ =>
      _root_.Aeneas.Std.Result.ok 0#i32
  | .V6 _ _ _ _ =>
    match destination with
    | .V6 _ _ _ _ =>
      _root_.Aeneas.Std.Result.ok 40#i32
    | _ =>
      _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:netstack::put_u16` -/
def put_u16 (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t := offset
  let __t_1 ← _root_.Pion.I32.shr value 8#i32
  let packet1 ← _root_.Pion.Bytes.set packet __t (_root_.Pion.I32.to_byte __t_1)
  let __t_3 := (_root_.Pion.I32.add offset 1#i32)
  let packet2 ← _root_.Pion.Bytes.set packet1 __t_3 (_root_.Pion.I32.to_byte value)
  _root_.Aeneas.Std.Result.ok packet2

/-- `fn:netstack::put_u32` -/
def put_u32 (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.U32.shr value 16#u32
  let packet1 ← _root_.netstack.put_u16 packet offset (_root_.Pion.U32.to_int __t)
  let packet2 ← _root_.netstack.put_u16 packet1 (_root_.Pion.I32.add offset 2#i32) (_root_.Pion.U32.to_int value)
  _root_.Aeneas.Std.Result.ok packet2

/-- `fn:netstack::put_address` -/
def put_address (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (address : _root_.netstack.IpAddress) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  match address with
  | .V4 word =>
    let packet1 ← _root_.netstack.put_u32 packet offset word
    _root_.Aeneas.Std.Result.ok packet1
  | .V6 a b c d =>
    let packet2 ← _root_.netstack.put_u32 packet offset a
    let packet3 ← _root_.netstack.put_u32 packet2 (_root_.Pion.I32.add offset 4#i32) b
    let packet4 ← _root_.netstack.put_u32 packet3 (_root_.Pion.I32.add offset 8#i32) c
    let packet5 ← _root_.netstack.put_u32 packet4 (_root_.Pion.I32.add offset 12#i32) d
    _root_.Aeneas.Std.Result.ok packet5

/-- `fn:netstack::wire_byte` -/
def wire_byte (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.get packet offset
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U8.to_int __t)

/-- `fn:netstack::wire_u16` -/
def wire_u16 (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.netstack.wire_byte packet offset
  let __t_1 ← _root_.Pion.I32.shl __t 8#i32
  let __t_2 ← _root_.netstack.wire_byte packet (_root_.Pion.I32.add offset 1#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_1 __t_2)

/-- `fn:netstack::fold_checksum` -/
def fold_checksum (sum : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr sum 16#i32
  let folded := (_root_.Pion.I32.add (_root_.Pion.I32.band sum 65535#i32) __t)
  let __t_1 ← _root_.Pion.I32.shr folded 16#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bxor (_root_.Pion.I32.add (_root_.Pion.I32.band folded 65535#i32) __t_1) 65535#i32)

def checksum_bytes_loop0.body («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (sum : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if offset < (_root_.Pion.I32.sub «end» 1#i32) then
    let __t ← _root_.netstack.wire_u16 packet offset
    let sum1 := (_root_.Pion.I32.add sum __t)
    let sum2 ← do
      if sum1 >= 1073741824#i32 then
        let __t_1 ← _root_.Pion.I32.shr sum1 16#i32
        let sum3 := (_root_.Pion.I32.add (_root_.Pion.I32.band sum1 65535#i32) __t_1)
        _root_.Aeneas.Std.Result.ok sum3
      else
        _root_.Aeneas.Std.Result.ok sum1
    let offset1 := (_root_.Pion.I32.add offset 2#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (offset1, sum2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (offset, sum))

def checksum_bytes_loop0 («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (sum : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (offset, sum) => _root_.netstack.checksum_bytes_loop0.body «end» packet offset sum) (offset, sum)

/-- `fn:netstack::checksum_bytes` -/
def checksum_bytes (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (seed : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let sum := seed
  let offset := start
  let (offset1, sum1) ← _root_.netstack.checksum_bytes_loop0 «end» packet offset sum
  let sum2 ← do
    if offset1 < «end» then
      let __t_2 ← _root_.netstack.wire_byte packet offset1
      let __t_3 ← _root_.Pion.I32.shl __t_2 8#i32
      let sum3 := (_root_.Pion.I32.add sum1 __t_3)
      _root_.Aeneas.Std.Result.ok sum3
    else
      _root_.Aeneas.Std.Result.ok sum1
  let __t_4 ← _root_.netstack.fold_checksum sum2
  _root_.Aeneas.Std.Result.ok __t_4

/-- `fn:netstack::write_ip_header_into` -/
def write_ip_header_into (packet : _root_.Pion.Bytes) (source : _root_.netstack.IpAddress) (destination : _root_.netstack.IpAddress) (protocol : _root_.Aeneas.Std.I32) (payload_size : _root_.Aeneas.Std.I32) (hop_limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result ((_root_.Option _root_.netstack.PacketError) × _root_.Pion.Bytes) := do
  let header ← _root_.netstack.ip_header_size source destination
  if (((((((header == 0#i32) || (_root_.Decidable.decide (protocol < 0#i32))) || (_root_.Decidable.decide (protocol > 255#i32))) || (_root_.Decidable.decide (hop_limit < 0#i32))) || (_root_.Decidable.decide (hop_limit > 255#i32))) || (_root_.Decidable.decide (payload_size < 0#i32))) || (_root_.Decidable.decide (payload_size > 65535#i32))) then
    _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.InvalidHeader : (_root_.Option _root_.netstack.PacketError)), packet)
  else
    let total := (_root_.Pion.I32.add header payload_size)
    if ((header == 20#i32) && (_root_.Decidable.decide (total > 65535#i32))) then
      _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.InvalidHeader : (_root_.Option _root_.netstack.PacketError)), packet)
    else
      let __t_1 ← _root_.Pion.Bytes.length packet
      if total > __t_1 then
        _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.Truncated : (_root_.Option _root_.netstack.PacketError)), packet)
      else
        if header = 20#i32 then
          let packet1 ← _root_.Pion.Bytes.set packet 0#i32 (_root_.Pion.I32.to_byte 69#i32)
          let packet2 ← _root_.Pion.Bytes.set packet1 1#i32 (_root_.Pion.I32.to_byte 0#i32)
          let packet3 ← _root_.netstack.put_u16 packet2 2#i32 total
          let packet4 ← _root_.netstack.put_u16 packet3 4#i32 0#i32
          let packet5 ← _root_.netstack.put_u16 packet4 6#i32 16384#i32
          let packet6 ← _root_.Pion.Bytes.set packet5 8#i32 (_root_.Pion.I32.to_byte hop_limit)
          let packet7 ← _root_.Pion.Bytes.set packet6 9#i32 (_root_.Pion.I32.to_byte protocol)
          let packet8 ← _root_.netstack.put_u16 packet7 10#i32 0#i32
          let packet9 ← _root_.netstack.put_address packet8 12#i32 source
          let packet10 ← _root_.netstack.put_address packet9 16#i32 destination
          let checksum ← _root_.netstack.checksum_bytes packet10 0#i32 20#i32 0#i32
          let packet11 ← _root_.netstack.put_u16 packet10 10#i32 checksum
          _root_.Aeneas.Std.Result.ok ((_root_.Option.none : (_root_.Option _root_.netstack.PacketError)), packet11)
        else
          let packet12 ← _root_.netstack.put_u32 packet 0#i32 1610612736#u32
          let packet13 ← _root_.netstack.put_u16 packet12 4#i32 payload_size
          let packet14 ← _root_.Pion.Bytes.set packet13 6#i32 (_root_.Pion.I32.to_byte protocol)
          let packet15 ← _root_.Pion.Bytes.set packet14 7#i32 (_root_.Pion.I32.to_byte hop_limit)
          let packet16 ← _root_.netstack.put_address packet15 8#i32 source
          let packet17 ← _root_.netstack.put_address packet16 24#i32 destination
          _root_.Aeneas.Std.Result.ok ((_root_.Option.none : (_root_.Option _root_.netstack.PacketError)), packet17)

/-- `fn:netstack::address_word_sum` -/
def address_word_sum (word : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.U32.shr word 16#u32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.U32.to_int __t) (_root_.Pion.U32.to_int (_root_.Pion.U32.band word 65535#u32)))

/-- `fn:netstack::address_sum` -/
def address_sum (address : _root_.netstack.IpAddress) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match address with
  | .V4 word =>
    let __t_1 ← _root_.netstack.address_word_sum word
    _root_.Aeneas.Std.Result.ok __t_1
  | .V6 a b c d =>
    let __t_2 ← _root_.netstack.address_word_sum a
    let __t_3 ← _root_.netstack.address_word_sum b
    let __t_4 ← _root_.netstack.address_word_sum c
    let __t_5 ← _root_.netstack.address_word_sum d
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add __t_2 __t_3) __t_4) __t_5)

/-- `fn:netstack::transport_checksum` -/
def transport_checksum (packet : _root_.Pion.Bytes) (ip : _root_.netstack.IpHeader) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I32) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (ip.payload_start < 0#i32)) || (_root_.Decidable.decide (ip.packet_end < ip.payload_start))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length packet
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ip.packet_end > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
  else
    let length := (_root_.Pion.I32.sub ip.packet_end ip.payload_start)
    let __t_3 ← do
      if (((_root_.Decidable.decide (length > 65535#i32)) || (_root_.Decidable.decide (ip.protocol < 0#i32))) || (_root_.Decidable.decide (ip.protocol > 255#i32))) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_2 ← _root_.netstack.ip_header_size ip.source ip.destination
        _root_.Aeneas.Std.Result.ok (__t_2 == 0#i32)
    if __t_3 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
    else
      let __t_4 ← _root_.netstack.address_sum ip.source
      let __t_5 ← _root_.netstack.address_sum ip.destination
      let seed := (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.add length ip.protocol) __t_4) __t_5)
      let __t_6 ← _root_.netstack.checksum_bytes packet ip.payload_start ip.packet_end seed
      _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_6 : (_root_.Option _root_.Aeneas.Std.I32))

/-- `fn:netstack::encode_udp_headers` -/
def encode_udp_headers (packet : _root_.Pion.Bytes) (source : _root_.netstack.Endpoint) (destination : _root_.netstack.Endpoint) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let ip_len ← _root_.netstack.ip_header_size source.address destination.address
  let total ← _root_.Pion.Bytes.length packet
  let length := (_root_.Pion.I32.sub total ip_len)
  let (__u, packet1) ← _root_.netstack.write_ip_header_into packet source.address destination.address 17#i32 length 64#i32
  let packet2 ← _root_.netstack.put_u16 packet1 ip_len source.port
  let packet3 ← _root_.netstack.put_u16 packet2 (_root_.Pion.I32.add ip_len 2#i32) destination.port
  let packet4 ← _root_.netstack.put_u16 packet3 (_root_.Pion.I32.add ip_len 4#i32) length
  let packet5 ← _root_.netstack.put_u16 packet4 (_root_.Pion.I32.add ip_len 6#i32) 0#i32
  let ip := (_root_.netstack.IpHeader.mk source.address destination.address 17#i32 64#i32 ip_len total)
  let __t_8 ← _root_.netstack.transport_checksum packet5 ip
  let checksum ← do
    match __t_8 with
    | .some sum =>
      _root_.Aeneas.Std.Result.ok sum
    | .none =>
      _root_.Aeneas.Std.Result.ok 0#i32
  let __t_10 ← _root_.netstack.udp_checksum_field checksum
  let packet6 ← _root_.netstack.put_u16 packet5 (_root_.Pion.I32.add ip_len 6#i32) __t_10
  _root_.Aeneas.Std.Result.ok packet6

/-- `fn:netstack::wire_u32` -/
def wire_u32 (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.netstack.wire_u16 packet offset
  let __t_1 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint __t) 16#u32
  let __t_2 ← _root_.netstack.wire_u16 packet (_root_.Pion.I32.add offset 2#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.bor __t_1 (_root_.Pion.I32.to_uint __t_2))

/-- `fn:netstack::internet_checksum` -/
def internet_checksum (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I32) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide («end» < start))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length packet
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))
  else
    let __t_2 ← _root_.netstack.checksum_bytes packet start «end» 0#i32
    _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_2 : (_root_.Option _root_.Aeneas.Std.I32))

/-- `fn:netstack::parse_ipv4_at` -/
def parse_ipv4_at (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (complete : _root_.Bool) (view : _root_.netstack.IpView) :
    _root_.Aeneas.Std.Result ((_root_.Option _root_.netstack.PacketError) × _root_.netstack.IpView) := do
  if (_root_.Pion.I32.sub «end» start) < 20#i32 then
    _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.Truncated : (_root_.Option _root_.netstack.PacketError)), view)
  else
    let __t ← _root_.netstack.wire_byte packet start
    let ihl := (_root_.Pion.I32.mul (_root_.Pion.I32.band __t 15#i32) 4#i32)
    let total ← _root_.netstack.wire_u16 packet (_root_.Pion.I32.add start 2#i32)
    if ((_root_.Decidable.decide (ihl < 20#i32)) || (_root_.Decidable.decide (total < ihl))) then
      _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.InvalidHeader : (_root_.Option _root_.netstack.PacketError)), view)
    else
      if ((_root_.Decidable.decide (ihl > (_root_.Pion.I32.sub «end» start))) || (complete && (_root_.Decidable.decide (total > (_root_.Pion.I32.sub «end» start))))) then
        _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.Truncated : (_root_.Option _root_.netstack.PacketError)), view)
      else
        let __t_2 ← _root_.netstack.wire_u16 packet (_root_.Pion.I32.add start 6#i32)
        if (_root_.Pion.I32.band __t_2 49151#i32) ≠ 0#i32 then
          _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.Unsupported : (_root_.Option _root_.netstack.PacketError)), view)
        else
          let __t_3 ← _root_.netstack.checksum_bytes packet start (_root_.Pion.I32.add start ihl) 0#i32
          if __t_3 ≠ 0#i32 then
            _root_.Aeneas.Std.Result.ok ((_root_.Option.some _root_.netstack.PacketError.InvalidChecksum : (_root_.Option _root_.netstack.PacketError)), view)
          else
            let view1 := { view with version := 4#i32 }
            let view2 := { view1 with source_start := (_root_.Pion.I32.add start 12#i32) }
            let view3 := { view2 with destination_start := (_root_.Pion.I32.add start 16#i32) }
            let __t_4 ← _root_.netstack.wire_byte packet (_root_.Pion.I32.add start 9#i32)
            let view4 := { view3 with protocol := __t_4 }
            let __t_5 ← _root_.netstack.wire_byte packet (_root_.Pion.I32.add start 8#i32)
            let view5 := { view4 with hop_limit := __t_5 }
            let view6 := { view5 with payload_start := (_root_.Pion.I32.add start ihl) }
            let view7 := { view6 with packet_end := (_root_.Pion.I32.add start total) }
            _root_.Aeneas.Std.Result.ok ((_root_.Option.none : (_root_.Option _root_.netstack.PacketError)), view7)

/-- `fn:netstack::read_address` -/
def read_address (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (version : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.netstack.IpAddress := do
  if version = 4#i32 then
    let __t ← _root_.netstack.wire_u32 packet start
    _root_.Aeneas.Std.Result.ok (_root_.netstack.IpAddress.V4 __t)
  else
    let __t_1 ← _root_.netstack.wire_u32 packet start
    let __t_2 ← _root_.netstack.wire_u32 packet (_root_.Pion.I32.add start 4#i32)
    let __t_3 ← _root_.netstack.wire_u32 packet (_root_.Pion.I32.add start 8#i32)
    let __t_4 ← _root_.netstack.wire_u32 packet (_root_.Pion.I32.add start 12#i32)
    _root_.Aeneas.Std.Result.ok (_root_.netstack.IpAddress.V6 __t_1 __t_2 __t_3 __t_4)

def check_ipv6_options_loop0.body («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Option _root_.netstack.PacketError) _root_.Aeneas.Std.I32)) := do
  if offset < «end» then
    let kind ← _root_.netstack.wire_byte packet offset
    let offset1 := (_root_.Pion.I32.add offset 1#i32)
    if kind = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont offset1)
    else
      if offset1 = «end» then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.some _root_.netstack.PacketError.InvalidHeader : (_root_.Option _root_.netstack.PacketError))))
      else
        let length ← _root_.netstack.wire_byte packet offset1
        let offset2 := (_root_.Pion.I32.add offset1 1#i32)
        if length > (_root_.Pion.I32.sub «end» offset2) then
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.some _root_.netstack.PacketError.InvalidHeader : (_root_.Option _root_.netstack.PacketError))))
        else
          let __t_2 ← _root_.Pion.I32.shr kind 6#i32
          if __t_2 ≠ 0#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.some _root_.netstack.PacketError.Unsupported : (_root_.Option _root_.netstack.PacketError))))
          else
            let offset3 := (_root_.Pion.I32.add offset2 length)
            _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont offset3)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr offset))

def check_ipv6_options_loop0 («end» : _root_.Aeneas.Std.I32) (packet : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.netstack.PacketError) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun offset => _root_.netstack.check_ipv6_options_loop0.body «end» packet offset) offset

/-- `fn:netstack::check_ipv6_options` -/
def check_ipv6_options (packet : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.netstack.PacketError) := do
  let offset := start
  let __s ← _root_.netstack.check_ipv6_options_loop0 «end» packet offset
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr offset1 =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.netstack.PacketError))

/-- `fn:netstack::sequence_distance` -/
def sequence_distance (a : _root_.Aeneas.Std.U32) (b : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.to_int (_root_.Pion.U32.sub a b))

end netstack
