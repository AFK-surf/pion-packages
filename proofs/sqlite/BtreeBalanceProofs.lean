import ProofSupport

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

private theorem copy_right (keys : Pion.Array I64) (count start : I32)
    (hc : count.val = keys.val.length) (hs : 0 ≤ start.val) (he : start.val ≤ count.val) :
    Spec (split_sorted_keys_loop0 count keys start (Pion.Array.ofList []))
      (fun out => out.2.val = keys.val.drop start.val.toNat) := by
  unfold split_sorted_keys_loop0
  refine spec_loop _ (fun s : I32 × Pion.Array I64 =>
      0 ≤ s.1.val ∧ s.1.val ≤ count.val ∧
      s.2.val ++ keys.val.drop s.1.val.toNat = keys.val.drop start.val.toNat)
    (fun s => (count.val - s.1.val).toNat) _ ?_ _ ⟨hs, he, rfl⟩
  rintro ⟨i, right⟩ ⟨hi, hend, hout⟩
  unfold split_sorted_keys_loop0.body
  dsimp only at *
  by_cases hlt : i < count
  · rw [ite_eq_left hlt]
    change i.val < count.val at hlt
    have hidx : i.val.toNat < keys.val.length := by omega
    have hget := array_get keys i hi hidx
    rw [hget, bind_ok]
    refine ⟨_, rfl, ?_⟩
    have hadd := add_i32 i 1#i32 (by change 0 ≤ i.val + 1; omega)
      (by have := i32_max count; change i.val + 1 ≤ _; omega)
    have hval : (Pion.I32.add i 1#i32).val = i.val + 1 := hadd
    have hnext : (Pion.I32.add i 1#i32).val.toNat = i.val.toNat + 1 := by omega
    dsimp only
    simp only [hnext, Pion.Array.push]
    rw [List.append_assoc, List.singleton_append, ← List.drop_eq_getElem_cons hidx]
    exact ⟨⟨by omega, by omega, hout⟩, by omega⟩
  · rw [ite_eq_right hlt]
    change ¬ i.val < count.val at hlt
    have hdrop : keys.val.drop i.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
    exact ⟨_, rfl, by simpa [hdrop] using hout⟩

def StrictKeys (keys : List I64) : Prop :=
  keys.Pairwise (fun a b => a.val < b.val)

private def JoinedKeys (left : Pion.Array I64) (divider : I64) (right : Pion.Array I64) :
    List I64 := left.val ++ divider :: right.val

def KeySlots (minSlots maxSlots : I32) (keys : List I64) : Prop :=
  minSlots.val ≤ (keys.length : Int) ∧ (keys.length : Int) ≤ maxSlots.val

private theorem joinedKeys_strict (left : Pion.Array I64) (divider : I64) (right : Pion.Array I64) :
    StrictKeys (JoinedKeys left divider right) ↔
      StrictKeys left.val ∧ StrictKeys right.val ∧
      (∀ a ∈ left.val, a.val < divider.val) ∧ (∀ b ∈ right.val, divider.val < b.val) := by
  simp only [JoinedKeys, StrictKeys, List.pairwise_append, List.pairwise_cons]
  constructor
  · rintro ⟨hl, ⟨hd, hr⟩, hcross⟩
    exact ⟨hl, hr, fun a ha => hcross a ha divider (by simp), hd⟩
  · rintro ⟨hl, hr, hld, hdr⟩
    refine ⟨hl, ⟨hdr, hr⟩, ?_⟩
    intro a ha b hb
    rcases List.mem_cons.mp hb with rfl | hb
    · exact hld _ ha
    · exact lt_trans (hld a ha) (hdr b hb)

private theorem split_properties (keys : Pion.Array I64) (minSlots maxSlots : I32)
    (out : KeySplit) (h : split_sorted_keys keys minSlots maxSlots = ok (.Ok out)) :
    keys.val = JoinedKeys out.left out.divider out.right ∧
      KeySlots minSlots maxSlots out.left.val ∧ KeySlots minSlots maxSlots out.right.val := by
  unfold split_sorted_keys at h
  obtain ⟨count, hc, hcv⟩ := array_length_fits keys (by
    unfold Pion.Array.length Pion.lengthOf at h
    split at h
    · assumption
    · simp at h)
  rw [hc, bind_ok] at h
  split at h
  · simp at h
  · rename_i hg
    simp only [Bool.or_eq_true, beq_iff_eq, decide_eq_true_eq, not_or, not_lt] at hg
    have hpos : 0 < count.val := by
      have hz : (0#i32 : I32).val = 0 := rfl
      by_contra hn
      apply hg.1
      exact IScalar.eq_of_val_eq (by omega)
    have hm := i32_max count
    have hcount : (Pion.I32.sub count 1#i32).val = count.val - 1 :=
      i32_sub _ _ (by change -2147483648 ≤ count.val - 1; omega)
        (by change count.val - 1 ≤ _; omega)
    obtain ⟨pivot, hp, hpv⟩ := spec_wp
      (Pion.I32.div_spec (x := Pion.I32.sub count 1#i32) (y := 2#i32) (by decide) (by rintro ⟨_, hb⟩; contradiction))
    have hpv' : pivot.val = (count.val - 1) / 2 := by
      change pivot.val = (Pion.I32.sub count 1#i32).val.tdiv 2 at hpv
      rw [hpv, hcount, Int.tdiv_eq_ediv_of_nonneg (by omega)]
    have hr : (Pion.I32.sub (Pion.I32.sub count 1#i32) pivot).val = count.val - 1 - pivot.val := by
      rw [i32_sub _ _ (by omega) (by omega), hcount]
    have hnext : (Pion.I32.add pivot 1#i32).val = pivot.val + 1 :=
      add_i32 _ _ (by change 0 ≤ pivot.val + 1; omega) (by change pivot.val + 1 ≤ _; omega)
    rw [hp, bind_ok] at h
    dsimp only at h
    split at h
    · simp at h
    · rename_i hcap
      simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at hcap
      have hcap' : minSlots.val ≤ pivot.val ∧ minSlots.val ≤ count.val - 1 - pivot.val ∧
          pivot.val ≤ maxSlots.val ∧ count.val - 1 - pivot.val ≤ maxSlots.val := by
        change ((minSlots.val ≤ pivot.val ∧ minSlots.val ≤
          (Pion.I32.sub (Pion.I32.sub count 1#i32) pivot).val) ∧
          pivot.val ≤ maxSlots.val) ∧
          (Pion.I32.sub (Pion.I32.sub count 1#i32) pivot).val ≤ maxSlots.val at hcap
        rw [hr] at hcap
        exact ⟨hcap.1.1.1, hcap.1.1.2, hcap.1.2, hcap.2⟩
      have hidx : pivot.val.toNat < keys.val.length := by omega
      rw [array_get _ _ (by omega) hidx, bind_ok] at h
      obtain ⟨r, hloop, hright⟩ := copy_right keys count (Pion.I32.add pivot 1#i32) hcv (by omega) (by omega)
      rw [hloop, bind_ok] at h
      have hsplit : out = ⟨Pion.Array.truncate keys pivot, keys.val[pivot.val.toNat], r.2⟩ := by
        rcases r with ⟨ri, right⟩
        exact (Pion.Res.Ok.inj (Result.ok_injective h)).symm
      rw [hsplit]
      have hn : (Pion.I32.add pivot 1#i32).val.toNat = pivot.val.toNat + 1 := by omega
      rw [hn] at hright
      simp only [JoinedKeys, Pion.Array.truncate, KeySlots, hright]
      refine ⟨?_, ?_, ?_⟩
      · rw [← List.drop_eq_getElem_cons hidx, List.take_append_drop]
      · rw [List.length_take, Nat.min_eq_left (by omega)]
        omega
      · rw [List.length_drop]
        omega

/-- The complete key sequence is preserved, including exactly one promoted key.
    This gives multiset, membership and cardinality conservation. -/
theorem split_sorted_keys_preserves (keys : Pion.Array I64) (minSlots maxSlots : I32)
    (out : KeySplit) (h : split_sorted_keys keys minSlots maxSlots = ok (.Ok out))
    (ordered : StrictKeys keys.val) :
    keys.val = out.left.val ++ out.divider :: out.right.val ∧
      StrictKeys out.left.val ∧ StrictKeys out.right.val ∧
      (∀ a ∈ out.left.val, a.val < out.divider.val) ∧
      (∀ b ∈ out.right.val, out.divider.val < b.val) ∧
      KeySlots minSlots maxSlots out.left.val ∧ KeySlots minSlots maxSlots out.right.val := by
  obtain ⟨hexact, hl, hr⟩ := split_properties keys minSlots maxSlots out h
  rw [hexact, joinedKeys_strict] at ordered
  exact ⟨hexact, ordered.1, ordered.2.1, ordered.2.2.1, ordered.2.2.2, hl, hr⟩

private theorem merge_properties (left : Pion.Array I64) (divider : I64) (right : Pion.Array I64)
    (maxSlots : I32) (out : Pion.Array I64)
    (h : merge_sorted_keys left divider right maxSlots = ok (.Ok out)) :
    out.val = JoinedKeys left divider right ∧ (out.val.length : Int) ≤ maxSlots.val := by
  unfold merge_sorted_keys at h
  obtain ⟨count, hc, hcv⟩ := array_length_fits left (by
    unfold Pion.Array.length Pion.lengthOf at h
    split at h
    · assumption
    · simp at h)
  rw [hc, bind_ok] at h
  by_cases hcap : count ≥ maxSlots
  · rw [ite_eq_left hcap, bind_ok] at h
    simp at h
  rw [ite_eq_right hcap] at h
  obtain ⟨r, hr, hrv⟩ := array_length_fits right (by
    unfold Pion.Array.length Pion.lengthOf at h
    split at h
    · assumption
    · simp at h)
  rw [hr, bind_ok, bind_ok] at h
  split at h
  · simp at h
  · rename_i hn
    simp only [decide_eq_true_eq, not_lt] at hn
    change r.val ≤ (Pion.I32.sub (Pion.I32.sub maxSlots count) 1#i32).val at hn
    change ¬ maxSlots.val ≤ count.val at hcap
    have hm := i32_max maxSlots
    have hd := i32_sub maxSlots count (by omega) (by omega)
    have hb : (Pion.I32.sub (Pion.I32.sub maxSlots count) 1#i32).val = maxSlots.val - count.val - 1 := by
      rw [i32_sub _ _ (by change -2147483648 ≤ _ - 1; omega)
        (by change _ - 1 ≤ _; omega), hd]
      rfl
    have hcapacity : (left.val.length : Int) + right.val.length + 1 ≤ maxSlots.val := by omega
    have ho := Pion.Res.Ok.inj (Result.ok_injective h)
    rw [← ho]
    simp only [JoinedKeys, Pion.Array.copy, Pion.Array.extend, Pion.Array.push, List.append_assoc,
      List.singleton_append, List.length_append, List.length_cons]
    exact ⟨trivial, by omega⟩

theorem merge_sorted_keys_preserves (left : Pion.Array I64) (divider : I64) (right : Pion.Array I64)
    (maxSlots : I32) (out : Pion.Array I64)
    (h : merge_sorted_keys left divider right maxSlots = ok (.Ok out))
    (hl : StrictKeys left.val) (hr : StrictKeys right.val)
    (hld : ∀ a ∈ left.val, a.val < divider.val) (hdr : ∀ b ∈ right.val, divider.val < b.val) :
    out.val = left.val ++ divider :: right.val ∧ StrictKeys out.val ∧
      (out.val.length : Int) ≤ maxSlots.val := by
  obtain ⟨he, hc⟩ := merge_properties left divider right maxSlots out h
  exact ⟨he, he ▸ (joinedKeys_strict left divider right).2 ⟨hl, hr, hld, hdr⟩, hc⟩

theorem redistribute_sorted_keys_preserves
    (left : Pion.Array I64) (divider : I64) (right : Pion.Array I64)
    (minSlots maxSlots : I32) (out : KeySplit)
    (h : redistribute_sorted_keys left divider right minSlots maxSlots = ok (.Ok out))
    (hl : StrictKeys left.val) (hr : StrictKeys right.val)
    (hld : ∀ a ∈ left.val, a.val < divider.val) (hdr : ∀ b ∈ right.val, divider.val < b.val) :
    left.val ++ divider :: right.val = out.left.val ++ out.divider :: out.right.val ∧
      StrictKeys out.left.val ∧ StrictKeys out.right.val ∧
      (∀ a ∈ out.left.val, a.val < out.divider.val) ∧
      (∀ b ∈ out.right.val, out.divider.val < b.val) ∧
      KeySlots minSlots maxSlots out.left.val ∧ KeySlots minSlots maxSlots out.right.val := by
  unfold redistribute_sorted_keys at h
  generalize hmerge : merge_sorted_keys left divider right 2147483647#i32 = merged at h
  cases merged with
  | ret result =>
    rw [bind_ok] at h
    cases result with
    | Err _ => simp at h
    | Ok joined =>
      change (merge_sorted_keys left divider right 2147483647#i32 = ok (.Ok joined)) at hmerge
      have ⟨hexact, hordered, _⟩ := merge_sorted_keys_preserves _ _ _ _ _ hmerge hl hr hld hdr
      change (split_sorted_keys joined minSlots maxSlots >>= ok) = _ at h
      change (split_sorted_keys joined minSlots maxSlots >>= pure) = _ at h
      rw [bind_pure] at h
      rw [← hexact]
      exact split_sorted_keys_preserves _ _ _ _ h hordered
  | vis _ _ => simp at h
  | div => simp at h

end SqliteProofs
