/- Models of functions of the package `graph`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Graph
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace graph

/-- `fn:graph::forward_half_edge` -/
def forward_half_edge (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl i 1#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:graph::residual_twin` -/
def residual_twin (e : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bxor e 1#i32)

/-- `fn:graph::heap_parent` -/
def heap_parent (idx : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shr (_root_.Pion.I32.sub idx 1#i32) 1#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:graph::heap_left_child` -/
def heap_left_child (idx : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl idx 1#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t 1#i32)

/-- `fn:graph::i64_to_radix_key` -/
def i64_to_radix_key (w : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.bxor (_root_.Pion.I64.to_uint64 w) 9223372036854775808#u64)

/-- `fn:graph::fits_i64` -/
def fits_i64 (hi : _root_.Aeneas.Std.I64) (lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((hi == 0#i64) && (_root_.Decidable.decide (lo <= 9223372036854775807#u64))) || ((hi == (-1)#i64) && (_root_.Decidable.decide (lo >= 9223372036854775808#u64))))

/-- `fn:graph::i64_sign_hi` -/
def i64_sign_hi (w : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if w < 0#i64 then (-1)#i64 else 0#i64)

/-- `fn:graph::i128_add_carry` -/
def i128_add_carry (u_lo : _root_.Aeneas.Std.U64) (w_lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if (_root_.Pion.U64.add u_lo w_lo) < u_lo then 1#i64 else 0#i64)

/-- `fn:graph::i128_lt` -/
def i128_lt (a_hi : _root_.Aeneas.Std.I64) (a_lo : _root_.Aeneas.Std.U64) (b_hi : _root_.Aeneas.Std.I64) (b_lo : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (a_hi < b_hi)) || ((a_hi == b_hi) && (_root_.Decidable.decide (a_lo < b_lo))))

/-- `fn:graph::checked_add_i64` -/
def checked_add_i64 (a : _root_.Aeneas.Std.I64) (b : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.I64) := do
  if ((_root_.Decidable.decide (b > 0#i64)) && (_root_.Decidable.decide (a > (_root_.Pion.I64.sub 9223372036854775807#i64 b)))) then
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
  else
    if ((_root_.Decidable.decide (b < 0#i64)) && (_root_.Decidable.decide (a < (_root_.Pion.I64.sub (_root_.Pion.I64.sub (-9223372036854775807)#i64 1#i64) b)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.I64))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.Pion.I64.add a b) : (_root_.Option _root_.Aeneas.Std.I64))

end graph
