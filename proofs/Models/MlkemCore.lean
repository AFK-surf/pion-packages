/- Models of functions of the package `mlkem_core`, kept by hand. -/
import Aeneas
import PionLean
import Pt.MlkemCore
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace mlkem_core

/-- Pion `mlkem_core::Layout`. -/
abbrev Layout := _root_.Pt.mlkem_core.Layout
@[match_pattern] abbrev Layout.mk := @_root_.Pt.mlkem_core.Layout.mk

/-- Pion `mlkem_core::ParameterSet`. -/
abbrev ParameterSet := _root_.Pt.mlkem_core.ParameterSet
@[match_pattern] abbrev ParameterSet.MlKem768 := @_root_.Pt.mlkem_core.ParameterSet.MlKem768
@[match_pattern] abbrev ParameterSet.MlKem1024 := @_root_.Pt.mlkem_core.ParameterSet.MlKem1024
deriving instance _root_.BEq for _root_.Pt.mlkem_core.ParameterSet
instance : _root_.Pion.Eq ParameterSet := { toBEq := _root_.inferInstance }

/-- `fn:mlkem_core::csubq` -/
def csubq (r : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let t := (_root_.Pion.I32.sub r 3329#i32)
  let __t ← _root_.Pion.I32.shr t 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add t (_root_.Pion.I32.band __t 3329#i32))

/-- `fn:mlkem_core::barrett_reduce` -/
def barrett_reduce (a : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.mul (_root_.Pion.I32.to_int64 a) 1290167#i64) 32#i32
  let t := (_root_.Pion.I64.to_int __t)
  let __t_1 ← _root_.mlkem_core.csubq (_root_.Pion.I32.sub a (_root_.Pion.I32.mul t 3329#i32))
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:mlkem_core::montgomery_reduce` -/
def montgomery_reduce (a : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let lo := (_root_.Pion.I32.band (_root_.Pion.I32.mul a 62209#i32) 65535#i32)
  let t := (_root_.Pion.I32.sub (_root_.Pion.I32.bxor lo 32768#i32) 32768#i32)
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub a (_root_.Pion.I32.mul t 3329#i32)) 16#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem_core::fq_mul_mont` -/
def fq_mul_mont (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let r ← _root_.mlkem_core.montgomery_reduce (_root_.Pion.I32.mul a b)
  let __t_1 ← _root_.Pion.I32.shr r 31#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add r (_root_.Pion.I32.band __t_1 3329#i32))

/-- `fn:mlkem_core::fq_add` -/
def fq_add (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.csubq (_root_.Pion.I32.add a b)
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem_core::fq_sub` -/
def fq_sub (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.csubq (_root_.Pion.I32.add (_root_.Pion.I32.sub a b) 3329#i32)
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem_core::fq_mul` -/
def fq_mul (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.mlkem_core.barrett_reduce (_root_.Pion.I32.mul a b)
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:mlkem_core::compress_d` -/
def compress_d (x : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl x d
  let y := (_root_.Pion.I32.to_int64 (_root_.Pion.I32.add __t 1664#i32))
  let __t_1 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.mul y 10321340#i64) 35#i32
  let __t_2 ← _root_.Pion.I32.shl 1#i32 d
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band (_root_.Pion.I64.to_int __t_1) (_root_.Pion.I32.sub __t_2 1#i32))

/-- `fn:mlkem_core::decompress_d` -/
def decompress_d (y : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl 1#i32 (_root_.Pion.I32.sub d 1#i32)
  let __t_1 ← _root_.Pion.I32.shr (_root_.Pion.I32.add (_root_.Pion.I32.mul y 3329#i32) __t) d
  _root_.Aeneas.Std.Result.ok __t_1

def poly_ntt_loop2.body (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (zeta : _root_.Aeneas.Std.I32) (j : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if j < (_root_.Pion.I32.add start len) then
    let __t_1 ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.add j len)
    let t ← _root_.mlkem_core.fq_mul zeta __t_1
    let fj ← _root_.Pion.FixedArray.get f j
    let __t_4 := (_root_.Pion.I32.add j len)
    let __t_5 ← _root_.mlkem_core.fq_sub fj t
    let f1 ← _root_.Pion.FixedArray.set f __t_4 __t_5
    let __t_7 := j
    let __t_8 ← _root_.mlkem_core.fq_add fj t
    let f2 ← _root_.Pion.FixedArray.set f1 __t_7 __t_8
    let j1 := (_root_.Pion.I32.add j 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (j1, f2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (j, f))

def poly_ntt_loop2 (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (zeta : _root_.Aeneas.Std.I32) (j : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (j, f) => _root_.mlkem_core.poly_ntt_loop2.body start len zeta j f) (j, f)

def poly_ntt_loop1.body (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if start < 256#i32 then
    let zeta ← _root_.Pion.ImmArray.get zetas i
    let i1 := (_root_.Pion.I32.add i 1#i32)
    let j := start
    let (j1, f1) ← _root_.mlkem_core.poly_ntt_loop2 start len zeta j f
    let start1 := (_root_.Pion.I32.add start (_root_.Pion.I32.mul 2#i32 len))
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (start1, i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (start, i, f))

def poly_ntt_loop1 (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (start, i, f) => _root_.mlkem_core.poly_ntt_loop1.body zetas len start i f) (start, i, f)

def poly_ntt_loop0.body (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if len >= 2#i32 then
    let start := 0#i32
    let (start1, i1, f1) ← _root_.mlkem_core.poly_ntt_loop1 zetas len start i f
    let len1 ← _root_.Pion.I32.shr len 1#i32
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (len1, i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (len, i, f))

def poly_ntt_loop0 (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (len, i, f) => _root_.mlkem_core.poly_ntt_loop0.body zetas len i f) (len, i, f)

/-- `fn:mlkem_core::poly_ntt` -/
def poly_ntt (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 1#i32
  let len := 128#i32
  let (len1, i1, f1) ← _root_.mlkem_core.poly_ntt_loop0 zetas len i f
  _root_.Aeneas.Std.Result.ok f1

def poly_inv_ntt_loop2.body (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (zeta : _root_.Aeneas.Std.I32) (j : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if j < (_root_.Pion.I32.add start len) then
    let t ← _root_.Pion.FixedArray.get f j
    let u ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.add j len)
    let __t_3 := j
    let __t_4 ← _root_.mlkem_core.fq_add t u
    let f1 ← _root_.Pion.FixedArray.set f __t_3 __t_4
    let __t_6 := (_root_.Pion.I32.add j len)
    let __t_7 ← _root_.mlkem_core.fq_sub u t
    let __t_8 ← _root_.mlkem_core.fq_mul zeta __t_7
    let f2 ← _root_.Pion.FixedArray.set f1 __t_6 __t_8
    let j1 := (_root_.Pion.I32.add j 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (j1, f2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (j, f))

def poly_inv_ntt_loop2 (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (zeta : _root_.Aeneas.Std.I32) (j : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (j, f) => _root_.mlkem_core.poly_inv_ntt_loop2.body start len zeta j f) (j, f)

def poly_inv_ntt_loop1.body (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if start < 256#i32 then
    let zeta ← _root_.Pion.ImmArray.get zetas i
    let i1 := (_root_.Pion.I32.sub i 1#i32)
    let j := start
    let (j1, f1) ← _root_.mlkem_core.poly_inv_ntt_loop2 start len zeta j f
    let start1 := (_root_.Pion.I32.add start (_root_.Pion.I32.mul 2#i32 len))
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (start1, i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (start, i, f))

def poly_inv_ntt_loop1 (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (start, i, f) => _root_.mlkem_core.poly_inv_ntt_loop1.body zetas len start i f) (start, i, f)

def poly_inv_ntt_loop0.body (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if len <= 128#i32 then
    let start := 0#i32
    let (start1, i1, f1) ← _root_.mlkem_core.poly_inv_ntt_loop1 zetas len start i f
    let len1 ← _root_.Pion.I32.shl len 1#i32
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (len1, i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (len, i, f))

def poly_inv_ntt_loop0 (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (len : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (len, i, f) => _root_.mlkem_core.poly_inv_ntt_loop0.body zetas len i f) (len, i, f)

def poly_inv_ntt_loop3.body (k : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if k < 256#i32 then
    let __t_11 := k
    let __t_12 ← _root_.Pion.FixedArray.get f k
    let __t_13 ← _root_.mlkem_core.fq_mul __t_12 3303#i32
    let f1 ← _root_.Pion.FixedArray.set f __t_11 __t_13
    let k1 := (_root_.Pion.I32.add k 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (k1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, f))

def poly_inv_ntt_loop3 (k : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (k, f) => _root_.mlkem_core.poly_inv_ntt_loop3.body k f) (k, f)

/-- `fn:mlkem_core::poly_inv_ntt` -/
def poly_inv_ntt (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (zetas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 127#i32
  let len := 2#i32
  let (len1, i1, f1) ← _root_.mlkem_core.poly_inv_ntt_loop0 zetas len i f
  let k := 0#i32
  let (k1, f2) ← _root_.mlkem_core.poly_inv_ntt_loop3 k f1
  _root_.Aeneas.Std.Result.ok f2

def poly_basemul_acc_loop0.body (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (g : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (gammas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 128#i32 then
    let a0 ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.mul 2#i32 i)
    let a1 ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let b0 ← _root_.Pion.FixedArray.get g (_root_.Pion.I32.mul 2#i32 i)
    let b1 ← _root_.Pion.FixedArray.get g (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let __t_4 ← _root_.mlkem_core.fq_mul a0 b0
    let __t_5 ← _root_.mlkem_core.fq_mul a1 b1
    let __t_6 ← _root_.Pion.ImmArray.get gammas i
    let __t_7 ← _root_.mlkem_core.fq_mul __t_5 __t_6
    let c0 ← _root_.mlkem_core.fq_add __t_4 __t_7
    let __t_9 ← _root_.mlkem_core.fq_mul a0 b1
    let __t_10 ← _root_.mlkem_core.fq_mul a1 b0
    let c1 ← _root_.mlkem_core.fq_add __t_9 __t_10
    let __t_12 := (_root_.Pion.I32.mul 2#i32 i)
    let __t_13 ← _root_.Pion.FixedArray.get h (_root_.Pion.I32.mul 2#i32 i)
    let __t_14 ← _root_.mlkem_core.fq_add __t_13 c0
    let h1 ← _root_.Pion.FixedArray.set h __t_12 __t_14
    let __t_16 := (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let __t_17 ← _root_.Pion.FixedArray.get h1 (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let __t_18 ← _root_.mlkem_core.fq_add __t_17 c1
    let h2 ← _root_.Pion.FixedArray.set h1 __t_16 __t_18
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, h2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, h))

def poly_basemul_acc_loop0 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (g : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (gammas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, h) => _root_.mlkem_core.poly_basemul_acc_loop0.body f g gammas i h) (i, h)

/-- `fn:mlkem_core::poly_basemul_acc` -/
def poly_basemul_acc (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (g : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (gammas : (_root_.Pion.ImmArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, h1) ← _root_.mlkem_core.poly_basemul_acc_loop0 f g gammas i h
  _root_.Aeneas.Std.Result.ok h1

def poly_add_assign_loop0.body (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.FixedArray.get h i
    let __t_2 ← _root_.Pion.FixedArray.get f i
    let __t_3 ← _root_.mlkem_core.fq_add __t_1 __t_2
    let h1 ← _root_.Pion.FixedArray.set h __t __t_3
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, h1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, h))

def poly_add_assign_loop0 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, h) => _root_.mlkem_core.poly_add_assign_loop0.body f i h) (i, h)

/-- `fn:mlkem_core::poly_add_assign` -/
def poly_add_assign (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, h1) ← _root_.mlkem_core.poly_add_assign_loop0 f i h
  _root_.Aeneas.Std.Result.ok h1

def poly_rsub_assign_loop0.body (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.FixedArray.get f i
    let __t_2 ← _root_.Pion.FixedArray.get h i
    let __t_3 ← _root_.mlkem_core.fq_sub __t_1 __t_2
    let h1 ← _root_.Pion.FixedArray.set h __t __t_3
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, h1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, h))

def poly_rsub_assign_loop0 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, h) => _root_.mlkem_core.poly_rsub_assign_loop0.body f i h) (i, h)

/-- `fn:mlkem_core::poly_rsub_assign` -/
def poly_rsub_assign (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, h1) ← _root_.mlkem_core.poly_rsub_assign_loop0 f i h
  _root_.Aeneas.Std.Result.ok h1

def poly_zero_loop0.body (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t := i
    let h1 ← _root_.Pion.FixedArray.set h __t 0#i32
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, h1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, h))

def poly_zero_loop0 (i : _root_.Aeneas.Std.I32) (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, h) => _root_.mlkem_core.poly_zero_loop0.body i h) (i, h)

/-- `fn:mlkem_core::poly_zero` -/
def poly_zero (h : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, h1) ← _root_.mlkem_core.poly_zero_loop0 i h
  _root_.Aeneas.Std.Result.ok h1

def poly_compress_loop0.body (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.FixedArray.get f i
    let __t_2 ← _root_.mlkem_core.compress_d __t_1 d
    let f1 ← _root_.Pion.FixedArray.set f __t __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, f))

def poly_compress_loop0 (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, f) => _root_.mlkem_core.poly_compress_loop0.body d i f) (i, f)

/-- `fn:mlkem_core::poly_compress` -/
def poly_compress (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, f1) ← _root_.mlkem_core.poly_compress_loop0 d i f
  _root_.Aeneas.Std.Result.ok f1

def poly_decompress_loop0.body (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.FixedArray.get f i
    let __t_2 ← _root_.mlkem_core.decompress_d __t_1 d
    let f1 ← _root_.Pion.FixedArray.set f __t __t_2
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, f))

def poly_decompress_loop0 (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, f) => _root_.mlkem_core.poly_decompress_loop0.body d i f) (i, f)

/-- `fn:mlkem_core::poly_decompress` -/
def poly_decompress (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, f1) ← _root_.mlkem_core.poly_decompress_loop0 d i f
  _root_.Aeneas.Std.Result.ok f1

def byte_encode_loop1.body (nbits : _root_.Aeneas.Std.I32) (o : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (acc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) := do
  if nbits >= 8#i32 then
    let __t_3 := o
    let out1 ← _root_.Pion.Bytes.set out __t_3 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band acc 255#i32))
    let o1 := (_root_.Pion.I32.add o 1#i32)
    let acc1 ← _root_.Pion.I32.shr acc 8#i32
    let nbits1 := (_root_.Pion.I32.sub nbits 8#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, o1, out1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, o, out, acc))

def byte_encode_loop1 (nbits : _root_.Aeneas.Std.I32) (o : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (acc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (nbits, o, out, acc) => _root_.mlkem_core.byte_encode_loop1.body nbits o out acc) (nbits, o, out, acc)

def byte_encode_loop0.body (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (mask : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) (o : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 256#i32 then
    let __t_1 ← _root_.Pion.FixedArray.get f i
    let __t_2 ← _root_.Pion.I32.shl (_root_.Pion.I32.band __t_1 mask) nbits
    let acc1 := (_root_.Pion.I32.bor acc __t_2)
    let nbits1 := (_root_.Pion.I32.add nbits d)
    let (nbits2, o1, out1, acc2) ← _root_.mlkem_core.byte_encode_loop1 nbits1 o out acc1
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, nbits2, acc2, o1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, nbits, acc, o, out))

def byte_encode_loop0 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (mask : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) (o : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, nbits, acc, o, out) => _root_.mlkem_core.byte_encode_loop0.body f mask d i nbits acc o out) (i, nbits, acc, o, out)

/-- `fn:mlkem_core::byte_encode` -/
def byte_encode (out : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.Pion.I32.shl 1#i32 d
  let mask := (_root_.Pion.I32.sub __t 1#i32)
  let acc := 0#i32
  let nbits := 0#i32
  let o := off
  let i := 0#i32
  let (i1, nbits1, acc1, o1, out1) ← _root_.mlkem_core.byte_encode_loop0 f mask d i nbits acc o out
  _root_.Aeneas.Std.Result.ok out1

def byte_decode_loop1.body (d : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if nbits < d then
    let __t_1 ← _root_.Pion.Bytes.get b p
    let __t_2 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_1) nbits
    let acc1 := (_root_.Pion.I32.bor acc __t_2)
    let p1 := (_root_.Pion.I32.add p 1#i32)
    let nbits1 := (_root_.Pion.I32.add nbits 8#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, p1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, p, acc))

def byte_decode_loop1 (d : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (nbits, p, acc) => _root_.mlkem_core.byte_decode_loop1.body d b nbits p acc) (nbits, p, acc)

def byte_decode_loop0.body (d : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (mask : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let (nbits1, p1, acc1) ← _root_.mlkem_core.byte_decode_loop1 d b nbits p acc
    let __t_3 := i
    let f1 ← _root_.Pion.FixedArray.set f __t_3 (_root_.Pion.I32.band acc1 mask)
    let acc2 ← _root_.Pion.I32.shr acc1 d
    let nbits2 := (_root_.Pion.I32.sub nbits1 d)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, nbits2, p1, acc2, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, nbits, p, acc, f))

def byte_decode_loop0 (d : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (mask : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, nbits, p, acc, f) => _root_.mlkem_core.byte_decode_loop0.body d b mask i nbits p acc f) (i, nbits, p, acc, f)

/-- `fn:mlkem_core::byte_decode` -/
def byte_decode (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (d : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let __t ← _root_.Pion.I32.shl 1#i32 d
  let mask := (_root_.Pion.I32.sub __t 1#i32)
  let acc := 0#i32
  let nbits := 0#i32
  let p := off
  let i := 0#i32
  let (i1, nbits1, p1, acc1, f1) ← _root_.mlkem_core.byte_decode_loop0 d b mask i nbits p acc f
  _root_.Aeneas.Std.Result.ok f1

def byte_encode_12_loop0.body (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 128#i32 then
    let a ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.mul 2#i32 i)
    let b ← _root_.Pion.FixedArray.get f (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let o := (_root_.Pion.I32.add off (_root_.Pion.I32.mul 3#i32 i))
    let __t_2 := o
    let out1 ← _root_.Pion.Bytes.set out __t_2 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band a 255#i32))
    let __t_4 := (_root_.Pion.I32.add o 1#i32)
    let __t_5 ← _root_.Pion.I32.shr a 8#i32
    let __t_6 ← _root_.Pion.I32.shl (_root_.Pion.I32.band b 15#i32) 4#i32
    let out2 ← _root_.Pion.Bytes.set out1 __t_4 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bor (_root_.Pion.I32.band __t_5 15#i32) __t_6))
    let __t_8 := (_root_.Pion.I32.add o 2#i32)
    let __t_9 ← _root_.Pion.I32.shr b 4#i32
    let out3 ← _root_.Pion.Bytes.set out2 __t_8 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_9 255#i32))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out3))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def byte_encode_12_loop0 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.mlkem_core.byte_encode_12_loop0.body f off i out) (i, out)

/-- `fn:mlkem_core::byte_encode_12` -/
def byte_encode_12 (out : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let i := 0#i32
  let (i1, out1) ← _root_.mlkem_core.byte_encode_12_loop0 f off i out
  _root_.Aeneas.Std.Result.ok out1

def byte_decode_12_loop0.body (off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 128#i32 then
    let p := (_root_.Pion.I32.add off (_root_.Pion.I32.mul 3#i32 i))
    let __t ← _root_.Pion.Bytes.get b p
    let b0 := (_root_.Pion.U8.to_int __t)
    let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add p 1#i32)
    let b1 := (_root_.Pion.U8.to_int __t_1)
    let __t_2 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add p 2#i32)
    let b2 := (_root_.Pion.U8.to_int __t_2)
    let __t_3 := (_root_.Pion.I32.mul 2#i32 i)
    let __t_4 ← _root_.Pion.I32.shl (_root_.Pion.I32.band b1 15#i32) 8#i32
    let __t_5 ← _root_.mlkem_core.csubq (_root_.Pion.I32.bor b0 __t_4)
    let f1 ← _root_.Pion.FixedArray.set f __t_3 __t_5
    let __t_7 := (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)
    let __t_8 ← _root_.Pion.I32.shr b1 4#i32
    let __t_9 ← _root_.Pion.I32.shl b2 4#i32
    let __t_10 ← _root_.mlkem_core.csubq (_root_.Pion.I32.bor __t_8 __t_9)
    let f2 ← _root_.Pion.FixedArray.set f1 __t_7 __t_10
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, f2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, f))

def byte_decode_12_loop0 (off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, f) => _root_.mlkem_core.byte_decode_12_loop0.body off b i f) (i, f)

/-- `fn:mlkem_core::byte_decode_12` -/
def byte_decode_12 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, f1) ← _root_.mlkem_core.byte_decode_12_loop0 off b i f
  _root_.Aeneas.Std.Result.ok f1

def check_ek_modulus_loop0.body (n : _root_.Aeneas.Std.I32) (ek : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (bad : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if i < n then
    let __t_2 ← _root_.Pion.Bytes.get ek i
    let b0 := (_root_.Pion.U8.to_int __t_2)
    let __t_3 ← _root_.Pion.Bytes.get ek (_root_.Pion.I32.add i 1#i32)
    let b1 := (_root_.Pion.U8.to_int __t_3)
    let __t_4 ← _root_.Pion.Bytes.get ek (_root_.Pion.I32.add i 2#i32)
    let b2 := (_root_.Pion.U8.to_int __t_4)
    let __t_5 ← _root_.Pion.I32.shl (_root_.Pion.I32.band b1 15#i32) 8#i32
    let v0 := (_root_.Pion.I32.bor b0 __t_5)
    let __t_6 ← _root_.Pion.I32.shr b1 4#i32
    let __t_7 ← _root_.Pion.I32.shl b2 4#i32
    let v1 := (_root_.Pion.I32.bor __t_6 __t_7)
    let __t_8 ← _root_.mlkem_core.csubq v0
    let __t_9 ← _root_.mlkem_core.csubq v1
    let bad1 := (_root_.Pion.I32.bor (_root_.Pion.I32.bor bad (_root_.Pion.I32.bxor v0 __t_8)) (_root_.Pion.I32.bxor v1 __t_9))
    let i1 := (_root_.Pion.I32.add i 3#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, bad1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, bad))

def check_ek_modulus_loop0 (n : _root_.Aeneas.Std.I32) (ek : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (bad : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (i, bad) => _root_.mlkem_core.check_ek_modulus_loop0.body n ek i bad) (i, bad)

/-- `fn:mlkem_core::check_ek_modulus` -/
def check_ek_modulus (ek : _root_.Pion.Bytes) (k : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (k < 0#i32)) || (_root_.Decidable.decide (k > 5592405#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length ek
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t < (_root_.Pion.I32.mul 384#i32 k)))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let n := (_root_.Pion.I32.mul 384#i32 k)
    let bad := 0#i32
    let i := 0#i32
    let (i1, bad1) ← _root_.mlkem_core.check_ek_modulus_loop0 n ek i bad
    _root_.Aeneas.Std.Result.ok (bad1 == 0#i32)

def poly_cbd2_loop0.body (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < 256#i32 then
    let __t ← _root_.Pion.I32.shr i 1#i32
    let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add off __t)
    let __t_2 ← _root_.Pion.I32.shl (_root_.Pion.I32.band i 1#i32) 2#i32
    let __t_3 ← _root_.Pion.I32.shr (_root_.Pion.U8.to_int __t_1) __t_2
    let nib := (_root_.Pion.I32.band __t_3 15#i32)
    let __t_4 ← _root_.Pion.I32.shr nib 1#i32
    let x := (_root_.Pion.I32.add (_root_.Pion.I32.band nib 1#i32) (_root_.Pion.I32.band __t_4 1#i32))
    let __t_5 ← _root_.Pion.I32.shr nib 2#i32
    let __t_6 ← _root_.Pion.I32.shr nib 3#i32
    let y := (_root_.Pion.I32.add (_root_.Pion.I32.band __t_5 1#i32) (_root_.Pion.I32.band __t_6 1#i32))
    let __t_7 := i
    let __t_8 ← _root_.mlkem_core.fq_sub x y
    let f1 ← _root_.Pion.FixedArray.set f __t_7 __t_8
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, f))

def poly_cbd2_loop0 (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, f) => _root_.mlkem_core.poly_cbd2_loop0.body b off i f) (i, f)

/-- `fn:mlkem_core::poly_cbd2` -/
def poly_cbd2 (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (b : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let i := 0#i32
  let (i1, f1) ← _root_.mlkem_core.poly_cbd2_loop0 b off i f
  _root_.Aeneas.Std.Result.ok f1

def rej_uniform_loop0.body (len : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (c : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if ((_root_.Decidable.decide (c < 256#i32)) && (_root_.Decidable.decide ((_root_.Pion.I32.add p 3#i32) <= len))) then
    let __t ← _root_.Pion.Bytes.get buf p
    let b0 := (_root_.Pion.U8.to_int __t)
    let __t_1 ← _root_.Pion.Bytes.get buf (_root_.Pion.I32.add p 1#i32)
    let b1 := (_root_.Pion.U8.to_int __t_1)
    let __t_2 ← _root_.Pion.Bytes.get buf (_root_.Pion.I32.add p 2#i32)
    let b2 := (_root_.Pion.U8.to_int __t_2)
    let __t_3 ← _root_.Pion.I32.shl (_root_.Pion.I32.band b1 15#i32) 8#i32
    let d1 := (_root_.Pion.I32.bor b0 __t_3)
    let __t_4 ← _root_.Pion.I32.shr b1 4#i32
    let __t_5 ← _root_.Pion.I32.shl b2 4#i32
    let d2 := (_root_.Pion.I32.bor __t_4 __t_5)
    let (f1, c1) ← do
      if d1 < 3329#i32 then
        let __t_6 := c
        let f2 ← _root_.Pion.FixedArray.set f __t_6 d1
        let c2 := (_root_.Pion.I32.add c 1#i32)
        _root_.Aeneas.Std.Result.ok (f2, c2)
      else
        _root_.Aeneas.Std.Result.ok (f, c)
    let (f3, c3) ← do
      if ((_root_.Decidable.decide (c1 < 256#i32)) && (_root_.Decidable.decide (d2 < 3329#i32))) then
        let __t_8 := c1
        let f4 ← _root_.Pion.FixedArray.set f1 __t_8 d2
        let c4 := (_root_.Pion.I32.add c1 1#i32)
        _root_.Aeneas.Std.Result.ok (f4, c4)
      else
        _root_.Aeneas.Std.Result.ok (f1, c1)
    let p1 := (_root_.Pion.I32.add p 3#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (c3, p1, f3))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (c, p, f))

def rej_uniform_loop0 (len : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (c : _root_.Aeneas.Std.I32) (p : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (c, p, f) => _root_.mlkem_core.rej_uniform_loop0.body len buf c p f) (c, p, f)

/-- `fn:mlkem_core::rej_uniform` -/
def rej_uniform (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (ctr : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) := do
  let c := ctr
  let p := 0#i32
  let (c1, p1, f1) ← _root_.mlkem_core.rej_uniform_loop0 len buf c p f
  _root_.Aeneas.Std.Result.ok (c1, f1)

def ct_neq_mask_loop0.body (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (a_off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (b_off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (diff : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if i < n then
    let __t ← _root_.Pion.Bytes.get a (_root_.Pion.I32.add a_off i)
    let __t_1 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add b_off i)
    let diff1 := (_root_.Pion.I32.bor diff (_root_.Pion.I32.bxor (_root_.Pion.U8.to_int __t) (_root_.Pion.U8.to_int __t_1)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, diff1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, diff))

def ct_neq_mask_loop0 (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (a_off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (b_off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (diff : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (i, diff) => _root_.mlkem_core.ct_neq_mask_loop0.body n a a_off b b_off i diff) (i, diff)

/-- `fn:mlkem_core::ct_neq_mask` -/
def ct_neq_mask (a : _root_.Pion.Bytes) (a_off : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (b_off : _root_.Aeneas.Std.I32) (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let diff := 0#i32
  let i := 0#i32
  let (i1, diff1) ← _root_.mlkem_core.ct_neq_mask_loop0 n a a_off b b_off i diff
  let __t_2 ← _root_.Pion.I32.shr (_root_.Pion.I32.bor diff1 (_root_.Pion.I32.sub 0#i32 diff1)) 31#i32
  _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:mlkem_core::select_word` -/
def select_word (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) (mask : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bxor a (_root_.Pion.I32.band mask (_root_.Pion.I32.bxor a b)))

def ct_select_bytes_loop0.body (n : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (mask : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < n then
    let __t := i
    let __t_1 ← _root_.Pion.Bytes.get dst i
    let __t_2 ← _root_.Pion.Bytes.get src i
    let __t_3 ← _root_.mlkem_core.select_word (_root_.Pion.U8.to_int __t_1) (_root_.Pion.U8.to_int __t_2) mask
    let dst1 ← _root_.Pion.Bytes.set dst __t (_root_.Pion.I32.to_byte __t_3)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, dst1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, dst))

def ct_select_bytes_loop0 (n : _root_.Aeneas.Std.I32) (src : _root_.Pion.Bytes) (mask : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, dst) => _root_.mlkem_core.ct_select_bytes_loop0.body n src mask i dst) (i, dst)

/-- `fn:mlkem_core::ct_select_bytes` -/
def ct_select_bytes (dst : _root_.Pion.Bytes) (src : _root_.Pion.Bytes) (n : _root_.Aeneas.Std.I32) (mask : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let i := 0#i32
  let (i1, dst1) ← _root_.mlkem_core.ct_select_bytes_loop0 n src mask i dst
  _root_.Aeneas.Std.Result.ok dst1

def zeroize_bytes_loop0.body (n : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < n then
    let __t_1 := i
    let b1 ← _root_.Pion.Bytes.set b __t_1 (_root_.Pion.I32.to_byte 0#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, b1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, b))

def zeroize_bytes_loop0 (n : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, b) => _root_.mlkem_core.zeroize_bytes_loop0.body n i b) (i, b)

/-- `fn:mlkem_core::zeroize_bytes` -/
def zeroize_bytes (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let n ← _root_.Pion.Bytes.length b
  let i := 0#i32
  let (i1, b1) ← _root_.mlkem_core.zeroize_bytes_loop0 n i b
  _root_.Aeneas.Std.Result.ok b1

def zeroize_poly_loop0.body (n : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if i < n then
    let __t_1 := i
    let f1 ← _root_.Pion.FixedArray.set f __t_1 0#i32
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, f1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, f))

def zeroize_poly_loop0 (n : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, f) => _root_.mlkem_core.zeroize_poly_loop0.body n i f) (i, f)

/-- `fn:mlkem_core::zeroize_poly` -/
def zeroize_poly (f : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) := do
  let n ← _root_.Pion.FixedArray.length f
  let i := 0#i32
  let (i1, f1) ← _root_.mlkem_core.zeroize_poly_loop0 n i f
  _root_.Aeneas.Std.Result.ok f1

/-- `fn:mlkem_core::layout` -/
def layout (set : _root_.mlkem_core.ParameterSet) :
    _root_.Aeneas.Std.Result _root_.mlkem_core.Layout := do
  let __t ← do
    match set with
    | .MlKem768 =>
      _root_.Aeneas.Std.Result.ok (3#i32, 10#i32, 4#i32)
    | .MlKem1024 =>
      _root_.Aeneas.Std.Result.ok (4#i32, 11#i32, 5#i32)
  let (k, du, dv) := __t
  let u_len := (_root_.Pion.I32.mul (_root_.Pion.I32.mul 32#i32 du) k)
  let pke_len := (_root_.Pion.I32.mul 384#i32 k)
  let ek_len := (_root_.Pion.I32.add pke_len 32#i32)
  let h_off := (_root_.Pion.I32.add pke_len ek_len)
  let z_off := (_root_.Pion.I32.add h_off 32#i32)
  _root_.Aeneas.Std.Result.ok (_root_.mlkem_core.Layout.mk k du dv u_len pke_len ek_len h_off z_off (_root_.Pion.I32.add z_off 32#i32) (_root_.Pion.I32.add u_len (_root_.Pion.I32.mul 32#i32 dv)))

end mlkem_core
