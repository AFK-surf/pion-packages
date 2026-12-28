import Models.SqliteVerifyCore

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

theorem i32_sub (x y : I32)
    (lo : -2147483648 ≤ x.val - y.val) (hi : x.val - y.val ≤ 2147483647) :
    (Pion.I32.sub x y).val = x.val - y.val := by
  rw [Pion.I32.sub, I32.wrapping_sub_val_eq]
  change (x.val - y.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_to_u64 (x : I32) (h : 0 ≤ x.val) :
    ((Pion.I64.to_uint64 (Pion.I32.to_int64 x)).val : Int) = x.val := by
  rw [Pion.I64.to_uint64, IScalar.hcast_val_eq, Pion.I32.to_int64, IScalar.cast_val_eq]
  change (((x.val.bmod 4294967296) % 18446744073709551616).toNat : Int) = x.val
  have hx : x.val ≤ 2147483647 := by scalar_tac
  rw [Int.bmod_eq_of_le (by omega) (by omega), Int.emod_eq_of_lt h (by omega)]
  omega

def Spec (r : Result α) (p : α → Prop) : Prop := ∃ x, r = ok x ∧ p x

theorem spec_loop (body : α → Result (ControlFlow α β)) (inv : α → Prop)
    (fuel : α → Nat) (post : β → Prop)
    (step : ∀ x, inv x → Spec (body x) (fun r => match r with
      | .cont y => inv y ∧ fuel y < fuel x
      | .done out => post out))
    (x : α) (hx : inv x) : Spec (loop body x) post := by
  induction n : fuel x using Nat.strong_induction_on generalizing x with
  | ind n ih =>
    obtain ⟨r, hr, hp⟩ := step x hx
    rw [loop.eq_1, hr, bind_ok]
    cases r with
    | cont y => exact ih (fuel y) (by simpa [← n] using hp.2) y hp.1 rfl
    | done out => exact ⟨out, rfl, hp⟩

theorem i32_max (i : I32) : i.val ≤ 2147483647 := by scalar_tac

theorem add_i32 (x y : I32) (lo : 0 ≤ x.val + y.val)
    (hi : x.val + y.val ≤ 2147483647) :
    (Pion.I32.add x y).val = x.val + y.val := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (x.val + y.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem get_exists (b : Pion.Bytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.get i) (fun _ => True) := by
  unfold Pion.Bytes.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact ⟨_, rfl, trivial⟩

theorem i32_mul (x y : I32) (lo : 0 ≤ x.val * y.val)
    (hi : x.val * y.val ≤ 2147483647) :
    (Pion.I32.mul x y).val = x.val * y.val := by
  change (x.bv * y.bv).toInt = x.val * y.val
  rw [BitVec.toInt_mul]
  change (x.val * y.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem spec_wp (h : WP.spec r p) : Spec r p := by
  cases r with
  | ret a => exact ⟨a, rfl, (WP.spec_ok a).mp h⟩
  | vis i k => exact (WP.spec_vis i k).mp h |>.elim
  | div => exact WP.spec_div.mp h |>.elim

theorem u64_to_i32 (x : U64) (h : x.val < 2147483648) :
    (Pion.U64.to_int x).val = x.val := by
  rw [Pion.U64.to_int, UScalar.hcast_val_eq]
  change (x.val : Int).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem spec_ite {condition : Prop} [Decidable condition] {yes no : Result α}
    (hy : Spec yes p) (hn : Spec no p) : Spec (if condition then yes else no) p := by
  by_cases h : condition
  · rwa [ite_eq_left h]
  · rwa [ite_eq_right h]

theorem byte_value (b : U8) : (Pion.U8.to_int b).val = b.val := by
  change (b.bv.setWidth 32).toInt = b.bv.toNat
  rw [BitVec.toInt_eq_toNat_bmod, BitVec.toNat_setWidth, Nat.mod_eq_of_lt (by omega)]
  apply Int.bmod_eq_of_le <;> omega

theorem array_length_fits (a : Pion.Array α) (h : a.val.length ≤ 2147483647) :
    Spec a.length (fun n => n.val = a.val.length) := by
  unfold Pion.Array.length Pion.lengthOf
  rw [dite_eq_left h]
  exact ⟨_, rfl, by simp⟩

theorem array_get (a : Pion.Array α) (i : I32) (h : 0 ≤ i.val)
    (hi : i.val.toNat < a.val.length) : a.get i = ok a.val[i.val.toNat] := by
  unfold Pion.Array.get Pion.listGet
  rw [dite_eq_left ⟨h, by omega⟩]
  rfl

end SqliteProofs
