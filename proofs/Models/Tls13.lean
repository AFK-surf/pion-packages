/- Models of functions of the package `tls13`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Tls13
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace tls13

/-- Pion `tls13::EchLayout`. -/
abbrev EchLayout := _root_.Pt.tls13.EchLayout
@[match_pattern] abbrev EchLayout.mk := @_root_.Pt.tls13.EchLayout.mk

/-- Pion `tls13::EchStatus`. -/
abbrev EchStatus := _root_.Pt.tls13.EchStatus
@[match_pattern] abbrev EchStatus.Disabled := @_root_.Pt.tls13.EchStatus.Disabled
@[match_pattern] abbrev EchStatus.Offered := @_root_.Pt.tls13.EchStatus.Offered
@[match_pattern] abbrev EchStatus.RetryConfirmed := @_root_.Pt.tls13.EchStatus.RetryConfirmed
@[match_pattern] abbrev EchStatus.Accepted := @_root_.Pt.tls13.EchStatus.Accepted
@[match_pattern] abbrev EchStatus.Rejected := @_root_.Pt.tls13.EchStatus.Rejected
deriving instance _root_.BEq for _root_.Pt.tls13.EchStatus
instance : _root_.Pion.Eq EchStatus := { toBEq := _root_.inferInstance }

/-- Pion `tls13::EchOutcome`. -/
abbrev EchOutcome := _root_.Pt.tls13.EchOutcome
@[match_pattern] abbrev EchOutcome.Connect := @_root_.Pt.tls13.EchOutcome.Connect
@[match_pattern] abbrev EchOutcome.ReportRejection := @_root_.Pt.tls13.EchOutcome.ReportRejection
@[match_pattern] abbrev EchOutcome.Abort := @_root_.Pt.tls13.EchOutcome.Abort
deriving instance _root_.BEq for _root_.Pt.tls13.EchOutcome
instance : _root_.Pion.Eq EchOutcome := { toBEq := _root_.inferInstance }

/-- `fn:tls13::grease_from_nibble` -/
def grease_from_nibble (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl (_root_.Pion.I32.band n 15#i32) 4#i32
  let b := (_root_.Pion.I32.bor __t 10#i32)
  let __t_1 ← _root_.Pion.I32.shl b 8#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t_1 b)

/-- `fn:tls13::is_grease_value` -/
def is_grease_value (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (((_root_.Decidable.decide (v >= 0#i32)) && (_root_.Decidable.decide (v <= 65535#i32))) && ((_root_.Pion.I32.band v 3855#i32) == 2570#i32)) then
    let __t ← _root_.Pion.I32.shr v 8#i32
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band __t 255#i32) == (_root_.Pion.I32.band v 255#i32))
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:tls13::allow_client_sign` -/
def allow_client_sign (chain_and_pin_ok : _root_.Bool) (server_cv_ok : _root_.Bool) (server_finished_ok : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((chain_and_pin_ok && server_cv_ok) && server_finished_ok)

/-- `fn:tls13::allow_signature_result` -/
def allow_signature_result (waiting : _root_.Bool) (generation_matches : _root_.Bool) (credential_matches : _root_.Bool) (scheme_matches : _root_.Bool) (token_matches : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((waiting && generation_matches) && credential_matches) && scheme_matches) && token_matches)

/-- `fn:tls13::vec16_end` -/
def vec16_end (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (min : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.I32.sub «end» pos) < 2#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let __t ← _root_.Pion.Bytes.get buf pos
    let __t_1 ← _root_.Pion.Bytes.get buf (_root_.Pion.I32.add pos 1#i32)
    let len := (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.U8.to_int __t) 256#i32) (_root_.Pion.U8.to_int __t_1))
    if ((_root_.Decidable.decide (len < min)) || (_root_.Decidable.decide (len > (_root_.Pion.I32.sub (_root_.Pion.I32.sub «end» pos) 2#i32)))) then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add pos 2#i32) len)

/-- `fn:tls13::entry_end` -/
def entry_end (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.I32.sub «end» pos) < 4#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let __t ← _root_.tls13.vec16_end buf (_root_.Pion.I32.add pos 2#i32) «end» 0#i32
    _root_.Aeneas.Std.Result.ok __t

def entries_ok_loop0.body («end» : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if pos < «end» then
    let next ← _root_.tls13.entry_end buf pos «end»
    if next < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.false))
    else
      let pos1 := next
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont pos1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr pos))

def entries_ok_loop0 («end» : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (pos : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun pos => _root_.tls13.entries_ok_loop0.body «end» buf pos) pos

/-- `fn:tls13::entries_ok` -/
def entries_ok (buf : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (start > «end»))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length buf
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let pos := start
    let __s ← _root_.tls13.entries_ok_loop0 «end» buf pos
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr pos1 =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true

/-- `fn:tls13::ech_config_list_ok` -/
def ech_config_list_ok (list : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length list
  let __t_2 ← do
    if n >= 6#i32 then
      let __t_1 ← _root_.tls13.vec16_end list 0#i32 n 4#i32
      _root_.Aeneas.Std.Result.ok (__t_1 == n)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_2 then
    let __t_3 ← _root_.tls13.entries_ok list 2#i32 n
    _root_.Aeneas.Std.Result.ok __t_3
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:tls13::ech_layout` -/
def ech_layout (buf : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.tls13.EchLayout) := do
  let __t_1 ← do
    if start < 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length buf
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if ((__t_1 || (_root_.Decidable.decide (start > «end»))) || (_root_.Decidable.decide ((_root_.Pion.I32.sub «end» start) < 3#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchLayout))
  else
    let key_start := (_root_.Pion.I32.add start 5#i32)
    let key_end ← _root_.tls13.vec16_end buf (_root_.Pion.I32.add start 3#i32) «end» 1#i32
    if key_end < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchLayout))
    else
      let suites_end ← _root_.tls13.vec16_end buf key_end «end» 4#i32
      let __t_5 ← do
        if suites_end < 0#i32 then
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        else
          let __t_4 ← _root_.Pion.I32.rem (_root_.Pion.I32.sub (_root_.Pion.I32.sub suites_end key_end) 2#i32) 4#i32
          _root_.Aeneas.Std.Result.ok (__t_4 != 0#i32)
      if (__t_5 || (_root_.Decidable.decide ((_root_.Pion.I32.sub «end» suites_end) < 2#i32))) then
        _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchLayout))
      else
        let name_start := (_root_.Pion.I32.add suites_end 2#i32)
        let __t_6 ← _root_.Pion.Bytes.get buf (_root_.Pion.I32.add suites_end 1#i32)
        let name_len := (_root_.Pion.U8.to_int __t_6)
        if ((_root_.Decidable.decide (name_len < 1#i32)) || (_root_.Decidable.decide (name_len > (_root_.Pion.I32.sub «end» name_start)))) then
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchLayout))
        else
          let name_end := (_root_.Pion.I32.add name_start name_len)
          let __t_7 ← _root_.tls13.vec16_end buf name_end «end» 0#i32
          let __t_9 ← do
            if __t_7 ≠ «end» then
              _root_.Aeneas.Std.Result.ok _root_.Bool.true
            else
              let __t_8 ← _root_.tls13.entries_ok buf (_root_.Pion.I32.add name_end 2#i32) «end»
              _root_.Aeneas.Std.Result.ok (!__t_8)
          if __t_9 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchLayout))
          else
            _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.tls13.EchLayout.mk key_start key_end (_root_.Pion.I32.add key_end 2#i32) suites_end name_start name_end (_root_.Pion.I32.add name_end 2#i32)) : (_root_.Option _root_.tls13.EchLayout))

/-- `fn:tls13::ech_after_hello` -/
def ech_after_hello (status : _root_.tls13.EchStatus) (retry : _root_.Bool) (confirmed : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.tls13.EchStatus) := do
  match status with
  | .Disabled =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.tls13.EchStatus.Disabled : (_root_.Option _root_.tls13.EchStatus))
  | .Rejected =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.tls13.EchStatus.Rejected : (_root_.Option _root_.tls13.EchStatus))
  | .Accepted =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.tls13.EchStatus))
  | .Offered =>
    _root_.Aeneas.Std.Result.ok (if (!confirmed) then (_root_.Option.some _root_.tls13.EchStatus.Rejected : (_root_.Option _root_.tls13.EchStatus)) else (if retry then (_root_.Option.some _root_.tls13.EchStatus.RetryConfirmed : (_root_.Option _root_.tls13.EchStatus)) else (_root_.Option.some _root_.tls13.EchStatus.Accepted : (_root_.Option _root_.tls13.EchStatus))))
  | .RetryConfirmed =>
    _root_.Aeneas.Std.Result.ok (if (confirmed && (!retry)) then (_root_.Option.some _root_.tls13.EchStatus.Accepted : (_root_.Option _root_.tls13.EchStatus)) else (_root_.Option.none : (_root_.Option _root_.tls13.EchStatus)))

/-- `fn:tls13::ech_outcome` -/
def ech_outcome (status : _root_.tls13.EchStatus) (chain_ok : _root_.Bool) (verify_ok : _root_.Bool) (finished_ok : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.tls13.EchOutcome := do
  if (!((chain_ok && verify_ok) && finished_ok)) then
    _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.Abort
  else
    match status with
    | .Disabled =>
      _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.Connect
    | .Accepted =>
      _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.Connect
    | .Rejected =>
      _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.ReportRejection
    | .Offered =>
      _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.Abort
    | .RetryConfirmed =>
      _root_.Aeneas.Std.Result.ok _root_.tls13.EchOutcome.Abort

/-- `fn:tls13::ech_padding_len` -/
def ech_padding_len (encoded_len : _root_.Aeneas.Std.I32) (name_len : _root_.Aeneas.Std.I32) (max_name : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let hidden := (if name_len < 0#i32 then (_root_.Pion.I32.add max_name 9#i32) else (if name_len < max_name then (_root_.Pion.I32.sub max_name name_len) else 0#i32))
  let __t ← _root_.Pion.I32.rem (_root_.Pion.I32.sub (_root_.Pion.I32.add encoded_len hidden) 1#i32) 32#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub (_root_.Pion.I32.add hidden 31#i32) __t)

/-- `fn:tls13::allow_hello_snapshot` -/
def allow_hello_snapshot (capture_enabled : _root_.Bool) (in_handshake : _root_.Bool) (retired : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((capture_enabled && in_handshake) && (!retired))

/-- `fn:tls13::verify_policy_accepts` -/
def verify_policy_accepts (anchor_required : _root_.Bool) (anchor_verified : _root_.Bool) (pins_verified : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (pins_verified && ((!anchor_required) || anchor_verified))

/-- `fn:tls13::quic_crypto_error_code` -/
def quic_crypto_error_code (alert : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor 256#i32 (_root_.Pion.I32.band alert 255#i32))

/-- `fn:tls13::record_header_alert` -/
def record_header_alert (ctype : _root_.Aeneas.Std.I32) (ver_major : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) («protected» : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ver_major ≠ 3#i32 then
    _root_.Aeneas.Std.Result.ok 50#i32
  else
    if ctype = 23#i32 then
      if (!«protected») then
        _root_.Aeneas.Std.Result.ok 10#i32
      else
        if len > 16640#i32 then
          _root_.Aeneas.Std.Result.ok 22#i32
        else
          if len < 17#i32 then
            _root_.Aeneas.Std.Result.ok 50#i32
          else
            _root_.Aeneas.Std.Result.ok 0#i32
    else
      if ctype = 20#i32 then
        if len ≠ 1#i32 then
          _root_.Aeneas.Std.Result.ok 50#i32
        else
          _root_.Aeneas.Std.Result.ok 0#i32
      else
        if ctype = 21#i32 then
          if «protected» then
            _root_.Aeneas.Std.Result.ok 10#i32
          else
            if len ≠ 2#i32 then
              _root_.Aeneas.Std.Result.ok 50#i32
            else
              _root_.Aeneas.Std.Result.ok 0#i32
        else
          if ctype = 22#i32 then
            if «protected» then
              _root_.Aeneas.Std.Result.ok 10#i32
            else
              if len > 16384#i32 then
                _root_.Aeneas.Std.Result.ok 22#i32
              else
                if len = 0#i32 then
                  _root_.Aeneas.Std.Result.ok 50#i32
                else
                  _root_.Aeneas.Std.Result.ok 0#i32
          else
            _root_.Aeneas.Std.Result.ok 10#i32

/-- `fn:tls13::record_total_len` -/
def record_total_len (avail : _root_.Aeneas.Std.I32) (b3 : _root_.Aeneas.Std.I32) (b4 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if avail < 5#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let len := (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.I32.band b3 255#i32) 256#i32) (_root_.Pion.I32.band b4 255#i32))
    if avail < (_root_.Pion.I32.add 5#i32 len) then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add 5#i32 len)

/-- `fn:tls13::u24_value` -/
def u24_value (b1 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) (b3 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.I32.band b1 255#i32) 65536#i32) (_root_.Pion.I32.mul (_root_.Pion.I32.band b2 255#i32) 256#i32)) (_root_.Pion.I32.band b3 255#i32))

/-- `fn:tls13::handshake_frame_len` -/
def handshake_frame_len (avail : _root_.Aeneas.Std.I32) (body_len : _root_.Aeneas.Std.I32) (max_body : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if avail < 4#i32 then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    if body_len > max_body then
      _root_.Aeneas.Std.Result.ok (-2)#i32
    else
      if avail < (_root_.Pion.I32.add 4#i32 body_len) then
        _root_.Aeneas.Std.Result.ok (-1)#i32
      else
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add 4#i32 body_len)

/-- `fn:tls13::seq_next` -/
def seq_next (seq : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  _root_.Aeneas.Std.Result.ok (if seq = 18446744073709551615#u64 then (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)) else (_root_.Option.some (_root_.Pion.U64.add seq 1#u64) : (_root_.Option _root_.Aeneas.Std.U64)))

def inner_type_index_range_loop0.body (pt : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if i >= 0#i32 then
    let __t ← _root_.Pion.Bytes.get pt i
    if (_root_.Pion.U8.to_int __t) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl i))
    else
      let i1 := (_root_.Pion.I32.sub i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def inner_type_index_range_loop0 (pt : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.tls13.inner_type_index_range_loop0.body pt i) i

/-- `fn:tls13::inner_type_index_range` -/
def inner_type_index_range (pt : _root_.Pion.Bytes) (length : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let i := (_root_.Pion.I32.sub length 1#i32)
  let __s ← _root_.tls13.inner_type_index_range_loop0 pt i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok (-1)#i32

/-- `fn:tls13::inner_type_index` -/
def inner_type_index (pt : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.length pt
  let __t_1 ← _root_.tls13.inner_type_index_range pt __t
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:tls13::send_fragment_limit` -/
def send_fragment_limit (peer_record_size_limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if peer_record_size_limit <= 0#i32 then
    _root_.Aeneas.Std.Result.ok 16384#i32
  else
    let lim := (_root_.Pion.I32.sub peer_record_size_limit 1#i32)
    _root_.Aeneas.Std.Result.ok (if lim > 16384#i32 then 16384#i32 else lim)

/-- `fn:tls13::protected_write_len` -/
def protected_write_len (n : _root_.Aeneas.Std.I32) (limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let max_bytes_len := 2147483631#i32
  let overhead := 22#i32
  if (((_root_.Decidable.decide (n < 0#i32)) || (_root_.Decidable.decide (n > max_bytes_len))) || (_root_.Decidable.decide (limit <= 0#i32))) then
    _root_.Aeneas.Std.Result.ok (-1)#i32
  else
    let records ← do
      if n = 0#i32 then
        _root_.Aeneas.Std.Result.ok 1#i32
      else
        let __t ← _root_.Pion.I32.div (_root_.Pion.I32.sub n 1#i32) limit
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t 1#i32)
    let __t_2 ← _root_.Pion.I32.div (_root_.Pion.I32.sub max_bytes_len n) overhead
    if records > __t_2 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add n (_root_.Pion.I32.mul records overhead))

end tls13
