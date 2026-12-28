/- Models of functions of the package `crypto`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Crypto
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace crypto

/-- Pion `crypto::Fe`. -/
abbrev Fe := _root_.Pt.crypto.Fe
@[match_pattern] abbrev Fe.mk := @_root_.Pt.crypto.Fe.mk

/-- `fn:crypto::aead_in_place_range_ok` -/
def aead_in_place_range_ok (buf_len : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((_root_.Decidable.decide (off >= 0#i32)) && (_root_.Decidable.decide (len >= 0#i32))) && (_root_.Decidable.decide (off <= buf_len))) && (_root_.Decidable.decide (len <= (_root_.Pion.I32.sub buf_len off))))

/-- `fn:crypto::aead_seal_range_ok` -/
def aead_seal_range_ok (buf_len : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (pt_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (pt_len >= 0#i32)) && (_root_.Decidable.decide (pt_len <= (_root_.Pion.I32.sub 2147483647#i32 16#i32)))) then
    let __t ← _root_.crypto.aead_in_place_range_ok buf_len off (_root_.Pion.I32.add pt_len 16#i32)
    _root_.Aeneas.Std.Result.ok __t
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:crypto::aead_alloc_len_ok` -/
def aead_alloc_len_ok (n : _root_.Aeneas.Std.I32) (overhead : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (n >= 0#i32)) && (_root_.Decidable.decide (overhead >= 0#i32))) && (_root_.Decidable.decide (n <= (_root_.Pion.I32.sub (_root_.Pion.I32.sub 2147483647#i32 16#i32) overhead))))

/-- `fn:crypto::aead_open_range_ok` -/
def aead_open_range_ok (buf_len : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (ct_and_tag_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ct_and_tag_len >= 16#i32 then
    let __t ← _root_.crypto.aead_in_place_range_ok buf_len off ct_and_tag_len
    _root_.Aeneas.Std.Result.ok __t
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:crypto::blake2b_valid_out_len` -/
def blake2b_valid_out_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (n >= 1#i32)) && (_root_.Decidable.decide (n <= 64#i32)))

/-- `fn:crypto::blake2b_valid_key_len` -/
def blake2b_valid_key_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (n >= 0#i32)) && (_root_.Decidable.decide (n <= 64#i32)))

/-- `fn:crypto::blake2b_counter_add` -/
def blake2b_counter_add (t0 : _root_.Aeneas.Std.U64) (t1 : _root_.Aeneas.Std.U64) (inc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  let lo := (_root_.Pion.U64.add t0 inc)
  _root_.Aeneas.Std.Result.ok (if lo < inc then (lo, (_root_.Pion.U64.add t1 1#u64)) else (lo, t1))

/-- `fn:crypto::blake2s_valid_out_len` -/
def blake2s_valid_out_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (n >= 1#i32)) && (_root_.Decidable.decide (n <= 32#i32)))

/-- `fn:crypto::blake2s_valid_key_len` -/
def blake2s_valid_key_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (n >= 0#i32)) && (_root_.Decidable.decide (n <= 32#i32)))

/-- `fn:crypto::blake2s_counter_add` -/
def blake2s_counter_add (t0 : _root_.Aeneas.Std.U32) (t1 : _root_.Aeneas.Std.U32) (inc : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32) := do
  let lo := (_root_.Pion.U32.add t0 inc)
  _root_.Aeneas.Std.Result.ok (if lo < inc then (lo, (_root_.Pion.U32.add t1 1#u32)) else (lo, t1))

/-- `fn:crypto::blake3_valid_key_len` -/
def blake3_valid_key_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (n == 32#i32)

/-- `fn:crypto::blake3_counter_inc` -/
def blake3_counter_inc (lo : _root_.Aeneas.Std.U32) (hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32) := do
  _root_.Aeneas.Std.Result.ok (if lo = 4294967295#u32 then (0#u32, (_root_.Pion.U32.add hi 1#u32)) else ((_root_.Pion.U32.add lo 1#u32), hi))

def blake3_merge_count_loop0.body (x : _root_.Aeneas.Std.U32) (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.I32)) := do
  if (_root_.Pion.U32.band x 1#u32) = 0#u32 then
    let x1 ← _root_.Pion.U32.shr x 1#u32
    let n1 := (_root_.Pion.I32.add n 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (x1, n1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (x, n))

def blake3_merge_count_loop0 (x : _root_.Aeneas.Std.U32) (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (x, n) => _root_.crypto.blake3_merge_count_loop0.body x n) (x, n)

/-- `fn:crypto::blake3_merge_count` -/
def blake3_merge_count (lo : _root_.Aeneas.Std.U32) (hi : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let x := (if lo = 0#u32 then hi else lo)
  let n := (if lo = 0#u32 then 32#i32 else 0#i32)
  if x = 0#u32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let (x1, n1) ← _root_.crypto.blake3_merge_count_loop0 x n
    _root_.Aeneas.Std.Result.ok n1

/-- `fn:crypto::blake3_block_flags` -/
def blake3_block_flags (base : _root_.Aeneas.Std.U32) (blocks : _root_.Aeneas.Std.I32) (last : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let s := (if blocks = 0#i32 then (_root_.Pion.U32.bor base 1#u32) else base)
  _root_.Aeneas.Std.Result.ok (if last then (_root_.Pion.U32.bor s 2#u32) else s)

/-- `fn:crypto::blake3_g` -/
def blake3_g (a : _root_.Aeneas.Std.U32) (b : _root_.Aeneas.Std.U32) (c : _root_.Aeneas.Std.U32) (d : _root_.Aeneas.Std.U32) (mx : _root_.Aeneas.Std.U32) (my : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32 × _root_.Aeneas.Std.U32) := do
  let a1 := (_root_.Pion.U32.add (_root_.Pion.U32.add a b) mx)
  let __t ← _root_.Pion.U32.shr (_root_.Pion.U32.bxor d a1) 16#u32
  let __t_1 ← _root_.Pion.U32.shl (_root_.Pion.U32.bxor d a1) 16#u32
  let d1 := (_root_.Pion.U32.bor __t __t_1)
  let c1 := (_root_.Pion.U32.add c d1)
  let __t_2 ← _root_.Pion.U32.shr (_root_.Pion.U32.bxor b c1) 12#u32
  let __t_3 ← _root_.Pion.U32.shl (_root_.Pion.U32.bxor b c1) 20#u32
  let b1 := (_root_.Pion.U32.bor __t_2 __t_3)
  let a2 := (_root_.Pion.U32.add (_root_.Pion.U32.add a1 b1) my)
  let __t_4 ← _root_.Pion.U32.shr (_root_.Pion.U32.bxor d1 a2) 8#u32
  let __t_5 ← _root_.Pion.U32.shl (_root_.Pion.U32.bxor d1 a2) 24#u32
  let d2 := (_root_.Pion.U32.bor __t_4 __t_5)
  let c2 := (_root_.Pion.U32.add c1 d2)
  let __t_6 ← _root_.Pion.U32.shr (_root_.Pion.U32.bxor b1 c2) 7#u32
  let __t_7 ← _root_.Pion.U32.shl (_root_.Pion.U32.bxor b1 c2) 25#u32
  let b2 := (_root_.Pion.U32.bor __t_6 __t_7)
  _root_.Aeneas.Std.Result.ok (a2, b2, c2, d2)

/-- `fn:crypto::cc_rotl32` -/
def cc_rotl32 (x : _root_.Aeneas.Std.U32) (n : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.U32.shl x n
  let __t_1 ← _root_.Pion.U32.shr x (_root_.Pion.U32.sub 32#u32 n)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.band (_root_.Pion.U32.bor __t __t_1) 4294967295#u32)

/-- `fn:crypto::chacha20_counter_fits` -/
def chacha20_counter_fits (counter : _root_.Aeneas.Std.U32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if len <= 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    let __t ← _root_.Pion.I32.div (_root_.Pion.I32.sub len 1#i32) 64#i32
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I32.to_uint __t) <= (_root_.Pion.U32.sub 4294967295#u32 counter)))

/-- `fn:crypto::poly1305_clamp_r` -/
def poly1305_clamp_r (w0 : _root_.Aeneas.Std.U64) (w1 : _root_.Aeneas.Std.U64) (w2 : _root_.Aeneas.Std.U64) (w3 : _root_.Aeneas.Std.U64) (w4 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  let r0 := (_root_.Pion.U64.band w0 67108863#u64)
  let __t ← _root_.Pion.U64.shr w1 2#u64
  let r1 := (_root_.Pion.U64.band __t 67108611#u64)
  let __t_1 ← _root_.Pion.U64.shr w2 4#u64
  let r2 := (_root_.Pion.U64.band __t_1 67092735#u64)
  let __t_2 ← _root_.Pion.U64.shr w3 6#u64
  let r3 := (_root_.Pion.U64.band __t_2 66076671#u64)
  let __t_3 ← _root_.Pion.U64.shr w4 8#u64
  let r4 := (_root_.Pion.U64.band __t_3 1048575#u64)
  _root_.Aeneas.Std.Result.ok (r0, r1, r2, r3, r4)

/-- `fn:crypto::poly1305_final_reduce` -/
def poly1305_final_reduce (h0_in : _root_.Aeneas.Std.U64) (h1_in : _root_.Aeneas.Std.U64) (h2_in : _root_.Aeneas.Std.U64) (h3_in : _root_.Aeneas.Std.U64) (h4_in : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  let h0 := h0_in
  let h1 := h1_in
  let h2 := h2_in
  let h3 := h3_in
  let h4 := h4_in
  let c ← _root_.Pion.U64.shr h1 26#u64
  let h11 := (_root_.Pion.U64.band h1 67108863#u64)
  let h21 := (_root_.Pion.U64.add h2 c)
  let c1 ← _root_.Pion.U64.shr h21 26#u64
  let h22 := (_root_.Pion.U64.band h21 67108863#u64)
  let h31 := (_root_.Pion.U64.add h3 c1)
  let c2 ← _root_.Pion.U64.shr h31 26#u64
  let h32 := (_root_.Pion.U64.band h31 67108863#u64)
  let h41 := (_root_.Pion.U64.add h4 c2)
  let c3 ← _root_.Pion.U64.shr h41 26#u64
  let h42 := (_root_.Pion.U64.band h41 67108863#u64)
  let h01 := (_root_.Pion.U64.add h0 (_root_.Pion.U64.mul c3 5#u64))
  let c4 ← _root_.Pion.U64.shr h01 26#u64
  let h02 := (_root_.Pion.U64.band h01 67108863#u64)
  let h12 := (_root_.Pion.U64.add h11 c4)
  let g0 := (_root_.Pion.U64.add h02 5#u64)
  let c5 ← _root_.Pion.U64.shr g0 26#u64
  let g01 := (_root_.Pion.U64.band g0 67108863#u64)
  let g1 := (_root_.Pion.U64.add h12 c5)
  let c6 ← _root_.Pion.U64.shr g1 26#u64
  let g11 := (_root_.Pion.U64.band g1 67108863#u64)
  let g2 := (_root_.Pion.U64.add h22 c6)
  let c7 ← _root_.Pion.U64.shr g2 26#u64
  let g21 := (_root_.Pion.U64.band g2 67108863#u64)
  let g3 := (_root_.Pion.U64.add h32 c7)
  let c8 ← _root_.Pion.U64.shr g3 26#u64
  let g31 := (_root_.Pion.U64.band g3 67108863#u64)
  let __t_9 ← _root_.Pion.U64.shl 1#u64 26#u64
  let g4 := (_root_.Pion.U64.sub (_root_.Pion.U64.add h42 c8) __t_9)
  let __t_10 ← _root_.Pion.U64.shr g4 63#u64
  let mask := (_root_.Pion.U64.sub __t_10 1#u64)
  let g02 := (_root_.Pion.U64.band g01 mask)
  let g12 := (_root_.Pion.U64.band g11 mask)
  let g22 := (_root_.Pion.U64.band g21 mask)
  let g32 := (_root_.Pion.U64.band g31 mask)
  let g4_m := (_root_.Pion.U64.band g4 mask)
  let mask1 := (_root_.Pion.U64.bxor mask 18446744073709551615#u64)
  let h03 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h02 mask1) g02)
  let h13 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h12 mask1) g12)
  let h23 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h22 mask1) g22)
  let h33 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h32 mask1) g32)
  let h43 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h42 mask1) g4_m)
  _root_.Aeneas.Std.Result.ok (h03, h13, h23, h33, h43)

/-- `fn:crypto::poly1305_final_reduce_mut` -/
def poly1305_final_reduce_mut (h0 : _root_.Aeneas.Std.U64) (h1 : _root_.Aeneas.Std.U64) (h2 : _root_.Aeneas.Std.U64) (h3 : _root_.Aeneas.Std.U64) (h4 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) := do
  let c ← _root_.Pion.U64.shr h1 26#u64
  let h11 := (_root_.Pion.U64.band h1 67108863#u64)
  let h21 := (_root_.Pion.U64.add h2 c)
  let c1 ← _root_.Pion.U64.shr h21 26#u64
  let h22 := (_root_.Pion.U64.band h21 67108863#u64)
  let h31 := (_root_.Pion.U64.add h3 c1)
  let c2 ← _root_.Pion.U64.shr h31 26#u64
  let h32 := (_root_.Pion.U64.band h31 67108863#u64)
  let h41 := (_root_.Pion.U64.add h4 c2)
  let c3 ← _root_.Pion.U64.shr h41 26#u64
  let h42 := (_root_.Pion.U64.band h41 67108863#u64)
  let h01 := (_root_.Pion.U64.add h0 (_root_.Pion.U64.mul c3 5#u64))
  let c4 ← _root_.Pion.U64.shr h01 26#u64
  let h02 := (_root_.Pion.U64.band h01 67108863#u64)
  let h12 := (_root_.Pion.U64.add h11 c4)
  let g0 := (_root_.Pion.U64.add h02 5#u64)
  let c5 ← _root_.Pion.U64.shr g0 26#u64
  let g01 := (_root_.Pion.U64.band g0 67108863#u64)
  let g1 := (_root_.Pion.U64.add h12 c5)
  let c6 ← _root_.Pion.U64.shr g1 26#u64
  let g11 := (_root_.Pion.U64.band g1 67108863#u64)
  let g2 := (_root_.Pion.U64.add h22 c6)
  let c7 ← _root_.Pion.U64.shr g2 26#u64
  let g21 := (_root_.Pion.U64.band g2 67108863#u64)
  let g3 := (_root_.Pion.U64.add h32 c7)
  let c8 ← _root_.Pion.U64.shr g3 26#u64
  let g31 := (_root_.Pion.U64.band g3 67108863#u64)
  let __t_9 ← _root_.Pion.U64.shl 1#u64 26#u64
  let g4 := (_root_.Pion.U64.sub (_root_.Pion.U64.add h42 c8) __t_9)
  let __t_10 ← _root_.Pion.U64.shr g4 63#u64
  let mask := (_root_.Pion.U64.sub __t_10 1#u64)
  let g02 := (_root_.Pion.U64.band g01 mask)
  let g12 := (_root_.Pion.U64.band g11 mask)
  let g22 := (_root_.Pion.U64.band g21 mask)
  let g32 := (_root_.Pion.U64.band g31 mask)
  let g4_m := (_root_.Pion.U64.band g4 mask)
  let mask1 := (_root_.Pion.U64.bxor mask 18446744073709551615#u64)
  let h03 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h02 mask1) g02)
  let h13 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h12 mask1) g12)
  let h23 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h22 mask1) g22)
  let h33 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h32 mask1) g32)
  let h43 := (_root_.Pion.U64.bor (_root_.Pion.U64.band h42 mask1) g4_m)
  _root_.Aeneas.Std.Result.ok (h03, h13, h23, h33, h43)

/-- `fn:crypto::ct_diff_acc` -/
def ct_diff_acc (diff : _root_.Aeneas.Std.I32) (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor diff (_root_.Pion.I32.bxor a b))

/-- `fn:crypto::drbg_range_ok` -/
def drbg_range_ok (buf_len : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((_root_.Decidable.decide (off >= 0#i32)) && (_root_.Decidable.decide (len >= 0#i32))) && (_root_.Decidable.decide (off <= buf_len))) && (_root_.Decidable.decide (len <= (_root_.Pion.I32.sub buf_len off))))

/-- `fn:crypto::drbg_chunk_len` -/
def drbg_chunk_len (remaining : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if remaining > 4096#i32 then 4096#i32 else remaining)

/-- `fn:crypto::fe_add` -/
def fe_add (a : _root_.crypto.Fe) (b : _root_.crypto.Fe) :
    _root_.Aeneas.Std.Result _root_.crypto.Fe := do
  _root_.Aeneas.Std.Result.ok (_root_.crypto.Fe.mk (_root_.Pion.I64.add a.h0 b.h0) (_root_.Pion.I64.add a.h1 b.h1) (_root_.Pion.I64.add a.h2 b.h2) (_root_.Pion.I64.add a.h3 b.h3) (_root_.Pion.I64.add a.h4 b.h4) (_root_.Pion.I64.add a.h5 b.h5) (_root_.Pion.I64.add a.h6 b.h6) (_root_.Pion.I64.add a.h7 b.h7) (_root_.Pion.I64.add a.h8 b.h8) (_root_.Pion.I64.add a.h9 b.h9))

/-- `fn:crypto::fe_sub` -/
def fe_sub (a : _root_.crypto.Fe) (b : _root_.crypto.Fe) :
    _root_.Aeneas.Std.Result _root_.crypto.Fe := do
  _root_.Aeneas.Std.Result.ok (_root_.crypto.Fe.mk (_root_.Pion.I64.sub a.h0 b.h0) (_root_.Pion.I64.sub a.h1 b.h1) (_root_.Pion.I64.sub a.h2 b.h2) (_root_.Pion.I64.sub a.h3 b.h3) (_root_.Pion.I64.sub a.h4 b.h4) (_root_.Pion.I64.sub a.h5 b.h5) (_root_.Pion.I64.sub a.h6 b.h6) (_root_.Pion.I64.sub a.h7 b.h7) (_root_.Pion.I64.sub a.h8 b.h8) (_root_.Pion.I64.sub a.h9 b.h9))

/-- `fn:crypto::fe_cmov` -/
def fe_cmov (a : _root_.crypto.Fe) (b : _root_.crypto.Fe) (flag : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.crypto.Fe := do
  let mask := (_root_.Pion.I64.sub 0#i64 flag)
  _root_.Aeneas.Std.Result.ok (_root_.crypto.Fe.mk (_root_.Pion.I64.bxor a.h0 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h0 b.h0))) (_root_.Pion.I64.bxor a.h1 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h1 b.h1))) (_root_.Pion.I64.bxor a.h2 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h2 b.h2))) (_root_.Pion.I64.bxor a.h3 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h3 b.h3))) (_root_.Pion.I64.bxor a.h4 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h4 b.h4))) (_root_.Pion.I64.bxor a.h5 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h5 b.h5))) (_root_.Pion.I64.bxor a.h6 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h6 b.h6))) (_root_.Pion.I64.bxor a.h7 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h7 b.h7))) (_root_.Pion.I64.bxor a.h8 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h8 b.h8))) (_root_.Pion.I64.bxor a.h9 (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h9 b.h9))))

/-- `fn:crypto::fe_mul` -/
def fe_mul (f : _root_.crypto.Fe) (g : _root_.crypto.Fe) :
    _root_.Aeneas.Std.Result _root_.crypto.Fe := do
  let f0 := f.h0
  let f1 := f.h1
  let f2 := f.h2
  let f3 := f.h3
  let f4 := f.h4
  let f5 := f.h5
  let f6 := f.h6
  let f7 := f.h7
  let f8 := f.h8
  let f9 := f.h9
  let g0 := g.h0
  let g1 := g.h1
  let g2 := g.h2
  let g3 := g.h3
  let g4 := g.h4
  let g5 := g.h5
  let g6 := g.h6
  let g7 := g.h7
  let g8 := g.h8
  let g9 := g.h9
  let g1_19 := (_root_.Pion.I64.mul 19#i64 g1)
  let g2_19 := (_root_.Pion.I64.mul 19#i64 g2)
  let g3_19 := (_root_.Pion.I64.mul 19#i64 g3)
  let g4_19 := (_root_.Pion.I64.mul 19#i64 g4)
  let g5_19 := (_root_.Pion.I64.mul 19#i64 g5)
  let g6_19 := (_root_.Pion.I64.mul 19#i64 g6)
  let g7_19 := (_root_.Pion.I64.mul 19#i64 g7)
  let g8_19 := (_root_.Pion.I64.mul 19#i64 g8)
  let g9_19 := (_root_.Pion.I64.mul 19#i64 g9)
  let f1_2 := (_root_.Pion.I64.mul 2#i64 f1)
  let f3_2 := (_root_.Pion.I64.mul 2#i64 f3)
  let f5_2 := (_root_.Pion.I64.mul 2#i64 f5)
  let f7_2 := (_root_.Pion.I64.mul 2#i64 f7)
  let f9_2 := (_root_.Pion.I64.mul 2#i64 f9)
  let h0 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g0) (_root_.Pion.I64.mul f1_2 g9_19)) (_root_.Pion.I64.mul f2 g8_19)) (_root_.Pion.I64.mul f3_2 g7_19)) (_root_.Pion.I64.mul f4 g6_19)) (_root_.Pion.I64.mul f5_2 g5_19)) (_root_.Pion.I64.mul f6 g4_19)) (_root_.Pion.I64.mul f7_2 g3_19)) (_root_.Pion.I64.mul f8 g2_19)) (_root_.Pion.I64.mul f9_2 g1_19))
  let h1 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g1) (_root_.Pion.I64.mul f1 g0)) (_root_.Pion.I64.mul f2 g9_19)) (_root_.Pion.I64.mul f3 g8_19)) (_root_.Pion.I64.mul f4 g7_19)) (_root_.Pion.I64.mul f5 g6_19)) (_root_.Pion.I64.mul f6 g5_19)) (_root_.Pion.I64.mul f7 g4_19)) (_root_.Pion.I64.mul f8 g3_19)) (_root_.Pion.I64.mul f9 g2_19))
  let h2 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g2) (_root_.Pion.I64.mul f1_2 g1)) (_root_.Pion.I64.mul f2 g0)) (_root_.Pion.I64.mul f3_2 g9_19)) (_root_.Pion.I64.mul f4 g8_19)) (_root_.Pion.I64.mul f5_2 g7_19)) (_root_.Pion.I64.mul f6 g6_19)) (_root_.Pion.I64.mul f7_2 g5_19)) (_root_.Pion.I64.mul f8 g4_19)) (_root_.Pion.I64.mul f9_2 g3_19))
  let h3 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g3) (_root_.Pion.I64.mul f1 g2)) (_root_.Pion.I64.mul f2 g1)) (_root_.Pion.I64.mul f3 g0)) (_root_.Pion.I64.mul f4 g9_19)) (_root_.Pion.I64.mul f5 g8_19)) (_root_.Pion.I64.mul f6 g7_19)) (_root_.Pion.I64.mul f7 g6_19)) (_root_.Pion.I64.mul f8 g5_19)) (_root_.Pion.I64.mul f9 g4_19))
  let h4 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g4) (_root_.Pion.I64.mul f1_2 g3)) (_root_.Pion.I64.mul f2 g2)) (_root_.Pion.I64.mul f3_2 g1)) (_root_.Pion.I64.mul f4 g0)) (_root_.Pion.I64.mul f5_2 g9_19)) (_root_.Pion.I64.mul f6 g8_19)) (_root_.Pion.I64.mul f7_2 g7_19)) (_root_.Pion.I64.mul f8 g6_19)) (_root_.Pion.I64.mul f9_2 g5_19))
  let h5 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g5) (_root_.Pion.I64.mul f1 g4)) (_root_.Pion.I64.mul f2 g3)) (_root_.Pion.I64.mul f3 g2)) (_root_.Pion.I64.mul f4 g1)) (_root_.Pion.I64.mul f5 g0)) (_root_.Pion.I64.mul f6 g9_19)) (_root_.Pion.I64.mul f7 g8_19)) (_root_.Pion.I64.mul f8 g7_19)) (_root_.Pion.I64.mul f9 g6_19))
  let h6 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g6) (_root_.Pion.I64.mul f1_2 g5)) (_root_.Pion.I64.mul f2 g4)) (_root_.Pion.I64.mul f3_2 g3)) (_root_.Pion.I64.mul f4 g2)) (_root_.Pion.I64.mul f5_2 g1)) (_root_.Pion.I64.mul f6 g0)) (_root_.Pion.I64.mul f7_2 g9_19)) (_root_.Pion.I64.mul f8 g8_19)) (_root_.Pion.I64.mul f9_2 g7_19))
  let h7 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g7) (_root_.Pion.I64.mul f1 g6)) (_root_.Pion.I64.mul f2 g5)) (_root_.Pion.I64.mul f3 g4)) (_root_.Pion.I64.mul f4 g3)) (_root_.Pion.I64.mul f5 g2)) (_root_.Pion.I64.mul f6 g1)) (_root_.Pion.I64.mul f7 g0)) (_root_.Pion.I64.mul f8 g9_19)) (_root_.Pion.I64.mul f9 g8_19))
  let h8 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g8) (_root_.Pion.I64.mul f1_2 g7)) (_root_.Pion.I64.mul f2 g6)) (_root_.Pion.I64.mul f3_2 g5)) (_root_.Pion.I64.mul f4 g4)) (_root_.Pion.I64.mul f5_2 g3)) (_root_.Pion.I64.mul f6 g2)) (_root_.Pion.I64.mul f7_2 g1)) (_root_.Pion.I64.mul f8 g0)) (_root_.Pion.I64.mul f9_2 g9_19))
  let h9 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 g9) (_root_.Pion.I64.mul f1 g8)) (_root_.Pion.I64.mul f2 g7)) (_root_.Pion.I64.mul f3 g6)) (_root_.Pion.I64.mul f4 g5)) (_root_.Pion.I64.mul f5 g4)) (_root_.Pion.I64.mul f6 g3)) (_root_.Pion.I64.mul f7 g2)) (_root_.Pion.I64.mul f8 g1)) (_root_.Pion.I64.mul f9 g0))
  let c0 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h0 33554432#i64) 26#i32
  let h11 := (_root_.Pion.I64.add h1 c0)
  let __t_1 ← _root_.Pion.I64.shl_i32 c0 26#i32
  let h01 := (_root_.Pion.I64.sub h0 __t_1)
  let c4 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h4 33554432#i64) 26#i32
  let h51 := (_root_.Pion.I64.add h5 c4)
  let __t_3 ← _root_.Pion.I64.shl_i32 c4 26#i32
  let h41 := (_root_.Pion.I64.sub h4 __t_3)
  let c1 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h11 16777216#i64) 25#i32
  let h21 := (_root_.Pion.I64.add h2 c1)
  let __t_5 ← _root_.Pion.I64.shl_i32 c1 25#i32
  let h12 := (_root_.Pion.I64.sub h11 __t_5)
  let c5 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h51 16777216#i64) 25#i32
  let h61 := (_root_.Pion.I64.add h6 c5)
  let __t_7 ← _root_.Pion.I64.shl_i32 c5 25#i32
  let h52 := (_root_.Pion.I64.sub h51 __t_7)
  let c2 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h21 33554432#i64) 26#i32
  let h31 := (_root_.Pion.I64.add h3 c2)
  let __t_9 ← _root_.Pion.I64.shl_i32 c2 26#i32
  let h22 := (_root_.Pion.I64.sub h21 __t_9)
  let c6 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h61 33554432#i64) 26#i32
  let h71 := (_root_.Pion.I64.add h7 c6)
  let __t_11 ← _root_.Pion.I64.shl_i32 c6 26#i32
  let h62 := (_root_.Pion.I64.sub h61 __t_11)
  let c3 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h31 16777216#i64) 25#i32
  let h42 := (_root_.Pion.I64.add h41 c3)
  let __t_13 ← _root_.Pion.I64.shl_i32 c3 25#i32
  let h32 := (_root_.Pion.I64.sub h31 __t_13)
  let c7 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h71 16777216#i64) 25#i32
  let h81 := (_root_.Pion.I64.add h8 c7)
  let __t_15 ← _root_.Pion.I64.shl_i32 c7 25#i32
  let h72 := (_root_.Pion.I64.sub h71 __t_15)
  let c4b ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h42 33554432#i64) 26#i32
  let h53 := (_root_.Pion.I64.add h52 c4b)
  let __t_17 ← _root_.Pion.I64.shl_i32 c4b 26#i32
  let h43 := (_root_.Pion.I64.sub h42 __t_17)
  let c8 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h81 33554432#i64) 26#i32
  let h91 := (_root_.Pion.I64.add h9 c8)
  let __t_19 ← _root_.Pion.I64.shl_i32 c8 26#i32
  let h82 := (_root_.Pion.I64.sub h81 __t_19)
  let c9 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h91 16777216#i64) 25#i32
  let h02 := (_root_.Pion.I64.add h01 (_root_.Pion.I64.mul c9 19#i64))
  let __t_21 ← _root_.Pion.I64.shl_i32 c9 25#i32
  let h92 := (_root_.Pion.I64.sub h91 __t_21)
  let c0b ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h02 33554432#i64) 26#i32
  let h13 := (_root_.Pion.I64.add h12 c0b)
  let __t_23 ← _root_.Pion.I64.shl_i32 c0b 26#i32
  let h03 := (_root_.Pion.I64.sub h02 __t_23)
  _root_.Aeneas.Std.Result.ok (_root_.crypto.Fe.mk h03 h13 h22 h32 h43 h53 h62 h72 h82 h92)

/-- `fn:crypto::fe_sq` -/
def fe_sq (f : _root_.crypto.Fe) :
    _root_.Aeneas.Std.Result _root_.crypto.Fe := do
  let f0 := f.h0
  let f1 := f.h1
  let f2 := f.h2
  let f3 := f.h3
  let f4 := f.h4
  let f5 := f.h5
  let f6 := f.h6
  let f7 := f.h7
  let f8 := f.h8
  let f9 := f.h9
  let f0_2 := (_root_.Pion.I64.mul 2#i64 f0)
  let f1_2 := (_root_.Pion.I64.mul 2#i64 f1)
  let f2_2 := (_root_.Pion.I64.mul 2#i64 f2)
  let f3_2 := (_root_.Pion.I64.mul 2#i64 f3)
  let f4_2 := (_root_.Pion.I64.mul 2#i64 f4)
  let f5_2 := (_root_.Pion.I64.mul 2#i64 f5)
  let f6_2 := (_root_.Pion.I64.mul 2#i64 f6)
  let f7_2 := (_root_.Pion.I64.mul 2#i64 f7)
  let f5_38 := (_root_.Pion.I64.mul 38#i64 f5)
  let f6_19 := (_root_.Pion.I64.mul 19#i64 f6)
  let f7_38 := (_root_.Pion.I64.mul 38#i64 f7)
  let f8_19 := (_root_.Pion.I64.mul 19#i64 f8)
  let f9_38 := (_root_.Pion.I64.mul 38#i64 f9)
  let h0 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0 f0) (_root_.Pion.I64.mul f1_2 f9_38)) (_root_.Pion.I64.mul f2_2 f8_19)) (_root_.Pion.I64.mul f3_2 f7_38)) (_root_.Pion.I64.mul f4_2 f6_19)) (_root_.Pion.I64.mul f5 f5_38))
  let h1 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f1) (_root_.Pion.I64.mul f2 f9_38)) (_root_.Pion.I64.mul f3_2 f8_19)) (_root_.Pion.I64.mul f4 f7_38)) (_root_.Pion.I64.mul f5_2 f6_19))
  let h2 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f2) (_root_.Pion.I64.mul f1_2 f1)) (_root_.Pion.I64.mul f3_2 f9_38)) (_root_.Pion.I64.mul f4_2 f8_19)) (_root_.Pion.I64.mul f5_2 f7_38)) (_root_.Pion.I64.mul f6 f6_19))
  let h3 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f3) (_root_.Pion.I64.mul f1_2 f2)) (_root_.Pion.I64.mul f4 f9_38)) (_root_.Pion.I64.mul f5_2 f8_19)) (_root_.Pion.I64.mul f6 f7_38))
  let h4 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f4) (_root_.Pion.I64.mul f1_2 f3_2)) (_root_.Pion.I64.mul f2 f2)) (_root_.Pion.I64.mul f5_2 f9_38)) (_root_.Pion.I64.mul f6_2 f8_19)) (_root_.Pion.I64.mul f7 f7_38))
  let h5 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f5) (_root_.Pion.I64.mul f1_2 f4)) (_root_.Pion.I64.mul f2_2 f3)) (_root_.Pion.I64.mul f6 f9_38)) (_root_.Pion.I64.mul f7_2 f8_19))
  let h6 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f6) (_root_.Pion.I64.mul f1_2 f5_2)) (_root_.Pion.I64.mul f2_2 f4)) (_root_.Pion.I64.mul f3_2 f3)) (_root_.Pion.I64.mul f7_2 f9_38)) (_root_.Pion.I64.mul f8 f8_19))
  let h7 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f7) (_root_.Pion.I64.mul f1_2 f6)) (_root_.Pion.I64.mul f2_2 f5)) (_root_.Pion.I64.mul f3_2 f4)) (_root_.Pion.I64.mul f8 f9_38))
  let h8 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f8) (_root_.Pion.I64.mul f1_2 f7_2)) (_root_.Pion.I64.mul f2_2 f6)) (_root_.Pion.I64.mul f3_2 f5_2)) (_root_.Pion.I64.mul f4 f4)) (_root_.Pion.I64.mul f9 f9_38))
  let h9 := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul f0_2 f9) (_root_.Pion.I64.mul f1_2 f8)) (_root_.Pion.I64.mul f2_2 f7)) (_root_.Pion.I64.mul f3_2 f6)) (_root_.Pion.I64.mul f4_2 f5))
  let c0 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h0 33554432#i64) 26#i32
  let h11 := (_root_.Pion.I64.add h1 c0)
  let __t_1 ← _root_.Pion.I64.shl_i32 c0 26#i32
  let h01 := (_root_.Pion.I64.sub h0 __t_1)
  let c4 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h4 33554432#i64) 26#i32
  let h51 := (_root_.Pion.I64.add h5 c4)
  let __t_3 ← _root_.Pion.I64.shl_i32 c4 26#i32
  let h41 := (_root_.Pion.I64.sub h4 __t_3)
  let c1 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h11 16777216#i64) 25#i32
  let h21 := (_root_.Pion.I64.add h2 c1)
  let __t_5 ← _root_.Pion.I64.shl_i32 c1 25#i32
  let h12 := (_root_.Pion.I64.sub h11 __t_5)
  let c5 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h51 16777216#i64) 25#i32
  let h61 := (_root_.Pion.I64.add h6 c5)
  let __t_7 ← _root_.Pion.I64.shl_i32 c5 25#i32
  let h52 := (_root_.Pion.I64.sub h51 __t_7)
  let c2 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h21 33554432#i64) 26#i32
  let h31 := (_root_.Pion.I64.add h3 c2)
  let __t_9 ← _root_.Pion.I64.shl_i32 c2 26#i32
  let h22 := (_root_.Pion.I64.sub h21 __t_9)
  let c6 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h61 33554432#i64) 26#i32
  let h71 := (_root_.Pion.I64.add h7 c6)
  let __t_11 ← _root_.Pion.I64.shl_i32 c6 26#i32
  let h62 := (_root_.Pion.I64.sub h61 __t_11)
  let c3 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h31 16777216#i64) 25#i32
  let h42 := (_root_.Pion.I64.add h41 c3)
  let __t_13 ← _root_.Pion.I64.shl_i32 c3 25#i32
  let h32 := (_root_.Pion.I64.sub h31 __t_13)
  let c7 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h71 16777216#i64) 25#i32
  let h81 := (_root_.Pion.I64.add h8 c7)
  let __t_15 ← _root_.Pion.I64.shl_i32 c7 25#i32
  let h72 := (_root_.Pion.I64.sub h71 __t_15)
  let c4b ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h42 33554432#i64) 26#i32
  let h53 := (_root_.Pion.I64.add h52 c4b)
  let __t_17 ← _root_.Pion.I64.shl_i32 c4b 26#i32
  let h43 := (_root_.Pion.I64.sub h42 __t_17)
  let c8 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h81 33554432#i64) 26#i32
  let h91 := (_root_.Pion.I64.add h9 c8)
  let __t_19 ← _root_.Pion.I64.shl_i32 c8 26#i32
  let h82 := (_root_.Pion.I64.sub h81 __t_19)
  let c9 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h91 16777216#i64) 25#i32
  let h02 := (_root_.Pion.I64.add h01 (_root_.Pion.I64.mul c9 19#i64))
  let __t_21 ← _root_.Pion.I64.shl_i32 c9 25#i32
  let h92 := (_root_.Pion.I64.sub h91 __t_21)
  let c0b ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add h02 33554432#i64) 26#i32
  let h13 := (_root_.Pion.I64.add h12 c0b)
  let __t_23 ← _root_.Pion.I64.shl_i32 c0b 26#i32
  let h03 := (_root_.Pion.I64.sub h02 __t_23)
  _root_.Aeneas.Std.Result.ok (_root_.crypto.Fe.mk h03 h13 h22 h32 h43 h53 h62 h72 h82 h92)

/-- `fn:crypto::ct_eq_nibble` -/
def ct_eq_nibble (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub (_root_.Pion.I32.bxor a b) 1#i32) 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.band (_root_.Pion.I32.to_int64 __t) 1#i64)

/-- `fn:crypto::hex_nibble_val` -/
def hex_nibble_val (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 97#i32) 10#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 65#i32) 10#i32) else (-1)#i32)))

/-- `fn:crypto::hkdf_sha256_blocks` -/
def hkdf_sha256_blocks (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div (_root_.Pion.I32.add len 31#i32) 32#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:crypto::hkdf_sha1_valid_len` -/
def hkdf_sha1_valid_len (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (len >= 0#i32)) && (_root_.Decidable.decide (len <= (_root_.Pion.I32.mul 255#i32 20#i32))))

/-- `fn:crypto::hkdf_sha1_blocks` -/
def hkdf_sha1_blocks (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div (_root_.Pion.I32.add len 19#i32) 20#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:crypto::rsa_pss_em_len_ok` -/
def rsa_pss_em_len_ok (em_len : _root_.Aeneas.Std.I32) (h_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (em_len >= (_root_.Pion.I32.add (_root_.Pion.I32.add h_len h_len) 2#i32)))

/-- `fn:crypto::salsa20_is_valid_key_len` -/
def salsa20_is_valid_key_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (n == 32#i32)

/-- `fn:crypto::salsa20_counter_fits` -/
def salsa20_counter_fits (counter : _root_.Aeneas.Std.U64) (blocks : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if blocks = 0#u64 then _root_.Bool.true else (_root_.Decidable.decide ((_root_.Pion.U64.sub blocks 1#u64) <= (_root_.Pion.U64.sub 18446744073709551615#u64 counter))))

/-- `fn:crypto::x25519_clamp_low_byte` -/
def x25519_clamp_low_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band b 248#i32)

/-- `fn:crypto::x25519_clamp_high_byte` -/
def x25519_clamp_high_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.band b 127#i32) 64#i32)

/-- `fn:crypto::fe_cswap_pair` -/
def fe_cswap_pair (a : _root_.crypto.Fe) (b : _root_.crypto.Fe) (swap : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.crypto.Fe × _root_.crypto.Fe) := do
  let mask := (_root_.Pion.I64.sub 0#i64 swap)
  let d0 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h0 b.h0))
  let d1 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h1 b.h1))
  let d2 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h2 b.h2))
  let d3 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h3 b.h3))
  let d4 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h4 b.h4))
  let d5 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h5 b.h5))
  let d6 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h6 b.h6))
  let d7 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h7 b.h7))
  let d8 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h8 b.h8))
  let d9 := (_root_.Pion.I64.band mask (_root_.Pion.I64.bxor a.h9 b.h9))
  _root_.Aeneas.Std.Result.ok ((_root_.crypto.Fe.mk (_root_.Pion.I64.bxor a.h0 d0) (_root_.Pion.I64.bxor a.h1 d1) (_root_.Pion.I64.bxor a.h2 d2) (_root_.Pion.I64.bxor a.h3 d3) (_root_.Pion.I64.bxor a.h4 d4) (_root_.Pion.I64.bxor a.h5 d5) (_root_.Pion.I64.bxor a.h6 d6) (_root_.Pion.I64.bxor a.h7 d7) (_root_.Pion.I64.bxor a.h8 d8) (_root_.Pion.I64.bxor a.h9 d9)), (_root_.crypto.Fe.mk (_root_.Pion.I64.bxor b.h0 d0) (_root_.Pion.I64.bxor b.h1 d1) (_root_.Pion.I64.bxor b.h2 d2) (_root_.Pion.I64.bxor b.h3 d3) (_root_.Pion.I64.bxor b.h4 d4) (_root_.Pion.I64.bxor b.h5 d5) (_root_.Pion.I64.bxor b.h6 d6) (_root_.Pion.I64.bxor b.h7 d7) (_root_.Pion.I64.bxor b.h8 d8) (_root_.Pion.I64.bxor b.h9 d9)))

/-- `fn:crypto::xchacha20_is_valid_nonce_len` -/
def xchacha20_is_valid_nonce_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (n == 24#i32)

end crypto
