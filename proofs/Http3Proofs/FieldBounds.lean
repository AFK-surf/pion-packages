import Http3Proofs.Common

open Aeneas Aeneas.Std Result Pion http3

namespace Http3Proofs

/-! RFC 9114 §4.2.2 / RFC 9204 §4.1.2 QPACK field section size and field count accounting. -/

/-- Whenever `field_section_add_size` succeeds with `(new_size, new_count)`:
all inputs are non-negative, no `I32` arithmetic wraps or overflows,
`new_size = cur_size + name_len + val_len + 32 ≤ max_size`,
and `new_count = cur_count + 1 ≤ max_count`. -/
theorem field_section_bounds (cur_size name_len val_len max_size cur_count max_count : Std.I32)
    (new_size new_count : Std.I32)
    (h : field_section_add_size cur_size name_len val_len max_size cur_count max_count =
        ok (.Ok (new_size, new_count))) :
    0 ≤ cur_size.val ∧ 0 ≤ name_len.val ∧ 0 ≤ val_len.val ∧
    0 ≤ max_size.val ∧ 0 ≤ cur_count.val ∧ 0 ≤ max_count.val ∧
    cur_count.val < max_count.val ∧
    new_size.val = cur_size.val + name_len.val + val_len.val + 32 ∧
    new_size.val ≤ max_size.val ∧
    new_count.val = cur_count.val + 1 ∧
    new_count.val ≤ max_count.val := by
  have hb_cur := i32_bounds cur_size
  have hb_nl := i32_bounds name_len
  have hb_vl := i32_bounds val_len
  have hb_ms := i32_bounds max_size
  have hb_cc := i32_bounds cur_count
  have hb_mc := i32_bounds max_count
  unfold field_section_add_size at h
  simp only [] at h
  split at h
  · simp at h
  · rename_i h_nonneg
    have hnn : 0 ≤ cur_size.val ∧ 0 ≤ name_len.val ∧ 0 ≤ val_len.val ∧
        0 ≤ max_size.val ∧ 0 ≤ cur_count.val ∧ 0 ≤ max_count.val := by
      simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at h_nonneg
      rcases h_nonneg with ⟨⟨⟨⟨⟨h1, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩
      exact ⟨h1, h2, h3, h4, h5, h6⟩
    split at h
    · simp at h
    · rename_i h_cnt
      have hlt_cnt : cur_count.val < max_count.val := by
        have : ¬ (max_count.val ≤ cur_count.val) := h_cnt
        omega
      split at h
      · simp at h
      · rename_i h_ovf
        simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at h_ovf
        have h_nle := h_ovf.1
        have h_vle := h_ovf.2
        have hc1 : (Pion.I32.sub 2147483647#i32 32#i32).val = 2147483615 := by decide
        change name_len.val ≤ (Pion.I32.sub 2147483647#i32 32#i32).val at h_nle
        rw [hc1] at h_nle
        have hc2 : (Pion.I32.sub (Pion.I32.sub 2147483647#i32 32#i32) name_len).val =
            2147483615 - name_len.val := by
          rw [i32_sub_val_of_bounds (Pion.I32.sub 2147483647#i32 32#i32) name_len
              (by rw [hc1]; omega) (by rw [hc1]; omega), hc1]
        change val_len.val ≤ (Pion.I32.sub (Pion.I32.sub 2147483647#i32 32#i32) name_len).val at h_vle
        rw [hc2] at h_vle
        have h_nlvl : (Pion.I32.add name_len val_len).val = name_len.val + val_len.val :=
          i32_add_val_of_bounds name_len val_len (by omega) (by omega)
        have h_entry : (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32).val =
            name_len.val + val_len.val + 32 := by
          have h32 : (32#i32 : Std.I32).val = 32 := by rfl
          rw [i32_add_val_of_bounds (Pion.I32.add name_len val_len) 32#i32 (by omega) (by omega), h_nlvl, h32]
        have h_sub_ms : (Pion.I32.sub max_size (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32)).val =
            max_size.val - (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32).val :=
          i32_sub_val_of_bounds max_size (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32)
            (by omega) (by omega)
        split at h
        · simp at h
        · rename_i h_sz
          have h_le_sz : cur_size.val ≤ max_size.val - (name_len.val + val_len.val + 32) := by
            have h' : ¬ ((Pion.I32.sub max_size (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32)).val < cur_size.val) := h_sz
            rw [h_sub_ms, h_entry] at h'
            omega
          simp only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq] at h
          rcases h with ⟨h_ns, h_nc⟩
          have h_ns_val : new_size.val = cur_size.val + (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32).val := by
            rw [← h_ns]
            exact i32_add_val_of_bounds cur_size (Pion.I32.add (Pion.I32.add name_len val_len) 32#i32)
              (by omega) (by omega)
          have h_nc_val : new_count.val = cur_count.val + 1 := by
            rw [← h_nc]
            have h1 : (1#i32 : Std.I32).val = 1 := by rfl
            rw [i32_add_val_of_bounds cur_count 1#i32 (by omega) (by omega), h1]
          omega

end Http3Proofs
