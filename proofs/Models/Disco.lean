/- Models of functions of the package `disco`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Disco
import Models.Netaddr
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace disco

/-- Pion `disco::Timings`. -/
abbrev Timings := _root_.Pt.disco.Timings
@[match_pattern] abbrev Timings.mk := @_root_.Pt.disco.Timings.mk

/-- Pion `disco::EpState`. -/
abbrev EpState := _root_.Pt.disco.EpState
@[match_pattern] abbrev EpState.mk := @_root_.Pt.disco.EpState.mk

/-- Pion `disco::TxId`. -/
abbrev TxId := _root_.Pt.disco.TxId
@[match_pattern] abbrev TxId.mk := @_root_.Pt.disco.TxId.mk

/-- Pion `disco::SentPing`. -/
abbrev SentPing := _root_.Pt.disco.SentPing
@[match_pattern] abbrev SentPing.mk := @_root_.Pt.disco.SentPing.mk

/-- Pion `disco::PathKind`. -/
abbrev PathKind := _root_.Pt.disco.PathKind
@[match_pattern] abbrev PathKind.Direct := @_root_.Pt.disco.PathKind.Direct
@[match_pattern] abbrev PathKind.Derp := @_root_.Pt.disco.PathKind.Derp
@[match_pattern] abbrev PathKind.None := @_root_.Pt.disco.PathKind.None
deriving instance _root_.BEq for _root_.Pt.disco.PathKind
instance : _root_.Pion.Eq PathKind := { toBEq := _root_.inferInstance }

/-- Pion `disco::PeerPathStatus`. -/
abbrev PeerPathStatus := _root_.Pt.disco.PeerPathStatus
@[match_pattern] abbrev PeerPathStatus.mk := @_root_.Pt.disco.PeerPathStatus.mk

/-- Pion struct `disco::PeerPathCore`. -/
structure PeerPathCore where
  timings : _root_.disco.Timings
  clock_ms : _root_.Aeneas.Std.I64
  net_gen : _root_.Aeneas.Std.I32
  derp_region : _root_.Aeneas.Std.I32
  endpoints : (_root_.Pion.Array _root_.disco.EpState)
  tx_queue : (_root_.Pion.Array _root_.disco.TxId)
  probe_cursor : _root_.Aeneas.Std.I32
  last_cmm_ms : _root_.Aeneas.Std.I64
  in_flight : (_root_.Pion.Array _root_.disco.SentPing)
  best : (_root_.Option _root_.netaddr.SocketAddr)
  best_rtt_ms : _root_.Aeneas.Std.I32
  trust_until_ms : _root_.Aeneas.Std.I64
  last_pong_ms : _root_.Aeneas.Std.I64
  last_full_ping_ms : _root_.Aeneas.Std.I64
  last_tx_ms : _root_.Aeneas.Std.I64
  need_probe : _root_.Bool
  announced : _root_.disco.PeerPathStatus

/-- Pion `disco::AddrQuality`. -/
abbrev AddrQuality := _root_.Pt.disco.AddrQuality
@[match_pattern] abbrev AddrQuality.mk := @_root_.Pt.disco.AddrQuality.mk

/-- Pion `disco::RxVia`. -/
abbrev RxVia := _root_.Pt.disco.RxVia
@[match_pattern] abbrev RxVia.Udp := @_root_.Pt.disco.RxVia.Udp
@[match_pattern] abbrev RxVia.Derp := @_root_.Pt.disco.RxVia.Derp

/-- Pion `disco::SendTarget`. -/
abbrev SendTarget := _root_.Pt.disco.SendTarget
@[match_pattern] abbrev SendTarget.Udp := @_root_.Pt.disco.SendTarget.Udp
@[match_pattern] abbrev SendTarget.Derp := @_root_.Pt.disco.SendTarget.Derp

/-- Pion enum `disco::PathAction`. -/
inductive PathAction where
  | SendPing (a0 : _root_.disco.SendTarget) (a1 : _root_.Pion.Bytes)
  | SendPong (a0 : _root_.disco.SendTarget) (a1 : _root_.Pion.Bytes) (a2 : _root_.netaddr.SocketAddr)
  | SendCallMeMaybe (a0 : _root_.Aeneas.Std.I32)
  | SetBestPath (a0 : _root_.disco.PeerPathStatus)

/-- Pion enum `disco::PathEvent`. -/
inductive PathEvent where
  | Tick
  | NetworkGeneration (a0 : _root_.Aeneas.Std.I32)
  | SetDerpRegion (a0 : _root_.Aeneas.Std.I32)
  | EndpointsFromNetmap (a0 : (_root_.Pion.Array _root_.netaddr.SocketAddr))
  | RxPing (a0 : _root_.disco.RxVia) (a1 : _root_.netaddr.SocketAddr) (a2 : _root_.Pion.Bytes)
  | RxPong (a0 : _root_.disco.RxVia) (a1 : (_root_.Option _root_.netaddr.SocketAddr)) (a2 : _root_.Pion.Bytes) (a3 : _root_.netaddr.SocketAddr)
  | RxCallMeMaybe (a0 : _root_.Bool) (a1 : (_root_.Pion.Array _root_.netaddr.SocketAddr))
  | RxWireGuardData (a0 : _root_.netaddr.SocketAddr)
  | TxActivity

/-- Pion enum `disco::Message`. -/
inductive Message where
  | Ping (a0 : _root_.Pion.Bytes) (a1 : (_root_.Option _root_.Pion.Bytes)) (a2 : _root_.Aeneas.Std.I32)
  | Pong (a0 : _root_.Pion.Bytes) (a1 : _root_.netaddr.SocketAddr)
  | CallMeMaybe (a0 : (_root_.Pion.Array _root_.netaddr.SocketAddr))
  | Unknown (a0 : _root_.Aeneas.Std.U8) (a1 : _root_.Aeneas.Std.U8)

/-- Pion `disco::DiscoError`. -/
abbrev DiscoError := _root_.Pt.disco.DiscoError
@[match_pattern] abbrev DiscoError.Short := @_root_.Pt.disco.DiscoError.Short
@[match_pattern] abbrev DiscoError.NotDisco := @_root_.Pt.disco.DiscoError.NotDisco
@[match_pattern] abbrev DiscoError.InvalidLength := @_root_.Pt.disco.DiscoError.InvalidLength
@[match_pattern] abbrev DiscoError.Crypto := @_root_.Pt.disco.DiscoError.Crypto
deriving instance _root_.BEq for _root_.Pt.disco.DiscoError
instance : _root_.Pion.Eq DiscoError := { toBEq := _root_.inferInstance }

/-- `fn:disco::socket_addr_eq` -/
def socket_addr_eq (a : _root_.netaddr.SocketAddr) (b : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.netaddr.SocketAddr.ip a
  let __t_1 ← _root_.netaddr.SocketAddr.ip b
  let __t_2 ← _root_.netaddr.IpAddr.eq __t __t_1
  if __t_2 then
    let __t_3 ← _root_.netaddr.SocketAddr.port a
    let __t_4 ← _root_.netaddr.SocketAddr.port b
    _root_.Aeneas.Std.Result.ok (__t_3 == __t_4)
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def find_endpoint_loop0.body (__t : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.disco.EpState)) (addr : _root_.netaddr.SocketAddr) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if __i < __t then
    let e ← _root_.Pion.Array.get eps __i
    let i := __i
    let __t_1 ← _root_.disco.socket_addr_eq e.addr addr
    if __t_1 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl i))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def find_endpoint_loop0 (__t : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.disco.EpState)) (addr : _root_.netaddr.SocketAddr) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.disco.find_endpoint_loop0.body __t eps addr __i) __i

/-- `fn:disco::find_endpoint` -/
def find_endpoint (eps : (_root_.Pion.Array _root_.disco.EpState)) (addr : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __i := 0#i32
  let __t ← _root_.Pion.Array.length eps
  let __s ← _root_.disco.find_endpoint_loop0 __t eps addr __i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr __i1 =>
    _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:disco::max_endpoints` -/
def max_endpoints :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 64#i32

/-- `fn:disco::PeerPathCore::upsert` -/
def PeerPathCore.upsert (self : _root_.disco.PeerPathCore) (addr : _root_.netaddr.SocketAddr) (in_netmap : _root_.Bool) (cmm : _root_.Bool) (rx_ping_ms : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let idx ← _root_.disco.find_endpoint self.endpoints addr
  if idx >= 0#i32 then
    let e ← _root_.Pion.Array.get self.endpoints idx
    let __t_2 := idx
    let __t_3 := e
    let __t_4 := (e.in_netmap || in_netmap)
    let __t_5 := (e.cmm || cmm)
    let __t_6 ← _root_.Pion.Array.set self.endpoints __t_2 (_root_.disco.EpState.mk __t_3.addr __t_3.last_ping_ms __t_4 __t_5 __t_3.cmm_need_ping (if rx_ping_ms >= 0#i64 then rx_ping_ms else e.rx_ping_ms))
    let self1 := { self with endpoints := __t_6 }
    _root_.Aeneas.Std.Result.ok self1
  else
    let __t_7 ← _root_.Pion.Array.length self.endpoints
    let __t_8 ← _root_.disco.max_endpoints
    if __t_7 < __t_8 then
      let self2 := { self with endpoints := (_root_.Pion.Array.push self.endpoints (_root_.disco.EpState.mk addr (-1)#i64 in_netmap cmm cmm rx_ping_ms)) }
      _root_.Aeneas.Std.Result.ok self2
    else
      _root_.Aeneas.Std.Result.ok self

def contains_addr_loop0.body (__t : _root_.Aeneas.Std.I32) (addrs : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (addr : _root_.netaddr.SocketAddr) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if __i < __t then
    let a ← _root_.Pion.Array.get addrs __i
    let __t_1 ← _root_.disco.socket_addr_eq a addr
    if __t_1 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.true))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def contains_addr_loop0 (__t : _root_.Aeneas.Std.I32) (addrs : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (addr : _root_.netaddr.SocketAddr) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.disco.contains_addr_loop0.body __t addrs addr __i) __i

/-- `fn:disco::contains_addr` -/
def contains_addr (addrs : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (addr : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __i := 0#i32
  let __t ← _root_.Pion.Array.length addrs
  let __s ← _root_.disco.contains_addr_loop0 __t addrs addr __i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr __i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::PeerPathCore::should_delete` -/
def PeerPathCore.should_delete (self : _root_.disco.PeerPathCore) (e : _root_.disco.EpState) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (!((e.in_netmap || e.cmm) || ((_root_.Decidable.decide (e.rx_ping_ms >= 0#i64)) && (_root_.Decidable.decide ((_root_.Pion.I64.sub now e.rx_ping_ms) <= self.timings.stale_endpoint_ms)))))

def PeerPathCore.prune_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.EpState)) (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (__i : _root_.Aeneas.Std.I32) (kept : (_root_.Pion.Array _root_.disco.EpState)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.EpState)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.EpState))) := do
  if __i < __t_1 then
    let e ← _root_.Pion.Array.get __t __i
    let __t_2 ← _root_.disco.PeerPathCore.should_delete self e now
    let kept1 ← do
      if (!__t_2) then
        let kept2 := (_root_.Pion.Array.push kept e)
        _root_.Aeneas.Std.Result.ok kept2
      else
        _root_.Aeneas.Std.Result.ok kept
    let __i1 := (_root_.Pion.I32.add __i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, kept1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i, kept))

def PeerPathCore.prune_loop0 (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.EpState)) (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (__i : _root_.Aeneas.Std.I32) (kept : (_root_.Pion.Array _root_.disco.EpState)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.EpState)) :=
  _root_.Aeneas.Std.loop (fun (__i, kept) => _root_.disco.PeerPathCore.prune_loop0.body __t_1 __t self now __i kept) (__i, kept)

def PeerPathCore.prune_loop1.body (__t_4 : _root_.Aeneas.Std.I32) (__t_3 : (_root_.Pion.Array _root_.disco.SentPing)) (self : _root_.disco.PeerPathCore) (__i_1 : _root_.Aeneas.Std.I32) (live : (_root_.Pion.Array _root_.disco.SentPing)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing))) := do
  if __i_1 < __t_4 then
    let sp ← _root_.Pion.Array.get __t_3 __i_1
    let __t_5 ← _root_.disco.find_endpoint self.endpoints sp.«to»
    let live1 ← do
      if __t_5 >= 0#i32 then
        let live2 := (_root_.Pion.Array.push live sp)
        _root_.Aeneas.Std.Result.ok live2
      else
        _root_.Aeneas.Std.Result.ok live
    let __i_11 := (_root_.Pion.I32.add __i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i_11, live1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i_1, live))

def PeerPathCore.prune_loop1 (__t_4 : _root_.Aeneas.Std.I32) (__t_3 : (_root_.Pion.Array _root_.disco.SentPing)) (self : _root_.disco.PeerPathCore) (__i_1 : _root_.Aeneas.Std.I32) (live : (_root_.Pion.Array _root_.disco.SentPing)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing)) :=
  _root_.Aeneas.Std.loop (fun (__i_1, live) => _root_.disco.PeerPathCore.prune_loop1.body __t_4 __t_3 self __i_1 live) (__i_1, live)

/-- `fn:disco::PeerPathCore::prune` -/
def PeerPathCore.prune (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let kept := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.EpState))
  let __t := self.endpoints
  let __i := 0#i32
  let __t_1 ← _root_.Pion.Array.length __t
  let (__i1, kept1) ← _root_.disco.PeerPathCore.prune_loop0 __t_1 __t self now __i kept
  let self1 := { self with endpoints := kept1 }
  let live := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.SentPing))
  let __t_3 := self1.in_flight
  let __i_1 := 0#i32
  let __t_4 ← _root_.Pion.Array.length __t_3
  let (__i_11, live1) ← _root_.disco.PeerPathCore.prune_loop1 __t_4 __t_3 self1 __i_1 live
  let self2 := { self1 with in_flight := live1 }
  let cur := self2.best
  match cur with
  | .some b =>
    let __t_6 ← _root_.disco.find_endpoint self2.endpoints b
    if __t_6 < 0#i32 then
      let self3 := { self2 with best := (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) }
      let self4 := { self3 with best_rtt_ms := (-1)#i32 }
      let self5 := { self4 with need_probe := _root_.Bool.true }
      _root_.Aeneas.Std.Result.ok self5
    else
      _root_.Aeneas.Std.Result.ok self2
  | .none =>
    _root_.Aeneas.Std.Result.ok self2

def PeerPathCore.on_netmap_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if i < __t_1 then
    let e ← _root_.Pion.Array.get self.endpoints i
    let __t_3 := i
    let __t_4 ← _root_.disco.contains_addr eps e.addr
    let __t_5 ← _root_.Pion.Array.set self.endpoints __t_3 (_root_.disco.EpState.mk e.addr e.last_ping_ms __t_4 e.cmm e.cmm_need_ping e.rx_ping_ms)
    let self1 := { self with endpoints := __t_5 }
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, self))

def PeerPathCore.on_netmap_loop0 (__t_1 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (i, self) => _root_.disco.PeerPathCore.on_netmap_loop0.body __t_1 eps i self) (i, self)

def PeerPathCore.on_netmap_loop1.body (__t_7 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if __i < __t_7 then
    let ep ← _root_.Pion.Array.get eps __i
    let self1 ← _root_.disco.PeerPathCore.upsert self ep _root_.Bool.true _root_.Bool.false (-1)#i64
    let __i1 := (_root_.Pion.I32.add __i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i, self))

def PeerPathCore.on_netmap_loop1 (__t_7 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (__i, self) => _root_.disco.PeerPathCore.on_netmap_loop1.body __t_7 eps __i self) (__i, self)

/-- `fn:disco::PeerPathCore::on_netmap` -/
def PeerPathCore.on_netmap (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let __t ← _root_.Pion.Array.length self.endpoints
  let __t_1 := __t
  let i := 0#i32
  let (i1, self1) ← _root_.disco.PeerPathCore.on_netmap_loop0 __t_1 eps i self
  let self2 ← _root_.disco.PeerPathCore.prune self1 now
  let __i := 0#i32
  let __t_7 ← _root_.Pion.Array.length eps
  let (__i1, self3) ← _root_.disco.PeerPathCore.on_netmap_loop1 __t_7 eps __i self2
  _root_.Aeneas.Std.Result.ok self3

/-- `fn:disco::is6` -/
def is6 (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match ip with
  | .V6 _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | .V4 _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::ipv4_bits` -/
def ipv4_bits (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U32) := do
  match ip with
  | .V4 v4 =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some v4.bits : (_root_.Option _root_.Aeneas.Std.U32))
  | .V6 v6 =>
    if v6.high = 0#u64 then
      let __t_1 ← _root_.Pion.U64.shr v6.low 32#u64
      let __t_2 := (__t_1 == 65535#u64)
      _root_.Aeneas.Std.Result.ok (if __t_2 then (_root_.Option.some (_root_.Pion.U64.to_uint (_root_.Pion.U64.band v6.low 4294967295#u64)) : (_root_.Option _root_.Aeneas.Std.U32)) else (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U32)))
    else
      let __t_21 := _root_.Bool.false
      _root_.Aeneas.Std.Result.ok (if __t_21 then (_root_.Option.some (_root_.Pion.U64.to_uint (_root_.Pion.U64.band v6.low 4294967295#u64)) : (_root_.Option _root_.Aeneas.Std.U32)) else (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U32)))

/-- `fn:disco::is_link_local_unicast` -/
def is_link_local_unicast (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.disco.ipv4_bits ip
  match __t with
  | .some b =>
    let __t_2 ← _root_.Pion.U32.shr b 16#u32
    _root_.Aeneas.Std.Result.ok (__t_2 == 43518#u32)
  | .none =>
    match ip with
    | .V6 v6 =>
      let __t_4 ← _root_.Pion.U64.shr v6.high 54#u64
      _root_.Aeneas.Std.Result.ok (__t_4 == 1018#u64)
    | .V4 _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::is_link_local_v6` -/
def is_link_local_v6 (addr : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.netaddr.SocketAddr.ip addr
  let __t_1 ← _root_.disco.is6 __t
  if __t_1 then
    let __t_2 ← _root_.netaddr.SocketAddr.ip addr
    let __t_3 ← _root_.disco.is_link_local_unicast __t_2
    _root_.Aeneas.Std.Result.ok __t_3
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def tx_from_bytes_loop0.body (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (hi : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if i < 8#i32 then
    let __t_1 ← _root_.Pion.U64.shl hi 8#u64
    let __t_2 ← _root_.Pion.Bytes.get b i
    let hi1 := (_root_.Pion.U64.bor __t_1 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_2))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, hi1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, hi))

def tx_from_bytes_loop0 (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (hi : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (i, hi) => _root_.disco.tx_from_bytes_loop0.body b i hi) (i, hi)

def tx_from_bytes_loop1.body (b : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32)) := do
  if i_1 < 12#i32 then
    let __t_3 ← _root_.Pion.U32.shl lo 8#u32
    let __t_4 ← _root_.Pion.Bytes.get b i_1
    let lo1 := (_root_.Pion.U32.bor __t_3 (_root_.Pion.I32.to_uint (_root_.Pion.U8.to_int __t_4)))
    let i_11 := (_root_.Pion.I32.add i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, lo1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i_1, lo))

def tx_from_bytes_loop1 (b : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (lo : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U32) :=
  _root_.Aeneas.Std.loop (fun (i_1, lo) => _root_.disco.tx_from_bytes_loop1.body b i_1 lo) (i_1, lo)

/-- `fn:disco::tx_from_bytes` -/
def tx_from_bytes (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.disco.TxId) := do
  let __t ← _root_.Pion.Bytes.length b
  if __t ≠ 12#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.disco.TxId))
  else
    let hi := 0#u64
    let i := 0#i32
    let (i1, hi1) ← _root_.disco.tx_from_bytes_loop0 b i hi
    let lo := 0#u32
    let i_1 := 8#i32
    let (i_11, lo1) ← _root_.disco.tx_from_bytes_loop1 b i_1 lo
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.disco.TxId.mk hi1 lo1) : (_root_.Option _root_.disco.TxId))

def tx_to_bytes_loop0.body (t : _root_.disco.TxId) (i : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 8#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.U64.shr_i32 t.hi (_root_.Pion.I32.sub 56#i32 (_root_.Pion.I32.mul 8#i32 i))
    let b1 ← _root_.Pion.Bytes.set b __t (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_1 255#u64)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, b1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, b))

def tx_to_bytes_loop0 (t : _root_.disco.TxId) (i : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, b) => _root_.disco.tx_to_bytes_loop0.body t i b) (i, b)

def tx_to_bytes_loop1.body (t : _root_.disco.TxId) (i_1 : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i_1 < 4#i32 then
    let __t_3 := (_root_.Pion.I32.add 8#i32 i_1)
    let __t_4 ← _root_.Pion.U32.shr_i32 t.lo (_root_.Pion.I32.sub 24#i32 (_root_.Pion.I32.mul 8#i32 i_1))
    let b1 ← _root_.Pion.Bytes.set b __t_3 (_root_.Pion.I32.to_byte (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_4 255#u32)))
    let i_11 := (_root_.Pion.I32.add i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, b1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i_1, b))

def tx_to_bytes_loop1 (t : _root_.disco.TxId) (i_1 : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i_1, b) => _root_.disco.tx_to_bytes_loop1.body t i_1 b) (i_1, b)

/-- `fn:disco::tx_to_bytes` -/
def tx_to_bytes (t : _root_.disco.TxId) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let b := (_root_.Pion.Bytes.new 12#i32)
  let i := 0#i32
  let (i1, b1) ← _root_.disco.tx_to_bytes_loop0 t i b
  let i_1 := 0#i32
  let (i_11, b2) ← _root_.disco.tx_to_bytes_loop1 t i_1 b1
  _root_.Aeneas.Std.Result.ok b2

/-- `fn:disco::PeerPathCore::on_rx_ping` -/
def PeerPathCore.on_rx_ping (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (via : _root_.disco.RxVia) (src : _root_.netaddr.SocketAddr) (tx : _root_.Pion.Bytes) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let __t ← _root_.disco.tx_from_bytes tx
  match __t with
  | .none =>
    _root_.Aeneas.Std.Result.ok (self, actions)
  | .some t =>
    match via with
    | .Udp =>
      let self1 ← _root_.disco.PeerPathCore.upsert self src _root_.Bool.false _root_.Bool.false now
      let __t_2 ← _root_.disco.tx_to_bytes t
      let actions1 := (_root_.Pion.Array.push actions (_root_.disco.PathAction.SendPong (_root_.disco.SendTarget.Udp src) __t_2 src))
      _root_.Aeneas.Std.Result.ok (self1, actions1)
    | .Derp region =>
      if region > 0#i32 then
        let __t_3 ← _root_.disco.tx_to_bytes t
        let actions2 := (_root_.Pion.Array.push actions (_root_.disco.PathAction.SendPong (_root_.disco.SendTarget.Derp region) __t_3 src))
        _root_.Aeneas.Std.Result.ok (self, actions2)
      else
        _root_.Aeneas.Std.Result.ok (self, actions)

/-- `fn:disco::is_loopback` -/
def is_loopback (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.disco.ipv4_bits ip
  match __t with
  | .some b =>
    let __t_2 ← _root_.Pion.U32.shr b 24#u32
    _root_.Aeneas.Std.Result.ok (__t_2 == 127#u32)
  | .none =>
    match ip with
    | .V6 v6 =>
      _root_.Aeneas.Std.Result.ok ((v6.high == 0#u64) && (v6.low == 1#u64))
    | .V4 _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::is_private` -/
def is_private (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.disco.ipv4_bits ip
  match __t with
  | .some b =>
    let __t_2 ← _root_.Pion.U32.shr b 24#u32
    let __t_4 ← do
      if __t_2 = 10#u32 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_3 ← _root_.Pion.U32.shr b 20#u32
        _root_.Aeneas.Std.Result.ok (__t_3 == 2753#u32)
    if __t_4 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_5 ← _root_.Pion.U32.shr b 16#u32
      _root_.Aeneas.Std.Result.ok (__t_5 == 49320#u32)
  | .none =>
    match ip with
    | .V6 v6 =>
      let __t_8 ← _root_.Pion.U64.shr v6.high 57#u64
      _root_.Aeneas.Std.Result.ok (__t_8 == 126#u64)
    | .V4 _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::class_points` -/
def class_points (ip : _root_.netaddr.IpAddr) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.disco.is_loopback ip
  let class_bonus ← do
    if __t then
      _root_.Aeneas.Std.Result.ok 50#i64
    else
      let __t_1 ← _root_.disco.is_link_local_unicast ip
      if __t_1 then
        _root_.Aeneas.Std.Result.ok 30#i64
      else
        let __t_2 ← _root_.disco.is_private ip
        _root_.Aeneas.Std.Result.ok (if __t_2 then 20#i64 else 0#i64)
  let __t_5 ← _root_.disco.is6 ip
  _root_.Aeneas.Std.Result.ok (if __t_5 then (_root_.Pion.I64.add class_bonus 10#i64) else class_bonus)

/-- `fn:disco::better_addr` -/
def better_addr (a : _root_.disco.AddrQuality) (b : _root_.disco.AddrQuality) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := b.addr
  match __t with
  | .none =>
    let __t_2 := a.addr
    match __t_2 with
    | .some _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .some bs =>
    let __t_4 := a.addr
    match __t_4 with
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | .some as_ =>
      let __t_6 ← _root_.disco.socket_addr_eq as_ bs
      if __t_6 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        let la := (if a.rtt_ms < 0#i32 then 0#i64 else (_root_.Pion.I32.to_int64 a.rtt_ms))
        let lb := (if b.rtt_ms < 0#i32 then 0#i64 else (_root_.Pion.I32.to_int64 b.rtt_ms))
        let a_points := 0#i64
        let b_points := 0#i64
        let (b_points1, a_points1) ← do
          if ((_root_.Decidable.decide (la > lb)) && (_root_.Decidable.decide (la > 0#i64))) then
            let __t_7 ← _root_.Pion.I64.div (_root_.Pion.I64.mul lb 100#i64) la
            let b_points2 := (_root_.Pion.I64.sub 100#i64 __t_7)
            _root_.Aeneas.Std.Result.ok (b_points2, a_points)
          else
            if lb > 0#i64 then
              let __t_8 ← _root_.Pion.I64.div (_root_.Pion.I64.mul la 100#i64) lb
              let a_points2 := (_root_.Pion.I64.sub 100#i64 __t_8)
              _root_.Aeneas.Std.Result.ok (b_points, a_points2)
            else
              _root_.Aeneas.Std.Result.ok (b_points, a_points)
        let __t_9 ← _root_.netaddr.SocketAddr.ip as_
        let __t_10 ← _root_.disco.class_points __t_9
        let a_points3 := (_root_.Pion.I64.add a_points1 __t_10)
        let __t_11 ← _root_.netaddr.SocketAddr.ip bs
        let __t_12 ← _root_.disco.class_points __t_11
        let b_points3 := (_root_.Pion.I64.add b_points1 __t_12)
        _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (a_points3 <= 1#i64)) && (b_points3 == 0#i64)) then _root_.Bool.false else (_root_.Decidable.decide (a_points3 > b_points3)))

/-- `fn:disco::is_best` -/
def is_best (best : (_root_.Option _root_.netaddr.SocketAddr)) (addr : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match best with
  | .some b =>
    let __t_1 ← _root_.disco.socket_addr_eq b addr
    _root_.Aeneas.Std.Result.ok __t_1
  | .none =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::PeerPathCore::promote` -/
def PeerPathCore.promote (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) («to» : _root_.netaddr.SocketAddr) (rtt : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let «this» := (_root_.disco.AddrQuality.mk (_root_.Option.some «to» : (_root_.Option _root_.netaddr.SocketAddr)) rtt)
  let cur := (_root_.disco.AddrQuality.mk self.best self.best_rtt_ms)
  let __t := self.best
  let untrusted ← do
    match __t with
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | .some _ =>
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (now > self.trust_until_ms))
  let __t_3 ← do
    if untrusted then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.disco.better_addr «this» cur
      _root_.Aeneas.Std.Result.ok __t_2
  let self1 ← do
    if __t_3 then
      let self2 := { self with best := (_root_.Option.some «to» : (_root_.Option _root_.netaddr.SocketAddr)) }
      _root_.Aeneas.Std.Result.ok self2
    else
      _root_.Aeneas.Std.Result.ok self
  let __t_4 ← _root_.disco.is_best self1.best «to»
  if __t_4 then
    let self3 := { self1 with best_rtt_ms := rtt }
    let self4 := { self3 with trust_until_ms := (_root_.Pion.I64.add now self3.timings.trust_udp_for_ms) }
    let self5 := { self4 with last_pong_ms := now }
    _root_.Aeneas.Std.Result.ok self5
  else
    _root_.Aeneas.Std.Result.ok self1

/-- `fn:disco::tx_eq` -/
def tx_eq (a : _root_.disco.TxId) (b : _root_.disco.TxId) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((a.hi == b.hi) && (a.lo == b.lo))

def find_tx_loop0.body (__t : _root_.Aeneas.Std.I32) (sent : (_root_.Pion.Array _root_.disco.SentPing)) (tx : _root_.disco.TxId) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if __i < __t then
    let s ← _root_.Pion.Array.get sent __i
    let i := __i
    let __t_1 ← _root_.disco.tx_eq s.tx tx
    if __t_1 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl i))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def find_tx_loop0 (__t : _root_.Aeneas.Std.I32) (sent : (_root_.Pion.Array _root_.disco.SentPing)) (tx : _root_.disco.TxId) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.disco.find_tx_loop0.body __t sent tx __i) __i

/-- `fn:disco::find_tx` -/
def find_tx (sent : (_root_.Pion.Array _root_.disco.SentPing)) (tx : _root_.disco.TxId) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __i := 0#i32
  let __t ← _root_.Pion.Array.length sent
  let __s ← _root_.disco.find_tx_loop0 __t sent tx __i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr __i1 =>
    _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:disco::PeerPathCore::on_rx_pong` -/
def PeerPathCore.on_rx_pong (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (via : _root_.disco.RxVia) (from_udp : (_root_.Option _root_.netaddr.SocketAddr)) (tx : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let __t ← _root_.disco.tx_from_bytes tx
  match __t with
  | .none =>
    _root_.Aeneas.Std.Result.ok self
  | .some t =>
    let idx ← _root_.disco.find_tx self.in_flight t
    if idx < 0#i32 then
      _root_.Aeneas.Std.Result.ok self
    else
      let sp ← _root_.Pion.Array.get self.in_flight idx
      let __t_3 ← _root_.Pion.Array.length self.in_flight
      let last := (_root_.Pion.I32.sub __t_3 1#i32)
      let self1 ← do
        if idx ≠ last then
          let __t_4 ← _root_.Pion.Array.swap self.in_flight idx last
          let self2 := { self with in_flight := __t_4 }
          _root_.Aeneas.Std.Result.ok self2
        else
          _root_.Aeneas.Std.Result.ok self
      let __t_5 := (_root_.Pion.Array.pop self1.in_flight)
      let self3 := { self1 with in_flight := __t_5.2 }
      let __u := __t_5.1
      let direct ← do
        match via with
        | .Udp =>
          match from_udp with
          | .some _ =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
        | .Derp _ =>
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
      let __t_9 ← do
        if direct then
          let __t_8 ← _root_.disco.find_endpoint self3.endpoints sp.«to»
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_8 >= 0#i32))
        else
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
      if __t_9 then
        let elapsed := (_root_.Pion.I64.sub now sp.at_ms)
        let rtt := (if elapsed > 3600000#i64 then 3600000#i32 else (_root_.Pion.I64.to_int elapsed))
        let self4 ← _root_.disco.PeerPathCore.promote self3 now sp.«to» rtt
        _root_.Aeneas.Std.Result.ok self4
      else
        _root_.Aeneas.Std.Result.ok self3

def PeerPathCore.has_pending_cmm_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.EpState)) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if __i < __t_1 then
    let e ← _root_.Pion.Array.get __t __i
    if e.cmm_need_ping then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.true))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def PeerPathCore.has_pending_cmm_loop0 (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.EpState)) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.disco.PeerPathCore.has_pending_cmm_loop0.body __t_1 __t __i) __i

/-- `fn:disco::PeerPathCore::has_pending_cmm` -/
def PeerPathCore.has_pending_cmm (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := self.endpoints
  let __i := 0#i32
  let __t_1 ← _root_.Pion.Array.length __t
  let __s ← _root_.disco.PeerPathCore.has_pending_cmm_loop0 __t_1 __t __i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr __i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::max_in_flight` -/
def max_in_flight :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 32#i32

/-- `fn:disco::PeerPathCore::ping_endpoint` -/
def PeerPathCore.ping_endpoint (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (idx : _root_.Aeneas.Std.I32) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let ep ← _root_.Pion.Array.get self.endpoints idx
  if ((_root_.Decidable.decide (ep.last_ping_ms >= 0#i64)) && (_root_.Decidable.decide ((_root_.Pion.I64.sub now ep.last_ping_ms) < self.timings.min_ping_interval_ms))) then
    _root_.Aeneas.Std.Result.ok (_root_.Bool.false, self, actions)
  else
    let __t_1 ← _root_.Pion.Array.length self.in_flight
    let __t_2 ← _root_.disco.max_in_flight
    if __t_1 >= __t_2 then
      _root_.Aeneas.Std.Result.ok (_root_.Bool.false, self, actions)
    else
      let __t_3 := (_root_.Pion.Array.pop self.tx_queue)
      let self1 := { self with tx_queue := __t_3.2 }
      let __t_4 := __t_3.1
      match __t_4 with
      | .some t =>
        let tx := t
        let self2 := { self1 with in_flight := (_root_.Pion.Array.push self1.in_flight (_root_.disco.SentPing.mk tx ep.addr now)) }
        let __t_6 := idx
        let __t_7 ← _root_.Pion.Array.set self2.endpoints __t_6 (_root_.disco.EpState.mk ep.addr now ep.in_netmap ep.cmm _root_.Bool.false ep.rx_ping_ms)
        let self3 := { self2 with endpoints := __t_7 }
        let __t_8 ← _root_.disco.tx_to_bytes tx
        let actions1 := (_root_.Pion.Array.push actions (_root_.disco.PathAction.SendPing (_root_.disco.SendTarget.Udp ep.addr) __t_8))
        _root_.Aeneas.Std.Result.ok (_root_.Bool.true, self3, actions1)
      | .none =>
        _root_.Aeneas.Std.Result.ok (_root_.Bool.false, self1, actions)

def PeerPathCore.probe_pending_cmm_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) (now : _root_.Aeneas.Std.I64) (k : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction))) := do
  if k < __t_1 then
    let idx ← _root_.Pion.I32.rem (_root_.Pion.I32.add start k) n
    let __t_3 ← _root_.Pion.Array.length self.in_flight
    let __t_4 ← _root_.disco.max_in_flight
    if __t_3 >= __t_4 then
      let self1 := { self with probe_cursor := idx }
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, self1, actions))
    else
      let __t_5 ← _root_.Pion.Array.get self.endpoints idx
      let (self2, actions1) ← do
        if __t_5.cmm_need_ping then
          let (__u, self3, actions2) ← _root_.disco.PeerPathCore.ping_endpoint self now idx actions
          _root_.Aeneas.Std.Result.ok (self3, actions2)
        else
          _root_.Aeneas.Std.Result.ok (self, actions)
      let k1 := (_root_.Pion.I32.add k 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (k1, self2, actions1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, self, actions))

def PeerPathCore.probe_pending_cmm_loop0 (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) (now : _root_.Aeneas.Std.I64) (k : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) :=
  _root_.Aeneas.Std.loop (fun (k, self, actions) => _root_.disco.PeerPathCore.probe_pending_cmm_loop0.body __t_1 start n now k self actions) (k, self, actions)

/-- `fn:disco::PeerPathCore::probe_pending_cmm` -/
def PeerPathCore.probe_pending_cmm (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let n ← _root_.Pion.Array.length self.endpoints
  if n = 0#i32 then
    _root_.Aeneas.Std.Result.ok (self, actions)
  else
    let self1 ← do
      if ((_root_.Decidable.decide (self.probe_cursor < 0#i32)) || (_root_.Decidable.decide (self.probe_cursor >= n))) then
        let self2 := { self with probe_cursor := 0#i32 }
        _root_.Aeneas.Std.Result.ok self2
      else
        _root_.Aeneas.Std.Result.ok self
    let start := self1.probe_cursor
    let __t_1 := n
    let k := 0#i32
    let (k1, self3, actions1) ← _root_.disco.PeerPathCore.probe_pending_cmm_loop0 __t_1 start n now k self1 actions
    _root_.Aeneas.Std.Result.ok (self3, actions1)

/-- `fn:disco::PeerPathCore::cmm_window_open` -/
def PeerPathCore.cmm_window_open (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (self.last_cmm_ms < 0#i64)) || (_root_.Decidable.decide ((_root_.Pion.I64.sub now self.last_cmm_ms) >= self.timings.call_me_maybe_min_interval_ms)))

def PeerPathCore.probe_round_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) (now : _root_.Aeneas.Std.I64) (k : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) (actions : (_root_.Pion.Array _root_.disco.PathAction)) (sent_any : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction) × _root_.Bool) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction) × _root_.Bool)) := do
  if k < __t_1 then
    let idx ← _root_.Pion.I32.rem (_root_.Pion.I32.add start k) n
    let __t_3 ← _root_.Pion.Array.length self.in_flight
    let __t_4 ← _root_.disco.max_in_flight
    if __t_3 >= __t_4 then
      let self1 := { self with probe_cursor := idx }
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, self1, actions, sent_any))
    else
      let (__t_7, self2, actions1) ← _root_.disco.PeerPathCore.ping_endpoint self now idx actions
      let sent_any1 ← do
        if __t_7 then
          let sent_any2 := _root_.Bool.true
          _root_.Aeneas.Std.Result.ok sent_any2
        else
          _root_.Aeneas.Std.Result.ok sent_any
      let k1 := (_root_.Pion.I32.add k 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (k1, self2, actions1, sent_any1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, self, actions, sent_any))

def PeerPathCore.probe_round_loop0 (__t_1 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) (now : _root_.Aeneas.Std.I64) (k : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) (actions : (_root_.Pion.Array _root_.disco.PathAction)) (sent_any : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction) × _root_.Bool) :=
  _root_.Aeneas.Std.loop (fun (k, self, actions, sent_any) => _root_.disco.PeerPathCore.probe_round_loop0.body __t_1 start n now k self actions sent_any) (k, self, actions, sent_any)

/-- `fn:disco::PeerPathCore::probe_round` -/
def PeerPathCore.probe_round (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let n ← _root_.Pion.Array.length self.endpoints
  let sent_any := _root_.Bool.false
  if n = 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Bool.false, self, actions)
  else
    let self1 ← do
      if ((_root_.Decidable.decide (self.probe_cursor < 0#i32)) || (_root_.Decidable.decide (self.probe_cursor >= n))) then
        let self2 := { self with probe_cursor := 0#i32 }
        _root_.Aeneas.Std.Result.ok self2
      else
        _root_.Aeneas.Std.Result.ok self
    let start := self1.probe_cursor
    let __t_1 := n
    let k := 0#i32
    let (k1, self3, actions1, sent_any1) ← _root_.disco.PeerPathCore.probe_round_loop0 __t_1 start n now k self1 actions sent_any
    _root_.Aeneas.Std.Result.ok (sent_any1, self3, actions1)

def PeerPathCore.on_call_me_maybe_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if i < __t_1 then
    let e ← _root_.Pion.Array.get self.endpoints i
    let __t_3 ← _root_.disco.contains_addr eps e.addr
    let listed ← do
      if __t_3 then
        let __t_4 ← _root_.disco.is_link_local_v6 e.addr
        _root_.Aeneas.Std.Result.ok (!__t_4)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    let __t_6 := i
    let __t_7 ← _root_.Pion.Array.set self.endpoints __t_6 (if (listed && (!e.cmm)) then (_root_.disco.EpState.mk e.addr (-1)#i64 e.in_netmap _root_.Bool.true _root_.Bool.true e.rx_ping_ms) else (_root_.disco.EpState.mk e.addr e.last_ping_ms e.in_netmap listed (e.cmm_need_ping && listed) e.rx_ping_ms))
    let self1 := { self with endpoints := __t_7 }
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, self))

def PeerPathCore.on_call_me_maybe_loop0 (__t_1 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (i, self) => _root_.disco.PeerPathCore.on_call_me_maybe_loop0.body __t_1 eps i self) (i, self)

def PeerPathCore.on_call_me_maybe_loop1.body (__t_9 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if __i < __t_9 then
    let ep ← _root_.Pion.Array.get eps __i
    let __t_10 ← _root_.disco.is_link_local_v6 ep
    let self1 ← do
      if (!__t_10) then
        let self2 ← _root_.disco.PeerPathCore.upsert self ep _root_.Bool.false _root_.Bool.true (-1)#i64
        _root_.Aeneas.Std.Result.ok self2
      else
        _root_.Aeneas.Std.Result.ok self
    let __i1 := (_root_.Pion.I32.add __i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i, self))

def PeerPathCore.on_call_me_maybe_loop1 (__t_9 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (__i, self) => _root_.disco.PeerPathCore.on_call_me_maybe_loop1.body __t_9 eps __i self) (__i, self)

def PeerPathCore.on_call_me_maybe_loop2.body (__t_14 : _root_.Aeneas.Std.I32) (i_1 : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if i_1 < __t_14 then
    let e_1 ← _root_.Pion.Array.get self.endpoints i_1
    let __t_16 := i_1
    let __t_17 ← _root_.Pion.Array.set self.endpoints __t_16 (_root_.disco.EpState.mk e_1.addr (-1)#i64 e_1.in_netmap e_1.cmm e_1.cmm e_1.rx_ping_ms)
    let self1 := { self with endpoints := __t_17 }
    let i_11 := (_root_.Pion.I32.add i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i_1, self))

def PeerPathCore.on_call_me_maybe_loop2 (__t_14 : _root_.Aeneas.Std.I32) (i_1 : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (i_1, self) => _root_.disco.PeerPathCore.on_call_me_maybe_loop2.body __t_14 i_1 self) (i_1, self)

/-- `fn:disco::PeerPathCore::on_call_me_maybe` -/
def PeerPathCore.on_call_me_maybe (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (via_derp : _root_.Bool) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  if (!via_derp) then
    _root_.Aeneas.Std.Result.ok (self, actions)
  else
    let __t ← _root_.Pion.Array.length self.endpoints
    let __t_1 := __t
    let i := 0#i32
    let (i1, self1) ← _root_.disco.PeerPathCore.on_call_me_maybe_loop0 __t_1 eps i self
    let self2 ← _root_.disco.PeerPathCore.prune self1 now
    let __i := 0#i32
    let __t_9 ← _root_.Pion.Array.length eps
    let (__i1, self3) ← _root_.disco.PeerPathCore.on_call_me_maybe_loop1 __t_9 eps __i self2
    let __t_12 ← _root_.disco.PeerPathCore.cmm_window_open self3 now
    if __t_12 then
      let self4 := { self3 with last_cmm_ms := now }
      let self5 := { self4 with last_full_ping_ms := now }
      let __t_13 ← _root_.Pion.Array.length self5.endpoints
      let __t_14 := __t_13
      let i_1 := 0#i32
      let (i_11, self6) ← _root_.disco.PeerPathCore.on_call_me_maybe_loop2 __t_14 i_1 self5
      let (__u, self7, actions1) ← _root_.disco.PeerPathCore.probe_round self6 now actions
      _root_.Aeneas.Std.Result.ok (self7, actions1)
    else
      _root_.Aeneas.Std.Result.ok (self3, actions)

def PeerPathCore.on_network_generation_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) := do
  if i < __t_1 then
    let e ← _root_.Pion.Array.get self.endpoints i
    let __t_3 := i
    let __t_4 ← _root_.Pion.Array.set self.endpoints __t_3 (_root_.disco.EpState.mk e.addr (-1)#i64 e.in_netmap e.cmm _root_.Bool.false e.rx_ping_ms)
    let self1 := { self with endpoints := __t_4 }
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, self))

def PeerPathCore.on_network_generation_loop0 (__t_1 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) :=
  _root_.Aeneas.Std.loop (fun (i, self) => _root_.disco.PeerPathCore.on_network_generation_loop0.body __t_1 i self) (i, self)

/-- `fn:disco::PeerPathCore::on_network_generation` -/
def PeerPathCore.on_network_generation (self : _root_.disco.PeerPathCore) (generation : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  if generation = self.net_gen then
    _root_.Aeneas.Std.Result.ok self
  else
    let self1 := { self with net_gen := generation }
    let self2 := { self1 with in_flight := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.SentPing)) }
    let self3 := { self2 with best := (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) }
    let self4 := { self3 with best_rtt_ms := (-1)#i32 }
    let self5 := { self4 with trust_until_ms := (-1)#i64 }
    let self6 := { self5 with last_pong_ms := (-1)#i64 }
    let self7 := { self6 with last_full_ping_ms := (-1)#i64 }
    let self8 := { self7 with need_probe := _root_.Bool.true }
    let __t ← _root_.Pion.Array.length self8.endpoints
    let __t_1 := __t
    let i := 0#i32
    let (i1, self9) ← _root_.disco.PeerPathCore.on_network_generation_loop0 __t_1 i self8
    _root_.Aeneas.Std.Result.ok self9

/-- `fn:disco::PeerPathCore::session_active` -/
def PeerPathCore.session_active (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (self.last_tx_ms >= 0#i64)) && (_root_.Decidable.decide ((_root_.Pion.I64.sub now self.last_tx_ms) <= self.timings.session_active_timeout_ms)))

/-- `fn:disco::PeerPathCore::ping_addr` -/
def PeerPathCore.ping_addr (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (addr : _root_.netaddr.SocketAddr) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let idx ← _root_.disco.find_endpoint self.endpoints addr
  if idx >= 0#i32 then
    let (__u, self1, actions1) ← _root_.disco.PeerPathCore.ping_endpoint self now idx actions
    _root_.Aeneas.Std.Result.ok (self1, actions1)
  else
    _root_.Aeneas.Std.Result.ok (self, actions)

/-- `fn:disco::PeerPathCore::want_full_ping` -/
def PeerPathCore.want_full_ping (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := self.best
  match __t with
  | .none =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | .some _ =>
    _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (self.last_full_ping_ms < 0#i64)) || (_root_.Decidable.decide (now > self.trust_until_ms))) || ((_root_.Decidable.decide (self.best_rtt_ms > self.timings.good_enough_rtt_ms)) && (_root_.Decidable.decide ((_root_.Pion.I64.sub now self.last_full_ping_ms) >= self.timings.upgrade_interval_ms))))

/-- `fn:disco::PeerPathCore::full_ping` -/
def PeerPathCore.full_ping (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (send_cmm : _root_.Bool) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let self1 := { self with last_full_ping_ms := now }
  let self2 ← _root_.disco.PeerPathCore.prune self1 now
  let (sent_any, self3, actions1) ← _root_.disco.PeerPathCore.probe_round self2 now actions
  let __t_5 ← do
    if sent_any then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_4 ← _root_.Pion.Array.length self3.endpoints
      _root_.Aeneas.Std.Result.ok (__t_4 == 0#i32)
  let self4 ← do
    if __t_5 then
      let self5 := { self3 with need_probe := _root_.Bool.false }
      _root_.Aeneas.Std.Result.ok self5
    else
      _root_.Aeneas.Std.Result.ok self3
  if ((sent_any && send_cmm) && (_root_.Decidable.decide (self4.derp_region > 0#i32))) then
    let actions2 := (_root_.Pion.Array.push actions1 (_root_.disco.PathAction.SendCallMeMaybe self4.derp_region))
    _root_.Aeneas.Std.Result.ok (self4, actions2)
  else
    _root_.Aeneas.Std.Result.ok (self4, actions1)

/-- `fn:disco::PeerPathCore::on_tick` -/
def PeerPathCore.on_tick (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) (actions : (_root_.Pion.Array _root_.disco.PathAction)) :
    _root_.Aeneas.Std.Result (_root_.disco.PeerPathCore × (_root_.Pion.Array _root_.disco.PathAction)) := do
  let __t ← _root_.disco.PeerPathCore.has_pending_cmm self
  let __t_2 ← do
    if __t then
      let __t_1 ← _root_.disco.PeerPathCore.cmm_window_open self now
      _root_.Aeneas.Std.Result.ok __t_1
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  let (self1, actions1) ← do
    if __t_2 then
      let (self2, actions2) ← _root_.disco.PeerPathCore.probe_pending_cmm self now actions
      _root_.Aeneas.Std.Result.ok (self2, actions2)
    else
      _root_.Aeneas.Std.Result.ok (self, actions)
  let __t_5 ← _root_.disco.PeerPathCore.session_active self1 now
  if (!__t_5) then
    _root_.Aeneas.Std.Result.ok (self1, actions1)
  else
    let cur := self1.best
    let (self3, actions3) ← do
      match cur with
      | .some b =>
        let (self4, actions4) ← _root_.disco.PeerPathCore.ping_addr self1 now b actions1
        _root_.Aeneas.Std.Result.ok (self4, actions4)
      | .none =>
        _root_.Aeneas.Std.Result.ok (self1, actions1)
    let __t_8 ← _root_.disco.PeerPathCore.want_full_ping self3 now
    if __t_8 then
      let (self5, actions5) ← _root_.disco.PeerPathCore.full_ping self3 now _root_.Bool.true actions3
      _root_.Aeneas.Std.Result.ok (self5, actions5)
    else
      _root_.Aeneas.Std.Result.ok (self3, actions3)

def queue_has_loop0.body (__t : _root_.Aeneas.Std.I32) (queue : (_root_.Pion.Array _root_.disco.TxId)) (tx : _root_.disco.TxId) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if __i < __t then
    let t ← _root_.Pion.Array.get queue __i
    let __t_1 ← _root_.disco.tx_eq t tx
    if __t_1 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.true))
    else
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont __i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr __i))

def queue_has_loop0 (__t : _root_.Aeneas.Std.I32) (queue : (_root_.Pion.Array _root_.disco.TxId)) (tx : _root_.disco.TxId) (__i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun __i => _root_.disco.queue_has_loop0.body __t queue tx __i) __i

/-- `fn:disco::queue_has` -/
def queue_has (queue : (_root_.Pion.Array _root_.disco.TxId)) (tx : _root_.disco.TxId) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __i := 0#i32
  let __t ← _root_.Pion.Array.length queue
  let __s ← _root_.disco.queue_has_loop0 __t queue tx __i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr __i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def PeerPathCore.add_tx_ids_loop0.body (__t : _root_.Aeneas.Std.I32) (ids : (_root_.Pion.Array _root_.Pion.Bytes)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore) (_root_.Sum _root_.disco.PeerPathCore (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore))) := do
  if __i < __t then
    let b ← _root_.Pion.Array.get ids __i
    let __t_1 ← _root_.Pion.Array.length self.tx_queue
    let __t_2 ← _root_.disco.max_in_flight
    if __t_1 >= __t_2 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl self))
    else
      let __t_3 ← _root_.disco.tx_from_bytes b
      let self1 ← do
        match __t_3 with
        | .some t =>
          let __t_4 ← _root_.disco.queue_has self.tx_queue t
          let __t_6 ← do
            if (!__t_4) then
              let __t_5 ← _root_.disco.find_tx self.in_flight t
              _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_5 < 0#i32))
            else
              _root_.Aeneas.Std.Result.ok _root_.Bool.false
          if __t_6 then
            let self2 := { self with tx_queue := (_root_.Pion.Array.push self.tx_queue t) }
            _root_.Aeneas.Std.Result.ok self2
          else
            _root_.Aeneas.Std.Result.ok self
        | .none =>
          _root_.Aeneas.Std.Result.ok self
      let __i1 := (_root_.Pion.I32.add __i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (__i, self)))

def PeerPathCore.add_tx_ids_loop0 (__t : _root_.Aeneas.Std.I32) (ids : (_root_.Pion.Array _root_.Pion.Bytes)) (__i : _root_.Aeneas.Std.I32) (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.disco.PeerPathCore (_root_.Aeneas.Std.I32 × _root_.disco.PeerPathCore)) :=
  _root_.Aeneas.Std.loop (fun (__i, self) => _root_.disco.PeerPathCore.add_tx_ids_loop0.body __t ids __i self) (__i, self)

/-- `fn:disco::PeerPathCore::add_tx_ids` -/
def PeerPathCore.add_tx_ids (self : _root_.disco.PeerPathCore) (ids : (_root_.Pion.Array _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let __i := 0#i32
  let __t ← _root_.Pion.Array.length ids
  let __s ← _root_.disco.PeerPathCore.add_tx_ids_loop0 __t ids __i self
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (__i1, self1) =>
    _root_.Aeneas.Std.Result.ok self1

def PeerPathCore.expire_loop0.body (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.SentPing)) (now : _root_.Aeneas.Std.I64) (self : _root_.disco.PeerPathCore) (__i : _root_.Aeneas.Std.I32) (kept : (_root_.Pion.Array _root_.disco.SentPing)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing))) := do
  if __i < __t_1 then
    let sp ← _root_.Pion.Array.get __t __i
    let kept1 ← do
      if (_root_.Pion.I64.sub now sp.at_ms) < self.timings.ping_timeout_ms then
        let kept2 := (_root_.Pion.Array.push kept sp)
        _root_.Aeneas.Std.Result.ok kept2
      else
        _root_.Aeneas.Std.Result.ok kept
    let __i1 := (_root_.Pion.I32.add __i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, kept1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i, kept))

def PeerPathCore.expire_loop0 (__t_1 : _root_.Aeneas.Std.I32) (__t : (_root_.Pion.Array _root_.disco.SentPing)) (now : _root_.Aeneas.Std.I64) (self : _root_.disco.PeerPathCore) (__i : _root_.Aeneas.Std.I32) (kept : (_root_.Pion.Array _root_.disco.SentPing)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.disco.SentPing)) :=
  _root_.Aeneas.Std.loop (fun (__i, kept) => _root_.disco.PeerPathCore.expire_loop0.body __t_1 __t now self __i kept) (__i, kept)

/-- `fn:disco::PeerPathCore::expire` -/
def PeerPathCore.expire (self : _root_.disco.PeerPathCore) (now : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let kept := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.SentPing))
  let __t := self.in_flight
  let __i := 0#i32
  let __t_1 ← _root_.Pion.Array.length __t
  let (__i1, kept1) ← _root_.disco.PeerPathCore.expire_loop0 __t_1 __t now self __i kept
  let self1 := { self with in_flight := kept1 }
  let cur := self1.best
  match cur with
  | .some _ =>
    if now > self1.trust_until_ms then
      let self2 := { self1 with best := (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) }
      let self3 := { self2 with best_rtt_ms := (-1)#i32 }
      let self4 := { self3 with need_probe := _root_.Bool.true }
      _root_.Aeneas.Std.Result.ok self4
    else
      _root_.Aeneas.Std.Result.ok self1
  | .none =>
    _root_.Aeneas.Std.Result.ok self1

/-- `fn:disco::PeerPathCore::status` -/
def PeerPathCore.status (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathStatus := do
  let __t ← _root_.Pion.Array.length self.in_flight
  let probing ← do
    if ((_root_.Decidable.decide (__t > 0#i32)) || self.need_probe) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.disco.PeerPathCore.has_pending_cmm self
      _root_.Aeneas.Std.Result.ok __t_1
  let __t_3 := self.best
  match __t_3 with
  | .some b =>
    _root_.Aeneas.Std.Result.ok (_root_.disco.PeerPathStatus.mk _root_.disco.PathKind.Direct (_root_.Option.some b : (_root_.Option _root_.netaddr.SocketAddr)) self.derp_region self.best_rtt_ms self.last_pong_ms probing)
  | .none =>
    let kind := (if self.derp_region > 0#i32 then _root_.disco.PathKind.Derp else _root_.disco.PathKind.None)
    _root_.Aeneas.Std.Result.ok (_root_.disco.PeerPathStatus.mk kind (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) self.derp_region (-1)#i32 self.last_pong_ms probing)

/-- `fn:disco::kind_code` -/
def kind_code (k : _root_.disco.PathKind) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match k with
  | .Direct =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .Derp =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .None =>
    _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:disco::opt_addr_eq` -/
def opt_addr_eq (a : (_root_.Option _root_.netaddr.SocketAddr)) (b : (_root_.Option _root_.netaddr.SocketAddr)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match a with
  | .some x =>
    let __t_1 ← _root_.disco.is_best b x
    _root_.Aeneas.Std.Result.ok __t_1
  | .none =>
    match b with
    | .some _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:disco::same_route` -/
def same_route (a : _root_.disco.PeerPathStatus) (b : _root_.disco.PeerPathStatus) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.disco.kind_code a.path_kind
  let __t_1 ← _root_.disco.kind_code b.path_kind
  if __t = __t_1 then
    let __t_2 ← _root_.disco.opt_addr_eq a.direct_endpoint b.direct_endpoint
    let __t_3 := __t_2
    _root_.Aeneas.Std.Result.ok (__t_3 && (a.derp_region_id == b.derp_region_id))
  else
    let __t_31 := _root_.Bool.false
    _root_.Aeneas.Std.Result.ok (__t_31 && (a.derp_region_id == b.derp_region_id))

/-- `fn:disco::PeerPathCore::step` -/
def PeerPathCore.step (self : _root_.disco.PeerPathCore) (now_ms : _root_.Aeneas.Std.I64) (event : _root_.disco.PathEvent) (tx_ids : (_root_.Pion.Array _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Array _root_.disco.PathAction) × _root_.disco.PeerPathCore) := do
  let self1 ← _root_.disco.PeerPathCore.add_tx_ids self tx_ids
  let now := (if now_ms < self1.clock_ms then self1.clock_ms else now_ms)
  let self2 := { self1 with clock_ms := now }
  let actions := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.PathAction))
  let self3 ← _root_.disco.PeerPathCore.expire self2 now
  let (self4, actions1) ← do
    match event with
    | .Tick =>
      let (self5, actions2) ← _root_.disco.PeerPathCore.on_tick self3 now actions
      _root_.Aeneas.Std.Result.ok (self5, actions2)
    | .NetworkGeneration g =>
      let self6 ← _root_.disco.PeerPathCore.on_network_generation self3 g
      _root_.Aeneas.Std.Result.ok (self6, actions)
    | .SetDerpRegion r =>
      let self7 := { self3 with derp_region := (if r < 0#i32 then 0#i32 else r) }
      _root_.Aeneas.Std.Result.ok (self7, actions)
    | .EndpointsFromNetmap eps =>
      let self8 ← _root_.disco.PeerPathCore.on_netmap self3 now eps
      _root_.Aeneas.Std.Result.ok (self8, actions)
    | .RxPing via src tx =>
      let (self9, actions3) ← _root_.disco.PeerPathCore.on_rx_ping self3 now via src tx actions
      _root_.Aeneas.Std.Result.ok (self9, actions3)
    | .RxPong via_1 from_udp tx_1 _ =>
      let self10 ← _root_.disco.PeerPathCore.on_rx_pong self3 now via_1 from_udp tx_1
      _root_.Aeneas.Std.Result.ok (self10, actions)
    | .RxCallMeMaybe via_derp eps_1 =>
      let (self11, actions4) ← _root_.disco.PeerPathCore.on_call_me_maybe self3 now via_derp eps_1 actions
      _root_.Aeneas.Std.Result.ok (self11, actions4)
    | .RxWireGuardData src_1 =>
      let cur := self3.best
      match cur with
      | .some _ =>
        _root_.Aeneas.Std.Result.ok (self3, actions)
      | .none =>
        let (self12, actions5) ← _root_.disco.PeerPathCore.ping_addr self3 now src_1 actions
        _root_.Aeneas.Std.Result.ok (self12, actions5)
    | .TxActivity =>
      let self13 := { self3 with last_tx_ms := now }
      let cur_1 := self13.best
      match cur_1 with
      | .some _ =>
        _root_.Aeneas.Std.Result.ok (self13, actions)
      | .none =>
        let (self14, actions6) ← _root_.disco.PeerPathCore.full_ping self13 now _root_.Bool.true actions
        _root_.Aeneas.Std.Result.ok (self14, actions6)
  let st ← _root_.disco.PeerPathCore.status self4
  let __t_16 ← _root_.disco.same_route st self4.announced
  if (!__t_16) then
    let actions7 := (_root_.Pion.Array.push actions1 (_root_.disco.PathAction.SetBestPath st))
    let self15 := { self4 with announced := st }
    _root_.Aeneas.Std.Result.ok (actions7, self15)
  else
    _root_.Aeneas.Std.Result.ok (actions1, self4)

/-- `fn:disco::max_actions_per_step` -/
def max_actions_per_step :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.disco.max_in_flight
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t 3#i32)

/-- `fn:disco::Timings::tailscale_default` -/
def Timings.tailscale_default :
    _root_.Aeneas.Std.Result _root_.disco.Timings := do
  _root_.Aeneas.Std.Result.ok (_root_.disco.Timings.mk 5000#i64 5000#i64 6500#i64 45000#i64 60000#i64 5#i32 45000#i64 1000#i64)

/-- `fn:disco::no_path_status` -/
def no_path_status :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathStatus := do
  _root_.Aeneas.Std.Result.ok (_root_.disco.PeerPathStatus.mk _root_.disco.PathKind.None (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) 0#i32 (-1)#i32 (-1)#i64 _root_.Bool.false)

/-- `fn:disco::PeerPathCore::new` -/
def PeerPathCore.new (timings : _root_.disco.Timings) :
    _root_.Aeneas.Std.Result _root_.disco.PeerPathCore := do
  let __t ← _root_.disco.no_path_status
  _root_.Aeneas.Std.Result.ok (_root_.disco.PeerPathCore.mk timings 0#i64 0#i32 0#i32 (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.EpState)) (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.TxId)) 0#i32 (-1)#i64 (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.disco.SentPing)) (_root_.Option.none : (_root_.Option _root_.netaddr.SocketAddr)) (-1)#i32 (-1)#i64 (-1)#i64 (-1)#i64 (-1)#i64 _root_.Bool.false __t)

/-- `fn:disco::PeerPathStatus::eq` -/
def PeerPathStatus.eq (self : _root_.disco.PeerPathStatus) (other : _root_.disco.PeerPathStatus) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.disco.same_route self other
  _root_.Aeneas.Std.Result.ok (((__t && (self.rtt_ms == other.rtt_ms)) && (self.last_pong_ms == other.last_pong_ms)) && (self.probing == other.probing))

/-- `fn:disco::PeerPathCore::in_flight_count` -/
def PeerPathCore.in_flight_count (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Array.length self.in_flight
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:disco::PeerPathCore::queued_tx_count` -/
def PeerPathCore.queued_tx_count (self : _root_.disco.PeerPathCore) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Array.length self.tx_queue
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:disco::magic_len` -/
def magic_len :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 6#i32

/-- `fn:disco::header_len` -/
def header_len :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 62#i32

/-- `fn:disco::min_envelope_len` -/
def min_envelope_len :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 78#i32

/-- `fn:disco::max_padding` -/
def max_padding :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok 65535#i32

/-- `fn:disco::magic_byte` -/
def magic_byte (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if i = 0#i32 then 84#i32 else (if i = 1#i32 then 83#i32 else (if i = 2#i32 then 240#i32 else (if i = 3#i32 then 159#i32 else (if i = 4#i32 then 146#i32 else 172#i32)))))

def looks_like_disco_loop0.body (pkt : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < 6#i32 then
    let __t_2 ← _root_.Pion.Bytes.get pkt i
    let __t_3 ← _root_.disco.magic_byte i
    if (_root_.Pion.U8.to_int __t_2) ≠ __t_3 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def looks_like_disco_loop0 (pkt : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.disco.looks_like_disco_loop0.body pkt i) i

/-- `fn:disco::looks_like_disco` -/
def looks_like_disco (pkt : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.Bytes.length pkt
  let __t_1 ← _root_.disco.header_len
  if __t < __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let i := 0#i32
    let __s ← _root_.disco.looks_like_disco_loop0 pkt i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

def copy_range_loop0.body (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t then
    let __t_1 := i
    let __t_2 ← _root_.Pion.Bytes.get src (_root_.Pion.I32.add start i)
    let out1 ← _root_.Pion.Bytes.set out __t_1 __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def copy_range_loop0 (__t : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.disco.copy_range_loop0.body __t src start i out) (i, out)

/-- `fn:disco::copy_range` -/
def copy_range (src : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out := (_root_.Pion.Bytes.new len)
  let __t := len
  let i := 0#i32
  let (i1, out1) ← _root_.disco.copy_range_loop0 __t src start i out
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:disco::envelope_source` -/
def envelope_source (pkt : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Pion.Bytes) := do
  let __t ← _root_.disco.looks_like_disco pkt
  if __t then
    let __t_1 ← _root_.disco.copy_range pkt 6#i32 32#i32
    _root_.Aeneas.Std.Result.ok (_root_.Option.some __t_1 : (_root_.Option _root_.Pion.Bytes))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))

def all_zero_loop0.body (__t : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t then
    let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start i)
    if (_root_.Pion.U8.to_int __t_1) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def all_zero_loop0 (__t : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.disco.all_zero_loop0.body __t b start i) i

/-- `fn:disco::all_zero` -/
def all_zero (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := len
  let i := 0#i32
  let __s ← _root_.disco.all_zero_loop0 __t b start i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true

def be64_loop0.body (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if i < 8#i32 then
    let __t ← _root_.Pion.U64.shl v 8#u64
    let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start i)
    let v1 := (_root_.Pion.U64.bor __t (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_1))))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, v1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, v))

def be64_loop0 (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (i, v) => _root_.disco.be64_loop0.body b start i v) (i, v)

/-- `fn:disco::be64` -/
def be64 (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let v := 0#u64
  let i := 0#i32
  let (i1, v1) ← _root_.disco.be64_loop0 b start i v
  _root_.Aeneas.Std.Result.ok v1

def put_be64_loop0.body (start : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 8#i32 then
    let __t := (_root_.Pion.I32.add start i)
    let __t_1 ← _root_.Pion.U64.shr_i32 v (_root_.Pion.I32.sub 56#i32 (_root_.Pion.I32.mul 8#i32 i))
    let out1 ← _root_.Pion.Bytes.set out __t (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_1 255#u64)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def put_be64_loop0 (start : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.disco.put_be64_loop0.body start v i out) (i, out)

/-- `fn:disco::put_be64` -/
def put_be64 (out : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (v : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let i := 0#i32
  let (i1, out1) ← _root_.disco.put_be64_loop0 start v i out
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:disco::read_addr_port` -/
def read_addr_port (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.netaddr.SocketAddr) := do
  let high ← _root_.disco.be64 b start
  let low ← _root_.disco.be64 b (_root_.Pion.I32.add start 8#i32)
  let __t_2 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 16#i32)
  let __t_3 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_2) 8#i32
  let __t_4 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 17#i32)
  let port := (_root_.Pion.I32.to_uint (_root_.Pion.I32.bor __t_3 (_root_.Pion.U8.to_int __t_4)))
  let __t_6 ← do
    if high = 0#u64 then
      let __t_5 ← _root_.Pion.U64.shr low 32#u64
      _root_.Aeneas.Std.Result.ok (__t_5 == 65535#u64)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  let ip := (if __t_6 then (_root_.netaddr.IpAddr.V4 (_root_.netaddr.Ipv4Addr.mk (_root_.Pion.U64.to_uint (_root_.Pion.U64.band low 4294967295#u64)))) else (_root_.netaddr.IpAddr.V6 (_root_.netaddr.Ipv6Addr.mk high low)))
  let __t_7 ← _root_.netaddr.SocketAddr.new ip port
  _root_.Aeneas.Std.Result.ok __t_7

/-- `fn:disco::write_addr_port` -/
def write_addr_port (out : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (sa : _root_.netaddr.SocketAddr) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.netaddr.SocketAddr.ip sa
  let out1 ← do
    match __t with
    | .V4 v4 =>
      let out2 ← _root_.disco.put_be64 out start 0#u64
      let out3 ← _root_.disco.put_be64 out2 (_root_.Pion.I32.add start 8#i32) (_root_.Pion.U64.bor 281470681743360#u64 (_root_.Pion.U32.to_uint64 v4.bits))
      _root_.Aeneas.Std.Result.ok out3
    | .V6 v6 =>
      let out4 ← _root_.disco.put_be64 out start v6.high
      let out5 ← _root_.disco.put_be64 out4 (_root_.Pion.I32.add start 8#i32) v6.low
      _root_.Aeneas.Std.Result.ok out5
  let __t_5 ← _root_.netaddr.SocketAddr.port sa
  let port := (_root_.Pion.U32.to_int __t_5)
  let __t_6 := (_root_.Pion.I32.add start 16#i32)
  let __t_7 ← _root_.Pion.I32.shr port 8#i32
  let out6 ← _root_.Pion.Bytes.set out1 __t_6 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_7 255#i32))
  let __t_9 := (_root_.Pion.I32.add start 17#i32)
  let out7 ← _root_.Pion.Bytes.set out6 __t_9 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band port 255#i32))
  _root_.Aeneas.Std.Result.ok out7

/-- `fn:disco::parse_ping` -/
def parse_ping (p : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError) := do
  let __t ← _root_.Pion.Bytes.length p
  let n := (_root_.Pion.I32.sub __t 2#i32)
  if n < 12#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.disco.DiscoError.Short : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
  else
    let tx ← _root_.disco.copy_range p 2#i32 12#i32
    let __t_3 ← do
      if (_root_.Pion.I32.sub n 12#i32) >= 32#i32 then
        let __t_2 ← _root_.disco.all_zero p 14#i32 32#i32
        _root_.Aeneas.Std.Result.ok (!__t_2)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    if __t_3 then
      let __t_4 ← _root_.disco.copy_range p 14#i32 32#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.disco.Message.Ping tx (_root_.Option.some __t_4 : (_root_.Option _root_.Pion.Bytes)) (_root_.Pion.I32.sub n 44#i32)) : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.disco.Message.Ping tx (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)) (_root_.Pion.I32.sub n 12#i32)) : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))

/-- `fn:disco::parse_pong` -/
def parse_pong (p : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError) := do
  let __t ← _root_.Pion.Bytes.length p
  if (_root_.Pion.I32.sub __t 2#i32) < 30#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.disco.DiscoError.Short : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
  else
    let __t_1 ← _root_.disco.read_addr_port p 14#i32
    match __t_1 with
    | .some src =>
      let __t_3 ← _root_.disco.copy_range p 2#i32 12#i32
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.disco.Message.Pong __t_3 src) : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
    | .none =>
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.disco.DiscoError.InvalidLength : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))

def parse_call_me_maybe_loop0.body (p : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.netaddr.SocketAddr)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.netaddr.SocketAddr))) := do
  let __t_5 ← _root_.Pion.Bytes.length p
  if off < __t_5 then
    let __t_6 ← _root_.disco.read_addr_port p off
    let eps1 ← do
      match __t_6 with
      | .some ep =>
        let eps2 := (_root_.Pion.Array.push eps ep)
        _root_.Aeneas.Std.Result.ok eps2
      | .none =>
        _root_.Aeneas.Std.Result.ok eps
    let off1 := (_root_.Pion.I32.add off 18#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (off1, eps1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (off, eps))

def parse_call_me_maybe_loop0 (p : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.netaddr.SocketAddr)) :=
  _root_.Aeneas.Std.loop (fun (off, eps) => _root_.disco.parse_call_me_maybe_loop0.body p off eps) (off, eps)

/-- `fn:disco::parse_call_me_maybe` -/
def parse_call_me_maybe (p : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.disco.Message := do
  let __t ← _root_.Pion.Bytes.length p
  let n := (_root_.Pion.I32.sub __t 2#i32)
  let eps := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.netaddr.SocketAddr))
  let __t_2 ← do
    if n = 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.I32.rem n 18#i32
      _root_.Aeneas.Std.Result.ok (__t_1 != 0#i32)
  let __t_4 ← do
    if __t_2 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_3 ← _root_.Pion.Bytes.get p 1#i32
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_3) != 0#i32)
  if __t_4 then
    _root_.Aeneas.Std.Result.ok (_root_.disco.Message.CallMeMaybe eps)
  else
    let off := 2#i32
    let (off1, eps1) ← _root_.disco.parse_call_me_maybe_loop0 p off eps
    _root_.Aeneas.Std.Result.ok (_root_.disco.Message.CallMeMaybe eps1)

/-- `fn:disco::parse_message` -/
def parse_message (body : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError) := do
  let __t ← _root_.Pion.Bytes.length body
  if __t < 2#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.disco.DiscoError.Short : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
  else
    let __t_1 ← _root_.Pion.Bytes.get body 0#i32
    let t := (_root_.Pion.U8.to_int __t_1)
    if t = 1#i32 then
      let __t_2 ← _root_.disco.parse_ping body
      _root_.Aeneas.Std.Result.ok __t_2
    else
      if t = 2#i32 then
        let __t_3 ← _root_.disco.parse_pong body
        _root_.Aeneas.Std.Result.ok __t_3
      else
        if t = 3#i32 then
          let __t_4 ← _root_.disco.parse_call_me_maybe body
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok __t_4 : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))
        else
          let __t_5 ← _root_.Pion.Bytes.get body 0#i32
          let __t_6 ← _root_.Pion.Bytes.get body 1#i32
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.disco.Message.Unknown __t_5 __t_6) : (_root_.Pion.Res _root_.disco.Message _root_.disco.DiscoError))

/-- `fn:disco::clamp_padding` -/
def clamp_padding (p : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if p < 0#i32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let __t ← _root_.disco.max_padding
    if p > __t then
      let __t_1 ← _root_.disco.max_padding
      _root_.Aeneas.Std.Result.ok __t_1
    else
      _root_.Aeneas.Std.Result.ok p

def copy_into_loop0.body (__t_3 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < __t_3 then
    let __t_4 := (_root_.Pion.I32.add start i)
    let __t_5 ← _root_.Pion.Bytes.get src i
    let out1 ← _root_.Pion.Bytes.set out __t_4 __t_5
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def copy_into_loop0 (__t_3 : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.disco.copy_into_loop0.body __t_3 start src i out) (i, out)

/-- `fn:disco::copy_into` -/
def copy_into (out : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.Bytes.length src
  let n ← do
    if __t < len then
      let __t_1 ← _root_.Pion.Bytes.length src
      _root_.Aeneas.Std.Result.ok __t_1
    else
      _root_.Aeneas.Std.Result.ok len
  let __t_3 := n
  let i := 0#i32
  let (i1, out1) ← _root_.disco.copy_into_loop0 __t_3 start src i out
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:disco::usable_node_key` -/
def usable_node_key (nk : (_root_.Option _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match nk with
  | .some k =>
    let __t_1 ← _root_.Pion.Bytes.length k
    if __t_1 = 32#i32 then
      let __t_2 ← _root_.disco.all_zero k 0#i32 32#i32
      _root_.Aeneas.Std.Result.ok (!__t_2)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .none =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def encode_message_loop0.body (__t_11 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (out_2 : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if __i < __t_11 then
    let ep ← _root_.Pion.Array.get eps __i
    let i := __i
    let out_21 ← _root_.disco.write_addr_port out_2 (_root_.Pion.I32.add 2#i32 (_root_.Pion.I32.mul 18#i32 i)) ep
    let __i1 := (_root_.Pion.I32.add __i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (__i1, out_21))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (__i, out_2))

def encode_message_loop0 (__t_11 : _root_.Aeneas.Std.I32) (eps : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (__i : _root_.Aeneas.Std.I32) (out_2 : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (__i, out_2) => _root_.disco.encode_message_loop0.body __t_11 eps __i out_2) (__i, out_2)

/-- `fn:disco::encode_message` -/
def encode_message (msg : _root_.disco.Message) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  match msg with
  | .Ping tx nk padding =>
    let has_key ← _root_.disco.usable_node_key nk
    let key_len := (if has_key then 32#i32 else 0#i32)
    let __t_2 ← _root_.disco.clamp_padding padding
    let out := (_root_.Pion.Bytes.new (_root_.Pion.I32.add (_root_.Pion.I32.add 14#i32 key_len) __t_2))
    let out1 ← _root_.Pion.Bytes.set out 0#i32 (_root_.Pion.I32.to_byte 1#i32)
    let out2 ← _root_.disco.copy_into out1 2#i32 tx 12#i32
    if has_key then
      match nk with
      | .some k =>
        let out3 ← _root_.disco.copy_into out2 14#i32 k 32#i32
        _root_.Aeneas.Std.Result.ok out3
      | .none =>
        _root_.Aeneas.Std.Result.ok out2
    else
      _root_.Aeneas.Std.Result.ok out2
  | .Pong tx_1 src =>
    let out_1 := (_root_.Pion.Bytes.new 32#i32)
    let out_11 ← _root_.Pion.Bytes.set out_1 0#i32 (_root_.Pion.I32.to_byte 2#i32)
    let out_12 ← _root_.disco.copy_into out_11 2#i32 tx_1 12#i32
    let out_13 ← _root_.disco.write_addr_port out_12 14#i32 src
    _root_.Aeneas.Std.Result.ok out_13
  | .CallMeMaybe eps =>
    let __t_9 ← _root_.Pion.Array.length eps
    let out_2 := (_root_.Pion.Bytes.new (_root_.Pion.I32.add 2#i32 (_root_.Pion.I32.mul 18#i32 __t_9)))
    let out_21 ← _root_.Pion.Bytes.set out_2 0#i32 (_root_.Pion.I32.to_byte 3#i32)
    let __i := 0#i32
    let __t_11 ← _root_.Pion.Array.length eps
    let (__i1, out_22) ← _root_.disco.encode_message_loop0 __t_11 eps __i out_21
    _root_.Aeneas.Std.Result.ok out_22
  | .Unknown t v =>
    let out_3 := (_root_.Pion.Bytes.new 2#i32)
    let out_31 ← _root_.Pion.Bytes.set out_3 0#i32 t
    let out_32 ← _root_.Pion.Bytes.set out_31 1#i32 v
    _root_.Aeneas.Std.Result.ok out_32

/-- `fn:disco::Message::is_wire_valid` -/
def Message.is_wire_valid (self : _root_.disco.Message) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match self with
  | .Ping tx nk padding =>
    let key_ok ← do
      match nk with
      | .some _ =>
        let __t_2 ← _root_.disco.usable_node_key nk
        _root_.Aeneas.Std.Result.ok __t_2
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
    let __t_3 ← _root_.Pion.Bytes.length tx
    if (((__t_3 == 12#i32) && key_ok) && (_root_.Decidable.decide (padding >= 0#i32))) then
      let __t_4 ← _root_.disco.max_padding
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (padding <= __t_4))
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Pong tx_1 _ =>
    let __t_6 ← _root_.Pion.Bytes.length tx_1
    _root_.Aeneas.Std.Result.ok (__t_6 == 12#i32)
  | .CallMeMaybe eps =>
    let __t_7 ← _root_.Pion.Array.length eps
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_7 <= 3640#i32))
  | .Unknown _ _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:disco::opt_bytes_eq` -/
def opt_bytes_eq (a : (_root_.Option _root_.Pion.Bytes)) (b : (_root_.Option _root_.Pion.Bytes)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match a with
  | .some x =>
    match b with
    | .some y =>
      _root_.Aeneas.Std.Result.ok (x == y)
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .none =>
    match b with
    | .some _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

def Message.eq_loop0.body (__t_11 : _root_.Aeneas.Std.I32) (e1 : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (e2 : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < __t_11 then
    let __t_12 ← _root_.Pion.Array.get e1 i
    let __t_13 ← _root_.Pion.Array.get e2 i
    let __t_14 ← _root_.disco.socket_addr_eq __t_12 __t_13
    if (!__t_14) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def Message.eq_loop0 (__t_11 : _root_.Aeneas.Std.I32) (e1 : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (e2 : (_root_.Pion.Array _root_.netaddr.SocketAddr)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.disco.Message.eq_loop0.body __t_11 e1 e2 i) i

/-- `fn:disco::Message::eq` -/
def Message.eq (self : _root_.disco.Message) (other : _root_.disco.Message) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match self with
  | .Ping t1 k1 p1 =>
    match other with
    | .Ping t2 k2 p2 =>
      if (t1 == t2) then
        let __t_2 ← _root_.disco.opt_bytes_eq k1 k2
        let __t_3 := __t_2
        _root_.Aeneas.Std.Result.ok (__t_3 && (p1 == p2))
      else
        let __t_31 := _root_.Bool.false
        _root_.Aeneas.Std.Result.ok (__t_31 && (p1 == p2))
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Pong t1_1 s1 =>
    match other with
    | .Pong t2_1 s2 =>
      if (t1_1 == t2_1) then
        let __t_5 ← _root_.disco.socket_addr_eq s1 s2
        _root_.Aeneas.Std.Result.ok __t_5
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .CallMeMaybe e1 =>
    match other with
    | .CallMeMaybe e2 =>
      let __t_8 ← _root_.Pion.Array.length e1
      let __t_9 ← _root_.Pion.Array.length e2
      if __t_8 ≠ __t_9 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        let __t_10 ← _root_.Pion.Array.length e1
        let __t_11 := __t_10
        let i := 0#i32
        let __s ← _root_.disco.Message.eq_loop0 __t_11 e1 e2 i
        match __s with
        | .inl __r => _root_.Aeneas.Std.Result.ok __r
        | .inr i1 =>
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  | .Unknown t1_2 v1 =>
    match other with
    | .Unknown t2_2 v2 =>
      _root_.Aeneas.Std.Result.ok ((t1_2 == t2_2) && (v1 == v2))
    | _ =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

end disco
