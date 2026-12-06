import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9001 §5.4 header protection and RFC 9000 §17.2 / §17.3.1 reserved bits. -/

theorem and12_iff : ∀ x < 256, (x &&& 12 = 0 ↔ x / 4 % 4 = 0) := by decide +kernel
theorem and24_iff : ∀ x < 256, (x &&& 24 = 0 ↔ x / 8 % 4 = 0) := by decide +kernel

theorem band_eq_zero (b m : I32) : (Pion.I32.band b m == 0#i32) = true ↔ (b.bv &&& m.bv).toNat = 0 := by
  rw [beq_iff_eq, I32.eq_equiv_bv_eq]
  show (b.bv &&& m.bv) = (0#i32 : I32).bv ↔ _
  constructor
  · intro h; rw [h]; rfl
  · intro h; apply BitVec.eq_of_toNat_eq; rw [h]; rfl

/-- Long headers: the two reserved bits (`0x0c`) of the unprotected first byte must be zero. -/
theorem reserved_bits_long (b : I32) (h0 : 0 ≤ b.val) (h1 : b.val < 256) :
    reserved_bits_valid true b = ok true ↔ b.val / 4 % 4 = 0 := by
  have hb := i32_toNat_of_nonneg b h0
  have key := and12_iff b.bv.toNat (by omega)
  have h12 : (12#i32 : I32).bv.toNat = 12 := rfl
  have e : reserved_bits_valid true b = ok (Pion.I32.band b 12#i32 == 0#i32) := rfl
  rw [e, ok.injEq, band_eq_zero, BitVec.toNat_and, h12, key]
  omega

/-- Short headers: the two reserved bits (`0x18`) of the unprotected first byte must be zero. -/
theorem reserved_bits_short (b : I32) (h0 : 0 ≤ b.val) (h1 : b.val < 256) :
    reserved_bits_valid false b = ok true ↔ b.val / 8 % 4 = 0 := by
  have hb := i32_toNat_of_nonneg b h0
  have key := and24_iff b.bv.toNat (by omega)
  have h24 : (24#i32 : I32).bv.toNat = 24 := rfl
  have e : reserved_bits_valid false b = ok (Pion.I32.band b 24#i32 == 0#i32) := rfl
  rw [e, ok.injEq, band_eq_zero, BitVec.toNat_and, h24, key]
  omega

/-- RFC 9001 §5.4: removing header protection never fails, reads or writes out of bounds for
any received packet, mask and packet-number offset; it preserves the packet length, and on
success the decoded packet-number length is 1 to 4 bytes lying inside the packet. -/
theorem remove_hp_mask_safe (is_long : Bool) (mask packet : Pion.Bytes) (off : I32)
    (hm : mask.val.length ≤ 2147483647) (hp : packet.val.length ≤ 2147483647) :
    Spec (remove_hp_mask is_long mask packet off) (fun r : Pion.Res (I32 × I32) QuicError × Pion.Bytes =>
      r.2.val.length = packet.val.length ∧
      ∀ first n, r.1 = .Ok (first, n) →
        5 ≤ mask.val.length ∧ 1 ≤ off.val ∧ 1 ≤ n.val ∧ n.val ≤ 4 ∧
        off.val + n.val ≤ packet.val.length) := by
  have five : (5#i32 : I32).val = 5 := by rfl
  have onev : (1#i32 : I32).val = 1 := by rfl
  have zero : (0#i32 : I32).val = 0 := by rfl
  have offlo := i32_min off
  have offhi := i32_max off
  unfold remove_hp_mask
  refine spec_bind (bytes_length_spec mask hm) (fun ml hml => ?_)
  refine spec_bind (q := fun r : Pion.Res (I32 × I32) QuicError × Pion.Bytes => r.2.val.length = packet.val.length ∧ ∀ first n, r.1 = .Ok (first, n) →
        5 ≤ mask.val.length ∧ 1 ≤ off.val ∧ 1 ≤ n.val ∧ n.val ≤ 4 ∧
        off.val + n.val ≤ packet.val.length)
    (p := fun c => c = false → 5 ≤ ml.val ∧ 1 ≤ off.val ∧ off.val < packet.val.length) ?_ ?_
  · split
    · exact spec_ok (fun h => by simp at h)
    · rename_i c
      simp only [Bool.or_eq_true, decide_eq_true_eq, not_or] at c
      obtain ⟨c1, c2⟩ := c
      change ¬ ml.val < 5 at c1
      change ¬ off.val < 1 at c2
      refine spec_bind (bytes_length_spec packet hp) (fun pl hpl => spec_ok ?_)
      intro hc
      simp only [decide_eq_false_iff_not] at hc
      change ¬ pl.val ≤ off.val at hc
      refine ⟨by omega, by omega, by omega⟩
  · intro c hc
    cases c with
    | true => exact spec_ok ⟨rfl, fun _ _ h => by simp at h⟩
    | false =>
      obtain ⟨m5, o1, olt⟩ := hc rfl
      simp only [Bool.false_eq_true, ite_false]
      refine spec_bind (bytes_get_spec packet 0#i32 (by rw [zero]) (by rw [zero]; omega)) (fun b0 _ => ?_)
      refine spec_bind (bytes_get_spec mask 0#i32 (by rw [zero]) (by rw [zero]; omega)) (fun m0 _ => ?_)
      refine spec_bind (bytes_set_spec packet 0#i32 _ (by rw [zero]) (by rw [zero]; omega)) (fun p1 hp1 => ?_)
      have hlen1 : p1.val.length = packet.val.length := by rw [hp1, List.length_set]
      generalize hfirst : Pion.I32.bxor (Pion.I32.band (Pion.U8.to_int b0) 255#i32)
        (Pion.I32.band (Pion.I32.band (Pion.U8.to_int m0) 255#i32) (if is_long = true then 15#i32 else 31#i32)) = first
      have h3 := i32_band_small first 3#i32 (by decide)
      have h3' : (3#i32 : I32).bv.toNat = 3 := rfl
      rw [h3'] at h3
      have hn := i32_add (Pion.I32.band first 3#i32) 1#i32 (by rw [onev]; omega) (by rw [onev]; omega)
      rw [onev] at hn
      generalize Pion.I32.add (Pion.I32.band first 3#i32) 1#i32 = n at hn ⊢
      refine spec_bind (bytes_length_spec p1 (by omega)) (fun l1 hl1 => ?_)
      have hsub := i32_sub l1 off (by omega) (by omega)
      split
      · exact spec_ok ⟨hlen1, fun _ _ h => by simp at h⟩
      · rename_i hfit
        change ¬ (Pion.I32.sub l1 off).val < n.val at hfit
        rw [hsub, hl1, hlen1] at hfit
        refine spec_bind (spec_loop _
          (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ n.val ∧ s.2.val.length = packet.val.length)
          (fun s => (n.val - s.1.val).toNat)
          (fun s : I32 × Pion.Bytes => s.2.val.length = packet.val.length)
          ?_ (0#i32, p1) ⟨by dsimp only; rw [zero], by dsimp only; omega, by dsimp only; exact hlen1⟩)
          (fun r hr => spec_ok ⟨hr, fun first' n' h => ?_⟩)
        · rintro ⟨i, pk⟩ ⟨i0, i1, ilen⟩
          dsimp only at i0 i1 ilen ⊢
          unfold remove_hp_mask_loop0.body
          split
          · rename_i hi
            change i.val < n.val at hi
            have ha := i32_add off i (by omega) (by omega)
            have hb := i32_add 1#i32 i (by rw [onev]; omega) (by rw [onev]; omega)
            rw [onev] at hb
            refine spec_bind (bytes_get_spec pk _ (by omega) (by rw [ha, ilen]; omega)) (fun x _ => ?_)
            refine spec_bind (bytes_get_spec mask _ (by omega) (by rw [hb]; omega)) (fun y _ => ?_)
            refine spec_bind (bytes_set_spec pk _ _ (by omega) (by rw [ha, ilen]; omega)) (fun pk' hpk' => ?_)
            have hs := succ_i32 i i0 (by omega)
            refine spec_ok ?_
            dsimp only
            exact ⟨⟨by omega, by omega, by rw [hpk', List.length_set]; exact ilen⟩, by omega⟩
          · exact spec_ok ilen
        · simp only [Pion.Res.Ok.injEq, Prod.mk.injEq] at h
          obtain ⟨-, rfl⟩ := h
          exact ⟨by omega, o1, by omega, by omega, by omega⟩

end QuicProofs
