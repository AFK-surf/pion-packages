/- Models of functions of the package `mldsa65`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Mldsa65
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace mldsa65

/-- Pion `mldsa65::PkLayout`. -/
abbrev PkLayout := _root_.Pt.mldsa65.PkLayout
@[match_pattern] abbrev PkLayout.mk := @_root_.Pt.mldsa65.PkLayout.mk

/-- Pion `mldsa65::SkLayout`. -/
abbrev SkLayout := _root_.Pt.mldsa65.SkLayout
@[match_pattern] abbrev SkLayout.mk := @_root_.Pt.mldsa65.SkLayout.mk

/-- Pion `mldsa65::SigLayout`. -/
abbrev SigLayout := _root_.Pt.mldsa65.SigLayout
@[match_pattern] abbrev SigLayout.mk := @_root_.Pt.mldsa65.SigLayout.mk

def q : _root_.Aeneas.Std.I32 := 8380417#i32

def gamma2 : _root_.Aeneas.Std.I32 := 261888#i32

def rho_bytes : _root_.Aeneas.Std.I32 := 32#i32

def t1_bits : _root_.Aeneas.Std.I32 := 10#i32

def t1_poly_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul 32#i32 _root_.mldsa65.t1_bits)

def k : _root_.Aeneas.Std.I32 := 6#i32

def pk_t1_len : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.t1_poly_bytes
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul _root_.mldsa65.k __t)

def public_key_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.pk_t1_len
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add _root_.mldsa65.rho_bytes __t)

def sk_key_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok _root_.mldsa65.rho_bytes

def sk_tr_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.sk_key_offset
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t _root_.mldsa65.rho_bytes)

def digest_bytes : _root_.Aeneas.Std.I32 := 64#i32

def sk_s1_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.sk_tr_offset
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t _root_.mldsa65.digest_bytes)

def small_bits : _root_.Aeneas.Std.I32 := 4#i32

def small_poly_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul 32#i32 _root_.mldsa65.small_bits)

def l : _root_.Aeneas.Std.I32 := 5#i32

def sk_s2_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.sk_s1_offset
  let __t_1 ← _root_.mldsa65.small_poly_bytes
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t (_root_.Pion.I32.mul _root_.mldsa65.l __t_1))

def sk_t0_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.sk_s2_offset
  let __t_1 ← _root_.mldsa65.small_poly_bytes
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t (_root_.Pion.I32.mul _root_.mldsa65.k __t_1))

def d : _root_.Aeneas.Std.I32 := 13#i32

def t0_poly_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul 32#i32 _root_.mldsa65.d)

def secret_key_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.sk_t0_offset
  let __t_1 ← _root_.mldsa65.t0_poly_bytes
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t (_root_.Pion.I32.mul _root_.mldsa65.k __t_1))

def lambda : _root_.Aeneas.Std.I32 := 192#i32

def challenge_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div _root_.mldsa65.lambda 4#i32
  _root_.Aeneas.Std.Result.ok __t

def z_bits : _root_.Aeneas.Std.I32 := 20#i32

def z_poly_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul 32#i32 _root_.mldsa65.z_bits)

def sig_z_len : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.z_poly_bytes
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.mul _root_.mldsa65.l __t)

def hint_offset : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.challenge_bytes
  let __t_1 ← _root_.mldsa65.sig_z_len
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t __t_1)

def omega : _root_.Aeneas.Std.I32 := 55#i32

def hint_len : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add _root_.mldsa65.omega _root_.mldsa65.k)

def signature_bytes : _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.hint_offset
  let __t_1 ← _root_.mldsa65.hint_len
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t __t_1)

def n : _root_.Aeneas.Std.I32 := 256#i32

/-- `fn:mldsa65::reduce_once` -/
def reduce_once (x : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let r := (_root_.Pion.I32.sub x _root_.mldsa65.q)
  let __t ← _root_.Pion.I32.shr r 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add r (_root_.Pion.I32.band __t _root_.mldsa65.q))

/-- `fn:mldsa65::canonical` -/
def canonical (x : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr x 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add x (_root_.Pion.I32.band __t _root_.mldsa65.q))

/-- `fn:mldsa65::centered` -/
def centered (x : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div _root_.mldsa65.q 2#i32
  let __t_1 ← _root_.Pion.I32.shr (_root_.Pion.I32.sub __t x) 31#i32
  let mask := (_root_.Pion.I32.band __t_1 _root_.mldsa65.q)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub x mask)

/-- `fn:mldsa65::barrett_i64` -/
def barrett_i64 (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I64.shr_i32 x 22#i32
  let __t_1 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.mul __t 16793614#i64) 25#i32
  let quotient := (_root_.Pion.I64.to_int __t_1)
  let __t_2 ← _root_.mldsa65.reduce_once (_root_.Pion.I64.to_int (_root_.Pion.I64.sub x (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 quotient) 8380417#i64)))
  _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:mldsa65::fq_mul` -/
def fq_mul (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.barrett_i64 (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a) (_root_.Pion.I32.to_int64 b))
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mldsa65::dot5_reduce` -/
def dot5_reduce (a0 : _root_.Aeneas.Std.I32) (b0 : _root_.Aeneas.Std.I32) (a1 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) (a2 : _root_.Aeneas.Std.I32) (b2 : _root_.Aeneas.Std.I32) (a3 : _root_.Aeneas.Std.I32) (b3 : _root_.Aeneas.Std.I32) (a4 : _root_.Aeneas.Std.I32) (b4 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let acc := (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.add (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a0) (_root_.Pion.I32.to_int64 b0)) (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a1) (_root_.Pion.I32.to_int64 b1))) (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a2) (_root_.Pion.I32.to_int64 b2))) (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a3) (_root_.Pion.I32.to_int64 b3))) (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a4) (_root_.Pion.I32.to_int64 b4)))
  let __t ← _root_.mldsa65.barrett_i64 acc
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mldsa65::power2round_hi` -/
def power2round_hi (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub (_root_.Pion.I32.add value 4096#i32) 1#i32) 13#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mldsa65::power2round_lo` -/
def power2round_lo (value : _root_.Aeneas.Std.I32) (high : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl high 13#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub value __t)

/-- `fn:mldsa65::high_unwrapped` -/
def high_unwrapped (x : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.add x 127#i32) 7#i32
  let __t_1 ← _root_.Pion.I32.shl 1#i32 21#i32
  let __t_2 ← _root_.Pion.I32.shr (_root_.Pion.I32.add (_root_.Pion.I32.mul __t 1025#i32) __t_1) 22#i32
  _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:mldsa65::high_bits` -/
def high_bits (x : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mldsa65.high_unwrapped x
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band __t 15#i32)

/-- `fn:mldsa65::low_bits` -/
def low_bits (x : _root_.Aeneas.Std.I32) (high : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr high 4#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub (_root_.Pion.I32.sub x (_root_.Pion.I32.mul high (_root_.Pion.I32.mul 2#i32 _root_.mldsa65.gamma2))) __t)

/-- `fn:mldsa65::make_hint_bit` -/
def make_hint_bit (r : _root_.Aeneas.Std.I32) (ct0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let high ← _root_.mldsa65.high_unwrapped r
  let __t_1 ← _root_.mldsa65.reduce_once (_root_.Pion.I32.add r ct0)
  let other ← _root_.mldsa65.high_bits __t_1
  let delta := (_root_.Pion.I32.bxor (_root_.Pion.I32.band high 15#i32) other)
  let __t_3 ← _root_.Pion.I32.shr (_root_.Pion.I32.add delta 15#i32) 4#i32
  _root_.Aeneas.Std.Result.ok __t_3

/-- `fn:mldsa65::use_hint_coeff` -/
def use_hint_coeff (value : _root_.Aeneas.Std.I32) (hint_bit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let high ← _root_.mldsa65.high_unwrapped value
  let __t_1 ← _root_.mldsa65.low_bits value high
  let direction := (if __t_1 > 0#i32 then 1#i32 else (-1)#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band (_root_.Pion.I32.add high (_root_.Pion.I32.mul hint_bit direction)) 15#i32)

/-- `fn:mldsa65::norm_violation` -/
def norm_violation (x : _root_.Aeneas.Std.I32) (bound : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let sign ← _root_.Pion.I32.shr x 31#i32
  let magnitude := (_root_.Pion.I32.sub (_root_.Pion.I32.bxor x sign) sign)
  let __t_1 ← _root_.Pion.I32.shr (_root_.Pion.I32.sub (_root_.Pion.I32.sub bound 1#i32) magnitude) 31#i32
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:mldsa65::mldsa65_pk_layout` -/
def mldsa65_pk_layout :
    _root_.Aeneas.Std.Result _root_.mldsa65.PkLayout := do
  let __t ← _root_.mldsa65.pk_t1_len
  let __t_1 ← _root_.mldsa65.public_key_bytes
  _root_.Aeneas.Std.Result.ok (_root_.mldsa65.PkLayout.mk _root_.mldsa65.rho_bytes _root_.mldsa65.rho_bytes __t __t_1)

/-- `fn:mldsa65::mldsa65_sk_layout` -/
def mldsa65_sk_layout :
    _root_.Aeneas.Std.Result _root_.mldsa65.SkLayout := do
  let __t ← _root_.mldsa65.sk_key_offset
  let __t_1 ← _root_.mldsa65.sk_tr_offset
  let __t_2 ← _root_.mldsa65.sk_s1_offset
  let __t_3 ← _root_.mldsa65.sk_s2_offset
  let __t_4 ← _root_.mldsa65.sk_t0_offset
  let __t_5 ← _root_.mldsa65.secret_key_bytes
  _root_.Aeneas.Std.Result.ok (_root_.mldsa65.SkLayout.mk _root_.mldsa65.rho_bytes __t __t_1 __t_2 __t_3 __t_4 __t_5)

/-- `fn:mldsa65::mldsa65_sig_layout` -/
def mldsa65_sig_layout :
    _root_.Aeneas.Std.Result _root_.mldsa65.SigLayout := do
  let __t ← _root_.mldsa65.challenge_bytes
  let __t_1 ← _root_.mldsa65.challenge_bytes
  let __t_2 ← _root_.mldsa65.sig_z_len
  let __t_3 ← _root_.mldsa65.hint_offset
  let __t_4 ← _root_.mldsa65.hint_len
  let __t_5 ← _root_.mldsa65.signature_bytes
  _root_.Aeneas.Std.Result.ok (_root_.mldsa65.SigLayout.mk __t __t_1 __t_2 __t_3 __t_4 __t_5)

/-- `fn:mldsa65::hint_index_step_valid` -/
def hint_index_step_valid (in_row : _root_.Bool) (prev : _root_.Aeneas.Std.I32) (idx : _root_.Aeneas.Std.I32) (used : _root_.Aeneas.Std.I32) (end_count : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if in_row then ((((((_root_.Decidable.decide (used >= 0#i32)) && (_root_.Decidable.decide (used < end_count))) && (_root_.Decidable.decide (end_count <= _root_.mldsa65.omega))) && (_root_.Decidable.decide (prev < idx))) && (_root_.Decidable.decide (idx >= 0#i32))) && (_root_.Decidable.decide (idx < _root_.mldsa65.n))) else (((_root_.Decidable.decide (used >= 0#i32)) && (_root_.Decidable.decide (used < _root_.mldsa65.omega))) && (idx == 0#i32)))

/-- `fn:mldsa65::nonce_step_valid` -/
def nonce_step_valid (attempt : _root_.Aeneas.Std.I32) (lane : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul attempt _root_.mldsa65.l) lane)

end mldsa65
