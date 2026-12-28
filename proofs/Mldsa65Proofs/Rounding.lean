import Mldsa65Proofs.Arithmetic

open Aeneas Aeneas.Std Result Pion mldsa65

namespace Mldsa65Proofs

/-- Helper: left shift of a non-negative I32 without overflow. -/
theorem i32_shl_nonneg (x : Std.I32) (s : Nat) (hx0 : 0 ≤ x.val) (_hs : s < 32)
    (hhi : x.val * (2 ^ s : Int) < 2147483648) :
    (⟨x.bv <<< s⟩ : Std.I32).val = x.val * (2 ^ s : Int) := by
  have hmsb : x.bv.msb = false := by
    have hlt := bv_msb_iff_toInt_neg x.bv
    cases h : x.bv.msb
    · rfl
    · exfalso; have : x.val < 0 := hlt.mp h; omega
  have hval : x.val = (x.bv.toNat : Int) := by
    change x.bv.toInt = _
    rw [BitVec.toInt_eq_msb_cond, hmsb]; simp
  have hhi_nat : x.bv.toNat * 2 ^ s < 2147483648 := by
    rw [hval] at hhi
    exact_mod_cast hhi
  have hnat : (x.bv <<< s).toNat = x.bv.toNat * 2 ^ s := by
    rw [BitVec.toNat_shiftLeft, Nat.shiftLeft_eq, Nat.mod_eq_of_lt (by omega)]
  change (x.bv <<< s).toInt = x.val * (2 ^ s : Int)
  rw [BitVec.toInt_eq_toNat_cond]
  have hcond : 2 * (x.bv <<< s).toNat < 2 ^ 32 := by
    rw [hnat]; omega
  rw [ite_eq_left hcond, hnat, hval]
  norm_cast

/-- Helper: bitwise AND with 15 on a non-negative I32 equals `val % 16`. -/
theorem i32_band_15 (x : Std.I32) (hx0 : 0 ≤ x.val) :
    (Pion.I32.band x 15#i32).val = x.val % 16 := by
  have hmsb : x.bv.msb = false := by
    have hlt := bv_msb_iff_toInt_neg x.bv
    cases h : x.bv.msb
    · rfl
    · exfalso; have : x.val < 0 := hlt.mp h; omega
  have hval : x.val = (x.bv.toNat : Int) := by
    change x.bv.toInt = _
    rw [BitVec.toInt_eq_msb_cond, hmsb]; simp
  set xb : BitVec 32 := x.bv
  set b15 : BitVec 32 := (15#i32 : Std.I32).bv
  have h15v : (15#i32 : Std.I32).val = 15 := by simp
  have h15msb : b15.msb = false := by
    have hlt := bv_msb_iff_toInt_neg b15
    cases h : b15.msb
    · rfl
    · exfalso; have : b15.toInt < 0 := hlt.mp h
      have hv : b15.toInt = 15 := h15v
      omega
  have h15n : b15.toNat = 2 ^ 4 - 1 := by
    have hv : b15.toInt = 15 := h15v
    rw [BitVec.toInt_eq_msb_cond, h15msb] at hv
    simp at hv
    omega
  have hnat : (xb &&& b15).toNat = xb.toNat % 16 := by
    rw [BitVec.toNat_and, h15n, Nat.and_two_pow_sub_one_eq_mod]
  change (xb &&& b15).toInt = x.val % 16
  rw [BitVec.toInt_eq_toNat_cond, hnat]
  have hcond : 2 * (xb.toNat % 16) < 2 ^ 32 := by omega
  rw [ite_eq_left hcond, hval]
  omega

/-- FIPS 204 Algorithm 35 (`Power2Round` for `d = 13`):
`v = r1 * 2^13 + r0`, `r1 ∈ [0, 1024)`, `r0 ∈ [-4095, 4096]`. -/
theorem power2round_exact (v : Std.I32) (h0 : 0 ≤ v.val) (h1 : v.val < 8380417) :
    ∃ r1 r0,
      power2round_hi v = ok r1 ∧
      power2round_lo v r1 = ok r0 ∧
      0 ≤ r1.val ∧ r1.val < 1024 ∧
      -4095 ≤ r0.val ∧ r0.val ≤ 4096 ∧
      v.val = r1.val * 8192 + r0.val := by
  unfold power2round_hi power2round_lo
  have h13 : (0 : Int) ≤ (13#i32 : Std.I32).val ∧ (13#i32 : Std.I32).val < 32 := by simp
  have h13n : (13#i32 : Std.I32).val.toNat = 13 := by simp
  have h4096 : (4096#i32 : Std.I32).val = 4096 := by simp
  have h1v : (1#i32 : Std.I32).val = 1 := by simp
  simp only [Pion.I32.shr_if, Pion.I32.shl_if, h13, and_self, ite_true, bind_ok, h13n]
  set adj := Pion.I32.sub (Pion.I32.add v 4096#i32) 1#i32
  have hadj : adj.val = v.val + 4095 := by
    have hadd := i32_add_exact v 4096#i32 (by omega) (by omega)
    rw [h4096] at hadd
    have hsub := i32_sub_exact (Pion.I32.add v 4096#i32) 1#i32 (by omega) (by omega)
    rw [hadd, h1v] at hsub
    simpa [adj] using (show (Pion.I32.sub (Pion.I32.add v 4096#i32) 1#i32).val = v.val + 4095 by omega)
  set r1 : Std.I32 := ⟨adj.bv.sshiftRight 13⟩
  have hr1 : r1.val = (v.val + 4095) / 8192 := by
    have h := i32_sshift_nonneg adj 13 (by omega) (by omega)
    rw [hadj] at h
    norm_num at h
    exact h
  have hr1_bnd : 0 ≤ r1.val ∧ r1.val < 1024 := by omega
  set sh : Std.I32 := ⟨r1.bv <<< 13⟩
  have hsh : sh.val = r1.val * 8192 := by
    have h := i32_shl_nonneg r1 13 hr1_bnd.1 (by omega) (by norm_num; omega)
    norm_num at h
    exact h
  set r0 := Pion.I32.sub v sh
  have hr0 : r0.val = v.val - r1.val * 8192 := by
    rw [i32_sub_exact v sh (by omega) (by omega), hsh]
  refine ⟨r1, r0, rfl, rfl, hr1_bnd.1, hr1_bnd.2, ?_, ?_, ?_⟩ <;> omega

/-- Pure integer specification of FIPS 204 `Decompose` (`gamma2 = 261888`),
completely isolated from `Std.I32` / `BitVec` reduction. -/
private theorem decompose_int_spec (r t hu h wrap l : Int)
    (hr0 : 0 ≤ r) (hr1 : r < 8380417)
    (ht : t = (r + 127) / 128)
    (hhu : hu = (t * 1025 + 2097152) / 4194304)
    (hh : h = hu % 16)
    (hwrap : wrap = hu / 16)
    (hl : l = r - hu * 523776 - wrap) :
    0 ≤ hu ∧ hu ≤ 16 ∧
    0 ≤ h ∧ h ≤ 15 ∧
    -261888 ≤ l ∧ l ≤ 261888 ∧
    (2 * 261888 * h + l - r) % 8380417 = 0 ∧
    (r = 8380416 → h = 0 ∧ l = -1) ∧
    (l = -261888 → h = 0 ∧ r = 8118529) ∧
    (523776 * h + l - r = 0 ∨ 523776 * h + l - r = -8380417) := by
  have ht_lo : 128 * t ≤ r + 127 := by
    rw [ht]; exact Int.mul_ediv_self_le (by norm_num)
  have ht_hi : r + 127 < 128 * (t + 1) := by
    have hmod := Int.emod_lt_of_pos (r + 127) (by norm_num : (0 : Int) < 128)
    have hdiv := Int.mul_ediv_add_emod (r + 127) 128
    linarith
  have hhu_lo : 4194304 * hu ≤ t * 1025 + 2097152 := by
    rw [hhu]; exact Int.mul_ediv_self_le (by norm_num)
  have hhu_hi : t * 1025 + 2097152 < 4194304 * (hu + 1) := by
    have hmod := Int.emod_lt_of_pos (t * 1025 + 2097152) (by norm_num : (0 : Int) < 4194304)
    have hdiv := Int.mul_ediv_add_emod (t * 1025 + 2097152) 4194304
    linarith
  have ht_bnd : 0 ≤ t ∧ t ≤ 65472 := by omega
  have hhu_bnd : 0 ≤ hu ∧ hu ≤ 16 := by omega
  have hw_cases : (hu = 16 ∧ wrap = 1 ∧ h = 0) ∨
                  (0 ≤ hu ∧ hu ≤ 15 ∧ wrap = 0 ∧ h = hu) := by
    clear ht ht_lo ht_hi hhu hhu_lo hhu_hi hl
    omega
  have ht_ge : 1 ≤ hu → 4092 * hu - 2045 ≤ t := by intro; omega
  have ht_le : hu ≤ 15 → t ≤ 4092 * hu + 2046 := by intro; omega
  have hr_lo : 1 ≤ hu → 523776 * hu - 261887 ≤ r := by
    intro hge1; have := ht_ge hge1; omega
  have hr_hi : hu ≤ 15 → r ≤ 523776 * hu + 261888 := by
    intro hle15; have := ht_le hle15; omega
  have hl_bnd : -261888 ≤ l ∧ l ≤ 261888 := by
    rcases hw_cases with ⟨h16, hw1, _⟩ | ⟨h0', h15, hw0, _⟩
    · have := hr_lo (by omega); omega
    · by_cases hz : hu = 0
      · have := hr_hi (by omega); omega
      · have := hr_lo (by omega); have := hr_hi h15; omega
  refine ⟨hhu_bnd.1, hhu_bnd.2, ?_, ?_, hl_bnd.1, hl_bnd.2, ?_, ?_, ?_, ?_⟩
  · rcases hw_cases with ⟨_, _, hh0⟩ | ⟨h0', h15, _, hheq⟩ <;> omega
  · rcases hw_cases with ⟨_, _, hh0⟩ | ⟨h0', h15, _, hheq⟩ <;> omega
  · rcases hw_cases with ⟨h16, hw1, hh0⟩ | ⟨_, _, hw0, hheq⟩
    · have hval : 2 * 261888 * h + l - r = -8380417 := by omega
      rw [hval]; norm_num
    · have hval : 2 * 261888 * h + l - r = 0 := by omega
      rw [hval]; norm_num
  · intro hr
    have h16 : hu = 16 := by
      by_contra hne
      have := hr_hi (by omega)
      omega
    rcases hw_cases with ⟨_, hw1, hh0⟩ | ⟨_, h15, _, _⟩ <;> omega
  · intro hlmin
    rcases hw_cases with ⟨h16, hw1, hh0⟩ | ⟨h0', h15, hw0, _⟩
    · exact ⟨hh0, by omega⟩
    · exfalso
      by_cases hz : hu = 0
      · omega
      · have := hr_lo (by omega); omega
  · rcases hw_cases with ⟨h16, hw1, hh0⟩ | ⟨_, _, hw0, hheq⟩
    · right; omega
    · left; omega

private theorem high_unwrapped_eval (r : Std.I32) (h0 : 0 ≤ r.val) (h1 : r.val < 8380417) :
    ∃ (t hu : Std.I32),
      high_unwrapped r = ok hu ∧
      t.val = (r.val + 127) / 128 ∧
      hu.val = (t.val * 1025 + 2097152) / 4194304 := by
  unfold high_unwrapped
  have h7 : (0 : Int) ≤ (7#i32 : Std.I32).val ∧ (7#i32 : Std.I32).val < 32 := by simp
  have h21 : (0 : Int) ≤ (21#i32 : Std.I32).val ∧ (21#i32 : Std.I32).val < 32 := by simp
  have h22 : (0 : Int) ≤ (22#i32 : Std.I32).val ∧ (22#i32 : Std.I32).val < 32 := by simp
  have h7n : (7#i32 : Std.I32).val.toNat = 7 := by simp
  have h21n : (21#i32 : Std.I32).val.toNat = 21 := by simp
  have h22n : (22#i32 : Std.I32).val.toNat = 22 := by simp
  have h127 : (127#i32 : Std.I32).val = 127 := by simp
  have h1025 : (1025#i32 : Std.I32).val = 1025 := by simp
  have hsh21 : (⟨(1#i32 : Std.I32).bv <<< 21⟩ : Std.I32).val = 2097152 := by
    have h1v : (1#i32 : Std.I32).val = 1 := by simp
    have hpow : (2 ^ 21 : Int) = 2097152 := by norm_num
    have h := i32_shl_nonneg 1#i32 21 (by omega) (by omega) (by rw [h1v, hpow]; norm_num)
    rw [h1v, hpow] at h; simpa using h
  simp only [Pion.I32.shr_if, Pion.I32.shl_if, h7, h21, h22, and_self, ite_true, bind_ok, h7n, h21n, h22n]
  have hadd127 : (Pion.I32.add r 127#i32).val = r.val + 127 := by
    rw [i32_add_exact r 127#i32 (by omega) (by omega), h127]
  let t : Std.I32 := ⟨(Pion.I32.add r 127#i32).bv.sshiftRight 7⟩
  have ht : t.val = (r.val + 127) / 128 := by
    have hpow : (2 ^ 7 : Int) = 128 := by norm_num
    have h := i32_sshift_nonneg (Pion.I32.add r 127#i32) 7 (by omega) (by omega)
    rw [hadd127, hpow] at h
    exact h
  have ht_bnd : 0 ≤ t.val ∧ t.val ≤ 65472 := by omega
  have hmul : (Pion.I32.mul t 1025#i32).val = t.val * 1025 := by
    rw [i32_mul_exact t 1025#i32 (by rw [h1025]; linarith) (by rw [h1025]; linarith), h1025]
  have hnum : (Pion.I32.add (Pion.I32.mul t 1025#i32) ⟨(1#i32 : Std.I32).bv <<< 21⟩).val =
      t.val * 1025 + 2097152 := by
    rw [i32_add_exact _ _ (by rw [hmul, hsh21]; linarith) (by rw [hmul, hsh21]; linarith), hmul, hsh21]
  let hu : Std.I32 := ⟨(Pion.I32.add (Pion.I32.mul t 1025#i32) ⟨(1#i32 : Std.I32).bv <<< 21⟩).bv.sshiftRight 22⟩
  have hhu : hu.val = (t.val * 1025 + 2097152) / 4194304 := by
    have hpow : (2 ^ 22 : Int) = 4194304 := by norm_num
    have h := i32_sshift_nonneg
      (Pion.I32.add (Pion.I32.mul t 1025#i32) ⟨(1#i32 : Std.I32).bv <<< 21⟩) 22
      (by rw [hnum]; linarith) (by omega)
    rw [hnum, hpow] at h
    exact h
  exact ⟨t, hu, rfl, ht, hhu⟩

private theorem high_bits_eval (r hu : Std.I32) (hhu_eq : high_unwrapped r = ok hu)
    (hhu0 : 0 ≤ hu.val) :
    ∃ h, high_bits r = ok h ∧ h.val = hu.val % 16 := by
  unfold high_bits
  rw [hhu_eq, bind_ok]
  exact ⟨Pion.I32.band hu 15#i32, rfl, i32_band_15 hu hhu0⟩

private theorem low_bits_eval (r hu : Std.I32) (h0 : 0 ≤ r.val) (h1 : r.val < 8380417)
    (hhu0 : 0 ≤ hu.val) (hhu16 : hu.val ≤ 16) :
    ∃ l, low_bits r hu = ok l ∧ l.val = r.val - hu.val * 523776 - hu.val / 16 := by
  unfold low_bits
  have h4 : (0 : Int) ≤ (4#i32 : Std.I32).val ∧ (4#i32 : Std.I32).val < 32 := by simp
  have h4n : (4#i32 : Std.I32).val.toNat = 4 := by simp
  have hg2 : (Pion.I32.mul 2#i32 gamma2).val = 523776 := by
    have h2v : (2#i32 : Std.I32).val = 2 := by simp
    have hgv : gamma2.val = 261888 := by simp [gamma2]
    rw [i32_mul_exact 2#i32 gamma2 (by rw [h2v, hgv]; norm_num) (by rw [h2v, hgv]; norm_num), h2v, hgv]; norm_num
  simp only [Pion.I32.shr_if, h4, and_self, ite_true, bind_ok, h4n]
  let wrap : Std.I32 := ⟨hu.bv.sshiftRight 4⟩
  have hwrap : wrap.val = hu.val / 16 := by
    have hpow : (2 ^ 4 : Int) = 16 := by norm_num
    have h := i32_sshift_nonneg hu 4 hhu0 (by omega)
    rw [hpow] at h
    exact h
  have hmul2 : (Pion.I32.mul hu (Pion.I32.mul 2#i32 gamma2)).val = hu.val * 523776 := by
    rw [i32_mul_exact hu _ (by rw [hg2]; linarith) (by rw [hg2]; linarith), hg2]
  have hsub1 : (Pion.I32.sub r (Pion.I32.mul hu (Pion.I32.mul 2#i32 gamma2))).val =
      r.val - hu.val * 523776 := by
    rw [i32_sub_exact r _ (by rw [hmul2]; linarith) (by rw [hmul2]; linarith), hmul2]
  have hsub2 : (Pion.I32.sub (Pion.I32.sub r (Pion.I32.mul hu (Pion.I32.mul 2#i32 gamma2))) wrap).val =
      r.val - hu.val * 523776 - hu.val / 16 := by
    have hw_bnd : 0 ≤ wrap.val ∧ wrap.val ≤ 1 := by omega
    rw [i32_sub_exact _ wrap (by rw [hsub1]; linarith) (by rw [hsub1]; linarith), hsub1, hwrap]
  exact ⟨_, rfl, hsub2⟩

/-- Internal strong version of `decompose_exact`: also tracks that `l = -gamma2`
occurs only in the `hu = 16` wrap bucket (`h = 0`, `r = 8118529`). -/
private theorem decompose_exact_strong (r : Std.I32) (h0 : 0 ≤ r.val) (h1 : r.val < 8380417) :
    ∃ hu h l,
      high_unwrapped r = ok hu ∧
      high_bits r = ok h ∧
      low_bits r hu = ok l ∧
      0 ≤ hu.val ∧ hu.val ≤ 16 ∧
      0 ≤ h.val ∧ h.val ≤ 15 ∧
      -261888 ≤ l.val ∧ l.val ≤ 261888 ∧
      (2 * 261888 * h.val + l.val - r.val) % 8380417 = 0 ∧
      (r.val = 8380416 → h.val = 0 ∧ l.val = -1) ∧
      (l.val = -261888 → h.val = 0 ∧ r.val = 8118529) ∧
      (523776 * h.val + l.val - r.val = 0 ∨ 523776 * h.val + l.val - r.val = -8380417) := by
  obtain ⟨t, hu, hhu_eq, ht_val, hhu_val⟩ := high_unwrapped_eval r h0 h1
  have hhu_bnd : 0 ≤ hu.val ∧ hu.val ≤ 16 := by omega
  obtain ⟨h, hh_eq, hh_val⟩ := high_bits_eval r hu hhu_eq hhu_bnd.1
  obtain ⟨l, hl_eq, hl_val⟩ := low_bits_eval r hu h0 h1 hhu_bnd.1 hhu_bnd.2
  have hspec := decompose_int_spec r.val t.val hu.val h.val (hu.val / 16) l.val
    h0 h1 ht_val hhu_val hh_val rfl hl_val
  exact ⟨hu, h, l, hhu_eq, hh_eq, hl_eq, hspec⟩

/-- FIPS 204 Algorithms 36–38 (`Decompose` for `gamma2 = 261888`):
`H ∈ [0, 15]`, `L ∈ [-gamma2, gamma2]`, `2*gamma2*H + L ≡ r (mod q)`,
including the wrap `r = q - 1 → (0, -1)`. -/
theorem decompose_exact (r : Std.I32) (h0 : 0 ≤ r.val) (h1 : r.val < 8380417) :
    ∃ hu h l,
      high_unwrapped r = ok hu ∧
      high_bits r = ok h ∧
      low_bits r hu = ok l ∧
      0 ≤ hu.val ∧ hu.val ≤ 16 ∧
      0 ≤ h.val ∧ h.val ≤ 15 ∧
      -261888 ≤ l.val ∧ l.val ≤ 261888 ∧
      (2 * 261888 * h.val + l.val - r.val) % 8380417 = 0 ∧
      (r.val = 8380416 → h.val = 0 ∧ l.val = -1) := by
  obtain ⟨hu, h, l, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, _, _⟩ :=
    decompose_exact_strong r h0 h1
  exact ⟨hu, h, l, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11⟩

private theorem hu_cases_16 (hu' h_other : Int)
    (h0 : 0 ≤ hu') (h16 : hu' ≤ 16) (hmod : h_other = hu' % 16) :
    (hu' = 16 ∧ h_other = 0) ∨ (hu' ≤ 15 ∧ h_other = hu') := by omega

private theorem hu_same_mod16 (hu' h_orig h_other dir : Int)
    (hmod : h_other = hu' % 16) (hsame : h_orig = h_other) :
    (hu' + 0 * dir) % 16 = h_orig := by omega

private theorem use_hint_mod16_pos (hu' h_orig h_other : Int)
    (hh0 : 0 ≤ h_orig) (hh15 : h_orig ≤ 15)
    (hhu'_cases : (hu' = 16 ∧ h_other = 0) ∨ (hu' ≤ 15 ∧ h_other = hu'))
    (hdelta : h_other - h_orig = -1 ∨ h_other - h_orig = 15) :
    (hu' + 1 * 1) % 16 = h_orig := by
  rcases hhu'_cases with ⟨h16, h0⟩ | ⟨h15, heq⟩ <;> rcases hdelta with hd1 | hd15 <;> omega

private theorem use_hint_mod16_neg (hu' h_orig h_other : Int)
    (hh0 : 0 ≤ h_orig) (hh15 : h_orig ≤ 15)
    (hhu'_cases : (hu' = 16 ∧ h_other = 0) ∨ (hu' ≤ 15 ∧ h_other = hu'))
    (hdelta : h_other - h_orig = 1 ∨ h_other - h_orig = -15) :
    (hu' + 1 * -1) % 16 = h_orig := by
  rcases hhu'_cases with ⟨h16, h0⟩ | ⟨h15, heq⟩ <;> rcases hdelta with hd1 | hdm15 <;> omega

/-- FIPS 204 Algorithms 39–40 (`MakeHint` / `UseHint` soundness):
1. For any `value ∈ [0, q)` and `hint_bit ∈ {0, 1}`, `use_hint_coeff` returns a value in `[0, 15]`.
2. For any `r ∈ [0, q)` and perturbation `ct0 ∈ [0, q)` whose centered value satisfies
   `|z| ≤ gamma2` (i.e. `ct0 ≤ 261888 ∨ ct0 ≥ q - 261888`),
   `use_hint_coeff(reduce_once(r + ct0), make_hint_bit(r, ct0))` recovers `high_bits(r)`. -/
theorem use_make_hint_sound :
    (∀ value hint_bit : Std.I32,
      0 ≤ value.val → value.val < 8380417 →
      (hint_bit.val = 0 ∨ hint_bit.val = 1) →
      ∃ res, use_hint_coeff value hint_bit = ok res ∧ 0 ≤ res.val ∧ res.val ≤ 15) ∧
    (∀ r ct0 : Std.I32,
      0 ≤ r.val → r.val < 8380417 →
      0 ≤ ct0.val → ct0.val < 8380417 →
      (ct0.val ≤ 261888 ∨ 8380417 - 261888 ≤ ct0.val) →
      ∃ r' hb h_orig h_rec,
        reduce_once (Pion.I32.add r ct0) = ok r' ∧
        make_hint_bit r ct0 = ok hb ∧
        high_bits r = ok h_orig ∧
        use_hint_coeff r' hb = ok h_rec ∧
        (hb.val = 0 ∨ hb.val = 1) ∧
        0 ≤ h_rec.val ∧ h_rec.val ≤ 15 ∧
        h_rec = h_orig) := by
  have huse_spec : ∀ value hint_bit : Std.I32,
      0 ≤ value.val → value.val < 8380417 →
      (hint_bit.val = 0 ∨ hint_bit.val = 1) →
      ∃ hu l res,
        high_unwrapped value = ok hu ∧
        low_bits value hu = ok l ∧
        use_hint_coeff value hint_bit = ok res ∧
        res.val = (hu.val + hint_bit.val * (if 0 < l.val then 1 else -1)) % 16 ∧
        0 ≤ res.val ∧ res.val ≤ 15 := by
    intro value hint_bit hv0 hv1 hhb
    obtain ⟨hu, _, l, hhu_eq, _, hl_eq, hhu0, hhu16, _, _, _, _, _, _⟩ :=
      decompose_exact value hv0 hv1
    unfold use_hint_coeff
    simp only [hhu_eq, hl_eq, bind_ok]
    set dir : Std.I32 := if l > 0#i32 then 1#i32 else (-1)#i32
    have hdir : dir.val = if 0 < l.val then 1 else -1 := by
      have h0v : (0#i32 : Std.I32).val = 0 := by simp
      have h1v : (1#i32 : Std.I32).val = 1 := by simp
      have hm1v : ((-1)#i32 : Std.I32).val = -1 := by simp
      have hgt : (l > 0#i32) ↔ 0 < l.val := by
        change (0#i32 : Std.I32).val < l.val ↔ 0 < l.val
        rw [h0v]
      by_cases hc : 0 < l.val
      · simp only [dir, hgt.mpr hc, ite_true, h1v, hc]
      · simp only [dir, hgt.not.mpr hc, ite_false, hm1v, hc]
    have hmul : (Pion.I32.mul hint_bit dir).val = hint_bit.val * dir.val :=
      i32_mul_exact hint_bit dir
        (by rcases hhb with h | h <;> split at hdir <;> rw [h, hdir] <;> omega)
        (by rcases hhb with h | h <;> split at hdir <;> rw [h, hdir] <;> omega)
    have hsum : (Pion.I32.add hu (Pion.I32.mul hint_bit dir)).val =
        hu.val + hint_bit.val * dir.val := by
      rw [i32_add_exact hu _
        (by rw [hmul]; rcases hhb with h | h <;> split at hdir <;> rw [h, hdir] <;> omega)
        (by rw [hmul]; rcases hhb with h | h <;> split at hdir <;> rw [h, hdir] <;> omega),
        hmul]
    have hband : (Pion.I32.band (Pion.I32.add hu (Pion.I32.mul hint_bit dir)) 15#i32).val =
        (hu.val + hint_bit.val * dir.val) % 16 := by
      by_cases hneg : (Pion.I32.add hu (Pion.I32.mul hint_bit dir)).val < 0
      · have hval_m1 : (Pion.I32.add hu (Pion.I32.mul hint_bit dir)).val = -1 := by
          rcases hhb with h | h <;> split at hdir <;> rw [hsum, h, hdir] at hneg ⊢ <;> omega
        have heq_m1 : Pion.I32.add hu (Pion.I32.mul hint_bit dir) = (-1)#i32 := by
          apply IScalar.eq_of_val_eq
          have hm1 : ((-1)#i32 : Std.I32).val = -1 := by simp
          omega
        rw [heq_m1]
        have h15 : (Pion.I32.band (-1)#i32 15#i32).val = 15 := by
          have hm1_bv : ((-1)#i32 : Std.I32).bv = BitVec.allOnes 32 := by
            apply BitVec.eq_of_toInt_eq
            have h1 : ((-1)#i32 : Std.I32).val = -1 := by simp
            have h2 : (BitVec.allOnes 32).toInt = -1 := by rw [BitVec.toInt_eq_toNat_cond, BitVec.toNat_allOnes]; norm_num
            exact h1.trans h2.symm
          change (((-1)#i32 : Std.I32).bv &&& (15#i32 : Std.I32).bv).toInt = 15
          rw [hm1_bv, BitVec.allOnes_and]
          simp
        rw [h15]
        omega
      · rw [i32_band_15 _ (by omega), hsum]
    refine ⟨hu, l, Pion.I32.band (Pion.I32.add hu (Pion.I32.mul hint_bit dir)) 15#i32,
      rfl, hl_eq, rfl, ?_, ?_, ?_⟩
    · rw [hband, hdir]
    · rw [hband]; omega
    · rw [hband]; omega
  constructor
  · intro value hint_bit hv0 hv1 hhb
    obtain ⟨_, _, res, _, _, hres, _, hr0, hr15⟩ := huse_spec value hint_bit hv0 hv1 hhb
    exact ⟨res, hres, hr0, hr15⟩
  · intro r ct0 hr0 hr1 hct0 hct1 hsmall
    have hsum : (Pion.I32.add r ct0).val = r.val + ct0.val :=
      i32_add_exact r ct0 (by omega) (by omega)
    obtain ⟨r', hr'_eq, hr'0, hr'1, hr'mod⟩ :=
      reduce_once_spec (Pion.I32.add r ct0) (by omega) (by omega)
    obtain ⟨hu, h_orig, l, hhu_eq, hh_orig_eq, hl_eq, hhu0, hhu16, hh0, hh15, hl_lo, hl_hi, hdecomp, _, hl_tight, hrel_r⟩ :=
      decompose_exact_strong r hr0 hr1
    obtain ⟨hu', h_other, l', hhu'_eq, hh_other_eq, hl'_eq, hhu'0, hhu'16, hh'0, hh'15, hl'_lo, hl'_hi, hdecomp', _, _, hrel_r'⟩ :=
      decompose_exact_strong r' hr'0 hr'1
    have hmk : ∃ hb, make_hint_bit r ct0 = ok hb ∧
        hb.val = (if h_orig.val = h_other.val then 0 else 1) := by
      unfold make_hint_bit
      have h4 : (0 : Int) ≤ (4#i32 : Std.I32).val ∧ (4#i32 : Std.I32).val < 32 := by simp
      have h4n : (4#i32 : Std.I32).val.toNat = 4 := by simp
      have h15v : (15#i32 : Std.I32).val = 15 := by simp
      simp only [hhu_eq, hr'_eq, hh_other_eq, Pion.I32.shr_if, h4, and_self, ite_true, bind_ok, h4n]
      have hband_eq : Pion.I32.band hu 15#i32 = h_orig := by
        unfold high_bits at hh_orig_eq
        simp only [hhu_eq, bind_ok, ok.injEq] at hh_orig_eq
        exact hh_orig_eq
      rw [hband_eq]
      set delta := Pion.I32.bxor h_orig h_other
      have hdelta_rng : 0 ≤ delta.val ∧ delta.val ≤ 15 ∧ (delta.val = 0 ↔ h_orig.val = h_other.val) := by
        have hbv : ∀ a b : Std.I32, 0 ≤ a.val → a.val ≤ 15 → 0 ≤ b.val → b.val ≤ 15 →
            0 ≤ (Pion.I32.bxor a b).val ∧ (Pion.I32.bxor a b).val ≤ 15 ∧
            ((Pion.I32.bxor a b).val = 0 ↔ a.val = b.val) := by
          intro a b ha0 ha15 hb0 hb15
          have ha_msb : a.bv.msb = false := by
            have hlt := bv_msb_iff_toInt_neg a.bv
            cases h : a.bv.msb
            · rfl
            · exfalso; have : a.val < 0 := hlt.mp h; omega
          have hb_msb : b.bv.msb = false := by
            have hlt := bv_msb_iff_toInt_neg b.bv
            cases h : b.bv.msb
            · rfl
            · exfalso; have : b.val < 0 := hlt.mp h; omega
          have ha_nat : a.val = (a.bv.toNat : Int) := by
            change a.bv.toInt = _; rw [BitVec.toInt_eq_msb_cond, ha_msb]; simp
          have hb_nat : b.val = (b.bv.toNat : Int) := by
            change b.bv.toInt = _; rw [BitVec.toInt_eq_msb_cond, hb_msb]; simp
          have hxor_lt : (a.bv ^^^ b.bv).toNat < 16 := by
            rw [BitVec.toNat_xor]
            exact Nat.xor_lt_two_pow (n := 4) (by omega) (by omega)
          have hxor_val : (Pion.I32.bxor a b).val = ((a.bv ^^^ b.bv).toNat : Int) := by
            change (a.bv ^^^ b.bv).toInt = _
            rw [BitVec.toInt_eq_toNat_cond, ite_eq_left (by omega)]
          refine ⟨by omega, by omega, ?_⟩
          rw [hxor_val, ha_nat, hb_nat]
          constructor
          · intro hz
            have h0 : a.bv ^^^ b.bv = 0#32 := by
              apply BitVec.eq_of_toNat_eq
              rw [BitVec.toNat_ofNat]
              exact_mod_cast hz
            have hab : a.bv = b.bv := BitVec.xor_eq_zero_iff.mp h0
            rw [hab]
          · intro heq
            have hab : a.bv = b.bv := BitVec.eq_of_toNat_eq (by omega)
            rw [hab, BitVec.xor_self]; rfl
        exact hbv h_orig h_other hh0 hh15 hh'0 hh'15
      have hadd15 : (Pion.I32.add delta 15#i32).val = delta.val + 15 := by
        rw [i32_add_exact delta 15#i32 (by omega) (by omega), h15v]
      have hsh4 : (⟨(Pion.I32.add delta 15#i32).bv.sshiftRight 4⟩ : Std.I32).val =
          (delta.val + 15) / 16 := by
        have hpow4 : (2 ^ 4 : Int) = 16 := by norm_num
        have h := i32_sshift_nonneg (Pion.I32.add delta 15#i32) 4 (by omega) (by omega)
        rw [hadd15, hpow4] at h
        exact h
      refine ⟨_, rfl, ?_⟩
      rw [hsh4]
      split <;> omega
    obtain ⟨hb, hhb_eq, hhb_val⟩ := hmk
    have hhb01 : hb.val = 0 ∨ hb.val = 1 := by split at hhb_val <;> omega
    obtain ⟨hu'', l'', h_rec, hhu''_eq, hl''_eq, huse_eq, hrec_val, hrec0, hrec15⟩ :=
      huse_spec r' hb hr'0 hr'1 hhb01
    have hhu_same : hu'' = hu' := by rw [hhu'_eq, ok.injEq] at hhu''_eq; exact hhu''_eq.symm
    subst hu''
    have hl_same : l'' = l' := by rw [hl'_eq, ok.injEq] at hl''_eq; exact hl''_eq.symm
    subst l''
    refine ⟨r', hb, h_orig, h_rec, hr'_eq, hhb_eq, hh_orig_eq, huse_eq, hhb01, hrec0, hrec15, ?_⟩
    apply IScalar.eq_of_val_eq
    rw [hrec_val]
    have hhu'_mod : h_other.val = hu'.val % 16 := by
      unfold high_bits at hh_other_eq
      simp only [hhu'_eq, bind_ok, ok.injEq] at hh_other_eq
      rw [← hh_other_eq, i32_band_15 hu' hhu'0]
    by_cases hsame : h_orig.val = h_other.val
    · have hhb0 : hb.val = 0 := by rw [hhb_val, ite_eq_left hsame]
      rw [hhb0]
      exact hu_same_mod16 hu'.val h_orig.val h_other.val _ hhu'_mod hsame
    · have hhb1 : hb.val = 1 := by rw [hhb_val, ite_eq_right hsame]
      rw [hhb1]
      have hr'_cases : r'.val = r.val + ct0.val ∨ r'.val = r.val + ct0.val - 8380417 := by
        rw [hsum] at hr'mod
        by_cases hlt : r.val + ct0.val < 8380417
        · left; rw [hr'mod, Int.emod_eq_of_lt (by omega) hlt]
        · right
          have hsub : (r.val + ct0.val) % 8380417 = (r.val + ct0.val - 8380417) % 8380417 := by
            rw [Int.sub_emod_right]
          rw [hr'mod, hsub, Int.emod_eq_of_lt (by omega) (by omega)]
      have hhu'_cases : (hu'.val = 16 ∧ h_other.val = 0) ∨ (hu'.val ≤ 15 ∧ h_other.val = hu'.val) :=
        hu_cases_16 hu'.val h_other.val hhu'0 hhu'16 hhu'_mod
      clear hdecomp hdecomp' hr'mod hhu'_mod
      have hdiff_mod : ∃ d : Int, (d = -1 ∨ d = 0 ∨ d = 1) ∧
          523776 * (h_other.val - h_orig.val) + (l'.val - l.val) =
          ct0.val + d * 8380417 := by
        rcases hrel_r with h1 | h1 <;> rcases hrel_r' with h2 | h2 <;> rcases hr'_cases with h3 | h3
        · exact ⟨0, Or.inr (Or.inl rfl), by linarith⟩
        · exact ⟨-1, Or.inl rfl, by linarith⟩
        · exact ⟨-1, Or.inl rfl, by linarith⟩
        · exfalso; linarith
        · exact ⟨1, Or.inr (Or.inr rfl), by linarith⟩
        · exact ⟨0, Or.inr (Or.inl rfl), by linarith⟩
        · exact ⟨0, Or.inr (Or.inl rfl), by linarith⟩
        · exact ⟨-1, Or.inl rfl, by linarith⟩
      obtain ⟨d, hd, hdeq⟩ := hdiff_mod
      -- Rewrite in terms of centered perturbation `z ∈ [-261888, 261888]` and integer `k ∈ {-1, 0, 1}`
      -- so `523776 * (h_other - h_orig - 16 * k) = z - l' + l + k`.
      have hcentered : ∃ z k : Int, -261888 ≤ z ∧ z ≤ 261888 ∧
          (k = -1 ∨ k = 0 ∨ k = 1) ∧
          523776 * (h_other.val - h_orig.val - 16 * k) = z - l'.val + l.val + k := by
        rcases hsmall with hsm | hsm
        · refine ⟨ct0.val, d, by linarith, hsm, hd, by linarith⟩
        · rcases hd with rfl | rfl | rfl
          · refine ⟨ct0.val - 8380417, 0, by linarith, by linarith, Or.inr (Or.inl rfl), by linarith⟩
          · refine ⟨ct0.val - 8380417, 1, by linarith, by linarith, Or.inr (Or.inr rfl), by linarith⟩
          · exfalso; linarith
      obtain ⟨z, k, hz_lo, hz_hi, hk, hkeq⟩ := hcentered
      by_cases hl'pos : 0 < l'.val
      · rw [ite_eq_left hl'pos]
        have hdelta : h_other.val - h_orig.val = -1 ∨ h_other.val - h_orig.val = 15 := by
          rcases hk with rfl | rfl | rfl
          · exfalso
            have : h_other.val - h_orig.val + 16 ≥ 1 := by omega
            linarith
          · left
            by_contra hne
            have : h_other.val - h_orig.val ≤ -2 ∨ h_other.val - h_orig.val ≥ 1 := by omega
            rcases this with hle | hge <;> linarith
          · right
            by_contra hne
            have : h_other.val - h_orig.val ≤ 14 := by omega
            linarith
        exact use_hint_mod16_pos hu'.val h_orig.val h_other.val hh0 hh15 hhu'_cases hdelta
      · rw [ite_eq_right hl'pos]
        have hdelta : h_other.val - h_orig.val = 1 ∨ h_other.val - h_orig.val = -15 := by
          by_cases hlmin : l.val = -261888
          · obtain ⟨hho0, _⟩ := hl_tight hlmin
            rcases hk with rfl | rfl | rfl
            · exfalso; omega
            · left
              by_contra hne
              have : h_other.val - h_orig.val ≥ 2 := by omega
              linarith
            · exfalso
              have : h_other.val - h_orig.val - 16 ≤ -1 := by omega
              linarith
          · have hl_gt : -261887 ≤ l.val := by omega
            rcases hk with rfl | rfl | rfl
            · right
              by_contra hne
              have : h_other.val - h_orig.val ≥ -14 := by omega
              linarith
            · left
              by_contra hne
              have : h_other.val - h_orig.val ≤ -1 ∨ h_other.val - h_orig.val ≥ 2 := by omega
              rcases this with hle | hge <;> linarith
            · exfalso
              have : h_other.val - h_orig.val - 16 ≤ -1 := by omega
              linarith
        exact use_hint_mod16_neg hu'.val h_orig.val h_other.val hh0 hh15 hhu'_cases hdelta

/-- `norm_violation` is overflow-free on all bounded inputs (`|x| ≤ 2^30`,
`1 ≤ bound ≤ 2^30`) and returns `0` iff `|x| < bound` (and `-1` otherwise). -/
theorem norm_violation_strict (x bound : Std.I32)
    (hxlo : -1073741824 ≤ x.val) (hxhi : x.val ≤ 1073741824)
    (hblo : 1 ≤ bound.val) (hbhi : bound.val ≤ 1073741824) :
    ∃ v, norm_violation x bound = ok v ∧
      (v.val = 0 ∨ v.val = -1) ∧
      (v.val = 0 ↔ |x.val| < bound.val) := by
  unfold norm_violation
  have h31 : (0 : Int) ≤ (31#i32 : Std.I32).val ∧ (31#i32 : Std.I32).val < 32 := by simp
  have h31n : (31#i32 : Std.I32).val.toNat = 31 := by simp
  have h1v : (1#i32 : Std.I32).val = 1 := by simp
  simp only [Pion.I32.shr_if, h31, and_self, ite_true, bind_ok, h31n]
  set sign : Std.I32 := ⟨x.bv.sshiftRight 31⟩
  have hlt : x.bv.msb = true ↔ x.val < 0 := bv_msb_iff_toInt_neg x.bv
  have hmag : (Pion.I32.sub (Pion.I32.bxor x sign) sign).val = |x.val| := by
    by_cases hx : x.val < 0
    · have hmsb : x.bv.msb = true := hlt.mpr hx
      have hsign : sign.bv = BitVec.allOnes 32 := bv32_sshift31_of_msb_true x.bv hmsb
      have hbxor : (Pion.I32.bxor x sign).bv = ~~~x.bv := by
        change x.bv ^^^ sign.bv = ~~~x.bv
        rw [hsign, BitVec.xor_allOnes]
      have hsub_bv : (Pion.I32.sub (Pion.I32.bxor x sign) sign).bv = -x.bv := by
        change (Pion.I32.bxor x sign).bv - sign.bv = -x.bv
        rw [hbxor, hsign]
        have h1 : BitVec.allOnes 32 = (-1#32 : BitVec 32) := by apply BitVec.eq_of_toNat_eq; rw [BitVec.toNat_allOnes, BitVec.toNat_neg]; simp
        rw [h1, BitVec.sub_eq_add_neg, BitVec.neg_neg, ← BitVec.neg_eq_not_add]
      have hval_neg : (Pion.I32.sub (Pion.I32.bxor x sign) sign).val = -x.val := by
        change (Pion.I32.sub (Pion.I32.bxor x sign) sign).bv.toInt = -x.bv.toInt
        rw [hsub_bv, BitVec.toInt_neg_of_ne_intMin]
        intro hmin
        have : x.val = -2147483648 := by
          change x.bv.toInt = -2147483648; rw [hmin, BitVec.toInt_eq_toNat_cond, BitVec.toNat_intMin]; norm_num
        omega
      rw [hval_neg, abs_of_neg hx]
    · have hmsb : x.bv.msb = false := by
        cases h : x.bv.msb
        · rfl
        · exact absurd (hlt.mp h) hx
      have hsign : sign.bv = 0#32 := bv32_sshift31_of_msb_false x.bv hmsb
      have hsub_bv : (Pion.I32.sub (Pion.I32.bxor x sign) sign).bv = x.bv := by
        change (x.bv ^^^ sign.bv) - sign.bv = x.bv
        rw [hsign, BitVec.xor_zero, BitVec.sub_zero]
      have hval_pos : (Pion.I32.sub (Pion.I32.bxor x sign) sign).val = x.val := by
        change (Pion.I32.sub (Pion.I32.bxor x sign) sign).bv.toInt = x.bv.toInt
        rw [hsub_bv]
      rw [hval_pos, abs_of_nonneg (by omega)]
  set diff := Pion.I32.sub (Pion.I32.sub bound 1#i32) (Pion.I32.sub (Pion.I32.bxor x sign) sign)
  have hdiff : diff.val = bound.val - 1 - |x.val| := by
    have hs1 : (Pion.I32.sub bound 1#i32).val = bound.val - 1 := by
      rw [i32_sub_exact bound 1#i32 (by omega) (by omega), h1v]
    have habs : 0 ≤ |x.val| ∧ |x.val| ≤ 1073741824 := by
      constructor
      · exact abs_nonneg _
      · exact abs_le.mpr ⟨by omega, by omega⟩
    rw [i32_sub_exact _ _ (by omega) (by omega), hs1, hmag]
  set v : Std.I32 := ⟨diff.bv.sshiftRight 31⟩
  have hv_lt : diff.bv.msb = true ↔ diff.val < 0 := bv_msb_iff_toInt_neg diff.bv
  have hv_val : v.val = if diff.val < 0 then -1 else 0 := by
    by_cases hd : diff.val < 0
    · rw [ite_eq_left hd]
      have hmsb : diff.bv.msb = true := hv_lt.mpr hd
      have hsh : v.bv = BitVec.allOnes 32 := bv32_sshift31_of_msb_true diff.bv hmsb
      change v.bv.toInt = -1; rw [hsh, BitVec.toInt_eq_toNat_cond, BitVec.toNat_allOnes]; norm_num
    · rw [ite_eq_right hd]
      have hmsb : diff.bv.msb = false := by
        cases h : diff.bv.msb
        · rfl
        · exact absurd (hv_lt.mp h) hd
      have hsh : v.bv = 0#32 := bv32_sshift31_of_msb_false diff.bv hmsb
      change v.bv.toInt = 0; rw [hsh]; simp
  refine ⟨v, rfl, ?_, ?_⟩
  · split at hv_val <;> omega
  · split at hv_val <;> omega

end Mldsa65Proofs
