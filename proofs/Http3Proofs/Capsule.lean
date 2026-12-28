import Http3Proofs.Common

open Aeneas Aeneas.Std Result ControlFlow «WP» Pion http3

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
    rw [Pion.U64.shr_if]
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
    rw [Pion.U64.shl_if]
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
    rw [Pion.U64.shl_if]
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

/-! Incremental RFC 9297 Capsule TLV stream decoder invariants, single-step progress,
and retained-buffer upper bounds. -/

private def Spec (r : Result α) (p : α → Prop) : Prop := ∃ x, r = ok x ∧ p x

private theorem spec_ok {x : α} {p : α → Prop} (h : p x) : Spec (ok x) p := ⟨x, rfl, h⟩

private theorem spec_bind {r : Result α} {f : α → Result β} {p : α → Prop} {q : β → Prop}
    (hr : Spec r p) (hf : ∀ a, p a → Spec (f a) q) : Spec (Aeneas.Std.bind r f) q := by
  obtain ⟨a, rfl, ha⟩ := hr
  simpa only [bind_ok] using hf a ha

private theorem spec_loop (body : α → Result (ControlFlow α β)) (inv : α → Prop)
    (fuel : α → Nat) (post : β → Prop)
    (step : ∀ x, inv x → Spec (body x) (fun r => match r with
      | .cont y => inv y ∧ fuel y < fuel x
      | .done out => post out))
    (x : α) (hx : inv x) : Spec (loop body x) post := by
  induction n : fuel x using Nat.strong_induction_on generalizing x with
  | ind n ih =>
    rw [loop.eq_1]
    refine spec_bind (step x hx) ?_
    intro r hr
    cases r with
    | cont y => exact ih (fuel y) (by simpa [← n] using hr.2) y hr.1 rfl
    | done out => exact spec_ok hr

private theorem bind_eq_ok {r : Result α} {f : α → Result β} {y : β}
    (h : Aeneas.Std.bind r f = ok y) : ∃ a, r = ok a ∧ f a = ok y := by
  cases r with
  | ret a => exact ⟨a, rfl, by simpa only [bind_ok] using h⟩
  | vis e k =>
    rw [bind_vis] at h
    have spec : Result.vis e (fun x => Aeneas.Std.bind (k x) f) ⦃ fun _ => True ⦄ := by
      rw [h]; simp [WP.spec_ok]
    exact (WP.spec_vis _ _).mp spec |>.elim
  | div =>
    rw [bind_div] at h
    have spec : (div : Result β) ⦃ fun _ => True ⦄ := by rw [h]; simp [WP.spec_ok]
    exact WP.spec_div.mp spec |>.elim

private theorem i32_max (i : I32) : i.val ≤ 2147483647 := (i32_bounds i).2
private theorem i32_min (i : I32) : -2147483648 ≤ i.val := (i32_bounds i).1

private theorem succ_i32 (i : I32) (lo : 0 ≤ i.val) (hi : i.val < 2147483647) :
    (Pion.I32.add i 1#i32).val = i.val + 1 := by
  have h1 : (1#i32 : I32).val = 1 := rfl
  exact i32_add_val_of_bounds i 1#i32 (by omega) (by omega) |>.trans (by rw [h1])

private theorem i32_add (i j : I32) (lo : -2147483648 ≤ i.val + j.val)
    (hi : i.val + j.val ≤ 2147483647) :
    (Pion.I32.add i j).val = i.val + j.val :=
  i32_add_val_of_bounds i j lo hi

private theorem i32_sub (i j : I32) (lo : -2147483648 ≤ i.val - j.val)
    (hi : i.val - j.val ≤ 2147483647) :
    (Pion.I32.sub i j).val = i.val - j.val :=
  i32_sub_val_of_bounds i j lo hi

private theorem i32_val_of_small (x : I32) (h : x.bv.toNat < 2147483648) : x.val = x.bv.toNat := by
  change x.bv.toInt = _
  exact BitVec.toInt_eq_toNat_of_lt (by change 2 * x.bv.toNat < 4294967296; omega)

private theorem i32_ext_of_val {a b : I32} (h : a.val = b.val) : a = b :=
  (IScalar.eq_equiv a b).mpr h

private theorem u64_sub (x y : U64) (h : y.val ≤ x.val) : (Pion.U64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toNat = _
  rw [BitVec.toNat_sub_of_le (show y.bv ≤ x.bv from h)]
  rfl

private theorem bytes_length_spec (b : Pion.Bytes) (h : b.val.length ≤ 2147483647) :
    Spec b.length (fun n => n.val = b.val.length) := by
  unfold Pion.Bytes.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

private theorem bytes_get_spec (b : Pion.Bytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.get i) (fun x => b.val[i.val.toNat]? = some x) := by
  unfold Pion.Bytes.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

private theorem bytes_set_spec (b : Pion.Bytes) (i : I32) (x : U8) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.set i x) (fun b' => b'.val = b.val.set i.val.toNat x) := by
  unfold Pion.Bytes.set Pion.listSet
  rw [ite_eq_left ⟨lo, by simpa using hi⟩]
  simp only [bind_ok]
  exact spec_ok rfl

private theorem array_length_spec {α : Type u} (a : Pion.Array α) (h : a.val.length ≤ 2147483647) :
    Spec a.length (fun n => n.val = a.val.length) := by
  unfold Pion.Array.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

private theorem array_get_spec {α : Type u} (a : Pion.Array α) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    Spec (a.get i) (fun x => a.val[i.val.toNat]? = some x) := by
  unfold Pion.Array.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

private theorem array_set_spec {α : Type u} (a : Pion.Array α) (i : I32) (x : α) (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    Spec (a.set i x) (fun a' => a'.val = a.val.set i.val.toNat x) := by
  unfold Pion.Array.set Pion.listSet
  rw [ite_eq_left ⟨lo, by simpa using hi⟩]
  simp only [bind_ok]
  exact spec_ok rfl

private theorem u8_shr6_bounds (b : U8) :
    ∃ s : I32, Pion.I32.shr (Pion.U8.to_int b) 6#i32 = ok s ∧ 0 ≤ s.val ∧ s.val ≤ 3 := by
  rw [Pion.I32.shr_if]
  rw [ite_eq_left (by decide)]
  refine ⟨⟨(Pion.U8.to_int b).bv.sshiftRight (6#i32 : I32).val.toNat⟩, rfl, ?_⟩
  have hb : b.bv.toNat < 256 := b.bv.isLt
  have hcast : (Pion.U8.to_int b).bv.toNat = b.bv.toNat := by
    show (b.bv.setWidth 32).toNat = b.bv.toNat
    rw [BitVec.toNat_setWidth]
    exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)
  have hmsb : (Pion.U8.to_int b).bv.msb = false := by
    rw [BitVec.msb_eq_false_iff_two_mul_lt, hcast]
    simp only [Nat.reducePow]
    omega
  have hnat : ((Pion.U8.to_int b).bv.sshiftRight (6#i32 : I32).val.toNat).toNat = b.bv.toNat / 64 := by
    rw [BitVec.sshiftRight_eq_of_msb_false hmsb, BitVec.toNat_ushiftRight,
      show (6#i32 : I32).val.toNat = 6 from rfl, hcast, Nat.shiftRight_eq_div_pow]
  have hval : (⟨(Pion.U8.to_int b).bv.sshiftRight (6#i32 : I32).val.toNat⟩ : I32).val =
      ((b.bv.toNat / 64 : Nat) : Int) := by
    rw [i32_val_of_small _ (by rw [hnat]; omega), hnat]
  omega

private theorem i32_band255_shr6_bounds (b : U8) :
    ∃ s : I32, Pion.I32.shr (Pion.I32.band (Pion.U8.to_int b) 255#i32) 6#i32 = ok s ∧
      0 ≤ s.val ∧ s.val ≤ 3 := by
  have heq : Pion.I32.band (Pion.U8.to_int b) 255#i32 = Pion.U8.to_int b := by
    apply i32_ext_of_val
    have hb : b.bv.toNat < 256 := b.bv.isLt
    have h1 : (Pion.U8.to_int b).bv.toNat = b.bv.toNat := by
      show (b.bv.setWidth 32).toNat = b.bv.toNat
      rw [BitVec.toNat_setWidth]
      exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)
    have h2 : (Pion.I32.band (Pion.U8.to_int b) 255#i32).bv.toNat = b.bv.toNat := by
      show ((b.bv.setWidth 32) &&& (255#32 : BitVec 32)).toNat = b.bv.toNat
      rw [BitVec.toNat_and, BitVec.toNat_setWidth,
        show (255#32 : BitVec 32).toNat = 2 ^ 8 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
      simp only [Nat.reducePow]
      omega
    rw [i32_val_of_small _ (by rw [h2]; omega), i32_val_of_small _ (by rw [h1]; omega), h1, h2]
  rw [heq]
  exact u8_shr6_bounds b

private theorem shl1_width_bounds (s : I32) (hs0 : 0 ≤ s.val) (hs3 : s.val ≤ 3) :
    ∃ w : I32, Pion.I32.shl 1#i32 s = ok w ∧ 1 ≤ w.val ∧ w.val ≤ 8 := by
  rw [Pion.I32.shl_if]
  rw [ite_eq_left ⟨hs0, by omega⟩]
  refine ⟨⟨(1#i32 : I32).bv <<< s.val.toNat⟩, rfl, ?_⟩
  have hpow : 1 ≤ 2 ^ s.val.toNat ∧ 2 ^ s.val.toNat ≤ 8 := by
    have : s.val.toNat = 0 ∨ s.val.toNat = 1 ∨ s.val.toNat = 2 ∨ s.val.toNat = 3 := by omega
    rcases this with h | h | h | h <;> rw [h] <;> decide
  have hnat : ((1#i32 : I32).bv <<< s.val.toNat).toNat = 2 ^ s.val.toNat := by
    rw [BitVec.toNat_shiftLeft, show (1#i32 : I32).bv.toNat = 1 from rfl, Nat.one_shiftLeft]
    exact Nat.mod_eq_of_lt (by change 2 ^ s.val.toNat < 4294967296; omega)
  have hval : (⟨(1#i32 : I32).bv <<< s.val.toNat⟩ : I32).val = ((2 ^ s.val.toNat : Nat) : Int) := by
    rw [i32_val_of_small _ (by rw [hnat]; omega), hnat]
  have hpow_i : (1 : Int) ≤ (2 ^ s.val.toNat : Nat) ∧ ((2 ^ s.val.toNat : Nat) : Int) ≤ 8 := by omega
  omega

private theorem i32_to_uint64_val (y : I32) (hy0 : 0 ≤ y.val) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 y)).val = y.val.toNat := by
  show ((y.bv.signExtend 64).signExtend 64).toNat = y.val.toNat
  have hylt : y.bv.toNat < 2147483648 := by
    have c := BitVec.toInt_eq_toNat_cond y.bv
    change y.val = _ at c
    have lt := y.bv.isLt
    simp only [Nat.reducePow] at c lt
    split at c <;> omega
  have hm : y.bv.msb = false := by
    rw [BitVec.msb_eq_false_iff_two_mul_lt]; simp only [Nat.reducePow]; omega
  rw [BitVec.signExtend_eq, BitVec.signExtend_eq_setWidth_of_msb_false hm, BitVec.toNat_setWidth,
    Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)]
  have := i32_val_of_small y hylt
  omega

private theorem u64_to_i32_val (r : U64) (hr : r.val ≤ 2147483647) :
    (Pion.I64.to_int (Pion.U64.to_int64 r)).val = r.val := by
  change r.bv.toNat ≤ 2147483647 at hr
  show ((r.bv.setWidth 64).signExtend 32).toInt = r.bv.toNat
  have hr32 : ((r.bv.setWidth 64).signExtend 32).toNat = r.bv.toNat := by
    rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide), BitVec.toNat_setWidth, BitVec.toNat_setWidth]
    rw [Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)]
    exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)
  exact BitVec.toInt_eq_toNat_of_lt (by rw [hr32]; simp only [Nat.reducePow]; omega) |>.trans (by rw [hr32])

private theorem list_take_succ_of_getElem? {α : Type u} (xs : List α) (k : Nat) (x : α)
    (h : xs[k]? = some x) : xs.take (k + 1) = xs.take k ++ [x] := by
  induction xs generalizing k with
  | nil => simp at h
  | cons a tl ih =>
    cases k with
    | zero => simp at h; subst h; simp
    | succ k' => simp only [List.getElem?_cons_succ] at h; simp [ih k' h]

private theorem list_drop_take_ext_getElem {α : Type u} (xs ys : List α) (pos k : Nat)
    (hlen : ys.length = k) (hfit : pos + k ≤ xs.length)
    (hall : ∀ j < k, ys[j]? = xs[pos + j]?) :
    ys = (xs.drop pos).take k := by
  have hlen2 : ((xs.drop pos).take k).length = k := by
    rw [List.length_take, List.length_drop]
    omega
  apply List.ext_getElem (by omega)
  intro j h1 h2
  have hj : j < k := by omega
  have hq := hall j hj
  rw [List.getElem?_eq_getElem h1] at hq
  have hdrop : ((xs.drop pos).take k)[j]? = xs[pos + j]? := by
    rw [List.getElem?_take, ite_eq_left hj, List.getElem?_drop]
  rw [List.getElem?_eq_getElem h2] at hdrop
  exact Option.some.inj (hq.trans hdrop.symm)

private theorem list_drop_eq_cons {α : Type u} (l : List α) (p : Nat) (b : α)
    (h : l[p]? = some b) : l.drop p = b :: l.drop (p + 1) := by
  induction l generalizing p with
  | nil => simp at h
  | cons x xs ih =>
    cases p with
    | zero => simp at h; subst h; simp
    | succ p' => simp only [List.getElem?_cons_succ] at h; simp [ih p' h]

/-- Header scratchpad bound for `http3.CapsuleDecoder`: holds even after header errors. -/
def DecoderHeaderBound (d : http3.CapsuleDecoder) : Prop :=
  0 ≤ d.limit.val ∧
  0 ≤ d.used.val ∧
  d.used.val ≤ 16 ∧
  d.header.val.length = 16

/-- Retained-buffer and remaining-length bound for `http3.CapsuleDecoder`. -/
def DecoderBounded (d : http3.CapsuleDecoder) : Prop :=
  0 ≤ d.limit.val ∧
  0 ≤ d.used.val ∧
  d.used.val < 16 ∧
  d.header.val.length = 16 ∧
  d.payload.val.length ≤ d.limit.val ∧
  (d.remaining.val = 0 → d.payload.val.length = 0) ∧
  (¬ d.skip_body → d.payload.val.length + d.remaining.val ≤ d.limit.val)

/-- Full invariant maintained across valid `http3.CapsuleDecoder` steps. -/
def DecoderInv (d : http3.CapsuleDecoder) : Prop :=
  DecoderBounded d ∧ (d.skip_body → d.payload.val.length = 0)

theorem capsule_decoder_with_policy_inv (limit : Std.I32) (max_known_kind : Option Std.U64)
    (skip_oversized_datagram : Bool) (hlim : 0 ≤ limit.val) :
    Spec (http3.CapsuleDecoder.with_policy limit max_known_kind skip_oversized_datagram) (fun r =>
      ∃ d, r = .Ok d ∧ DecoderInv d ∧ d.limit = limit ∧
        d.max_known_kind = max_known_kind ∧
        d.skip_oversized_datagram = skip_oversized_datagram ∧
        d.used = 0#i32 ∧ d.remaining = 0#u64 ∧ d.failure = none ∧ d.finished = false) := by
  unfold http3.CapsuleDecoder.with_policy
  have hnot : ¬ limit < 0#i32 := by
    change ¬ limit.val < (0#i32 : I32).val
    have hz : (0#i32 : I32).val = 0 := rfl
    omega
  rw [ite_eq_right hnot]
  refine spec_ok ⟨_, rfl, ⟨⟨hlim, by change 0 ≤ (0#i32 : I32).val; decide, by change (0#i32 : I32).val < 16; decide, ?_, ?_, fun _ => rfl, ?_⟩, fun h => by simp at h⟩,
    rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
  · show (Pion.Array.make 16#i32 (Pion.I32.to_byte 0#i32)).val.length = 16
    simp only [Pion.Array.make, Pion.listMake, List.length_replicate]
    rfl
  · show (Pion.Array.ofList ([] : List Std.U8)).val.length ≤ limit.val
    simp only [Pion.Array.ofList, List.length_nil]
    omega
  · intro _
    show ((Pion.Array.ofList ([] : List Std.U8)).val.length : Int) + (0#u64 : U64).val ≤ limit.val
    simp only [Pion.Array.ofList, List.length_nil]
    have hu : (0#u64 : U64).val = 0 := rfl
    omega

theorem capsule_decoder_new_inv (limit : Std.I32) (hlim : 0 ≤ limit.val) :
    Spec (http3.CapsuleDecoder.new limit) (fun r =>
      ∃ d, r = .Ok d ∧ DecoderInv d ∧ d.limit = limit ∧
        d.max_known_kind = none ∧ d.skip_oversized_datagram = false ∧
        d.used = 0#i32 ∧ d.remaining = 0#u64 ∧ d.failure = none ∧ d.finished = false) := by
  unfold http3.CapsuleDecoder.new
  exact spec_bind (capsule_decoder_with_policy_inv limit none false hlim) (fun r hr => spec_ok hr)

private theorem read_varint_spec (data : Pion.Bytes) (offset end_ : I32)
    (hmax : data.val.length ≤ 2147483647) :
    Spec (quic.read_varint data offset end_) (fun r =>
      match r with
      | .Ok (_, next) => offset.val < next.val ∧ next.val ≤ end_.val ∧ end_.val ≤ data.val.length
      | .Err _ => True) := by
  unfold quic.read_varint
  have h1 : Spec (do
      if ((decide (offset < 0#i32)) || (decide (end_ < offset))) then ok true
      else let __t ← Pion.Bytes.length data; ok (decide (end_ > __t)))
      (fun b => b = true ↔ offset.val < 0 ∨ end_.val < offset.val ∨ data.val.length < end_.val) := by
    by_cases hbad : offset < 0#i32 ∨ end_ < offset
    · have hc : ((decide (offset < 0#i32)) || (decide (end_ < offset))) = true := by
        simp only [Bool.or_eq_true, decide_eq_true_eq]; exact hbad
      rw [ite_eq_left hc]
      refine spec_ok ?_
      have hz : (0#i32 : I32).val = 0 := rfl
      refine ⟨fun _ => ?_, fun _ => rfl⟩
      rcases hbad with h | h
      · left; change offset.val < (0#i32 : I32).val at h; rw [hz] at h; exact h
      · right; left; change end_.val < offset.val at h; exact h
    · have hc : ¬ (((decide (offset < 0#i32)) || (decide (end_ < offset))) = true) := by
        simp only [Bool.or_eq_true, decide_eq_true_eq]; exact hbad
      rw [ite_eq_right hc]
      refine spec_bind (bytes_length_spec data hmax) (fun l hl => spec_ok ?_)
      have hz : (0#i32 : I32).val = 0 := rfl
      have ho : 0 ≤ offset.val ∧ offset.val ≤ end_.val := by
        rcases not_or.mp hbad with ⟨hb1, hb2⟩
        have hb1' : ¬ offset.val < (0#i32 : I32).val := hb1
        have hb2' : ¬ end_.val < offset.val := hb2
        rw [hz] at hb1'
        omega
      simp only [decide_eq_true_eq]
      change l.val < end_.val ↔ _
      rw [hl]
      omega
  refine spec_bind h1 (fun b hb => ?_)
  by_cases hfail : b = true ∨ offset ≥ end_
  · have hc : ((b || (decide (offset ≥ end_))) = true) := by
      simp only [Bool.or_eq_true, decide_eq_true_eq]; exact hfail
    rw [ite_eq_left hc]
    exact spec_ok trivial
  · have hc : ¬ ((b || (decide (offset ≥ end_))) = true) := by
      simp only [Bool.or_eq_true, decide_eq_true_eq]; exact hfail
    rw [ite_eq_right hc]
    rcases not_or.mp hfail with ⟨hnotb, hnotge⟩
    have hbounds : 0 ≤ offset.val ∧ offset.val < end_.val ∧ end_.val ≤ data.val.length := by
      have hnb : ¬ (offset.val < 0 ∨ end_.val < offset.val ∨ data.val.length < end_.val) := by
        intro h; exact hnotb (hb.mpr h)
      have hlt : offset.val < end_.val := by
        change ¬ end_.val ≤ offset.val at hnotge; omega
      omega
    refine spec_bind (bytes_get_spec data offset hbounds.1 (by omega)) (fun b0 _ => ?_)
    obtain ⟨s, hs, hs0, hs3⟩ := i32_band255_shr6_bounds b0
    try dsimp only
    rw [hs, bind_ok]
    obtain ⟨w, hw, hw1, hw8⟩ := shl1_width_bounds s hs0 hs3
    rw [hw, bind_ok]
    have hsub := i32_sub end_ offset (by omega) (by omega)
    by_cases htrunc : Pion.I32.sub end_ offset < w
    · rw [ite_eq_left htrunc]
      exact spec_ok trivial
    · rw [ite_eq_right htrunc]
      change ¬ (Pion.I32.sub end_ offset).val < w.val at htrunc
      have hfit : offset.val + w.val ≤ end_.val := by omega
      have hloop : Spec (quic.read_varint_loop0 w data offset 1#i32
          (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.I32.band (Pion.U8.to_int b0) 255#i32) 63#i32))))
          (fun _ => True) := by
        unfold quic.read_varint_loop0
        have hone : (1#i32 : I32).val = 1 := rfl
        refine spec_loop _ (fun st : I32 × U64 => 1 ≤ st.1.val ∧ st.1.val ≤ w.val)
          (fun st => (w.val - st.1.val).toNat) (fun _ => True) ?_
          (1#i32, _) ⟨by rw [hone], by rw [hone]; omega⟩
        rintro ⟨i, val⟩ ⟨hi1, hiw⟩
        dsimp only at hi1 hiw ⊢
        unfold quic.read_varint_loop0.body
        split
        · rename_i hilt
          change i.val < w.val at hilt
          have hshl : Pion.U64.shl val 8#u64 = ok ⟨val.bv <<< (8#u64 : U64).val⟩ := by
            rw [Pion.U64.shl_if]
            rw [ite_eq_left (by decide)]
          rw [hshl, bind_ok]
          dsimp only
          have hoi := i32_add offset i (by omega) (by omega)
          refine spec_bind (bytes_get_spec data (Pion.I32.add offset i) (by rw [hoi]; omega)
            (by rw [hoi]; omega)) (fun _ _ => ?_)
          have his := succ_i32 i (by omega) (by omega)
          refine spec_ok ⟨⟨by dsimp only; rw [his]; omega, by dsimp only; rw [his]; omega⟩,
            by dsimp only; rw [his]; omega⟩
        · exact spec_ok trivial
      refine spec_bind hloop (fun _ _ => ?_)
      have hnext := i32_add offset w (by omega) (by omega)
      exact spec_ok (by dsimp only; rw [hnext]; omega)

private theorem bytes_from_array_spec (src : Pion.Array U8) (hmax : src.val.length ≤ 2147483647) :
    http3.bytes_from_array src = ok ⟨src.val⟩ := by
  have zero : (0#i32 : I32).val = 0 := rfl
  unfold http3.bytes_from_array
  obtain ⟨len, hlen, hlenv⟩ := array_length_spec src hmax
  rw [hlen, bind_ok]
  dsimp only
  have hnew : (Pion.Bytes.new len).val.length = src.val.length := by
    simp only [Pion.Bytes.new, Pion.listMake, List.length_replicate]; omega
  have hspec : Spec (http3.bytes_from_array_loop0 len src 0#i32 (Pion.Bytes.new len))
      (fun r => r.2.val.length = src.val.length ∧
        ∀ j < src.val.length, r.2.val[j]? = src.val[j]?) := by
    unfold http3.bytes_from_array_loop0
    refine spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ len.val ∧
        s.2.val.length = src.val.length ∧
        ∀ j < s.1.val.toNat, s.2.val[j]? = src.val[j]?)
      (fun s => (len.val - s.1.val).toNat)
      (fun r : I32 × Pion.Bytes => r.2.val.length = src.val.length ∧
        ∀ j < src.val.length, r.2.val[j]? = src.val[j]?)
      ?_ (0#i32, Pion.Bytes.new len) ⟨by rw [zero], by rw [zero]; omega, hnew,
        fun j hj => by rw [zero] at hj; simp at hj⟩
    rintro ⟨i, o⟩ ⟨i0, i1, olen, oall⟩
    dsimp only at i0 i1 olen oall ⊢
    unfold http3.bytes_from_array_loop0.body
    split
    · rename_i hi
      change i.val < len.val at hi
      refine spec_bind (array_get_spec src i i0 (by omega)) (fun b hb => ?_)
      refine spec_bind (bytes_set_spec o i b i0 (by omega)) (fun o' ho' => ?_)
      have hs := succ_i32 i i0 (by omega)
      refine spec_ok ⟨⟨by dsimp only; rw [hs]; omega, by dsimp only; rw [hs]; omega,
        by rw [ho', List.length_set]; exact olen, ?_⟩, by dsimp only; rw [hs]; omega⟩
      intro j hj
      rw [hs] at hj
      rw [ho']
      by_cases hji : j < i.val.toNat
      · rw [List.getElem?_set_ne (by omega)]
        exact oall j hji
      · have hj' : j = i.val.toNat := by omega
        subst hj'
        rw [List.getElem?_set_self (by omega)]
        exact hb.symm
    · rename_i hi
      change ¬ i.val < len.val at hi
      refine spec_ok ⟨olen, fun j hj => oall j (by omega)⟩
  obtain ⟨⟨r1, r2⟩, hr, hlen', hall⟩ := hspec
  rw [hr, bind_ok]
  change ok r2 = ok ⟨src.val⟩
  apply congrArg ok
  cases r2 with
  | mk l =>
    congr 1
    apply List.ext_getElem (by simpa using hlen')
    intro j h1 h2
    have hq := hall j (by simpa using h2)
    rw [List.getElem?_eq_getElem h1, List.getElem?_eq_getElem h2] at hq
    exact Option.some.inj hq

private theorem take_header_byte_inv (d : http3.CapsuleDecoder) (b : U8)
    (hinv : DecoderInv d) (hrem : d.remaining.val = 0) :
    Spec (http3.CapsuleDecoder.take_header_byte d b) (fun (res, d') =>
      d'.limit = d.limit ∧ d'.max_known_kind = d.max_known_kind ∧
      d'.skip_oversized_datagram = d.skip_oversized_datagram ∧
      d'.failure = d.failure ∧ d'.finished = d.finished ∧
      d'.payload = d.payload ∧ d'.header.val.length = 16 ∧ 0 ≤ d'.limit.val ∧
      0 ≤ d'.used.val ∧ d'.used.val ≤ 16 ∧
      (match res with
      | .Ok false => DecoderInv d' ∧ d'.remaining.val = 0
      | .Ok true => DecoderInv d'
      | .Err _ => d'.payload.val.length = 0)) := by
  rcases hinv with ⟨⟨hlim, hu0, hu16, hhdr, hpl, hprem, hnotskip⟩, hskip⟩
  have hpay0 : d.payload.val.length = 0 := hprem hrem
  unfold http3.CapsuleDecoder.take_header_byte
  have h16 : (16#i32 : I32).val = 16 := rfl
  have h0 : (0#i32 : I32).val = 0 := rfl
  have hlt16 : ¬ d.used ≥ 16#i32 := by
    change ¬ (16#i32 : I32).val ≤ d.used.val; omega
  rw [ite_eq_right hlt16]
  refine spec_bind (array_set_spec d.header d.used b hu0 (by rw [hhdr]; omega)) (fun hdr1 hhdr1 => ?_)
  have hs := succ_i32 d.used hu0 (by omega)
  set self2 : http3.CapsuleDecoder := { d with header := hdr1, used := Pion.I32.add d.used 1#i32 }
  have hused2 : self2.used.val = d.used.val + 1 := hs
  have hhdr2 : self2.header.val.length = 16 := by rw [hhdr1, List.length_set]; exact hhdr
  have hu2 : 1 ≤ self2.used.val ∧ self2.used.val ≤ 16 := by omega
  refine spec_bind (array_get_spec self2.header 0#i32 (by rw [h0]) (by rw [h0, hhdr2]; omega))
    (fun b0 _ => ?_)
  obtain ⟨s0, hs0, hs0_lo, hs0_hi⟩ := u8_shr6_bounds b0
  rw [hs0, bind_ok]
  dsimp only
  obtain ⟨kw, hkw, hkw_lo, hkw_hi⟩ := shl1_width_bounds s0 hs0_lo hs0_hi
  rw [hkw, bind_ok]
  by_cases hle : self2.used ≤ kw
  · rw [ite_eq_left hle]
    change self2.used.val ≤ kw.val at hle
    exact spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
      by dsimp only; omega, by dsimp only; omega,
      ⟨⟨⟨hlim, by dsimp only; omega, by dsimp only; omega, hhdr2, hpl, fun _ => hpay0, hnotskip⟩, hskip⟩, hrem⟩⟩
  · rw [ite_eq_right hle]
    change ¬ self2.used.val ≤ kw.val at hle
    refine spec_bind (array_get_spec self2.header kw (by omega) (by rw [hhdr2]; omega))
      (fun bk _ => ?_)
    obtain ⟨s1, hs1, hs1_lo, hs1_hi⟩ := u8_shr6_bounds bk
    rw [hs1, bind_ok]
    obtain ⟨lw, hlw, hlw_lo, hlw_hi⟩ := shl1_width_bounds s1 hs1_lo hs1_hi
    rw [hlw, bind_ok]
    have hsumw := i32_add kw lw (by omega) (by omega)
    by_cases hlt_w : self2.used < Pion.I32.add kw lw
    · rw [ite_eq_left hlt_w]
      change self2.used.val < (Pion.I32.add kw lw).val at hlt_w
      exact spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
        by dsimp only; omega, by dsimp only; omega,
        ⟨⟨⟨hlim, by dsimp only; omega, by dsimp only; omega, hhdr2, hpl, fun _ => hpay0, hnotskip⟩, hskip⟩, hrem⟩⟩
    · rw [ite_eq_right hlt_w]
      rw [bytes_from_array_spec self2.header (by rw [hhdr2]; omega), bind_ok]
      refine spec_bind (read_varint_spec ⟨self2.header.val⟩ 0#i32 kw (by dsimp only; rw [hhdr2]; omega)) (fun r1 hr1 => ?_)
      cases r1 with
      | Err _ =>
        exact spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
          by dsimp only; omega, by dsimp only; omega, hpay0⟩
      | Ok pair1 =>
        rcases pair1 with ⟨kind, at_⟩
        dsimp only
        refine spec_bind (read_varint_spec ⟨self2.header.val⟩ at_ self2.used (by dsimp only; rw [hhdr2]; omega)) (fun r2 _ => ?_)
        cases r2 with
        | Err _ =>
          exact spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
            by dsimp only; omega, by dsimp only; omega, hpay0⟩
        | Ok pair2 =>
          rcases pair2 with ⟨length, _u⟩
          dsimp only
          have hunk : Spec (do match self2.max_known_kind with
              | .some max_k => ok (decide (kind > max_k))
              | .none => ok false) (fun _ => True) := by
            cases self2.max_known_kind <;> exact spec_ok trivial
          refine spec_bind hunk (fun unk _ => ?_)
          by_cases hov : ((!unk) && (!(self2.skip_oversized_datagram && (kind == 0#u64) &&
              decide (length > Pion.I64.to_uint64 (Pion.I32.to_int64 self2.limit))))) &&
              decide (length > Pion.I64.to_uint64 (Pion.I32.to_int64 self2.limit))
          · rw [ite_eq_left hov]
            exact spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
              by dsimp only; omega, by dsimp only; omega, hpay0⟩
          · rw [ite_eq_right hov]
            refine spec_ok ⟨rfl, rfl, rfl, rfl, rfl, rfl, hhdr2, hlim,
              by rw [h0], by rw [h0]; omega, ?_⟩
            have hnotskip' : ¬ (unk || (self2.skip_oversized_datagram && (kind == 0#u64) &&
                decide (length > Pion.I64.to_uint64 (Pion.I32.to_int64 self2.limit)))) →
                d.payload.val.length + length.val ≤ d.limit.val := by
              intro hns
              have hnotov : ¬ length > Pion.I64.to_uint64 (Pion.I32.to_int64 self2.limit) := by
                intro hgt
                apply hov
                have hfalse : (unk || (self2.skip_oversized_datagram && (kind == 0#u64) &&
                    decide (length > Pion.I64.to_uint64 (Pion.I32.to_int64 self2.limit)))) = false :=
                  Bool.eq_false_iff.mpr hns
                rw [Bool.or_eq_false_iff] at hfalse
                simp only [hfalse.1, hfalse.2, Bool.not_false, Bool.true_and]
                exact decide_eq_true hgt
              have hle_u : length.val ≤ (Pion.I64.to_uint64 (Pion.I32.to_int64 d.limit)).val :=
                Nat.le_of_not_lt hnotov
              rw [i32_to_uint64_val d.limit hlim] at hle_u
              rw [hpay0]
              omega
            exact ⟨⟨hlim, by rw [h0], by rw [h0]; omega, hhdr2, hpl, fun _ => hpay0, hnotskip'⟩, fun _ => hpay0⟩

private theorem copy_slice_spec (src : Pion.Bytes) (start len : I32)
    (hs : 0 ≤ start.val) (hl : 0 < len.val) (hfit : start.val + len.val ≤ src.val.length)
    (hmax : src.val.length ≤ 2147483647) :
    http3.copy_slice src start len = ok ⟨(src.val.drop start.val.toNat).take len.val.toNat⟩ := by
  have zero : (0#i32 : I32).val = 0 := rfl
  unfold http3.copy_slice
  have c1 : ((decide (start < 0#i32)) || (decide (len <= 0#i32))) = false := by
    simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not]
    exact ⟨by change ¬ start.val < (0#i32 : I32).val; rw [zero]; omega,
           by change ¬ len.val ≤ (0#i32 : I32).val; rw [zero]; omega⟩
  rw [c1]
  simp only [Bool.false_eq_true, ite_false]
  obtain ⟨sl, hsl, hslv⟩ := bytes_length_spec src hmax
  rw [hsl, bind_ok, bind_ok]
  have hc2 : ¬ (decide (start > sl) = true) := by
    rw [decide_eq_true_eq]; change ¬ sl.val < start.val; omega
  rw [ite_eq_right hc2, bind_ok, bind_ok]
  have hsub := i32_sub sl start (by omega) (by omega)
  have hc3 : ¬ (decide (len > Pion.I32.sub sl start) = true) := by
    rw [decide_eq_true_eq]; change ¬ (Pion.I32.sub sl start).val < len.val; omega
  rw [ite_eq_right hc3]
  have hnew : (Pion.Bytes.new len).val.length = len.val.toNat := by
    simp only [Pion.Bytes.new, Pion.listMake, List.length_replicate]
  have hspec : Spec (http3.copy_slice_loop0 len src start 0#i32 (Pion.Bytes.new len))
      (fun r => r.2.val.length = len.val.toNat ∧
        ∀ j < len.val.toNat, r.2.val[j]? = src.val[start.val.toNat + j]?) := by
    unfold http3.copy_slice_loop0
    refine spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ len.val ∧
        s.2.val.length = len.val.toNat ∧
        ∀ j < s.1.val.toNat, s.2.val[j]? = src.val[start.val.toNat + j]?)
      (fun s => (len.val - s.1.val).toNat)
      (fun r : I32 × Pion.Bytes => r.2.val.length = len.val.toNat ∧
        ∀ j < len.val.toNat, r.2.val[j]? = src.val[start.val.toNat + j]?)
      ?_ (0#i32, Pion.Bytes.new len) ⟨by rw [zero], by rw [zero]; omega, hnew,
        fun j hj => by rw [zero] at hj; simp at hj⟩
    rintro ⟨i, o⟩ ⟨i0, i1, olen, oall⟩
    dsimp only at i0 i1 olen oall ⊢
    unfold http3.copy_slice_loop0.body
    split
    · rename_i hi
      change i.val < len.val at hi
      have hsi := i32_add start i (by omega) (by omega)
      refine spec_bind (bytes_get_spec src (Pion.I32.add start i) (by rw [hsi]; omega)
        (by rw [hsi]; omega)) (fun b hb => ?_)
      refine spec_bind (bytes_set_spec o i b i0 (by omega)) (fun o' ho' => ?_)
      have hs := succ_i32 i i0 (by omega)
      have hnat : (start.val + i.val).toNat = start.val.toNat + i.val.toNat := by omega
      refine spec_ok ⟨⟨by dsimp only; rw [hs]; omega, by dsimp only; rw [hs]; omega,
        by rw [ho', List.length_set]; exact olen, ?_⟩, by dsimp only; rw [hs]; omega⟩
      intro j hj
      rw [hs] at hj
      rw [ho']
      by_cases hji : j < i.val.toNat
      · rw [List.getElem?_set_ne (by omega)]
        exact oall j hji
      · have hj' : j = i.val.toNat := by omega
        subst hj'
        rw [List.getElem?_set_self (by omega)]
        rw [hsi, hnat] at hb
        exact hb.symm
    · rename_i hi
      change ¬ i.val < len.val at hi
      refine spec_ok ⟨olen, fun j hj => oall j (by omega)⟩
  obtain ⟨⟨r1, r2⟩, hr, hlen', hall⟩ := hspec
  rw [hr, bind_ok]
  change ok r2 = ok ⟨(src.val.drop start.val.toNat).take len.val.toNat⟩
  apply congrArg ok
  cases r2 with
  | mk l =>
    congr 1
    exact list_drop_take_ext_getElem src.val l start.val.toNat len.val.toNat
      hlen' (by omega) hall

private theorem append_payload_spec (self : http3.CapsuleDecoder) (src : Pion.Bytes) (pos take : I32)
    (hp : 0 ≤ pos.val) (ht : 0 ≤ take.val) (hfit : pos.val + take.val ≤ src.val.length)
    (hmax : src.val.length ≤ 2147483647) :
    http3.CapsuleDecoder.append_payload self src pos take =
      ok { self with payload := ⟨self.payload.val ++ (src.val.drop pos.val.toNat).take take.val.toNat⟩ } := by
  have zero : (0#i32 : I32).val = 0 := rfl
  have hspec : Spec (http3.CapsuleDecoder.append_payload_loop0 take src pos 0#i32 self)
      (fun r => r.2 = { self with payload := ⟨self.payload.val ++ (src.val.drop pos.val.toNat).take take.val.toNat⟩ }) := by
    unfold http3.CapsuleDecoder.append_payload_loop0
    refine spec_loop _ (fun s : I32 × http3.CapsuleDecoder => 0 ≤ s.1.val ∧ s.1.val ≤ take.val ∧
        s.2 = { self with payload := ⟨self.payload.val ++ (src.val.drop pos.val.toNat).take s.1.val.toNat⟩ })
      (fun s => (take.val - s.1.val).toNat)
      (fun r : I32 × http3.CapsuleDecoder =>
        r.2 = { self with payload := ⟨self.payload.val ++ (src.val.drop pos.val.toNat).take take.val.toNat⟩ })
      ?_ (0#i32, self) ⟨by rw [zero], by rw [zero]; omega, by rw [zero]; simp⟩
    rintro ⟨i, s⟩ ⟨i0, i1, hs_eq⟩
    dsimp only at i0 i1 hs_eq ⊢
    unfold http3.CapsuleDecoder.append_payload_loop0.body
    split
    · rename_i hi
      change i.val < take.val at hi
      have hpi := i32_add pos i (by omega) (by omega)
      refine spec_bind (bytes_get_spec src (Pion.I32.add pos i) (by rw [hpi]; omega)
        (by rw [hpi]; omega)) (fun b hb => ?_)
      have hs := succ_i32 i i0 (by omega)
      refine spec_ok ⟨⟨by dsimp only; rw [hs]; omega, by dsimp only; rw [hs]; omega, ?_⟩,
        by dsimp only; rw [hs]; omega⟩
      have hdrop : (src.val.drop pos.val.toNat)[i.val.toNat]? = some b := by
        rw [List.getElem?_drop, ← hb, hpi]
        congr 2
        omega
      have htake := list_take_succ_of_getElem? (src.val.drop pos.val.toNat) i.val.toNat b hdrop
      have hnat : (Pion.I32.add i 1#i32).val.toNat = i.val.toNat + 1 := by omega
      rw [hs_eq]
      simp only [Pion.Array.push, hnat, htake, List.append_assoc]
    · rename_i hi
      change ¬ i.val < take.val at hi
      refine spec_ok ?_
      have hie : i.val = take.val := by omega
      rw [hs_eq, hie]
  obtain ⟨⟨r1, r2⟩, hr, hres⟩ := hspec
  unfold http3.CapsuleDecoder.append_payload
  dsimp only
  rw [hr, bind_ok]
  exact congrArg ok hres

/-- Byte-by-byte reference step for `http3.CapsuleDecoder`. -/
def step_byte (d : http3.CapsuleDecoder) (b : U8) :
    Result (Pion.Res (Option http3.RawCapsule) http3.H3Error × http3.CapsuleDecoder) := do
  if d.remaining = 0#u64 then
    let (res, d1) ← http3.CapsuleDecoder.take_header_byte d b
    match res with
    | .Ok complete =>
      if complete && d1.remaining = 0#u64 then
        if !d1.skip_body then
          ok (.Ok (some (http3.RawCapsule.mk d1.kind (Pion.Bytes.new 0#i32))), d1)
        else
          ok (.Ok none, d1)
      else
        ok (.Ok none, d1)
    | .Err err =>
      ok (.Err err, d1)
  else if d.skip_body then
    ok (.Ok none, { d with remaining := Pion.U64.sub d.remaining 1#u64 })
  else if d.remaining = 1#u64 then
    ok (.Ok (some (http3.RawCapsule.mk d.kind ⟨d.payload.val ++ [b]⟩)),
      { d with payload := ⟨[]⟩, remaining := 0#u64 })
  else
    ok (.Ok none, { d with payload := ⟨d.payload.val ++ [b]⟩, remaining := Pion.U64.sub d.remaining 1#u64 })

/-- Byte-by-byte reference run over a list of bytes. -/
def run_bytes : http3.CapsuleDecoder → List U8 → List http3.RawCapsule →
    Result (Pion.Res (List http3.RawCapsule) http3.H3Error × http3.CapsuleDecoder)
  | d, [], acc => ok (.Ok acc, d)
  | d, b :: bs, acc => do
    let (r, d1) ← step_byte d b
    match r with
    | .Ok (some cap) => run_bytes d1 bs (acc ++ [cap])
    | .Ok none => run_bytes d1 bs acc
    | .Err err => ok (.Err err, d1)

def emitList (o : Option http3.RawCapsule) : List http3.RawCapsule :=
  match o with
  | none => []
  | some c => [c]

theorem run_bytes_cons (d : http3.CapsuleDecoder) (b : U8) (bs : List U8)
    (acc : List http3.RawCapsule) :
    run_bytes d (b :: bs) acc =
      Aeneas.Std.bind (step_byte d b) fun x =>
        match x.1 with
        | .Ok (some cap) => run_bytes x.2 bs (acc ++ [cap])
        | .Ok none => run_bytes x.2 bs acc
        | .Err err => ok (.Err err, x.2) := rfl

theorem run_bytes_acc (d : http3.CapsuleDecoder) (bs : List U8) (p q : List http3.RawCapsule)
    (res : Pion.Res (List http3.RawCapsule) http3.H3Error) (d' : http3.CapsuleDecoder)
    (h : run_bytes d bs q = ok (res, d')) :
    run_bytes d bs (p ++ q) = ok (match res with | .Ok rs => .Ok (p ++ rs) | .Err e => .Err e, d') := by
  cases res with
  | Err e =>
    dsimp only
    induction bs generalizing d q with
    | nil =>
      simp only [run_bytes, ok.injEq, Prod.mk.injEq] at h
      rcases h with ⟨h1, _⟩
      cases h1
    | cons b tl ih =>
      rw [run_bytes_cons] at h ⊢
      obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok h
      rw [hr, bind_ok]
      dsimp only at htail ⊢
      cases r with
      | Err err => exact htail
      | Ok oc =>
        cases oc with
        | none => exact ih d1 q htail
        | some cap =>
          dsimp only
          simpa [List.append_assoc] using ih d1 (q ++ [cap]) htail
  | Ok rs =>
    dsimp only
    induction bs generalizing d q with
    | nil =>
      simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at h ⊢
      rcases h with ⟨rfl, rfl⟩
      simp
    | cons b tl ih =>
      rw [run_bytes_cons] at h ⊢
      obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok h
      rw [hr, bind_ok]
      dsimp only at htail ⊢
      cases r with
      | Err err => simp at htail
      | Ok oc =>
        cases oc with
        | none => exact ih d1 q htail
        | some cap =>
          have h1 := ih d1 (q ++ [cap]) htail
          simpa [List.append_assoc] using h1

theorem run_bytes_acc_ok (d : http3.CapsuleDecoder) (bs : List U8)
    (acc rs : List http3.RawCapsule) (d' : http3.CapsuleDecoder)
    (h : run_bytes d bs [] = ok (.Ok rs, d')) :
    run_bytes d bs acc = ok (.Ok (acc ++ rs), d') := by
  simpa using run_bytes_acc d bs acc [] (.Ok rs) d' h

theorem run_bytes_append_ok (d : http3.CapsuleDecoder) (pref suff : List U8)
    (acc r1 : List http3.RawCapsule) (d1 : http3.CapsuleDecoder)
    (hp : run_bytes d pref acc = ok (.Ok r1, d1)) :
    run_bytes d (pref ++ suff) acc = run_bytes d1 suff r1 := by
  induction pref generalizing d acc with
  | nil =>
    simp only [List.nil_append, run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hp ⊢
    rcases hp with ⟨rfl, rfl⟩
    rfl
  | cons b tl ih =>
    simp only [List.cons_append]
    rw [run_bytes_cons] at hp ⊢
    obtain ⟨⟨r, d_step⟩, hr, htail⟩ := bind_eq_ok hp
    rw [hr, bind_ok]
    dsimp only at htail ⊢
    cases r with
    | Err e => simp at htail
    | Ok oc =>
      cases oc with
      | none => exact ih d_step acc htail
      | some cap => exact ih d_step (acc ++ [cap]) htail

theorem run_bytes_append_split_ok (d : http3.CapsuleDecoder) (pref suff : List U8)
    (rcomb : List http3.RawCapsule) (dcomb : http3.CapsuleDecoder)
    (hc : run_bytes d (pref ++ suff) [] = ok (.Ok rcomb, dcomb)) :
    ∃ r1 d1 r2, run_bytes d pref [] = ok (.Ok r1, d1) ∧
      run_bytes d1 suff [] = ok (.Ok r2, dcomb) ∧ rcomb = r1 ++ r2 := by
  suffices ∀ acc, run_bytes d (pref ++ suff) acc = ok (.Ok rcomb, dcomb) →
      ∃ r1 d1 r2, run_bytes d pref acc = ok (.Ok r1, d1) ∧
        run_bytes d1 suff [] = ok (.Ok r2, dcomb) ∧ rcomb = r1 ++ r2 by
    exact this [] hc
  clear hc
  induction pref generalizing d with
  | nil =>
    intro acc h
    simp only [List.nil_append] at h
    suffices ∀ a, run_bytes d suff a = ok (.Ok rcomb, dcomb) →
        ∃ r2, run_bytes d suff [] = ok (.Ok r2, dcomb) ∧ rcomb = a ++ r2 by
      obtain ⟨r2, hr2, hrc⟩ := this acc h
      exact ⟨acc, d, r2, rfl, hr2, hrc⟩
    clear h
    intro a ha
    revert ha
    induction suff generalizing d a with
    | nil =>
      intro ha
      simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at ha
      rcases ha with ⟨h1, rfl⟩
      exact ⟨[], rfl, by simp [h1]⟩
    | cons b bs ihs =>
      intro ha
      rw [run_bytes_cons] at ha ⊢
      obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok ha
      cases r with
      | Err e => simp at htail
      | Ok oc =>
        dsimp only at htail
        cases oc with
        | none =>
          obtain ⟨r2, hr2, hrc⟩ := ihs d1 a htail
          refine ⟨r2, ?_, hrc⟩
          rw [hr, bind_ok]
          exact hr2
        | some cap =>
          obtain ⟨r2, hr2, hrc⟩ := ihs d1 (a ++ [cap]) htail
          have hr2' := run_bytes_acc d1 bs [cap] [] (.Ok r2) dcomb hr2
          refine ⟨cap :: r2, ?_, by simpa [List.append_assoc] using hrc⟩
          rw [hr, bind_ok]
          exact hr2'
  | cons b tl ih =>
    intro acc h
    simp only [List.cons_append] at h
    rw [run_bytes_cons] at h
    obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok h
    cases r with
    | Err e => simp at htail
    | Ok oc =>
      dsimp only at htail
      cases oc with
      | none =>
        obtain ⟨r1, d1', r2, hr1, hr2, heq⟩ := ih d1 acc htail
        refine ⟨r1, d1', r2, ?_, hr2, heq⟩
        rw [run_bytes_cons, hr, bind_ok]
        exact hr1
      | some cap =>
        obtain ⟨r1, d1', r2, hr1, hr2, heq⟩ := ih d1 (acc ++ [cap]) htail
        refine ⟨r1, d1', r2, ?_, hr2, heq⟩
        rw [run_bytes_cons, hr, bind_ok]
        exact hr1

theorem run_bytes_out_len (d : http3.CapsuleDecoder) (bs : List U8) (acc rs : List http3.RawCapsule)
    (d' : http3.CapsuleDecoder) (h : run_bytes d bs acc = ok (.Ok rs, d')) :
    rs.length ≤ acc.length + bs.length := by
  induction bs generalizing d acc with
  | nil =>
    simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at h
    rcases h with ⟨rfl, rfl⟩
    simp
  | cons b tl ih =>
    unfold run_bytes at h
    obtain ⟨⟨r, d1⟩, _, htail⟩ := bind_eq_ok h
    cases r with
    | Err _ => simp at htail
    | Ok oc =>
      cases oc with
      | none =>
        have := ih d1 acc htail
        simp; omega
      | some cap =>
        have := ih d1 (acc ++ [cap]) htail
        simp at this ⊢; omega

private theorem run_bytes_body_consume (d : http3.CapsuleDecoder) (bs rest : List U8)
    (acc : List http3.RawCapsule) (takeU : U64)
    (hinv : DecoderInv d) (hrem0 : 0 < d.remaining.val)
    (htake : takeU.val = bs.length) (hfit : bs.length ≤ d.remaining.val) :
    ∃ d' emitted,
      (if d.skip_body then
        d' = { d with remaining := Pion.U64.sub d.remaining takeU } ∧ emitted = none
      else if bs.length = d.remaining.val then
        d' = { d with payload := ⟨[]⟩, remaining := 0#u64 } ∧
        emitted = some (http3.RawCapsule.mk d.kind ⟨d.payload.val ++ bs⟩)
      else
        d' = { d with payload := ⟨d.payload.val ++ bs⟩, remaining := Pion.U64.sub d.remaining takeU } ∧
        emitted = none) ∧
      DecoderInv d' ∧
      run_bytes d (bs ++ rest) acc = run_bytes d' rest (acc ++ emitList emitted) := by
  induction bs generalizing d acc takeU with
  | nil =>
    simp only [List.length_nil] at htake hfit
    have htz : takeU = 0#u64 := u64_ext_of_val (by rw [htake]; rfl)
    subst htz
    have hrem : ¬ (0 = d.remaining.val) := by omega
    have hsub : Pion.U64.sub d.remaining 0#u64 = d.remaining :=
      u64_ext_of_val (by rw [u64_sub _ _ (by simp)]; simp)
    by_cases hs : d.skip_body
    · refine ⟨d, none, ?_, hinv, by simp [emitList]⟩
      rw [ite_eq_left hs, hsub]
      cases d; exact ⟨rfl, rfl⟩
    · have hsb_false : d.skip_body = false := Bool.eq_false_iff.mpr hs
      refine ⟨d, none, ?_, hinv, by simp [emitList]⟩
      simp only [List.length_nil]
      rw [ite_eq_right hs, ite_eq_right hrem, hsub]
      cases d; simp
  | cons b bs ih =>
    have hrem_ne : ¬ d.remaining = 0#u64 := by
      intro heq; rw [heq] at hrem0; contradiction
    have hone : (1#u64 : U64).val = 1 := rfl
    have hstep : step_byte d b = ok (if d.skip_body then
        (.Ok none, { d with remaining := Pion.U64.sub d.remaining 1#u64 })
      else if d.remaining = 1#u64 then
        (.Ok (some (http3.RawCapsule.mk d.kind ⟨d.payload.val ++ [b]⟩)),
          { d with payload := ⟨[]⟩, remaining := 0#u64 })
      else
        (.Ok none, { d with payload := ⟨d.payload.val ++ [b]⟩, remaining := Pion.U64.sub d.remaining 1#u64 })) := by
      unfold step_byte
      rw [ite_eq_right hrem_ne]
      by_cases hs : d.skip_body
      · simp [hs]
      · simp [hs]
        by_cases hr1 : d.remaining = 1#u64 <;> simp [hr1]
    rcases hinv with ⟨⟨hlim, hu0, hu16, hhdr, hpl, hprem, hnotskip⟩, hskip⟩
    simp only [List.length_cons] at htake hfit
    by_cases hs : d.skip_body
    · set d1 : http3.CapsuleDecoder := { d with remaining := Pion.U64.sub d.remaining 1#u64 }
      have hs1 : d1.skip_body = true := hs
      have hrem1 : d1.remaining.val = d.remaining.val - 1 := u64_sub d.remaining 1#u64 hrem0
      have hinv1 : DecoderInv d1 := by
        refine ⟨⟨hlim, hu0, hu16, hhdr, hpl, fun _ => hskip hs, fun hns => absurd hs hns⟩, fun _ => hskip hs⟩
      cases bs with
      | nil =>
        have htu1 : takeU = 1#u64 := u64_ext_of_val (by simp [htake])
        subst htu1
        refine ⟨d1, none, ?_, hinv1, ?_⟩
        · simp [hs, d1]
        · simp only [List.cons_append, List.nil_append, emitList, List.append_nil]
          rw [run_bytes_cons, hstep, bind_ok]
          simp [hs, d1]
      | cons b2 bs' =>
        set tu' : U64 := Pion.U64.sub takeU 1#u64
        have htu' : tu'.val = (b2 :: bs').length := by
          rw [u64_sub takeU 1#u64 (by rw [htake]; simp), htake, hone]
          simp
        obtain ⟨d', em', hspec', hinv', hrun'⟩ :=
          ih d1 acc tu' hinv1 (by simp only [List.length_cons] at hfit; omega) htu'
            (by simp only [List.length_cons] at hfit ⊢; omega)
        refine ⟨d', em', ?_, hinv', ?_⟩
        · simp only [hs, hs1, ite_true] at hspec' ⊢
          rcases hspec' with ⟨rfl, rfl⟩
          refine ⟨?_, rfl⟩
          congr 1
          apply u64_ext_of_val
          rw [u64_sub d1.remaining tu' (by omega), hrem1, htu',
              u64_sub d.remaining takeU (by omega), htake]
          simp only [List.length_cons]
          omega
        · simp only [List.cons_append]
          rw [run_bytes_cons, hstep, bind_ok]
          simp only [hs, ite_true]
          exact hrun'
    · have hsb_false : d.skip_body = false := Bool.eq_false_iff.mpr hs
      by_cases hr1 : d.remaining = 1#u64
      · have hlen1 : d.remaining.val = 1 := by rw [hr1]; rfl
        have hbsnil : bs = [] := by
          cases bs with
          | nil => rfl
          | cons _ _ => simp at hfit; omega
        subst hbsnil
        set cap := http3.RawCapsule.mk d.kind ⟨d.payload.val ++ [b]⟩
        set d1 : http3.CapsuleDecoder := { d with payload := ⟨[]⟩, remaining := 0#u64 }
        have hinv1 : DecoderInv d1 := by
          refine ⟨⟨hlim, hu0, hu16, hhdr, by simp [d1]; exact hlim, fun _ => rfl, fun _ => by simp [d1]; exact hlim⟩,
                  fun _ => rfl⟩
        refine ⟨d1, some cap, ?_, hinv1, ?_⟩
        · simp [hsb_false, d1, hlen1, cap]
        · simp only [List.cons_append, List.nil_append, emitList]
          rw [run_bytes_cons, hstep, bind_ok]
          simp [hsb_false, hr1, d1, cap]
      · have hremgt1 : 1 < d.remaining.val := by
          have : d.remaining.val ≠ 1 := fun h => hr1 (u64_ext_of_val (by rw [h, hone]))
          omega
        have hbound := hnotskip hs
        set d1 : http3.CapsuleDecoder :=
          { d with payload := ⟨d.payload.val ++ [b]⟩, remaining := Pion.U64.sub d.remaining 1#u64 }
        have hsb1 : d1.skip_body = false := hsb_false
        have hrem1 : d1.remaining.val = d.remaining.val - 1 := u64_sub d.remaining 1#u64 hrem0
        have hd1_lim : d1.limit = d.limit := rfl
        have hd1_u : d1.used = d.used := rfl
        have hd1_h : d1.header = d.header := rfl
        have hd1_pl : d1.payload.val.length = d.payload.val.length + 1 := by
          simp only [d1, List.length_append, List.length_cons, List.length_nil]
        have hinv1 : DecoderInv d1 := by
          refine ⟨⟨by rw [hd1_lim]; exact hlim, by rw [hd1_u]; exact hu0, by rw [hd1_u]; exact hu16,
            by rw [hd1_h]; exact hhdr, by rw [hd1_pl, hd1_lim]; omega,
            fun h => by rw [hrem1] at h; omega,
            fun _ => by rw [hd1_pl, hrem1, hd1_lim]; omega⟩,
            fun hs' => absurd hs' hs⟩
        cases bs with
        | nil =>
          have htu1 : takeU = 1#u64 := u64_ext_of_val (by simp [htake])
          subst htu1
          refine ⟨d1, none, ?_, hinv1, ?_⟩
          · simp [hsb_false, d1, show ¬ (1 = d.remaining.val) by omega]
          · simp only [List.cons_append, List.nil_append, emitList, List.append_nil]
            rw [run_bytes_cons, hstep, bind_ok]
            simp [hsb_false, hr1, d1]
        | cons b2 bs' =>
          set tu' : U64 := Pion.U64.sub takeU 1#u64
          have htu' : tu'.val = (b2 :: bs').length := by
            rw [u64_sub takeU 1#u64 (by rw [htake]; simp), htake, hone]
            simp
          obtain ⟨d', em', hspec', hinv', hrun'⟩ :=
            ih d1 acc tu' hinv1 (by omega) htu' (by simp at hfit ⊢; omega)
          refine ⟨d', em', ?_, hinv', ?_⟩
          · simp only [hsb_false, hsb1] at hspec' ⊢
            by_cases hfull : bs'.length + 1 = d.remaining.val - 1
            · have hfull' : (b2 :: bs').length = d1.remaining.val := by simp [hrem1, hfull]
              have hfull0 : (b :: b2 :: bs').length = d.remaining.val := by simp; omega
              simp only [hfull', ite_true, hfull0] at hspec' ⊢
              rcases hspec' with ⟨rfl, rfl⟩
              exact ⟨rfl, by simp [d1, List.append_assoc]⟩
            · have hnot1 : ¬ (b2 :: bs').length = d1.remaining.val := by simp [hrem1, hfull]
              have hnot0 : ¬ (b :: b2 :: bs').length = d.remaining.val := by simp; omega
              simp only [hnot1, ite_false, hnot0] at hspec' ⊢
              rcases hspec' with ⟨rfl, rfl⟩
              refine ⟨?_, rfl⟩
              simp only [d1, List.append_assoc]
              congr 1
              apply u64_ext_of_val
              rw [u64_sub d1.remaining tu' (by omega), hrem1, htu',
                  u64_sub d.remaining takeU (by omega), htake]
              simp
              omega
          · simp only [List.cons_append]
            rw [run_bytes_cons, hstep, bind_ok]
            simp only [hsb_false, hr1, ite_false]
            exact hrun'

private theorem take_step_body_spec (self2 : http3.CapsuleDecoder) (chunk : Pion.Bytes) (pos2 : I32)
    (acc : List http3.RawCapsule) (rest : List U8)
    (hinv : DecoderInv self2) (hrem0 : 0 < self2.remaining.val)
    (hp0 : 0 ≤ pos2.val) (hp1 : pos2.val ≤ chunk.val.length)
    (hmax : chunk.val.length ≤ 2147483647) :
    Spec (do
      let __t_6 ← Pion.Bytes.length chunk
      let available := (Pion.I32.sub __t_6 pos2)
      let avail_u64 := (Pion.I64.to_uint64 (Pion.I32.to_int64 available))
      let complete_1 := (decide (self2.remaining <= avail_u64))
      let take := (if complete_1 then (Pion.I64.to_int (Pion.U64.to_int64 self2.remaining)) else available)
      let emitted_1 := (none : (Option http3.RawCapsule))
      let __s1 : (Sum ((Pion.Res (Std.I32 × (Option http3.RawCapsule)) H3Error) × http3.CapsuleDecoder) ((Option http3.RawCapsule) × http3.CapsuleDecoder)) ← do
        if (!self2.skip_body) then
          let __t_8 ← do
            if complete_1 then
              let __t_7 ← Pion.Array.length self2.payload
              ok (__t_7 == 0#i32)
            else
              ok false
          if __t_8 then
            let __t_9 ← http3.copy_slice chunk pos2 take
            let emitted_11 := (some (http3.RawCapsule.mk self2.kind __t_9) : (Option http3.RawCapsule))
            ok (.inr (emitted_11, self2))
          else
            let __t_10 ← Pion.Array.length self2.payload
            if __t_10 > (Pion.I32.sub self2.limit take) then
              ok (.inl ((Pion.Res.Err (H3Error.LimitExceeded ("capsule buffered bytes exceed limit")) : (Pion.Res (Std.I32 × (Option http3.RawCapsule)) H3Error)), self2))
            else
              let self3 ← http3.CapsuleDecoder.append_payload self2 chunk pos2 take
              if complete_1 then
                let body ← http3.bytes_from_array self3.payload
                let emitted_12 := (some (http3.RawCapsule.mk self3.kind body) : (Option http3.RawCapsule))
                let self4 := { self3 with payload := (Pion.Array.clear self3.payload) }
                ok (.inr (emitted_12, self4))
              else
                ok (.inr (emitted_1, self3))
        else
          ok (.inr (emitted_1, self2))
      match __s1 with
      | .inl __r1 => ok __r1
      | .inr (emitted_13, self5) =>
        let self6 := { self5 with remaining := (Pion.U64.sub self5.remaining (Pion.I64.to_uint64 (Pion.I32.to_int64 take))) }
        ok ((Pion.Res.Ok ((Pion.I32.add pos2 take), emitted_13) : (Pion.Res (Std.I32 × (Option http3.RawCapsule)) H3Error)), self6))
      (fun (res, self') =>
        ∃ pos' emitted,
          res = .Ok (pos', emitted) ∧
          DecoderInv self' ∧
          pos'.val ≤ chunk.val.length ∧
          (pos2.val < chunk.val.length → pos2.val < pos'.val) ∧
          (pos2.val = chunk.val.length → pos' = pos2 ∧ self' = self2 ∧ emitted = none) ∧
          self'.limit = self2.limit ∧ self'.max_known_kind = self2.max_known_kind ∧
          self'.skip_oversized_datagram = self2.skip_oversized_datagram ∧
          self'.failure = self2.failure ∧ self'.finished = self2.finished ∧
          run_bytes self2 (chunk.val.drop pos2.val.toNat ++ rest) acc =
            run_bytes self' (chunk.val.drop pos'.val.toNat ++ rest) (acc ++ emitList emitted) ∧
          ((pos'.val < chunk.val.length ∨ emitted ≠ none) →
            (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val)) := by
  obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
  set available := Pion.I32.sub len pos2
  have hav_val : available.val = chunk.val.length - pos2.val :=
    i32_sub len pos2 (by omega) (by omega) |>.trans (by omega)
  set avail_u64 := Pion.I64.to_uint64 (Pion.I32.to_int64 available)
  have hav_u64 : avail_u64.val = (chunk.val.length - pos2.val).toNat := by
    rw [i32_to_uint64_val available (by omega), hav_val]
  set complete_1 := decide (self2.remaining <= avail_u64)
  set take := if complete_1 then Pion.I64.to_int (Pion.U64.to_int64 self2.remaining) else available
  have hcomp_iff : complete_1 = true ↔ self2.remaining.val ≤ (chunk.val.length - pos2.val).toNat := by
    simp only [complete_1, decide_eq_true_eq]
    show self2.remaining.val ≤ avail_u64.val ↔ _
    rw [hav_u64]
  have htake_val : take.val = if (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val
      then (self2.remaining.val : Int) else chunk.val.length - pos2.val := by
    by_cases hc : complete_1 = true
    · have hle : self2.remaining.val ≤ (chunk.val.length - pos2.val).toNat := hcomp_iff.mp hc
      have hle' : (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val := by omega
      simp only [take, hc, ite_true, ite_eq_left hle']
      exact u64_to_i32_val self2.remaining (by omega)
    · have hgt : ¬ (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val := by
        intro hle; exact hc (hcomp_iff.mpr (by omega))
      have hcf : complete_1 = false := Bool.eq_false_iff.mpr hc
      simp only [take, hcf, Bool.false_eq_true, ite_false, ite_eq_right hgt]
      exact hav_val
  have htake_le_av : 0 ≤ take.val ∧ take.val ≤ available.val := by omega
  have htake_le_rem : take.val ≤ self2.remaining.val := by omega
  have hpos'_val : (Pion.I32.add pos2 take).val = pos2.val + take.val :=
    i32_add pos2 take (by omega) (by omega)
  set takeU := Pion.I64.to_uint64 (Pion.I32.to_int64 take)
  have htakeU : takeU.val = take.val.toNat := i32_to_uint64_val take (by omega)
  set slice := (chunk.val.drop pos2.val.toNat).take take.val.toNat
  have hslice_len : slice.length = take.val.toNat := by
    rw [List.length_take, List.length_drop]
    omega
  have hsplit_list : chunk.val.drop pos2.val.toNat =
      slice ++ chunk.val.drop (Pion.I32.add pos2 take).val.toNat := by
    have := List.take_append_drop take.val.toNat (chunk.val.drop pos2.val.toNat)
    rw [List.drop_drop] at this
    rw [← this]
    congr 2
    omega
  obtain ⟨d', emitted, hbody_spec, hinv', hrun_eq⟩ := run_bytes_body_consume self2 slice
    (chunk.val.drop (Pion.I32.add pos2 take).val.toNat ++ rest) acc takeU hinv hrem0
    (by rw [htakeU, hslice_len]) (by rw [hslice_len]; omega)
  have hrun_full : run_bytes self2 (chunk.val.drop pos2.val.toNat ++ rest) acc =
      run_bytes d' (chunk.val.drop (Pion.I32.add pos2 take).val.toNat ++ rest) (acc ++ emitList emitted) := by
    rw [hsplit_list, List.append_assoc]
    exact hrun_eq
  rcases hinv with ⟨⟨hlim, hu0, hu16, hhdr, hpl, hprem, hnotskip⟩, hskip⟩
  by_cases hs : self2.skip_body
  · simp only [hs, ite_true] at hbody_spec
    rcases hbody_spec with ⟨rfl, rfl⟩
    have hinv_g : DecoderInv { self2 with remaining := Pion.U64.sub self2.remaining takeU } := by
      simpa [hs] using hinv'
    have hrun_g : run_bytes self2 (chunk.val.drop pos2.val.toNat ++ rest) acc =
        run_bytes { self2 with remaining := Pion.U64.sub self2.remaining takeU }
          (chunk.val.drop (Pion.I32.add pos2 take).val.toNat ++ rest) (acc ++ emitList none) := by
      simpa [hs] using hrun_full
    refine ⟨(.Ok (Pion.I32.add pos2 take, none), { self2 with remaining := Pion.U64.sub self2.remaining takeU }),
      ?_, Pion.I32.add pos2 take, none, rfl, hinv_g, by omega, fun h => by omega, fun h => ?_,
      rfl, rfl, rfl, rfl, rfl, hrun_g, ?_⟩
    · rw [hlen, bind_ok]; dsimp only
      simp only [hs, Bool.not_true, Bool.false_eq_true, ite_false, bind_ok]
      rfl
    · have htz : take = 0#i32 := by have h0 : (0#i32 : I32).val = 0 := rfl; exact i32_ext_of_val (by omega)
      have htu0 : takeU = 0#u64 := u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [hz, htakeU]; omega)
      refine ⟨i32_ext_of_val (by have h0 : (0#i32 : I32).val = 0 := rfl; omega), ?_, rfl⟩
      cases self2 with | mk l mk_ so hdr u k rem sb pay f fin =>
      simp only [htu0]
      congr 1
      apply u64_ext_of_val
      rw [u64_sub _ _ (by exact Nat.zero_le _)]
      have hz : (0#u64 : U64).val = 0 := rfl
      omega
    · intro h
      by_contra hgt
      have htk : take.val = chunk.val.length - pos2.val := by rw [htake_val, ite_eq_right hgt]
      rcases h with hlt | hne
      · omega
      · exact hne rfl
  · have hsb_false : self2.skip_body = false := Bool.eq_false_iff.mpr hs
    have hrem_bound := hnotskip hs
    have hlim_max := i32_max self2.limit
    have hsub_lim := i32_sub self2.limit take (by omega) (by omega)
    obtain ⟨pl, hpl_spec, hplv⟩ := array_length_spec self2.payload (by omega)
    have hnot_ov : ¬ pl > Pion.I32.sub self2.limit take := by
      change ¬ (Pion.I32.sub self2.limit take).val < pl.val
      omega
    have hcomp_slice : slice.length = self2.remaining.val ↔ complete_1 = true := by
      rw [hslice_len]
      constructor
      · intro h; apply hcomp_iff.mpr; omega
      · intro h; have := hcomp_iff.mp h; omega
    by_cases hfast : complete_1 = true ∧ self2.payload.val.length = 0
    · rcases hfast with ⟨hc, hp0_len⟩
      have hle_rem : (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val := by
        have := hcomp_iff.mp hc; omega
      have htake_eq : take.val = self2.remaining.val := by
        rw [htake_val, ite_eq_left hle_rem]
      have hposlt : 0 < take.val := by omega
      have hcs := copy_slice_spec chunk pos2 take hp0 hposlt (by omega) hmax
      have hsl_full : slice.length = self2.remaining.val := hcomp_slice.mpr hc
      simp only [hs, hsl_full, ite_true] at hbody_spec
      rcases hbody_spec with ⟨rfl, rfl⟩
      have hrem_zero : Pion.U64.sub self2.remaining takeU = 0#u64 :=
        u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [u64_sub _ _ (by omega), htakeU, hz]; omega)
      have hdec_eq : ({ self2 with remaining := Pion.U64.sub self2.remaining takeU } : http3.CapsuleDecoder) =
          { self2 with payload := ⟨[]⟩, remaining := 0#u64, skip_body := false } := by
        cases self2 with | mk l mk_ so hdr u k rem sb pay f fin =>
        simp only at hsb_false hp0_len
        have hpay : pay = ⟨[]⟩ := by cases pay; simp_all
        simp only [hrem_zero, hpay, hsb_false]
      have hpay0 : self2.payload.val = [] := List.eq_nil_of_length_eq_zero hp0_len
      refine ⟨(.Ok (Pion.I32.add pos2 take, some (http3.RawCapsule.mk self2.kind ⟨slice⟩)),
          { self2 with remaining := Pion.U64.sub self2.remaining takeU }),
        ?_, Pion.I32.add pos2 take, some (http3.RawCapsule.mk self2.kind ⟨slice⟩), rfl,
        by rw [hdec_eq]; exact hinv', by omega, fun _ => by omega, fun h => by omega,
        rfl, rfl, rfl, rfl, rfl, ?_, fun _ => hle_rem⟩
      · rw [hlen, bind_ok]; dsimp only
        simp only [hsb_false, Bool.not_false, ite_true]
        have hpl_bind : (do let __t_7 ← Pion.Array.length self2.payload; ok (__t_7 == 0#i32)) = ok true := by
          rw [hpl_spec, bind_ok]
          have h0 : (0#i32 : I32).val = 0 := rfl
          simp [i32_ext_of_val (by omega : pl.val = (0#i32 : I32).val)]
        rw [ite_eq_left hc, hpl_bind, bind_ok]
        rw [ite_eq_left rfl, hcs, bind_ok, bind_ok]
        try simp only [available, avail_u64, complete_1, take, takeU, slice]
        simp only [hsb_false]
      · rw [hdec_eq]
        simp only [emitList, hpay0, List.nil_append] at hrun_full ⊢
        exact hrun_full
    · have hap := append_payload_spec self2 chunk pos2 take hp0 (by omega) (by omega) hmax
      set self3 : http3.CapsuleDecoder :=
        { self2 with payload := ⟨self2.payload.val ++ slice⟩ }
      have hlen3 : self3.payload.val.length ≤ 2147483647 := by
        simp only [self3, List.length_append, hslice_len]; omega
      by_cases hc : complete_1 = true
      · have hle_rem : (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val := by
          have := hcomp_iff.mp hc; omega
        have htake_eq : take.val = self2.remaining.val := by
          rw [htake_val, ite_eq_left hle_rem]
        have hpl_ne : ¬ pl == 0#i32 := by
          intro heq; apply hfast; refine ⟨hc, ?_⟩
          have : pl.val = 0 := by rw [beq_iff_eq.mp heq]; rfl
          omega
        have hbfa := bytes_from_array_spec self3.payload hlen3
        have hsl_full : slice.length = self2.remaining.val := hcomp_slice.mpr hc
        simp only [hs, hsl_full, ite_true] at hbody_spec
        rcases hbody_spec with ⟨rfl, rfl⟩
        have hrem3 : self3.remaining = self2.remaining := rfl
        have hrem_zero : Pion.U64.sub self3.remaining takeU = 0#u64 :=
          u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [u64_sub _ _ (by rw [hrem3]; omega), hrem3, htakeU, hz]; omega)
        let lhs3 : http3.CapsuleDecoder := { self3 with payload := Pion.Array.clear self3.payload, remaining := Pion.U64.sub self3.remaining takeU }
        let rhs3 : http3.CapsuleDecoder := { self2 with payload := ⟨[]⟩, remaining := 0#u64, skip_body := false }
        have hdec_eq : lhs3 = rhs3 := by
          dsimp only [lhs3, rhs3, self3]
          simp only [self3] at hrem_zero
          cases self2 with | mk l mk_ so hdr u k rem sb pay f fin =>
          simp only at hrem_zero hsb_false
          rw [hrem_zero, hsb_false]
          rfl
        refine ⟨(.Ok (Pion.I32.add pos2 take, some (http3.RawCapsule.mk self3.kind ⟨self3.payload.val⟩)), lhs3),
          ?_, Pion.I32.add pos2 take, some (http3.RawCapsule.mk self3.kind ⟨self3.payload.val⟩), rfl,
          by rw [hdec_eq]; exact hinv', by omega, fun _ => by omega, fun h => by omega,
          rfl, rfl, rfl, rfl, rfl, ?_, fun _ => hle_rem⟩
        · rw [hlen, bind_ok]; try dsimp only
          have hpl_bind : (do let __t_7 ← Pion.Array.length self2.payload; ok (__t_7 == 0#i32)) = ok false := by
            rw [hpl_spec, bind_ok]; simp [hpl_ne]
          simp only [hsb_false, Bool.not_false, ite_true]
          rw [ite_eq_left hc, hpl_bind, bind_ok]
          rw [ite_eq_right (by decide), hpl_spec, bind_ok]
          rw [ite_eq_right hnot_ov, hap, bind_ok]
          rw [ite_eq_left hc, hbfa, bind_ok, bind_ok]
        · rw [hdec_eq]
          simp only [emitList, self3] at hrun_full ⊢
          exact hrun_full
      · have hnotc : ¬ complete_1 = true := hc
        have hgt_rem : ¬ (self2.remaining.val : Int) ≤ chunk.val.length - pos2.val := by
          intro hle; exact hnotc (hcomp_iff.mpr (by omega))
        have htake_eq : take.val = chunk.val.length - pos2.val := by
          rw [htake_val, ite_eq_right hgt_rem]
        have hsl_nfull : ¬ slice.length = self2.remaining.val := fun h => hc (hcomp_slice.mp h)
        simp only [hs, hsl_nfull, ite_false] at hbody_spec
        rcases hbody_spec with ⟨rfl, rfl⟩
        let lhs4 : http3.CapsuleDecoder := { self3 with remaining := Pion.U64.sub self3.remaining takeU }
        let rhs4 : http3.CapsuleDecoder := { self2 with skip_body := false, payload := ⟨self2.payload.val ++ slice⟩, remaining := Pion.U64.sub self2.remaining takeU }
        have hdec_eq : lhs4 = rhs4 := by
          dsimp only [lhs4, rhs4, self3]
          cases self2 with | mk l mk_ so hdr u k rem sb pay f fin =>
          simp only at hsb_false
          rw [hsb_false]
        have hinv_g : DecoderInv lhs4 := by
          rw [hdec_eq]; exact hinv'
        have hrun_g : run_bytes self2 (chunk.val.drop pos2.val.toNat ++ rest) acc =
            run_bytes lhs4 (chunk.val.drop (Pion.I32.add pos2 take).val.toNat ++ rest) (acc ++ emitList none) := by
          rw [hdec_eq]; exact hrun_full
        refine ⟨(.Ok (Pion.I32.add pos2 take, none), lhs4),
          ?_, Pion.I32.add pos2 take, none, rfl, hinv_g, by omega, fun _ => by omega, fun h => ?_,
          rfl, rfl, rfl, rfl, rfl, hrun_g, fun h => by rcases h with hlt | hne <;> [omega; exact absurd rfl hne]⟩
        · rw [hlen, bind_ok]; try dsimp only
          have hbf : (if complete_1 then do let __t_7 ← Pion.Array.length self2.payload; ok (__t_7 == 0#i32) else ok false) = ok false :=
            ite_eq_right hnotc
          simp only [hsb_false, Bool.not_false, ite_true]
          rw [hbf, bind_ok]
          rw [ite_eq_right (by decide), hpl_spec, bind_ok]
          rw [ite_eq_right hnot_ov, hap, bind_ok]
          rw [ite_eq_right hnotc, bind_ok]
        · have htz : take = 0#i32 := by have h0 : (0#i32 : I32).val = 0 := rfl; exact i32_ext_of_val (by omega)
          have htu0 : takeU = 0#u64 := u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [hz, htakeU]; omega)
          have hsl0 : slice = [] := List.eq_nil_of_length_eq_zero (by omega)
          refine ⟨i32_ext_of_val (by have h0 : (0#i32 : I32).val = 0 := rfl; omega), ?_, rfl⟩
          dsimp only [lhs4, self3]
          cases self2 with | mk l mk_ so hdr u k rem sb pay f fin =>
          simp only [hsl0, List.append_nil, htu0]
          congr 1
          apply u64_ext_of_val
          rw [u64_sub _ _ (by exact Nat.zero_le _)]
          have hz : (0#u64 : U64).val = 0 := rfl
          omega

/-- Single-step total specification of `http3.CapsuleDecoder.take_step`:
preserves config/latch fields, guarantees strict offset progress on `.Ok`,
preserves `DecoderInv` / `DecoderHeaderBound` + `payload.length ≤ limit`,
and matches `run_bytes` across any continuation `rest`. -/
theorem capsule_take_step_spec (self : http3.CapsuleDecoder) (chunk : Pion.Bytes) (pos0 : I32)
    (acc : List http3.RawCapsule) (rest : List U8)
    (hinv : DecoderInv self) (hp0 : 0 ≤ pos0.val) (hp1 : pos0.val < chunk.val.length)
    (hmax : chunk.val.length ≤ 2147483647) :
    Spec (http3.CapsuleDecoder.take_step self chunk pos0) (fun (res, self') =>
      self'.limit = self.limit ∧ self'.max_known_kind = self.max_known_kind ∧
      self'.skip_oversized_datagram = self.skip_oversized_datagram ∧
      self'.failure = self.failure ∧ self'.finished = self.finished ∧
      (match res with
      | .Ok (pos', emitted) =>
        DecoderInv self' ∧ pos0.val < pos'.val ∧ pos'.val ≤ chunk.val.length ∧
        run_bytes self (chunk.val.drop pos0.val.toNat ++ rest) acc =
          run_bytes self' (chunk.val.drop pos'.val.toNat ++ rest) (acc ++ emitList emitted)
      | .Err err =>
        DecoderHeaderBound self' ∧ self'.payload.val.length ≤ self'.limit.val ∧
        self'.payload.val.length = 0 ∧
        run_bytes self (chunk.val.drop pos0.val.toNat ++ rest) acc = ok (.Err err, self'))) := by
  by_cases hrem : self.remaining = 0#u64
  · obtain ⟨b, hb, hb_eq⟩ := bytes_get_spec chunk pos0 hp0 hp1
    have htail : chunk.val.drop pos0.val.toNat = b :: chunk.val.drop (pos0.val.toNat + 1) :=
      list_drop_eq_cons chunk.val pos0.val.toNat b hb_eq
    obtain ⟨⟨hres, self1⟩, hthb, hl1, hmk1, hso1, hf1, hfn1, hpay1, hhdr1, hlim1, hu1_lo, hu1_hi, hres_spec⟩ :=
      take_header_byte_inv self b hinv (by rw [hrem]; rfl)
    have hstep_b : step_byte self b = ok (match hres with
        | .Ok complete =>
          if complete && self1.remaining = 0#u64 then
            (.Ok (if !self1.skip_body then some (http3.RawCapsule.mk self1.kind (Pion.Bytes.new 0#i32)) else none), self1)
          else (.Ok none, self1)
        | .Err err => (.Err err, self1)) := by
      unfold step_byte
      conv_lhs => rw [ite_eq_left hrem, hthb, bind_ok]
      dsimp only
      cases hres with
      | Err e => rfl
      | Ok c =>
        cases c <;> simp
        by_cases hr1 : self1.remaining = 0#u64 <;> simp [hr1]
        by_cases hsb : self1.skip_body <;> simp [hsb]
    have hrun_b : ∀ tail_acc : List http3.RawCapsule,
        run_bytes self (chunk.val.drop pos0.val.toNat ++ rest) tail_acc =
        (match hres with
        | .Err err => ok (.Err err, self1)
        | .Ok complete =>
          let next_acc :=
            if complete && self1.remaining = 0#u64 && !self1.skip_body then
              tail_acc ++ [http3.RawCapsule.mk self1.kind (Pion.Bytes.new 0#i32)]
            else tail_acc
          run_bytes self1 (chunk.val.drop (pos0.val.toNat + 1) ++ rest) next_acc) := by
      intro tail_acc
      rw [htail, List.cons_append]
      conv_lhs => rw [run_bytes_cons, hstep_b, bind_ok]
      try dsimp only
      cases hres with
      | Err e => rfl
      | Ok c =>
        try dsimp only
        cases c with
        | false => simp
        | true =>
          by_cases hr1 : self1.remaining = 0#u64
          · by_cases hsb : self1.skip_body <;> simp [hr1, hsb]
          · simp [hr1]
    have hpos1_val : (Pion.I32.add pos0 1#i32).val = pos0.val + 1 := succ_i32 pos0 hp0 (by omega)
    cases hres with
    | Err err =>
      refine ⟨(.Err err, self1), ?_, hl1, hmk1, hso1, hf1, hfn1, ⟨hlim1, hu1_lo, hu1_hi, hhdr1⟩,
        by rw [hres_spec]; exact hlim1, hres_spec, by rw [hrun_b]⟩
      unfold http3.CapsuleDecoder.take_step
      dsimp only
      rw [ite_eq_left hrem, hb, bind_ok, hthb, bind_ok]
      conv_lhs => arg 1; change ok (Sum.inl ((Pion.Res.Err err : Pion.Res (Std.I32 × Option http3.RawCapsule) H3Error), self1))
      rw [bind_ok]
    | Ok complete =>
      cases complete with
      | false =>
        refine ⟨(.Ok (Pion.I32.add pos0 1#i32, none), self1), ?_, hl1, hmk1, hso1, hf1, hfn1,
          hres_spec.1, by omega, by omega, ?_⟩
        · unfold http3.CapsuleDecoder.take_step
          dsimp only
          rw [ite_eq_left hrem, hb, bind_ok, hthb, bind_ok]
          conv_lhs => arg 1; change ok (Sum.inl ((Pion.Res.Ok (Pion.I32.add pos0 1#i32, (none : Option http3.RawCapsule)) : Pion.Res (Std.I32 × Option http3.RawCapsule) H3Error), self1))
          rw [bind_ok]
        · rw [hrun_b]
          simp only [hpos1_val, Bool.false_and, Bool.false_eq_true, ite_false, emitList, List.append_nil]
          have : (pos0.val + 1).toNat = pos0.val.toNat + 1 := by omega
          rw [this]
      | true =>
        by_cases hrem1 : self1.remaining = 0#u64
        · set emitted := if !self1.skip_body then some (http3.RawCapsule.mk self1.kind (Pion.Bytes.new 0#i32)) else none
          refine ⟨(.Ok (Pion.I32.add pos0 1#i32, emitted), self1), ?_, hl1, hmk1, hso1, hf1, hfn1,
            hres_spec, by omega, by omega, ?_⟩
          · unfold http3.CapsuleDecoder.take_step
            dsimp only
            rw [ite_eq_left hrem, hb, bind_ok, hthb, bind_ok]
            conv_lhs =>
              arg 1
              change (if self1.remaining = 0#u64 then
                ok (Sum.inl ((Pion.Res.Ok (Pion.I32.add pos0 1#i32, emitted) : Pion.Res (Std.I32 × Option http3.RawCapsule) H3Error), self1))
              else ok (Sum.inr (self1, Pion.I32.add pos0 1#i32)))
            rw [ite_eq_left hrem1, bind_ok]
          · rw [hrun_b]
            simp only [hpos1_val, hrem1]
            have : (pos0.val + 1).toNat = pos0.val.toNat + 1 := by omega
            rw [this]
            by_cases hsb : self1.skip_body <;> simp [emitted, emitList, hsb]
        · have hrem1_pos : 0 < self1.remaining.val := by
            by_contra h0
            exact hrem1 (u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [hz]; omega))
          obtain ⟨⟨bres, self'⟩, hbody, pos', emitted, hbr, hinv', hp_le, hpos_gt, hpos_eq,
            hl2, hmk2, hso2, hf2, hfn2, hrun2, _⟩ :=
            take_step_body_spec self1 chunk (Pion.I32.add pos0 1#i32) acc rest
              hres_spec hrem1_pos (by omega) (by omega) hmax
          subst hbr
          refine ⟨(.Ok (pos', emitted), self'), ?_, hl2.trans hl1, hmk2.trans hmk1, hso2.trans hso1,
            hf2.trans hf1, hfn2.trans hfn1, hinv', ?_, hp_le, ?_⟩
          · unfold http3.CapsuleDecoder.take_step
            dsimp only
            rw [ite_eq_left hrem, hb, bind_ok, hthb, bind_ok]
            conv_lhs =>
              arg 1
              change (if self1.remaining = 0#u64 then
                ok (Sum.inl ((Pion.Res.Ok (Pion.I32.add pos0 1#i32,
                  if (!self1.skip_body) = true then some (http3.RawCapsule.mk self1.kind (Pion.Bytes.new 0#i32)) else none) : Pion.Res (Std.I32 × Option http3.RawCapsule) H3Error), self1))
              else ok (Sum.inr (self1, Pion.I32.add pos0 1#i32)))
            rw [ite_eq_right hrem1, bind_ok]
            exact hbody
          · by_cases heq : (Pion.I32.add pos0 1#i32).val < chunk.val.length
            · have := hpos_gt heq; omega
            · have : pos'.val = (Pion.I32.add pos0 1#i32).val := by
                have hlim_av : (Pion.I32.add pos0 1#i32).val = chunk.val.length := by omega
                rw [(hpos_eq hlim_av).1]
              omega
          · rw [hrun_b]
            simp only [hrem1]
            have : (pos0.val + 1).toNat = pos0.val.toNat + 1 := by omega
            rw [← this, ← hpos1_val]
            exact hrun2
  · have hrem_pos : 0 < self.remaining.val := by
      by_contra h0
      exact hrem (u64_ext_of_val (by have hz : (0#u64 : U64).val = 0 := rfl; rw [hz]; omega))
    obtain ⟨⟨bres, self'⟩, hbody, pos', emitted, hbr, hinv', hp_le, hpos_gt, _,
      hl2, hmk2, hso2, hf2, hfn2, hrun2, _⟩ :=
      take_step_body_spec self chunk pos0 acc rest hinv hrem_pos hp0 (by omega) hmax
    subst hbr
    refine ⟨(.Ok (pos', emitted), self'), ?_, hl2, hmk2, hso2, hf2, hfn2, hinv', hpos_gt hp1, hp_le, hrun2⟩
    unfold http3.CapsuleDecoder.take_step
    dsimp only
    rw [ite_eq_right hrem, bind_ok]
    exact hbody

/-! ## Stream-level incremental capsule decoder (`take_capsules`, `feed_one`, `feed`, `finish`) -/

private lemma run_bytes_append_err (d d' : http3.CapsuleDecoder) (pref suff : List U8)
    (acc : List http3.RawCapsule) (err : H3Error)
    (h : run_bytes d pref acc = ok (.Err err, d')) :
    run_bytes d (pref ++ suff) acc = ok (.Err err, d') := by
  induction pref generalizing d acc with
  | nil =>
    simp only [run_bytes, ok.injEq, Prod.mk.injEq] at h
    cases h.1
  | cons b tl ih =>
    simp only [List.cons_append]
    rw [run_bytes_cons] at h ⊢
    obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok h
    rw [hr, bind_ok]
    dsimp only at htail ⊢
    cases r with
    | Err e => exact htail
    | Ok oc =>
      cases oc with
      | none => exact ih d1 acc htail
      | some cap => exact ih d1 (acc ++ [cap]) htail

private lemma run_bytes_strip_acc_err_aux (bs : List U8) :
    ∀ (d d' : http3.CapsuleDecoder) (a b : List http3.RawCapsule) (err : H3Error),
      run_bytes d bs a = ok (.Err err, d') → run_bytes d bs b = ok (.Err err, d') := by
  induction bs with
  | nil =>
    intro d d' a b err ha
    simp only [run_bytes, ok.injEq, Prod.mk.injEq] at ha
    cases ha.1
  | cons x xs ih =>
    intro d d' a b err ha
    rw [run_bytes_cons] at ha ⊢
    obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok ha
    rw [hr, bind_ok]
    dsimp only at htail ⊢
    cases r with
    | Err e => exact htail
    | Ok oc =>
      cases oc with
      | none => exact ih d1 d' a b err htail
      | some cap => exact ih d1 d' (a ++ [cap]) (b ++ [cap]) err htail

private lemma run_bytes_strip_acc_err (d d' : http3.CapsuleDecoder) (bs : List U8)
    (acc : List http3.RawCapsule) (err : H3Error)
    (h : run_bytes d bs acc = ok (.Err err, d')) :
    run_bytes d bs [] = ok (.Err err, d') :=
  run_bytes_strip_acc_err_aux bs d d' acc [] err h

private lemma run_bytes_append_split_err_aux (pref suff : List U8) :
    ∀ (d dcomb : http3.CapsuleDecoder) (acc : List http3.RawCapsule) (err : H3Error),
      run_bytes d (pref ++ suff) acc = ok (.Err err, dcomb) →
        run_bytes d pref acc = ok (.Err err, dcomb) ∨
          ∃ r1 d1, run_bytes d pref acc = ok (.Ok r1, d1) ∧
            run_bytes d1 suff [] = ok (.Err err, dcomb) := by
  induction pref with
  | nil =>
    intro d dcomb acc err h
    simp only [List.nil_append] at h
    exact Or.inr ⟨acc, d, rfl, run_bytes_strip_acc_err d dcomb suff acc err h⟩
  | cons b tl ih =>
    intro d dcomb acc err h
    simp only [List.cons_append] at h
    rw [run_bytes_cons] at h
    obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok h
    dsimp only at htail
    cases r with
    | Err e =>
      left
      rw [run_bytes_cons, hr, bind_ok]
      exact htail
    | Ok oc =>
      cases oc with
      | none =>
        rcases ih d1 dcomb acc err htail with hl | ⟨r1, d1', hr1, hr2⟩
        · left; rw [run_bytes_cons, hr, bind_ok]; exact hl
        · right; exact ⟨r1, d1', by rw [run_bytes_cons, hr, bind_ok]; exact hr1, hr2⟩
      | some cap =>
        rcases ih d1 dcomb (acc ++ [cap]) err htail with hl | ⟨r1, d1', hr1, hr2⟩
        · left; rw [run_bytes_cons, hr, bind_ok]; exact hl
        · right; exact ⟨r1, d1', by rw [run_bytes_cons, hr, bind_ok]; exact hr1, hr2⟩

theorem run_bytes_append_split_err (d dcomb : http3.CapsuleDecoder) (pref suff : List U8)
    (err : H3Error)
    (hc : run_bytes d (pref ++ suff) [] = ok (.Err err, dcomb)) :
    run_bytes d pref [] = ok (.Err err, dcomb) ∨
      ∃ r1 d1, run_bytes d pref [] = ok (.Ok r1, d1) ∧
        run_bytes d1 suff [] = ok (.Err err, dcomb) :=
  run_bytes_append_split_err_aux pref suff d dcomb [] err hc

private lemma take_capsules_loop0_spec (init : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (rest : List U8) (hinv : DecoderInv init) (hmax : chunk.val.length ≤ 2147483647) :
    Spec (http3.CapsuleDecoder.take_capsules_loop0 chunk 0#i32 none init (Pion.Array.ofList []))
      (fun (pos1, failed1, self1, out1) =>
        self1.limit = init.limit ∧ self1.max_known_kind = init.max_known_kind ∧
        self1.skip_oversized_datagram = init.skip_oversized_datagram ∧
        self1.failure = init.failure ∧ self1.finished = init.finished ∧
        0 ≤ pos1.val ∧ pos1.val ≤ chunk.val.length ∧
        (match failed1 with
        | none =>
          pos1.val = chunk.val.length ∧ DecoderInv self1 ∧
          run_bytes init (chunk.val ++ rest) [] = run_bytes self1 rest out1.val
        | some err =>
          DecoderHeaderBound self1 ∧ self1.payload.val.length ≤ self1.limit.val ∧
          self1.payload.val.length = 0 ∧
          run_bytes init (chunk.val ++ rest) [] = ok (.Err err, self1))) := by
  unfold http3.CapsuleDecoder.take_capsules_loop0
  have hz : (0#i32 : I32).val = 0 := rfl
  refine spec_loop _
    (fun st : I32 × Option H3Error × http3.CapsuleDecoder × Pion.Array http3.RawCapsule =>
      let (pos, failed, self, out) := st
      self.limit = init.limit ∧ self.max_known_kind = init.max_known_kind ∧
      self.skip_oversized_datagram = init.skip_oversized_datagram ∧
      self.failure = init.failure ∧ self.finished = init.finished ∧
      0 ≤ pos.val ∧ pos.val ≤ chunk.val.length ∧
      (match failed with
      | none => DecoderInv self ∧
        run_bytes init (chunk.val ++ rest) [] = run_bytes self (chunk.val.drop pos.val.toNat ++ rest) out.val
      | some err => DecoderHeaderBound self ∧ self.payload.val.length ≤ self.limit.val ∧
        self.payload.val.length = 0 ∧
        run_bytes init (chunk.val ++ rest) [] = ok (.Err err, self)))
    (fun st => 2 * (chunk.val.length - st.1.val).toNat + (if st.2.1.isNone then 1 else 0))
    (fun st : I32 × Option H3Error × http3.CapsuleDecoder × Pion.Array http3.RawCapsule =>
      let (pos1, failed1, self1, out1) := st
      self1.limit = init.limit ∧ self1.max_known_kind = init.max_known_kind ∧
      self1.skip_oversized_datagram = init.skip_oversized_datagram ∧
      self1.failure = init.failure ∧ self1.finished = init.finished ∧
      0 ≤ pos1.val ∧ pos1.val ≤ chunk.val.length ∧
      (match failed1 with
      | none =>
        pos1.val = chunk.val.length ∧ DecoderInv self1 ∧
        run_bytes init (chunk.val ++ rest) [] = run_bytes self1 rest out1.val
      | some err =>
        DecoderHeaderBound self1 ∧ self1.payload.val.length ≤ self1.limit.val ∧
        self1.payload.val.length = 0 ∧
        run_bytes init (chunk.val ++ rest) [] = ok (.Err err, self1)))
    ?_ (0#i32, none, init, Pion.Array.ofList [])
    ⟨rfl, rfl, rfl, rfl, rfl, by rw [hz], by rw [hz]; omega,
      ⟨hinv, by simp only [hz, Int.toNat_zero, List.drop_zero]; rfl⟩⟩
  rintro ⟨pos, failed, self, out⟩ ⟨hl, hmk, hso, hf, hfn, hp0, hp1, hst⟩
  dsimp only at hl hmk hso hf hfn hp0 hp1 hst ⊢
  unfold http3.CapsuleDecoder.take_capsules_loop0.body
  obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
  rw [hlen, bind_ok]
  dsimp only
  by_cases hlt : pos < len
  · rw [ite_eq_left hlt]
    have hp1' : pos.val < chunk.val.length := by change pos.val < len.val at hlt; omega
    cases failed with
    | none =>
      rcases hst with ⟨hinv_s, hrun⟩
      obtain ⟨⟨res, self1⟩, hstep, hl1, hmk1, hso1, hf1, hfn1, hres⟩ :=
        capsule_take_step_spec self chunk pos out.val rest hinv_s hp0 hp1' hmax
      rw [hstep, bind_ok]
      dsimp only
      cases res with
      | Err err =>
        rcases hres with ⟨hhb1, hpl1, hpz1, hrun1⟩
        refine spec_ok ⟨⟨hl1.trans hl, hmk1.trans hmk, hso1.trans hso, hf1.trans hf, hfn1.trans hfn,
          by dsimp only; omega, hp1, ⟨hhb1, hpl1, hpz1, hrun.trans hrun1⟩⟩, ?_⟩
        dsimp only; simp only [Option.isNone, Bool.false_eq_true, ite_false, ite_true]; omega
      | Ok pair =>
        rcases pair with ⟨next_pos, oc⟩
        rcases hres with ⟨hinv1, hgt, hle, hrun1⟩
        cases oc with
        | none =>
          refine spec_ok ⟨⟨hl1.trans hl, hmk1.trans hmk, hso1.trans hso, hf1.trans hf, hfn1.trans hfn,
            by dsimp only; omega, hle, ⟨hinv1, by simp only [emitList, List.append_nil] at hrun1; exact hrun.trans hrun1⟩⟩, ?_⟩
          dsimp only; simp only [Option.isNone, ite_true]; omega
        | some cap =>
          refine spec_ok ⟨⟨hl1.trans hl, hmk1.trans hmk, hso1.trans hso, hf1.trans hf, hfn1.trans hfn,
            by dsimp only; omega, hle, ⟨hinv1, by
              simp only [Pion.Array.push, emitList] at hrun1 ⊢
              exact hrun.trans hrun1⟩⟩, ?_⟩
          dsimp only; simp only [Option.isNone, ite_true]; omega
    | some err =>
      exact spec_ok ⟨hl, hmk, hso, hf, hfn, hp0, hp1, hst⟩
  · rw [ite_eq_right hlt]
    have hpeq : pos.val = chunk.val.length := by change ¬ pos.val < len.val at hlt; omega
    cases failed with
    | none =>
      rcases hst with ⟨hinv_s, hrun⟩
      have hdrop : chunk.val.drop pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
      rw [hdrop, List.nil_append] at hrun
      exact spec_ok ⟨hl, hmk, hso, hf, hfn, hp0, hp1, hpeq, hinv_s, hrun⟩
    | some err =>
      exact spec_ok ⟨hl, hmk, hso, hf, hfn, hp0, hp1, hst⟩

private lemma take_capsules_empty (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (hem : chunk.val.length = 0) :
    http3.CapsuleDecoder.take_capsules self chunk = ok (.Ok (Pion.Array.ofList []), self) := by
  have hmax : chunk.val.length ≤ 2147483647 := by omega
  have hloop : Spec (http3.CapsuleDecoder.take_capsules_loop0 chunk 0#i32 none self (Pion.Array.ofList []))
      (fun st => st = (0#i32, none, self, Pion.Array.ofList [])) := by
    unfold http3.CapsuleDecoder.take_capsules_loop0
    refine spec_loop _
      (fun st => st = (0#i32, none, self, Pion.Array.ofList []))
      (fun _ => 0) (fun st => st = (0#i32, none, self, Pion.Array.ofList []))
      ?_ (0#i32, none, self, Pion.Array.ofList []) rfl
    rintro st hst
    subst hst
    unfold http3.CapsuleDecoder.take_capsules_loop0.body
    obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
    simp only [hlen, bind_ok]
    have hnot : ¬ (0#i32 < len) := by
      change ¬ (0#i32 : I32).val < len.val
      have hz : (0#i32 : I32).val = 0 := rfl
      omega
    rw [ite_eq_right hnot]
    exact spec_ok rfl
  obtain ⟨st, hst, rfl⟩ := hloop
  unfold http3.CapsuleDecoder.take_capsules
  dsimp only
  rw [hst, bind_ok]
  rfl

/-- Total specification of `http3.CapsuleDecoder.take_capsules`: binds buffer invariants, output
length, and equivalence to the `run_bytes` byte-stream model for any continuation `rest`. -/
theorem capsule_take_capsules_spec (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (rest : List U8) (hinv : DecoderInv self) (hmax : chunk.val.length ≤ 2147483647) :
    Spec (http3.CapsuleDecoder.take_capsules self chunk) (fun (res, self1) =>
      self1.limit = self.limit ∧ self1.max_known_kind = self.max_known_kind ∧
      self1.skip_oversized_datagram = self.skip_oversized_datagram ∧
      self1.failure = self.failure ∧ self1.finished = self.finished ∧
      (match res with
      | .Ok out1 =>
        DecoderInv self1 ∧ out1.val.length ≤ chunk.val.length ∧
        run_bytes self (chunk.val ++ rest) [] = run_bytes self1 rest out1.val
      | .Err err =>
        DecoderHeaderBound self1 ∧ self1.payload.val.length ≤ self1.limit.val ∧
        self1.payload.val.length = 0 ∧
        run_bytes self (chunk.val ++ rest) [] = ok (.Err err, self1))) := by
  obtain ⟨⟨pos1, failed1, self1, out1⟩, hloop, hl, hmk, hso, hf, hfn, _, _, hres⟩ :=
    take_capsules_loop0_spec self chunk rest hinv hmax
  unfold http3.CapsuleDecoder.take_capsules
  dsimp only
  rw [hloop, bind_ok]
  cases failed1 with
  | none =>
    rcases hres with ⟨_, hinv1, hrun⟩
    have hzero : run_bytes self chunk.val [] = ok (.Ok out1.val, self1) := by
      obtain ⟨⟨p0, f0, s0, o0⟩, hl0, _, _, _, _, _, _, _, hres0⟩ :=
        take_capsules_loop0_spec self chunk [] hinv hmax
      have heq : (pos1, none, self1, out1) = (p0, f0, s0, o0) := by
        simpa only [ok.injEq] using hloop.symm.trans hl0
      rcases heq with ⟨rfl, rfl, rfl, rfl⟩
      simp only [List.append_nil] at hres0
      simpa [run_bytes] using hres0.2.2
    exact spec_ok ⟨hl, hmk, hso, hf, hfn, hinv1, by simpa using run_bytes_out_len self chunk.val [] out1.val self1 hzero, hrun⟩
  | some err =>
    exact spec_ok ⟨hl, hmk, hso, hf, hfn, hres⟩

/-- Sticky error latching on `http3.CapsuleDecoder.feed`: a previously latched `failure`
is returned unchanged without consuming or parsing `chunk`. -/
theorem capsule_feed_error_latching (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (err : H3Error) (hfail : self.failure = some err) :
    http3.CapsuleDecoder.feed self chunk = ok (.Err err, self) := by
  unfold http3.CapsuleDecoder.feed
  rw [hfail]

/-- Behavior of `http3.CapsuleDecoder.feed` after `finish` (with no latched `failure`):
empty chunks yield an empty capsule array cleanly while non-empty chunks fail with `InvalidState`
without overwriting `failure`. -/
theorem capsule_feed_finished_spec (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (hnf : self.failure = none) (hfin : self.finished = true)
    (hmax : chunk.val.length ≤ 2147483647) :
    http3.CapsuleDecoder.feed self chunk =
      if chunk.val.length = 0 then ok (.Ok (Pion.Array.ofList []), self)
      else ok (.Err (H3Error.InvalidState "capsule stream already finished"), self) := by
  unfold http3.CapsuleDecoder.feed
  rw [hnf]
  dsimp only
  rw [ite_eq_left hfin]
  obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
  rw [hlen, bind_ok]
  by_cases hem : chunk.val.length = 0
  · rw [ite_eq_left hem]
    have hnot : ¬ (len != 0#i32) = true := by
      have hz : (0#i32 : I32).val = 0 := rfl
      have hlz : len = 0#i32 := i32_ext_of_val (by omega)
      simp [hlz]
    rw [bind_ok, ite_eq_right hnot, take_capsules_empty self chunk hem, bind_ok]
    rfl
  · rw [ite_eq_right hem]
    have hnz : (len != 0#i32) = true := by
      rw [bne_iff_ne]
      intro heq
      have hz : (0#i32 : I32).val = 0 := rfl
      have := congrArg (fun x : I32 => x.val) heq
      omega
    rw [bind_ok, ite_eq_left hnz]

/-- Full `http3.CapsuleDecoder.feed` contract for active decoders (`failure = none`, `finished = false`):
preserves decoder invariants / buffered byte bounds, latches the exact decode error on `.Err`,
and matches the byte-by-byte `run_bytes` model. -/
theorem capsule_feed_bounds (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (hnf : self.failure = none) (hopen : self.finished = false)
    (hinv : DecoderInv self) (hmax : chunk.val.length ≤ 2147483647) :
    Spec (http3.CapsuleDecoder.feed self chunk) (fun (res, self') =>
      self'.limit = self.limit ∧ self'.max_known_kind = self.max_known_kind ∧
      self'.skip_oversized_datagram = self.skip_oversized_datagram ∧
      self'.finished = false ∧
      (match res with
      | .Ok caps =>
        DecoderInv self' ∧ self'.failure = none ∧ caps.val.length ≤ chunk.val.length ∧
        run_bytes self chunk.val [] = ok (.Ok caps.val, self')
      | .Err err =>
        DecoderHeaderBound self' ∧ self'.payload.val.length ≤ self'.limit.val ∧
        self'.payload.val.length = 0 ∧ self'.failure = some err ∧
        ∃ self1, self1.failure = none ∧ self1.finished = false ∧
          self' = { self1 with failure := some err } ∧
          run_bytes self chunk.val [] = ok (.Err err, self1))) := by
  obtain ⟨⟨tres, self1⟩, htc, hl, hmk, hso, hf, hfn, hspec⟩ :=
    capsule_take_capsules_spec self chunk [] hinv hmax
  have hof : ¬ self.finished = true := by simp [hopen]
  have hfeed : http3.CapsuleDecoder.feed self chunk =
      match tres with
      | .Ok caps => ok (.Ok caps, self1)
      | .Err err => ok (.Err err, { self1 with failure := some err }) := by
    unfold http3.CapsuleDecoder.feed
    rw [hnf]
    dsimp only
    conv_lhs => rw [ite_eq_right hof, bind_ok, ite_eq_right (by simp), htc, bind_ok]
    cases tres <;> rfl
  rw [hfeed]
  cases tres with
  | Ok caps =>
    rcases hspec with ⟨hinv1, hlen_out, hrun⟩
    simp only [List.append_nil] at hrun
    exact spec_ok ⟨hl, hmk, hso, hfn.trans hopen, hinv1, hf.trans hnf, hlen_out, hrun⟩
  | Err err =>
    rcases hspec with ⟨hhb1, hpl1, hpz1, hrun⟩
    simp only [List.append_nil] at hrun
    exact spec_ok ⟨hl, hmk, hso, hfn.trans hopen, hhb1, hpl1, hpz1, rfl,
      ⟨self1, hf.trans hnf, hfn.trans hopen, rfl, hrun⟩⟩

/-- Chunk-splitting and concatenation equivalence for `http3.CapsuleDecoder.feed`:
feeding `pref` then `suff` produces the exact same outcome, concatenated raw capsule sequence,
first error, and final decoder state as feeding `comb` when `comb.val = pref.val ++ suff.val`. -/
theorem capsule_feed_split_equiv (d0 : http3.CapsuleDecoder) (pref suff comb : Pion.Bytes)
    (hnf : d0.failure = none) (hopen : d0.finished = false)
    (hinv : DecoderInv d0) (hsplit : comb.val = pref.val ++ suff.val)
    (hmax : comb.val.length ≤ 2147483647) :
    ∃ r1 d1, http3.CapsuleDecoder.feed d0 pref = ok (r1, d1) ∧
      ∃ rc dc, http3.CapsuleDecoder.feed d0 comb = ok (rc, dc) ∧
        match r1 with
        | .Err e1 => rc = .Err e1 ∧ dc = d1
        | .Ok caps1 =>
          ∃ r2 d2, http3.CapsuleDecoder.feed d1 suff = ok (r2, d2) ∧
            match r2 with
            | .Err e2 => rc = .Err e2 ∧ dc = d2
            | .Ok caps2 =>
              ∃ capsc, rc = .Ok capsc ∧ capsc.val = caps1.val ++ caps2.val ∧ dc = d2 := by
  have hpmax : pref.val.length ≤ 2147483647 := by
    have : pref.val.length ≤ comb.val.length := by simp [hsplit]
    omega
  have hsmax : suff.val.length ≤ 2147483647 := by
    have : suff.val.length ≤ comb.val.length := by simp [hsplit]
    omega
  obtain ⟨⟨r1, d1⟩, hfeed1, _, _, _, hfn1, hsp1⟩ :=
    capsule_feed_bounds d0 pref hnf hopen hinv hpmax
  obtain ⟨⟨rc, dc⟩, hfeedc, _, _, _, hfnc, hspc⟩ :=
    capsule_feed_bounds d0 comb hnf hopen hinv hmax
  refine ⟨r1, d1, hfeed1, rc, dc, hfeedc, ?_⟩
  cases r1 with
  | Err e1 =>
    rcases hsp1 with ⟨_, _, _, _, d1_raw, _, _, rfl, hrun1⟩
    have hrun_c : run_bytes d0 comb.val [] = ok (.Err e1, d1_raw) := by
      rw [hsplit]
      exact run_bytes_append_err d0 d1_raw pref.val suff.val [] e1 hrun1
    cases rc with
    | Ok capsc =>
      rcases hspc with ⟨_, _, _, hrunc⟩
      rw [hrun_c] at hrunc
      simp only [ok.injEq, Prod.mk.injEq] at hrunc
      cases hrunc.1
    | Err ec =>
      rcases hspc with ⟨_, _, _, _, dc_raw, _, _, rfl, hrunc⟩
      rw [hrun_c] at hrunc
      simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Err.injEq] at hrunc
      rcases hrunc with ⟨rfl, rfl⟩
      exact ⟨rfl, rfl⟩
  | Ok caps1 =>
    rcases hsp1 with ⟨hinv1, hnf1, _, hrun1⟩
    obtain ⟨⟨r2, d2⟩, hfeed2, _, _, _, _, hsp2⟩ :=
      capsule_feed_bounds d1 suff hnf1 hfn1 hinv1 hsmax
    refine ⟨r2, d2, hfeed2, ?_⟩
    cases r2 with
    | Err e2 =>
      rcases hsp2 with ⟨_, _, _, _, d2_raw, _, _, rfl, hrun2⟩
      have hrun_c : run_bytes d0 comb.val [] = ok (.Err e2, d2_raw) := by
        rw [hsplit, run_bytes_append_ok d0 pref.val suff.val [] caps1.val d1 hrun1]
        simpa using run_bytes_acc d1 suff.val caps1.val [] (.Err e2) d2_raw hrun2
      cases rc with
      | Ok capsc =>
        rcases hspc with ⟨_, _, _, hrunc⟩
        rw [hrun_c] at hrunc
        simp only [ok.injEq, Prod.mk.injEq] at hrunc
        cases hrunc.1
      | Err ec =>
        rcases hspc with ⟨_, _, _, _, dc_raw, _, _, rfl, hrunc⟩
        rw [hrun_c] at hrunc
        simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Err.injEq] at hrunc
        rcases hrunc with ⟨rfl, rfl⟩
        exact ⟨rfl, rfl⟩
    | Ok caps2 =>
      rcases hsp2 with ⟨_, _, _, hrun2⟩
      have hrun_c : run_bytes d0 comb.val [] = ok (.Ok (caps1.val ++ caps2.val), d2) := by
        rw [hsplit, run_bytes_append_ok d0 pref.val suff.val [] caps1.val d1 hrun1]
        exact run_bytes_acc_ok d1 suff.val caps1.val caps2.val d2 hrun2
      cases rc with
      | Err ec =>
        rcases hspc with ⟨_, _, _, _, dc_raw, _, _, _, hrunc⟩
        rw [hrun_c] at hrunc
        simp only [ok.injEq, Prod.mk.injEq] at hrunc
        cases hrunc.1
      | Ok capsc =>
        rcases hspc with ⟨_, _, _, hrunc⟩
        rw [hrun_c] at hrunc
        simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hrunc
        rcases hrunc with ⟨hval, rfl⟩
        exact ⟨capsc, rfl, hval.symm, rfl⟩

/-- End-of-stream specification of `http3.CapsuleDecoder.finish`:
preserves latched errors, rejects any dangling header bytes or incomplete capsule payload with
`Truncated` (latching it into `failure`), and marks clean frame boundaries finished. -/
theorem capsule_finish_spec (self : http3.CapsuleDecoder) :
    http3.CapsuleDecoder.finish self =
      match self.failure with
      | some err => ok (.Err err, self)
      | none =>
        if self.used ≠ 0#i32 ∨ self.remaining ≠ 0#u64 then
          ok (.Err H3Error.Truncated, { self with failure := some H3Error.Truncated })
        else
          ok (.Ok (), { self with finished := true }) := by
  unfold http3.CapsuleDecoder.finish
  cases hf : self.failure with
  | some err => rfl
  | none =>
    dsimp only
    by_cases htr : self.used ≠ 0#i32 ∨ self.remaining ≠ 0#u64
    · rw [ite_eq_left htr]
      have hcond : ((self.used != 0#i32) || (self.remaining != 0#u64)) = true := by
        simp only [Bool.or_eq_true, bne_iff_ne]
        exact htr
      rw [ite_eq_left hcond]
    · rw [ite_eq_right htr]
      have hcond : ¬ ((self.used != 0#i32) || (self.remaining != 0#u64)) = true := by
        simp only [Bool.or_eq_true, bne_iff_ne]
        exact htr
      rw [ite_eq_right hcond]

private theorem feed_one_loop0_spec (init : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (offset : I32) (acc : List http3.RawCapsule) (rest : List U8) (hinv : DecoderInv init)
    (hp0 : 0 ≤ offset.val) (hp1 : offset.val ≤ chunk.val.length)
    (hmax : chunk.val.length ≤ 2147483647) :
    Spec (http3.CapsuleDecoder.feed_one_loop0 chunk offset none none init)
      (fun (pos1, emitted1, failed1, self1) =>
        self1.limit = init.limit ∧ self1.max_known_kind = init.max_known_kind ∧
        self1.skip_oversized_datagram = init.skip_oversized_datagram ∧
        self1.failure = init.failure ∧ self1.finished = init.finished ∧
        offset.val ≤ pos1.val ∧ pos1.val ≤ chunk.val.length ∧
        (match failed1 with
        | some err =>
          emitted1 = none ∧ DecoderHeaderBound self1 ∧ self1.payload.val.length ≤ self1.limit.val ∧
          self1.payload.val.length = 0 ∧
          run_bytes init (chunk.val.drop offset.val.toNat ++ rest) acc = ok (.Err err, self1)
        | none =>
          DecoderInv self1 ∧
          (offset.val < chunk.val.length → offset.val < pos1.val) ∧
          (offset.val = chunk.val.length → pos1 = offset ∧ emitted1 = none ∧ self1 = init) ∧
          (emitted1 = none → pos1.val = chunk.val.length) ∧
          run_bytes init (chunk.val.drop offset.val.toNat ++ rest) acc =
            run_bytes self1 (chunk.val.drop pos1.val.toNat ++ rest) (acc ++ emitList emitted1))) := by
  unfold http3.CapsuleDecoder.feed_one_loop0
  refine spec_loop _
    (fun st : I32 × Option http3.RawCapsule × Option H3Error × http3.CapsuleDecoder =>
      let (pos, emitted, failed, self) := st
      self.limit = init.limit ∧ self.max_known_kind = init.max_known_kind ∧
      self.skip_oversized_datagram = init.skip_oversized_datagram ∧
      self.failure = init.failure ∧ self.finished = init.finished ∧
      offset.val ≤ pos.val ∧ pos.val ≤ chunk.val.length ∧
      (emitted ≠ none → failed = none ∧ offset.val < pos.val) ∧
      (emitted = none ∧ failed = none →
        (offset.val < pos.val ∨ pos = offset ∧ self = init)) ∧
      (match failed with
      | some err =>
        emitted = none ∧ DecoderHeaderBound self ∧ self.payload.val.length ≤ self.limit.val ∧
        self.payload.val.length = 0 ∧
        run_bytes init (chunk.val.drop offset.val.toNat ++ rest) acc = ok (.Err err, self)
      | none =>
        DecoderInv self ∧
        run_bytes init (chunk.val.drop offset.val.toNat ++ rest) acc =
          run_bytes self (chunk.val.drop pos.val.toNat ++ rest) (acc ++ emitList emitted)))
    (fun st =>
      2 * (chunk.val.length - st.1.val).toNat +
      (if st.2.1.isNone then 1 else 0) + (if st.2.2.1.isNone then 1 else 0))
    _
    ?_ (offset, none, none, init)
    ⟨rfl, rfl, rfl, rfl, rfl, le_rfl, hp1,
      fun h => absurd rfl h, fun _ => Or.inr ⟨rfl, rfl⟩,
      ⟨hinv, by simp [emitList]⟩⟩
  · rintro ⟨pos, emitted, failed, self⟩ ⟨hl, hmk, hso, hf, hfn, hpo, hpc, hemn, hemb, hst⟩
    dsimp only at hl hmk hso hf hfn hpo hpc hemn hemb hst ⊢
    unfold http3.CapsuleDecoder.feed_one_loop0.body
    obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
    rw [hlen, bind_ok]
    dsimp only
    by_cases hlt : pos < len
    · rw [ite_eq_left hlt]
      have hpc' : pos.val < chunk.val.length := by change pos.val < len.val at hlt; omega
      cases emitted with
      | some cap =>
        have hlem := hemn (by simp)
        rcases hlem with ⟨rfl, hlt_pos⟩
        exact spec_ok ⟨hl, hmk, hso, hf, hfn, hpo, hpc, hst.1, fun _ => hlt_pos,
          fun heq => by omega, fun h => by simp at h, hst.2⟩
      | none =>
        cases failed with
        | some err =>
          rcases hst with ⟨_, hhb, hpl, hpz, hrun⟩
          exact spec_ok ⟨hl, hmk, hso, hf, hfn, hpo, hpc, rfl, hhb, hpl, hpz, hrun⟩
        | none =>
          rcases hst with ⟨hinv_s, hrun⟩
          simp only [emitList, List.append_nil] at hrun
          obtain ⟨⟨res, self1⟩, hstep, hl1, hmk1, hso1, hf1, hfn1, hres⟩ :=
            capsule_take_step_spec self chunk pos acc rest hinv_s (by omega) hpc' hmax
          rw [hstep, bind_ok]
          dsimp only
          cases res with
          | Err err =>
            rcases hres with ⟨hhb1, hpl1, hpz1, hrun1⟩
            refine spec_ok ⟨⟨hl1.trans hl, hmk1.trans hmk, hso1.trans hso, hf1.trans hf, hfn1.trans hfn,
              hpo, hpc, fun h => absurd rfl h, fun h => by simp at h,
              ⟨rfl, hhb1, hpl1, hpz1, hrun.trans hrun1⟩⟩, ?_⟩
            dsimp only; simp only [Option.isNone, Bool.false_eq_true, ite_false, ite_true]
            omega
          | Ok pair =>
            rcases pair with ⟨next_pos, oc⟩
            rcases hres with ⟨hinv1, hgt, hle, hrun1⟩
            have hnext_gt : offset.val < next_pos.val := by omega
            refine spec_ok ⟨⟨hl1.trans hl, hmk1.trans hmk, hso1.trans hso, hf1.trans hf, hfn1.trans hfn,
              by dsimp only; omega, hle, fun _ => ⟨rfl, hnext_gt⟩, fun _ => Or.inl hnext_gt,
              ⟨hinv1, hrun.trans hrun1⟩⟩, ?_⟩
            dsimp only
            cases oc with
            | none => simp only [Option.isNone, ite_true]; omega
            | some _ => simp only [Option.isNone, Bool.false_eq_true, ite_false, ite_true]; omega
    · rw [ite_eq_right hlt]
      have hpeq : pos.val = chunk.val.length := by change ¬ pos.val < len.val at hlt; omega
      cases failed with
      | some err =>
        exact spec_ok ⟨hl, hmk, hso, hf, hfn, hpo, hpc, hst⟩
      | none =>
        rcases hst with ⟨hinv_s, hrun⟩
        refine spec_ok ⟨hl, hmk, hso, hf, hfn, hpo, hpc, hinv_s, ?_, ?_, ?_, hrun⟩
        · intro _
          cases emitted with
          | some cap => exact (hemn (by simp)).2
          | none =>
            rcases hemb ⟨rfl, rfl⟩ with hlt_o | ⟨rfl, _⟩
            · exact hlt_o
            · omega
        · intro heq
          cases emitted with
          | some cap =>
            exfalso
            have := (hemn (by simp)).2
            omega
          | none =>
            rcases hemb ⟨rfl, rfl⟩ with hlt_o | ⟨rfl, rfl⟩
            · omega
            · exact ⟨rfl, rfl, rfl⟩
        · intro rfl; exact hpeq

/-- Total single-capsule contract for `http3.CapsuleDecoder.feed_one`:
handles latched errors, out-of-bounds offsets (latching `CapsuleError`), finished-stream
trailing data (`InvalidState` without overwriting `failure`), and active progression with
strict offset advance, invariants/bounds, and exact `run_bytes` equivalence. -/
theorem capsule_feed_one_contract (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (offset : I32) (hinv : self.failure = none → DecoderInv self)
    (hmax : chunk.val.length ≤ 2147483647) :
    match self.failure with
    | some err =>
      http3.CapsuleDecoder.feed_one self chunk offset = ok (.Err err, self)
    | none =>
      if offset.val < 0 ∨ chunk.val.length < offset.val then
        let err := H3Error.CapsuleError "capsule chunk offset out of bounds"
        http3.CapsuleDecoder.feed_one self chunk offset = ok (.Err err, { self with failure := some err })
      else if self.finished then
        if offset.val < chunk.val.length then
          http3.CapsuleDecoder.feed_one self chunk offset =
            ok (.Err (H3Error.InvalidState "capsule stream already finished"), self)
        else
          http3.CapsuleDecoder.feed_one self chunk offset = ok (.Ok (offset, none), self)
      else
        Spec (http3.CapsuleDecoder.feed_one self chunk offset) (fun (res, self') =>
          self'.limit = self.limit ∧ self'.max_known_kind = self.max_known_kind ∧
          self'.skip_oversized_datagram = self.skip_oversized_datagram ∧
          self'.finished = false ∧
          (match res with
          | .Ok (next_pos, emitted) =>
            DecoderInv self' ∧ self'.failure = none ∧
            offset.val ≤ next_pos.val ∧ next_pos.val ≤ chunk.val.length ∧
            (offset.val < chunk.val.length → offset.val < next_pos.val) ∧
            (offset.val = chunk.val.length → next_pos = offset ∧ emitted = none ∧ self' = self) ∧
            (emitted = none → next_pos.val = chunk.val.length) ∧
            (∀ rest acc, run_bytes self (chunk.val.drop offset.val.toNat ++ rest) acc =
              run_bytes self' (chunk.val.drop next_pos.val.toNat ++ rest) (acc ++ emitList emitted))
          | .Err err =>
            self'.failure = some err ∧ DecoderHeaderBound self' ∧
            self'.payload.val.length ≤ self'.limit.val ∧ self'.payload.val.length = 0 ∧
            ∃ self1, self1.failure = none ∧ self1.finished = false ∧
              self' = { self1 with failure := some err } ∧
              run_bytes self (chunk.val.drop offset.val.toNat) [] = ok (.Err err, self1))) := by
  cases hf : self.failure with
  | some err =>
    unfold http3.CapsuleDecoder.feed_one
    rw [hf]
  | none =>
    dsimp only
    have hinv_s := hinv hf
    have hz : (0#i32 : I32).val = 0 := rfl
    by_cases hoob : offset.val < 0 ∨ chunk.val.length < offset.val
    · rw [ite_eq_left hoob]
      unfold http3.CapsuleDecoder.feed_one
      rw [hf]
      dsimp only
      by_cases hn : offset < 0#i32
      · rw [ite_eq_left hn, bind_ok, ite_eq_left rfl]
      · rw [ite_eq_right hn]
        obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
        rw [hlen, bind_ok]
        have hgt : offset > len := by
          change len.val < offset.val
          change ¬ offset.val < (0#i32 : I32).val at hn
          omega
        have hgtb : decide (offset > len) = true := decide_eq_true hgt
        rw [bind_ok, ite_eq_left hgtb]
    · rw [ite_eq_right hoob]
      have ho0 : 0 ≤ offset.val := by omega
      have ho1 : offset.val ≤ chunk.val.length := by omega
      have hnbad : ¬ (offset < 0#i32) := by change ¬ offset.val < (0#i32 : I32).val; omega
      obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
      have hle_b : ¬ decide (offset > len) = true := by
        rw [decide_eq_true_eq]
        change ¬ len.val < offset.val
        omega
      by_cases hfin : self.finished
      · rw [ite_eq_left hfin]
        by_cases hlt : offset.val < chunk.val.length
        · rw [ite_eq_left hlt]
          unfold http3.CapsuleDecoder.feed_one
          rw [hf]
          dsimp only
          rw [ite_eq_right hnbad, hlen, bind_ok, bind_ok, ite_eq_right hle_b,
              ite_eq_left hfin, bind_ok]
          have hlti : offset < len := by change offset.val < len.val; omega
          rw [ite_eq_left hlti]
        · rw [ite_eq_right hlt]
          unfold http3.CapsuleDecoder.feed_one
          rw [hf]
          dsimp only
          rw [ite_eq_right hnbad, hlen, bind_ok, bind_ok, ite_eq_right hle_b,
              ite_eq_left hfin, bind_ok]
          have hnlti : ¬ (offset < len) := by change ¬ offset.val < len.val; omega
          rw [ite_eq_right hnlti]
      · rw [ite_eq_right hfin]
        have hopen : self.finished = false := Bool.eq_false_iff.mpr hfin
        obtain ⟨⟨pos1, emitted1, failed1, self2⟩, hloop, hl, hmk, hso, hf2, hfn2, hpo, hpc, hres⟩ :=
          feed_one_loop0_spec self chunk offset [] [] hinv_s ho0 ho1 hmax
        have hstep_eq : http3.CapsuleDecoder.feed_one self chunk offset =
            match failed1 with
            | some err => ok (.Err err, { self2 with failure := some err })
            | none => ok (.Ok (pos1, emitted1), self2) := by
          unfold http3.CapsuleDecoder.feed_one
          rw [hf]
          dsimp only
          conv_lhs =>
            rw [ite_eq_right hnbad, hlen, bind_ok, bind_ok, ite_eq_right hle_b,
              ite_eq_right hfin, hloop, bind_ok]
          cases failed1 <;> rfl
        rw [hstep_eq]
        cases failed1 with
        | some err =>
          rcases hres with ⟨_, hhb, hpl, hpz, hrun⟩
          simp only [List.append_nil] at hrun
          exact spec_ok ⟨hl, hmk, hso, hfn2.trans hopen, rfl, hhb, hpl, hpz,
            ⟨self2, hf2.trans hf, hfn2.trans hopen, rfl, hrun⟩⟩
        | none =>
          rcases hres with ⟨hinv2, hlt_o, heq_o, hnone_e, _⟩
          have hrun_all : ∀ rest acc,
              run_bytes self (chunk.val.drop offset.val.toNat ++ rest) acc =
                run_bytes self2 (chunk.val.drop pos1.val.toNat ++ rest) (acc ++ emitList emitted1) := by
            intro rest acc
            obtain ⟨⟨p', em', fa', s'⟩, hloop', _, _, _, _, _, _, _, hres'⟩ :=
              feed_one_loop0_spec self chunk offset acc rest hinv_s ho0 ho1 hmax
            have heq' : (p', em', fa', s') = (pos1, emitted1, none, self2) := by
              simpa only [ok.injEq] using hloop'.symm.trans hloop
            rcases heq' with ⟨rfl, rfl, rfl, rfl⟩
            exact hres'.2.2.2.2
          exact spec_ok ⟨hl, hmk, hso, hfn2.trans hopen, hinv2, hf2.trans hf, hpo, hpc, hlt_o, heq_o, hnone_e, hrun_all⟩

/-- Iterative single-capsule collection mirroring repeated calls to `http3.CapsuleDecoder.feed_one`
from byte offset `pos`. -/
def feed_one_collect (self : http3.CapsuleDecoder) (chunk : Pion.Bytes) (pos : I32)
    (acc : List http3.RawCapsule) :
    Nat → Result (Pion.Res (Pion.Array http3.RawCapsule) http3.H3Error × http3.CapsuleDecoder)
  | 0 => ok (.Ok ⟨acc⟩, self)
  | fuel + 1 => do
    let len ← Pion.Bytes.length chunk
    if pos < len then
      let (res, self1) ← http3.CapsuleDecoder.feed_one self chunk pos
      match res with
      | .Ok (next_pos, some cap) => feed_one_collect self1 chunk next_pos (acc ++ [cap]) fuel
      | .Ok (next_pos, none) => feed_one_collect self1 chunk next_pos acc fuel
      | .Err err => ok (.Err err, self1)
    else
      ok (.Ok ⟨acc⟩, self)

private theorem feed_one_collect_run_bytes (fuel : Nat) (self : http3.CapsuleDecoder)
    (chunk : Pion.Bytes) (pos : I32) (acc : List http3.RawCapsule)
    (hinv : DecoderInv self) (hnf : self.failure = none) (hopen : self.finished = false)
    (hp0 : 0 ≤ pos.val) (hp1 : pos.val ≤ chunk.val.length)
    (hmax : chunk.val.length ≤ 2147483647)
    (hfuel : (chunk.val.length - pos.val).toNat ≤ fuel) :
    Spec (feed_one_collect self chunk pos acc fuel) (fun (res, self') =>
      self'.limit = self.limit ∧ self'.max_known_kind = self.max_known_kind ∧
      self'.skip_oversized_datagram = self.skip_oversized_datagram ∧
      self'.finished = false ∧
      (match res with
      | .Ok caps =>
        DecoderInv self' ∧ self'.failure = none ∧
        run_bytes self (chunk.val.drop pos.val.toNat) acc = ok (.Ok caps.val, self')
      | .Err err =>
        DecoderHeaderBound self' ∧ self'.payload.val.length ≤ self'.limit.val ∧
        self'.payload.val.length = 0 ∧ self'.failure = some err ∧
        ∃ self1, self1.failure = none ∧ self1.finished = false ∧
          self' = { self1 with failure := some err } ∧
          run_bytes self (chunk.val.drop pos.val.toNat) [] = ok (.Err err, self1))) := by
  induction fuel generalizing self pos acc with
  | zero =>
    have hpeq : pos.val = chunk.val.length := by omega
    have hdrop : chunk.val.drop pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
    unfold feed_one_collect
    refine spec_ok ⟨rfl, rfl, rfl, hopen, hinv, hnf, ?_⟩
    rw [hdrop]
    rfl
  | succ k ih =>
    unfold feed_one_collect
    obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
    rw [hlen, bind_ok]
    dsimp only
    by_cases hlt : pos < len
    · rw [ite_eq_left hlt]
      have hpc' : pos.val < chunk.val.length := by change pos.val < len.val at hlt; omega
      have hfo := capsule_feed_one_contract self chunk pos (fun _ => hinv) hmax
      rw [hnf] at hfo
      dsimp only at hfo
      have hnb : ¬ (pos.val < 0 ∨ chunk.val.length < pos.val) := by omega
      rw [ite_eq_right hnb, ite_eq_right (by simp [hopen])] at hfo
      obtain ⟨⟨fres, self1⟩, hstep, hl1, hmk1, hso1, hfn1, hsp⟩ := hfo
      rw [hstep, bind_ok]
      cases fres with
      | Err err =>
        rcases hsp with ⟨hf1, hhb1, hpl1, hpz1, sraw, hrnf, hrfn, req, hrun⟩
        exact spec_ok ⟨hl1, hmk1, hso1, hfn1, hhb1, hpl1, hpz1, hf1,
          ⟨sraw, hrnf, hrfn, req, hrun⟩⟩
      | Ok pair =>
        rcases pair with ⟨next_pos, oc⟩
        rcases hsp with ⟨hinv1, hnf1, hnp0, hnp1, hgt, _, hnone_e, hrun⟩
        have hstep_gt : pos.val < next_pos.val := hgt hpc'
        cases oc with
        | some cap =>
          obtain ⟨⟨res', self'⟩, hcol, hl', hmk', hso', hfn', hsp'⟩ :=
            ih self1 next_pos (acc ++ [cap]) hinv1 hnf1 hfn1
              (by omega) hnp1 (by omega)
          refine ⟨(res', self'), hcol, hl'.trans hl1, hmk'.trans hmk1, hso'.trans hso1, hfn', ?_⟩
          cases res' with
          | Ok caps =>
            rcases hsp' with ⟨hinv', hnf', hrun'⟩
            have hrun_tot := hrun [] acc
            simp only [List.append_nil, emitList] at hrun_tot
            exact ⟨hinv', hnf', hrun_tot.trans hrun'⟩
          | Err err =>
            rcases hsp' with ⟨hhb', hpl', hpz', hf', sraw, hrnf, hrfn, req, hrun'⟩
            have hrun_tot := hrun [] []
            simp only [List.append_nil, List.nil_append, emitList] at hrun_tot
            have hrun_err := hrun_tot.trans (run_bytes_acc self1 (chunk.val.drop next_pos.val.toNat) [cap] [] (.Err err) sraw hrun')
            exact ⟨hhb', hpl', hpz', hf', ⟨sraw, hrnf, hrfn, req, hrun_err⟩⟩
        | none =>
          have hnext_eq : next_pos.val = chunk.val.length := hnone_e rfl
          obtain ⟨⟨res', self'⟩, hcol, hl', hmk', hso', hfn', hsp'⟩ :=
            ih self1 next_pos acc hinv1 hnf1 hfn1
              (by omega) hnp1 (by omega)
          refine ⟨(res', self'), hcol, hl'.trans hl1, hmk'.trans hmk1, hso'.trans hso1, hfn', ?_⟩
          cases res' with
          | Ok caps =>
            rcases hsp' with ⟨hinv', hnf', hrun'⟩
            have hrun_tot := hrun [] acc
            simp only [List.append_nil, emitList] at hrun_tot
            exact ⟨hinv', hnf', hrun_tot.trans hrun'⟩
          | Err err =>
            rcases hsp' with ⟨hhb', hpl', hpz', hf', sraw, hrnf, hrfn, req, hrun'⟩
            have hrun_tot := hrun [] []
            simp only [List.append_nil, emitList] at hrun_tot
            exact ⟨hhb', hpl', hpz', hf', ⟨sraw, hrnf, hrfn, req, hrun_tot.trans hrun'⟩⟩
    · rw [ite_eq_right hlt]
      have hpeq : pos.val = chunk.val.length := by change ¬ pos.val < len.val at hlt; omega
      have hdrop : chunk.val.drop pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
      refine spec_ok ⟨rfl, rfl, rfl, hopen, hinv, hnf, ?_⟩
      rw [hdrop]
      rfl

/-- Iterating `http3.CapsuleDecoder.feed_one` from offset `0` produces the exact same result
and decoder state as `http3.CapsuleDecoder.feed`. -/
theorem capsule_feed_one_matches_feed (self : http3.CapsuleDecoder) (chunk : Pion.Bytes)
    (hinv : DecoderInv self) (hnf : self.failure = none) (hopen : self.finished = false)
    (hmax : chunk.val.length ≤ 2147483647) :
    feed_one_collect self chunk 0#i32 [] chunk.val.length = http3.CapsuleDecoder.feed self chunk := by
  have hz : (0#i32 : I32).val = 0 := rfl
  obtain ⟨⟨r1, d1⟩, hcol, _, _, _, _, hsp1⟩ :=
    feed_one_collect_run_bytes chunk.val.length self chunk 0#i32 [] hinv hnf hopen
      (by rw [hz]) (by rw [hz]; omega) hmax (by rw [hz]; omega)
  obtain ⟨⟨r2, d2⟩, hfeed, _, _, _, _, hsp2⟩ :=
    capsule_feed_bounds self chunk hnf hopen hinv hmax
  rw [hcol, hfeed]
  cases r1 with
  | Ok caps1 =>
    rcases hsp1 with ⟨_, _, hrun1⟩
    simp only [hz, Int.toNat_zero, List.drop_zero] at hrun1
    cases r2 with
    | Err e2 =>
      rcases hsp2 with ⟨_, _, _, _, d2_raw, _, _, _, hrun2⟩
      rw [hrun1] at hrun2
      simp only [ok.injEq, Prod.mk.injEq] at hrun2
      cases hrun2.1
    | Ok caps2 =>
      rcases hsp2 with ⟨_, _, _, hrun2⟩
      rw [hrun1] at hrun2
      simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hrun2
      rcases hrun2 with ⟨hval, rfl⟩
      cases caps1; cases caps2
      simp only at hval
      subst hval
      rfl
  | Err e1 =>
    rcases hsp1 with ⟨_, _, _, _, d1_raw, _, _, rfl, hrun1⟩
    simp only [hz, Int.toNat_zero, List.drop_zero] at hrun1
    cases r2 with
    | Ok caps2 =>
      rcases hsp2 with ⟨_, _, _, hrun2⟩
      rw [hrun1] at hrun2
      simp only [ok.injEq, Prod.mk.injEq] at hrun2
      cases hrun2.1
    | Err e2 =>
      rcases hsp2 with ⟨_, _, _, _, d2_raw, _, _, rfl, hrun2⟩
      rw [hrun1] at hrun2
      simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Err.injEq] at hrun2
      rcases hrun2 with ⟨rfl, rfl⟩
      rfl

end Http3Proofs
