/- Models of functions of the package `semver`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Semver
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace semver

/-- Pion struct `semver::Prerelease`. -/
structure Prerelease where
  raw : _root_.String

/-- Pion struct `semver::BuildMetadata`. -/
structure BuildMetadata where
  raw : _root_.String

/-- Pion struct `semver::Version`. -/
structure Version where
  major : _root_.Aeneas.Std.U64
  minor : _root_.Aeneas.Std.U64
  patch : _root_.Aeneas.Std.U64
  pre : _root_.semver.Prerelease
  build : _root_.semver.BuildMetadata

/-- Pion `semver::Op`. -/
abbrev Op := _root_.Pt.semver.Op
@[match_pattern] abbrev Op.Exact := @_root_.Pt.semver.Op.Exact
@[match_pattern] abbrev Op.Greater := @_root_.Pt.semver.Op.Greater
@[match_pattern] abbrev Op.GreaterEq := @_root_.Pt.semver.Op.GreaterEq
@[match_pattern] abbrev Op.Less := @_root_.Pt.semver.Op.Less
@[match_pattern] abbrev Op.LessEq := @_root_.Pt.semver.Op.LessEq
@[match_pattern] abbrev Op.Tilde := @_root_.Pt.semver.Op.Tilde
@[match_pattern] abbrev Op.Caret := @_root_.Pt.semver.Op.Caret
@[match_pattern] abbrev Op.Wildcard := @_root_.Pt.semver.Op.Wildcard
deriving instance _root_.BEq for _root_.Pt.semver.Op
instance : _root_.Pion.Eq Op := { toBEq := _root_.inferInstance }

/-- Pion struct `semver::Comparator`. -/
structure Comparator where
  op : _root_.semver.Op
  major : _root_.Aeneas.Std.U64
  minor : (_root_.Option _root_.Aeneas.Std.U64)
  patch : (_root_.Option _root_.Aeneas.Std.U64)
  pre : _root_.semver.Prerelease

/-- `fn:semver::cmp_core` -/
def cmp_core (a_major : _root_.Aeneas.Std.U64) (a_minor : _root_.Aeneas.Std.U64) (a_patch : _root_.Aeneas.Std.U64) (b_major : _root_.Aeneas.Std.U64) (b_minor : _root_.Aeneas.Std.U64) (b_patch : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if a_major ≠ b_major then
    _root_.Aeneas.Std.Result.ok (if a_major < b_major then (-1)#i32 else 1#i32)
  else
    if a_minor ≠ b_minor then
      _root_.Aeneas.Std.Result.ok (if a_minor < b_minor then (-1)#i32 else 1#i32)
    else
      if a_patch ≠ b_patch then
        _root_.Aeneas.Std.Result.ok (if a_patch < b_patch then (-1)#i32 else 1#i32)
      else
        _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:semver::cmp_pre_segment_order` -/
def cmp_pre_segment_order (a_digits : _root_.Bool) (a_len : _root_.Aeneas.Std.I32) (b_digits : _root_.Bool) (b_len : _root_.Aeneas.Std.I32) (lex_cmp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (a_digits && b_digits) then (if a_len ≠ b_len then (if a_len < b_len then (-1)#i32 else 1#i32) else lex_cmp) else (if a_digits then (-1)#i32 else (if b_digits then 1#i32 else lex_cmp)))

/-- `fn:semver::cmp_precedence_core` -/
def cmp_precedence_core (a : _root_.semver.Version) (b : _root_.semver.Version) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I32) := do
  let c ← _root_.semver.cmp_core a.major a.minor a.patch b.major b.minor b.patch
  if c ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.some c : (_root_.Option _root_.Aeneas.Std.I32))
  else
    let a_pre_len ← _root_.Pion.String.length a.pre.raw
    let b_pre_len ← _root_.Pion.String.length b.pre.raw
    if a_pre_len = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (if b_pre_len = 0#i32 then 0#i32 else 1#i32) : (_root_.Option _root_.Aeneas.Std.I32))
    else
      if b_pre_len = 0#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Option.some (-1)#i32 : (_root_.Option _root_.Aeneas.Std.I32))
      else
        if a.pre.raw = b.pre.raw then
          _root_.Aeneas.Std.Result.ok (_root_.Option.some 0#i32 : (_root_.Option _root_.Aeneas.Std.I32))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I32))

/-- `fn:semver::matches_release` -/
def matches_release (cmp : _root_.semver.Comparator) (ver : _root_.semver.Version) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := cmp.op
  match __t with
  | .Caret =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_2 := cmp.minor
      match __t_2 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      | .some m =>
        let minor := m
        let __t_4 := cmp.patch
        match __t_4 with
        | .none =>
          if cmp.major > 0#u64 then
            _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.minor >= minor))
          else
            _root_.Aeneas.Std.Result.ok (ver.minor == minor)
        | .some p =>
          let patch := p
          _root_.Aeneas.Std.Result.ok (if cmp.major > 0#u64 then (if ver.minor ≠ minor then (_root_.Decidable.decide (ver.minor > minor)) else (_root_.Decidable.decide (ver.patch >= patch))) else (if minor > 0#u64 then ((ver.minor == minor) && (_root_.Decidable.decide (ver.patch >= patch))) else ((ver.minor == 0#u64) && (ver.patch == patch))))
  | .GreaterEq =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.major > cmp.major))
    else
      let __t_6 := cmp.minor
      match __t_6 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      | .some m_1 =>
        if ver.minor ≠ m_1 then
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.minor > m_1))
        else
          let __t_8 := cmp.patch
          match __t_8 with
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          | .some p_1 =>
            _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.patch >= p_1))
  | .Less =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.major < cmp.major))
    else
      let __t_10 := cmp.minor
      match __t_10 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      | .some m_2 =>
        if ver.minor ≠ m_2 then
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.minor < m_2))
        else
          let __t_12 := cmp.patch
          match __t_12 with
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
          | .some p_2 =>
            _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.patch < p_2))
  | .Tilde =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_14 := cmp.minor
      match __t_14 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      | .some m_3 =>
        if ver.minor ≠ m_3 then
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
        else
          let __t_16 := cmp.patch
          match __t_16 with
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          | .some p_3 =>
            _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.patch >= p_3))
  | .Exact =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_18 := cmp.minor
      let __s : (_root_.Sum _root_.Bool _root_.Unit) ← do
        match __t_18 with
        | .some m_4 =>
          if ver.minor ≠ m_4 then
            _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
          else
            _root_.Aeneas.Std.Result.ok (.inr ())
        | .none =>
          _root_.Aeneas.Std.Result.ok (.inr ())
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr () =>
        let __t_19 := cmp.patch
        let __s1 : (_root_.Sum _root_.Bool _root_.Unit) ← do
          match __t_19 with
          | .some p_4 =>
            if ver.patch ≠ p_4 then
              _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
            else
              _root_.Aeneas.Std.Result.ok (.inr ())
          | .none =>
            _root_.Aeneas.Std.Result.ok (.inr ())
        match __s1 with
        | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
        | .inr () =>
          let __t_20 ← _root_.Pion.String.length cmp.pre.raw
          _root_.Aeneas.Std.Result.ok (__t_20 == 0#i32)
  | .Wildcard =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_21 := cmp.minor
      let __s2 : (_root_.Sum _root_.Bool _root_.Unit) ← do
        match __t_21 with
        | .some m_5 =>
          if ver.minor ≠ m_5 then
            _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
          else
            _root_.Aeneas.Std.Result.ok (.inr ())
        | .none =>
          _root_.Aeneas.Std.Result.ok (.inr ())
      match __s2 with
      | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
      | .inr () =>
        let __t_22 := cmp.patch
        let __s3 : (_root_.Sum _root_.Bool _root_.Unit) ← do
          match __t_22 with
          | .some p_5 =>
            if ver.patch ≠ p_5 then
              _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
            else
              _root_.Aeneas.Std.Result.ok (.inr ())
          | .none =>
            _root_.Aeneas.Std.Result.ok (.inr ())
        match __s3 with
        | .inl __r3 => _root_.Aeneas.Std.Result.ok __r3
        | .inr () =>
          let __t_23 ← _root_.Pion.String.length cmp.pre.raw
          _root_.Aeneas.Std.Result.ok (__t_23 == 0#i32)
  | .Greater =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.major > cmp.major))
    else
      let __t_24 := cmp.minor
      match __t_24 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      | .some m_6 =>
        if ver.minor ≠ m_6 then
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.minor > m_6))
        else
          let __t_26 := cmp.patch
          match __t_26 with
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
          | .some p_6 =>
            if ver.patch ≠ p_6 then
              _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.patch > p_6))
            else
              let __t_28 ← _root_.Pion.String.length cmp.pre.raw
              _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_28 > 0#i32))
  | .LessEq =>
    if ver.major ≠ cmp.major then
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.major < cmp.major))
    else
      let __t_30 := cmp.minor
      match __t_30 with
      | .none =>
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      | .some m_7 =>
        if ver.minor ≠ m_7 then
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.minor < m_7))
        else
          let __t_32 := cmp.patch
          match __t_32 with
          | .none =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          | .some p_7 =>
            if ver.patch ≠ p_7 then
              _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (ver.patch < p_7))
            else
              let __t_34 ← _root_.Pion.String.length cmp.pre.raw
              _root_.Aeneas.Std.Result.ok (__t_34 == 0#i32)

/-- `fn:semver::pre_is_compatible` -/
def pre_is_compatible (cmp : _root_.semver.Comparator) (ver : _root_.semver.Version) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t_1 ← do
    if cmp.major ≠ ver.major then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.String.length cmp.pre.raw
      _root_.Aeneas.Std.Result.ok (__t == 0#i32)
  if __t_1 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_2 := cmp.minor
    match __t_2 with
    | .some m =>
      if m ≠ ver.minor then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        let __t_3 := cmp.patch
        match __t_3 with
        | .some p =>
          _root_.Aeneas.Std.Result.ok (p == ver.patch)
        | .none =>
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | .none =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

end semver
