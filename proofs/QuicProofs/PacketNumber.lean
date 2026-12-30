import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9000 §17.1 and Appendix A: packet number truncation and reconstruction. -/

/-- Clearing the low `k` bits of a 64-bit word floors it to a multiple of `2^k`. -/
theorem clear_low_bits (e : BitVec 64) (k : Nat) :
    (e &&& ~~~(BitVec.ofNat 64 (2 ^ k - 1))).toNat = 2 ^ k * (e.toNat / 2 ^ k) := by
  apply Nat.eq_of_testBit_eq
  intro j
  rw [BitVec.testBit_toNat, Nat.testBit_two_pow_mul, Nat.testBit_div_two_pow, BitVec.testBit_toNat]
  simp only [BitVec.getLsbD_and, BitVec.getLsbD_not, BitVec.getLsbD_ofNat, Nat.testBit_two_pow_sub_one]
  by_cases hj : j < 64
  · by_cases hk : k ≤ j
    · simp [hj, hk, Nat.sub_add_cancel hk, show ¬ j < k by omega]
    · simp [hj, hk, show j < k by omega]
  · have : e.getLsbD j = false := BitVec.getLsbD_of_ge e j (by omega)
    by_cases hk : k ≤ j
    · simp [hj, hk, Nat.sub_add_cancel hk, this]
    · simp [hj, hk, this]

/-- The decoder's candidate `(expected & ~mask) | truncated` (RFC 9000 Appendix A.3). -/
theorem candidate_val (e t m : U64) (k : Nat) (ht : t.val < 2 ^ k)
    (hm : m.bv = ~~~(BitVec.ofNat 64 (2 ^ k - 1))) :
    (Pion.U64.bor (Pion.U64.band e m) t).val = 2 ^ k * (e.val / 2 ^ k) + t.val := by
  change ((e.bv &&& m.bv) ||| t.bv).toNat = _
  rw [hm, BitVec.toNat_or, clear_low_bits]
  simp only [UScalar.bv_toNat]
  rw [← Nat.two_pow_add_eq_or_of_lt ht]

/-- The expected next packet number: one past the largest received, or 0. -/
def expectedPn : Option U64 → Nat
  | none => 0
  | some l => l.val + 1

/-- The RFC 9000 Appendix A.3 window arithmetic for a window `Wn` and half-window `Hn`:
which of the three candidate adjustments reproduces the full packet number. -/
def PnArith (Wn Hn : Nat) : Prop := ∀ E C full : Nat,
  C = Wn * (E / Wn) + full % Wn → E ≤ 4611686018427387904 → full ≤ 4611686018427387903 →
  E < full + Hn → full ≤ E + Hn →
  ((Hn ≤ E ∧ C ≤ E - Hn ∧ C < 4611686018427387904 - Wn) → C + Wn = full) ∧
  (¬(Hn ≤ E ∧ C ≤ E - Hn ∧ C < 4611686018427387904 - Wn) → (E + Hn < C ∧ Wn ≤ C) → C - Wn = full) ∧
  (¬(Hn ≤ E ∧ C ≤ E - Hn ∧ C < 4611686018427387904 - Wn) → ¬(E + Hn < C ∧ Wn ≤ C) → C = full)

theorem pn_arith_8 : PnArith 256 128 := by
  intro E C full hC h1 h2 h3 h4; refine ⟨?_, ?_, ?_⟩ <;> intros <;> omega
theorem pn_arith_16 : PnArith 65536 32768 := by
  intro E C full hC h1 h2 h3 h4; refine ⟨?_, ?_, ?_⟩ <;> intros <;> omega
theorem pn_arith_24 : PnArith 16777216 8388608 := by
  intro E C full hC h1 h2 h3 h4; refine ⟨?_, ?_, ?_⟩ <;> intros <;> omega
theorem pn_arith_32 : PnArith 4294967296 2147483648 := by
  intro E C full hC h1 h2 h3 h4; refine ⟨?_, ?_, ?_⟩ <;> intros <;> omega

/-- Width-generic core of `decode_packet_number`; instantiated below for 8, 16, 24 and 32 bits. -/
theorem decode_core (lp : Option U64) (t : U64) (nb : I32) (k Wn Hn : Nat) (W H : U64) (full : Nat)
    (hWk : Wn = 2 ^ k) (hHn : Wn = 2 * Hn) (hk : 1 ≤ k ∧ k ≤ 32) (harith : PnArith Wn Hn)
    (hcheck : ((((nb != 8#i32) && (nb != 16#i32)) && (nb != 24#i32)) && (nb != 32#i32)) = false)
    (hshl : Pion.U64.shl_i32 1#u64 nb = ok W) (hW : W.val = Wn)
    (hshr : Pion.U64.shr W 1#u64 = ok H) (hH : H.val = Hn)
    (hm : (Pion.U64.bxor (Pion.U64.sub W 1#u64) 18446744073709551615#u64).bv =
      ~~~(BitVec.ofNat 64 (2 ^ k - 1)))
    (hlp : ∀ l, lp = some l → l.val ≤ 4611686018427387903)
    (hfull : full ≤ 4611686018427387903) (ht : t.val = full % Wn)
    (w1 : expectedPn lp < full + Hn) (w2 : full ≤ expectedPn lp + Hn) :
    Spec (decode_packet_number lp t nb) (fun r => ∃ x : U64, r = Pion.Res.Ok x ∧ x.val = full) := by
  have hk32 : Wn ≤ 4294967296 := by
    rw [hWk]; exact (Nat.pow_le_pow_right (by decide) hk.2).trans (by decide)
  have hWpos : 0 < Wn := by rw [hWk]; positivity
  have htW : t.val < W.val := by rw [ht, hW]; exact Nat.mod_lt _ hWpos
  have one : (1#u64 : U64).val = 1 := by rfl
  have pmax : packet_num_max.val = 4611686018427387903 := by rfl
  unfold decode_packet_number
  rw [ite_eq_right (by rw [hcheck]; simp)]
  rw [hshl]
  simp only [bind_ok]
  rw [ite_eq_right (by change ¬ W.val ≤ t.val; omega)]
  have hEle0 : expectedPn lp ≤ 4611686018427387904 := by
    cases lp with
    | none => simp [expectedPn]
    | some l => have := hlp l rfl; simp only [expectedPn]; omega
  rcases lp with _ | l
  dsimp only
  simp only [bind_ok]
  have hE : (0#u64 : U64).val = expectedPn none := rfl
  rw [← hE] at w1 w2 hEle0
  generalize (0#u64 : U64) = E at hE w1 w2 hEle0 ⊢
  rw [hshr]
  simp only [bind_ok]
  swap
  have hl := hlp l rfl
  dsimp only
  rw [ite_eq_right (by change ¬ packet_num_max.val < l.val; omega)]
  simp only [bind_ok]
  have hE : (Pion.U64.add l 1#u64).val = expectedPn (some l) := by
    rw [u64_add _ _ (by rw [one]; omega), one]; rfl
  rw [← hE] at w1 w2 hEle0
  generalize Pion.U64.add l 1#u64 = E at hE w1 w2 hEle0 ⊢
  rw [hshr]
  simp only [bind_ok]
  all_goals
    have hc := candidate_val E t _ k (by rw [← hWk, ← hW]; exact htW) hm
    rw [← hWk, ht] at hc
    generalize Pion.U64.bor (Pion.U64.band E (Pion.U64.bxor (Pion.U64.sub W 1#u64) 18446744073709551615#u64)) t = C at hc ⊢
    obtain ⟨a1, a2, a3⟩ := harith E.val C.val full hc hEle0 hfull w1 w2
    have hU : (Pion.U64.add packet_num_max 1#u64).val = 4611686018427387904 := by
      rw [u64_add _ _ (by rw [pmax, one]; omega), pmax, one]
    have hUW : (Pion.U64.sub (Pion.U64.add packet_num_max 1#u64) W).val = 4611686018427387904 - Wn := by
      rw [u64_sub _ _ (by rw [hU]; omega), hU, hW]
    have hEH : (Pion.U64.add E H).val = E.val + Hn := by
      rw [u64_add _ _ (by rw [hH]; omega), hH]
    have cond1 : ((decide (E ≥ H) && decide (C ≤ Pion.U64.sub E H)) &&
        decide (C < Pion.U64.sub (Pion.U64.add packet_num_max 1#u64) W)) = true ↔
        (Hn ≤ E.val ∧ C.val ≤ E.val - Hn ∧ C.val < 4611686018427387904 - Wn) := by
      simp only [Bool.and_eq_true, decide_eq_true_eq]
      change (H.val ≤ E.val ∧ C.val ≤ (Pion.U64.sub E H).val) ∧
        C.val < (Pion.U64.sub (Pion.U64.add packet_num_max 1#u64) W).val ↔ _
      rw [hUW, hH]
      constructor
      · rintro ⟨⟨c1, c2⟩, c3⟩
        rw [u64_sub _ _ (by rw [hH]; exact c1), hH] at c2
        exact ⟨c1, c2, c3⟩
      · rintro ⟨c1, c2, c3⟩
        refine ⟨⟨c1, ?_⟩, c3⟩
        rw [u64_sub _ _ (by rw [hH]; exact c1), hH]; exact c2
    have cond2 : (decide (C > Pion.U64.add E H) && decide (C ≥ W)) = true ↔
        (E.val + Hn < C.val ∧ Wn ≤ C.val) := by
      simp only [Bool.and_eq_true, decide_eq_true_eq]
      change (Pion.U64.add E H).val < C.val ∧ W.val ≤ C.val ↔ _
      rw [hEH, hW]
    split
    · rename_i hcond
      have c := cond1.mp hcond
      have hadd : (Pion.U64.add C W).val = C.val + Wn := by rw [u64_add _ _ (by rw [hW]; omega), hW]
      simp only [bind_ok]
      rw [ite_eq_right (by change ¬ packet_num_max.val < (Pion.U64.add C W).val; rw [hadd, pmax]; omega)]
      exact spec_ok ⟨_, rfl, by rw [hadd]; exact a1 c⟩
    · rename_i hcond1
      have n1 : ¬ (Hn ≤ E.val ∧ C.val ≤ E.val - Hn ∧ C.val < 4611686018427387904 - Wn) := by
        rw [← cond1]; simpa using hcond1
      split
      · rename_i hcond
        have c := cond2.mp hcond
        have hsub : (Pion.U64.sub C W).val = C.val - Wn := by rw [u64_sub _ _ (by rw [hW]; omega), hW]
        simp only [bind_ok]
        have r := a2 n1 c
        rw [ite_eq_right (by change ¬ packet_num_max.val < (Pion.U64.sub C W).val; rw [hsub, pmax]; omega)]
        exact spec_ok ⟨_, rfl, by rw [hsub]; exact r⟩
      · rename_i hcond2
        have n2 : ¬ (E.val + Hn < C.val ∧ Wn ≤ C.val) := by
          rw [← cond2]; simpa using hcond2
        have r := a3 n1 n2
        simp only [bind_ok]
        rw [ite_eq_right (by change ¬ packet_num_max.val < C.val; rw [pmax]; omega)]
        exact spec_ok ⟨_, rfl, r⟩

theorem shl_window (n : I32) (W : U64) (hn : 0 ≤ n.val ∧ n.val < 64) (hW : W.bv = 1#64 <<< n.val.toNat) :
    Pion.U64.shl_i32 1#u64 n = ok W := by
  rw [Pion.U64.shl_i32_if]
  rw [ite_eq_left hn]
  apply congrArg ok
  apply U64.bv_eq_imp_eq
  show (1#u64 : U64).bv <<< n.val.toNat = W.bv
  rw [hW]
  rfl

theorem shr_half (W H : U64) (hH : H.bv = W.bv >>> 1) : Pion.U64.shr W 1#u64 = ok H := by
  rw [Pion.U64.shr_if]
  rw [ite_eq_left (by decide)]
  apply congrArg ok
  apply U64.bv_eq_imp_eq
  show W.bv >>> (1#u64 : U64).val = H.bv
  rw [hH]
  rfl

/-- RFC 9000 Appendix A.3: for an 8-, 16-, 24- or 32-bit truncated packet number, decoding
recovers every full packet number (up to `2^62 - 1`) that lies in the window
`(expected - 2^(bits-1), expected + 2^(bits-1)]` around the expected next number. -/
theorem decode_packet_number_window (lp : Option U64) (t full : U64) (nb : I32)
    (hnb : nb = 8#i32 ∨ nb = 16#i32 ∨ nb = 24#i32 ∨ nb = 32#i32)
    (hlp : ∀ l, lp = some l → l.val ≤ 4611686018427387903)
    (hfull : full.val ≤ 4611686018427387903)
    (ht : t.val = full.val % 2 ^ nb.val.toNat)
    (w1 : expectedPn lp < full.val + 2 ^ (nb.val.toNat - 1))
    (w2 : full.val ≤ expectedPn lp + 2 ^ (nb.val.toNat - 1)) :
    decode_packet_number lp t nb = ok (.Ok full) := by
  have finish : ∀ r : Pion.Res U64 QuicError, (∃ x : U64, r = .Ok x ∧ x.val = full.val) →
      r = .Ok full := by
    rintro r ⟨x, rfl, hx⟩
    congr 1
    exact UScalar.eq_imp x full hx
  rcases hnb with rfl | rfl | rfl | rfl
  · obtain ⟨r, hr, hp⟩ := decode_core lp t 8#i32 8 256 128 256#u64 128#u64 full.val rfl rfl
      ⟨by decide, by decide⟩ pn_arith_8 (by decide) (shl_window _ _ (by decide) (by decide)) rfl
      (shr_half _ _ (by decide)) rfl (by decide) hlp hfull ht w1 w2
    rw [hr, finish r hp]
  · obtain ⟨r, hr, hp⟩ := decode_core lp t 16#i32 16 65536 32768 65536#u64 32768#u64 full.val rfl rfl
      ⟨by decide, by decide⟩ pn_arith_16 (by decide) (shl_window _ _ (by decide) (by decide)) rfl
      (shr_half _ _ (by decide)) rfl (by decide) hlp hfull ht w1 w2
    rw [hr, finish r hp]
  · obtain ⟨r, hr, hp⟩ := decode_core lp t 24#i32 24 16777216 8388608 16777216#u64 8388608#u64 full.val
      rfl rfl ⟨by decide, by decide⟩ pn_arith_24 (by decide) (shl_window _ _ (by decide) (by decide)) rfl
      (shr_half _ _ (by decide)) rfl (by decide) hlp hfull ht w1 w2
    rw [hr, finish r hp]
  · obtain ⟨r, hr, hp⟩ := decode_core lp t 32#i32 32 4294967296 2147483648 4294967296#u64
      2147483648#u64 full.val rfl rfl ⟨by decide, by decide⟩ pn_arith_32 (by decide)
      (shl_window _ _ (by decide) (by decide)) rfl (shr_half _ _ (by decide)) rfl (by decide) hlp hfull
      ht w1 w2
    rw [hr, finish r hp]

/-- RFC 9000 §17.1 sender side: the encoder only succeeds for `largest_acked ≤ full_pn < 2^62`,
picks 1 to 4 bytes, sends the low `8 * len` bits, and the unacknowledged distance fits in
half the truncation window. -/
theorem encode_packet_number_spec (full la t : U64) (len : I32)
    (h : encode_packet_number full (some la) = ok (.Ok (t, len))) :
    (len = 1#i32 ∨ len = 2#i32 ∨ len = 3#i32 ∨ len = 4#i32) ∧ la.val ≤ full.val ∧
    full.val ≤ 4611686018427387903 ∧ t.val = full.val % 2 ^ (8 * len.val.toNat) ∧
    full.val - la.val < 2 ^ (8 * len.val.toNat - 1) := by
  have pmax : packet_num_max.val = 4611686018427387903 := by rfl
  unfold encode_packet_number at h
  obtain ⟨r, hr, h⟩ := bind_eq_ok h
  unfold packet_number_encoded_len at hr
  have hsub := fun (hle : la.val ≤ full.val) => u64_sub full la hle
  split at hr
  · simp at hr; subst hr; simp at h
  · rename_i hf
    change ¬ packet_num_max.val < full.val at hf
    rw [pmax] at hf
    dsimp only at hr
    split at hr
    · simp at hr; subst hr; simp at h
    · rename_i hl
      change ¬ full.val < la.val at hl
      have d := hsub (by omega)
      simp only [ok.injEq] at hr
      split at hr
      · rename_i c
        change (Pion.U64.sub full la).val < 128 at c
        subst hr
        simp (config := {decide := true}) only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq, ite_true] at h
        obtain ⟨rfl, rfl⟩ := h
        refine ⟨Or.inl rfl, by omega, by omega, band_mask full _ 8 rfl, ?_⟩
        change full.val - la.val < 2 ^ (8 * 1 - 1); omega
      split at hr
      · rename_i c
        change (Pion.U64.sub full la).val < 32768 at c
        subst hr
        simp (config := {decide := true}) only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq, ite_true,
          ite_false] at h
        obtain ⟨rfl, rfl⟩ := h
        refine ⟨Or.inr (Or.inl rfl), by omega, by omega, band_mask full _ 16 rfl, ?_⟩
        change full.val - la.val < 2 ^ (8 * 2 - 1); omega
      split at hr
      · rename_i c
        change (Pion.U64.sub full la).val < 8388608 at c
        subst hr
        simp (config := {decide := true}) only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq, ite_true,
          ite_false] at h
        obtain ⟨rfl, rfl⟩ := h
        refine ⟨Or.inr (Or.inr (Or.inl rfl)), by omega, by omega, band_mask full _ 24 rfl, ?_⟩
        change full.val - la.val < 2 ^ (8 * 3 - 1); omega
      split at hr
      · rename_i c
        change (Pion.U64.sub full la).val < 2147483648 at c
        subst hr
        simp (config := {decide := true}) only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq,
          ite_false] at h
        obtain ⟨rfl, rfl⟩ := h
        refine ⟨Or.inr (Or.inr (Or.inr rfl)), by omega, by omega, band_mask full _ 32 rfl, ?_⟩
        change full.val - la.val < 2 ^ (8 * 4 - 1); omega
      subst hr
      simp at h

/-- RFC 9000 §17.1 and Appendix A end to end: a packet number encoded against the
sender's largest acknowledged number decodes back to itself at any receiver whose
largest received number `L` satisfies `largest_acked ≤ L < full_pn`. -/
theorem packet_number_roundtrip (full la L t : U64) (len : I32)
    (h : encode_packet_number full (some la) = ok (.Ok (t, len)))
    (hL1 : la.val ≤ L.val) (hL2 : L.val < full.val) :
    decode_packet_number (some L) t (Pion.I32.mul len 8#i32) = ok (.Ok full) := by
  obtain ⟨hlen, h1, h2, ht, hd⟩ := encode_packet_number_spec full la t len h
  have hlp : ∀ l, some L = some l → l.val ≤ 4611686018427387903 := by
    intro l hl; simp only [Option.some.injEq] at hl; subst hl; omega
  rcases hlen with rfl | rfl | rfl | rfl
  · exact decode_packet_number_window _ _ _ _ (Or.inl rfl) hlp h2 ht
      (by simp only [expectedPn]; change _ < _ + 2 ^ (8 - 1); change _ < 2 ^ (8 * 1 - 1) at hd; omega)
      (by simp only [expectedPn]; change _ ≤ _ + 2 ^ (8 - 1); change _ < 2 ^ (8 * 1 - 1) at hd; omega)
  · exact decode_packet_number_window _ _ _ _ (Or.inr (Or.inl rfl)) hlp h2 ht
      (by simp only [expectedPn]; change _ < _ + 2 ^ (16 - 1); change _ < 2 ^ (8 * 2 - 1) at hd; omega)
      (by simp only [expectedPn]; change _ ≤ _ + 2 ^ (16 - 1); change _ < 2 ^ (8 * 2 - 1) at hd; omega)
  · exact decode_packet_number_window _ _ _ _ (Or.inr (Or.inr (Or.inl rfl))) hlp h2 ht
      (by simp only [expectedPn]; change _ < _ + 2 ^ (24 - 1); change _ < 2 ^ (8 * 3 - 1) at hd; omega)
      (by simp only [expectedPn]; change _ ≤ _ + 2 ^ (24 - 1); change _ < 2 ^ (8 * 3 - 1) at hd; omega)
  · exact decode_packet_number_window _ _ _ _ (Or.inr (Or.inr (Or.inr rfl))) hlp h2 ht
      (by simp only [expectedPn]; change _ < _ + 2 ^ (32 - 1); change _ < 2 ^ (8 * 4 - 1) at hd; omega)
      (by simp only [expectedPn]; change _ ≤ _ + 2 ^ (32 - 1); change _ < 2 ^ (8 * 4 - 1) at hd; omega)

end QuicProofs
