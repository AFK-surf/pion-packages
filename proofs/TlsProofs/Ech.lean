import Models.Tls13
import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open tls13 QuicProofs

namespace TlsProofs

/-! RFC 9849: bounds of the ECHConfigList parser, the states an ECH offer can reach, and padding. -/

private theorem v0 : (0#i32 : I32).val = 0 := rfl
private theorem v1 : (1#i32 : I32).val = 1 := rfl
private theorem v2 : (2#i32 : I32).val = 2 := rfl
private theorem v3 : (3#i32 : I32).val = 3 := rfl
private theorem v4 : (4#i32 : I32).val = 4 := rfl
private theorem v5 : (5#i32 : I32).val = 5 := rfl
private theorem v6 : (6#i32 : I32).val = 6 := rfl
private theorem v9 : (9#i32 : I32).val = 9 := rfl
private theorem v31 : (31#i32 : I32).val = 31 := rfl
private theorem v32 : (32#i32 : I32).val = 32 := rfl
private theorem v256 : (256#i32 : I32).val = 256 := rfl
private theorem vm1 : ((-1)#i32 : I32).val = -1 := rfl

/-- A successful `vec16_end` stays inside `[pos, stop]` and follows the encoded length. -/
theorem vec16_end_spec (buf : Pion.Bytes) (pos stop min : I32) (hb : buf.val.length ≤ 2147483647)
    (h0 : 0 ≤ pos.val) (h1 : pos.val ≤ stop.val) (h2 : stop.val ≤ buf.val.length) :
    Spec (vec16_end buf pos stop min) (fun r => r.val = -1 ∨
      ∃ n : Nat, Word buf.val pos.val.toNat n ∧ min.val ≤ n ∧ r.val = pos.val + 2 + n ∧ r.val ≤ stop.val) := by
  have hs := i32_sub stop pos (by omega) (by omega)
  unfold vec16_end
  split
  · exact spec_ok (Or.inl vm1)
  · rename_i c
    change ¬ (Pion.I32.sub stop pos).val < (2#i32 : I32).val at c
    rw [hs, v2] at c
    have ha := i32_add pos 1#i32 (by rw [v1]; omega) (by rw [v1]; omega)
    rw [v1] at ha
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
    dsimp only
    generalize Pion.I32.add (Pion.I32.mul (Pion.U8.to_int x) 256#i32) (Pion.U8.to_int y) = len at hl ⊢
    have hs2 := i32_sub (Pion.I32.sub stop pos) 2#i32 (by rw [hs, v2]; omega) (by rw [hs, v2]; omega)
    rw [hs, v2] at hs2
    split
    · exact spec_ok (Or.inl vm1)
    · rename_i c2
      simp only [Bool.or_eq_true, decide_eq_true_eq, not_or] at c2
      obtain ⟨c3, c4⟩ := c2
      change ¬ len.val < min.val at c3
      change ¬ (Pion.I32.sub (Pion.I32.sub stop pos) 2#i32).val < len.val at c4
      rw [hs2] at c4
      have hp := i32_add pos 2#i32 (by rw [v2]; omega) (by rw [v2]; omega)
      rw [v2] at hp
      have hr := i32_add (Pion.I32.add pos 2#i32) len (by omega) (by omega)
      refine spec_ok (Or.inr ⟨x.val * 256 + y.val, ⟨x, y, hx, ?_, rfl⟩, ?_, ?_, ?_⟩)
      · rw [ha] at hy
        rwa [show (pos.val + 1).toNat = pos.val.toNat + 1 by omega] at hy
      · push_cast; omega
      · push_cast; omega
      · omega

/-- `[pos, stop)` is a sequence of complete `(uint16, opaque<0..2^16-1>)` entries. -/
inductive Entries (l : List U8) (stop : Nat) : Nat → Prop
  | nil : Entries l stop stop
  | cons {pos n : Nat} : Word l (pos + 2) n → pos + 4 + n ≤ stop →
      Entries l stop (pos + 4 + n) → Entries l stop pos

theorem entry_end_spec (buf : Pion.Bytes) (pos stop : I32) (hb : buf.val.length ≤ 2147483647)
    (h0 : 0 ≤ pos.val) (h1 : pos.val ≤ stop.val) (h2 : stop.val ≤ buf.val.length) :
    Spec (entry_end buf pos stop) (fun r => r.val = -1 ∨
      ∃ n : Nat, Word buf.val (pos.val.toNat + 2) n ∧ r.val = pos.val + 4 + n ∧ r.val ≤ stop.val) := by
  have hs := i32_sub stop pos (by omega) (by omega)
  unfold entry_end
  split
  · exact spec_ok (Or.inl vm1)
  · rename_i c
    change ¬ (Pion.I32.sub stop pos).val < (4#i32 : I32).val at c
    rw [hs, v4] at c
    have ha := i32_add pos 2#i32 (by rw [v2]; omega) (by rw [v2]; omega)
    rw [v2] at ha
    refine spec_bind (vec16_end_spec buf _ stop 0#i32 hb (by omega) (by omega) h2) (fun r hr => spec_ok ?_)
    rcases hr with hr | ⟨n, hw, -, hv, hle⟩
    · exact Or.inl hr
    · refine Or.inr ⟨n, ?_, by omega, hle⟩
      rw [ha] at hw
      rwa [show (pos.val + 2).toNat = pos.val.toNat + 2 by omega] at hw

/-- `entries_ok` always returns, and accepts only a range that its entries fill exactly. -/
theorem entries_ok_spec (buf : Pion.Bytes) (start stop : I32) (hb : buf.val.length ≤ 2147483647) :
    Spec (entries_ok buf start stop) (fun r => r = true →
      0 ≤ start.val ∧ start.val ≤ stop.val ∧ stop.val ≤ buf.val.length ∧
      Entries buf.val stop.val.toNat start.val.toNat) := by
  unfold entries_ok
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
    | true => exact spec_ok (fun h => by simp at h)
    | false =>
      obtain ⟨s0, s1, s2⟩ := hc rfl
      simp only [Bool.false_eq_true, ite_false]
      refine spec_bind (spec_loop _
        (fun p : I32 => 0 ≤ p.val ∧ p.val ≤ stop.val ∧
          (Entries buf.val stop.val.toNat p.val.toNat → Entries buf.val stop.val.toNat start.val.toNat))
        (fun p => (stop.val - p.val).toNat)
        (fun r : Sum Bool I32 => match r with
          | .inl b => b = false
          | .inr _ => Entries buf.val stop.val.toNat start.val.toNat)
        ?_ start ⟨s0, s1, id⟩) ?_
      · rintro p ⟨p0, p1, pe⟩
        unfold entries_ok_loop0.body
        split
        · rename_i lt
          change p.val < stop.val at lt
          refine spec_bind (entry_end_spec buf p stop hb p0 p1 s2) (fun r hr => ?_)
          split
          · exact spec_ok rfl
          · rename_i neg
            change ¬ r.val < (0#i32 : I32).val at neg
            rw [v0] at neg
            rcases hr with hr | ⟨n, hw, hv, hle⟩
            · omega
            · refine spec_ok ⟨⟨by omega, hle, fun he => pe ?_⟩, by omega⟩
              refine Entries.cons hw (by omega) ?_
              rwa [show r.val.toNat = p.val.toNat + 4 + n by omega] at he
        · rename_i ge
          change ¬ p.val < stop.val at ge
          refine spec_ok (pe ?_)
          rw [show p.val.toNat = stop.val.toNat by omega]
          exact Entries.nil
      · intro r hr
        cases r with
        | inl b => exact spec_ok (fun h => by simp only at hr; rw [hr] at h; simp at h)
        | inr p => exact spec_ok (fun _ => ⟨s0, s1, s2, hr⟩)

/-- An accepted ECHConfigList is its 2-byte length followed by a nonempty sequence of complete
entries that ends with the buffer. Any other input is rejected without a fault. -/
theorem ech_config_list_bounds (list : Pion.Bytes) (hb : list.val.length ≤ 2147483647) :
    Spec (ech_config_list_ok list) (fun r => r = true →
      6 ≤ list.val.length ∧ Word list.val 0 (list.val.length - 2) ∧
      Entries list.val list.val.length 2) := by
  unfold ech_config_list_ok
  refine spec_bind (bytes_length_spec list hb) (fun n hn => ?_)
  refine spec_bind (p := fun c => c = true → 6 ≤ list.val.length ∧ Word list.val 0 (list.val.length - 2)) ?_ ?_
  · split
    · rename_i c
      change (6#i32 : I32).val ≤ n.val at c
      rw [v6] at c
      refine spec_bind (vec16_end_spec list 0#i32 n 4#i32 hb (by rw [v0]) (by rw [v0]; omega) (by omega)) (fun r hr => spec_ok (fun h => ?_))
      have he : r = n := by simpa using h
      subst he
      refine ⟨by omega, ?_⟩
      rcases hr with hr | ⟨k, hw, -, hv, -⟩
      · omega
      · rw [v0] at hv hw
        rwa [show list.val.length - 2 = k by omega]
    · exact spec_ok (fun h => by simp at h)
  · intro c hc
    cases c with
    | false => exact spec_ok (fun h => by simp at h)
    | true =>
      obtain ⟨h6, hw⟩ := hc rfl
      simp only [ite_true]
      refine spec_bind (entries_ok_spec list 2#i32 n hb) (fun r hr => spec_ok (fun h => ?_))
      obtain ⟨-, -, -, he⟩ := hr h
      rw [v2, hn] at he
      exact ⟨h6, hw, by simpa using he⟩

/-- Every field offset of a parsed ECHConfig is in bounds and in wire order: a nonempty public key,
at least one whole cipher suite, a public name of 1 to 255 bytes, and complete extensions that end
with the configuration. -/
theorem ech_layout_bounds (buf : Pion.Bytes) (start stop : I32) (hb : buf.val.length ≤ 2147483647) :
    Spec (ech_layout buf start stop) (fun r => ∀ l, r = some l →
      0 ≤ start.val ∧ stop.val ≤ buf.val.length ∧
      l.key_start.val = start.val + 5 ∧ l.key_start.val < l.key_end.val ∧
      l.suites_start.val = l.key_end.val + 2 ∧ l.suites_start.val + 4 ≤ l.suites_end.val ∧
      (l.suites_end.val - l.suites_start.val) % 4 = 0 ∧
      l.name_start.val = l.suites_end.val + 2 ∧ l.name_start.val < l.name_end.val ∧
      l.name_end.val ≤ l.name_start.val + 255 ∧ l.ext_start.val = l.name_end.val + 2 ∧
      l.ext_start.val ≤ stop.val ∧ Entries buf.val stop.val.toNat l.ext_start.val.toNat) := by
  have none_ok : ∀ {p : EchLayout → Prop}, Spec (ok (none : Option EchLayout)) (fun r => ∀ l, r = some l → p l) :=
    fun {p} => spec_ok (fun l h => by simp at h)
  have startlo := i32_min start
  have starthi := i32_max start
  have stoplo := i32_min stop
  unfold ech_layout
  refine spec_bind (p := fun c => c = false → 0 ≤ start.val ∧ stop.val ≤ buf.val.length) ?_ ?_
  · split
    · exact spec_ok (fun h => by simp at h)
    · rename_i c
      change ¬ start.val < (0#i32 : I32).val at c
      rw [v0] at c
      refine spec_bind (bytes_length_spec buf hb) (fun n hn => spec_ok (fun h => ?_))
      simp only [decide_eq_false_iff_not] at h
      change ¬ n.val < stop.val at h
      exact ⟨by omega, by omega⟩
  intro c hc
  split
  · exact none_ok
  rename_i g
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, Bool.not_eq_true] at g
  obtain ⟨⟨g1, g2⟩, g3⟩ := g
  obtain ⟨s0, sb⟩ := hc g1
  change ¬ stop.val < start.val at g2
  change ¬ (Pion.I32.sub stop start).val < (3#i32 : I32).val at g3
  rw [i32_sub stop start (by omega) (by omega), v3] at g3
  have a3 := i32_add start 3#i32 (by rw [v3]; omega) (by rw [v3]; omega)
  rw [v3] at a3
  refine spec_bind (vec16_end_spec buf _ stop 1#i32 hb (by omega) (by omega) sb) (fun ke hke => ?_)
  split
  · exact none_ok
  rename_i k0
  change ¬ ke.val < (0#i32 : I32).val at k0
  rw [v0] at k0
  rcases hke with hke | ⟨kn, -, hk1, hkv, hkle⟩
  · omega
  rw [v1] at hk1
  rw [a3] at hkv
  have a5 := i32_add start 5#i32 (by rw [v5]; omega) (by rw [v5]; omega)
  rw [v5] at a5
  refine spec_bind (vec16_end_spec buf ke stop 4#i32 hb (by omega) hkle sb) (fun se hse => ?_)
  have semin := i32_min se
  refine spec_bind (p := fun c => c = false → ke.val + 6 ≤ se.val ∧ se.val ≤ stop.val ∧
    (se.val - (ke.val + 2)) % 4 = 0) ?_ ?_
  · split
    · exact spec_ok (fun h => by simp at h)
    · rename_i n0
      change ¬ se.val < (0#i32 : I32).val at n0
      rw [v0] at n0
      rcases hse with hse | ⟨sn, -, hs4, hsv, hsle⟩
      · omega
      rw [v4] at hs4
      have d1 := i32_sub se ke (by omega) (by omega)
      have d2 := i32_sub (Pion.I32.sub se ke) 2#i32 (by rw [d1, v2]; omega) (by rw [d1, v2]; omega)
      rw [d1, v2] at d2
      refine spec_bind (i32_rem _ 4#i32 (by omega) (by rw [v4]; omega)) (fun m hm => spec_ok (fun h => ?_))
      have hz : m = 0#i32 := by simpa using h
      rw [hz, v0, d2, v4] at hm
      exact ⟨by omega, hsle, by omega⟩
  intro c2 hc2
  split
  · exact none_ok
  rename_i g4
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, Bool.not_eq_true] at g4
  obtain ⟨g5, g6⟩ := g4
  obtain ⟨se1, se2, se3⟩ := hc2 g5
  change ¬ (Pion.I32.sub stop se).val < (2#i32 : I32).val at g6
  rw [i32_sub stop se (by omega) (by omega), v2] at g6
  have b1 := i32_add se 1#i32 (by rw [v1]; omega) (by rw [v1]; omega)
  have b2 := i32_add se 2#i32 (by rw [v2]; omega) (by rw [v2]; omega)
  rw [v1] at b1
  rw [v2] at b2
  refine spec_bind (bytes_get_spec buf _ (by omega) (by omega)) (fun x _ => ?_)
  obtain ⟨xv, xl⟩ := byte_val x
  dsimp only
  generalize Pion.U8.to_int x = nl at xv ⊢
  split
  · exact none_ok
  rename_i g7
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or] at g7
  obtain ⟨g8, g9⟩ := g7
  change ¬ nl.val < (1#i32 : I32).val at g8
  change ¬ (Pion.I32.sub stop (Pion.I32.add se 2#i32)).val < nl.val at g9
  rw [v1] at g8
  rw [i32_sub stop _ (by omega) (by omega), b2] at g9
  have ne := i32_add (Pion.I32.add se 2#i32) nl (by omega) (by omega)
  rw [b2] at ne
  refine spec_bind (vec16_end_spec buf _ stop 0#i32 hb (by omega) (by omega) sb) (fun xe hxe => ?_)
  refine spec_bind (p := fun c => c = false →
    (Pion.I32.add (Pion.I32.add (Pion.I32.add se 2#i32) nl) 2#i32).val = se.val + 2 + nl.val + 2 ∧
    se.val + 2 + nl.val + 2 ≤ stop.val ∧
    Entries buf.val stop.val.toNat (Pion.I32.add (Pion.I32.add (Pion.I32.add se 2#i32) nl) 2#i32).val.toNat) ?_ ?_
  · split
    · exact spec_ok (fun h => by simp at h)
    · rename_i e1
      have e2 : xe = stop := not_not.mp e1
      rw [e2] at hxe
      refine spec_bind (entries_ok_spec buf _ stop hb) (fun r hr => spec_ok (fun h => ?_))
      have h' : r = true := by simpa using h
      rcases hxe with hxe | ⟨xn, -, -, hxv, -⟩
      · omega
      rw [ne] at hxv
      have e3 := i32_add (Pion.I32.add (Pion.I32.add se 2#i32) nl) 2#i32 (by rw [ne, v2]; omega) (by rw [ne, v2]; omega)
      rw [ne, v2] at e3
      exact ⟨e3, by omega, (hr h').2.2.2⟩
  intro c3 hc3
  cases c3 with
  | true => exact none_ok
  | false =>
    obtain ⟨e3, e4, e5⟩ := hc3 rfl
    simp only [Bool.false_eq_true, ite_false]
    refine spec_ok (fun l hl => ?_)
    have hl' := (Option.some.inj hl).symm
    subst hl'
    have k2 := i32_add ke 2#i32 (by rw [v2]; omega) (by rw [v2]; omega)
    rw [v2] at k2
    dsimp only
    exact ⟨s0, sb, a5, by omega, k2, by omega, by rw [k2]; exact se3, b2, by omega, by omega, by omega, by omega, e5⟩

/-! ### Acceptance and rejection -/

/-- A rejected offer stays rejected, whatever the server sends next. -/
theorem ech_rejection_is_final (retry confirmed : Bool) :
    ech_after_hello .Rejected retry confirmed = ok (some .Rejected) := rfl

/-- ECH is accepted only by a ServerHello that carries the confirmation. -/
theorem ech_acceptance_is_confirmed (s : EchStatus) (retry confirmed : Bool)
    (h : ech_after_hello s retry confirmed = ok (some .Accepted)) :
    confirmed = true ∧ retry = false ∧ (s = .Offered ∨ s = .RetryConfirmed) := by
  cases s <;> cases retry <;> cases confirmed <;> simp [ech_after_hello] at h ⊢

/-- After a confirmed HelloRetryRequest the ServerHello must confirm again. Nothing else continues. -/
theorem ech_retry_needs_second_confirmation (s : EchStatus) (retry confirmed : Bool)
    (h : ech_after_hello .RetryConfirmed retry confirmed = ok (some s)) :
    s = .Accepted ∧ confirmed = true ∧ retry = false := by
  cases retry <;> cases confirmed <;> simp [ech_after_hello] at h ⊢
  exact h.symm

/-- The rejection, and with it the retry configurations, is reported exactly when ECH was rejected
and the certificate chain, CertificateVerify and Finished of the public name were all verified. -/
theorem ech_retry_configs_authenticated (s : EchStatus) (chain verify finished : Bool) :
    ech_outcome s chain verify finished = ok .ReportRejection ↔
      s = .Rejected ∧ chain = true ∧ verify = true ∧ finished = true := by
  cases s <;> cases chain <;> cases verify <;> cases finished <;> simp [ech_outcome]

/-- A rejected handshake never reaches the application data state. -/
theorem ech_rejected_never_connects (chain verify finished : Bool) :
    ech_outcome .Rejected chain verify finished ≠ ok .Connect := by
  cases chain <;> cases verify <;> cases finished <;> simp [ech_outcome]

/-- Application data requires server authentication, and an offer that was accepted or never made. -/
theorem ech_connect_requires_authentication (s : EchStatus) (chain verify finished : Bool)
    (h : ech_outcome s chain verify finished = ok .Connect) :
    (s = .Accepted ∨ s = .Disabled) ∧ chain = true ∧ verify = true ∧ finished = true := by
  cases s <;> cases chain <;> cases verify <;> cases finished <;> simp [ech_outcome] at h ⊢

/-- Statuses reached from an offer by a sequence of `(retry, confirmed)` hellos. -/
inductive EchRun : List (Bool × Bool) → EchStatus → Prop
  | start : EchRun [] .Offered
  | step {hs : List (Bool × Bool)} {s t : EchStatus} {retry confirmed : Bool} :
      EchRun hs s → ech_after_hello s retry confirmed = ok (some t) →
      EchRun (hs ++ [(retry, confirmed)]) t

private theorem ech_run_confirmed {hs : List (Bool × Bool)} {s : EchStatus} (h : EchRun hs s) :
    s ≠ .Disabled ∧ (s ≠ .Rejected → ∀ e ∈ hs, e.2 = true) := by
  induction h with
  | start => simp
  | @step hs s t retry confirmed _ hstep ih =>
    obtain ⟨nd, ih⟩ := ih
    cases s <;> cases retry <;> cases confirmed <;>
      simp [ech_after_hello] at hstep nd ih ⊢ <;> subst hstep <;> simp_all

/-- A client that offered ECH connects only if every hello of the server confirmed it. One missing
or wrong confirmation is enough to keep application data from flowing. -/
theorem ech_offer_connects_only_confirmed {hs : List (Bool × Bool)} {s : EchStatus} (run : EchRun hs s)
    (chain verify finished : Bool) (h : ech_outcome s chain verify finished = ok .Connect) :
    s = .Accepted ∧ ∀ e ∈ hs, e.2 = true := by
  obtain ⟨nd, conf⟩ := ech_run_confirmed run
  rcases (ech_connect_requires_authentication s chain verify finished h).1 with ha | hd
  · exact ⟨ha, conf (by rw [ha]; simp)⟩
  · exact absurd hd nd

/-! ### Padding -/

/-- The padded length, for lengths that fit a ClientHello. -/
theorem ech_padding_val (len nm max : I32) (l0 : 1 ≤ len.val) (l1 : len.val ≤ 131072)
    (n0 : -1 ≤ nm.val) (n1 : nm.val ≤ 65535) (m0 : 0 ≤ max.val) (m1 : max.val ≤ 255) :
    Spec (ech_padding_len len nm max) (fun r =>
      let hidden := if nm.val < 0 then max.val + 9 else if nm.val < max.val then max.val - nm.val else 0
      r.val = hidden + 31 - (len.val + hidden - 1) % 32) := by
  unfold ech_padding_len
  dsimp only
  have a9 := i32_add max 9#i32 (by rw [v9]; omega) (by rw [v9]; omega)
  rw [v9] at a9
  have sm := i32_sub max nm (by omega) (by omega)
  have hh : (if nm < 0#i32 then Pion.I32.add max 9#i32 else if nm < max then Pion.I32.sub max nm else 0#i32).val =
      if nm.val < 0 then max.val + 9 else if nm.val < max.val then max.val - nm.val else 0 := by
    have e1 : (nm < 0#i32) ↔ nm.val < 0 := Iff.rfl
    have e2 : (nm < max) ↔ nm.val < max.val := Iff.rfl
    by_cases c1 : nm.val < 0
    · simp only [e1, c1, ite_true]; exact a9
    · by_cases c2 : nm.val < max.val
      · simp only [e1, e2, c1, c2, ite_true, ite_false]; exact sm
      · simp only [e1, e2, c1, c2, ite_false]; exact v0
  generalize (if nm < 0#i32 then Pion.I32.add max 9#i32 else if nm < max then Pion.I32.sub max nm else 0#i32) = hid at hh ⊢
  generalize hH : (if nm.val < 0 then max.val + 9 else if nm.val < max.val then max.val - nm.val else 0) = H at hh ⊢
  have H0 : 0 ≤ H ∧ H ≤ 264 := by
    rw [← hH]; split
    · omega
    · split <;> omega
  have s1 := i32_add len hid (by omega) (by omega)
  have s2 := i32_sub (Pion.I32.add len hid) 1#i32 (by rw [s1, v1]; omega) (by rw [s1, v1]; omega)
  rw [s1, v1, hh] at s2
  have s3 := i32_add hid 31#i32 (by rw [v31]; omega) (by rw [v31]; omega)
  rw [v31, hh] at s3
  refine spec_bind (i32_rem _ 32#i32 (by omega) (by rw [v32]; omega)) (fun m hm => spec_ok ?_)
  rw [s2, v32] at hm
  rw [i32_sub _ m (by omega) (by omega), s3, hm]

/-- The encoded hello is padded to a multiple of 32 bytes. -/
theorem ech_padding_block (len nm max : I32) (l0 : 1 ≤ len.val) (l1 : len.val ≤ 131072)
    (n0 : -1 ≤ nm.val) (n1 : nm.val ≤ 65535) (m0 : 0 ≤ max.val) (m1 : max.val ≤ 255) :
    Spec (ech_padding_len len nm max) (fun r => 0 ≤ r.val ∧ (len.val + r.val) % 32 = 0) := by
  refine (ech_padding_val len nm max l0 l1 n0 n1 m0 m1).weaken (fun r hr => ?_)
  dsimp only at hr
  split at hr
  · omega
  · split at hr <;> omega

/-- Two hellos that differ only in a server name of at most `max` bytes have the same padded length,
so the length of the encrypted payload does not depend on the name. -/
theorem ech_padding_hides_name (base : Int) (la lb na nb max ra rb : I32)
    (ea : la.val = base + na.val) (eb : lb.val = base + nb.val)
    (b0 : 1 ≤ base) (b1 : base ≤ 65535) (m0 : 0 ≤ max.val) (m1 : max.val ≤ 255)
    (a0 : 0 ≤ na.val) (a1 : na.val ≤ max.val) (c0 : 0 ≤ nb.val) (c1 : nb.val ≤ max.val)
    (ha : ech_padding_len la na max = ok ra) (hb : ech_padding_len lb nb max = ok rb) :
    la.val + ra.val = lb.val + rb.val := by
  have pa := (ech_padding_val la na max (by omega) (by omega) (by omega) (by omega) m0 m1).unique ha
  have pb := (ech_padding_val lb nb max (by omega) (by omega) (by omega) (by omega) m0 m1).unique hb
  dsimp only at pa pb
  have fa : (if na.val < 0 then max.val + 9 else if na.val < max.val then max.val - na.val else 0) = max.val - na.val := by
    split
    · omega
    · split <;> omega
  have fb : (if nb.val < 0 then max.val + 9 else if nb.val < max.val then max.val - nb.val else 0) = max.val - nb.val := by
    split
    · omega
    · split <;> omega
  rw [fa, show la.val + (max.val - na.val) - 1 = base + max.val - 1 by omega] at pa
  rw [fb, show lb.val + (max.val - nb.val) - 1 = base + max.val - 1 by omega] at pb
  omega

end TlsProofs
