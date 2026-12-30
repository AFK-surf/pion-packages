import ProofSupport
import Mathlib.Data.List.Lex

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

set_option maxRecDepth 4096
set_option exponentiation.threshold 1150

namespace SqliteProofs

private def signCmp [LT α] [DecidableRel (α := α) (· < ·)] (a b : α) : I32 :=
  if a < b then (-1)#i32 else if b < a then 1#i32 else 0#i32

private theorem sign_congr [LT α] [DecidableRel (α := α) (· < ·)]
    [LT β] [DecidableRel (α := β) (· < ·)] {a b : α} {x y : β}
    (h₁ : a < b ↔ x < y) (h₂ : b < a ↔ y < x) : signCmp a b = signCmp x y := by
  simp only [signCmp, h₁, h₂]

private theorem sign_swap [LT α] [DecidableRel (α := α) (· < ·)] (a b : α)
    (asymm : a < b → ¬ b < a) : signCmp b a = Pion.I32.neg (signCmp a b) := by
  by_cases hl : a < b
  · have hg := asymm hl
    simp only [signCmp, hl, hg, ite_true, ite_false]
    rfl
  · by_cases hg : b < a
    · simp only [signCmp, hl, hg, ite_true, ite_false]
      rfl
    · simp only [signCmp, hl, hg, ite_false]
      rfl

private theorem cmp_u64 (a b : U64) : compare_u64 a b = ok (signCmp a.val b.val) := rfl
private theorem cmp_i64 (a b : I64) : compare_i64 a b = ok (signCmp a.val b.val) := rfl
private theorem cmp_i32 (a b : I32) : compare_int a b = ok (signCmp a.val b.val) := rfl

private abbrev significandBase : Nat := 4503599627370496
private def integerScale : Nat := 2 ^ 1074
private def exponentField (a : Nat) := a / significandBase
private def fractionField (a : Nat) := a % significandBase

/-- The magnitude in units of the least positive binary64 subnormal.
    The exponent-2047 zero-fraction pattern gives infinity an order key. -/
private def scaledMagnitude (a : Nat) : Nat :=
  let e := exponentField a
  let f := fractionField a
  if e = 0 then f else (significandBase + f) * 2 ^ (e - 1)

private theorem scaled_exact (a : Nat) (he : exponentField a ≠ 0) :
    scaledMagnitude a = (significandBase + fractionField a) * 2 ^ (exponentField a - 1) := by
  simp [scaledMagnitude, he]

private theorem scaled_strictMono : StrictMono scaledMagnitude := by
  intro a b hab
  let ea := exponentField a
  let eb := exponentField b
  let fa := fractionField a
  let fb := fractionField b
  have hq : ea ≤ eb := Nat.div_le_div_right hab.le
  have hfa : fa < significandBase := Nat.mod_lt _ (by decide)
  have hfb : fb < significandBase := Nat.mod_lt _ (by decide)
  have ha : fa + significandBase * ea = a := Nat.mod_add_div _ _
  have hb : fb + significandBase * eb = b := Nat.mod_add_div _ _
  rcases hq.eq_or_lt with hq | hq
  · have hf : fa < fb := by rw [hq] at ha; omega
    change (if ea = 0 then fa else (significandBase + fa) * 2^(ea - 1)) <
      (if eb = 0 then fb else (significandBase + fb) * 2^(eb - 1))
    rw [← hq]
    split
    · exact hf
    · exact Nat.mul_lt_mul_of_pos_right (by omega) (Nat.two_pow_pos _)
  · have hb0 : eb ≠ 0 := by omega
    change (if ea = 0 then fa else (significandBase + fa) * 2^(ea - 1)) <
      (if eb = 0 then fb else (significandBase + fb) * 2^(eb - 1))
    rw [ite_eq_right hb0]
    have hlow : significandBase * 2^ea ≤ (significandBase + fb) * 2^(eb - 1) := by
      exact Nat.mul_le_mul (by omega) (Nat.pow_le_pow_right (by decide) (by omega))
    apply lt_of_lt_of_le _ hlow
    split
    · rename_i h
      simpa [h] using hfa
    · rename_i h
      have hh : ea = ea - 1 + 1 := by omega
      conv_rhs => rw [hh, Nat.pow_succ]
      rw [show significandBase * (2 ^ (ea - 1) * 2) = (significandBase + significandBase) * 2 ^ (ea - 1) by ring]
      exact Nat.mul_lt_mul_of_pos_right (by omega) (Nat.two_pow_pos _)

private theorem scaled_zero : scaledMagnitude 0 = 0 := rfl

private theorem scaled_1023 : scaledMagnitude (1023 * significandBase) = integerScale := by
  have hexp : exponentField (1023 * significandBase) = 1023 := rfl
  have hfrac : fractionField (1023 * significandBase) = 0 := rfl
  rw [scaled_exact _ (by rw [hexp]; decide), hexp, hfrac]
  change 2^52 * 2^1022 = 2^1074
  rw [← Nat.pow_add]

private theorem scaled_1087 : scaledMagnitude (1087 * significandBase) = (2^64) * integerScale := by
  have hexp : exponentField (1087 * significandBase) = 1087 := rfl
  have hfrac : fractionField (1087 * significandBase) = 0 := rfl
  rw [scaled_exact _ (by rw [hexp]; decide), hexp, hfrac]
  change 2^52 * 2^1086 = 2^64 * 2^1074
  rw [← Nat.pow_add, ← Nat.pow_add]

private theorem exponent_val (a : U64) :
    (Pion.I32.sub (Pion.U64.to_int (⟨a.bv >>> 52⟩ : U64)) 1023#i32).val = (exponentField a.val : Int) - 1023 := by
  let top : U64 := ⟨a.bv >>> 52⟩
  have htop : top.val = exponentField a.val := by
    change (a.bv >>> 52).toNat = a.bv.toNat / 2^52
    rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
  have ha := U64.lt_succ_max a
  have ht : top.val < 4096 := by
    change top.val = a.val / 4503599627370496 at htop
    omega
  have hcast : (Pion.U64.to_int top).val = top.val := by
    rw [Pion.U64.to_int, UScalar.hcast_val_eq]
    change (top.val : Int).bmod 4294967296 = _
    exact Int.bmod_eq_of_le (by omega) (by omega)
  have h1023 : (1023#i32 : I32).val = 1023 := rfl
  change (Pion.I32.sub (Pion.U64.to_int top) 1023#i32).val = _
  rw [i32_sub _ _ (by omega) (by omega), hcast, h1023, htop]

private theorem significand_val (a : U64) :
    (Pion.U64.bor (Pion.U64.band a 4503599627370495#u64) 4503599627370496#u64).val =
      significandBase + fractionField a.val := by
  have hm : a.val &&& (2^52-1) = fractionField a.val := Nat.and_two_pow_sub_one_eq_mod _ _
  change (a.bv &&& 4503599627370495#64 ||| 4503599627370496#64).toNat = _
  rw [BitVec.toNat_or, BitVec.toNat_and]
  change (a.val &&& (2^52-1)) ||| 2^52 = _
  rw [hm]
  have h := Nat.two_pow_add_eq_or_of_lt (Nat.mod_lt a.val (by decide : 0 < 2^52)) 1
  rwa [Nat.mul_one, Nat.or_comm, eq_comm] at h

private theorem shr_exact (x : U64) (n : I32) (s : Nat) (hn : n.val = s) (hs : s < 64) :
    Spec (Pion.U64.shr_i32 x n) (fun y => y.val = x.val / 2^s) := by
  refine ⟨⟨x.bv >>> s⟩, by simp [Pion.U64.shr_i32_if, hn, hs], ?_⟩
  change (x.bv >>> s).toNat = x.bv.toNat / 2^s
  rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]

private theorem shl_exact (x : U64) (n : I32) (s : Nat) (hn : n.val = s) (hs : s < 64)
    (hx : x.val * 2^s < 2^64) : Spec (Pion.U64.shl_i32 x n) (fun y => y.val = x.val * 2^s) := by
  refine ⟨⟨x.bv <<< s⟩, by simp [Pion.U64.shl_i32_if, hn, hs], ?_⟩
  change (x.bv <<< s).toNat = x.bv.toNat * 2^s
  rw [BitVec.toNat_shiftLeft, Nat.shiftLeft_eq]
  exact Nat.mod_eq_of_lt hx

private theorem scaled_mul (i x y : Nat) (h : 0 < y) :
    signCmp (i * y) (x * y) = signCmp i x := by
  apply sign_congr <;> exact Nat.mul_lt_mul_right h

private theorem fractional_order (i s p : Nat) (hp : 0 < p) :
    signCmp (i * p) s =
      if i = s / p then (if s = (s / p) * p then 0#i32 else (-1)#i32)
      else signCmp i (s / p) := by
  have hdiv := Nat.mod_add_div s p
  have hmod := Nat.mod_lt s hp
  have hlo : (s / p) * p ≤ s := by rw [Nat.mul_comm]; omega
  have hhi : s < (s / p + 1) * p := by rw [Nat.add_mul, Nat.one_mul, Nat.mul_comm (s / p)]; omega
  rcases lt_trichotomy i (s / p) with h | h | h
  · have hlt : i * p < s := lt_of_lt_of_le (Nat.mul_lt_mul_of_pos_right h hp) hlo
    simp [signCmp, h, h.ne, hlt]
  · subst i
    by_cases he : s = s / p * p
    · have hle : ¬ s / p * p < s := by omega
      have hge : ¬ s < s / p * p := by omega
      rw [ite_eq_left he]
      simp only [signCmp, ite_true, hle, hge, ite_false]
    · have hlt : s / p * p < s := by omega
      simp [signCmp, he, hlt]
  · have hgt : s < i * p := lt_of_lt_of_le hhi (Nat.mul_le_mul_right _ (by omega))
    have hlt := not_lt_of_ge h.le
    have hl := not_lt_of_ge hgt.le
    simp [signCmp, h, h.ne', hgt, hlt, hl]

private theorem cmp_magnitude (integer absolute : U64) :
    compare_magnitude integer absolute = ok (signCmp (integer.val * integerScale) (scaledMagnitude absolute.val)) := by
  unfold compare_magnitude
  have hextract : Pion.U64.shr absolute 52#u64 = ok ⟨absolute.bv >>> 52⟩ := rfl
  rw [hextract, bind_ok]
  let exponent := Pion.I32.sub (Pion.U64.to_int (⟨absolute.bv >>> 52⟩ : U64)) 1023#i32
  let e := exponentField absolute.val
  have hex : exponent.val = (e : Int) - 1023 := exponent_val absolute
  have hp : 0 < integerScale := Nat.two_pow_pos _
  by_cases hlo : exponent < 0#i32
  · rw [ite_eq_left hlo]
    change exponent.val < 0 at hlo
    have habs : absolute.val < 1023 * significandBase := by
      change exponent.val = (absolute.val / 4503599627370496 : Nat) - (1023 : Int) at hex
      change absolute.val < 1023 * 4503599627370496
      omega
    have hsmall := scaled_strictMono habs
    rw [scaled_1023] at hsmall
    by_cases hi : 0#u64 < integer
    · have hmul : integerScale ≤ integer.val * integerScale := Nat.le_mul_of_pos_left _ hi
      have hgt := lt_of_lt_of_le hsmall hmul
      simp only [hi, ite_true, signCmp, not_lt_of_ge hgt.le, hgt, ite_false]
    · have hiz : integer.val = 0 := by change ¬0 < integer.val at hi; omega
      rw [ite_eq_right hi, hiz, Nat.zero_mul]
      by_cases ha : absolute = 0#u64
      · subst absolute
        rfl
      · have ha0 : 0 < absolute.val := by
          by_contra! h
          exact ha (UScalar.eq_of_val_eq (by change absolute.val = 0; omega))
        have ham := scaled_strictMono ha0
        rw [scaled_zero] at ham
        simp [ha, signCmp, ham]
  · rw [ite_eq_right hlo]
    change ¬ exponent.val < 0 at hlo
    by_cases hhi : exponent > 63#i32
    · rw [ite_eq_left hhi]
      change 63 < exponent.val at hhi
      have habs : 1087 * significandBase ≤ absolute.val := by
        change exponent.val = (absolute.val / 4503599627370496 : Nat) - (1023 : Int) at hex
        change 1087 * 4503599627370496 ≤ absolute.val
        omega
      have hbig := scaled_strictMono.monotone habs
      rw [scaled_1087] at hbig
      have hlt := Nat.mul_lt_mul_of_pos_right (U64.lt_succ_max integer) hp
      exact congrArg ok (by simp [signCmp, lt_of_lt_of_le hlt hbig])
    · rw [ite_eq_right hhi]
      change ¬ 63 < exponent.val at hhi
      let sig := Pion.U64.bor (Pion.U64.band absolute 4503599627370495#u64) 4503599627370496#u64
      have hsig : sig.val = significandBase + fractionField absolute.val := significand_val absolute
      have hf : fractionField absolute.val < significandBase := Nat.mod_lt _ (by decide)
      change fractionField absolute.val < 4503599627370496 at hf
      change sig.val = 4503599627370496 + fractionField absolute.val at hsig
      have he : scaledMagnitude absolute.val = sig.val * 2^(e-1) := by
        rw [scaled_exact _ (by change e ≠ 0; omega), hsig]
      rw [he]
      have n52 : (52#i32 : I32).val = 52 := rfl
      by_cases hge : exponent ≥ 52#i32
      · rw [ite_eq_left hge]
        change 52 ≤ exponent.val at hge
        let s := e - 1075
        have hs : s ≤ 11 := by dsimp [s]; omega
        have hsub : (Pion.I32.sub exponent 52#i32).val = s := by rw [i32_sub _ _ (by omega) (by omega)]; dsimp [s]; omega
        have hbound : sig.val * 2^s < 2^64 := by
          have h2 := Nat.pow_le_pow_right (by decide : 0 < 2) hs
          have hb : sig.val < 2^53 := by omega
          exact lt_of_le_of_lt (Nat.mul_le_mul_left _ h2) (Nat.mul_lt_mul_of_pos_right hb (by decide))
        obtain ⟨x, hx, hxval⟩ := shl_exact sig _ s hsub (by omega) hbound
        rw [hx, bind_ok, cmp_u64, bind_ok, hxval]
        have hn : e - 1 = s + 1074 := by dsimp [s]; omega
        rw [hn, Nat.pow_add, ← Nat.mul_assoc]
        exact congrArg ok (scaled_mul _ _ integerScale hp).symm
      · rw [ite_eq_right hge]
        change ¬ 52 ≤ exponent.val at hge
        let s := 1075 - e
        have hs : s ≤ 52 := by dsimp [s]; omega
        have hsub : (Pion.I32.sub 52#i32 exponent).val = s := by rw [i32_sub _ _ (by omega) (by omega)]; dsimp [s]; omega
        obtain ⟨q, hq, hqval⟩ := shr_exact sig _ s hsub (by omega)
        dsimp only
        rw [hq, bind_ok, cmp_u64, bind_ok]
        have hn : 1074 = s + (e - 1) := by dsimp [s]; omega
        have hscale : integerScale = 2^s * 2^(e - 1) := by rw [← Nat.pow_add, ← hn]; rfl
        rw [hscale, ← Nat.mul_assoc, scaled_mul _ _ _ (Nat.two_pow_pos _), fractional_order _ _ _ (Nat.two_pow_pos _), ← hqval]
        by_cases hEq : integer.val = q.val
        · have hz : signCmp integer.val q.val = 0#i32 := by simp [signCmp, hEq]
          rw [hz, ite_eq_left rfl, ite_eq_left hEq]
          have hle : q.val * 2^s ≤ sig.val := by rw [hqval]; exact Nat.div_mul_le_self _ _
          have hb := U64.lt_succ_max sig
          obtain ⟨x, hx, hxval⟩ := shl_exact q _ s hsub (by omega) (by omega)
          rw [hx, bind_ok]
          by_cases heq : sig.val = q.val * 2^s
          · have hsame : sig = x := UScalar.eq_of_val_eq (heq.trans hxval.symm)
            have hbool : (sig != x) = false := by simp [hsame]
            change ok (if (sig != x) then (-1)#i32 else 0#i32) = _
            rw [ite_eq_left heq, hbool]
            rfl
          · have hdiff : sig ≠ x := by intro h; exact heq ((congrArg UScalar.val h).trans hxval)
            have hbool : (sig != x) = true := by simp [hdiff]
            change ok (if (sig != x) then (-1)#i32 else 0#i32) = _
            rw [ite_eq_right heq, hbool]
            rfl
        · have hz : signCmp integer.val q.val ≠ 0#i32 := by
            rcases lt_or_gt_of_ne hEq with h | h
            · simp [signCmp, h]
            · simp [signCmp, h, not_lt_of_ge h.le]
          rw [ite_eq_right hz, ite_eq_right hEq]
          rfl

private def absBits (real : Pion.Double) : U64 := Pion.U64.band real.bits 9223372036854775807#u64
private def realScale (real : Pion.Double) : Int :=
  let m : Int := scaledMagnitude (absBits real).val
  if real.bits = absBits real then m else -m

private def intScale (integer : I64) : Int := integer.val * (integerScale : Int)

private theorem sign_int_scaled (a b : I64) : signCmp a.val b.val = signCmp (intScale a) (intScale b) := by
  have h : 0 < (integerScale : Int) := by exact_mod_cast Nat.two_pow_pos 1074
  apply sign_congr <;> exact (mul_lt_mul_iff_of_pos_right h).symm

private theorem raw_bits (real : Pion.Double) : Pion.I64.to_uint64 (Pion.Double.to_bits real) = real.bits := by
  apply UScalar.eq_of_val_eq
  change (Pion.I64.to_uint64 (Pion.Double.to_bits real)).bv.toNat = real.bits.bv.toNat
  simp only [Pion.I64.to_uint64, Pion.Double.to_bits, IScalar.hcast_bv_eq]
  change (real.bits.bv.signExtend 64).toNat = _
  rw [BitVec.signExtend_eq]

private theorem integer_unsigned (i : I64) (h : 0 ≤ i.val) : ((Pion.I64.to_uint64 i).val : Int) = i.val := by
  rw [Pion.I64.to_uint64, IScalar.hcast_val_eq]
  have hb : i.val ≤ 9223372036854775807 := by scalar_tac
  change ((i.val % 18446744073709551616).toNat : Int) = _
  rw [Int.emod_eq_of_lt h (by omega), Int.toNat_of_nonneg h]

private theorem negative_unsigned (i : I64) (h : i.val < 0) :
    ((Pion.U64.sub 0#u64 (Pion.I64.to_uint64 i)).val : Int) = -i.val := by
  have hb : -9223372036854775808 ≤ i.val := by scalar_tac
  have hc : (Pion.I64.to_uint64 i).val = (i.val + 18446744073709551616).toNat := by
    rw [Pion.I64.to_uint64, IScalar.hcast_val_eq]
    change (i.val % 18446744073709551616).toNat = _
    have he := Int.emod_eq_of_lt (by omega : 0 ≤ i.val + 18446744073709551616)
      (by omega : i.val + 18446744073709551616 < 18446744073709551616)
    rw [Int.add_emod_right] at he
    rw [he]
  change (((0#64 - (Pion.I64.to_uint64 i).bv).toNat : Nat) : Int) = _
  rw [BitVec.toNat_sub]
  change (((18446744073709551616 - (Pion.I64.to_uint64 i).val) % 18446744073709551616 : Nat) : Int) = _
  rw [hc, Nat.mod_eq_of_lt (by omega)]
  omega

private theorem sign_nat_int (x y : Nat) : signCmp x y = signCmp (x : Int) (y : Int) := by
  apply sign_congr <;> exact Int.ofNat_lt.symm

private theorem magnitude_pos (a : U64) (h : a ≠ 0#u64) : 0 < (scaledMagnitude a.val : Int) := by
  have ha : 0 < a.val := by
    by_contra! hn
    exact h (UScalar.eq_of_val_eq (by change a.val = 0; omega))
  exact_mod_cast (by simpa only [scaled_zero] using scaled_strictMono ha : 0 < scaledMagnitude a.val)

private theorem cmp_mixed_number (integer : I64) (real : Pion.Double) (hn : real.is_nan = false) :
    compare_int_double integer real = ok (signCmp (intScale integer) (realScale real)) := by
  unfold compare_int_double
  simp only [hn, Bool.false_eq_true, ite_false, raw_bits]
  rw [show Pion.U64.band real.bits 9223372036854775807#u64 = absBits real from rfl]
  have hscale : 0 < (integerScale : Int) := by exact_mod_cast Nat.two_pow_pos 1074
  by_cases hz : absBits real = 0#u64
  · rw [ite_eq_left hz, cmp_i64, bind_ok, sign_int_scaled]
    have hrs : realScale real = 0 := by
      unfold realScale
      rw [hz]
      change (if real.bits = 0#u64 then (scaledMagnitude 0 : Int) else -(scaledMagnitude 0 : Int)) = _
      simp [scaled_zero]
    rw [hrs]
    rfl
  · rw [ite_eq_right hz]
    have hp := magnitude_pos (absBits real) hz
    have hpure : 0 ≤ (scaledMagnitude (absBits real).val : Int) := hp.le
    by_cases hi : integer < 0#i64
    · have hsign : intScale integer < 0 := mul_neg_of_neg_of_pos hi hscale
      have hval : integer.val < 0 := hi
      rw [ite_eq_left hi]
      by_cases hs : real.bits = absBits real
      · have hc : intScale integer < realScale real := by simpa only [realScale, hs, ite_true] using lt_of_lt_of_le hsign hpure
        have hbit : (real.bits != absBits real) = false := by simp [hs]
        simp only [hbit, Bool.not_false, ite_true, signCmp, hc]
      · have hbit : (real.bits != absBits real) = true := by simp [hs]
        simp only [hbit, Bool.not_true, Bool.false_eq_true, ite_false, cmp_magnitude, bind_ok,
          sign_nat_int, Int.natCast_mul, negative_unsigned integer hval, realScale, hs]
        rw [← sign_swap _ _ (fun h => not_lt_of_ge h.le)]
        congr 1
        unfold intScale
        rw [Int.neg_mul]
        apply sign_congr <;> omega
    · have hval : 0 ≤ integer.val := by change ¬ integer.val < 0 at hi; omega
      have hsign : 0 ≤ intScale integer := mul_nonneg hval hscale.le
      rw [ite_eq_right hi]
      by_cases hs : real.bits = absBits real
      · have hbit : (real.bits != absBits real) = false := by simp [hs]
        rw [ite_eq_right (by rw [hbit]; decide)]
        simp only [cmp_magnitude, bind_ok, sign_nat_int, Int.natCast_mul, integer_unsigned integer hval, intScale]
        rw [realScale, ite_eq_left hs]
      · have hbit : (real.bits != absBits real) = true := by simp [hs]
        have hc : realScale real < intScale integer := by
          simp only [realScale, hs, ite_false]
          omega
        simp only [hbit, ite_true, signCmp, hc, not_lt_of_ge hc.le, ite_false]

private theorem cmp_two_reals (a b : Pion.Double) :
    compare_reals a b = ok (signCmp (realScale a) (realScale b)) := by
  unfold compare_reals
  simp only [raw_bits]
  simp only [show Pion.U64.band a.bits 9223372036854775807#u64 = absBits a from rfl,
    show Pion.U64.band b.bits 9223372036854775807#u64 = absBits b from rfl]
  have hsign (x : Pion.Double) (h : x.bits ≠ absBits x) : (x.bits != absBits x) = true := by simp [h]
  have hpos (x : Pion.Double) (h : x.bits = absBits x) : (x.bits != absBits x) = false := by simp [h]
  have hzero (x : Pion.Double) (h : absBits x = 0#u64) : scaledMagnitude (absBits x).val = 0 := by
    rw [h]; rfl
  have hz : ((absBits a == 0#u64) && (absBits b == 0#u64)) = true ↔
      absBits a = 0#u64 ∧ absBits b = 0#u64 := by simp only [Bool.and_eq_true, beq_iff_eq]
  by_cases h : absBits a = 0#u64 ∧ absBits b = 0#u64
  · rw [ite_eq_left (hz.mpr h)]
    unfold realScale
    rw [hzero a h.1, hzero b h.2]
    simp [signCmp]
  · rw [ite_eq_right (mt hz.mp h)]
    have hsum : 0 < (scaledMagnitude (absBits a).val : Int) + (scaledMagnitude (absBits b).val : Int) := by
      rcases not_and_or.mp h with ha | hb
      · have := magnitude_pos (absBits a) ha
        omega
      · have := magnitude_pos (absBits b) hb
        omega
    by_cases ha : a.bits = absBits a
    · by_cases hb : b.bits = absBits b
      · simp only [hpos a ha, hpos b hb, Bool.false_eq_true, ite_false, cmp_u64, bind_ok]
        rw [realScale, ite_eq_left ha, realScale, ite_eq_left hb]
        apply congrArg ok
        rw [← sign_nat_int (scaledMagnitude (absBits a).val) (scaledMagnitude (absBits b).val)]
        exact sign_congr scaled_strictMono.lt_iff_lt.symm scaled_strictMono.lt_iff_lt.symm
      · simp only [hpos a ha, hsign b hb, Bool.false_eq_true, ite_false, ite_true]
        rw [realScale, ite_eq_left ha, realScale, ite_eq_right hb, signCmp]
        rw [ite_eq_right (by omega), ite_eq_left (by omega)]
    · by_cases hb : b.bits = absBits b
      · simp only [hsign a ha, hpos b hb, Bool.false_eq_true, ite_false, ite_true]
        rw [realScale, ite_eq_right ha, realScale, ite_eq_left hb, signCmp]
        rw [ite_eq_left (by omega)]
      · simp only [hsign a ha, hsign b hb, ite_true, cmp_u64, bind_ok]
        simp only [realScale, ha, hb, ite_false]
        rw [← sign_swap _ _ (fun h => not_lt_of_ge h.le)]
        apply congrArg ok
        apply sign_congr <;> rw [neg_lt_neg_iff, Int.ofNat_lt, scaled_strictMono.lt_iff_lt]

private theorem sign_cons (a b : Int) (xs ys : List Int) :
    signCmp (a :: xs) (b :: ys) = if a = b then signCmp xs ys else signCmp a b := by
  by_cases h : a = b
  · subst b
    simp [signCmp]
  · have h' : b ≠ a := Ne.symm h
    simp only [signCmp, List.cons_lt_cons_iff, h, h', false_and, or_false, ite_false]

private def byteKey (bytes : List U8) : List Int := bytes.map fun b => (b.val : Int)

private theorem byte_get (data : Pion.ImmBytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val.toNat < data.val.length) :
    data.get i = ok data.val[i.val.toNat] := by
  unfold Pion.ImmBytes.get Pion.listGet
  have hp : Pion.inBounds i data.val.length := by unfold Pion.inBounds; omega
  rw [dite_eq_left hp]
  rfl

private theorem sign_min_drop (a b : List Int) :
    signCmp (a.drop (min a.length b.length)) (b.drop (min a.length b.length)) = signCmp a.length b.length := by
  rcases lt_trichotomy a.length b.length with h | h | h
  · have hnil : a.drop a.length = [] := List.drop_eq_nil_of_le (Nat.le_refl _)
    have hne : b.drop a.length ≠ [] := by rw [ne_eq, List.drop_eq_nil_iff]; omega
    rw [Nat.min_eq_left h.le, hnil]
    cases hb : b.drop a.length with
    | nil => contradiction
    | cons _ _ => simp [signCmp, h]
  · rw [Nat.min_eq_left h.le, List.drop_eq_nil_of_le (Nat.le_refl _), List.drop_eq_nil_of_le h.symm.le]
    simp [signCmp, h]
  · have hnil : b.drop b.length = [] := List.drop_eq_nil_of_le (Nat.le_refl _)
    have hne : a.drop b.length ≠ [] := by rw [ne_eq, List.drop_eq_nil_iff]; omega
    rw [Nat.min_eq_right h.le, hnil]
    cases ha : a.drop b.length with
    | nil => contradiction
    | cons _ _ => simp [signCmp, h, not_lt_of_ge h.le]

private theorem binary_loop (a b : Pion.ImmBytes) (stop : I32)
    (hs : stop.val = min a.val.length b.val.length) :
    Spec (bytes_compare_loop0 stop a b false 0#i32)
      (fun r => match r with
        | .inl c => c = signCmp (byteKey a.val) (byteKey b.val)
        | .inr _ => signCmp a.val.length b.val.length = signCmp (byteKey a.val) (byteKey b.val)) := by
  let lex (i : Nat) := signCmp (byteKey (a.val.drop i)) (byteKey (b.val.drop i))
  let inv (i : I32) := 0 ≤ i.val ∧ i.val ≤ stop.val ∧ lex i.val.toNat = lex 0
  unfold bytes_compare_loop0
  refine spec_loop _ inv (fun i => (stop.val - i.val).toNat) _ ?_ _ ?_
  · intro i ⟨hi0, hi1, hlex⟩
    unfold bytes_compare_loop0.body
    by_cases hlt : i < stop
    · rw [ite_eq_left hlt]
      change i.val < stop.val at hlt
      have hsa := Nat.min_le_left a.val.length b.val.length
      have hsb := Nat.min_le_right a.val.length b.val.length
      have ha : i.val.toNat < a.val.length := by omega
      have hb : i.val.toNat < b.val.length := by omega
      let x := a.val[i.val.toNat]
      let y := b.val[i.val.toNat]
      rw [byte_get a i hi0 ha, bind_ok, byte_get b i hi0 hb, bind_ok]
      simp only [Bool.false_eq_true, ite_false, cmp_i32, bind_ok, byte_value, Bool.false_and]
      change Spec (if signCmp (x.val : Int) (y.val : Int) ≠ 0#i32 then _ else _) _
      have hhead : lex i.val.toNat =
          if (x.val : Int) = (y.val : Int) then lex (i.val.toNat + 1) else signCmp (x.val : Int) (y.val : Int) := by
        unfold lex
        conv_lhs => rw [List.drop_eq_getElem_cons ha, List.drop_eq_getElem_cons hb]
        exact sign_cons _ _ _ _
      by_cases he : (x.val : Int) = (y.val : Int)
      · have hzero : signCmp (x.val : Int) (y.val : Int) = 0#i32 := by simp [signCmp, he]
        rw [hzero, ite_eq_right (not_not_intro rfl)]
        have hone : (1#i32 : I32).val = 1 := rfl
        have hstop : stop.val ≤ 2147483647 := by scalar_tac
        have hadd := add_i32 i 1#i32 (by omega) (by omega)
        have hnext : (Pion.I32.add i 1#i32).val.toNat = i.val.toNat + 1 := by omega
        refine ⟨_, rfl, ⟨by omega, by omega, ?_⟩, ?_⟩
        · change lex (Pion.I32.add i 1#i32).val.toNat = lex 0
          rw [ite_eq_left he] at hhead
          rw [hnext, ← hhead, hlex]
        · change (stop.val - (Pion.I32.add i 1#i32).val).toNat < (stop.val - i.val).toNat
          omega
      · have hn : signCmp (x.val : Int) (y.val : Int) ≠ 0#i32 := by
          rcases lt_or_gt_of_ne he with h | h
          · simp [signCmp, h]
          · simp [signCmp, h, not_lt_of_ge h.le]
        rw [ite_eq_left hn]
        refine ⟨_, rfl, ?_⟩
        rw [ite_eq_right he] at hhead
        exact hhead.symm.trans hlex
    · rw [ite_eq_right hlt]
      change ¬ i.val < stop.val at hlt
      have he : i.val.toNat = min a.val.length b.val.length := by omega
      have htail : lex i.val.toNat = signCmp a.val.length b.val.length := by
        rw [he]
        simpa only [lex, byteKey, List.length_map, List.map_drop] using sign_min_drop (byteKey a.val) (byteKey b.val)
      exact ⟨_, rfl, htail.symm.trans hlex⟩
  · exact ⟨by decide, by change 0 ≤ stop.val; omega, rfl⟩

private theorem imm_length (data : Pion.ImmBytes) (hsize : data.val.length ≤ 2147483647) :
    Spec data.length (fun n => n.val = data.val.length) := by
  unfold Pion.ImmBytes.length Pion.lengthOf
  rw [dite_eq_left hsize]
  exact ⟨_, rfl, by simp⟩

private theorem compare_binary (a b : Pion.ImmBytes)
    (ha : a.val.length ≤ 2147483647) (hb : b.val.length ≤ 2147483647) :
    (do let la ← a.length; let lb ← b.length; bytes_compare a la b lb false) =
      ok (signCmp (byteKey a.val) (byteKey b.val)) := by
  obtain ⟨la, hla, hla'⟩ := imm_length a ha
  obtain ⟨lb, hlb, hlb'⟩ := imm_length b hb
  rw [hla, bind_ok, hlb, bind_ok]
  unfold bytes_compare
  let common := if la < lb then la else lb
  have hc : common.val = min a.val.length b.val.length := by
    unfold common
    split
    · rename_i h
      change la.val < lb.val at h
      rw [Nat.min_eq_left (by omega), hla']
    · rename_i h
      change ¬ la.val < lb.val at h
      rw [Nat.min_eq_right (by omega), hlb']
  obtain ⟨r, hr, hpost⟩ := binary_loop a b common hc
  dsimp only
  rw [hr, bind_ok]
  cases r with
  | inl c => exact congrArg ok hpost
  | inr _ =>
    rw [cmp_i32, bind_ok, hla', hlb']
    apply congrArg ok
    rw [← sign_nat_int]
    exact hpost

private theorem binary_text (a b : Pion.ImmBytes) (encoding : TextEnc)
    (ha : a.val.length ≤ 2147483647) (hb : b.val.length ≤ 2147483647) :
    compare_text a b encoding .Binary = ok (signCmp (byteKey a.val) (byteKey b.val)) := by
  have h := compare_binary a b ha hb
  cases encoding <;> simpa only [compare_text, bind_tc_eq, Std.bind_pure] using h

def FitsPion (x : DiskVal) : Prop :=
  match x with
  | .Text b | .Blob b => b.val.length ≤ 2147483647
  | _ => True

private def binaryKey (x : DiskVal) : List Int :=
  match x with
  | .Null => [0]
  | .Integer i => [1, intScale i]
  | .Real r => if r.is_nan then [0] else [1, realScale r]
  | .Text b => 2 :: byteKey b.val
  | .Blob b => 3 :: byteKey b.val

private theorem sign_single (x y : Int) : signCmp [x] [y] = signCmp x y := by
  rw [sign_cons]
  split
  · rename_i h
    subst y
    simp [signCmp]
  · rfl

private theorem sign_nil : signCmp ([] : List Int) [] = 0#i32 := by simp [signCmp]

local macro "reduce_classes" : tactic => `(tactic|
  (simp (config := {decide := true, failIfUnchanged := false}) only
      [sign_single, sign_cons, sign_nil, ↓reduceIte, compare_int, bind_ok] <;>
   simp (config := {decide := true, failIfUnchanged := false}) only [signCmp, ↓reduceIte]))

private theorem compare_binary_key (x y : DiskVal) (e : TextEnc) (hx : FitsPion x) (hy : FitsPion y) :
    compare_values x y e .Binary = ok (signCmp (binaryKey x) (binaryKey y)) := by
  cases x <;> cases y <;> simp only [compare_values, storage_class, bind_ok, binaryKey]
  all_goals try (solve | reduce_classes)
  case Null.Real r => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Integer.Integer a b =>
    simp (config := {decide := true}) only [ite_false, cmp_i64, bind_ok, sign_int_scaled]
    rw [sign_cons, ite_eq_left rfl, sign_single]
  case Integer.Real a r =>
    by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte]
    · reduce_classes
    · have hn : r.is_nan = false := Bool.eq_false_iff.mpr h
      simp (config := {decide := true}) only [ite_false, cmp_mixed_number _ _ hn, bind_ok]
      rw [sign_cons, ite_eq_left rfl, sign_single]
  case Real.Null r => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Real.Integer r a =>
    by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte]
    · reduce_classes
    · have hn : r.is_nan = false := Bool.eq_false_iff.mpr h
      simp (config := {decide := true}) only [ite_false, cmp_mixed_number _ _ hn, bind_ok]
      rw [sign_cons, ite_eq_left rfl, sign_single, sign_swap (intScale a) (realScale r) (fun h => not_lt_of_ge h.le)]
  case Real.Real a b =>
    by_cases ha : a.is_nan = true <;> by_cases hb : b.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [ha, hb, ↓reduceIte]
    all_goals try (solve | reduce_classes)
    simp (config := {decide := true}) only [ite_false, cmp_two_reals, bind_ok]
    rw [sign_cons, ite_eq_left rfl, sign_single]
  case Real.Text r b => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Real.Blob r b => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Text.Real a r => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Text.Text a b =>
    simp (config := {decide := true}) only [ite_false, binary_text a b e hx hy, bind_ok]
    rw [sign_cons, ite_eq_left rfl]
  case Blob.Real a r => by_cases h : r.is_nan = true <;> simp (config := {failIfUnchanged := false}) only [h, ↓reduceIte] <;> reduce_classes
  case Blob.Blob a b =>
    simp (config := {decide := true}) only [ite_false]
    rw [sign_cons, ite_eq_left rfl]
    simpa only [bind_tc_eq, Std.bind_pure] using compare_binary a b hx hy

private theorem sign_lt [LT α] [DecidableRel (α := α) (· < ·)] (a b : α) : (signCmp a b).val < 0 ↔ a < b := by
  by_cases h : a < b
  · simp only [signCmp, h, ite_true]
    decide
  · by_cases hh : b < a <;> simp only [signCmp, h, hh, ite_true, ite_false] <;> decide

private theorem sign_zero [LT α] [DecidableRel (α := α) (· < ·)] (a b : α)
    (trich : a < b ∨ a = b ∨ b < a) (irrefl : ∀ x : α, ¬ x < x) (asymm : b < a → ¬ a < b) :
    signCmp a b = 0#i32 ↔ a = b := by
  rcases trich with h | rfl | h
  · have hne : a ≠ b := by intro he; subst b; exact irrefl a h
    simp [signCmp, h, hne]
  · simp [signCmp, irrefl]
  · have hne : a ≠ b := by intro he; subst b; exact irrefl a h
    simp [signCmp, h, hne, asymm h]

private theorem key_eq (a b : List Int) : signCmp a b = 0#i32 ↔ a = b :=
  sign_zero _ _ (lt_trichotomy a b) lt_irrefl (fun h => not_lt_of_ge h.le)

/-- Binary compares storage classes, exact numeric values, and lexicographic byte sequences. -/
theorem compare_values_binary_reflexive (x : DiskVal) (e : TextEnc) (hx : FitsPion x) :
    compare_values x x e .Binary = ok 0#i32 := by
  rw [compare_binary_key _ _ e hx hx, (key_eq _ _).mpr rfl]

theorem compare_values_binary_swap (x y : DiskVal) (e : TextEnc) (hx : FitsPion x) (hy : FitsPion y) :
    compare_values x y e .Binary = (do let c ← compare_values y x e .Binary; ok (Pion.I32.neg c)) := by
  rw [compare_binary_key _ _ e hx hy, compare_binary_key _ _ e hy hx, bind_ok]
  exact congrArg ok (sign_swap _ _ (fun h => not_lt_of_ge h.le))

theorem compare_values_binary_lt_trans (x y z : DiskVal) (e : TextEnc)
    (hx : FitsPion x) (hy : FitsPion y) (hz : FitsPion z) (a b : I32)
    (hxy : compare_values x y e .Binary = ok a) (hyz : compare_values y z e .Binary = ok b)
    (ha : a.val < 0) (hb : b.val < 0) : ∃ c : I32, compare_values x z e .Binary = ok c ∧ c.val < 0 := by
  rw [compare_binary_key _ _ e hx hy, Result.ok.injEq] at hxy
  rw [compare_binary_key _ _ e hy hz, Result.ok.injEq] at hyz
  subst a b
  rw [sign_lt] at ha hb
  exact ⟨_, compare_binary_key _ _ e hx hz, (sign_lt _ _).mpr (lt_trans ha hb)⟩

theorem compare_values_binary_eq_trans (x y z : DiskVal) (e : TextEnc)
    (hx : FitsPion x) (hy : FitsPion y) (hz : FitsPion z)
    (hxy : compare_values x y e .Binary = ok 0#i32) (hyz : compare_values y z e .Binary = ok 0#i32) :
    compare_values x z e .Binary = ok 0#i32 := by
  rw [compare_binary_key _ _ e hx hy, Result.ok.injEq, key_eq] at hxy
  rw [compare_binary_key _ _ e hy hz, Result.ok.injEq, key_eq] at hyz
  rw [compare_binary_key _ _ e hx hz, (key_eq _ _).mpr (hxy.trans hyz)]

/-- Mixed comparison uses a common exact scale for numbers and orders every integer above NaN. -/
theorem compare_int_double_matches_scale (integer : I64) (real : Pion.Double) :
    compare_int_double integer real =
      if real.is_nan then ok 1#i32 else ok (signCmp (intScale integer) (realScale real)) := by
  by_cases h : real.is_nan = true
  · simp only [compare_int_double, h, ite_true]
  · rw [ite_eq_right h]
    exact cmp_mixed_number integer real (Bool.eq_false_iff.mpr h)

/-- Integer and binary64 comparison does not round the integer to binary64. -/
theorem compare_int_double_two_pow_53 :
    compare_int_double 9007199254740993#i64 (Pion.Double.from_bits 4845873199050653696#i64) = ok 1#i32 := by
  have hn : (Pion.Double.from_bits 4845873199050653696#i64).is_nan = false := by decide
  rw [cmp_mixed_number _ _ hn]
  have hc : realScale (Pion.Double.from_bits 4845873199050653696#i64) < intScale 9007199254740993#i64 := by
    decide
  simp only [signCmp, not_lt_of_ge hc.le, hc, ite_false, ite_true]

/-- The real 2^53 is strictly less than its integer successor in the extracted comparator. -/
theorem compare_values_binary_two_pow_53 (encoding : TextEnc) :
    compare_values (.Real (Pion.Double.from_bits 4845873199050653696#i64))
      (.Integer 9007199254740993#i64) encoding .Binary = ok (-1)#i32 := by
  let r := Pion.Double.from_bits 4845873199050653696#i64
  have hn : r.is_nan = false := by decide
  have h : realScale r < intScale 9007199254740993#i64 := by decide
  change compare_values (.Real r) (.Integer 9007199254740993#i64) encoding .Binary = _
  rw [compare_binary_key (.Real r) (.Integer 9007199254740993#i64) encoding trivial trivial]
  simp only [binaryKey, hn, Bool.false_eq_true, ite_false]
  rw [sign_cons, ite_eq_left rfl, sign_single, signCmp, ite_eq_left h]

end SqliteProofs
