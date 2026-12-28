import Models.Quic
import PionLean.Lemmas

open Aeneas Aeneas.Std Result ControlFlow «WP»
open quic

namespace QuicProofs

/-- A total-correctness specification: the computation returns `ok x` and `p x` holds. -/
def Spec (r : Result α) (p : α → Prop) : Prop := ∃ x, r = ok x ∧ p x

theorem spec_ok {x : α} {p : α → Prop} (h : p x) : Spec (ok x) p := ⟨x, rfl, h⟩

theorem spec_bind {r : Result α} {f : α → Result β} {p : α → Prop} {q : β → Prop}
    (hr : Spec r p) (hf : ∀ a, p a → Spec (f a) q) : Spec (Aeneas.Std.bind r f) q := by
  obtain ⟨a, rfl, ha⟩ := hr
  simpa only [bind_ok] using hf a ha

theorem Spec.weaken {r : Result α} {p q : α → Prop} (h : Spec r p) (imp : ∀ x, p x → q x) :
    Spec r q := by
  obtain ⟨x, hx, px⟩ := h
  exact ⟨x, hx, imp x px⟩

/-- A loop whose body preserves `inv` and decreases `fuel` terminates normally in `post`. -/
theorem spec_loop (body : α → Result (ControlFlow α β)) (inv : α → Prop)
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

theorem bind_eq_ok {r : Result α} {f : α → Result β} {y : β}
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

theorem no_success_fail (e : Error) (h : (fail e : Result α) = ok x) : False := by
  have spec : (fail e : Result α) ⦃ fun _ => True ⦄ := by rw [h]; simp [WP.spec_ok]
  rw [Result.fail_eq_vis, WP.spec_vis] at spec
  exact spec

/-- A total specification determines the value of any successful run. -/
theorem Spec.unique {r : Result α} {p : α → Prop} {y : α} (hs : Spec r p) (h : r = ok y) : p y := by
  obtain ⟨x, hx, px⟩ := hs
  rw [h] at hx
  simp only [ok.injEq] at hx
  subst hx
  exact px

theorem i32_max (i : I32) : i.val ≤ 2147483647 := by
  have hi := BitVec.toInt_lt (x := i.bv)
  change i.val < 2147483648 at hi
  omega

theorem succ_i32 (i : I32) (lo : 0 ≤ i.val) (hi : i.val < 2147483647) :
    (Pion.I32.add i 1#i32).val = i.val + 1 := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + 1).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_add (i j : I32) (lo : -2147483648 ≤ i.val + j.val) (hi : i.val + j.val ≤ 2147483647) :
    (Pion.I32.add i j).val = i.val + j.val := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_sub (i j : I32) (lo : -2147483648 ≤ i.val - j.val) (hi : i.val - j.val ≤ 2147483647) :
    (Pion.I32.sub i j).val = i.val - j.val := by
  rw [Pion.I32.sub, I32.wrapping_sub_val_eq]
  change (i.val - j.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i32_min (i : I32) : -2147483648 ≤ i.val := by
  have lo := BitVec.le_toInt (x := i.bv)
  change -2147483648 ≤ i.val at lo
  omega

/-- A 32-bit value whose bit pattern is below `2^31` is that non-negative integer. -/
theorem i32_val_of_small (x : I32) (h : x.bv.toNat < 2147483648) : x.val = x.bv.toNat := by
  change x.bv.toInt = _
  exact BitVec.toInt_eq_toNat_of_lt (by change 2 * x.bv.toNat < 4294967296; omega)

theorem i32_toNat_of_nonneg (x : I32) (h : 0 ≤ x.val) : (x.bv.toNat : Int) = x.val := by
  have c := BitVec.toInt_eq_toNat_cond x.bv
  change x.val = _ at c
  have lt := x.bv.isLt
  simp only [Nat.reducePow] at c lt
  split at c <;> omega

/-- Masking with a small non-negative constant yields a value in `[0, m]`. -/
theorem i32_band_small (x m : I32) (hm : m.bv.toNat < 2147483648) :
    0 ≤ (Pion.I32.band x m).val ∧ (Pion.I32.band x m).val ≤ m.bv.toNat := by
  have hle : (x.bv &&& m.bv).toNat ≤ m.bv.toNat := by
    rw [BitVec.toNat_and]; exact Nat.and_le_right
  have hv := i32_val_of_small (Pion.I32.band x m) (by change (x.bv &&& m.bv).toNat < _; omega)
  change (Pion.I32.band x m).val = (x.bv &&& m.bv).toNat at hv
  omega

theorem byte_val (b : U8) : (Pion.U8.to_int b).val = b.val ∧ b.val < 256 := by
  have h : b.bv.toNat < 256 := b.bv.isLt
  have hn : (Pion.U8.to_int b).bv.toNat = b.bv.toNat := by
    show (b.bv.setWidth 32).toNat = b.bv.toNat
    rw [BitVec.toNat_setWidth]
    exact Nat.mod_eq_of_lt (by simp only [Nat.reducePow]; omega)
  exact ⟨by rw [i32_val_of_small _ (by omega), hn]; rfl, h⟩

theorem Spec.of_wp {r : Result α} {p : α → Prop} (h : WP.spec r p) : Spec r p := by
  cases r with
  | ret a => exact ⟨a, rfl, (WP.spec_ok a).mp h⟩
  | vis e k => exact ((WP.spec_vis e k).mp h).elim
  | div => exact (WP.spec_div.mp h).elim

/-- The remainder of a non-negative `Int` by a positive one never fails. -/
theorem i32_rem (x y : I32) (hx : 0 ≤ x.val) (hy : 0 < y.val) :
    Spec (Pion.I32.rem x y) (fun z => z.val = x.val % y.val) :=
  (Spec.of_wp (Pion.I32.rem_spec (x := x) (y := y) (by omega) (by omega))).weaken
    (fun z hz => by rw [hz, Int.tmod_eq_emod_of_nonneg hx])

/-- The big-endian 16-bit value at offset `p`. -/
def Word (l : List U8) (p v : Nat) : Prop :=
  ∃ a b, l[p]? = some a ∧ l[p + 1]? = some b ∧ v = a.val * 256 + b.val

theorem word_unique {l : List U8} {p v w : Nat} (hv : Word l p v) (hw : Word l p w) : v = w := by
  obtain ⟨a, b, ha, hb, rfl⟩ := hv
  obtain ⟨c, d, hc, hd, rfl⟩ := hw
  rw [ha] at hc
  rw [hb] at hd
  cases hc
  cases hd
  rfl

theorem bytes_length_spec (b : Pion.Bytes) (h : b.val.length ≤ 2147483647) :
    Spec b.length (fun n => n.val = b.val.length) := by
  unfold Pion.Bytes.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

theorem bytes_get_spec (b : Pion.Bytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.get i) (fun x => b.val[i.val.toNat]? = some x) := by
  unfold Pion.Bytes.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

theorem bytes_set_spec (b : Pion.Bytes) (i : I32) (x : U8) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.set i x) (fun b' => b'.val = b.val.set i.val.toNat x) := by
  unfold Pion.Bytes.set Pion.listSet
  rw [ite_eq_left ⟨lo, by simpa using hi⟩]
  simp only [bind_ok]
  exact spec_ok rfl

theorem band_mask (x : U64) (m : U64) (k : Nat) (hm : m.val = 2 ^ k - 1) :
    (Pion.U64.band x m).val = x.val % 2 ^ k := by
  change (x.bv &&& m.bv).toNat = _
  rw [BitVec.toNat_and]
  simp only [UScalar.bv_toNat]
  rw [hm, Nat.and_two_pow_sub_one_eq_mod]

theorem u64_lt (x : U64) : x.val < 18446744073709551616 := x.bv.isLt

theorem u64_sub (x y : U64) (h : y.val ≤ x.val) : (Pion.U64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toNat = _
  rw [BitVec.toNat_sub_of_le (show y.bv ≤ x.bv from h)]
  rfl

theorem u64_add (x y : U64) (h : x.val + y.val < 18446744073709551616) :
    (Pion.U64.add x y).val = x.val + y.val := by
  change (x.bv + y.bv).toNat = _
  rw [BitVec.toNat_add]
  change (x.val + y.val) % 18446744073709551616 = _
  exact Nat.mod_eq_of_lt h

theorem i64_bounds (x : I64) : -9223372036854775808 ≤ x.val ∧ x.val ≤ 9223372036854775807 := by
  have hi := x.hBounds
  change -(2 ^ (64 - 1) : Int) ≤ x.val ∧ x.val < 2 ^ (64 - 1) at hi
  norm_num at hi
  omega

theorem i64_add (x y : I64) (lo : -9223372036854775808 ≤ x.val + y.val)
    (hi : x.val + y.val ≤ 9223372036854775807) : (Pion.I64.add x y).val = x.val + y.val := by
  change (x.bv + y.bv).toInt = x.bv.toInt + y.bv.toInt
  rw [BitVec.toInt_add]
  change (x.val + y.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i64_sub (x y : I64) (lo : -9223372036854775808 ≤ x.val - y.val)
    (hi : x.val - y.val ≤ 9223372036854775807) : (Pion.I64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toInt = x.bv.toInt - y.bv.toInt
  rw [BitVec.toInt_sub]
  change (x.val - y.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

theorem i64_mul (x y : I64) (lo : -9223372036854775808 ≤ x.val * y.val)
    (hi : x.val * y.val ≤ 9223372036854775807) : (Pion.I64.mul x y).val = x.val * y.val := by
  change (x.bv * y.bv).toInt = x.bv.toInt * y.bv.toInt
  rw [BitVec.toInt_mul]
  change (x.val * y.val).bmod 18446744073709551616 = _
  apply Int.bmod_eq_of_le <;> omega

/-- Division of a non-negative `Int64` by a positive literal never fails and floors. -/
theorem i64_div (x y : I64) (hx : 0 ≤ x.val) (hy : 0 < y.val) :
    Spec (Pion.I64.div x y) (fun z => z.val = x.val / y.val) := by
  obtain ⟨z, hz, hv, -⟩ := IScalar.div_bv_spec (x := x) (y := y) (by omega) (by
    intro h; omega)
  refine ⟨z, hz, ?_⟩
  show z.val = x.val / y.val
  rw [hv, Int.tdiv_eq_ediv_of_nonneg hx]


theorem ite_max_val (a b : I64) : (if a > b then a else b).val = max a.val b.val := by
  split
  · rename_i h; change b.val < a.val at h; omega
  · rename_i h; change ¬ b.val < a.val at h; omega

theorem ite_min_val (a b : I64) : (if a < b then a else b).val = min a.val b.val := by
  split
  · rename_i h; change a.val < b.val at h; omega
  · rename_i h; change ¬ a.val < b.val at h; omega

theorem max_i64_spec (a b : I64) : Spec (max_i64 a b) (fun r => r.val = max a.val b.val) :=
  ⟨_, rfl, ite_max_val a b⟩

theorem min_i64_spec (a b : I64) : Spec (min_i64 a b) (fun r => r.val = min a.val b.val) :=
  ⟨_, rfl, ite_min_val a b⟩

theorem min_u64_spec (a b : U64) : Spec (min_u64 a b) (fun r => r.val = min a.val b.val) := by
  refine ⟨_, rfl, ?_⟩
  split
  · rename_i h; change a.val < b.val at h; omega
  · rename_i h; change ¬ a.val < b.val at h; omega

@[simp] theorem time_max_val : recovery_time_max.val = 4611686018427 := by rfl
@[simp] theorem granularity_val : recovery_granularity_us.val = 1000 := by rfl
@[simp] theorem initial_rtt_val : initial_rtt_us.val = 333000 := by rfl

end QuicProofs
