import Models.Wireguard

open Aeneas Aeneas.Std Result ControlFlow
open wireguard

namespace WireguardNoiseProofs

private theorem bind_ok_result {α β : Type} (x : α) (f : α → Result β) :
    (do let y ← (ok x : Result α); f y) = f x := by simp

theorem replay_cap (w : ReplayWindow) (c : U64) (h : 18446744073709543423#u64 ≤ c) :
    w.can_accept c = ok false := by
  change 18446744073709543423 ≤ c.val at h
  simp [ReplayWindow.can_accept, reject_after_messages, h]

theorem replay_age (w : ReplayWindow) (c : U64)
    (h : 8128 < w.high.val - c.val) : w.can_accept c = ok false := by
  have hh : ¬ w.high.val < c.val := by omega
  have hd : ¬ (Pion.U64.sub w.high c).val ≤ 8128 := by
    change ¬ (w.high.bv - c.bv).toNat ≤ 8128
    rw [BitVec.toNat_sub_of_le (show c.bv ≤ w.high.bv from Nat.le_of_not_gt hh)]
    change ¬ w.high.val - c.val ≤ 8128
    omega
  by_cases cap : 18446744073709543423 ≤ c.val
  · exact replay_cap w c cap
  · have diff : ¬ Pion.U64.sub w.high c ≤ 8128#u64 := hd
    simp only [ReplayWindow.can_accept, reject_after_messages, bind_ok_result]
    rw [ite_eq_right (show ¬ 18446744073709543423#u64 ≤ c from cap)]
    rw [ite_eq_right (show ¬ w.high < c from hh), ite_eq_right diff]

theorem fresh_can_accept (w : ReplayWindow) (c : U64)
    (fresh : w.high < c) (bound : c < 18446744073709543423#u64) :
    w.can_accept c = ok true := by
  change c.val < 18446744073709543423 at bound
  simp [ReplayWindow.can_accept, reject_after_messages, Nat.not_le.mpr bound, fresh]

theorem replay_rejected (w : ReplayWindow) (c : U64) (h : w.can_accept c = ok false) :
    w.accept c = ok (false, w) := by
  simp [ReplayWindow.accept, h]

private theorem newer_spec (a b : Tai64n) :
    a.newer_than b = ok true ↔ b.seconds < a.seconds ∨
      (a.seconds = b.seconds ∧ b.nanos < a.nanos) := by
  simp [Tai64n.newer_than, Bool.or_eq_true, Bool.and_eq_true]

theorem tai64n_irreflexive (a : Tai64n) : a.newer_than a = ok false := by
  simp [Tai64n.newer_than]

theorem tai64n_asymmetric (a b : Tai64n) (h : a.newer_than b = ok true) :
    b.newer_than a = ok false := by
  rcases (newer_spec a b).mp h with h | ⟨he, hn⟩
  · simp [Tai64n.newer_than, not_lt_of_ge h.le, ne_of_lt h]
  · simp [Tai64n.newer_than, he, not_lt_of_ge hn.le]

theorem tai64n_transitive (a b c : Tai64n)
    (ab : a.newer_than b = ok true) (bc : b.newer_than c = ok true) :
    a.newer_than c = ok true := by
  apply (newer_spec a c).mpr
  rcases (newer_spec a b).mp ab with h | ⟨he, hn⟩ <;>
    rcases (newer_spec b c).mp bc with k | ⟨ke, kn⟩
  · exact Or.inl (lt_trans k h)
  · exact Or.inl (ke ▸ h)
  · exact Or.inl (he.symm ▸ k)
  · exact Or.inr ⟨he.trans ke, lt_trans kn hn⟩

private theorem wp_ok {α : Type} (r : Result α) (p : α → Prop) :
    r ⦃ p ⦄ ↔ ∃ x, r = ok x ∧ p x := by
  cases r with
  | ret x => simp [WP.spec_ok]
  | vis e k => simp [WP.spec_vis]
  | div => simp [WP.spec_div]

private theorem shr_block (c : U64) :
    ∃ b, Pion.U64.shr c 6#u64 = ok b ∧ b.val = c.val / 64 := by
  rw [Pion.U64.shr_if]
  rw [ite_eq_left (show (6#u64 : U64).val < 64 by decide)]
  refine ⟨_, rfl, ?_⟩
  change (c.bv >>> 6).toNat = c.bv.toNat / 64
  rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]

private theorem band127 (b : U64) : (Pion.U64.band b 127#u64).val = b.val % 128 := by
  change (b.bv &&& 127#64).toNat = b.bv.toNat % 128
  rw [BitVec.toNat_and]
  exact Nat.and_two_pow_sub_one_eq_mod b.bv.toNat 7

private theorem band63 (b : U64) : (Pion.U64.band b 63#u64).val = b.val % 64 := by
  change (b.bv &&& 63#64).toNat = b.bv.toNat % 64
  rw [BitVec.toNat_and]
  exact Nat.and_two_pow_sub_one_eq_mod b.bv.toNat 6

private theorem small_to_int (x : U64) (small : x.val < 2147483648) :
    (Pion.U64.to_int x).val = x.val := by
  rw [Pion.U64.to_int, UScalar.hcast_val_eq]
  change (x.val : Int).bmod 4294967296 = x.val
  apply Int.bmod_eq_of_le <;> omega

private theorem slot_index (b : U64) :
    ∃ i, replay_slot b = ok i ∧ i.val = (b.val % 128 : Nat) := by
  refine ⟨_, rfl, ?_⟩
  change (Pion.U64.to_int (Pion.U64.band b 127#u64)).val = _
  rw [small_to_int, band127]
  rw [band127]
  omega

private theorem bit_mask (c : U64) :
    ∃ bit, replay_bit c = ok bit ∧
      ∀ i, bit.bv.getLsbD i = decide (i = c.val % 64) := by
  have h := band63 c
  have br : (Pion.U64.band c 63#u64).val < 64 := by omega
  refine ⟨⟨1#64 <<< (Pion.U64.band c 63#u64).val⟩, ?_, ?_⟩
  · simp only [replay_bit, Pion.U64.shl_if, ite_eq_left br, bind_ok_result]
    rfl
  · intro i
    change (1#64 <<< (Pion.U64.band c 63#u64).val).getLsbD i = _
    rw [h]
    by_cases eq : i = c.val % 64
    · subst i
      simp [Nat.mod_lt _ (by decide : 0 < 64)]
    · have outside : ¬ i < 64 ∨ i < c.val % 64 ∨ c.val % 64 < i := by omega
      rcases outside with e | e | e
      · simp [eq, e]
      · simp [eq, e]
      · have nz : i - c.val % 64 ≠ 0 := by omega
        simp [eq, nz]

private theorem block_get (a : Pion.FixedArray U64) (i : I32)
    (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    ∃ x, a.get i = ok x ∧ a.val[i.val.toNat]? = some x :=
  (wp_ok _ _).mp (Pion.FixedArray.get_spec a i lo hi)

private theorem block_set (a : Pion.FixedArray U64) (i : I32) (x : U64)
    (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    a.set i x = ok ⟨a.val.set i.val.toNat x⟩ := by
  obtain ⟨b, eq, h⟩ := (wp_ok _ _).mp (Pion.FixedArray.set_spec a i x lo hi)
  cases b
  change _ = _ at h
  subst_vars
  exact eq

private theorem plus_i32 (i : I32) (lo : 0 ≤ i.val) (hi : i.val < 2147483647) :
    (Pion.I32.add i 1#i32).val = i.val + 1 := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (i.val + 1).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

private theorem crossed_block (prev : U64) (i : I32)
    (hp : prev.val < 288230376151711744) (lo : 0 ≤ i.val) (hi : i.val < 128) :
    (Pion.U64.add (Pion.U64.add prev 1#u64)
      (Pion.I64.to_uint64 (Pion.I32.to_int64 i))).val = prev.val + 1 + i.val.toNat := by
  have cast64 : (Pion.I32.to_int64 i).val = i.val := by
    rw [Pion.I32.to_int64, IScalar.cast_val_eq]
    change i.val.bmod 4294967296 = i.val
    apply Int.bmod_eq_of_le <;> omega
  have castU64 : (Pion.I64.to_uint64 (Pion.I32.to_int64 i)).val = i.val.toNat := by
    rw [Pion.I64.to_uint64, IScalar.hcast_val_eq, cast64]
    change (i.val % 18446744073709551616).toNat = i.val.toNat
    rw [Int.emod_eq_of_lt lo (by omega)]
  simp only [Pion.U64.add, U64.wrapping_add_val_eq, castU64,
    show (1#u64 : U64).val = 1 by decide, show UScalar.size .U64 = 18446744073709551616 from UScalar.size_def .U64]
  rw [Nat.mod_eq_of_lt (by omega : prev.val + 1 < 18446744073709551616)]
  exact Nat.mod_eq_of_lt (by omega)

private theorem clear_blocks (cap i : I32) (prev : U64) (w : ReplayWindow)
    (hp : prev.val < 288230376151711744) (lo : 0 ≤ i.val) (hc : cap.val ≤ 128)
    (size : w.blocks.val.length = 128) :
    ∃ j w', ReplayWindow.accept_loop0 cap prev i w = ok (j, w') ∧
      w'.high = w.high ∧ w'.blocks.val.length = 128 ∧
      ∀ k : Nat, (∀ t : Nat, i.val ≤ (t : Int) → (t : Int) < cap.val →
          (prev.val + 1 + t) % 128 ≠ k) →
        w'.blocks.val[k]? = w.blocks.val[k]? := by
  induction fuel : (cap.val - i.val).toNat using Nat.strong_induction_on generalizing i w with
  | ind count ih =>
    by_cases more : i < cap
    · have moreVal : i.val < cap.val := more
      let crossed := Pion.U64.add (Pion.U64.add prev 1#u64)
        (Pion.I64.to_uint64 (Pion.I32.to_int64 i))
      have crossedVal : crossed.val = prev.val + 1 + i.val.toNat :=
        crossed_block prev i hp lo (by omega)
      obtain ⟨slot, slotEq, slotVal⟩ := slot_index crossed
      have slotNat : slot.val.toNat = (prev.val + 1 + i.val.toNat) % 128 := by
        rw [crossedVal] at slotVal
        omega
      have setEq := block_set w.blocks slot 0#u64 (by omega) (by omega)
      let w1 : ReplayWindow := { w with blocks := ⟨w.blocks.val.set slot.val.toNat 0#u64⟩ }
      have size1 : w1.blocks.val.length = 128 := by simp [w1, size]
      let i1 := Pion.I32.add i 1#i32
      have i1val : i1.val = i.val + 1 := plus_i32 i lo (by omega)
      obtain ⟨j, w', loopEq, highEq, lenEq, keep⟩ :=
        ih (cap.val - i1.val).toNat (by omega) i1 w1 (by omega) size1 rfl
      refine ⟨j, w', ?_, highEq, lenEq, ?_⟩
      · have bodyEq : ReplayWindow.accept_loop0.body cap prev i w = ok (cont (i1, w1)) := by
          have crossedEq : replay_slot (Pion.U64.add (Pion.U64.add prev 1#u64)
              (Pion.I64.to_uint64 (Pion.I32.to_int64 i))) = ok slot := slotEq
          simp only [ReplayWindow.accept_loop0.body, ite_eq_left more, crossedEq, bind_ok_result, setEq]
          rfl
        conv_lhs => unfold ReplayWindow.accept_loop0; rw [loop.eq_1]; dsimp only; rw [bodyEq]
        simpa [ReplayWindow.accept_loop0] using loopEq
      · intro k safe
        rw [keep k (by intro t ht hcap; apply safe t <;> omega)]
        have ne : slot.val.toNat ≠ k := slotNat ▸ safe i.val.toNat (by omega) (by omega)
        exact List.getElem?_set_ne ne
    · refine ⟨i, w, ?_, rfl, size, fun _ _ => rfl⟩
      conv_lhs => unfold ReplayWindow.accept_loop0; rw [loop.eq_1]; unfold ReplayWindow.accept_loop0.body
      simp [more]

private def slotOf (c : U64) : Nat := c.val / 64 % 128

def Marked (w : ReplayWindow) (c : U64) : Prop :=
  ∃ word, w.blocks.val[slotOf c]? = some word ∧ word.bv.getLsbD (c.val % 64) = true

private theorem sub_val (x y : U64) (order : y.val ≤ x.val) :
    (Pion.U64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toNat = x.bv.toNat - y.bv.toNat
  exact BitVec.toNat_sub_of_le order

-- The clearing phase of the extracted accept body, factored out for its specification.
private def advance (w : ReplayWindow) (c block : U64) : Result ReplayWindow := do
  if c > w.high then
    let previous ← Pion.U64.shr w.high 6#u64
    let span := Pion.U64.sub block previous
    let clear := if span ≥ 128#u64 then 128#i32 else Pion.U64.to_int span
    let (_, cleared) ← ReplayWindow.accept_loop0 clear previous 0#i32 w
    ok { cleared with high := c }
  else
    ok w

private theorem advance_spec (w : ReplayWindow) (c block : U64)
    (size : w.blocks.val.length = 128) (blockVal : block.val = c.val / 64) :
    ∃ w', advance w c block = ok w' ∧ w'.high.val = max w.high.val c.val ∧
      w'.blocks.val.length = 128 ∧
      ∀ tracked : U64, tracked.val ≤ w.high.val → w'.high.val - tracked.val ≤ 8128 →
        w'.blocks.val[slotOf tracked]? = w.blocks.val[slotOf tracked]? := by
  by_cases fresh : w.high < c
  · have freshVal : w.high.val < c.val := fresh
    obtain ⟨prev, prevEq, prevVal⟩ := shr_block w.high
    have highFits : w.high.val < 18446744073709551616 := w.high.bv.isLt
    let span := Pion.U64.sub block prev
    have spanVal : span.val = c.val / 64 - w.high.val / 64 := by
      rw [show span.val = block.val - prev.val from sub_val block prev (by omega), blockVal, prevVal]
    let cap := if span ≥ 128#u64 then 128#i32 else Pion.U64.to_int span
    have capVal : cap.val = (min 128 span.val : Nat) := by
      change (if span ≥ 128#u64 then 128#i32 else Pion.U64.to_int span).val = _
      by_cases large : 128 ≤ span.val
      · rw [ite_eq_left (show 128#u64 ≤ span from large), min_eq_left large]
        decide
      · rw [ite_eq_right (show ¬ 128#u64 ≤ span from large),
          min_eq_right (by omega), small_to_int span (by omega)]
    obtain ⟨i, cleared, loopEq, _, lenEq, keep⟩ :=
      clear_blocks cap 0#i32 prev w (by omega) (by decide) (by omega) size
    refine ⟨{ cleared with high := c }, ?_, max_eq_right freshVal.le |>.symm, lenEq, ?_⟩
    · simp only [advance, ite_eq_left fresh, prevEq, bind_ok_result]
      rw [show ReplayWindow.accept_loop0
        (if Pion.U64.sub block prev ≥ 128#u64 then 128#i32 else Pion.U64.to_int (Pion.U64.sub block prev))
        prev 0#i32 w = ok (i, cleared) from loopEq]
      simp
    · intro tracked old live
      change cleared.blocks.val[slotOf tracked]? = _
      apply keep
      intro t _ tcap
      unfold slotOf
      change c.val - tracked.val ≤ 8128 at live
      -- Live counters are at most 127 blocks behind, so the cleared slots
      -- cannot alias their block modulo 128.
      omega
  · have freshVal : ¬ w.high.val < c.val := fresh
    exact ⟨w, by simp [advance, fresh], (max_eq_left (by omega)).symm, size, fun _ _ _ => rfl⟩

private def insert (w : ReplayWindow) (c b : U64) : Result (Bool × ReplayWindow) := do
  let i ← replay_slot b
  let word ← w.blocks.get i
  let mask ← replay_bit c
  let blocks ← w.blocks.set i (Pion.U64.bor word mask)
  ok (true, { w with blocks := blocks })

private theorem accept_factor (w : ReplayWindow) (c : U64) :
    w.accept c = (do
      let accept ← w.can_accept c
      if !accept then ok (false, w) else
        let b ← Pion.U64.shr c 6#u64
        let w' ← advance w c b
        insert w' c b) := rfl

private theorem insert_spec (w : ReplayWindow) (c b : U64) (size : w.blocks.val.length = 128)
    (blockVal : b.val = c.val / 64) :
    ∃ w', insert w c b = ok (true, w') ∧ w'.high = w.high ∧
      w'.blocks.val.length = 128 ∧ Marked w' c ∧
      (∀ tracked, Marked w tracked → Marked w' tracked) := by
  obtain ⟨i, idxEq, idxVal⟩ := slot_index b
  have idxNat : i.val.toNat = slotOf c := by
    unfold slotOf
    rw [blockVal] at idxVal
    omega
  obtain ⟨word, wordEq, entry⟩ := block_get w.blocks i (by omega) (by omega)
  obtain ⟨mask, maskEq, maskBits⟩ := bit_mask c
  let sum := Pion.U64.bor word mask
  let w' : ReplayWindow := { w with blocks := ⟨w.blocks.val.set i.val.toNat sum⟩ }
  have setEq := block_set w.blocks i sum (by omega) (by omega)
  refine ⟨w', ?_, rfl, by simp [w', size], ?_, ?_⟩
  · simp only [insert, idxEq, wordEq, maskEq, bind_ok_result, show
      w.blocks.set i (Pion.U64.bor word mask) = ok ⟨w.blocks.val.set i.val.toNat sum⟩ from setEq]
    rfl
  · refine ⟨sum, ?_, ?_⟩
    · rw [← idxNat]
      exact List.getElem?_set_self (by omega)
    · change (word.bv ||| mask.bv).getLsbD (c.val % 64) = true
      simp [maskBits]
  · intro tracked ⟨v, getV, markV⟩
    by_cases same : i.val.toNat = slotOf tracked
    · have vEq : word = v := by
        rw [same, getV] at entry
        exact (Option.some.inj entry).symm
      refine ⟨sum, ?_, ?_⟩
      · rw [← same]
        exact List.getElem?_set_self (by omega)
      · change (word.bv ||| mask.bv).getLsbD (tracked.val % 64) = true
        simp [vEq, markV]
    · exact ⟨v, (List.getElem?_set_ne same).trans getV, markV⟩

private theorem accept_success_spec (w : ReplayWindow) (c : U64) (size : w.blocks.val.length = 128)
    (allow : w.can_accept c = ok true) :
    ∃ w', w.accept c = ok (true, w') ∧ w'.high.val = max w.high.val c.val ∧
      w'.blocks.val.length = 128 ∧ Marked w' c ∧
      ∀ tracked, tracked.val ≤ w.high.val → w'.high.val - tracked.val ≤ 8128 →
        Marked w tracked → Marked w' tracked := by
  obtain ⟨b, bEq, bVal⟩ := shr_block c
  obtain ⟨advanced, advanceEq, highEq, lenEq, keep⟩ := advance_spec w c b size bVal
  obtain ⟨w', insertEq, high2, len2, own, insertKeep⟩ := insert_spec advanced c b lenEq bVal
  refine ⟨w', ?_, by rw [high2, highEq], len2, own, ?_⟩
  · simp [accept_factor, allow, bEq, advanceEq, insertEq]
  · intro tracked leOld live ⟨word, entry, bit⟩
    rw [high2] at live
    exact insertKeep tracked ⟨word, (keep tracked leOld live).trans entry, bit⟩

/-- Fresh counters within the protocol limit commit and become the high-water mark. -/
theorem fresh_accept (w : ReplayWindow) (c : U64) (size : w.blocks.val.length = 128)
    (fresh : w.high < c) (bound : c < 18446744073709543423#u64) :
    ∃ w', w.accept c = ok (true, w') ∧ w'.high = c := by
  obtain ⟨w', eq, high, _, _, _⟩ := accept_success_spec w c size (fresh_can_accept w c fresh bound)
  have freshVal : w.high.val ≤ c.val := fresh.le
  rw [max_eq_right freshVal] at high
  refine ⟨w', eq, ?_⟩
  have valInjective (a b : U64) (h : a.val = b.val) : a = b := by
    cases a
    cases b
    congr
    exact BitVec.eq_of_toNat_eq h
  exact valInjective w'.high c high

/-- A counter within the receive window with a clear bit is accepted and recorded. -/
theorem unmarked_accept (w : ReplayWindow) (c : U64)
    (size : w.blocks.val.length = 128)
    (bound : c < 18446744073709543423#u64)
    (low : c.val ≤ w.high.val) (age : w.high.val - c.val ≤ 8128)
    (unmarked : ¬ Marked w c) :
    ∃ w', w.accept c = ok (true, w') ∧ w'.high.val = w.high.val ∧ Marked w' c := by
  obtain ⟨b, bEq, bVal⟩ := shr_block c
  obtain ⟨i, idxEq, idxVal⟩ := slot_index b
  have idxNat : i.val.toNat = slotOf c := by
    unfold slotOf
    rw [bVal] at idxVal
    omega
  obtain ⟨word, getEq, entry⟩ := block_get w.blocks i (by omega) (by omega)
  have wordBit : word.bv.getLsbD (c.val % 64) = false := by
    cases h : word.bv.getLsbD (c.val % 64)
    · rfl
    · exact (unmarked ⟨word, idxNat ▸ entry, h⟩).elim
  obtain ⟨mask, maskEq, maskBits⟩ := bit_mask c
  have bits : word.bv &&& mask.bv = (0#64 : BitVec 64) := by
    apply BitVec.eq_of_getLsbD_eq
    intro bit _
    by_cases same : bit = c.val % 64
    · simp [same, wordBit]
    · simp [maskBits, same]
  have bandZero : Pion.U64.band word mask = 0#u64 := by
    change (⟨word.bv &&& mask.bv⟩ : U64) = _
    rw [bits]
    rfl
  have inAge : Pion.U64.sub w.high c ≤ 8128#u64 := by
    change (Pion.U64.sub w.high c).val ≤ 8128
    rw [sub_val _ _ low]
    exact age
  have can : w.can_accept c = ok true := by
    simp only [ReplayWindow.can_accept, reject_after_messages, bind_ok_result,
      ite_eq_right (not_le_of_gt bound), ite_eq_right (show ¬ w.high < c from Nat.not_lt.mpr low),
      ite_eq_left inAge, bEq, idxEq, getEq, maskEq, bandZero, beq_self_eq_true]
  obtain ⟨w', acceptEq, highEq, _, marked, _⟩ := accept_success_spec w c size can
  exact ⟨w', acceptEq, highEq.trans (max_eq_left low), marked⟩

private theorem marked_rejected (w : ReplayWindow) (c : U64) (len : w.blocks.val.length = 128)
    (tracked : c.val ≤ w.high.val)
    (age : w.high.val - c.val ≤ 8128) (marked : Marked w c) :
    w.can_accept c = ok false := by
  by_cases cap : 18446744073709543423 ≤ c.val
  · exact replay_cap w c cap
  · obtain ⟨b, bEq, bVal⟩ := shr_block c
    obtain ⟨i, idxEq, idxVal⟩ := slot_index b
    have idxNat : i.val.toNat = slotOf c := by
      unfold slotOf
      rw [bVal] at idxVal
      omega
    obtain ⟨word, entry, wordBit⟩ := marked
    have atIndex : w.blocks.val[i.val.toNat]? = some word := idxNat ▸ entry
    have size : i.val < w.blocks.val.length := by omega
    obtain ⟨v, getEq, fromGet⟩ := block_get w.blocks i (by omega) size
    have eq : v = word := Option.some.inj (fromGet.symm.trans atIndex)
    subst v
    obtain ⟨mask, maskEq, maskBits⟩ := bit_mask c
    have bandBit : (Pion.U64.band word mask).bv.getLsbD (c.val % 64) = true := by
      change (word.bv &&& mask.bv).getLsbD (c.val % 64) = true
      simp [wordBit, maskBits]
    have notZero : Pion.U64.band word mask ≠ 0#u64 := by
      intro h
      rw [h] at bandBit
      simp at bandBit
    have low : ¬ w.high < c := Nat.not_lt.mpr tracked
    have inAge : Pion.U64.sub w.high c ≤ 8128#u64 := by
      change (Pion.U64.sub w.high c).val ≤ 8128
      rw [sub_val _ _ tracked]
      exact age
    have bandFalse : (Pion.U64.band word mask == 0#u64) = false := by
      exact beq_eq_false_iff_ne.mpr notZero
    simp only [ReplayWindow.can_accept, reject_after_messages, bind_ok_result,
      ite_eq_right (show ¬ 18446744073709543423#u64 ≤ c from cap), ite_eq_right low,
      ite_eq_left inAge, bEq, idxEq, getEq, maskEq, bandFalse]

private def Seen (w : ReplayWindow) (c : U64) : Prop :=
  w.blocks.val.length = 128 ∧ c.val ≤ w.high.val ∧
    (w.high.val - c.val ≤ 8128 → Marked w c)

/-- A sequence of calls to accept, including rejected calls. -/
inductive AcceptTrace : ReplayWindow → ReplayWindow → Prop where
  | nil (w) : AcceptTrace w w
  | cons {w next last : ReplayWindow} {counter : U64} {accepted : Bool} :
      w.accept counter = ok (accepted, next) → AcceptTrace next last → AcceptTrace w last

private theorem seen_step (w w' : ReplayWindow) (c nextCounter : U64) (accepted : Bool)
    (seen : Seen w c) (step : w.accept nextCounter = ok (accepted, w')) : Seen w' c := by
  rcases seen with ⟨size, low, marked⟩
  cases canEq : w.can_accept nextCounter with
  | ret allowed =>
    cases allowed
    · have unchanged := replay_rejected w nextCounter canEq
      rw [step] at unchanged
      obtain ⟨_, eq⟩ := Prod.mk.inj (by simpa using unchanged)
      subst w'
      exact ⟨size, low, marked⟩
    · obtain ⟨w1, success, high, len, _, keep⟩ := accept_success_spec w nextCounter size canEq
      rw [step] at success
      obtain ⟨_, eq⟩ := Prod.mk.inj (by simpa using success)
      subst w'
      have grows : w.high.val ≤ w1.high.val := high ▸ le_max_left _ _
      exact ⟨len, by omega, fun live => keep c low live (marked (by omega))⟩
  | vis err cont =>
    simp [accept_factor, canEq] at step
  | div =>
    simp [accept_factor, canEq] at step

private theorem seen_trace (w last : ReplayWindow) (c : U64) (seen : Seen w c)
    (trace : AcceptTrace w last) : Seen last c := by
  induction trace with
  | nil => exact seen
  | cons step _ ih => exact ih (seen_step _ _ c _ _ seen step)

/-- Once accepted, the counter is rejected immediately and after every subsequent accept call. -/
theorem no_double_accept (w after last : ReplayWindow) (c : U64)
    (size : w.blocks.val.length = 128) (accepted : w.accept c = ok (true, after))
    (trace : AcceptTrace after last) :
    last.can_accept c = ok false ∧ last.accept c = ok (false, last) := by
  have can : w.can_accept c = ok true := by
    cases e : w.can_accept c with
    | ret b => cases b <;> simp [accept_factor, e] at accepted ⊢
    | vis err cont => simp [accept_factor, e] at accepted
    | div => simp [accept_factor, e] at accepted
  obtain ⟨w', eq, high, len, own, _⟩ := accept_success_spec w c size can
  rw [accepted] at eq
  have same : after = w' := by simpa using eq
  subst after
  have seen := seen_trace w' last c ⟨len, high ▸ le_max_right _ _, fun _ => own⟩ trace
  obtain ⟨lenLast, leHigh, mark⟩ := seen
  have rejected : last.can_accept c = ok false := by
    by_cases live : last.high.val - c.val ≤ 8128
    · exact marked_rejected last c lenLast leHigh live (mark live)
    · exact replay_age last c (by omega)
  exact ⟨rejected, replay_rejected last c rejected⟩

end WireguardNoiseProofs
