import Models.MlkemCore

open Aeneas Aeneas.Std Result Pion mlkem_core

namespace MlkemProofs

/-- FIPS 203 ML-KEM-768 parameters and byte offsets. -/
theorem layout_768 : layout .MlKem768 =
    ok ⟨3#i32, 10#i32, 4#i32, 960#i32, 1152#i32, 1184#i32,
        2336#i32, 2368#i32, 2400#i32, 1088#i32⟩ := by
  simp only [layout, bind_ok]
  rfl

/-- FIPS 203 ML-KEM-1024 parameters and byte offsets. -/
theorem layout_1024 : layout .MlKem1024 =
    ok ⟨4#i32, 11#i32, 5#i32, 1408#i32, 1536#i32, 1568#i32,
        3104#i32, 3136#i32, 3168#i32, 1568#i32⟩ := by
  simp only [layout, bind_ok]
  rfl

/-- The public-key, hash and rejection-seed slices are adjacent and in bounds.
The two compressed ciphertext slices cover precisely the expected ciphertext. -/
theorem layout_bounds (set : ParameterSet) (p : Layout) (h : layout set = ok p) :
    0 < p.pke_len.val ∧ 0 < p.ek_len.val ∧
    p.pke_len.val + p.ek_len.val = p.h_off.val ∧
    p.h_off.val + 32 = p.z_off.val ∧ p.z_off.val + 32 = p.dk_len.val ∧
    0 < p.u_len.val ∧ 0 < p.dv.val ∧ p.u_len.val + 32 * p.dv.val = p.ct_len.val := by
  cases set
  · rw [layout_768] at h
    simp only [ok.injEq] at h
    subst p
    decide
  · rw [layout_1024] at h
    simp only [ok.injEq] at h
    subst p
    decide

/-- A matching ciphertext leaves the candidate key byte unchanged. -/
theorem select_candidate (a b : Std.I32) : select_word a b 0#i32 = ok a := by
  cases a with
  | mk a =>
    cases b with
    | mk b =>
      change ok (⟨a ^^^ ((BitVec.ofNat IScalarTy.I32.numBits 0) &&& (a ^^^ b))⟩ : Std.I32) = ok ⟨a⟩
      rw [BitVec.zero_and, BitVec.xor_zero]

/-- A mismatching ciphertext takes the byte from the implicit-rejection key. -/
theorem select_rejection (a b : Std.I32) :
    select_word a b (Pion.I32.neg 1#i32) = ok b := by
  cases a with
  | mk a =>
    cases b with
    | mk b =>
      change ok (⟨a ^^^ (BitVec.allOnes IScalarTy.I32.numBits &&& (a ^^^ b))⟩ : Std.I32) = ok ⟨b⟩
      rw [BitVec.allOnes_and, ← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor]

end MlkemProofs
