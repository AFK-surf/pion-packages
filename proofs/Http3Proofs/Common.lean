import Aeneas
import PionLean
import Http3.Types
import Http3.Funs

open Aeneas Aeneas.Std Result Pion http3

namespace Http3Proofs

lemma i32_bounds (x : Std.I32) : -2147483648 ≤ x.val ∧ x.val ≤ 2147483647 := by
  have h1 : x.val = x.bv.toInt := rfl
  have h2 := BitVec.toInt_le (x := x.bv)
  have h3 := BitVec.le_toInt (x := x.bv)
  simp only [Nat.reduceSub] at h2 h3
  omega

lemma i32_add_val_of_bounds (a b : Std.I32)
    (hlo : -2147483648 ≤ a.val + b.val) (hhi : a.val + b.val ≤ 2147483647) :
    (Pion.I32.add a b).val = a.val + b.val := by
  have h1 : (Pion.I32.add a b).val = (a.bv + b.bv).toInt := rfl
  rw [h1, BitVec.toInt_add]
  have ha : a.bv.toInt = a.val := rfl
  have hb : b.bv.toInt = b.val := rfl
  rw [ha, hb]
  by_cases h0 : 0 ≤ a.val + b.val
  · have hm : (a.val + b.val) % ((2 ^ 32 : Nat) : Int) = a.val + b.val :=
      Int.emod_eq_of_lt h0 (by omega)
    simp only [Int.bmod, hm]; split <;> omega
  · have hm : (a.val + b.val) % ((2 ^ 32 : Nat) : Int) = a.val + b.val + ((2 ^ 32 : Nat) : Int) := by
      have h' : (a.val + b.val + ((2 ^ 32 : Nat) : Int)) % ((2 ^ 32 : Nat) : Int) =
          a.val + b.val + ((2 ^ 32 : Nat) : Int) :=
        Int.emod_eq_of_lt (by omega) (by omega)
      simpa [Int.add_emod_right] using h'
    simp only [Int.bmod, hm]; split <;> omega

lemma i32_sub_val_of_bounds (a b : Std.I32)
    (hlo : -2147483648 ≤ a.val - b.val) (hhi : a.val - b.val ≤ 2147483647) :
    (Pion.I32.sub a b).val = a.val - b.val := by
  have h1 : (Pion.I32.sub a b).val = (a.bv - b.bv).toInt := rfl
  rw [h1, BitVec.toInt_sub]
  have ha : a.bv.toInt = a.val := rfl
  have hb : b.bv.toInt = b.val := rfl
  rw [ha, hb]
  by_cases h0 : 0 ≤ a.val - b.val
  · have hm : (a.val - b.val) % ((2 ^ 32 : Nat) : Int) = a.val - b.val :=
      Int.emod_eq_of_lt h0 (by omega)
    simp only [Int.bmod, hm]; split <;> omega
  · have hm : (a.val - b.val) % ((2 ^ 32 : Nat) : Int) = a.val - b.val + ((2 ^ 32 : Nat) : Int) := by
      have h' : (a.val - b.val + ((2 ^ 32 : Nat) : Int)) % ((2 ^ 32 : Nat) : Int) =
          a.val - b.val + ((2 ^ 32 : Nat) : Int) :=
        Int.emod_eq_of_lt (by omega) (by omega)
      simpa [Int.add_emod_right] using h'
    simp only [Int.bmod, hm]; split <;> omega

lemma u64_ext_of_val {a b : Std.U64} (h : a.val = b.val) : a = b := by
  cases a; cases b; congr; exact BitVec.eq_of_toNat_eq h

end Http3Proofs
