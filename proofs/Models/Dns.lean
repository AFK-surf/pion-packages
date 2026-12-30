/- Models of functions of the package `dns`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Dns
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace dns

def svc_header_truncated : _root_.Aeneas.Std.I32 := (-1)#i32

def svc_key_invalid : _root_.Aeneas.Std.I32 := (-2)#i32

def svc_key_order : _root_.Aeneas.Std.I32 := (-3)#i32

def svc_value_truncated : _root_.Aeneas.Std.I32 := (-4)#i32

def svc_params_ok : _root_.Aeneas.Std.I32 := 0#i32

/-- `fn:dns::unpack_header_qr` -/
def unpack_header_qr (b2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band b2 128#i32) != 0#i32)

/-- `fn:dns::b64url_val` -/
def b64url_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.sub c 65#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) then (_root_.Pion.I32.sub c 71#i32) else (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.add c 4#i32) else (if c = 45#i32 then 62#i32 else (if c = 95#i32 then 63#i32 else (-1)#i32)))))

/-- `fn:dns::doq_wire_length_valid` -/
def doq_wire_length_valid (wire_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (wire_len >= 12#i32)) && (_root_.Decidable.decide (wire_len <= 65535#i32)))

/-- `fn:dns::doq_message_id_zero` -/
def doq_message_id_zero (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((b0 == 0#i32) && (b1 == 0#i32))

/-- `fn:dns::is_u32` -/
def is_u32 (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (v >= 0#i64)) && (_root_.Decidable.decide (v <= 4294967295#i64)))

/-- `fn:dns::pack_header_flags_hi` -/
def pack_header_flags_hi (qr : _root_.Bool) (opcode : _root_.Aeneas.Std.I32) (aa : _root_.Bool) (tc : _root_.Bool) (rd : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band opcode 15#i32) 3#i32
  let __t_1 := (_root_.Pion.I32.bor (if qr then 128#i32 else 0#i32) __t)
  let __t_2 := (_root_.Pion.I32.bor __t_1 (if aa then 4#i32 else 0#i32))
  let __t_3 := (_root_.Pion.I32.bor __t_2 (if tc then 2#i32 else 0#i32))
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_3 (if rd then 1#i32 else 0#i32))

/-- `fn:dns::edns_pack_ttl` -/
def edns_pack_ttl (ext_rcode : _root_.Aeneas.Std.I32) (version : _root_.Aeneas.Std.I32) (dnssec_ok : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let do_bit := (if dnssec_ok then 32768#i64 else 0#i64)
  let __t ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band ext_rcode 255#i32)) 24#i32
  let __t_1 ← _root_.Pion.I64.shl_i32 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band version 255#i32)) 16#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor (_root_.Pion.I64.bor __t __t_1) do_bit)

/-- `fn:dns::edns_ttl_ext_rcode` -/
def edns_ttl_ext_rcode (ttl : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I64.shr_i32 ttl 24#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int (_root_.Pion.I64.band __t 255#i64))

/-- `fn:dns::combine_extended_rcode` -/
def combine_extended_rcode (ext_rcode : _root_.Aeneas.Std.I32) (hdr_rcode : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band ext_rcode 255#i32) 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t (_root_.Pion.I32.band hdr_rcode 15#i32))

/-- `fn:dns::svc_key_recognized` -/
def svc_key_recognized (key : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (key >= 1#i32)) && (_root_.Decidable.decide (key <= 6#i32)))

/-- `fn:dns::min_ttl` -/
def min_ttl (current : _root_.Aeneas.Std.I64) (ttl : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let ttl_1 := (if ttl > 2147483647#i64 then 0#i64 else ttl)
  _root_.Aeneas.Std.Result.ok (if ttl_1 < current then ttl_1 else current)

/-- `fn:dns::hex_val` -/
def hex_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (-1)#i32)))

/-- `fn:dns::ascii_lower_byte` -/
def ascii_lower_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32))) then (_root_.Pion.I32.add b 32#i32) else b)

/-- `fn:dns::svc_u16` -/
def svc_u16 (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.get buf pos
  let __t_1 ← _root_.Pion.Bytes.get buf (_root_.Pion.I32.add pos 1#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.U8.to_int __t) 256#i32) (_root_.Pion.U8.to_int __t_1))

/-- `fn:dns::svc_param_end` -/
def svc_param_end (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (prev_key : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.I32.sub «end» pos) < 4#i32 then
    _root_.Aeneas.Std.Result.ok _root_.dns.svc_header_truncated
  else
    let key ← _root_.dns.svc_u16 buf pos
    if key = 65535#i32 then
      _root_.Aeneas.Std.Result.ok _root_.dns.svc_key_invalid
    else
      if key <= prev_key then
        _root_.Aeneas.Std.Result.ok _root_.dns.svc_key_order
      else
        let len ← _root_.dns.svc_u16 buf (_root_.Pion.I32.add pos 2#i32)
        if len > (_root_.Pion.I32.sub (_root_.Pion.I32.sub «end» pos) 4#i32) then
          _root_.Aeneas.Std.Result.ok _root_.dns.svc_value_truncated
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add pos 4#i32) len)

def check_svc_params_loop0.body («end» : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (prev_key : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if pos < «end» then
    let next ← _root_.dns.svc_param_end buf pos «end» prev_key
    if next < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl next))
    else
      let prev_key1 ← _root_.dns.svc_u16 buf pos
      let pos1 := next
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, prev_key1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (pos, prev_key)))

def check_svc_params_loop0 («end» : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) (prev_key : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (pos, prev_key) => _root_.dns.check_svc_params_loop0.body «end» buf pos prev_key) (pos, prev_key)

/-- `fn:dns::check_svc_params` -/
def check_svc_params (buf : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (start > «end»))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length buf
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.dns.svc_header_truncated
  else
    let pos := start
    let prev_key := (-1)#i32
    let __s ← _root_.dns.check_svc_params_loop0 «end» buf pos prev_key
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (pos1, prev_key1) =>
      _root_.Aeneas.Std.Result.ok _root_.dns.svc_params_ok

end dns
