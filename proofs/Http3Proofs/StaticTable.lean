import Http3Proofs.Common

open Aeneas Aeneas.Std Result Pion http3

namespace Http3Proofs

/-! RFC 9204 Appendix A static table bounds and production lookup correspondence. -/

/-- The production static table evaluates without failure and contains exact RFC 9204 length 99. -/
theorem qpack_static_table_length :
    ∃ tbl, qpack_static_table = ok tbl ∧ tbl.val.length = 99 := by
  refine ⟨⟨_⟩, rfl, ?_⟩
  decide

/-- Production `static_index_valid` and `qpack_static_lookup` bound the real `qpack_static_table`
length (99 entries) and guarantee `qpack_static_lookup` returns `some entry` matching `tbl.val[idx]`
iff `static_index_valid` returns `ok true`, and `none` iff `static_index_valid` returns `ok false`. -/
theorem static_index_valid (tbl : Pion.ImmArray StaticEntry)
    (htbl : qpack_static_table = ok tbl) (idx : Std.I32) :
    tbl.val.length = 99 ∧
    (http3.static_index_valid tbl idx = ok true ↔ (0 ≤ idx.val ∧ idx.val < (tbl.val.length : Int))) ∧
    (∀ b, http3.static_index_valid tbl idx = ok b →
      (b = true → ∃ entry, qpack_static_lookup tbl idx = ok (some entry) ∧
        tbl.val[idx.val.toNat]? = some entry) ∧
      (b = false → qpack_static_lookup tbl idx = ok none)) := by
  obtain ⟨tbl0, htbl0, hlen0⟩ := qpack_static_table_length
  have h_eq : tbl = tbl0 := by
    rw [htbl0] at htbl
    simp only [ok.injEq] at htbl
    exact htbl.symm
  subst h_eq
  have hlen_ok : Pion.ImmArray.length tbl = ok 99#i32 := by
    unfold Pion.ImmArray.length Pion.lengthOf
    rw [hlen0]
    simp only [Nat.reduceLeDiff, ↓reduceDIte, ok.injEq]
    rfl
  refine ⟨hlen0, ?_, ?_⟩
  · constructor
    · intro h
      unfold http3.static_index_valid at h
      split at h
      · rw [hlen_ok] at h
        simp only [bind_ok, ok.injEq, decide_eq_true_eq] at h
        have h99 : (99#i32 : Std.I32).val = 99 := by rfl
        have h0 : (0#i32 : Std.I32).val = 0 := by rfl
        rename_i hge
        change (0#i32 : Std.I32).val ≤ idx.val at hge
        change idx.val < (99#i32 : Std.I32).val at h
        omega
      · simp at h
    · intro ⟨h0, hlt⟩
      unfold http3.static_index_valid
      have hge : idx ≥ 0#i32 := h0
      simp only [hge, ↓reduceIte, hlen_ok]
      simp only [bind_ok, ok.injEq, decide_eq_true_eq]
      have h99 : (99#i32 : Std.I32).val = 99 := by rfl
      change idx.val < (99#i32 : Std.I32).val
      omega
  · intro b hb
    unfold qpack_static_lookup
    rw [hb]
    simp only [bind_ok]
    constructor
    · intro hb_true
      subst hb_true
      have hbounds : 0 ≤ idx.val ∧ idx.val < (tbl.val.length : Int) := by
        unfold http3.static_index_valid at hb
        split at hb
        · rw [hlen_ok] at hb
          simp only [bind_ok, ok.injEq, decide_eq_true_eq] at hb
          have h99 : (99#i32 : Std.I32).val = 99 := by rfl
          have h0' : (0#i32 : Std.I32).val = 0 := by rfl
          rename_i hge
          change (0#i32 : Std.I32).val ≤ idx.val at hge
          change idx.val < (99#i32 : Std.I32).val at hb
          omega
        · simp at hb
      have h_inb : Pion.inBounds idx tbl.val.length := by
        simp only [Pion.inBounds, hlen0]
        omega
      have hget : Pion.ImmArray.get tbl idx = ok (tbl.val.get ⟨idx.val.toNat, by simp at h_inb; omega⟩) := by
        unfold Pion.ImmArray.get Pion.listGet
        simp [hbounds]
      refine ⟨tbl.val.get ⟨idx.val.toNat, by simp at h_inb; omega⟩, ?_, ?_⟩
      · simp only [↓reduceIte, hget, bind_ok]
      · simp [List.getElem?_eq_getElem (by omega : idx.val.toNat < tbl.val.length)]
    · intro hb_false
      subst hb_false
      simp

end Http3Proofs
