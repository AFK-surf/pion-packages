/- Models of functions of the package `hpke`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Hpke
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace hpke

def max_bytes_len : _root_.Aeneas.Std.I32 := 2147483631#i32

/-- `fn:hpke::next_sequence` -/
def next_sequence (seq : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  _root_.Aeneas.Std.Result.ok (if seq = 18446744073709551615#u64 then (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)) else (_root_.Option.some (_root_.Pion.U64.add seq 1#u64) : (_root_.Option _root_.Aeneas.Std.U64)))

/-- `fn:hpke::nonce_byte` -/
def nonce_byte (base : _root_.Aeneas.Std.U8) (seq : _root_.Aeneas.Std.U64) (shift : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  let __t ← _root_.Pion.U64.shr_i32 seq shift
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte (_root_.Pion.I32.bxor (_root_.Pion.U8.to_int base) (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t 255#u64))))

/-- `fn:hpke::message_nonce` -/
def message_nonce (base_nonce : _root_.Pion.Bytes) (seq : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Pion.Bytes) := do
  let __t ← _root_.Pion.Bytes.length base_nonce
  if __t ≠ 12#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))
  else
    let out := (_root_.Pion.Bytes.new 12#i32)
    let __t_1 ← _root_.Pion.Bytes.get base_nonce 0#i32
    let out1 ← _root_.Pion.Bytes.set out 0#i32 __t_1
    let __t_3 ← _root_.Pion.Bytes.get base_nonce 1#i32
    let out2 ← _root_.Pion.Bytes.set out1 1#i32 __t_3
    let __t_5 ← _root_.Pion.Bytes.get base_nonce 2#i32
    let out3 ← _root_.Pion.Bytes.set out2 2#i32 __t_5
    let __t_7 ← _root_.Pion.Bytes.get base_nonce 3#i32
    let out4 ← _root_.Pion.Bytes.set out3 3#i32 __t_7
    let __t_9 ← _root_.Pion.Bytes.get base_nonce 4#i32
    let __t_10 ← _root_.hpke.nonce_byte __t_9 seq 56#i32
    let out5 ← _root_.Pion.Bytes.set out4 4#i32 __t_10
    let __t_12 ← _root_.Pion.Bytes.get base_nonce 5#i32
    let __t_13 ← _root_.hpke.nonce_byte __t_12 seq 48#i32
    let out6 ← _root_.Pion.Bytes.set out5 5#i32 __t_13
    let __t_15 ← _root_.Pion.Bytes.get base_nonce 6#i32
    let __t_16 ← _root_.hpke.nonce_byte __t_15 seq 40#i32
    let out7 ← _root_.Pion.Bytes.set out6 6#i32 __t_16
    let __t_18 ← _root_.Pion.Bytes.get base_nonce 7#i32
    let __t_19 ← _root_.hpke.nonce_byte __t_18 seq 32#i32
    let out8 ← _root_.Pion.Bytes.set out7 7#i32 __t_19
    let __t_21 ← _root_.Pion.Bytes.get base_nonce 8#i32
    let __t_22 ← _root_.hpke.nonce_byte __t_21 seq 24#i32
    let out9 ← _root_.Pion.Bytes.set out8 8#i32 __t_22
    let __t_24 ← _root_.Pion.Bytes.get base_nonce 9#i32
    let __t_25 ← _root_.hpke.nonce_byte __t_24 seq 16#i32
    let out10 ← _root_.Pion.Bytes.set out9 9#i32 __t_25
    let __t_27 ← _root_.Pion.Bytes.get base_nonce 10#i32
    let __t_28 ← _root_.hpke.nonce_byte __t_27 seq 8#i32
    let out11 ← _root_.Pion.Bytes.set out10 10#i32 __t_28
    let __t_30 ← _root_.Pion.Bytes.get base_nonce 11#i32
    let __t_31 ← _root_.hpke.nonce_byte __t_30 seq 0#i32
    let out12 ← _root_.Pion.Bytes.set out11 11#i32 __t_31
    _root_.Aeneas.Std.Result.ok (_root_.Option.some out12 : (_root_.Option _root_.Pion.Bytes))

def put_bytes_loop0.body (n : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < n then
    let __t_1 := (_root_.Pion.I32.add off i)
    let __t_2 ← _root_.Pion.Bytes.get src i
    let dst1 ← _root_.Pion.Bytes.set dst __t_1 __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, dst1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, dst))

def put_bytes_loop0 (n : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, dst) => _root_.hpke.put_bytes_loop0.body n off src i dst) (i, dst)

/-- `fn:hpke::put_bytes` -/
def put_bytes (dst : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  let n ← _root_.Pion.Bytes.length src
  let i := 0#i32
  let (i1, dst1) ← _root_.hpke.put_bytes_loop0 n off src i dst
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.add off n), dst1)

/-- `fn:hpke::add_len` -/
def add_len (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((((_root_.Decidable.decide (a < 0#i32)) || (_root_.Decidable.decide (b < 0#i32))) || (_root_.Decidable.decide (a > _root_.hpke.max_bytes_len))) || (_root_.Decidable.decide (b > (_root_.Pion.I32.sub _root_.hpke.max_bytes_len a)))) then (-1)#i32 else (_root_.Pion.I32.add a b))

/-- `fn:hpke::labeled_input` -/
def labeled_input (head : _root_.Pion.Bytes) (suite_id : _root_.Pion.Bytes) (label : _root_.Pion.Bytes) (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Pion.Bytes) := do
  let __t ← _root_.Pion.Bytes.length head
  let __t_1 ← _root_.Pion.Bytes.length suite_id
  let __t_2 ← _root_.hpke.add_len __t __t_1
  let __t_3 ← _root_.Pion.Bytes.length label
  let __t_4 ← _root_.hpke.add_len __t_2 __t_3
  let __t_5 ← _root_.Pion.Bytes.length data
  let total ← _root_.hpke.add_len __t_4 __t_5
  if total < 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))
  else
    let out := (_root_.Pion.Bytes.new total)
    let (p1, out1) ← _root_.hpke.put_bytes out 0#i32 head
    let (p2, out2) ← _root_.hpke.put_bytes out1 p1 suite_id
    let (p3, out3) ← _root_.hpke.put_bytes out2 p2 label
    let (__u, out4) ← _root_.hpke.put_bytes out3 p3 data
    _root_.Aeneas.Std.Result.ok (_root_.Option.some out4 : (_root_.Option _root_.Pion.Bytes))

/-- `fn:hpke::export_len_ok` -/
def export_len_ok (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (len >= 0#i32)) && (_root_.Decidable.decide (len <= 8160#i32)))

/-- `fn:hpke::aead_key_len` -/
def aead_key_len (aead_id : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if aead_id = 1#i32 then 16#i32 else (if ((aead_id == 2#i32) || (aead_id == 3#i32)) then 32#i32 else 0#i32))

/-- `fn:hpke::suite_supported` -/
def suite_supported (kem_id : _root_.Aeneas.Std.I32) (kdf_id : _root_.Aeneas.Std.I32) (aead_id : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (((kem_id == 32#i32) || (kem_id == 25722#i32)) && (kdf_id == 1#i32)) then
    let __t ← _root_.hpke.aead_key_len aead_id
    _root_.Aeneas.Std.Result.ok (__t != 0#i32)
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

end hpke
