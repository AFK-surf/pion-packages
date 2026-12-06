import Http3Proofs.Common

open Aeneas Aeneas.Std Result Pion http3

namespace Http3Proofs

/-! RFC 9297 §2.1 HTTP/3 Datagram Quarter Stream ID bijective roundtrip. -/

private lemma shr2_val (x : Std.U64) : (⟨x.bv >>> 2⟩ : Std.U64).val = x.bv.toNat / 4 := by
  change (x.bv >>> 2).toNat = x.bv.toNat / 4
  simp [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]

private lemma shl2_val (q : Std.U64) (hq : q.bv.toNat ≤ 1152921504606846975) :
    (⟨q.bv <<< 2⟩ : Std.U64).val = q.bv.toNat * 4 := by
  change (q.bv <<< 2).toNat = q.bv.toNat * 4
  rw [BitVec.toNat_shiftLeft, Nat.shiftLeft_eq]
  exact Nat.mod_eq_of_lt (by omega)

private lemma mod4_zero_of_band3 (x : Std.U64) (hb : Pion.U64.band x 3#u64 = 0#u64) :
    x.bv.toNat % 4 = 0 := by
  have hb_eq : (Pion.U64.band x 3#u64).bv = x.bv &&& BitVec.ofNat 64 3 := rfl
  have h1 : (x.bv &&& BitVec.ofNat 64 3).toNat = 0 := by
    have hv := congrArg UScalar.val hb
    change (Pion.U64.band x 3#u64).bv.toNat = (0#u64 : Std.U64).val at hv
    rw [hb_eq] at hv
    have h0 : (0#u64 : Std.U64).val = 0 := by rfl
    omega
  rw [BitVec.toNat_and] at h1
  have h3 : (BitVec.ofNat 64 3).toNat = 2 ^ 2 - 1 := by decide
  rw [h3, Nat.and_two_pow_sub_one_eq_mod] at h1
  simpa using h1

private lemma band3_zero_of_mul4 (q : Std.U64) (hq : q.bv.toNat ≤ 1152921504606846975) :
    Pion.U64.band ⟨q.bv <<< 2⟩ 3#u64 = 0#u64 := by
  apply u64_ext_of_val
  have hval : (q.bv <<< 2).toNat = q.bv.toNat * 4 := shl2_val q hq
  change (Pion.U64.band ⟨q.bv <<< 2⟩ 3#u64).bv.toNat = (0#u64 : Std.U64).val
  have hb_eq : (Pion.U64.band ⟨q.bv <<< 2⟩ 3#u64).bv =
      (⟨q.bv <<< 2⟩ : Std.U64).bv &&& (3#u64 : Std.U64).bv := rfl
  rw [hb_eq, BitVec.toNat_and]
  have h3 : (3#u64 : Std.U64).bv.toNat = 2 ^ 2 - 1 := by decide
  have h0 : (0#u64 : Std.U64).val = 0 := by rfl
  rw [h3, h0, Nat.and_two_pow_sub_one_eq_mod]
  change (q.bv <<< 2).toNat % 4 = 0
  rw [hval]
  omega

/-- Valid client-initiated bidirectional QUIC stream IDs (`sid ≤ varint_max` and `sid & 3 = 0`)
round-trip losslessly through `request_quarter_id` and `stream_id_from_quarter_id`, with `qid = sid / 4`. -/
theorem request_quarter_id_roundtrip (sid : Std.U64)
    (hle : sid.val ≤ quic.varint_max.val)
    (hbidi : Pion.U64.band sid 3#u64 = 0#u64) :
    ∃ qid : Std.U64,
      request_quarter_id sid = ok (.Ok qid) ∧
      stream_id_from_quarter_id qid = ok (.Ok sid) ∧
      qid.val * 4 = sid.val := by
  have hvmax : quic.varint_max.val = 4611686018427387903 := by decide
  have hqmax : quarter_stream_id_max.val = 1152921504606846975 := by decide
  have hmod : sid.bv.toNat % 4 = 0 := mod4_zero_of_band3 sid hbidi
  have hshr : Pion.U64.shr sid 2#u64 = ok ⟨sid.bv >>> 2⟩ := by
    unfold Pion.U64.shr
    simp
  have hc1 : decide (sid > quic.varint_max) = false := by
    simp only [decide_eq_false_iff_not, not_lt]; exact hle
  have hc2 : (Pion.U64.band sid 3#u64 != 0#u64) = false := by
    rw [hbidi]; decide
  have hreq : request_quarter_id sid = ok (.Ok ⟨sid.bv >>> 2⟩) := by
    unfold request_quarter_id
    rw [hc1, hc2]
    simp [hshr]
  let qid : Std.U64 := ⟨sid.bv >>> 2⟩
  have hqval : qid.bv.toNat = sid.bv.toNat / 4 := shr2_val sid
  have hsval : sid.val = sid.bv.toNat := rfl
  have hqb : qid.bv.toNat ≤ 1152921504606846975 := by omega
  have hsl : Pion.U64.shl qid 2#u64 = ok ⟨qid.bv <<< 2⟩ := by
    unfold Pion.U64.shl
    simp
  have hrt_val : (⟨qid.bv <<< 2⟩ : Std.U64).val = sid.val := by
    rw [shl2_val qid hqb]
    omega
  have hrt_eq : (⟨qid.bv <<< 2⟩ : Std.U64) = sid := u64_ext_of_val hrt_val
  have hback : stream_id_from_quarter_id qid = ok (.Ok sid) := by
    unfold stream_id_from_quarter_id
    have hle_q : ¬ (qid > quarter_stream_id_max) := by
      change ¬ (qid.val > quarter_stream_id_max.val)
      have : qid.val = qid.bv.toNat := rfl
      omega
    split
    · contradiction
    · simp [hsl, hrt_eq]
  refine ⟨qid, hreq, hback, ?_⟩
  have : qid.val = qid.bv.toNat := rfl
  omega

/-- Conversely, every valid `quarter_id ≤ quarter_stream_id_max` maps to `sid = 4 * quarter_id` and back. -/
theorem quarter_id_stream_roundtrip (qid : Std.U64)
    (hle : qid.val ≤ quarter_stream_id_max.val) :
    ∃ sid : Std.U64,
      stream_id_from_quarter_id qid = ok (.Ok sid) ∧
      request_quarter_id sid = ok (.Ok qid) ∧
      sid.val = qid.val * 4 := by
  have hqmax : quarter_stream_id_max.val = 1152921504606846975 := by decide
  have hvmax : quic.varint_max.val = 4611686018427387903 := by decide
  have hqb : qid.bv.toNat ≤ 1152921504606846975 := hle
  have hsl : Pion.U64.shl qid 2#u64 = ok ⟨qid.bv <<< 2⟩ := by
    unfold Pion.U64.shl
    simp
  let sid : Std.U64 := ⟨qid.bv <<< 2⟩
  have hsid_val : sid.val = qid.bv.toNat * 4 := shl2_val qid hqb
  have hs_le : sid.val ≤ quic.varint_max.val := by
    have : qid.val = qid.bv.toNat := rfl
    omega
  have hband : Pion.U64.band sid 3#u64 = 0#u64 := band3_zero_of_mul4 qid hqb
  obtain ⟨qid', hreq', _, hmul'⟩ := request_quarter_id_roundtrip sid hs_le hband
  have hqeq : qid' = qid := u64_ext_of_val (by
    have : qid.val = qid.bv.toNat := rfl
    omega)
  rw [hqeq] at hreq'
  refine ⟨sid, ?_, hreq', ?_⟩
  · unfold stream_id_from_quarter_id
    have hnot : ¬ (qid > quarter_stream_id_max) := by
      change ¬ (qid.val > quarter_stream_id_max.val); omega
    split
    · contradiction
    · simp only [hsl, bind_ok]
      rfl
  · exact hsid_val

/-- Non-client-bidi or overflowing QUIC stream IDs are strictly rejected. -/
theorem request_quarter_id_invalid (sid : Std.U64)
    (hbad : sid.val > quic.varint_max.val ∨ Pion.U64.band sid 3#u64 ≠ 0#u64) :
    request_quarter_id sid = ok (.Err .InvalidStreamId) := by
  unfold request_quarter_id
  split
  · rfl
  · rename_i hnot
    simp only [Bool.or_eq_true, decide_eq_true_eq, bne_iff_ne, not_or, not_not] at hnot
    rcases hbad with hgt | hne
    · exact absurd hgt hnot.1
    · exact absurd hnot.2 hne

end Http3Proofs
