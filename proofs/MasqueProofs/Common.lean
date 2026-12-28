import Aeneas
import PionLean
import Quic.Types
import Quic.Funs
import Http3.Types
import Http3.Funs
import Masque.Types
import Masque.Funs

open Aeneas Aeneas.Std Result ControlFlow WP
open masque

namespace MasqueProofs

def Spec (r : Result α) (p : α → Prop) : Prop := ∃ x, r = ok x ∧ p x

theorem spec_ok {x : α} {p : α → Prop} (h : p x) : Spec (ok x) p := ⟨x, rfl, h⟩

theorem spec_bind {r : Result α} {f : α → Result β} {p : α → Prop} {q : β → Prop}
    (hr : Spec r p) (hf : ∀ a, p a → Spec (f a) q) : Spec (Aeneas.Std.bind r f) q := by
  obtain ⟨a, rfl, ha⟩ := hr
  simpa only [bind_ok] using hf a ha

theorem spec_loop (body : α → Result (ControlFlow α β)) (inv : α → Prop)
    (fuel : α → Nat) (post : β → Prop)
    (step : ∀ x, inv x → Spec (body x) (fun r => match r with
      | .cont y => inv y ∧ fuel y < fuel x
      | .done out => post out))
    (x : α) (hx : inv x) : Spec (loop body x) post := by
  induction n : fuel x using Nat.strong_induction_on generalizing x with
  | ind n ih =>
    rw [loop.eq_1]
    refine spec_bind (step x hx) ?_
    intro r hr
    cases r with
    | cont y => exact ih (fuel y) (by simpa [← n] using hr.2) y hr.1 rfl
    | done out => exact spec_ok hr

theorem bind_eq_ok {r : Result α} {f : α → Result β} {y : β}
    (h : Aeneas.Std.bind r f = ok y) : ∃ a, r = ok a ∧ f a = ok y := by
  cases r with
  | ret a => exact ⟨a, rfl, by simpa only [bind_ok] using h⟩
  | vis e k =>
    rw [bind_vis] at h
    have spec : Result.vis e (fun x => Aeneas.Std.bind (k x) f) ⦃ fun _ => True ⦄ := by
      rw [h]; simp [WP.spec_ok]
    exact (WP.spec_vis _ _).mp spec |>.elim
  | div =>
    rw [bind_div] at h
    have spec : (div : Result β) ⦃ fun _ => True ⦄ := by rw [h]; simp [WP.spec_ok]
    exact WP.spec_div.mp spec |>.elim

theorem i32_max (i : I32) : i.val ≤ 2147483647 := by
  have hi := BitVec.toInt_lt (x := i.bv)
  change i.val < 2147483648 at hi
  omega

theorem i32_min (i : I32) : -2147483648 ≤ i.val := by
  have lo := BitVec.le_toInt (x := i.bv)
  change -2147483648 ≤ i.val at lo
  omega

theorem succ_i32 (i : I32) (lo : 0 ≤ i.val) (hi : i.val < 2147483647) :
    (Pion.I32.add i 1#i32).val = i.val + 1 := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + 1).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_add (i j : I32) (lo : -2147483648 ≤ i.val + j.val) (hi : i.val + j.val ≤ 2147483647) :
    (Pion.I32.add i j).val = i.val + j.val := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_sub (i j : I32) (lo : -2147483648 ≤ i.val - j.val) (hi : i.val - j.val ≤ 2147483647) :
    (Pion.I32.sub i j).val = i.val - j.val := by
  rw [Pion.I32.sub, I32.wrapping_sub_val_eq]
  change (i.val - j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_mul (i j : I32) (lo : -2147483648 ≤ i.val * j.val) (hi : i.val * j.val ≤ 2147483647) :
    (Pion.I32.mul i j).val = i.val * j.val := by
  change (i.bv * j.bv).toInt = i.bv.toInt * j.bv.toInt
  rw [BitVec.toInt_mul]
  change (i.val * j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_val_of_small (x : I32) (h : x.bv.toNat < 2147483648) : x.val = x.bv.toNat := by
  change x.bv.toInt = _
  exact BitVec.toInt_eq_toNat_of_lt (by change 2 * x.bv.toNat < 4294967296; omega)

theorem i32_ext_of_val {a b : I32} (h : a.val = b.val) : a = b :=
  (IScalar.eq_equiv a b).mpr h

theorem u64_ext_of_val {a b : Std.U64} (h : a.val = b.val) : a = b := by
  cases a; cases b; congr; exact BitVec.eq_of_toNat_eq h

theorem u64_sub (x y : U64) (h : y.val ≤ x.val) : (Pion.U64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toNat = _
  rw [BitVec.toNat_sub_of_le (show y.bv ≤ x.bv from h)]
  rfl

theorem bytes_length_spec (b : Pion.Bytes) (h : b.val.length ≤ 2147483647) :
    Spec b.length (fun n => n.val = b.val.length) := by
  unfold Pion.Bytes.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

theorem bytes_get_spec (b : Pion.Bytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.get i) (fun x => b.val[i.val.toNat]? = some x) := by
  unfold Pion.Bytes.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

theorem bytes_set_spec (b : Pion.Bytes) (i : I32) (x : U8) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.set i x) (fun b' => b'.val = b.val.set i.val.toNat x) := by
  unfold Pion.Bytes.set Pion.listSet
  rw [ite_eq_left ⟨lo, by simpa using hi⟩]
  simp only [bind_ok]
  exact spec_ok rfl

theorem array_length_spec {α : Type u} (a : Pion.Array α) (h : a.val.length ≤ 2147483647) :
    Spec a.length (fun n => n.val = a.val.length) := by
  unfold Pion.Array.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

theorem array_get_spec {α : Type u} (a : Pion.Array α) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    Spec (a.get i) (fun x => a.val[i.val.toNat]? = some x) := by
  unfold Pion.Array.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

end MasqueProofs
