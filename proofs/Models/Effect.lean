/- Models of functions of the package `effect`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Effect
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace effect

/-- `fn:effect::ring_next_cap` -/
def ring_next_cap (old_cap : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if old_cap = 0#i32 then 8#i32 else (_root_.Pion.I32.mul old_cap 2#i32))

/-- `fn:effect::ring_slot_add` -/
def ring_slot_add (head : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (cap : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.rem (_root_.Pion.I32.add head offset) cap
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:effect::ring_slot_prev` -/
def ring_slot_prev (head : _root_.Aeneas.Std.I32) (cap : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.rem (_root_.Pion.I32.add (_root_.Pion.I32.sub head 1#i32) cap) cap
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:effect::rng_init_state` -/
def rng_init_state (seed : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let u := (_root_.Pion.I64.band (_root_.Pion.I32.to_int64 seed) 4294967295#i64)
  let mixed := (_root_.Pion.I64.bxor (_root_.Pion.I64.band (_root_.Pion.I64.mul u 2654435761#i64) 4294967295#i64) 2654435769#i64)
  _root_.Aeneas.Std.Result.ok (if mixed = 0#i64 then 1#i64 else mixed)

/-- `fn:effect::rng_step_u32` -/
def rng_step_u32 (s : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.Pion.I64.shl_i32 s 13#i32
  let x1 := (_root_.Pion.I64.band (_root_.Pion.I64.bxor s (_root_.Pion.I64.band __t 4294967295#i64)) 4294967295#i64)
  let __t_1 ← _root_.Pion.I64.shr_i32 x1 17#i32
  let x2 := (_root_.Pion.I64.band (_root_.Pion.I64.bxor x1 (_root_.Pion.I64.band __t_1 4294967295#i64)) 4294967295#i64)
  let __t_2 ← _root_.Pion.I64.shl_i32 x2 5#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.band (_root_.Pion.I64.bxor x2 (_root_.Pion.I64.band __t_2 4294967295#i64)) 4294967295#i64)

/-- `fn:effect::rng_below_val` -/
def rng_below_val (draw : _root_.Aeneas.Std.I64) (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if n <= 1#i32 then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let __t ← _root_.Pion.I64.rem draw (_root_.Pion.I32.to_int64 n)
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int __t)

/-- `fn:effect::timer_before` -/
def timer_before (at1 : _root_.Aeneas.Std.I64) (seq1 : _root_.Aeneas.Std.I32) (at2 : _root_.Aeneas.Std.I64) (seq2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (at1 < at2)) || ((at1 == at2) && (_root_.Decidable.decide (seq1 < seq2))))

/-- `fn:effect::heap_parent` -/
def heap_parent (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.div (_root_.Pion.I32.sub i 1#i32) 2#i32
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:effect::heap_left` -/
def heap_left (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 1#i32)

/-- `fn:effect::heap_right` -/
def heap_right (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul 2#i32 i) 2#i32)

/-- `fn:effect::heap_sift_up_should_swap` -/
def heap_sift_up_should_swap (cur_at : _root_.Aeneas.Std.I64) (cur_seq : _root_.Aeneas.Std.I32) (par_at : _root_.Aeneas.Std.I64) (par_seq : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.effect.timer_before cur_at cur_seq par_at par_seq
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:effect::heap_sift_down_pick` -/
def heap_sift_down_pick (cur_at : _root_.Aeneas.Std.I64) (cur_seq : _root_.Aeneas.Std.I32) (l_at : _root_.Aeneas.Std.I64) (l_seq : _root_.Aeneas.Std.I32) (has_right : _root_.Bool) (r_at : _root_.Aeneas.Std.I64) (r_seq : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let best := 0#i32
  let best_at := cur_at
  let best_seq := cur_seq
  let __t ← _root_.effect.timer_before l_at l_seq best_at best_seq
  let (best1, best_at1, best_seq1) ← do
    if __t then
      let best2 := 1#i32
      let best_at2 := l_at
      let best_seq2 := l_seq
      _root_.Aeneas.Std.Result.ok (best2, best_at2, best_seq2)
    else
      _root_.Aeneas.Std.Result.ok (best, best_at, best_seq)
  let __t_2 ← do
    if has_right then
      let __t_1 ← _root_.effect.timer_before r_at r_seq best_at1 best_seq1
      _root_.Aeneas.Std.Result.ok __t_1
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_2 then
    let best3 := 2#i32
    _root_.Aeneas.Std.Result.ok best3
  else
    _root_.Aeneas.Std.Result.ok best1

end effect
