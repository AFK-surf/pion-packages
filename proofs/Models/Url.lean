/- Models of functions of the package `url`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Url
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace url

/-- Pion `url::Ipv4Addr`. -/
abbrev Ipv4Addr := _root_.Pt.url.Ipv4Addr
@[match_pattern] abbrev Ipv4Addr.mk := @_root_.Pt.url.Ipv4Addr.mk

/-- Pion `url::Ipv6Addr`. -/
abbrev Ipv6Addr := _root_.Pt.url.Ipv6Addr
@[match_pattern] abbrev Ipv6Addr.mk := @_root_.Pt.url.Ipv6Addr.mk

/-- `fn:url::puny_threshold` -/
def puny_threshold (k : _root_.Aeneas.Std.I64) (bias : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if k <= bias then 1#i64 else (if k >= (_root_.Pion.I64.add bias 26#i64) then 26#i64 else (_root_.Pion.I64.sub k bias)))

/-- `fn:url::puny_encode_digit` -/
def puny_encode_digit (d : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (if d < 26#i64 then (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 97#i32 (_root_.Pion.I64.to_int d))) else (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 48#i32 (_root_.Pion.I64.to_int (_root_.Pion.I64.sub d 26#i64)))))

/-- `fn:url::puny_decode_digit` -/
def puny_decode_digit (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32))) then (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub b 97#i32)) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32))) then (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub b 65#i32)) else (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add (_root_.Pion.I32.sub b 48#i32) 26#i32)) else (-1)#i64)))

/-- `fn:url::encode_byte_mask` -/
def encode_byte_mask (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let m := 0#i32
  let is_ctrl := ((_root_.Decidable.decide (b <= 31#i32)) || (_root_.Decidable.decide (b > 126#i32)))
  let m1 ← do
    if is_ctrl then
      let m2 := (_root_.Pion.I32.bor m 1#i32)
      _root_.Aeneas.Std.Result.ok m2
    else
      _root_.Aeneas.Std.Result.ok m
  let is_frag := (((((is_ctrl || (b == 32#i32)) || (b == 34#i32)) || (b == 60#i32)) || (b == 62#i32)) || (b == 96#i32))
  let m3 ← do
    if is_frag then
      let m4 := (_root_.Pion.I32.bor m1 2#i32)
      _root_.Aeneas.Std.Result.ok m4
    else
      _root_.Aeneas.Std.Result.ok m1
  let is_query := (((((is_ctrl || (b == 32#i32)) || (b == 34#i32)) || (b == 35#i32)) || (b == 60#i32)) || (b == 62#i32))
  let m5 ← do
    if is_query then
      let m6 := (_root_.Pion.I32.bor m3 4#i32)
      _root_.Aeneas.Std.Result.ok m6
    else
      _root_.Aeneas.Std.Result.ok m3
  let is_squery := (is_query || (b == 39#i32))
  let m7 ← do
    if is_squery then
      let m8 := (_root_.Pion.I32.bor m5 8#i32)
      _root_.Aeneas.Std.Result.ok m8
    else
      _root_.Aeneas.Std.Result.ok m5
  let is_path := (((((is_query || (b == 63#i32)) || (b == 94#i32)) || (b == 96#i32)) || (b == 123#i32)) || (b == 125#i32))
  let m9 ← do
    if is_path then
      let m10 := (_root_.Pion.I32.bor m7 16#i32)
      _root_.Aeneas.Std.Result.ok m10
    else
      _root_.Aeneas.Std.Result.ok m7
  let is_userinfo := (((((((((is_path || (b == 47#i32)) || (b == 58#i32)) || (b == 59#i32)) || (b == 61#i32)) || (b == 64#i32)) || (b == 91#i32)) || (b == 92#i32)) || (b == 93#i32)) || (b == 124#i32))
  let m11 ← do
    if is_userinfo then
      let m12 := (_root_.Pion.I32.bor m9 32#i32)
      _root_.Aeneas.Std.Result.ok m12
    else
      _root_.Aeneas.Std.Result.ok m9
  let is_comp := (((((is_userinfo || (b == 36#i32)) || (b == 37#i32)) || (b == 38#i32)) || (b == 43#i32)) || (b == 44#i32))
  let m13 ← do
    if is_comp then
      let m14 := (_root_.Pion.I32.bor m11 64#i32)
      _root_.Aeneas.Std.Result.ok m14
    else
      _root_.Aeneas.Std.Result.ok m11
  let is_form_safe := (((((((b == 42#i32) || (b == 45#i32)) || (b == 46#i32)) || ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32)))) || ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32)))) || (b == 95#i32)) || ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32))))
  if (!is_form_safe) then
    let m15 := (_root_.Pion.I32.bor m13 128#i32)
    _root_.Aeneas.Std.Result.ok m15
  else
    _root_.Aeneas.Std.Result.ok m13

/-- `fn:url::Ipv4Addr::new` -/
def Ipv4Addr.new (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) (c : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.url.Ipv4Addr := do
  let __t ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.I32.band a 255#i32)) 24#u32
  let __t_1 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.I32.band b 255#i32)) 16#u32
  let __t_2 ← _root_.Pion.U32.shl (_root_.Pion.I32.to_uint (_root_.Pion.I32.band c 255#i32)) 8#u32
  let bits := (_root_.Pion.U32.bor (_root_.Pion.U32.bor (_root_.Pion.U32.bor __t __t_1) __t_2) (_root_.Pion.I32.to_uint (_root_.Pion.I32.band d 255#i32)))
  _root_.Aeneas.Std.Result.ok (_root_.url.Ipv4Addr.mk bits)

/-- `fn:url::Ipv4Addr::octets` -/
def Ipv4Addr.octets (self : _root_.url.Ipv4Addr) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) := do
  let __t ← _root_.Pion.U32.shr self.bits 24#u32
  let __t_1 ← _root_.Pion.U32.shr self.bits 16#u32
  let __t_2 ← _root_.Pion.U32.shr self.bits 8#u32
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.U32.to_int (_root_.Pion.U32.band __t 255#u32)), (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_1 255#u32)), (_root_.Pion.U32.to_int (_root_.Pion.U32.band __t_2 255#u32)), (_root_.Pion.U32.to_int (_root_.Pion.U32.band self.bits 255#u32)))

/-- `fn:url::Ipv6Addr::new` -/
def Ipv6Addr.new (s0 : _root_.Aeneas.Std.I32) (s1 : _root_.Aeneas.Std.I32) (s2 : _root_.Aeneas.Std.I32) (s3 : _root_.Aeneas.Std.I32) (s4 : _root_.Aeneas.Std.I32) (s5 : _root_.Aeneas.Std.I32) (s6 : _root_.Aeneas.Std.I32) (s7 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.url.Ipv6Addr := do
  _root_.Aeneas.Std.Result.ok (_root_.url.Ipv6Addr.mk (_root_.Pion.I32.band s0 65535#i32) (_root_.Pion.I32.band s1 65535#i32) (_root_.Pion.I32.band s2 65535#i32) (_root_.Pion.I32.band s3 65535#i32) (_root_.Pion.I32.band s4 65535#i32) (_root_.Pion.I32.band s5 65535#i32) (_root_.Pion.I32.band s6 65535#i32) (_root_.Pion.I32.band s7 65535#i32))

end url
