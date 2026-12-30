import Reps.Crdt
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.crdt.Id.eq.ref {H : Heap} {x0 : _root_.crdt.Id} {x1 : _root_.crdt.Id}   :
    Refines Γ H (_root_.crdt.Id.eq x0 x1) (Px.crdt.Id.eq x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.Id.eq Px.crdt.Id.eq; prefine
theorem _root_.Px.crdt.opt_id_eq.ref {H : Heap} {x0 : (Option _root_.crdt.Id)} {x1 : (Option _root_.crdt.Id)}   :
    Refines Γ H (_root_.crdt.opt_id_eq x0 x1) (Px.crdt.opt_id_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.opt_id_eq Px.crdt.opt_id_eq; prefine
theorem _root_.Px.crdt.encode_item_info.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool} {x2 : Bool} {x3 : Bool}   :
    Refines Γ H (_root_.crdt.encode_item_info x0 x1 x2 x3) (Px.crdt.encode_item_info x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.crdt.encode_item_info Px.crdt.encode_item_info; prefine
theorem _root_.Px.crdt.info_ref_id.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crdt.info_ref_id x0) (Px.crdt.info_ref_id x0) (Ok .none .none H) := by
  unfold _root_.crdt.info_ref_id Px.crdt.info_ref_id; prefine
theorem _root_.Px.crdt.Id.new.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crdt.Id.new x0 x1) (Px.crdt.Id.new x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.Id.new Px.crdt.Id.new; prefine
theorem _root_.Px.crdt.hex_nibble_char.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crdt.hex_nibble_char x0) (Px.crdt.hex_nibble_char x0) (Ok .none .none H) := by
  unfold _root_.crdt.hex_nibble_char Px.crdt.hex_nibble_char; prefine
theorem _root_.Px.crdt.parse_hex_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crdt.parse_hex_nibble x0) (Px.crdt.parse_hex_nibble x0) (Ok .none .none H) := by
  unfold _root_.crdt.parse_hex_nibble Px.crdt.parse_hex_nibble; prefine
theorem _root_.Px.crdt.u64_sat_add.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crdt.u64_sat_add x0 x1) (Px.crdt.u64_sat_add x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.u64_sat_add Px.crdt.u64_sat_add; prefine
theorem _root_.Px.crdt.delete_item_can_merge.ref {H : Heap} {x0 : _root_.crdt.DeleteItem} {x1 : _root_.crdt.DeleteItem}   :
    Refines Γ H (_root_.crdt.delete_item_can_merge x0 x1) (Px.crdt.delete_item_can_merge x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.delete_item_can_merge Px.crdt.delete_item_can_merge; prefine
theorem _root_.Px.crdt.delete_item_merge.ref {H : Heap} {x0 : _root_.crdt.DeleteItem} {x1 : _root_.crdt.DeleteItem}   :
    Refines Γ H (_root_.crdt.delete_item_merge x0 x1) (Px.crdt.delete_item_merge x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.delete_item_merge Px.crdt.delete_item_merge; prefine
theorem _root_.Px.crdt.delete_item_contains.ref {H : Heap} {x0 : _root_.crdt.DeleteItem} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crdt.delete_item_contains x0 x1) (Px.crdt.delete_item_contains x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.delete_item_contains Px.crdt.delete_item_contains; prefine
theorem _root_.Px.crdt.item_last_id.ref {H : Heap} {x0 : _root_.crdt.Id} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crdt.item_last_id x0 x1) (Px.crdt.item_last_id x0 x1) (Ok .none .none H) := by
  unfold _root_.crdt.item_last_id Px.crdt.item_last_id; prefine
end Ref
