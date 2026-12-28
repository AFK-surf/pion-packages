import Models.Disco
import PionLean.Lemmas

open Aeneas Aeneas.Std Result ControlFlow
open disco

namespace DiscoProofs

/-- A postcondition on the successful executions of an extracted function. -/
structure Ensures (r : Result α) (p : α → Prop) : Prop where
  holds : ∀ x, r = ok x → p x

theorem ensures_record (r : Result α) : Ensures r (fun x => r = ok x) :=
  ⟨fun _ h => h⟩

theorem Ensures.weaken {r : Result α} {p q : α → Prop}
    (h : Ensures r p) (imp : ∀ x, p x → q x) : Ensures r q :=
  ⟨fun x hx => imp x (h.holds x hx)⟩

@[simp] theorem ensures_ok (v : α) (p : α → Prop) :
    Ensures (ok v) p ↔ p v := by
  constructor
  · intro h
    exact h.holds v rfl
  · intro h
    constructor
    intro x hx
    have spec : (ok v : Result α) ⦃ p ⦄ := by simpa only [WP.spec_ok] using h
    rw [hx] at spec
    simpa only [WP.spec_ok] using spec

theorem ensures_bind {r : Result α} {f : α → Result β} {p : α → Prop} {q : β → Prop}
    (hr : Ensures r p) (hf : ∀ a, p a → Ensures (f a) q) :
    Ensures (Aeneas.Std.bind r f) q := by
  cases r with
  | ret a =>
    simpa only [bind_ok] using hf a (hr.holds a rfl)
  | vis e k =>
    constructor
    intro x hx
    rw [bind_vis] at hx
    have spec : Result.vis e (fun x => Aeneas.Std.bind (k x) f) ⦃ fun _ => True ⦄ := by
      rw [hx]
      simp [WP.spec_ok]
    exact (WP.spec_vis _ _).mp spec |>.elim
  | div =>
    constructor
    intro x hx
    rw [bind_div] at hx
    have spec : (div : Result β) ⦃ fun _ => True ⦄ := by rw [hx]; simp [WP.spec_ok]
    exact WP.spec_div.mp spec |>.elim

theorem ensures_any (r : Result α) : Ensures r (fun _ => True) := ⟨fun _ _ => trivial⟩

theorem ensures_loop (body : α → Result (ControlFlow α β)) (inv : α → Prop)
    (fuel : α → Nat) (post : β → Prop)
    (step : ∀ x, inv x → Ensures (body x) (fun r => match r with
      | .cont y => inv y ∧ fuel y < fuel x
      | .done out => post out))
    (x : α) (hx : inv x) : Ensures (loop body x) post := by
  induction n : fuel x using Nat.strong_induction_on generalizing x with
  | ind n ih =>
    rw [loop.eq_1]
    refine ensures_bind (step x hx) ?_
    intro r hr
    cases r with
    | cont y => exact ih (fuel y) (by simpa [← n] using hr.2) y hr.1 rfl
    | done out => exact (ensures_ok _ _).mpr hr

private theorem no_success_fail (e : Error) (h : (fail e : Result α) = ok x) : False := by
  have spec : (fail e : Result α) ⦃ fun _ => True ⦄ := by rw [h]; simp [WP.spec_ok]
  rw [Result.fail_eq_vis, WP.spec_vis] at spec
  exact spec

theorem length_ensures (a : Pion.Array α) :
    Ensures a.length (fun n => n.val = a.val.length) := by
  unfold Pion.Array.length Pion.lengthOf
  split
  · simp
  · constructor
    intro n h
    exact (no_success_fail _ h).elim

theorem get_ensures (a : Pion.Array α) (i : I32) :
    Ensures (a.get i) (fun x => 0 ≤ i.val ∧ i.val < a.val.length ∧ a.val[i.val.toNat]? = some x) := by
  unfold Pion.Array.get Pion.listGet
  split
  · rename_i h
    exact (ensures_ok _ _).mpr ⟨h.1, h.2, by simp [List.get_eq_getElem]⟩
  · constructor
    intro x h
    exact (no_success_fail _ h).elim

theorem set_ensures (a : Pion.Array α) (i : I32) (x : α) :
    Ensures (a.set i x) (fun a' => a'.val = a.val.set i.val.toNat x) := by
  unfold Pion.Array.set Pion.listSet
  split
  · simp
  · constructor
    intro y h
    change Aeneas.Std.bind (fail _) _ = _ at h
    rw [bind_fail] at h
    exact (no_success_fail _ h).elim

theorem succ_i32 (i : I32) (lo : 0 ≤ i.val) (hi : i.val < 2147483647) :
    (Pion.I32.add i 1#i32).val = i.val + 1 := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + 1).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem pred_i32 (i : I32) (lo : 0 < i.val) (hi : i.val ≤ 2147483647) :
    (Pion.I32.sub i 1#i32).val = i.val - 1 := by
  rw [Pion.I32.sub, I32.wrapping_sub_val_eq]
  change (i.val - 1).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_max (i : I32) : i.val ≤ 2147483647 := by
  have hi := BitVec.toInt_lt (x := i.bv)
  change i.val < 2147483648 at hi
  omega

/-- Limits on pending transactions and known endpoints. -/
def Bounded (core : PeerPathCore) : Prop :=
  core.in_flight.val.length ≤ 32 ∧ core.endpoints.val.length ≤ 64

end DiscoProofs
