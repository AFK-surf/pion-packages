import Reps.Decimal
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.decimal.SIGN_MASK.eq_pure : Px.decimal.SIGN_MASK = pure _root_.decimal.SIGN_MASK := by
  first | rfl | (unfold Px.decimal.SIGN_MASK _root_.decimal.SIGN_MASK; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.decimal.SCALE_MASK.eq_pure : Px.decimal.SCALE_MASK = pure _root_.decimal.SCALE_MASK := by
  first | rfl | (unfold Px.decimal.SCALE_MASK _root_.decimal.SCALE_MASK; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.decimal.MAX_SCALE.eq_pure : Px.decimal.MAX_SCALE = pure _root_.decimal.MAX_SCALE := by
  first | rfl | (unfold Px.decimal.MAX_SCALE _root_.decimal.MAX_SCALE; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.decimal.Decimal.scale.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.scale x0) (Px.decimal.Decimal.scale x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.scale Px.decimal.Decimal.scale; prefine
theorem _root_.Px.decimal.pow10_u32.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.decimal.pow10_u32 x0) (Px.decimal.pow10_u32 x0) (Ok .none .none H) := by
  unfold _root_.decimal.pow10_u32 Px.decimal.pow10_u32; prefine
theorem _root_.Px.decimal.pow10_u64.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.decimal.pow10_u64 x0) (Px.decimal.pow10_u64 x0) (Ok .none .none H) := by
  unfold _root_.decimal.pow10_u64 Px.decimal.pow10_u64; prefine
theorem _root_.Px.decimal.u64_mul_wide.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.decimal.u64_mul_wide x0 x1) (Px.decimal.u64_mul_wide x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.u64_mul_wide Px.decimal.u64_mul_wide; prefine
theorem _root_.Px.decimal.cmp_magnitude.ref {H : Heap} {x0 : _root_.decimal.Decimal} {x1 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.cmp_magnitude x0 x1) (Px.decimal.cmp_magnitude x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.cmp_magnitude Px.decimal.cmp_magnitude; prefine
theorem _root_.Px.decimal.Decimal.is_sign_negative.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.is_sign_negative x0) (Px.decimal.Decimal.is_sign_negative x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.is_sign_negative Px.decimal.Decimal.is_sign_negative; prefine
theorem _root_.Px.decimal.Decimal.compare.ref {H : Heap} {x0 : _root_.decimal.Decimal} {x1 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.compare x0 x1) (Px.decimal.Decimal.compare x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.compare Px.decimal.Decimal.compare; prefine
theorem _root_.Px.decimal.Decimal.serialize.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.serialize x0) (Px.decimal.Decimal.serialize x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.serialize Px.decimal.Decimal.serialize; prefine
theorem _root_.Px.decimal.read_u32_le.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.decimal.read_u32_le x0 x1) (Px.decimal.read_u32_le y0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.read_u32_le Px.decimal.read_u32_le; prefine
theorem _root_.Px.decimal.make_flags.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.make_flags x0 x1) (Px.decimal.make_flags x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.make_flags Px.decimal.make_flags; prefine
theorem _root_.Px.decimal.Decimal.deserialize.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.decimal.Decimal.deserialize x0) (Px.decimal.Decimal.deserialize y0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.deserialize Px.decimal.Decimal.deserialize; prefine
theorem _root_.Px.decimal.Decimal.neg.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.neg x0) (Px.decimal.Decimal.neg x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.neg Px.decimal.Decimal.neg; prefine
theorem _root_.Px.decimal.Decimal.abs.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.abs x0) (Px.decimal.Decimal.abs x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.abs Px.decimal.Decimal.abs; prefine
theorem _root_.Px.decimal.reduce_scale_overflow96.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.reduce_scale_overflow96 x0 x1 x2) (Px.decimal.reduce_scale_overflow96 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.decimal.reduce_scale_overflow96 Px.decimal.reduce_scale_overflow96; prefine
theorem _root_.Px.decimal.make_decimal_nonzero_sign.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Bool} {x3 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.make_decimal_nonzero_sign x0 x1 x2 x3) (Px.decimal.make_decimal_nonzero_sign x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.decimal.make_decimal_nonzero_sign Px.decimal.make_decimal_nonzero_sign; prefine
theorem _root_.Px.decimal.aligned_add_96.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U32} {x4 : Bool} {x5 : Aeneas.Std.U32} {x6 : Bool}   :
    Refines Γ H (_root_.decimal.aligned_add_96 x0 x1 x2 x3 x4 x5 x6) (Px.decimal.aligned_add_96 x0 x1 x2 x3 x4 x5 x6) (Ok .none .none H) := by
  unfold _root_.decimal.aligned_add_96 Px.decimal.aligned_add_96; prefine
theorem _root_.Px.decimal.inc96.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.inc96 x0 x1) (Px.decimal.inc96 x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.inc96 Px.decimal.inc96; prefine
theorem _root_.Px.decimal.mul10_add96.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.decimal.mul10_add96 x0 x1 x2) (Px.decimal.mul10_add96 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.decimal.mul10_add96 Px.decimal.mul10_add96; prefine
theorem _root_.Px.decimal.make_decimal.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Bool} {x3 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.make_decimal x0 x1 x2 x3) (Px.decimal.make_decimal x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.decimal.make_decimal Px.decimal.make_decimal; prefine
theorem _root_.Px.decimal.scale_up_96.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32} {x3 : Aeneas.Std.U32} {x4 : Bool}   :
    Refines Γ H (_root_.decimal.scale_up_96 x0 x1 x2 x3 x4) (Px.decimal.scale_up_96 x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.decimal.scale_up_96 Px.decimal.scale_up_96; prefine
theorem _root_.Px.decimal.Decimal.set_scale.ref {H : Heap} {x0 : _root_.decimal.Decimal} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.Decimal.set_scale x0 x1) (Px.decimal.Decimal.set_scale x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.set_scale Px.decimal.Decimal.set_scale; prefine
theorem decimal_pow10_u32_ne {k : Aeneas.Std.I32} {p : Aeneas.Std.U32} (h : _root_.decimal.pow10_u32 k = .ok p) : (Pion.U32.to_uint64 p).bv ≠ 0 := by
  unfold _root_.decimal.pow10_u32 at h
  simp only [Aeneas.Std.Result.ok.injEq] at h
  subst h
  repeat' split
  all_goals decide
theorem decimal_pow10_u64_ne {k : Aeneas.Std.I32} {p : Aeneas.Std.U64} (h : _root_.decimal.pow10_u64 k = .ok p) : p.bv ≠ 0 := by
  unfold _root_.decimal.pow10_u64 _root_.decimal.pow10_u32 at h
  split at h
  · simp only [rbind_ok, Aeneas.Std.Result.ok.injEq] at h
    subst h
    repeat' split
    all_goals decide
  · simp only [Aeneas.Std.Result.ok.injEq] at h
    subst h
    repeat' split
    all_goals decide
macro_rules | `(tactic| pdiv) => `(tactic| first | exact decimal_pow10_u64_ne (by assumption) | exact decimal_pow10_u32_ne (by assumption))
theorem _root_.Px.decimal.truncate_core.ref {H : Heap} {x0 : _root_.decimal.Decimal} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.truncate_core x0 x1) (Px.decimal.truncate_core x0 x1) (Ok .none .none H) := by
  unfold _root_.decimal.truncate_core Px.decimal.truncate_core; prefine
theorem _root_.Px.decimal.Decimal.trunc.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.trunc x0) (Px.decimal.Decimal.trunc x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.trunc Px.decimal.Decimal.trunc; prefine
theorem _root_.Px.decimal.make_decimal_raw.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.make_decimal_raw x0 x1 x2) (Px.decimal.make_decimal_raw x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.decimal.make_decimal_raw Px.decimal.make_decimal_raw; prefine
theorem _root_.Px.decimal.Decimal.from_parts.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32} {x3 : Bool} {x4 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.decimal.Decimal.from_parts x0 x1 x2 x3 x4) (Px.decimal.Decimal.from_parts x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.from_parts Px.decimal.Decimal.from_parts; prefine
theorem _root_.Px.decimal.Decimal.is_zero.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.is_zero x0) (Px.decimal.Decimal.is_zero x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.is_zero Px.decimal.Decimal.is_zero; prefine
theorem _root_.Px.decimal.Decimal.lo.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.lo x0) (Px.decimal.Decimal.lo x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.lo Px.decimal.Decimal.lo; prefine
theorem _root_.Px.decimal.Decimal.mid.ref {H : Heap} {x0 : _root_.decimal.Decimal}   :
    Refines Γ H (_root_.decimal.Decimal.mid x0) (Px.decimal.Decimal.mid x0) (Ok .none .none H) := by
  unfold _root_.decimal.Decimal.mid Px.decimal.Decimal.mid; prefine
theorem _root_.Px.decimal.u96_cmp.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.U32)} {y0 : _} {F1 : Locs} {x1 : (Pion.FixedArray Aeneas.Std.U32)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.decimal.u96_cmp x0 x1) (Px.decimal.u96_cmp y0 y1) (Ok .none .none H) := by
  unfold _root_.decimal.u96_cmp Px.decimal.u96_cmp; prefine
end Ref
