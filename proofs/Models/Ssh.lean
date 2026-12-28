/- Models of functions of the package `ssh`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Ssh
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace ssh

/-- Pion `ssh::CertType`. -/
abbrev CertType := _root_.Pt.ssh.CertType
@[match_pattern] abbrev CertType.User := @_root_.Pt.ssh.CertType.User
@[match_pattern] abbrev CertType.Host := @_root_.Pt.ssh.CertType.Host
deriving instance _root_.BEq for _root_.Pt.ssh.CertType
instance : _root_.Pion.Eq CertType := { toBEq := _root_.inferInstance }

/-- `fn:ssh::cert_type_code` -/
def cert_type_code (ct : _root_.ssh.CertType) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  match ct with
  | .User =>
    _root_.Aeneas.Std.Result.ok 1#u32
  | .Host =>
    _root_.Aeneas.Std.Result.ok 2#u32

/-- `fn:ssh::cert_type_from_code` -/
def cert_type_from_code (raw : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.ssh.CertType) := do
  _root_.Aeneas.Std.Result.ok (if raw = 1#u32 then (_root_.Option.some _root_.ssh.CertType.User : (_root_.Option _root_.ssh.CertType)) else (if raw = 2#u32 then (_root_.Option.some _root_.ssh.CertType.Host : (_root_.Option _root_.ssh.CertType)) else (_root_.Option.none : (_root_.Option _root_.ssh.CertType))))

/-- `fn:ssh::cert_time_valid_code` -/
def cert_time_valid_code (now_unix : _root_.Aeneas.Std.U64) (valid_after : _root_.Aeneas.Std.U64) (valid_before : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if now_unix < valid_after then 1#i32 else (if ((valid_before != 18446744073709551615#u64) && (_root_.Decidable.decide (now_unix >= valid_before))) then 2#i32 else 0#i32))

/-- `fn:ssh::cidr_rem_mask` -/
def cidr_rem_mask (rem_bits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl 255#i32 (_root_.Pion.I32.sub 8#i32 rem_bits)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 255#i32)

/-- `fn:ssh::ssh_packet_padding_len` -/
def ssh_packet_padding_len (plen : _root_.Aeneas.Std.I32) (block_size : _root_.Aeneas.Std.I32) (min_padding : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let bs := (if block_size < 8#i32 then 8#i32 else block_size)
  let min_pad := (if min_padding < 4#i32 then 4#i32 else min_padding)
  let base := (_root_.Pion.I32.add 5#i32 plen)
  let __t ← _root_.Pion.I32.rem base bs
  let pad_len := (_root_.Pion.I32.sub bs __t)
  if pad_len < min_pad then
    let deficit := (_root_.Pion.I32.sub min_pad pad_len)
    let extra_blocks ← _root_.Pion.I32.div (_root_.Pion.I32.sub (_root_.Pion.I32.add deficit bs) 1#i32) bs
    let pad_len1 := (_root_.Pion.I32.add pad_len (_root_.Pion.I32.mul extra_blocks bs))
    _root_.Aeneas.Std.Result.ok pad_len1
  else
    _root_.Aeneas.Std.Result.ok pad_len

/-- `fn:ssh::ssh_packet_header_err_code` -/
def ssh_packet_header_err_code (n : _root_.Aeneas.Std.I32) (pkt_len_u : _root_.Aeneas.Std.U32) (pad_len : _root_.Aeneas.Std.I32) (max_packet_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if pkt_len_u > (_root_.Pion.I32.to_uint max_packet_len) then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    let pkt_len := (_root_.Pion.U32.to_int pkt_len_u)
    if pkt_len < 5#i32 then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      let total := (_root_.Pion.I32.add 4#i32 pkt_len)
      if n < total then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        let __t ← _root_.Pion.I32.rem total 8#i32
        if __t ≠ 0#i32 then
          _root_.Aeneas.Std.Result.ok 4#i32
        else
          if pad_len < 4#i32 then
            _root_.Aeneas.Std.Result.ok 5#i32
          else
            if pad_len >= pkt_len then
              _root_.Aeneas.Std.Result.ok 6#i32
            else
              _root_.Aeneas.Std.Result.ok 0#i32

end ssh
