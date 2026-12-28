/- Models of functions of the package `mlkem768`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Mlkem768
import Models.MlkemCore
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace mlkem768

/-- `fn:mlkem768::csubq` -/
def csubq (r : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.csubq r
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::barrett_reduce` -/
def barrett_reduce (a : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.barrett_reduce a
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::montgomery_reduce` -/
def montgomery_reduce (a : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.montgomery_reduce a
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::fq_mul_mont` -/
def fq_mul_mont (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.fq_mul_mont a b
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::fq_add` -/
def fq_add (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.fq_add a b
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::fq_sub` -/
def fq_sub (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.fq_sub a b
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::fq_mul` -/
def fq_mul (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.fq_mul a b
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::compress_d` -/
def compress_d (x : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.compress_d x d
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::decompress_d` -/
def decompress_d (y : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.decompress_d y d
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::poly_ntt` -/
def poly_ntt (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.poly_ntt f zetas
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::poly_inv_ntt` -/
def poly_inv_ntt (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.poly_inv_ntt f zetas
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::poly_basemul_acc` -/
def poly_basemul_acc (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (g : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (gammas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let h1 ← _root_.mlkem_core.poly_basemul_acc h f g gammas
  _root_.Aeneas.Std.Result.ok h1

/-- `fn:mlkem768::poly_add_assign` -/
def poly_add_assign (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let h1 ← _root_.mlkem_core.poly_add_assign h f
  _root_.Aeneas.Std.Result.ok h1

/-- `fn:mlkem768::poly_rsub_assign` -/
def poly_rsub_assign (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let h1 ← _root_.mlkem_core.poly_rsub_assign h f
  _root_.Aeneas.Std.Result.ok h1

/-- `fn:mlkem768::poly_zero` -/
def poly_zero (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let h1 ← _root_.mlkem_core.poly_zero h
  _root_.Aeneas.Std.Result.ok h1

/-- `fn:mlkem768::poly_compress` -/
def poly_compress (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.poly_compress f d
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::poly_decompress` -/
def poly_decompress (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.poly_decompress f d
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::byte_encode` -/
def byte_encode (out : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out1 ← _root_.mlkem_core.byte_encode out off f d
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:mlkem768::byte_decode` -/
def byte_decode (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.byte_decode f b off d
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::byte_encode_12` -/
def byte_encode_12 (out : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let out1 ← _root_.mlkem_core.byte_encode_12 out off f
  _root_.Aeneas.Std.Result.ok out1

/-- `fn:mlkem768::byte_decode_12` -/
def byte_decode_12 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.byte_decode_12 f b off
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::check_ek_modulus` -/
def check_ek_modulus (ek : _root_.Pion.Bytes) (k : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.mlkem_core.check_ek_modulus ek k
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::poly_cbd2` -/
def poly_cbd2 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.poly_cbd2 f b off
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem768::rej_uniform` -/
def rej_uniform (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (ctr : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) := do
  let (__t_1, f1) ← _root_.mlkem_core.rej_uniform f ctr buf len
  _root_.Aeneas.Std.Result.ok (__t_1, f1)

/-- `fn:mlkem768::ct_neq_mask` -/
def ct_neq_mask (a : _root_.Pion.Bytes) (a_off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (b_off : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.ct_neq_mask a a_off b b_off n
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem768::ct_select_bytes` -/
def ct_select_bytes (dst : _root_.Pion.Bytes) (src : _root_.Pion.Bytes) (n : _root_.Aeneas.Std.I32) (mask : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let dst1 ← _root_.mlkem_core.ct_select_bytes dst src n mask
  _root_.Aeneas.Std.Result.ok dst1

/-- `fn:mlkem768::zeroize_bytes` -/
def zeroize_bytes (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let b1 ← _root_.mlkem_core.zeroize_bytes b
  _root_.Aeneas.Std.Result.ok b1

/-- `fn:mlkem768::zeroize_poly` -/
def zeroize_poly (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let f1 ← _root_.mlkem_core.zeroize_poly f
  _root_.Aeneas.Std.Result.ok f1

end mlkem768
