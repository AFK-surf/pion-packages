import Models.Mldsa65

open Aeneas Aeneas.Std Result Pion mldsa65

namespace Mldsa65Proofs

/-- FIPS 204 ML-DSA-65 public key, secret key and signature byte layouts are
exact (1952 / 4032 / 3309 bytes), contiguous, and non-overlapping. -/
theorem layout_65_bounds :
    ∃ pk sk sig,
      mldsa65_pk_layout = ok pk ∧
      mldsa65_sk_layout = ok sk ∧
      mldsa65_sig_layout = ok sig ∧
      pk.rho_len.val = 32 ∧ pk.t1_off.val = pk.rho_len.val ∧
      pk.t1_len.val = 1920 ∧ pk.t1_off.val + pk.t1_len.val = pk.total_len.val ∧
      pk.total_len.val = 1952 ∧
      sk.rho_len.val = 32 ∧ sk.key_off.val = sk.rho_len.val ∧
      sk.tr_off.val = sk.key_off.val + 32 ∧ sk.s1_off.val = sk.tr_off.val + 64 ∧
      sk.s2_off.val = sk.s1_off.val + 640 ∧ sk.t0_off.val = sk.s2_off.val + 768 ∧
      sk.total_len.val = sk.t0_off.val + 2496 ∧ sk.total_len.val = 4032 ∧
      sig.c_tilde_len.val = 48 ∧ sig.z_off.val = sig.c_tilde_len.val ∧
      sig.z_len.val = 3200 ∧ sig.hint_off.val = sig.z_off.val + sig.z_len.val ∧
      sig.hint_len.val = 61 ∧ sig.hint_off.val + sig.hint_len.val = sig.total_len.val ∧
      sig.total_len.val = 3309 := by
  refine ⟨⟨32#i32, 32#i32, 1920#i32, 1952#i32⟩,
    ⟨32#i32, 32#i32, 64#i32, 128#i32, 768#i32, 1536#i32, 4032#i32⟩,
    ⟨48#i32, 48#i32, 3200#i32, 3248#i32, 61#i32, 3309#i32⟩, ?_, ?_, ?_, ?_⟩
  · simp only [mldsa65_pk_layout, public_key_bytes, pk_t1_len, t1_poly_bytes, k, t1_bits, rho_bytes, bind_ok]; rfl
  · simp only [mldsa65_sk_layout, secret_key_bytes, sk_t0_offset, sk_s2_offset, sk_s1_offset, sk_tr_offset, sk_key_offset, small_poly_bytes, t0_poly_bytes, small_bits, l, k, d, rho_bytes, digest_bytes, bind_ok]; rfl
  · have hcb : challenge_bytes = ok 48#i32 := by
      unfold challenge_bytes Pion.I32.div lambda
      have h1 : (192#i32 : Std.I32).val = 192 := by decide
      have h2 : (4#i32 : Std.I32).val = 4 := by decide
      have h3 : (48#i32 : Std.I32).val = 48 := by decide
      obtain ⟨z, hz, hv, -⟩ := IScalar.div_bv_spec (x := 192#i32) (y := 4#i32) (by omega) (by intro h; omega)
      have hdiv : (192#i32 : Std.I32) / 4#i32 = ok 48#i32 := by
        rw [hz]; congr 1; apply IScalar.eq_of_val_eq
        rw [hv, h1, h2, h3]; rfl
      simp only [hdiv, bind_ok]
    simp only [mldsa65_sig_layout, signature_bytes, hint_offset, hint_len, sig_z_len, z_poly_bytes, hcb, l, z_bits, omega, k, bind_ok]
    rfl
  · decide

/-- HintBitUnpack step predicate enforces strict intra-row monotonicity,
cumulative count <= omega (55), valid coefficient range [0, 256), and
canonical zero bytes in the unused tail slots. -/
theorem hint_step_canonical (prev idx used end_count : Std.I32) :
    (hint_index_step_valid true prev idx used end_count = ok true ↔
      0 ≤ used.val ∧ used.val < end_count.val ∧ end_count.val ≤ 55 ∧
      prev.val < idx.val ∧ 0 ≤ idx.val ∧ idx.val < 256) ∧
    (hint_index_step_valid false prev idx used end_count = ok true ↔
      0 ≤ used.val ∧ used.val < 55 ∧ idx.val = 0) := by
  have hle : ∀ a b : Std.I32, (a ≤ b) ↔ a.val ≤ b.val := fun _ _ => Iff.rfl
  have hlt : ∀ a b : Std.I32, (a < b) ↔ a.val < b.val := fun _ _ => Iff.rfl
  have hge : ∀ a b : Std.I32, (a ≥ b) ↔ b.val ≤ a.val := fun _ _ => Iff.rfl
  have h0 : (0#i32 : Std.I32).val = 0 := by decide
  have h55 : (55#i32 : Std.I32).val = 55 := by decide
  have h256 : (256#i32 : Std.I32).val = 256 := by decide
  constructor
  · simp only [hint_index_step_valid, omega, n, ite_true, ok.injEq,
      Bool.and_eq_true, decide_eq_true_eq, hle, hlt, h0, h55, h256]
    omega
  · have hi0 : (idx == 0#i32) = true ↔ idx.val = 0 := by
      rw [beq_iff_eq]
      constructor
      · intro h; subst h; exact h0
      · intro h; apply IScalar.eq_of_val_eq; omega
    simp only [hint_index_step_valid, omega, Bool.false_eq_true, ite_false, ok.injEq,
      Bool.and_eq_true, decide_eq_true_eq, hle, hlt, h0, h55, hi0]
    omega

/-- Mask-sampling nonce `attempt * 5 + lane` is bounded in [0, 4104] under
`signing_attempt_limit = 821`, attains 4104 at (820, 4), and is injective on
`[0, 821) × [0, 5)`. -/
theorem nonce_step_bound :
    (∀ attempt lane : Std.I32,
      0 ≤ attempt.val → attempt.val < 821 →
      0 ≤ lane.val → lane.val < 5 →
      ∃ r, nonce_step_valid attempt lane = ok r ∧
        r.val = attempt.val * 5 + lane.val ∧ 0 ≤ r.val ∧ r.val ≤ 4104) ∧
    (∀ a1 l1 a2 l2 : Std.I32,
      0 ≤ a1.val → a1.val < 821 → 0 ≤ l1.val → l1.val < 5 →
      0 ≤ a2.val → a2.val < 821 → 0 ≤ l2.val → l2.val < 5 →
      nonce_step_valid a1 l1 = nonce_step_valid a2 l2 → a1 = a2 ∧ l1 = l2) ∧
    nonce_step_valid 820#i32 4#i32 = ok 4104#i32 := by
  have hval : ∀ attempt lane : Std.I32,
      0 ≤ attempt.val → attempt.val < 821 →
      0 ≤ lane.val → lane.val < 5 →
      (Pion.I32.add (Pion.I32.mul attempt l) lane).val = attempt.val * 5 + lane.val := by
    intro attempt lane ha0 ha1 hl0 hl1
    have hl : l.val = 5 := by decide
    have hm : (Pion.I32.mul attempt l).val = attempt.val * 5 := by
      change (attempt.bv * l.bv).toInt = attempt.val * 5
      rw [BitVec.toInt_mul]
      change (attempt.val * l.val).bmod 4294967296 = attempt.val * 5
      rw [hl]
      apply Int.bmod_eq_of_le <;> omega
    change ((Pion.I32.mul attempt l).bv + lane.bv).toInt = attempt.val * 5 + lane.val
    rw [BitVec.toInt_add]
    change ((Pion.I32.mul attempt l).val + lane.val).bmod 4294967296 = attempt.val * 5 + lane.val
    rw [hm]
    apply Int.bmod_eq_of_le <;> omega
  refine ⟨?_, ?_, ?_⟩
  · intro attempt lane ha0 ha1 hl0 hl1
    refine ⟨Pion.I32.add (Pion.I32.mul attempt l) lane, rfl, ?_, ?_, ?_⟩
    · exact hval attempt lane ha0 ha1 hl0 hl1
    · have := hval attempt lane ha0 ha1 hl0 hl1; omega
    · have := hval attempt lane ha0 ha1 hl0 hl1; omega
  · intro a1 l1 a2 l2 ha10 ha11 hl10 hl11 ha20 ha21 hl20 hl21 heq
    simp only [nonce_step_valid, ok.injEq] at heq
    have h1 := hval a1 l1 ha10 ha11 hl10 hl11
    have h2 := hval a2 l2 ha20 ha21 hl20 hl21
    have hv : (Pion.I32.add (Pion.I32.mul a1 l) l1).val =
              (Pion.I32.add (Pion.I32.mul a2 l) l2).val := congrArg IScalar.val heq
    constructor <;> apply IScalar.eq_of_val_eq <;> omega
  · simp only [nonce_step_valid, l]; rfl

end Mldsa65Proofs
