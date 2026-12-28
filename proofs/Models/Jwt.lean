/- Models of functions of the package `jwt`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Jwt
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace jwt

/-- Pion `jwt::Algorithm`. -/
abbrev Algorithm := _root_.Pt.jwt.Algorithm
@[match_pattern] abbrev Algorithm.HS256 := @_root_.Pt.jwt.Algorithm.HS256
@[match_pattern] abbrev Algorithm.HS384 := @_root_.Pt.jwt.Algorithm.HS384
@[match_pattern] abbrev Algorithm.HS512 := @_root_.Pt.jwt.Algorithm.HS512
deriving instance _root_.BEq for _root_.Pt.jwt.Algorithm
instance : _root_.Pion.Eq Algorithm := { toBEq := _root_.inferInstance }

/-- Pion enum `jwt::JwtError`. -/
inductive JwtError where
  | InvalidTokenFormat (a0 : _root_.String)
  | TokenTooLarge (a0 : _root_.Aeneas.Std.I32) (a1 : _root_.Aeneas.Std.I32)
  | InvalidBase64Url (a0 : _root_.String)
  | InvalidUtf8 (a0 : _root_.String)
  | InvalidJson (a0 : _root_.String)
  | DuplicateJsonKey (a0 : _root_.String)
  | JsonDepthExceeded (a0 : _root_.Aeneas.Std.I32)
  | InvalidHeader (a0 : _root_.String)
  | InvalidClaims (a0 : _root_.String)
  | AlgorithmNoneNotAllowed
  | UnsupportedAlgorithm (a0 : _root_.String)
  | AlgorithmMismatch (a0 : _root_.String)
  | EmptyAllowedAlgorithms
  | UnsupportedCriticalHeader (a0 : _root_.String)
  | InvalidSignature
  | ExpiredSignature
  | ImmatureSignature
  | InvalidIssuer
  | InvalidAudience
  | InvalidSubject
  | MissingRequiredClaim (a0 : _root_.String)
  | InvalidKey (a0 : _root_.String)
  | InvalidJwk (a0 : _root_.String)

/-- `fn:jwt::b64url_encode_val` -/
def b64url_encode_val (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (v >= 0#i32)) && (_root_.Decidable.decide (v < 26#i32))) then (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 65#i32 v)) else (if ((_root_.Decidable.decide (v >= 26#i32)) && (_root_.Decidable.decide (v < 52#i32))) then (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 97#i32 (_root_.Pion.I32.sub v 26#i32))) else (if ((_root_.Decidable.decide (v >= 52#i32)) && (_root_.Decidable.decide (v < 62#i32))) then (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 48#i32 (_root_.Pion.I32.sub v 52#i32))) else (if v = 62#i32 then (_root_.Pion.I32.to_byte 45#i32) else (_root_.Pion.I32.to_byte 95#i32)))))

/-- `fn:jwt::b64url_decode_byte` -/
def b64url_decode_byte (b : _root_.Aeneas.Std.U8) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let c := (_root_.Pion.U8.to_int b)
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.sub c 65#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 97#i32) 26#i32) else (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub c 48#i32) 52#i32) else (if c = 45#i32 then 62#i32 else (if c = 95#i32 then 63#i32 else (-1)#i32)))))

/-- `fn:jwt::base64url_encoded_len` -/
def base64url_encoded_len (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let full ← _root_.Pion.I32.div n 3#i32
  let rem := (_root_.Pion.I32.sub n (_root_.Pion.I32.mul full 3#i32))
  let __t_1 := (_root_.Pion.I32.mul full 4#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t_1 (if rem = 0#i32 then 0#i32 else (_root_.Pion.I32.add rem 1#i32)))

/-- `fn:jwt::base64url_len_valid` -/
def base64url_len_valid (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (len >= 0#i32)) && ((_root_.Pion.I32.band len 3#i32) != 1#i32))

/-- `fn:jwt::base64url_decoded_len` -/
def base64url_decoded_len (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let rem := (_root_.Pion.I32.band len 3#i32)
  let full ← _root_.Pion.I32.shr len 2#i32
  let __t_1 := (_root_.Pion.I32.mul full 3#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t_1 (if rem = 0#i32 then 0#i32 else (_root_.Pion.I32.sub rem 1#i32)))

/-- `fn:jwt::sha256_rotr` -/
def sha256_rotr (x : _root_.Aeneas.Std.U32) (n : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.U32.shr x n
  let __t_1 ← _root_.Pion.U32.shl x (_root_.Pion.U32.sub 32#u32 n)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.bor __t __t_1)

def constant_time_eq_loop0.body (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (diff : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if i < n then
    let __t_2 ← _root_.Pion.Bytes.get a i
    let __t_3 ← _root_.Pion.Bytes.get b i
    let diff1 := (_root_.Pion.I32.bor diff (_root_.Pion.I32.bxor (_root_.Pion.U8.to_int __t_2) (_root_.Pion.U8.to_int __t_3)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, diff1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, diff))

def constant_time_eq_loop0 (n : _root_.Aeneas.Std.I32) (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (diff : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (i, diff) => _root_.jwt.constant_time_eq_loop0.body n a b i diff) (i, diff)

/-- `fn:jwt::constant_time_eq` -/
def constant_time_eq (a : _root_.Pion.Bytes) (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length a
  let __t_1 ← _root_.Pion.Bytes.length b
  if n ≠ __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let diff := 0#i32
    let i := 0#i32
    let (i1, diff1) ← _root_.jwt.constant_time_eq_loop0 n a b i diff
    _root_.Aeneas.Std.Result.ok (diff1 == 0#i32)

/-- `fn:jwt::algorithm_equals` -/
def algorithm_equals (a : _root_.jwt.Algorithm) (b : _root_.jwt.Algorithm) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := (a, b)
  match __t with
  | (.HS256, .HS256) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.HS384, .HS384) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.HS512, .HS512) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def alg_in_allowlist_loop0.body (list : (_root_.Pion.Array _root_.jwt.Algorithm)) (alg : _root_.jwt.Algorithm) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  let __t ← _root_.Pion.Array.length list
  if i < __t then
    let __t_1 ← _root_.Pion.Array.get list i
    let __t_2 ← _root_.jwt.algorithm_equals alg __t_1
    if __t_2 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.true))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def alg_in_allowlist_loop0 (list : (_root_.Pion.Array _root_.jwt.Algorithm)) (alg : _root_.jwt.Algorithm) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.jwt.alg_in_allowlist_loop0.body list alg i) i

/-- `fn:jwt::alg_in_allowlist` -/
def alg_in_allowlist (alg : _root_.jwt.Algorithm) (list : (_root_.Pion.Array _root_.jwt.Algorithm)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let i := 0#i32
  let __s ← _root_.jwt.alg_in_allowlist_loop0 list alg i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:jwt::check_verifier_alg` -/
def check_verifier_alg (header_alg : _root_.jwt.Algorithm) (verifier_alg : _root_.jwt.Algorithm) (allowlist : (_root_.Pion.Array _root_.jwt.Algorithm)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.jwt.alg_in_allowlist header_alg allowlist
  if __t then
    let __t_1 ← _root_.jwt.algorithm_equals header_alg verifier_alg
    _root_.Aeneas.Std.Result.ok __t_1
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:jwt::saturating_add_nonneg` -/
def saturating_add_nonneg (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let max_i64 := 9223372036854775807#i64
  _root_.Aeneas.Std.Result.ok (if a > (_root_.Pion.I64.sub max_i64 b) then max_i64 else (_root_.Pion.I64.add a b))

/-- `fn:jwt::saturating_sub_nonneg` -/
def saturating_sub_nonneg (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let min_i64 := (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64)
  _root_.Aeneas.Std.Result.ok (if a < (_root_.Pion.I64.add min_i64 b) then min_i64 else (_root_.Pion.I64.sub a b))

/-- `fn:jwt::normalize_leeway` -/
def normalize_leeway (leeway : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if leeway < 0#i64 then 0#i64 else leeway)

/-- `fn:jwt::is_expired` -/
def is_expired (now_unix : _root_.Aeneas.Std.I64) (exp_ts : _root_.Aeneas.Std.I64) (leeway : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let lw ← _root_.jwt.normalize_leeway leeway
  let __t_1 ← _root_.jwt.saturating_sub_nonneg now_unix lw
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_1 >= exp_ts))

/-- `fn:jwt::is_immature` -/
def is_immature (now_unix : _root_.Aeneas.Std.I64) (nbf_ts : _root_.Aeneas.Std.I64) (leeway : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let lw ← _root_.jwt.normalize_leeway leeway
  let __t_1 ← _root_.jwt.saturating_add_nonneg now_unix lw
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_1 < nbf_ts))

/-- `fn:jwt::is_alg_none_str` -/
def is_alg_none_str (s : _root_.String) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((((((((((((s == "none") || (s == "nonE")) || (s == "noNe")) || (s == "noNE")) || (s == "nOne")) || (s == "nOnE")) || (s == "nONe")) || (s == "nONE")) || (s == "None")) || (s == "NonE")) || (s == "NoNe")) || (s == "NoNE")) || (s == "NOne")) || (s == "NOnE")) || (s == "NONe")) || (s == "NONE"))

/-- `fn:jwt::algorithm_from_str` -/
def algorithm_from_str (s : _root_.String) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError) := do
  if s = "HS256" then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok _root_.jwt.Algorithm.HS256 : (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError))
  else
    if s = "HS384" then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok _root_.jwt.Algorithm.HS384 : (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError))
    else
      if s = "HS512" then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok _root_.jwt.Algorithm.HS512 : (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError))
      else
        let __t ← _root_.jwt.is_alg_none_str s
        if __t then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.jwt.JwtError.AlgorithmNoneNotAllowed : (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.jwt.JwtError.UnsupportedAlgorithm s) : (_root_.Pion.Res _root_.jwt.Algorithm _root_.jwt.JwtError))

end jwt
