import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9000 §16 variable-length integers. -/

/-- The encoder chooses exactly the RFC 9000 §16 width: 1, 2, 4 or 8 bytes. -/
theorem varint_len_spec (v : U64) :
    varint_len v = ok (if v.val < 64 then .Ok 1#i32 else if v.val < 16384 then .Ok 2#i32
      else if v.val < 1073741824 then .Ok 4#i32 else if v.val ≤ 4611686018427387903 then .Ok 8#i32
      else .Err .VarintOverflow) := by
  rfl

/-- Minimality: the chosen width `n` holds `v` in its `8n - 2` value bits, and the next
smaller width (`n / 2` bytes) cannot. -/
theorem varint_len_minimal (v : U64) (n : I32) (h : varint_len v = ok (.Ok n)) :
    (n.val = 1 ∨ n.val = 2 ∨ n.val = 4 ∨ n.val = 8) ∧
    v.val < 2 ^ (8 * n.val.toNat - 2) ∧ (1 < n.val → 2 ^ (4 * n.val.toNat - 2) ≤ v.val) := by
  rw [varint_len_spec] at h
  simp only [ok.injEq] at h
  split at h
  · simp only [Pion.Res.Ok.injEq] at h; subst h
    refine ⟨by decide, ?_, fun h => absurd h (by decide)⟩
    have : (1#i32 : I32).val.toNat = 1 := by rfl
    rw [this]; omega
  · split at h
    · simp only [Pion.Res.Ok.injEq] at h; subst h
      have : (2#i32 : I32).val.toNat = 2 := by rfl
      refine ⟨by decide, ?_, ?_⟩ <;> rw [this] <;> omega
    · split at h
      · simp only [Pion.Res.Ok.injEq] at h; subst h
        have : (4#i32 : I32).val.toNat = 4 := by rfl
        refine ⟨by decide, ?_, ?_⟩ <;> rw [this] <;> omega
      · split at h
        · simp only [Pion.Res.Ok.injEq] at h; subst h
          have : (8#i32 : I32).val.toNat = 8 := by rfl
          refine ⟨by decide, ?_, ?_⟩ <;> rw [this] <;> omega
        · simp at h

/-- Values of `2^62` and above are rejected, and only those. -/
theorem varint_len_overflow (v : U64) :
    varint_len v = ok (.Err .VarintOverflow) ↔ 4611686018427387904 ≤ v.val := by
  rw [varint_len_spec]
  constructor
  · intro h
    simp only [ok.injEq] at h
    split at h
    · simp at h
    · split at h
      · simp at h
      · split at h
        · simp at h
        · split at h
          · simp at h
          · omega
  · intro h
    rw [ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega)]

end QuicProofs
