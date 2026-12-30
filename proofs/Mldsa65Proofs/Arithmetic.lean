import Models.Mldsa65

open Aeneas Aeneas.Std Result Pion mldsa65

namespace Mldsa65Proofs

/-- Helper: wrapping I32 addition without overflow. -/
theorem i32_add_exact (a b : Std.I32)
    (hlo : -2147483648 ≤ a.val + b.val) (hhi : a.val + b.val < 2147483648) :
    (Pion.I32.add a b).val = a.val + b.val := by
  change (a.bv + b.bv).toInt = a.bv.toInt + b.bv.toInt
  rw [BitVec.toInt_add]
  change (a.val + b.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: wrapping I32 subtraction without overflow. -/
theorem i32_sub_exact (a b : Std.I32)
    (hlo : -2147483648 ≤ a.val - b.val) (hhi : a.val - b.val < 2147483648) :
    (Pion.I32.sub a b).val = a.val - b.val := by
  change (a.bv - b.bv).toInt = a.bv.toInt - b.bv.toInt
  rw [BitVec.toInt_sub]
  change (a.val - b.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: wrapping I32 multiplication without overflow. -/
theorem i32_mul_exact (a b : Std.I32)
    (hlo : -2147483648 ≤ a.val * b.val) (hhi : a.val * b.val < 2147483648) :
    (Pion.I32.mul a b).val = a.val * b.val := by
  change (a.bv * b.bv).toInt = a.bv.toInt * b.bv.toInt
  rw [BitVec.toInt_mul]
  change (a.val * b.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: wrapping I64 addition without overflow. -/
theorem i64_add_exact (a b : Std.I64)
    (hlo : -9223372036854775808 ≤ a.val + b.val) (hhi : a.val + b.val < 9223372036854775808) :
    (Pion.I64.add a b).val = a.val + b.val := by
  change (a.bv + b.bv).toInt = a.bv.toInt + b.bv.toInt
  rw [BitVec.toInt_add]
  change (a.val + b.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: wrapping I64 subtraction without overflow. -/
theorem i64_sub_exact (a b : Std.I64)
    (hlo : -9223372036854775808 ≤ a.val - b.val) (hhi : a.val - b.val < 9223372036854775808) :
    (Pion.I64.sub a b).val = a.val - b.val := by
  change (a.bv - b.bv).toInt = a.bv.toInt - b.bv.toInt
  rw [BitVec.toInt_sub]
  change (a.val - b.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: wrapping I64 multiplication without overflow. -/
theorem i64_mul_exact (a b : Std.I64)
    (hlo : -9223372036854775808 ≤ a.val * b.val) (hhi : a.val * b.val < 9223372036854775808) :
    (Pion.I64.mul a b).val = a.val * b.val := by
  change (a.bv * b.bv).toInt = a.bv.toInt * b.bv.toInt
  rw [BitVec.toInt_mul]
  change (a.val * b.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Helper: MSB of a signed BitVec is true iff `toInt < 0`. -/
theorem bv_msb_iff_toInt_neg {w : Nat} (x : BitVec w) :
    x.msb = true ↔ x.toInt < 0 := by
  rw [BitVec.toInt_eq_msb_cond]
  have hlt : (x.toNat : Int) < (2 ^ w : Int) := by exact_mod_cast x.isLt
  cases x.msb
  · simp
  · simp; omega

/-- Helper: `sshiftRight 31` on a 32-bit BitVec yields `allOnes 32` if `msb = true`, else `0#32`. -/
theorem bv32_sshift31_of_msb_true (b : BitVec 32) (hmsb : b.msb = true) :
    b.sshiftRight 31 = BitVec.allOnes 32 := by
  ext i hi
  simp only [BitVec.getElem_sshiftRight, BitVec.getElem_allOnes, hmsb]
  split
  · rename_i h
    have hi0 : i = 0 := by omega
    subst hi0
    have hm : b[31] = b.msb := by
      rw [BitVec.msb_eq_getLsbD_last]; exact (BitVec.getLsbD_eq_getElem (by omega)).symm
    simpa [hm] using hmsb
  · rfl

theorem bv32_sshift31_of_msb_false (b : BitVec 32) (hmsb : b.msb = false) :
    b.sshiftRight 31 = 0#32 := by
  ext i hi
  simp only [BitVec.getElem_sshiftRight, BitVec.getElem_zero, hmsb]
  split
  · rename_i h
    have hi0 : i = 0 := by omega
    subst hi0
    have hm : b[31] = b.msb := by
      rw [BitVec.msb_eq_getLsbD_last]; exact (BitVec.getLsbD_eq_getElem (by omega)).symm
    simpa [hm] using hmsb
  · rfl

/-- Helper: arithmetic right shift of a signed 32-bit value by 31 yields 0 (if >= 0) or all-ones (if < 0). -/
theorem i32_sshift31_mask (x m : Std.I32) :
    (Pion.I32.band ⟨x.bv.sshiftRight 31⟩ m).val = if x.val < 0 then m.val else 0 := by
  have hlt : x.bv.msb = true ↔ x.val < 0 := bv_msb_iff_toInt_neg x.bv
  by_cases hx : x.val < 0
  · rw [ite_eq_left hx]
    have hsh := bv32_sshift31_of_msb_true x.bv (hlt.mpr hx)
    change ((x.bv.sshiftRight 31) &&& m.bv).toInt = m.bv.toInt
    rw [hsh, BitVec.allOnes_and]
  · rw [ite_eq_right hx]
    have hmsb : x.bv.msb = false := by
      cases h : x.bv.msb
      · rfl
      · exact absurd (hlt.mp h) hx
    have hsh := bv32_sshift31_of_msb_false x.bv hmsb
    change ((x.bv.sshiftRight 31) &&& m.bv).toInt = 0
    rw [hsh, BitVec.zero_and]; rfl

theorem bv_getLsbD_of_le {w : Nat} (b : BitVec w) (k : Nat) (hk : w ≤ k) :
    b.getLsbD k = false := by
  rw [BitVec.getLsbD]
  exact Nat.testBit_eq_false_of_lt (lt_of_lt_of_le b.isLt (Nat.pow_le_pow_right (by omega) hk))

/-- Helper: arithmetic right shift of a non-negative I32 by `s < 32` is floor division by `2^s`. -/
theorem i32_sshift_nonneg (x : Std.I32) (s : Nat) (hx : 0 ≤ x.val) (hs : s < 32) :
    (⟨x.bv.sshiftRight s⟩ : Std.I32).val = x.val / (2 ^ s : Int) := by
  have hmsb : x.bv.msb = false := by
    have hlt := bv_msb_iff_toInt_neg x.bv
    cases h : x.bv.msb
    · rfl
    · exfalso; have : x.val < 0 := hlt.mp h; omega
  have hsh : x.bv.sshiftRight s = x.bv >>> s := by
    ext i hi
    simp only [BitVec.getElem_sshiftRight, BitVec.getElem_ushiftRight, hmsb]
    by_cases h : s + i < 32
    · simp [h]
    · simp [h, bv_getLsbD_of_le x.bv (s + i) (by omega)]
  have hval : x.val = (x.bv.toNat : Int) := by
    change x.bv.toInt = _
    rw [BitVec.toInt_eq_msb_cond, hmsb]; simp
  have hmsb2 : (x.bv >>> s).msb = false := by
    by_cases hs0 : s = 0
    · subst hs0; simpa using hmsb
    · rw [BitVec.msb_eq_getLsbD_last, BitVec.getLsbD_ushiftRight]
      exact bv_getLsbD_of_le x.bv (s + 31) (by omega)
  change (x.bv.sshiftRight s).toInt = x.val / (2 ^ s : Int)
  rw [hsh, BitVec.toInt_eq_msb_cond, hmsb2, hval, BitVec.toNat_ushiftRight]
  simp only [Bool.false_eq_true, ↓reduceIte]
  rw [Nat.shiftRight_eq_div_pow]
  norm_cast

/-- Helper: arithmetic right shift of a non-negative I64 by `s < 64` is floor division by `2^s`. -/
theorem i64_sshift_nonneg (x : Std.I64) (s : Nat) (hx : 0 ≤ x.val) (hs : s < 64) :
    (⟨x.bv.sshiftRight s⟩ : Std.I64).val = x.val / (2 ^ s : Int) := by
  have hmsb : x.bv.msb = false := by
    have hlt := bv_msb_iff_toInt_neg x.bv
    cases h : x.bv.msb
    · rfl
    · exfalso; have : x.val < 0 := hlt.mp h; omega
  have hsh : x.bv.sshiftRight s = x.bv >>> s := by
    ext i hi
    simp only [BitVec.getElem_sshiftRight, BitVec.getElem_ushiftRight, hmsb]
    by_cases h : s + i < 64
    · simp [h]
    · simp [h, bv_getLsbD_of_le x.bv (s + i) (by omega)]
  have hval : x.val = (x.bv.toNat : Int) := by
    change x.bv.toInt = _
    rw [BitVec.toInt_eq_msb_cond, hmsb]; simp
  have hmsb2 : (x.bv >>> s).msb = false := by
    by_cases hs0 : s = 0
    · subst hs0; simpa using hmsb
    · rw [BitVec.msb_eq_getLsbD_last, BitVec.getLsbD_ushiftRight]
      exact bv_getLsbD_of_le x.bv (s + 63) (by omega)
  change (x.bv.sshiftRight s).toInt = x.val / (2 ^ s : Int)
  rw [hsh, BitVec.toInt_eq_msb_cond, hmsb2, hval, BitVec.toNat_ushiftRight]
  simp only [Bool.false_eq_true, ↓reduceIte]
  rw [Nat.shiftRight_eq_div_pow]
  norm_cast

/-- Helper: `I32.to_int64` preserves the integer value. -/
theorem i32_to_i64_val (x : Std.I32) : (Pion.I32.to_int64 x).val = x.val := by
  change (x.bv.signExtend 64).toInt = x.bv.toInt
  rw [BitVec.toInt_signExtend_of_le (by omega)]

/-- Helper: `I64.to_int` preserves the integer value when in I32 range. -/
theorem i64_to_i32_val (x : Std.I64)
    (hlo : -2147483648 ≤ x.val) (hhi : x.val < 2147483648) :
    (Pion.I64.to_int x).val = x.val := by
  change (x.bv.signExtend 32).toInt = x.bv.toInt
  rw [BitVec.toInt_signExtend]
  change x.val.bmod 4294967296 = x.val
  apply Int.bmod_eq_of_le <;> omega

/-- `reduce_once` reduces `x ∈ [0, 2q)` to `x mod q ∈ [0, q)`. -/
theorem reduce_once_spec (x : Std.I32) (h0 : 0 ≤ x.val) (h1 : x.val < 2 * 8380417) :
    ∃ r, reduce_once x = ok r ∧ 0 ≤ r.val ∧ r.val < 8380417 ∧ r.val = x.val % 8380417 := by
  unfold reduce_once
  have h31 : (0 : Int) ≤ (31#i32 : Std.I32).val ∧ (31#i32 : Std.I32).val < 32 := by decide
  have hq : q.val = 8380417 := by decide
  simp only [Pion.I32.shr_if, h31, and_self, ite_true, bind_ok]
  refine ⟨_, rfl, ?_⟩
  have hr : (Pion.I32.sub x q).val = x.val - 8380417 := by
    rw [i32_sub_exact x q (by omega) (by omega), hq]
  have hm : (Pion.I32.band ⟨(Pion.I32.sub x q).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val =
      if (Pion.I32.sub x q).val < 0 then 8380417 else 0 := by
    have hnat : (31#i32 : Std.I32).val.toNat = 31 := by decide
    rw [hnat, i32_sshift31_mask, hq]
  by_cases hlt : x.val < 8380417
  · have hm' : (Pion.I32.band ⟨(Pion.I32.sub x q).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 8380417 := by
      rw [hm]; split <;> omega
    have hadd := i32_add_exact (Pion.I32.sub x q)
      (Pion.I32.band ⟨(Pion.I32.sub x q).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega
  · have hm' : (Pion.I32.band ⟨(Pion.I32.sub x q).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 0 := by
      rw [hm]; split <;> omega
    have hadd := i32_add_exact (Pion.I32.sub x q)
      (Pion.I32.band ⟨(Pion.I32.sub x q).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega

/-- `canonical` maps `x ∈ (-q, q)` to `x mod q ∈ [0, q)`. -/
theorem canonical_spec (x : Std.I32) (h0 : -8380417 < x.val) (h1 : x.val < 8380417) :
    ∃ r, canonical x = ok r ∧ 0 ≤ r.val ∧ r.val < 8380417 ∧ r.val = x.val % 8380417 := by
  unfold canonical
  have h31 : (0 : Int) ≤ (31#i32 : Std.I32).val ∧ (31#i32 : Std.I32).val < 32 := by decide
  have hq : q.val = 8380417 := by decide
  simp only [Pion.I32.shr_if, h31, and_self, ite_true, bind_ok]
  refine ⟨_, rfl, ?_⟩
  have hm : (Pion.I32.band ⟨x.bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val =
      if x.val < 0 then 8380417 else 0 := by
    have hnat : (31#i32 : Std.I32).val.toNat = 31 := by decide
    rw [hnat, i32_sshift31_mask, hq]
  by_cases hlt : x.val < 0
  · have hm' : (Pion.I32.band ⟨x.bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 8380417 := by
      rw [hm, ite_eq_left hlt]
    have hadd := i32_add_exact x
      (Pion.I32.band ⟨x.bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega
  · have hm' : (Pion.I32.band ⟨x.bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 0 := by
      rw [hm, ite_eq_right hlt]
    have hadd := i32_add_exact x
      (Pion.I32.band ⟨x.bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega

/-- `centered` maps `x ∈ [0, q)` to the centered representative in `[-(q-1)/2, (q-1)/2]`. -/
theorem centered_spec (x : Std.I32) (h0 : 0 ≤ x.val) (h1 : x.val < 8380417) :
    ∃ r, centered x = ok r ∧ -4190208 ≤ r.val ∧ r.val ≤ 4190208 ∧
      (r.val - x.val) % 8380417 = 0 := by
  unfold centered
  have hdiv : Pion.I32.div q 2#i32 = ok 4190208#i32 := by
    unfold Pion.I32.div q
    have h1 : (8380417#i32 : Std.I32).val = 8380417 := by decide
    have h2 : (2#i32 : Std.I32).val = 2 := by decide
    have h3 : (4190208#i32 : Std.I32).val = 4190208 := by decide
    obtain ⟨z, hz, hv, -⟩ := IScalar.div_bv_spec (x := 8380417#i32) (y := 2#i32) (by omega) (by intro h; omega)
    rw [hz]; congr 1; apply IScalar.eq_of_val_eq
    rw [hv, h1, h2, h3]; rfl
  have h31 : (0 : Int) ≤ (31#i32 : Std.I32).val ∧ (31#i32 : Std.I32).val < 32 := by decide
  have hq : q.val = 8380417 := by decide
  have hhalf : (4190208#i32 : Std.I32).val = 4190208 := by decide
  simp only [hdiv, bind_ok, Pion.I32.shr_if, h31, and_self, ite_true]
  refine ⟨_, rfl, ?_⟩
  have hdiff : (Pion.I32.sub 4190208#i32 x).val = 4190208 - x.val := by
    rw [i32_sub_exact 4190208#i32 x (by omega) (by omega), hhalf]
  have hm : (Pion.I32.band ⟨(Pion.I32.sub 4190208#i32 x).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val =
      if (Pion.I32.sub 4190208#i32 x).val < 0 then 8380417 else 0 := by
    have hnat : (31#i32 : Std.I32).val.toNat = 31 := by decide
    rw [hnat, i32_sshift31_mask, hq]
  by_cases hgt : 4190208 < x.val
  · have hm' : (Pion.I32.band ⟨(Pion.I32.sub 4190208#i32 x).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 8380417 := by
      rw [hm]; split <;> omega
    have hsub := i32_sub_exact x
      (Pion.I32.band ⟨(Pion.I32.sub 4190208#i32 x).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega
  · have hm' : (Pion.I32.band ⟨(Pion.I32.sub 4190208#i32 x).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q).val = 0 := by
      rw [hm]; split <;> omega
    have hsub := i32_sub_exact x
      (Pion.I32.band ⟨(Pion.I32.sub 4190208#i32 x).bv.sshiftRight (31#i32 : Std.I32).val.toNat⟩ q)
      (by omega) (by omega)
    omega

/-- `barrett_i64` is exact and overflow-free over the full 5-term `matvec_row`
accumulator domain `0 ≤ x ≤ 5 * (q - 1)^2 = 351156861665280`. -/
theorem barrett_i64_exact (x : Std.I64) (h0 : 0 ≤ x.val) (h1 : x.val ≤ 351156861665280) :
    ∃ r, barrett_i64 x = ok r ∧ 0 ≤ r.val ∧ r.val < 8380417 ∧ r.val = x.val % 8380417 := by
  unfold barrett_i64
  have h22 : (0 : Int) ≤ (22#i32 : Std.I32).val ∧ (22#i32 : Std.I32).val < 64 := by decide
  have h25 : (0 : Int) ≤ (25#i32 : Std.I32).val ∧ (25#i32 : Std.I32).val < 64 := by decide
  have h22n : (22#i32 : Std.I32).val.toNat = 22 := by decide
  have h25n : (25#i32 : Std.I32).val.toNat = 25 := by decide
  have hm_val : (16793614#i64 : Std.I64).val = 16793614 := by decide
  have hq_val : (8380417#i64 : Std.I64).val = 8380417 := by decide
  simp only [Pion.I64.shr_i32_if, h22, h25, and_self, ite_true, bind_ok, h22n, h25n]
  set t : Std.I64 := ⟨x.bv.sshiftRight 22⟩
  have ht : t.val = x.val / 4194304 := by
    simpa [t] using i64_sshift_nonneg x 22 h0 (by omega)
  have ht_lo : 4194304 * t.val ≤ x.val := by
    rw [ht]; exact Int.mul_ediv_self_le (by norm_num)
  have ht_hi : x.val < 4194304 * (t.val + 1) := by
    have hmod := Int.emod_lt_of_pos x.val (by norm_num : (0 : Int) < 4194304)
    have hdiv := Int.mul_ediv_add_emod x.val 4194304
    linarith
  have ht_bnd : 0 ≤ t.val ∧ t.val ≤ 83722320 := by clear ht; omega
  have hprod : (Pion.I64.mul t 16793614#i64).val = t.val * 16793614 := by
    rw [i64_mul_exact t 16793614#i64 (by rw [hm_val]; linarith) (by rw [hm_val]; linarith), hm_val]
  set q64 : Std.I64 := ⟨(Pion.I64.mul t 16793614#i64).bv.sshiftRight 25⟩
  have hq64 : q64.val = (t.val * 16793614) / 33554432 := by
    have hp0 : 0 ≤ (Pion.I64.mul t 16793614#i64).val := by linarith
    have h := i64_sshift_nonneg (Pion.I64.mul t 16793614#i64) 25 hp0 (by omega)
    rw [hprod] at h
    exact h
  have hq_lo : 33554432 * q64.val ≤ t.val * 16793614 := by
    rw [hq64]; exact Int.mul_ediv_self_le (by norm_num)
  have hq_hi : t.val * 16793614 < 33554432 * (q64.val + 1) := by
    have hmod := Int.emod_lt_of_pos (t.val * 16793614) (by norm_num : (0 : Int) < 33554432)
    have hdiv := Int.mul_ediv_add_emod (t.val * 16793614) 33554432
    linarith
  have hq_bnd : 0 ≤ q64.val ∧ q64.val ≤ 41902086 := by clear ht hq64; omega
  have hrem_bnd : 0 ≤ x.val - q64.val * 8380417 ∧ x.val - q64.val * 8380417 < 2 * 8380417 := by
    constructor <;> linarith
  have hq32 : (Pion.I64.to_int q64).val = q64.val :=
    i64_to_i32_val q64 (by linarith) (by linarith)
  have hqback : (Pion.I32.to_int64 (Pion.I64.to_int q64)).val = q64.val := by
    rw [i32_to_i64_val, hq32]
  have hqq : (Pion.I64.mul (Pion.I32.to_int64 (Pion.I64.to_int q64)) 8380417#i64).val =
      q64.val * 8380417 := by
    rw [i64_mul_exact _ 8380417#i64 (by rw [hqback, hq_val]; linarith) (by rw [hqback, hq_val]; linarith), hqback, hq_val]
  have hrem64 : (Pion.I64.sub x (Pion.I64.mul (Pion.I32.to_int64 (Pion.I64.to_int q64)) 8380417#i64)).val =
      x.val - q64.val * 8380417 := by
    rw [i64_sub_exact x _ (by rw [hqq]; linarith) (by rw [hqq]; linarith), hqq]
  set rem32 : Std.I32 := Pion.I64.to_int (Pion.I64.sub x (Pion.I64.mul (Pion.I32.to_int64 (Pion.I64.to_int q64)) 8380417#i64))
  have hrem32 : rem32.val = x.val - q64.val * 8380417 := by
    rw [i64_to_i32_val _ (by rw [hrem64]; linarith) (by rw [hrem64]; linarith), hrem64]
  obtain ⟨r, hr_eq, hr0, hr1, hrmod⟩ := reduce_once_spec rem32 (by linarith) (by linarith)
  refine ⟨r, by simpa [rem32, q64, t] using hr_eq, hr0, hr1, ?_⟩
  rw [hrmod, hrem32, Int.sub_eq_add_neg, ← Int.neg_mul, Int.add_mul_emod_self_right]

/-- `fq_mul` computes exact modular multiplication in `Z_q` for canonical inputs. -/
theorem fq_mul_spec (a b : Std.I32)
    (ha0 : 0 ≤ a.val) (ha1 : a.val < 8380417)
    (hb0 : 0 ≤ b.val) (hb1 : b.val < 8380417) :
    ∃ r, fq_mul a b = ok r ∧ 0 ≤ r.val ∧ r.val < 8380417 ∧
      r.val = (a.val * b.val) % 8380417 := by
  unfold fq_mul
  have hp : (Pion.I64.mul (Pion.I32.to_int64 a) (Pion.I32.to_int64 b)).val = a.val * b.val := by
    have h1 : (Pion.I32.to_int64 a).val = a.val := i32_to_i64_val a
    have h2 : (Pion.I32.to_int64 b).val = b.val := i32_to_i64_val b
    have hlo : -9223372036854775808 ≤ (Pion.I32.to_int64 a).val * (Pion.I32.to_int64 b).val := by
      rw [h1, h2]; nlinarith
    have hhi : (Pion.I32.to_int64 a).val * (Pion.I32.to_int64 b).val < 9223372036854775808 := by
      rw [h1, h2]; nlinarith
    rw [i64_mul_exact _ _ hlo hhi, h1, h2]
  have h0 : 0 ≤ (Pion.I64.mul (Pion.I32.to_int64 a) (Pion.I32.to_int64 b)).val := by
    rw [hp]; nlinarith
  have h1 : (Pion.I64.mul (Pion.I32.to_int64 a) (Pion.I32.to_int64 b)).val ≤ 351156861665280 := by
    rw [hp]; nlinarith
  obtain ⟨r, hr, hr0, hr1, hrmod⟩ := barrett_i64_exact _ h0 h1
  refine ⟨r, by simp only [hr, bind_ok], hr0, hr1, ?_⟩
  rw [hrmod, hp]

/-- `dot5_reduce` computes the exact 5-term inner product mod `q` without `Int64` overflow. -/
theorem dot5_reduce_spec (a0 b0 a1 b1 a2 b2 a3 b3 a4 b4 : Std.I32)
    (ha00 : 0 ≤ a0.val) (ha01 : a0.val < 8380417) (hb00 : 0 ≤ b0.val) (hb01 : b0.val < 8380417)
    (ha10 : 0 ≤ a1.val) (ha11 : a1.val < 8380417) (hb10 : 0 ≤ b1.val) (hb11 : b1.val < 8380417)
    (ha20 : 0 ≤ a2.val) (ha21 : a2.val < 8380417) (hb20 : 0 ≤ b2.val) (hb21 : b2.val < 8380417)
    (ha30 : 0 ≤ a3.val) (ha31 : a3.val < 8380417) (hb30 : 0 ≤ b3.val) (hb31 : b3.val < 8380417)
    (ha40 : 0 ≤ a4.val) (ha41 : a4.val < 8380417) (hb40 : 0 ≤ b4.val) (hb41 : b4.val < 8380417) :
    ∃ r, dot5_reduce a0 b0 a1 b1 a2 b2 a3 b3 a4 b4 = ok r ∧
      0 ≤ r.val ∧ r.val < 8380417 ∧
      r.val = (a0.val * b0.val + a1.val * b1.val + a2.val * b2.val +
               a3.val * b3.val + a4.val * b4.val) % 8380417 := by
  unfold dot5_reduce
  have term : ∀ x y : Std.I32, 0 ≤ x.val → x.val < 8380417 → 0 ≤ y.val → y.val < 8380417 →
      (Pion.I64.mul (Pion.I32.to_int64 x) (Pion.I32.to_int64 y)).val = x.val * y.val ∧
      0 ≤ x.val * y.val ∧ x.val * y.val ≤ 70231372333056 := by
    intro x y hx0 hx1 hy0 hy1
    have h1 := i32_to_i64_val x
    have h2 := i32_to_i64_val y
    have hbnd : 0 ≤ x.val * y.val ∧ x.val * y.val ≤ 70231372333056 := by constructor <;> nlinarith
    refine ⟨?_, hbnd.1, hbnd.2⟩
    rw [i64_mul_exact _ _ (by rw [h1, h2]; omega) (by rw [h1, h2]; omega), h1, h2]
  obtain ⟨p0, p0_lo, p0_hi⟩ := term a0 b0 ha00 ha01 hb00 hb01
  obtain ⟨p1, p1_lo, p1_hi⟩ := term a1 b1 ha10 ha11 hb10 hb11
  obtain ⟨p2, p2_lo, p2_hi⟩ := term a2 b2 ha20 ha21 hb20 hb21
  obtain ⟨p3, p3_lo, p3_hi⟩ := term a3 b3 ha30 ha31 hb30 hb31
  obtain ⟨p4, p4_lo, p4_hi⟩ := term a4 b4 ha40 ha41 hb40 hb41
  set t0 := Pion.I64.mul (Pion.I32.to_int64 a0) (Pion.I32.to_int64 b0)
  set t1 := Pion.I64.mul (Pion.I32.to_int64 a1) (Pion.I32.to_int64 b1)
  set t2 := Pion.I64.mul (Pion.I32.to_int64 a2) (Pion.I32.to_int64 b2)
  set t3 := Pion.I64.mul (Pion.I32.to_int64 a3) (Pion.I32.to_int64 b3)
  set t4 := Pion.I64.mul (Pion.I32.to_int64 a4) (Pion.I32.to_int64 b4)
  have s1 : (Pion.I64.add t0 t1).val = t0.val + t1.val :=
    i64_add_exact t0 t1 (by omega) (by omega)
  have s2 : (Pion.I64.add (Pion.I64.add t0 t1) t2).val = t0.val + t1.val + t2.val := by
    rw [i64_add_exact _ t2 (by omega) (by omega), s1]
  have s3 : (Pion.I64.add (Pion.I64.add (Pion.I64.add t0 t1) t2) t3).val =
      t0.val + t1.val + t2.val + t3.val := by
    rw [i64_add_exact _ t3 (by omega) (by omega), s2]
  have s4 : (Pion.I64.add (Pion.I64.add (Pion.I64.add (Pion.I64.add t0 t1) t2) t3) t4).val =
      a0.val * b0.val + a1.val * b1.val + a2.val * b2.val + a3.val * b3.val + a4.val * b4.val := by
    rw [i64_add_exact _ t4 (by omega) (by omega), s3, p0, p1, p2, p3, p4]
  obtain ⟨r, hr, hr0, hr1, hrmod⟩ := barrett_i64_exact
    (Pion.I64.add (Pion.I64.add (Pion.I64.add (Pion.I64.add t0 t1) t2) t3) t4)
    (by omega) (by omega)
  refine ⟨r, ?_, hr0, hr1, ?_⟩
  · show (do let __t ← barrett_i64 (Pion.I64.add (Pion.I64.add (Pion.I64.add (Pion.I64.add t0 t1) t2) t3) t4); ok __t) = ok r
    rw [hr, bind_ok]
  rw [hrmod, s4]

end Mldsa65Proofs
