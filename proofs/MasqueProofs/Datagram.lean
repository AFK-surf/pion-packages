import MasqueProofs.Common

namespace MasqueProofs

open Aeneas Aeneas.Std Result ControlFlow
open masque

private theorem to_byte_val (x : U64) :
    (Pion.I32.to_byte (Pion.I64.to_int (Pion.U64.to_int64 x))).val = x.val % 256 := by
  show (((x.bv.setWidth 64).signExtend 32).signExtend 8).toNat = x.bv.toNat % 256
  rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide), BitVec.signExtend_eq_setWidth_of_le _ (by decide)]
  simp only [BitVec.toNat_setWidth, Nat.reducePow]
  omega

private theorem widen_byte (b : U8) : (Pion.I32.band (Pion.U8.to_int b) 255#i32).bv.toNat = b.val := by
  show ((b.bv.setWidth 32) &&& (255#32 : BitVec 32)).toNat = b.bv.toNat
  have h255 : (255#32 : BitVec 32).toNat = 2 ^ 8 - 1 := rfl
  have hb := b.bv.isLt
  rw [BitVec.toNat_and, BitVec.toNat_setWidth, h255, Nat.and_two_pow_sub_one_eq_mod]
  simp only [Nat.reducePow] at hb ⊢
  omega

private theorem widen_u64 (y : I32) (h : y.bv.toNat < 2147483648) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 y)).val = y.bv.toNat := by
  show ((y.bv.signExtend 64).signExtend 64).toNat = y.bv.toNat
  have hm : y.bv.msb = false := by
    rw [BitVec.msb_eq_false_iff_two_mul_lt]; simp only [Nat.reducePow]; omega
  rw [BitVec.signExtend_eq, BitVec.signExtend_eq_setWidth_of_msb_false hm, BitVec.toNat_setWidth]
  exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)

private theorem band_mask (x m : U64) (k : Nat) (hm : m.val = 2 ^ k - 1) :
    (Pion.U64.band x m).val = x.val % 2 ^ k := by
  change (x.bv &&& m.bv).toNat = _
  rw [BitVec.toNat_and]
  simp only [UScalar.bv_toNat]
  rw [hm, Nat.and_two_pow_sub_one_eq_mod]

private theorem u8_lt (b : U8) : b.val < 256 := b.bv.isLt

private theorem tag_byte (b : U8) (tag : I32) (j : Nat) (hb : b.val < 64) (hj : j < 4)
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

private theorem shift_step (x s : Nat) : x / 2 ^ (s + 8) * 256 + x / 2 ^ s % 256 = x / 2 ^ s := by
  rw [Nat.pow_add, ← Nat.div_div_eq_div_mul]
  have := Nat.div_add_mod (x / 2 ^ s) 256
  simp only [Nat.reducePow]
  omega

private def vbyte (v n j : Nat) : Nat := v / 2 ^ (8 * (n - 1 - j)) % 256

private theorem top_byte_lt (v n : Nat) (hn1 : 1 ≤ n) (hv : v < 2 ^ (8 * n - 2)) :
    v / 2 ^ (8 * (n - 1)) < 64 := by
  rw [Nat.div_lt_iff_lt_mul (by positivity)]
  have : 2 ^ (8 * (n - 1)) * (64 : Nat) = 2 ^ (8 * n - 2) := by
    rw [show (64 : Nat) = 2 ^ 6 from rfl, ← Nat.pow_add]; congr 1; omega
  rw [Nat.mul_comm 64, this]
  exact hv

private theorem write_loop_prefix_spec (v : U64) (len : I32) (n : Nat) (hn : len.val = n)
    (hn1 : 1 ≤ n) (hn8 : n ≤ 8) (out : Pion.Bytes) (hout : n ≤ out.val.length)
    (_hmax : out.val.length ≤ 2147483647) :
    Spec (quic.write_varint_loop0 len len 0#i32 v 0#i32 out) (fun r =>
      r.2.val.length = out.val.length ∧
      (∀ j < n, ∃ b, r.2.val[j]? = some b ∧ b.val = vbyte v.val n j) ∧
      (∀ j, n ≤ j → j < out.val.length → r.2.val[j]? = out.val[j]?)) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have onev : (1#i32 : I32).val = 1 := by rfl
  have eight : (8#i32 : I32).val = 8 := by rfl
  have z255 : (255#u64 : U64).val = 2 ^ 8 - 1 := by rfl
  unfold quic.write_varint_loop0
  refine spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ n ∧
      s.2.val.length = out.val.length ∧
      (∀ j < s.1.val.toNat, ∃ b, s.2.val[j]? = some b ∧ b.val = vbyte v.val n j) ∧
      (∀ j, s.1.val.toNat ≤ j → j < out.val.length → s.2.val[j]? = out.val[j]?))
    (fun s => (n - s.1.val).toNat)
    (fun r : I32 × Pion.Bytes => r.2.val.length = out.val.length ∧
      (∀ j < n, ∃ b, r.2.val[j]? = some b ∧ b.val = vbyte v.val n j) ∧
      (∀ j, n ≤ j → j < out.val.length → r.2.val[j]? = out.val[j]?))
    ?_ (0#i32, out) ⟨by dsimp only; rw [zero], by dsimp only; omega, rfl,
      by dsimp only; intro j hj; rw [zero] at hj; simp at hj,
      by dsimp only; intro j _ _; rfl⟩
  rintro ⟨i, o⟩ ⟨i0, i1, olen, oall, orest⟩
  dsimp only at i0 i1 olen oall orest ⊢
  unfold quic.write_varint_loop0.body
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
    unfold Pion.U64.shr_i32
    dsimp only
    rw [ite_eq_left ⟨by rw [sh]; omega, by rw [sh]; omega⟩]
    simp only [bind_ok]
    refine spec_bind (bytes_set_spec o _ _ (by rw [ai]; omega) (by rw [ai, olen]; omega)) (fun o' ho' => ?_)
    have hs := succ_i32 i i0 (by omega)
    refine spec_ok ?_
    dsimp only
    refine ⟨⟨by omega, by omega, by rw [ho', List.length_set]; exact olen, ?_, ?_⟩, by omega⟩
    · intro j hj
      rw [hs] at hj
      rw [ho', ai]
      by_cases hji : j < i.val.toNat
      · obtain ⟨b, hb, hbv⟩ := oall j hji
        exact ⟨b, by rw [List.getElem?_set_ne (by omega)]; exact hb, hbv⟩
      · have hj' : j = i.val.toNat := by omega
        subst hj'
        refine ⟨_, List.getElem?_set_self (by rw [olen]; omega), ?_⟩
        rw [to_byte_val, band_mask _ _ 8 z255]
        show (v.bv >>> s.val.toNat).toNat % 2 ^ 8 % 256 = vbyte v.val n i.val.toNat
        rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
        simp only [vbyte, UScalar.bv_toNat]
        have : s.val.toNat = 8 * (n - 1 - i.val.toNat) := by omega
        rw [this]
        have h28 : (2 ^ 8 : Nat) = 256 := rfl
        rw [h28, Nat.mod_mod]
    · intro j hj1 hj2
      rw [ho', ai, List.getElem?_set_ne (by omega)]
      exact orest j (by omega) hj2
  · rename_i hi
    change ¬ i.val < len.val at hi
    refine spec_ok ⟨olen, fun j hj => oall j (by omega), fun j hj1 hj2 => orest j (by omega) hj2⟩

private theorem write_varint_prefix_spec (v : U64) (len tag : I32) (n j : Nat)
    (hlenspec : quic.varint_len v = ok (.Ok len)) (hn : len.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8)
    (hv : v.val < 2 ^ (8 * n - 2))
    (htag : (if len = 1#i32 then 0#i32 else if len = 2#i32 then 64#i32
      else if len = 4#i32 then 128#i32 else 192#i32) = tag)
    (htv : tag.bv.toNat = 64 * j) (hj : j < 4) (out : Pion.Bytes)
    (hout : n ≤ out.val.length) (hmax : out.val.length ≤ 2147483647) :
    Spec (quic.write_varint out 0#i32 v) (fun r => r.1 = .Ok (Pion.I32.add 0#i32 len) ∧
      r.2.val.length = out.val.length ∧
      (∃ b0, r.2.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte v.val n 0) ∧
      (∀ k, 1 ≤ k → k < n → ∃ bk, r.2.val[k]? = some bk ∧ bk.val = vbyte v.val n k) ∧
      (∀ k, n ≤ k → k < out.val.length → r.2.val[k]? = out.val[k]?)) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  unfold quic.write_varint
  rw [hlenspec]
  simp only [bind_ok]
  obtain ⟨l, hl, hlv⟩ := bytes_length_spec out hmax
  have c1 : ¬ ((0#i32 : I32) < 0#i32) := by decide
  have c2 : decide ((0#i32 : I32) > l) = false := by
    apply decide_eq_false; change ¬ l.val < (0#i32 : I32).val; rw [zero]; omega
  have hsub := i32_sub l 0#i32 (by rw [zero]; omega) (by rw [zero]; omega)
  have c3 : decide (len > Pion.I32.sub l 0#i32) = false := by
    apply decide_eq_false; change ¬ (Pion.I32.sub l 0#i32).val < len.val; rw [hsub, zero]; omega
  simp only [c1, ite_false, hl, bind_ok, c2, Bool.false_eq_true, c3]
  refine spec_bind (write_loop_prefix_spec v len n hn hn1 hn8 out hout hmax) (fun r hr => ?_)
  obtain ⟨i1, out1⟩ := r
  obtain ⟨olen, oall, orest⟩ := hr
  dsimp only at olen oall orest ⊢
  rw [htag]
  obtain ⟨b0, hb0, hb0v⟩ := oall 0 (by omega)
  refine spec_bind (bytes_get_spec out1 0#i32 (by rw [zero]) (by rw [zero]; omega)) (fun b hb => ?_)
  rw [zero] at hb
  simp only [Int.toNat_zero, hb0, Option.some.injEq] at hb
  subst hb
  refine spec_bind (bytes_set_spec out1 0#i32 _ (by rw [zero]) (by rw [zero]; omega)) (fun o2 ho2 => ?_)
  rw [zero] at ho2
  simp only [Int.toNat_zero] at ho2
  refine spec_ok ⟨rfl, by rw [ho2, List.length_set]; exact olen, ⟨_, by rw [ho2]; exact List.getElem?_set_self (by omega), ?_⟩, ?_, ?_⟩
  · have hlt : b0.val < 64 := by
      rw [hb0v]; simp only [vbyte, Nat.sub_zero]
      exact lt_of_le_of_lt (Nat.mod_le _ _) (top_byte_lt v.val n hn1 hv)
    rw [tag_byte b0 tag j hlt hj htv, hb0v]
  · intro k hk1 hk2
    obtain ⟨bk, hbk, hbkv⟩ := oall k hk2
    exact ⟨bk, by rw [ho2, List.getElem?_set_ne (by omega)]; exact hbk, hbkv⟩
  · intro k hk1 hk2
    rw [ho2, List.getElem?_set_ne (by omega)]
    exact orest k hk1 hk2

private theorem read_loop_prefix_spec (v : U64) (data : Pion.Bytes) (n : Nat) (width : I32)
    (hw : width.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8) (hv : v.val < 2 ^ (8 * n - 2))
    (hlen : n ≤ data.val.length) (_hmax : data.val.length ≤ 2147483647)
    (hbytes : ∀ j, 1 ≤ j → j < n → ∃ b, data.val[j]? = some b ∧ b.val = vbyte v.val n j)
    (value : U64) (hval : value.val = v.val / 2 ^ (8 * (n - 1))) :
    Spec (quic.read_varint_loop0 width data 0#i32 1#i32 value) (fun r => r.2 = v) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have onev : (1#i32 : I32).val = 1 := by rfl
  unfold quic.read_varint_loop0
  refine spec_loop _ (fun s : I32 × U64 => 1 ≤ s.1.val ∧ s.1.val ≤ n ∧
      s.2.val = v.val / 2 ^ (8 * (n - s.1.val.toNat)))
    (fun s => (n - s.1.val).toNat) (fun r : I32 × U64 => r.2 = v)
    ?_ (1#i32, value) ⟨by dsimp only; rw [onev], by dsimp only; omega,
      by dsimp only; rw [hval, onev]; rfl⟩
  rintro ⟨i, x⟩ ⟨i0, i1, hx⟩
  dsimp only at i0 i1 hx ⊢
  unfold quic.read_varint_loop0.body
  split
  · rename_i hi
    change i.val < width.val at hi
    rw [hw] at hi
    unfold Pion.U64.shl
    rw [ite_eq_left (by decide)]
    simp only [bind_ok]
    have ai := i32_add 0#i32 i (by rw [zero]; omega) (by rw [zero]; omega)
    rw [zero, zero_add] at ai
    obtain ⟨b, hb, hbv⟩ := hbytes i.val.toNat (by omega) (by omega)
    refine spec_bind (bytes_get_spec data _ (by rw [ai]; omega) (by rw [ai]; omega)) (fun b' hb' => ?_)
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
    apply u64_ext_of_val
    rw [hx, show n - i.val.toNat = 0 by omega]
    simp

private theorem read_varint_prefix_spec (v : U64) (data : Pion.Bytes) (endI : I32) (n j : Nat)
    (hn1 : 1 ≤ n) (hn8 : n ≤ 8) (hnj : n = 2 ^ j) (hj : j < 4)
    (hv : v.val < 2 ^ (8 * n - 2)) (hend : endI.val = data.val.length)
    (hlen : n ≤ data.val.length) (hmax : data.val.length ≤ 2147483647)
    (h0 : ∃ b0, data.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte v.val n 0)
    (hbytes : ∀ k, 1 ≤ k → k < n → ∃ bk, data.val[k]? = some bk ∧ bk.val = vbyte v.val n k) :
    Spec (quic.read_varint data 0#i32 endI) (fun r => ∃ w : I32, r = .Ok (v, w) ∧ w.val = n) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have top := top_byte_lt v.val n hn1 hv
  unfold quic.read_varint
  have c1 : (decide ((0#i32 : I32) < 0#i32) || decide (endI < 0#i32)) = false := by
    simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not]
    exact ⟨by decide, by change ¬ endI.val < (0#i32 : I32).val; rw [zero]; omega⟩
  rw [c1]
  simp only [Bool.false_eq_true, ite_false]
  refine spec_bind (p := fun c : Bool => c = false)
    (spec_bind (bytes_length_spec data hmax) (fun l2 hl2 => spec_ok ?_)) (fun c hc => ?_)
  · apply decide_eq_false; change ¬ l2.val < endI.val; omega
  subst hc
  have c2 : (false || decide ((0#i32 : I32) ≥ endI)) = false := by
    simp only [Bool.false_or, decide_eq_false_iff_not]
    change ¬ endI.val ≤ (0#i32 : I32).val; rw [zero]; omega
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
  unfold Pion.I32.shr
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
  unfold Pion.I32.shl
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
  have hsub := i32_sub endI 0#i32 (by rw [zero]; omega) (by rw [zero]; omega)
  rw [ite_eq_right (by change ¬ (Pion.I32.sub endI 0#i32).val < W.val; rw [hsub, zero, hWv]; omega)]
  have h63 : (Pion.I32.band B 63#i32).bv.toNat = v.val / 2 ^ (8 * (n - 1)) := by
    show (B.bv &&& (63#32 : BitVec 32)).toNat = _
    rw [BitVec.toNat_and, show (63#32 : BitVec 32).toNat = 2 ^ 6 - 1 from rfl,
      Nat.and_two_pow_sub_one_eq_mod, hB]
    simp only [Nat.reducePow]
    omega
  have hval := widen_u64 (Pion.I32.band B 63#i32) (by rw [h63]; omega)
  rw [h63] at hval
  refine spec_bind (read_loop_prefix_spec v data n W hWv hn1 hn8 hv hlen hmax hbytes _ hval) (fun r hr => ?_)
  obtain ⟨i1, value1⟩ := r
  dsimp only at hr ⊢
  subst hr
  have hadd := i32_add 0#i32 W (by rw [zero]; omega) (by rw [zero]; omega)
  exact spec_ok ⟨_, rfl, by rw [hadd, zero, hWv]; simp⟩

private theorem write_bytes_spec (out : Pion.Bytes) (start : I32) (data : Pion.Bytes)
    (hstart : 0 ≤ start.val) (hfit : start.val + data.val.length ≤ out.val.length)
    (hmax : out.val.length ≤ 2147483647) :
    Spec (masque.write_bytes out start data) (fun out' =>
      out'.val.length = out.val.length ∧
      (∀ k < start.val.toNat, out'.val[k]? = out.val[k]?) ∧
      (∀ j < data.val.length, out'.val[start.val.toNat + j]? = data.val[j]?)) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  unfold masque.write_bytes
  refine spec_bind (bytes_length_spec data (by omega)) (fun len hlen => ?_)
  unfold masque.write_bytes_loop0
  refine spec_bind (spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ len.val ∧
      s.2.val.length = out.val.length ∧
      (∀ k < start.val.toNat, s.2.val[k]? = out.val[k]?) ∧
      (∀ j < s.1.val.toNat, s.2.val[start.val.toNat + j]? = data.val[j]?))
    (fun s => (len.val - s.1.val).toNat)
    (fun r : I32 × Pion.Bytes => r.2.val.length = out.val.length ∧
      (∀ k < start.val.toNat, r.2.val[k]? = out.val[k]?) ∧
      (∀ j < data.val.length, r.2.val[start.val.toNat + j]? = data.val[j]?))
    ?_ (0#i32, out) ⟨by rw [zero], by rw [zero]; omega, rfl,
      fun k _ => rfl, fun j hj => by rw [zero] at hj; simp at hj⟩) (fun r hr => spec_ok hr)
  rintro ⟨i, o⟩ ⟨i0, i1, olen, opref, odata⟩
  dsimp only at i0 i1 olen opref odata ⊢
  unfold masque.write_bytes_loop0.body
  split
  · rename_i hi
    change i.val < len.val at hi
    have hsi := i32_add start i (by omega) (by omega)
    refine spec_bind (bytes_get_spec data i i0 (by omega)) (fun b hb => ?_)
    refine spec_bind (bytes_set_spec o (Pion.I32.add start i) b (by rw [hsi]; omega)
      (by rw [hsi, olen]; omega)) (fun o' ho' => ?_)
    have hs := succ_i32 i i0 (by omega)
    have hnat : (start.val + i.val).toNat = start.val.toNat + i.val.toNat := by omega
    refine spec_ok ⟨⟨by dsimp only; rw [hs]; omega, by dsimp only; rw [hs]; omega, by rw [ho', List.length_set]; exact olen, ?_, ?_⟩, by dsimp only; rw [hs]; omega⟩
    · intro k hk
      rw [ho', hsi, List.getElem?_set_ne (by omega)]
      exact opref k hk
    · intro j hj
      dsimp only at hj
      rw [hs] at hj
      rw [ho', hsi]
      by_cases hji : j < i.val.toNat
      · rw [List.getElem?_set_ne (by omega)]
        exact odata j hji
      · have hj' : j = i.val.toNat := by omega
        subst hj'
        rw [hnat, List.getElem?_set_self (by rw [olen]; omega)]
        exact hb.symm
  · rename_i hi
    change ¬ i.val < len.val at hi
    refine spec_ok ⟨olen, opref, fun j hj => odata j (by omega)⟩

private theorem copy_range_spec (wire : Pion.Bytes) (start len : I32) (payload : Pion.Bytes)
    (hstart : 0 ≤ start.val) (hlen : len.val = payload.val.length)
    (hfit : start.val + len.val ≤ wire.val.length) (hmax : wire.val.length ≤ 2147483647)
    (hmatch : ∀ j < payload.val.length, wire.val[start.val.toNat + j]? = payload.val[j]?) :
    masque.copy_range wire start len = ok payload := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have hnew : (Pion.Bytes.new len).val.length = payload.val.length := by
    simp only [Pion.Bytes.new, Pion.listMake, List.length_replicate]; omega
  have hspec : Spec (masque.copy_range_loop0 len wire start 0#i32 (Pion.Bytes.new len))
      (fun r => r.2.val.length = payload.val.length ∧
        ∀ j < payload.val.length, r.2.val[j]? = payload.val[j]?) := by
    unfold masque.copy_range_loop0
    refine spec_loop _ (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ len.val ∧
        s.2.val.length = payload.val.length ∧
        ∀ j < s.1.val.toNat, s.2.val[j]? = payload.val[j]?)
      (fun s => (len.val - s.1.val).toNat)
      (fun r : I32 × Pion.Bytes => r.2.val.length = payload.val.length ∧
        ∀ j < payload.val.length, r.2.val[j]? = payload.val[j]?)
      ?_ (0#i32, Pion.Bytes.new len) ⟨by rw [zero], by rw [zero]; omega, hnew,
        fun j hj => by rw [zero] at hj; simp at hj⟩
    rintro ⟨i, o⟩ ⟨i0, i1, olen, oall⟩
    dsimp only at i0 i1 olen oall ⊢
    unfold masque.copy_range_loop0.body
    split
    · rename_i hi
      change i.val < len.val at hi
      have hsi := i32_add start i (by omega) (by omega)
      refine spec_bind (bytes_get_spec wire (Pion.I32.add start i) (by rw [hsi]; omega)
        (by rw [hsi]; omega)) (fun b hb => ?_)
      refine spec_bind (bytes_set_spec o i b i0 (by omega)) (fun o' ho' => ?_)
      have hs := succ_i32 i i0 (by omega)
      have hnat : (start.val + i.val).toNat = start.val.toNat + i.val.toNat := by omega
      refine spec_ok ⟨⟨by dsimp only; rw [hs]; omega, by dsimp only; rw [hs]; omega, by rw [ho', List.length_set]; exact olen, ?_⟩, by dsimp only; rw [hs]; omega⟩
      intro j hj
      dsimp only at hj
      rw [hs] at hj
      rw [ho']
      by_cases hji : j < i.val.toNat
      · rw [List.getElem?_set_ne (by omega)]
        exact oall j hji
      · have hj' : j = i.val.toNat := by omega
        subst hj'
        rw [List.getElem?_set_self (by omega)]
        rw [hsi, hnat] at hb
        have hm := hmatch i.val.toNat (by omega)
        rw [← hm]
        exact hb.symm
    · rename_i hi
      change ¬ i.val < len.val at hi
      refine spec_ok ⟨olen, fun j hj => oall j (by omega)⟩
  obtain ⟨⟨r1, r2⟩, hr, hlen', hall⟩ := hspec
  unfold masque.copy_range
  change (do let (i1, out1) ← masque.copy_range_loop0 len wire start 0#i32 (Pion.Bytes.new len); ok out1) =
    ok payload
  rw [hr]
  simp only [bind_ok]
  change ok r2 = ok payload
  cases r2 with
  | mk l =>
    cases payload with
    | mk pl =>
      apply congrArg ok
      congr 1
      apply List.ext_getElem (by simpa using hlen')
      intro j h1 h2
      have := hall j (by simpa using h2)
      simpa [List.getElem?_eq_getElem h1, List.getElem?_eq_getElem h2] using this

private theorem write_datagram_ok (out wr2 out2 : Pion.Bytes) (next plen : I32) (d : masque.Datagram)
    (hwr : quic.write_varint out 0#i32 d.context = ok (.Ok next, wr2))
    (hout2 : masque.write_bytes wr2 next d.payload = ok out2)
    (hplen : d.payload.length = ok plen) :
    masque.write_datagram out 0#i32 d = ok (.Ok (Pion.I32.add next plen), out2) := by
  unfold masque.write_datagram masque.write_varint_at
  rw [hwr]
  simp only [bind_ok]
  change (do
    let (__t_1, out1) ← (do
      match (Pion.Res.Ok next : Pion.Res I32 quic.QuicError) with
      | .Ok next => ok (Pion.Res.Ok next, wr2)
      | .Err err => do let __t_3 ← map_quic_error err; ok (.Err __t_3, wr2))
    match __t_1 with
    | .Ok __t_3 => do
      let out2 ← write_bytes out1 __t_3 d.payload
      let __t_6 ← d.payload.length
      ok (Pion.Res.Ok (Pion.I32.add __t_3 __t_6), out2)
    | .Err __t_4 => ok (Pion.Res.Err __t_4, out1)) = _
  simp [hout2, hplen]

private theorem bind_write_datagram_ok (out wr2 out2 : Pion.Bytes) (next plen : I32) (d : masque.Datagram)
    (hwr : quic.write_varint out 0#i32 d.context = ok (.Ok next, wr2))
    (hout2 : masque.write_bytes wr2 next d.payload = ok out2)
    (hplen : d.payload.length = ok plen) :
    (do
      let (__t_5, out1) ← masque.write_datagram out 0#i32 d
      match __t_5 with
      | .Ok __t_7 =>
        let __u := __t_7
        ok (Pion.Res.Ok out1 : Pion.Res Pion.Bytes MasqueError)
      | .Err __t_8 => ok (Pion.Res.Err __t_8)) = ok (.Ok out2) := by
  rw [write_datagram_ok out wr2 out2 next plen d hwr hout2 hplen]
  simp [bind_ok]

private theorem write_datagram_bind_ok (x : I32) (y : Pion.Bytes) :
    (do
      let __t ←
        do
          let (__t_5, out1) ← ok ((Pion.Res.Ok x : Pion.Res I32 MasqueError), y)
          match __t_5 with
          | .Ok __t_7 =>
            let __u := __t_7
            ok (Pion.Res.Ok out1 : Pion.Res Pion.Bytes MasqueError)
          | .Err __t_8 => ok (Pion.Res.Err __t_8)
      ok __t) = ok (Pion.Res.Ok y) := by
  simp [bind_ok]

private theorem sub_max_not_lt {maxI len plen : I32} (hm : maxI.val = 2147483647)
    (hl : 0 ≤ len.val) (hp : 0 ≤ plen.val) (hfit : len.val + plen.val ≤ 2147483647)
    (hlt : plen > Pion.I32.sub maxI len) : False := by
  have hsub := i32_sub maxI len (by rw [hm]; omega) (by rw [hm]; omega)
  have hval : (Pion.I32.sub maxI len).val < plen.val := hlt
  omega

private theorem context0_cap_false (d : masque.Datagram) (plen : I32)
    (hctx0 : d.context.val = 0 → plen.val ≤ 65527) :
    (d.context == 0#u64 && decide (plen > 65527#i32)) = false := by
  by_cases hc : d.context = 0#u64
  · have hp_le : plen.val ≤ 65527 := hctx0 (by rw [hc]; rfl)
    have hcap : (65527#i32 : I32).val = 65527 := rfl
    have hdec : decide (plen > 65527#i32) = false :=
      decide_eq_false (by change ¬ (65527#i32 : I32).val < plen.val; omega)
    rw [hc, hdec]
    decide
  · have hbeq : (d.context == 0#u64) = false := by
      cases h0 : (d.context == 0#u64)
      · rfl
      · exfalso
        apply hc
        exact eq_of_beq h0
    rw [hbeq]
    rfl

private theorem datagram_wire_size_udp_ok (d : masque.Datagram) (len plen : I32)
    (hlenspec : quic.varint_len d.context = ok (.Ok len))
    (hplen : d.payload.length = ok plen)
    (hlen0 : 0 ≤ len.val) (hplen0 : 0 ≤ plen.val)
    (hctx0 : d.context.val = 0 → plen.val ≤ 65527)
    (hfit : len.val + plen.val ≤ 2147483647) :
    masque.datagram_wire_size d false = ok (.Ok (Pion.I32.add len plen)) := by
  have hfalse := context0_cap_false d plen hctx0
  unfold masque.datagram_wire_size masque.varint_len_u64
  rw [hlenspec, bind_ok]
  dsimp only
  rw [hplen, bind_ok]
  simp only [Bool.false_eq_true, ite_false, hfalse, ite_false, bind_ok]
  split
  · rename_i hlt
    exact (sub_max_not_lt rfl hlen0 hplen0 hfit hlt).elim
  · simp

private theorem udp_roundtrip_core (d : masque.Datagram) (len tag : I32) (n j : Nat)
    (hlenspec : quic.varint_len d.context = ok (.Ok len))
    (hn : len.val = n) (hn1 : 1 ≤ n) (hn8 : n ≤ 8) (hnj : n = 2 ^ j) (hj : j < 4)
    (hv : d.context.val < 2 ^ (8 * n - 2))
    (htag : (if len = 1#i32 then 0#i32 else if len = 2#i32 then 64#i32
      else if len = 4#i32 then 128#i32 else 192#i32) = tag)
    (htv : tag.bv.toNat = 64 * j)
    (hctx0 : d.context.val = 0 → d.payload.val.length ≤ 65527)
    (hpay : d.payload.val.length ≤ 2147483647 - n) :
    ∃ wire : Pion.Bytes,
      masque.encode_udp_datagram d = ok (.Ok wire) ∧
      wire.val.length = n + d.payload.val.length ∧
      (∃ b0, wire.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte d.context.val n 0) ∧
      (∀ k, 1 ≤ k → k < n → ∃ bk, wire.val[k]? = some bk ∧ bk.val = vbyte d.context.val n k) ∧
      masque.decode_udp_datagram wire = ok (.Ok d) := by
  have zero : (0#i32 : I32).val = 0 := by rfl
  have hpl : d.payload.val.length ≤ 2147483647 := by omega
  obtain ⟨plen, hplen, hplenv⟩ := bytes_length_spec d.payload hpl
  have hctx0p : d.context.val = 0 → plen.val ≤ 65527 := fun hc => by
    have := hctx0 hc; omega
  have hsum := i32_add len plen (by omega) (by omega)
  have hnew : (Pion.Bytes.new (Pion.I32.add len plen)).val.length = n + d.payload.val.length := by
    simp only [Pion.Bytes.new, Pion.listMake, List.length_replicate]; omega
  obtain ⟨wr, hwr, hwr1, hwrlen, hwr0, hwrk, hwrrest⟩ :=
    write_varint_prefix_spec d.context len tag n j hlenspec hn hn1 hn8 hv htag htv hj
      (Pion.Bytes.new (Pion.I32.add len plen)) (by omega) (by omega)
  have hwr1_val : (Pion.I32.add 0#i32 len).val = n := by
    rw [i32_add 0#i32 len (by rw [zero]; omega) (by rw [zero]; omega), zero, zero_add, hn]
  have hwr_next : wr.1 = .Ok (Pion.I32.add 0#i32 len) := hwr1
  obtain ⟨out2, hout2, hout2len, hout2pref, hout2data⟩ :=
    write_bytes_spec wr.2 (Pion.I32.add 0#i32 len) d.payload (by rw [hwr1_val]; omega)
      (by rw [hwr1_val, hwrlen, hnew]; omega) (by rw [hwrlen, hnew]; omega)
  have henc : masque.encode_udp_datagram d = ok (.Ok out2) := by
    have hds := datagram_wire_size_udp_ok d len plen hlenspec hplen (by omega) (by omega) hctx0p (by omega)
    unfold masque.encode_udp_datagram masque.encode_datagram_with
    rw [hds, bind_ok]
    dsimp only
    rcases wr with ⟨wr1, wr2⟩
    dsimp only at hwr1 hout2
    subst wr1
    rw [write_datagram_ok _ wr2 out2 (Pion.I32.add 0#i32 len) plen d hwr hout2 hplen]
    exact write_datagram_bind_ok _ out2
  have hout2_0 : ∃ b0, out2.val[0]? = some b0 ∧ b0.val = 64 * j + vbyte d.context.val n 0 := by
    obtain ⟨b0, hb0, hb0v⟩ := hwr0
    exact ⟨b0, by rw [hout2pref 0 (by rw [hwr1_val]; omega)]; exact hb0, hb0v⟩
  have hout2_k : ∀ k, 1 ≤ k → k < n → ∃ bk, out2.val[k]? = some bk ∧ bk.val = vbyte d.context.val n k := by
    intro k hk1 hk2
    obtain ⟨bk, hbk, hbv⟩ := hwrk k hk1 hk2
    exact ⟨bk, by rw [hout2pref k (by rw [hwr1_val]; omega)]; exact hbk, hbv⟩
  have hout2_tot : out2.val.length = n + d.payload.val.length := by rw [hout2len, hwrlen, hnew]
  obtain ⟨endI, hendI, hendIv⟩ := bytes_length_spec out2 (by omega)
  obtain ⟨rr, hrr, w, hrr_eq, hwv⟩ :=
    read_varint_prefix_spec d.context out2 endI n j hn1 hn8 hnj hj hv hendIv (by omega) (by omega)
      hout2_0 hout2_k
  have hw_eq : w = Pion.I32.add 0#i32 len := i32_ext_of_val (by rw [hwv, hwr1_val])
  have hsub_len := i32_sub endI w (by omega) (by omega)
  have hcopy : masque.copy_range out2 w (Pion.I32.sub endI w) = ok d.payload := by
    refine copy_range_spec out2 w (Pion.I32.sub endI w) d.payload (by omega)
      (by rw [hsub_len, hendIv, hout2_tot, hwv]; omega)
      (by rw [hsub_len, hendIv, hwv]; omega) (by omega) ?_
    intro k hk
    have hk' := hout2data k hk
    rw [hwr1_val] at hk'
    rw [show w.val.toNat = n by omega]
    exact hk'
  have hdec : masque.decode_udp_datagram out2 = ok (.Ok d) := by
    have hfalse2 := context0_cap_false d (Pion.I32.sub endI w) (fun hc => by
      have := hctx0 hc; omega)
    unfold masque.decode_udp_datagram masque.read_datagram_with masque.read_varint_at
    rw [hendI]
    simp only [bind_ok]
    rw [hrr]
    simp only [bind_ok, hrr_eq, Bool.false_eq_true, ite_false]
    change (do
        let __r ← (do
          let __s : Sum (Pion.Res Datagram MasqueError) Unit ←
            if (d.context == 0#u64 && decide (Pion.I32.sub endI w > 65527#i32)) = true then
              ok (Sum.inl (Pion.Res.Err MasqueError.Datagram : Pion.Res Datagram MasqueError))
            else ok (Sum.inr ())
          match __s with
          | Sum.inl __r => ok __r
          | Sum.inr () => do
            let __t_6 ← copy_range out2 w (Pion.I32.sub endI w)
            ok (Pion.Res.Ok (Datagram.mk d.context __t_6) : Pion.Res Datagram MasqueError))
        ok __r) =
      ok (Pion.Res.Ok d)
    rw [hfalse2]
    simp only [Bool.false_eq_true, ite_false, bind_ok]
    rw [hcopy]
    simp [bind_ok]
  exact ⟨out2, henc, hout2_tot, hout2_0, hout2_k, hdec⟩

/-- RFC 9298 §5: any bounded UDP datagram (including empty..65,527 B payloads with Context ID 0
and any extension context up to `2^62 - 1`) round-trips losslessly through `encode_udp_datagram`
and `decode_udp_datagram`. -/
theorem udp_datagram_roundtrip (d : masque.Datagram)
    (hctx : d.context.val ≤ 4611686018427387903)
    (hctx0 : d.context.val = 0 → d.payload.val.length ≤ 65527)
    (hpay : d.payload.val.length ≤ 2147483647 - 8) :
    ∃ wire : Pion.Bytes,
      masque.encode_udp_datagram d = ok (.Ok wire) ∧
      masque.decode_udp_datagram wire = ok (.Ok d) := by
  have hspec : quic.varint_len d.context = ok (if d.context.val < 64 then .Ok 1#i32
      else if d.context.val < 16384 then .Ok 2#i32
      else if d.context.val < 1073741824 then .Ok 4#i32
      else if d.context.val ≤ 4611686018427387903 then .Ok 8#i32
      else .Err .VarintOverflow) := rfl
  by_cases c1 : d.context.val < 64
  · rw [ite_eq_left c1] at hspec
    obtain ⟨w, he, -, -, -, hd⟩ := udp_roundtrip_core d 1#i32 0#i32 1 0 hspec rfl (by decide)
      (by decide) rfl (by decide) (by show d.context.val < 64; exact c1) (by decide) rfl hctx0 (by omega)
    exact ⟨w, he, hd⟩
  rw [ite_eq_right c1] at hspec
  by_cases c2 : d.context.val < 16384
  · rw [ite_eq_left c2] at hspec
    obtain ⟨w, he, -, -, -, hd⟩ := udp_roundtrip_core d 2#i32 64#i32 2 1 hspec rfl (by decide)
      (by decide) rfl (by decide) (by show d.context.val < 16384; exact c2) (by decide) rfl hctx0 (by omega)
    exact ⟨w, he, hd⟩
  rw [ite_eq_right c2] at hspec
  by_cases c3 : d.context.val < 1073741824
  · rw [ite_eq_left c3] at hspec
    obtain ⟨w, he, -, -, -, hd⟩ := udp_roundtrip_core d 4#i32 128#i32 4 2 hspec rfl (by decide)
      (by decide) rfl (by decide) (by show d.context.val < 1073741824; exact c3) (by decide) rfl hctx0 (by omega)
    exact ⟨w, he, hd⟩
  rw [ite_eq_right c3, ite_eq_left hctx] at hspec
  obtain ⟨w, he, -, -, -, hd⟩ := udp_roundtrip_core d 8#i32 192#i32 8 3 hspec rfl (by decide)
    (by decide) rfl (by decide) (by show d.context.val < 4611686018427387904; omega) (by decide) rfl hctx0 (by omega)
  exact ⟨w, he, hd⟩

/-- RFC 9298 §5: Context ID 0 encodes with a single leading `0x00` byte for any UDP payload
up to `65527` bytes (65535 - 8) and decodes back to `(0, payload)`. -/
theorem udp_context0_roundtrip (payload : Pion.Bytes)
    (hpay : payload.val.length ≤ 65527) :
    ∃ wire : Pion.Bytes,
      masque.encode_udp_datagram (Datagram.mk 0#u64 payload) = ok (.Ok wire) ∧
      wire.val.length = 1 + payload.val.length ∧
      wire.val[0]? = some 0#u8 ∧
      masque.decode_udp_datagram wire = ok (.Ok (Datagram.mk 0#u64 payload)) := by
  have hspec : quic.varint_len (Datagram.mk 0#u64 payload).context = ok (.Ok 1#i32) := by rfl
  obtain ⟨w, he, hwlen, ⟨b0, hb0, hb0v⟩, -, hd⟩ :=
    udp_roundtrip_core (Datagram.mk 0#u64 payload) 1#i32 0#i32 1 0 hspec rfl (by decide)
      (by decide) rfl (by decide) (by change (0#u64 : U64).val < 64; decide) (by decide) rfl
      (fun _ => by simpa using hpay) (by simp; omega)
  have hb0_zero : b0 = 0#u8 := by
    apply UScalar.eq_imp
    change b0.val = 0
    rw [hb0v]
    simp only [vbyte]
    rfl
  subst hb0_zero
  exact ⟨w, he, hwlen, hb0, hd⟩

/-- RFC 9298 §5: Context ID 0 UDP payloads exceeding 65,527 bytes are strictly rejected by
`encode_udp_datagram`. -/
theorem udp_context0_payload_overflow (payload : Pion.Bytes)
    (hbad : 65527 < payload.val.length)
    (hmax : payload.val.length ≤ 2147483647) :
    masque.encode_udp_datagram (Datagram.mk 0#u64 payload) = ok (.Err .Datagram) := by
  have hspec : quic.varint_len (0#u64 : U64) = ok (.Ok 1#i32) := by rfl
  obtain ⟨plen, hplen, hplenv⟩ := bytes_length_spec payload hmax
  have hgt_nat : 65527 < plen.val := by
    omega
  unfold masque.encode_udp_datagram masque.encode_datagram_with masque.datagram_wire_size
    masque.varint_len_u64
  rw [hspec]
  simp only [bind_ok, Bool.false_eq_true, ite_false]
  rw [hplen]
  simp only [bind_ok]
  split
  · simp [bind_ok]
  · rename_i hneg
    exfalso
    apply hneg
    simp [decide_eq_true hgt_nat]

/-- Context IDs at or above `2^62` are strictly rejected by `encode_udp_datagram`. -/
theorem udp_datagram_context_overflow (d : masque.Datagram)
    (hbad : 4611686018427387904 ≤ d.context.val) :
    masque.encode_udp_datagram d = ok (.Err .Varint) := by
  have hspec : quic.varint_len d.context = ok (.Err .VarintOverflow) := by
    unfold quic.varint_len
    have h64 : (64#u64 : U64).val = 64 := rfl
    have h16k : (16384#u64 : U64).val = 16384 := rfl
    have h1g : (1073741824#u64 : U64).val = 1073741824 := rfl
    have hmax : quic.varint_max.val = 4611686018427387903 := rfl
    rw [ite_eq_right (by change ¬ d.context.val < (64#u64 : U64).val; omega),
        ite_eq_right (by change ¬ d.context.val < (16384#u64 : U64).val; omega),
        ite_eq_right (by change ¬ d.context.val < (1073741824#u64 : U64).val; omega),
        ite_eq_right (by change ¬ d.context.val ≤ quic.varint_max.val; omega)]
  unfold masque.encode_udp_datagram masque.encode_datagram_with masque.datagram_wire_size
    masque.varint_len_u64
  rw [hspec]
  simp [masque.map_quic_error]

/-- RFC 9297 Quarter Stream IDs above `2^60 - 1` are rejected before payload encoding. -/
theorem http3_datagram_quarter_id_overflow (qid : Std.U64) (d : masque.Datagram)
    (hbad : http3.quarter_stream_id_max.val < qid.val) :
    masque.encode_http3_udp_datagram qid d = ok (.Err .Datagram) ∧
    masque.encode_http3_datagram qid d = ok (.Err .Datagram) := by
  have hgt : qid > http3.quarter_stream_id_max := hbad
  constructor
  · unfold masque.encode_http3_udp_datagram masque.wrap_http3_datagram
    rw [ite_eq_left hgt]
    simp
  · unfold masque.encode_http3_datagram masque.wrap_http3_datagram
    rw [ite_eq_left hgt]
    simp

end MasqueProofs
