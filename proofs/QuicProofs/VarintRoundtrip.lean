import QuicProofs.Varint

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9000 §16: encoding then decoding a variable-length integer is the identity. -/

theorem to_byte_val (x : U64) :
    (Pion.I32.to_byte (Pion.I64.to_int (Pion.U64.to_int64 x))).val = x.val % 256 := by
  show (((x.bv.setWidth 64).signExtend 32).signExtend 8).toNat = x.bv.toNat % 256
  rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide), BitVec.signExtend_eq_setWidth_of_le _ (by decide)]
  simp only [BitVec.toNat_setWidth, Nat.reducePow]
  omega

theorem widen_byte (b : U8) : (Pion.I32.band (Pion.U8.to_int b) 255#i32).bv.toNat = b.val := by
  show ((b.bv.setWidth 32) &&& (255#32 : BitVec 32)).toNat = b.bv.toNat
  have h255 : (255#32 : BitVec 32).toNat = 2 ^ 8 - 1 := rfl
  have hb := b.bv.isLt
  rw [BitVec.toNat_and, BitVec.toNat_setWidth, h255, Nat.and_two_pow_sub_one_eq_mod]
  simp only [Nat.reducePow] at hb ⊢
  omega

theorem widen_u64 (y : I32) (h : y.bv.toNat < 2147483648) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 y)).val = y.bv.toNat := by
  show ((y.bv.signExtend 64).signExtend 64).toNat = y.bv.toNat
  have hm : y.bv.msb = false := by
    rw [BitVec.msb_eq_false_iff_two_mul_lt]; simp only [Nat.reducePow]; omega
  rw [BitVec.signExtend_eq, BitVec.signExtend_eq_setWidth_of_msb_false hm, BitVec.toNat_setWidth]
  exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)

theorem u8_lt (b : U8) : b.val < 256 := b.bv.isLt

theorem tag_byte (b : U8) (tag : I32) (j : Nat) (hb : b.val < 64) (hj : j < 4)
    (ht : tag.bv.toNat = 64 * j) :
    (Pion.I32.to_byte (Pion.I32.bor (Pion.U8.to_int b) tag)).val = 64 * j + b.val := by
  show (((b.bv.setWidth 32) ||| (tag.bv : BitVec 32)).signExtend 8).toNat = 64 * j + b.bv.toNat
  rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide), BitVec.toNat_setWidth, BitVec.toNat_or,
    BitVec.toNat_setWidth, ht]
  have hb' : b.bv.toNat < 2 ^ 6 := hb
  have hs : b.bv.toNat % 2 ^ 32 = b.bv.toNat := Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)
  rw [hs, Nat.or_comm, show 64 * j = 2 ^ 6 * j from rfl, ← Nat.two_pow_add_eq_or_of_lt hb']
  simp only [Nat.reducePow]
  omega

theorem shift_step (x s : Nat) : x / 2 ^ (s + 8) * 256 + x / 2 ^ s % 256 = x / 2 ^ s := by
  rw [Nat.pow_add, ← Nat.div_div_eq_div_mul]
  have := Nat.div_add_mod (x / 2 ^ s) 256
  simp only [Nat.reducePow]
  omega

theorem i32_mul (i j : I32) (lo : -2147483648 ≤ i.val * j.val) (hi : i.val * j.val ≤ 2147483647) :
    (Pion.I32.mul i j).val = i.val * j.val := by
  change (i.bv * j.bv).toInt = i.bv.toInt * j.bv.toInt
  rw [BitVec.toInt_mul]
  change (i.val * j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

/-- The byte the encoder writes at position `j` of an `n`-byte varint (before the length tag). -/
def vbyte (v n j : Nat) : Nat := v / 2 ^ (8 * (n - 1 - j)) % 256

theorem write_loop_spec (v : U64) (len : I32) (n : Nat) (hn : len.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8)
    (out : Pion.Bytes) (hout : out.val.length = n) :
    Spec (write_varint_loop0 len len 0#i32 v 0#i32 out) (fun r => r.2.val.length = n ∧
      ∀ j < n, ∃ b, r.2.val[j]? = some b ∧ b.val = vbyte v.val n j) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have onev : (1#i32 : I32).val = 1 := by rfl
  have eight : (8#i32 : I32).val = 8 := by rfl
  have z255 : (255#u64 : U64).val = 2 ^ 8 - 1 := by rfl
  unfold write_varint_loop0
  refine spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ n ∧ s.2.val.length = n ∧
      ∀ j < s.1.val.toNat, ∃ b, s.2.val[j]? = some b ∧ b.val = vbyte v.val n j)
    (fun s => (n - s.1.val).toNat)
    (fun r : I32 × Pion.Bytes => r.2.val.length = n ∧
      ∀ j < n, ∃ b, r.2.val[j]? = some b ∧ b.val = vbyte v.val n j)
    ?_ (0#i32, out) ⟨by dsimp only; rw [zero], by dsimp only; omega, hout,
      by dsimp only; intro j hj; rw [zero] at hj; simp at hj⟩
  rintro ⟨i, o⟩ ⟨i0, i1, olen, oall⟩
  dsimp only at i0 i1 olen oall ⊢
  unfold write_varint_loop0.body
  split
  · rename_i hi
    change i.val < len.val at hi
    rw [hn] at hi
    have s1 := i32_sub len 1#i32 (by omega) (by rw [onev]; omega)
    rw [onev, hn] at s1
    have s2 := i32_sub (Pion.I32.sub len 1#i32) i (by rw [s1]; omega) (by rw [s1]; omega)
    rw [s1] at s2
    have sh := i32_mul (Pion.I32.sub (Pion.I32.sub len 1#i32) i) 8#i32 (by rw [s2, eight]; omega)
      (by rw [s2, eight]; omega)
    rw [s2, eight] at sh
    have ai := i32_add 0#i32 i (by rw [zero]; omega) (by rw [zero]; omega)
    rw [zero, zero_add] at ai
    generalize Pion.I32.mul (Pion.I32.sub (Pion.I32.sub len 1#i32) i) 8#i32 = s at sh ⊢
    dsimp only
    rw [Pion.U64.shr_i32_if]
    rw [ite_eq_left ⟨by rw [sh]; omega, by rw [sh]; omega⟩]
    simp only [bind_ok]
    refine spec_bind (bytes_set_spec o _ _ (by rw [ai]; omega) (by rw [ai, olen]; omega)) (fun o' ho' => ?_)
    have hs := succ_i32 i i0 (by omega)
    refine spec_ok ?_
    dsimp only
    refine ⟨⟨by omega, by omega, by rw [ho', List.length_set]; exact olen, ?_⟩, by omega⟩
    intro j hj
    rw [ho', ai]
    by_cases hji : j < i.val.toNat
    · obtain ⟨b, hb, hbv⟩ := oall j hji
      refine ⟨b, ?_, hbv⟩
      rw [List.getElem?_set_ne (by omega)]
      exact hb
    · have hj' : j = i.val.toNat := by omega
      subst hj'
      refine ⟨_, List.getElem?_set_self (by rw [olen]; omega), ?_⟩
      rw [to_byte_val, band_mask _ _ 8 z255]
      show (v.bv >>> s.val.toNat).toNat % 2 ^ 8 % 256 = _
      rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
      simp only [vbyte, UScalar.bv_toNat]
      have : s.val.toNat = 8 * (n - 1 - i.val.toNat) := by omega
      rw [this]
      simp only [Nat.reducePow]
      omega
  · rename_i hi
    change ¬ i.val < len.val at hi
    refine spec_ok ⟨olen, fun j hj => oall j (by omega)⟩

theorem read_loop_spec (v : U64) (data : Pion.Bytes) (n : Nat) (width : I32) (hw : width.val = n)
    (hn1 : 1 ≤ n) (hn8 : n ≤ 8) (hv : v.val < 2 ^ (8 * n - 2)) (hlen : data.val.length = n)
    (hbytes : ∀ j, 1 ≤ j → j < n → ∃ b, data.val[j]? = some b ∧ b.val = vbyte v.val n j)
    (value : U64) (hval : value.val = v.val / 2 ^ (8 * (n - 1))) :
    Spec (read_varint_loop0 width data 0#i32 1#i32 value) (fun r => r.2 = v) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have onev : (1#i32 : I32).val = 1 := by rfl
  unfold read_varint_loop0
  refine spec_loop _ (fun s : I32 × U64 => 1 ≤ s.1.val ∧ s.1.val ≤ n ∧
      s.2.val = v.val / 2 ^ (8 * (n - s.1.val.toNat)))
    (fun s => (n - s.1.val).toNat) (fun r : I32 × U64 => r.2 = v)
    ?_ (1#i32, value) ⟨by dsimp only; rw [onev], by dsimp only; omega,
      by dsimp only; rw [hval, onev]; rfl⟩
  rintro ⟨i, x⟩ ⟨i0, i1, hx⟩
  dsimp only at i0 i1 hx ⊢
  unfold read_varint_loop0.body
  split
  · rename_i hi
    change i.val < width.val at hi
    rw [hw] at hi
    rw [Pion.U64.shl_if]
    rw [ite_eq_left (by decide)]
    simp only [bind_ok]
    have ai := i32_add 0#i32 i (by rw [zero]; omega) (by rw [zero]; omega)
    rw [zero, zero_add] at ai
    obtain ⟨b, hb, hbv⟩ := hbytes i.val.toNat (by omega) (by omega)
    refine spec_bind (bytes_get_spec data _ (by rw [ai]; omega) (by rw [ai, hlen]; omega)) (fun b' hb' => ?_)
    rw [ai, hb] at hb'
    simp only [Option.some.injEq] at hb'
    subst hb'
    have hs := succ_i32 i (by omega) (by omega)
    refine spec_ok ?_
    dsimp only
    refine ⟨⟨by omega, by omega, ?_⟩, by omega⟩
    have hwide := widen_u64 (Pion.I32.band (Pion.U8.to_int b) 255#i32) (by rw [widen_byte]; have := u8_lt b; omega)
    rw [widen_byte] at hwide
    have hk : (n - (Pion.I32.add i 1#i32).val.toNat) = n - 1 - i.val.toNat := by omega
    rw [hk]
    have hxlt : x.val * 256 < 2 ^ 64 := by
      rw [hx]
      have : v.val / 2 ^ (8 * (n - i.val.toNat)) ≤ v.val / 2 ^ 8 :=
        Nat.div_le_div_left (Nat.pow_le_pow_right (by decide) (by omega)) (by positivity)
      have : v.val / 2 ^ 8 * 256 ≤ v.val := by
        have := Nat.div_mul_le_self v.val (2 ^ 8); simpa using this
      have : v.val < 2 ^ 62 := lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) (by omega))
      simp only [Nat.reducePow] at *
      omega
    show ((x.bv <<< (8#u64 : U64).val) ||| (Pion.I64.to_uint64 (Pion.I32.to_int64
      (Pion.I32.band (Pion.U8.to_int b) 255#i32))).bv).toNat = _
    rw [BitVec.toNat_or, BitVec.toNat_shiftLeft]
    simp only [UScalar.bv_toNat]
    rw [hwide]
    have e8 : (8#u64 : U64).val = 8 := rfl
    rw [e8, Nat.shiftLeft_eq, Nat.mod_eq_of_lt (by simpa using hxlt), Nat.mul_comm,
      ← Nat.two_pow_add_eq_or_of_lt (show b.val < 2 ^ 8 from u8_lt b), hbv, hx]
    simp only [vbyte]
    have := shift_step v.val (8 * (n - 1 - i.val.toNat))
    rw [show 8 * (n - 1 - i.val.toNat) + 8 = 8 * (n - i.val.toNat) by omega] at this
    simp only [Nat.reducePow] at this ⊢
    omega
  · rename_i hi
    change ¬ i.val < width.val at hi
    refine spec_ok ?_
    apply UScalar.eq_imp
    rw [hx, show n - i.val.toNat = 0 by omega]
    simp

theorem top_byte_lt (v n : Nat) (hn1 : 1 ≤ n) (hv : v < 2 ^ (8 * n - 2)) :
    v / 2 ^ (8 * (n - 1)) < 64 := by
  rw [Nat.div_lt_iff_lt_mul (by positivity)]
  have : 2 ^ (8 * (n - 1)) * (64 : Nat) = 2 ^ (8 * n - 2) := by
    rw [show (64 : Nat) = 2 ^ 6 from rfl, ← Nat.pow_add]; congr 1; omega
  rw [Nat.mul_comm 64, this]
  exact hv

/-- `write_varint` into a zeroed buffer of exactly the encoded length. -/
theorem write_varint_spec (v : U64) (len tag : I32) (n j : Nat)
    (hlenspec : varint_len v = ok (.Ok len)) (hn : len.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8)
    (hv : v.val < 2 ^ (8 * n - 2))
    (htag : (if len = 1#i32 then 0#i32 else if len = 2#i32 then 64#i32
      else if len = 4#i32 then 128#i32 else 192#i32) = tag)
    (htv : tag.bv.toNat = 64 * j) (hj : j < 4) (out : Pion.Bytes) (hout : out.val.length = n) :
    Spec (write_varint out 0#i32 v) (fun r => r.1 = .Ok (Pion.I32.add 0#i32 len) ∧
      r.2.val.length = n ∧
      (∃ b0, r.2.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte v.val n 0) ∧
      ∀ k, 1 ≤ k → k < n → ∃ bk, r.2.val[k]? = some bk ∧ bk.val = vbyte v.val n k) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  unfold write_varint
  rw [hlenspec]
  simp only [bind_ok]
  obtain ⟨l, hl, hlv⟩ := bytes_length_spec out (by omega)
  have c1 : ¬ ((0#i32 : I32) < 0#i32) := by decide
  have c2 : decide ((0#i32 : I32) > l) = false := by
    apply decide_eq_false; change ¬ l.val < (0#i32 : I32).val; rw [zero]; omega
  have hsub := i32_sub l 0#i32 (by rw [zero]; omega) (by rw [zero]; omega)
  have c3 : decide (len > Pion.I32.sub l 0#i32) = false := by
    apply decide_eq_false; change ¬ (Pion.I32.sub l 0#i32).val < len.val; rw [hsub, zero]; omega
  simp only [c1, ite_false, hl, bind_ok, c2, Bool.false_eq_true, c3]
  refine spec_bind (write_loop_spec v len n hn hn1 hn8 out hout) (fun r hr => ?_)
  obtain ⟨i1, out1⟩ := r
  obtain ⟨olen, oall⟩ := hr
  dsimp only at olen oall ⊢
  rw [htag]
  obtain ⟨b0, hb0, hb0v⟩ := oall 0 (by omega)
  refine spec_bind (bytes_get_spec out1 0#i32 (by rw [zero]) (by rw [zero]; omega)) (fun b hb => ?_)
  rw [zero] at hb
  simp only [Int.toNat_zero, hb0, Option.some.injEq] at hb
  subst hb
  refine spec_bind (bytes_set_spec out1 0#i32 _ (by rw [zero]) (by rw [zero]; omega)) (fun o2 ho2 => ?_)
  rw [zero] at ho2
  simp only [Int.toNat_zero] at ho2
  refine spec_ok ⟨rfl, by rw [ho2, List.length_set]; exact olen, ⟨_, by rw [ho2]; exact List.getElem?_set_self (by omega), ?_⟩, ?_⟩
  · have hlt : b0.val < 64 := by
      rw [hb0v]; simp only [vbyte, Nat.sub_zero]
      exact lt_of_le_of_lt (Nat.mod_le _ _) (top_byte_lt v.val n hn1 hv)
    rw [tag_byte b0 tag j hlt hj htv, hb0v]
  · intro k hk1 hk2
    obtain ⟨bk, hbk, hbkv⟩ := oall k hk2
    exact ⟨bk, by rw [ho2, List.getElem?_set_ne (by omega)]; exact hbk, hbkv⟩

/-- `decode_varint` on a canonical `n = 2^j`-byte encoding of `v` returns `(v, n)`. -/
theorem decode_varint_spec (v : U64) (data : Pion.Bytes) (n j : Nat) (hn1 : 1 ≤ n) (hn8 : n ≤ 8)
    (hnj : n = 2 ^ j) (hj : j < 4) (hv : v.val < 2 ^ (8 * n - 2)) (hlen : data.val.length = n)
    (h0 : ∃ b0, data.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte v.val n 0)
    (hbytes : ∀ k, 1 ≤ k → k < n → ∃ bk, data.val[k]? = some bk ∧ bk.val = vbyte v.val n k) :
    Spec (decode_varint data) (fun r => ∃ w : I32, r = .Ok (v, w) ∧ w.val = n) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have top := top_byte_lt v.val n hn1 hv
  unfold decode_varint
  refine spec_bind (bytes_length_spec data (by omega)) (fun l hl => ?_)
  refine spec_bind (q := fun r : Pion.Res (U64 × I32) QuicError => ∃ w : I32, r = Pion.Res.Ok (v, w) ∧ w.val = n)
    ?_ (fun r hr => spec_ok hr)
  unfold read_varint
  have c1 : (decide ((0#i32 : I32) < 0#i32) || decide (l < 0#i32)) = false := by
    simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not]
    exact ⟨by decide, by change ¬ l.val < (0#i32 : I32).val; rw [zero]; omega⟩
  rw [c1]
  simp only [Bool.false_eq_true, ite_false]
  refine spec_bind (p := fun c : Bool => c = false)
    (spec_bind (bytes_length_spec data (by omega)) (fun l2 hl2 => spec_ok ?_)) (fun c hc => ?_)
  · apply decide_eq_false; change ¬ l2.val < l.val; omega
  subst hc
  have c2 : (false || decide ((0#i32 : I32) ≥ l)) = false := by
    simp only [Bool.false_or, decide_eq_false_iff_not]
    change ¬ l.val ≤ (0#i32 : I32).val; rw [zero]; omega
  simp only [c2, Bool.false_eq_true, ite_false]
  obtain ⟨b0, hb0, hb0v⟩ := h0
  refine spec_bind (bytes_get_spec data 0#i32 (by rw [zero]) (by rw [zero]; omega)) (fun b hb => ?_)
  rw [zero] at hb
  simp only [Int.toNat_zero, hb0, Option.some.injEq] at hb
  subst hb
  have hbyte : vbyte v.val n 0 = v.val / 2 ^ (8 * (n - 1)) := by
    simp only [vbyte, Nat.sub_zero]; exact Nat.mod_eq_of_lt (by omega)
  have hB := widen_byte b0
  rw [hb0v, hbyte] at hB
  generalize hBdef : Pion.I32.band (Pion.U8.to_int b0) 255#i32 = B at hB ⊢
  have hBmsb : B.bv.msb = false := by
    rw [BitVec.msb_eq_false_iff_two_mul_lt]; rw [hB]; simp only [Nat.reducePow]; omega
  -- `b0 >> 6` recovers the length exponent `j`.
  rw [Pion.I32.shr_if]
  rw [ite_eq_left (by decide)]
  simp only [bind_ok]
  have six : (6#i32 : I32).val.toNat = 6 := rfl
  have hR : (B.bv.sshiftRight (6#i32 : I32).val.toNat).toNat = j := by
    rw [BitVec.sshiftRight_eq_of_msb_false hBmsb, BitVec.toNat_ushiftRight, hB, six,
      Nat.shiftRight_eq_div_pow]
    simp only [Nat.reducePow]
    omega
  generalize hRdef : (⟨B.bv.sshiftRight (6#i32 : I32).val.toNat⟩ : I32) = R
  have hRv : R.val = j := by
    rw [← hRdef, i32_val_of_small _ (by show (B.bv.sshiftRight _).toNat < _; rw [hR]; omega)]
    show ((B.bv.sshiftRight (6#i32 : I32).val.toNat).toNat : Int) = j
    rw [hR]
  rw [Pion.I32.shl_if]
  rw [ite_eq_left ⟨by omega, by omega⟩]
  simp only [bind_ok]
  have hW : ((1#i32 : I32).bv <<< R.val.toNat).toNat = n := by
    rw [BitVec.toNat_shiftLeft, show (1#i32 : I32).bv.toNat = 1 from rfl, Nat.one_shiftLeft,
      show R.val.toNat = j by omega, hnj]
    exact Nat.mod_eq_of_lt (by rw [← hnj]; show n < 2 ^ 32; simp only [Nat.reducePow]; omega)
  generalize hWdef : (⟨(1#i32 : I32).bv <<< R.val.toNat⟩ : I32) = W
  have hWv : W.val = n := by
    rw [← hWdef, i32_val_of_small _ (by show ((1#i32 : I32).bv <<< R.val.toNat).toNat < _; rw [hW]; omega)]
    show (((1#i32 : I32).bv <<< R.val.toNat).toNat : Int) = n
    rw [hW]
  have hsub := i32_sub l 0#i32 (by rw [zero]; omega) (by rw [zero]; omega)
  rw [ite_eq_right (by change ¬ (Pion.I32.sub l 0#i32).val < W.val; rw [hsub, zero, hWv]; omega)]
  have h63 : (Pion.I32.band B 63#i32).bv.toNat = v.val / 2 ^ (8 * (n - 1)) := by
    show (B.bv &&& (63#32 : BitVec 32)).toNat = _
    rw [BitVec.toNat_and, show (63#32 : BitVec 32).toNat = 2 ^ 6 - 1 from rfl,
      Nat.and_two_pow_sub_one_eq_mod, hB]
    simp only [Nat.reducePow]
    omega
  have hval := widen_u64 (Pion.I32.band B 63#i32) (by rw [h63]; omega)
  rw [h63] at hval
  refine spec_bind (read_loop_spec v data n W hWv hn1 hn8 hv hlen hbytes _ hval) (fun r hr => ?_)
  obtain ⟨i1, value1⟩ := r
  dsimp only at hr ⊢
  subst hr
  have hadd := i32_add 0#i32 W (by rw [zero]; omega) (by rw [zero]; omega)
  exact spec_ok ⟨_, rfl, by rw [hadd, zero, hWv]; simp⟩

theorem roundtrip_core (v : U64) (len tag : I32) (n j : Nat)
    (hlenspec : varint_len v = ok (.Ok len)) (hn : len.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8)
    (hnj : n = 2 ^ j) (hj : j < 4) (hv : v.val < 2 ^ (8 * n - 2))
    (htag : (if len = 1#i32 then 0#i32 else if len = 2#i32 then 64#i32
      else if len = 4#i32 then 128#i32 else 192#i32) = tag)
    (htv : tag.bv.toNat = 64 * j) :
    ∃ b : Pion.Bytes, encode_varint v = ok (.Ok b) ∧ b.val.length = n ∧
      decode_varint b = ok (.Ok (v, len)) := by
  have hnew : (Pion.Bytes.new len).val.length = n := by
    simp only [Pion.Bytes.new, Pion.listMake, List.length_replicate]; omega
  obtain ⟨r, hr, h1, h2, h3, h4⟩ :=
    write_varint_spec v len tag n j hlenspec hn hn1 hn8 hv htag htv hj _ hnew
  obtain ⟨d, hd, w, rfl, hw⟩ := decode_varint_spec v r.2 n j hn1 hn8 hnj hj hv h2 h3 h4
  have hwl : w = len := (IScalar.eq_equiv w len).mpr (by rw [hw, hn])
  subst hwl
  refine ⟨r.2, ?_, h2, hd⟩
  unfold encode_varint
  rw [hlenspec]
  simp only [bind_ok]
  rw [hr]
  obtain ⟨r1, r2⟩ := r
  dsimp only at h1 ⊢
  subst h1
  simp only [bind_ok]
  rfl

/-- RFC 9000 §16: every value below `2^62` encodes to its minimal-length varint, which
decodes back to exactly the same value and length. -/
theorem varint_roundtrip (v : U64) (hv : v.val ≤ 4611686018427387903) :
    ∃ (b : Pion.Bytes) (len : I32), varint_len v = ok (.Ok len) ∧ encode_varint v = ok (.Ok b) ∧
      b.val.length = len.val.toNat ∧ decode_varint b = ok (.Ok (v, len)) := by
  have hspec := varint_len_spec v
  by_cases c1 : v.val < 64
  · rw [ite_eq_left c1] at hspec
    obtain ⟨b, he, hl, hd⟩ := roundtrip_core v 1#i32 0#i32 1 0 hspec rfl (by decide) (by decide) rfl
      (by decide) (by show v.val < 64; exact c1) (by decide) rfl
    exact ⟨b, _, hspec, he, by rw [hl]; rfl, hd⟩
  rw [ite_eq_right c1] at hspec
  by_cases c2 : v.val < 16384
  · rw [ite_eq_left c2] at hspec
    obtain ⟨b, he, hl, hd⟩ := roundtrip_core v 2#i32 64#i32 2 1 hspec rfl (by decide) (by decide) rfl
      (by decide) (by show v.val < 16384; exact c2) (by decide) rfl
    exact ⟨b, _, hspec, he, by rw [hl]; rfl, hd⟩
  rw [ite_eq_right c2] at hspec
  by_cases c3 : v.val < 1073741824
  · rw [ite_eq_left c3] at hspec
    obtain ⟨b, he, hl, hd⟩ := roundtrip_core v 4#i32 128#i32 4 2 hspec rfl (by decide) (by decide) rfl
      (by decide) (by show v.val < 1073741824; exact c3) (by decide) rfl
    exact ⟨b, _, hspec, he, by rw [hl]; rfl, hd⟩
  rw [ite_eq_right c3, ite_eq_left hv] at hspec
  obtain ⟨b, he, hl, hd⟩ := roundtrip_core v 8#i32 192#i32 8 3 hspec rfl (by decide) (by decide) rfl
    (by decide) (by show v.val < 4611686018427387904; omega) (by decide) rfl
  exact ⟨b, _, hspec, he, by rw [hl]; rfl, hd⟩

/-- Distinct values never share an encoding: `encode_varint` is injective on `[0, 2^62)`. -/
theorem encode_varint_injective (v w : U64) (hv : v.val ≤ 4611686018427387903)
    (hw : w.val ≤ 4611686018427387903) (b : Pion.Bytes)
    (h1 : encode_varint v = ok (.Ok b)) (h2 : encode_varint w = ok (.Ok b)) : v = w := by
  obtain ⟨b1, l1, -, e1, -, d1⟩ := varint_roundtrip v hv
  obtain ⟨b2, l2, -, e2, -, d2⟩ := varint_roundtrip w hw
  rw [h1] at e1; rw [h2] at e2
  simp only [ok.injEq, Pion.Res.Ok.injEq] at e1 e2
  subst e1 e2
  rw [d1] at d2
  simp only [ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq] at d2
  exact d2.1

end QuicProofs
