import Reps.Bson
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.bson.u128_gt.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.bson.u128_gt x0 x1 x2 x3) (Px.bson.u128_gt x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.bson.u128_gt Px.bson.u128_gt; prefine
theorem _root_.Px.bson.ascii_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.bson.ascii_lower x0) (Px.bson.ascii_lower x0) (Ok .none .none H) := by
  unfold _root_.bson.ascii_lower Px.bson.ascii_lower; prefine
theorem _root_.Px.bson.dec128_hi_is_nan.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.bson.dec128_hi_is_nan x0) (Px.bson.dec128_hi_is_nan x0) (Ok .none .none H) := by
  unfold _root_.bson.dec128_hi_is_nan Px.bson.dec128_hi_is_nan; prefine
theorem _root_.Px.bson.dec128_hi_is_infinite.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.bson.dec128_hi_is_infinite x0) (Px.bson.dec128_hi_is_infinite x0) (Ok .none .none H) := by
  unfold _root_.bson.dec128_hi_is_infinite Px.bson.dec128_hi_is_infinite; prefine
theorem _root_.Px.bson.dec128_pair_is_zero.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.bson.dec128_pair_is_zero x0 x1) (Px.bson.dec128_pair_is_zero x0 x1) (Ok .none .none H) := by
  unfold _root_.bson.dec128_pair_is_zero Px.bson.dec128_pair_is_zero; prefine
theorem _root_.Px.bson.oid_hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.bson.oid_hex_val x0) (Px.bson.oid_hex_val x0) (Ok .none .none H) := by
  unfold _root_.bson.oid_hex_val Px.bson.oid_hex_val; prefine
theorem _root_.Px.bson.BinarySubtype.from_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.bson.BinarySubtype.from_byte x0) (Px.bson.BinarySubtype.from_byte x0) (Ok .none .none H) := by
  unfold _root_.bson.BinarySubtype.from_byte Px.bson.BinarySubtype.from_byte; prefine
theorem _root_.Px.bson.BinarySubtype.to_byte.ref {H : Heap} {x0 : _root_.bson.BinarySubtype}   :
    Refines Γ H (_root_.bson.BinarySubtype.to_byte x0) (Px.bson.BinarySubtype.to_byte x0) (Ok .none .none H) := by
  unfold _root_.bson.BinarySubtype.to_byte Px.bson.BinarySubtype.to_byte; prefine
end Ref
