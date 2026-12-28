/- Models of functions of the package `netaddr`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Netaddr
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace netaddr

/-- Pion `netaddr::Ipv4Addr`. -/
abbrev Ipv4Addr := _root_.Pt.netaddr.Ipv4Addr
@[match_pattern] abbrev Ipv4Addr.mk := @_root_.Pt.netaddr.Ipv4Addr.mk

/-- Pion `netaddr::Ipv6Addr`. -/
abbrev Ipv6Addr := _root_.Pt.netaddr.Ipv6Addr
@[match_pattern] abbrev Ipv6Addr.mk := @_root_.Pt.netaddr.Ipv6Addr.mk

/-- Pion `netaddr::IpAddr`. -/
abbrev IpAddr := _root_.Pt.netaddr.IpAddr
@[match_pattern] abbrev IpAddr.V4 := @_root_.Pt.netaddr.IpAddr.V4
@[match_pattern] abbrev IpAddr.V6 := @_root_.Pt.netaddr.IpAddr.V6

/-- Pion `netaddr::IpPrefix`. -/
abbrev IpPrefix := _root_.Pt.netaddr.IpPrefix
@[match_pattern] abbrev IpPrefix.mk := @_root_.Pt.netaddr.IpPrefix.mk

/-- Pion `netaddr::SocketAddr`. -/
abbrev SocketAddr := _root_.Pt.netaddr.SocketAddr
@[match_pattern] abbrev SocketAddr.mk := @_root_.Pt.netaddr.SocketAddr.mk

/-- `fn:netaddr::SocketAddr::ip` -/
def SocketAddr.ip (self : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.netaddr.IpAddr := do
  _root_.Aeneas.Std.Result.ok self.address

/-- `fn:netaddr::IpAddr::eq` -/
def IpAddr.eq (self : _root_.netaddr.IpAddr) (other : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match self with
  | .V4 a =>
    match other with
    | .V4 b =>
      _root_.Aeneas.Std.Result.ok (a.bits == b.bits)
    | .V6 _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .V6 a_1 =>
    match other with
    | .V4 _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | .V6 b_1 =>
      _root_.Aeneas.Std.Result.ok ((a_1.high == b_1.high) && (a_1.low == b_1.low))

/-- `fn:netaddr::SocketAddr::port` -/
def SocketAddr.port (self : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  _root_.Aeneas.Std.Result.ok self.port_number

/-- `fn:netaddr::SocketAddr::new` -/
def SocketAddr.new (ip : _root_.netaddr.IpAddr) (port : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.netaddr.SocketAddr) := do
  _root_.Aeneas.Std.Result.ok (if port > 65535#u32 then (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) else (_root_.Option.some (_root_.netaddr.SocketAddr.mk ip port) : (_root_.Option _root_.netaddr.SocketAddr)))

/-- `fn:netaddr::IpAddr::bit_width` -/
def IpAddr.bit_width (self : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match self with
  | .V4 _ =>
    _root_.Aeneas.Std.Result.ok 32#i32
  | .V6 _ =>
    _root_.Aeneas.Std.Result.ok 128#i32

/-- `fn:netaddr::mask64` -/
def mask64 (bits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  if bits <= 0#i32 then
    _root_.Aeneas.Std.Result.ok 0#u64
  else
    if bits >= 64#i32 then
      _root_.Aeneas.Std.Result.ok 18446744073709551615#u64
    else
      let __t ← _root_.Pion.U64.shl_i32 18446744073709551615#u64 (_root_.Pion.I32.sub 64#i32 bits)
      _root_.Aeneas.Std.Result.ok __t

/-- `fn:netaddr::IpAddr::masked` -/
def IpAddr.masked (self : _root_.netaddr.IpAddr) (length : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.netaddr.IpAddr := do
  match self with
  | .V4 a =>
    let __t_1 ← _root_.netaddr.mask64 length
    let __t_2 ← _root_.Pion.U64.shr __t_1 32#u64
    let mask := (_root_.Pion.U64.to_uint __t_2)
    _root_.Aeneas.Std.Result.ok (_root_.netaddr.IpAddr.V4 (_root_.netaddr.Ipv4Addr.mk (_root_.Pion.U32.band a.bits mask)))
  | .V6 a_1 =>
    let __t_3 ← _root_.netaddr.mask64 length
    let __t_4 ← _root_.netaddr.mask64 (_root_.Pion.I32.sub length 64#i32)
    _root_.Aeneas.Std.Result.ok (_root_.netaddr.IpAddr.V6 (_root_.netaddr.Ipv6Addr.mk (_root_.Pion.U64.band a_1.high __t_3) (_root_.Pion.U64.band a_1.low __t_4)))

/-- `fn:netaddr::IpPrefix::new` -/
def IpPrefix.new (addr : _root_.netaddr.IpAddr) (length : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.netaddr.IpPrefix) := do
  let __t_1 ← do
    if length < 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.netaddr.IpAddr.bit_width addr
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (length > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.netaddr.IpPrefix))
  else
    let __t_2 ← _root_.netaddr.IpAddr.masked addr length
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.netaddr.IpPrefix.mk __t_2 length) : (_root_.Option _root_.netaddr.IpPrefix))

/-- `fn:netaddr::IpPrefix::contains` -/
def IpPrefix.contains (self : _root_.netaddr.IpPrefix) (addr : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.netaddr.IpAddr.masked addr self.length
  let __t_1 ← _root_.netaddr.IpAddr.eq self.addr __t
  _root_.Aeneas.Std.Result.ok __t_1

end netaddr
