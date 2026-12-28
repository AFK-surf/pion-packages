/- Models of functions of the package `git`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Git
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace git

/-- `fn:git::delta_copy_size_decode` -/
def delta_copy_size_decode (raw_size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if raw_size = 0#i32 then 65536#i32 else raw_size)

/-- `fn:git::delta_copy_size_encode` -/
def delta_copy_size_encode (chunk : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if chunk = 65536#i32 then 0#i32 else chunk)

/-- `fn:git::delta_copy_range_ok` -/
def delta_copy_range_ok (cp_off : _root_.Aeneas.Std.I32) (cp_size : _root_.Aeneas.Std.I32) (base_size : _root_.Aeneas.Std.I32) (out_pos : _root_.Aeneas.Std.I32) (target_size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((((((_root_.Decidable.decide (cp_off >= 0#i32)) && (_root_.Decidable.decide (cp_size >= 0#i32))) && (_root_.Decidable.decide (base_size >= 0#i32))) && (_root_.Decidable.decide (out_pos >= 0#i32))) && (_root_.Decidable.decide (target_size >= 0#i32))) && (_root_.Decidable.decide (out_pos <= target_size))) && (_root_.Decidable.decide (cp_size <= base_size))) && (_root_.Decidable.decide (cp_off <= (_root_.Pion.I32.sub base_size cp_size)))) && (_root_.Decidable.decide (cp_size <= (_root_.Pion.I32.sub target_size out_pos))))

/-- `fn:git::index_v2_padded_len` -/
def index_v2_padded_len (raw_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band (_root_.Pion.I32.add raw_len 7#i32) (-8)#i32)

/-- `fn:git::index_v2_pad_bytes` -/
def index_v2_pad_bytes (raw_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let rem := (_root_.Pion.I32.band raw_len 7#i32)
  _root_.Aeneas.Std.Result.ok (if rem = 0#i32 then 0#i32 else (_root_.Pion.I32.sub 8#i32 rem))

/-- `fn:git::hex_nibble` -/
def hex_nibble (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 97#i32) 10#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 65#i32) 10#i32) else (-1)#i32)))

/-- `fn:git::pkt_line_decode_len` -/
def pkt_line_decode_len (n0 : _root_.Aeneas.Std.I32) (n1 : _root_.Aeneas.Std.I32) (n2 : _root_.Aeneas.Std.I32) (n3 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl n0 12#i32
  let __t_1 ← _root_.Pion.I32.shl n1 8#i32
  let __t_2 ← _root_.Pion.I32.shl n2 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t __t_1) __t_2) n3)

/-- `fn:git::pkt_line_classify_len` -/
def pkt_line_classify_len (total : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if total = 0#i32 then 0#i32 else (if total = 1#i32 then 1#i32 else (if total = 2#i32 then 2#i32 else (if ((_root_.Decidable.decide (total >= 4#i32)) && (_root_.Decidable.decide (total <= 65520#i32))) then 3#i32 else (-1)#i32))))

end git
