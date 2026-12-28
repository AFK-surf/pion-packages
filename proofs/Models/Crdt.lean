/- Models of functions of the package `crdt`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Crdt
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace crdt

/-- Pion `crdt::Id`. -/
abbrev Id := _root_.Pt.crdt.Id
@[match_pattern] abbrev Id.mk := @_root_.Pt.crdt.Id.mk

/-- Pion `crdt::DeleteItem`. -/
abbrev DeleteItem := _root_.Pt.crdt.DeleteItem
@[match_pattern] abbrev DeleteItem.mk := @_root_.Pt.crdt.DeleteItem.mk

/-- `fn:crdt::Id::eq` -/
def Id.eq (self : _root_.crdt.Id) (other : _root_.crdt.Id) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((self.client == other.client) && (self.clock == other.clock))

/-- `fn:crdt::opt_id_eq` -/
def opt_id_eq (a : (_root_.Option _root_.crdt.Id)) (b : (_root_.Option _root_.crdt.Id)) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t := (a, b)
  match __t with
  | (.none, .none) =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | (.some x, .some y) =>
    let __t_2 ← _root_.crdt.Id.eq x y
    _root_.Aeneas.Std.Result.ok __t_2
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:crdt::encode_item_info` -/
def encode_item_info (ref_id : _root_.Aeneas.Std.I32) (has_orig : _root_.Bool) (has_rorig : _root_.Bool) (has_psub : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let b_orig := (if has_orig then 128#i32 else 0#i32)
  let b_rorig := (if has_rorig then 64#i32 else 0#i32)
  let b_psub := (if has_psub then 32#i32 else 0#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.band ref_id 31#i32) b_orig) b_rorig) b_psub)

/-- `fn:crdt::info_ref_id` -/
def info_ref_id (info : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band info 31#i32)

/-- `fn:crdt::Id::new` -/
def Id.new (client : _root_.Aeneas.Std.U64) (clock : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.crdt.Id := do
  _root_.Aeneas.Std.Result.ok (_root_.crdt.Id.mk client clock)

/-- `fn:crdt::hex_nibble_char` -/
def hex_nibble_char (n : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if n < 10#i32 then (_root_.Pion.I32.add 48#i32 n) else (_root_.Pion.I32.add 87#i32 n))

/-- `fn:crdt::parse_hex_nibble` -/
def parse_hex_nibble (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32))) then (_root_.Pion.I32.sub c 48#i32) else (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 102#i32))) then (_root_.Pion.I32.sub c 87#i32) else (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 70#i32))) then (_root_.Pion.I32.sub c 55#i32) else (-1)#i32)))

/-- `fn:crdt::u64_sat_add` -/
def u64_sat_add (a : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let max := 18446744073709551615#u64
  _root_.Aeneas.Std.Result.ok (if b > (_root_.Pion.U64.sub max a) then max else (_root_.Pion.U64.add a b))

/-- `fn:crdt::delete_item_can_merge` -/
def delete_item_can_merge (cur : _root_.crdt.DeleteItem) (nxt : _root_.crdt.DeleteItem) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (cur.clock <= nxt.clock)) && (_root_.Decidable.decide ((_root_.Pion.U64.sub nxt.clock cur.clock) <= cur.len)))

/-- `fn:crdt::delete_item_merge` -/
def delete_item_merge (cur : _root_.crdt.DeleteItem) (nxt : _root_.crdt.DeleteItem) :
    _root_.Aeneas.Std.Result _root_.crdt.DeleteItem := do
  if cur.clock <= nxt.clock then
    let delta := (_root_.Pion.U64.sub nxt.clock cur.clock)
    let nxt_span ← _root_.crdt.u64_sat_add delta nxt.len
    let new_len := (if nxt_span > cur.len then nxt_span else cur.len)
    _root_.Aeneas.Std.Result.ok (_root_.crdt.DeleteItem.mk cur.clock new_len)
  else
    let delta_1 := (_root_.Pion.U64.sub cur.clock nxt.clock)
    let cur_span ← _root_.crdt.u64_sat_add delta_1 cur.len
    let new_len_1 := (if cur_span > nxt.len then cur_span else nxt.len)
    _root_.Aeneas.Std.Result.ok (_root_.crdt.DeleteItem.mk nxt.clock new_len_1)

/-- `fn:crdt::delete_item_contains` -/
def delete_item_contains (item : _root_.crdt.DeleteItem) (clock : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (item.len > 0#u64)) && (_root_.Decidable.decide (clock >= item.clock))) && (_root_.Decidable.decide ((_root_.Pion.U64.sub clock item.clock) < item.len)))

/-- `fn:crdt::item_last_id` -/
def item_last_id (id : _root_.crdt.Id) (len_u64 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.crdt.Id := do
  if len_u64 <= 1#u64 then
    _root_.Aeneas.Std.Result.ok id
  else
    let __t ← _root_.crdt.u64_sat_add id.clock (_root_.Pion.U64.sub len_u64 1#u64)
    let __t_1 ← _root_.crdt.Id.new id.client __t
    _root_.Aeneas.Std.Result.ok __t_1

end crdt
