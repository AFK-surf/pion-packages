import Models.Dns
import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open dns QuicProofs

namespace DnsProofs

/-! RFC 9460 §2.2: the SvcParams layout check, and the TTL of a combined answer. -/

private theorem v0 : (0#i32 : I32).val = 0 := rfl
private theorem v1 : (1#i32 : I32).val = 1 := rfl
private theorem v2 : (2#i32 : I32).val = 2 := rfl
private theorem v4 : (4#i32 : I32).val = 4 := rfl
private theorem v256 : (256#i32 : I32).val = 256 := rfl
private theorem v65535 : (65535#i32 : I32).val = 65535 := rfl
private theorem vok : svc_params_ok.val = 0 := rfl

theorem svc_u16_spec (buf : Pion.Bytes) (pos : I32) (hb : buf.val.length ≤ 2147483647)
    (h0 : 0 ≤ pos.val) (h1 : pos.val + 2 ≤ buf.val.length) :
    Spec (svc_u16 buf pos) (fun r => ∃ n : Nat, Word buf.val pos.val.toNat n ∧ r.val = n ∧ n ≤ 65535) := by
  have ha := i32_add pos 1#i32 (by rw [v1]; omega) (by rw [v1]; omega)
  rw [v1] at ha
  unfold svc_u16
  refine spec_bind (bytes_get_spec buf pos h0 (by omega)) (fun x hx => ?_)
  refine spec_bind (bytes_get_spec buf _ (by omega) (by omega)) (fun y hy => ?_)
  obtain ⟨xv, xl⟩ := byte_val x
  obtain ⟨yv, yl⟩ := byte_val y
  have hm : (Pion.I32.mul (Pion.U8.to_int x) 256#i32).val = x.val * 256 := by
    rw [Pion.I32.mul, I32.wrapping_mul_val_eq, xv, v256]
    apply Int.bmod_eq_of_le <;> simp <;> omega
  have hl := i32_add (Pion.I32.mul (Pion.U8.to_int x) 256#i32) (Pion.U8.to_int y)
    (by rw [hm, yv]; omega) (by rw [hm, yv]; omega)
  rw [hm, yv] at hl
  refine spec_ok ⟨x.val * 256 + y.val, ⟨x, y, hx, ?_, rfl⟩, ?_, by omega⟩
  · rw [ha] at hy
    rwa [show (pos.val + 1).toNat = pos.val.toNat + 1 by omega] at hy
  · rw [hl]; push_cast; rfl

/-- `[pos, stop)` is a sequence of complete SvcParams whose keys increase strictly from `prev`. -/
inductive Params (l : List U8) (stop : Nat) : Int → Nat → Prop
  | nil {prev : Int} : Params l stop prev stop
  | cons {prev : Int} {pos key len : Nat} : Word l pos key → prev < key → key < 65535 →
      Word l (pos + 2) len → pos + 4 + len ≤ stop →
      Params l stop key (pos + 4 + len) → Params l stop prev pos

theorem svc_param_end_spec (buf : Pion.Bytes) (pos stop prev : I32) (hb : buf.val.length ≤ 2147483647)
    (h0 : 0 ≤ pos.val) (h1 : pos.val ≤ stop.val) (h2 : stop.val ≤ buf.val.length) :
    Spec (svc_param_end buf pos stop prev) (fun r => r.val < 0 ∨ ∃ key len : Nat,
      Word buf.val pos.val.toNat key ∧ prev.val < key ∧ key < 65535 ∧
      Word buf.val (pos.val.toNat + 2) len ∧ r.val = pos.val + 4 + len ∧ r.val ≤ stop.val) := by
  have hs := i32_sub stop pos (by omega) (by omega)
  unfold svc_param_end
  split
  · exact spec_ok (Or.inl (by decide))
  · rename_i c
    change ¬ (Pion.I32.sub stop pos).val < (4#i32 : I32).val at c
    rw [hs, v4] at c
    refine spec_bind (svc_u16_spec buf pos hb h0 (by omega)) (fun k hk => ?_)
    obtain ⟨key, kw, kv, kl⟩ := hk
    split
    · exact spec_ok (Or.inl (by decide))
    · rename_i c1
      have kne : k.val ≠ 65535 := fun h => c1 (by
        rw [IScalar.eq_equiv]; rw [h]; rfl)
      split
      · exact spec_ok (Or.inl (by decide))
      · rename_i c2
        change ¬ k.val ≤ prev.val at c2
        have a2 := i32_add pos 2#i32 (by rw [v2]; omega) (by rw [v2]; omega)
        rw [v2] at a2
        refine spec_bind (svc_u16_spec buf _ hb (by omega) (by omega)) (fun n hn => ?_)
        obtain ⟨len, lw, lv, ll⟩ := hn
        rw [a2, show (pos.val + 2).toNat = pos.val.toNat + 2 by omega] at lw
        have s2 := i32_sub (Pion.I32.sub stop pos) 4#i32 (by rw [hs, v4]; omega) (by rw [hs, v4]; omega)
        rw [hs, v4] at s2
        split
        · exact spec_ok (Or.inl (by decide))
        · rename_i c3
          change ¬ (Pion.I32.sub (Pion.I32.sub stop pos) 4#i32).val < n.val at c3
          rw [s2] at c3
          have a4 := i32_add pos 4#i32 (by rw [v4]; omega) (by rw [v4]; omega)
          rw [v4] at a4
          have hr := i32_add (Pion.I32.add pos 4#i32) n (by omega) (by omega)
          exact spec_ok (Or.inr ⟨key, len, kw, by omega, by omega, lw, by omega, by omega⟩)

/-- The layout check always returns. It accepts only a range inside the message that complete
parameters with strictly increasing keys fill exactly, so a duplicate or reordered key, a truncated
parameter and trailing bytes are all rejected. -/
theorem svc_params_bounds (buf : Pion.Bytes) (start stop : I32) (hb : buf.val.length ≤ 2147483647) :
    Spec (check_svc_params buf start stop) (fun r => r.val = svc_params_ok.val →
      0 ≤ start.val ∧ start.val ≤ stop.val ∧ stop.val ≤ buf.val.length ∧
      Params buf.val stop.val.toNat (-1) start.val.toNat) := by
  unfold check_svc_params
  refine spec_bind (p := fun c => c = false →
    0 ≤ start.val ∧ start.val ≤ stop.val ∧ stop.val ≤ buf.val.length) ?_ ?_
  · split
    · exact spec_ok (fun h => by simp at h)
    · rename_i c
      simp only [Bool.or_eq_true, decide_eq_true_eq, not_or] at c
      obtain ⟨c1, c2⟩ := c
      change ¬ start.val < (0#i32 : I32).val at c1
      change ¬ stop.val < start.val at c2
      rw [v0] at c1
      refine spec_bind (bytes_length_spec buf hb) (fun n hn => spec_ok (fun h => ?_))
      simp only [decide_eq_false_iff_not] at h
      change ¬ n.val < stop.val at h
      exact ⟨by omega, by omega, by omega⟩
  · intro c hc
    cases c with
    | true => exact spec_ok (fun h => absurd h (by decide))
    | false =>
      obtain ⟨s0, s1, s2⟩ := hc rfl
      simp only [Bool.false_eq_true, ite_false]
      refine spec_bind (spec_loop _
        (fun s : I32 × I32 => 0 ≤ s.1.val ∧ s.1.val ≤ stop.val ∧
          (Params buf.val stop.val.toNat s.2.val s.1.val.toNat → Params buf.val stop.val.toNat (-1) start.val.toNat))
        (fun s => (stop.val - s.1.val).toNat)
        (fun r : Sum I32 (I32 × I32) => match r with
          | .inl e => e.val < 0
          | .inr _ => Params buf.val stop.val.toNat (-1) start.val.toNat)
        ?_ (start, (-1)#i32) ⟨s0, s1, id⟩) ?_
      · rintro ⟨p, prev⟩ ⟨p0, p1, pe⟩
        dsimp only at p0 p1 pe ⊢
        unfold check_svc_params_loop0.body
        split
        · rename_i lt
          change p.val < stop.val at lt
          refine spec_bind (svc_param_end_spec buf p stop prev hb p0 p1 s2) (fun r hr => ?_)
          split
          · rename_i neg
            exact spec_ok neg
          · rename_i neg
            change ¬ r.val < (0#i32 : I32).val at neg
            rw [v0] at neg
            rcases hr with hr | ⟨key, len, kw, kp, kl, lw, rv, rle⟩
            · omega
            refine spec_bind (svc_u16_spec buf p hb p0 (by omega)) (fun k hk => ?_)
            obtain ⟨key', kw', kv', -⟩ := hk
            have same := word_unique kw kw'
            subst same
            refine spec_ok ⟨⟨by dsimp only; omega, rle, fun he => pe ?_⟩, by dsimp only; omega⟩
            dsimp only at he
            rw [kv', show r.val.toNat = p.val.toNat + 4 + len by omega] at he
            exact Params.cons kw kp kl lw (by omega) he
        · rename_i ge
          change ¬ p.val < stop.val at ge
          refine spec_ok (pe ?_)
          rw [show p.val.toNat = stop.val.toNat by omega]
          exact Params.nil
      · intro r hr
        cases r with
        | inl e => exact spec_ok (fun h => by rw [vok] at h; simp only at hr; omega)
        | inr p => exact spec_ok (fun _ => ⟨s0, s1, s2, hr⟩)

/-- A combined TTL is never longer than either input and never negative. -/
theorem min_ttl_bounds (a t : I64) (ha : 0 ≤ a.val) (ht : 0 ≤ t.val) :
    Spec (min_ttl a t) (fun r => 0 ≤ r.val ∧ r.val ≤ a.val ∧ r.val ≤ t.val) := by
  have z : (0#i64 : I64).val = 0 := rfl
  unfold min_ttl
  refine spec_ok ?_
  by_cases big : t > 2147483647#i64
  · simp only [big, ite_true]
    split
    · rw [z]; omega
    · rename_i h
      change ¬ (0#i64 : I64).val < a.val at h
      rw [z] at h
      omega
  · simp only [big, ite_false]
    split
    · rename_i h
      change t.val < a.val at h
      omega
    · rename_i h
      change ¬ t.val < a.val at h
      omega

/-- Only the parameters this package decodes satisfy `mandatory`. -/
theorem recognized_keys (k : I32) : svc_key_recognized k = ok true ↔ 1 ≤ k.val ∧ k.val ≤ 6 := by
  unfold svc_key_recognized
  simp only [ok.injEq, Bool.and_eq_true, decide_eq_true_eq]
  exact Iff.rfl

end DnsProofs
