import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9002 timing and RFC 9000 §4 flow-control arithmetic. Every result below is a
total-correctness statement: the extracted function returns normally (no overflow
or division failure) for all inputs satisfying the stated bounds. -/

/-- All four RTT fields are clock values in `[0, recovery_time_max]` (`4611686018427` µs). -/
def RttBounded (e : RttEstimate) : Prop :=
  0 ≤ e.latest_rtt_us.val ∧ e.latest_rtt_us.val ≤ 4611686018427 ∧
  0 ≤ e.min_rtt_us.val ∧ e.min_rtt_us.val ≤ 4611686018427 ∧
  0 ≤ e.smoothed_rtt_us.val ∧ e.smoothed_rtt_us.val ≤ 4611686018427 ∧
  0 ≤ e.rttvar_us.val ∧ e.rttvar_us.val ≤ 4611686018427

/-- Credit never exceeds either the stream or the connection window (RFC 9000 §4.1);
it is exactly the smaller remaining window, and zero once either limit is reached. -/
theorem flow_credit_exact (su sl cu cl : U64) :
    Spec (flow_credit su sl cu cl) (fun c => c.val = min (sl.val - su.val) (cl.val - cu.val)) := by
  unfold flow_credit
  by_cases hs : sl.val ≤ su.val
  · have : (decide (su ≥ sl) || decide (cu ≥ cl)) = true := by
      simp only [Bool.or_eq_true, decide_eq_true_eq]; left; exact hs
    rw [ite_eq_left this]; exact spec_ok (by simp; omega)
  · by_cases hc : cl.val ≤ cu.val
    · have : (decide (su ≥ sl) || decide (cu ≥ cl)) = true := by
        simp only [Bool.or_eq_true, decide_eq_true_eq]; right; exact hc
      rw [ite_eq_left this]; exact spec_ok (by simp; omega)
    · have : (decide (su ≥ sl) || decide (cu ≥ cl)) = false := by
        simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not]
        exact ⟨hs, hc⟩
      rw [ite_eq_right (by rw [this]; simp)]
      refine spec_bind (min_u64_spec _ _) (fun c hc' => spec_ok ?_)
      rw [hc', u64_sub _ _ (by omega), u64_sub _ _ (by omega)]

/-- Sending the granted credit keeps both the stream and the connection within their limits. -/
theorem flow_credit_within (su sl cu cl c : U64) (h : flow_credit su sl cu cl = ok c) :
    (c.val = 0 ∨ su.val + c.val ≤ sl.val) ∧ (c.val = 0 ∨ cu.val + c.val ≤ cl.val) := by
  obtain ⟨c', hc', hv⟩ := flow_credit_exact su sl cu cl
  rw [h] at hc'
  simp only [ok.injEq] at hc'
  subst hc'
  omega

/-- More bytes already sent on a stream never yields more credit. -/
theorem flow_credit_antitone (su su' sl cu cl c c' : U64) (le : su.val ≤ su'.val)
    (h : flow_credit su sl cu cl = ok c) (h' : flow_credit su' sl cu cl = ok c') :
    c'.val ≤ c.val := by
  obtain ⟨x, hx, hv⟩ := flow_credit_exact su sl cu cl
  obtain ⟨x', hx', hv'⟩ := flow_credit_exact su' sl cu cl
  rw [h] at hx; rw [h'] at hx'
  simp only [ok.injEq] at hx hx'
  subst hx hx'
  omega

/-- A packet is declared lost only if it is not newer than the largest acknowledgement. -/
theorem packet_lost_sound (n la : U64) (e t : I64)
    (h : recovery_packet_lost n la e t = ok true) : n.val ≤ la.val := by
  simp only [recovery_packet_lost, ok.injEq, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1

/-- RFC 9002 §6.1.1 packet threshold: three newer acknowledged packets declare loss. -/
theorem packet_threshold_lost (n la : U64) (e t : I64) (h : n.val + 3 ≤ la.val) :
    recovery_packet_lost n la e t = ok true := by
  have hsub := u64_sub la n (by omega)
  simp only [recovery_packet_lost, ok.injEq, Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq]
  refine ⟨by change n.val ≤ la.val; omega, Or.inl ?_⟩
  change 3 ≤ (Pion.U64.sub la n).val
  omega

theorem rtt_initial_bounded : Spec RttEstimate.initial RttBounded := by
  unfold RttEstimate.initial
  refine spec_bind (i64_div initial_rtt_us 2#i64 (by simp) (by decide)) (fun q hq => spec_ok ?_)
  have h2 : (2#i64 : I64).val = 2 := by rfl
  rw [initial_rtt_val, h2] at hq
  have z : (0#i64 : I64).val = 0 := by rfl
  simp only [RttBounded, z, initial_rtt_val, hq]
  omega

/-- RFC 9002 §5.3: one RTT sample keeps every estimator field in `[0, 4611686018427]` for any
host-supplied measurement and ACK delay, and the latest sample is at least 1 µs. -/
theorem rtt_sample_bounded (e : RttEstimate) (m d : I64) (h : RttBounded e) :
    Spec (e.sample m d) (fun e' => RttBounded e' ∧ 1 ≤ e'.latest_rtt_us.val) := by
  obtain ⟨l0, l1, m0, m1, s0, s1, v0, v1⟩ := h
  have one : (1#i64 : I64).val = 1 := by rfl
  have zero : (0#i64 : I64).val = 0 := by rfl
  have two : (2#i64 : I64).val = 2 := by rfl
  have three : (3#i64 : I64).val = 3 := by rfl
  have four : (4#i64 : I64).val = 4 := by rfl
  have seven : (7#i64 : I64).val = 7 := by rfl
  have eight : (8#i64 : I64).val = 8 := by rfl
  unfold RttEstimate.sample
  refine spec_bind (max_i64_spec _ _) (fun t ht => ?_)
  refine spec_bind (min_i64_spec _ _) (fun lat hlat => ?_)
  rw [one] at ht
  rw [time_max_val] at hlat
  have mb := i64_bounds m
  have db := i64_bounds d
  split
  · refine spec_bind (i64_div lat 2#i64 (by omega) (by rw [two]; omega)) (fun q hq => spec_ok ?_)
    rw [two] at hq
    simp only [RttBounded]
    omega
  · refine spec_bind (min_i64_spec _ _) (fun mn hmn => ?_)
    refine spec_bind (max_i64_spec _ _) (fun dl hdl => ?_)
    rw [zero] at hdl
    have hgap := i64_sub lat mn (by omega) (by omega)
    have hadj : ∃ a : I64, (if dl ≤ Pion.I64.sub lat mn then Pion.I64.sub lat dl else lat) = a ∧
        mn.val ≤ a.val ∧ a.val ≤ lat.val := by
      by_cases hc : dl ≤ Pion.I64.sub lat mn
      · have hc' : dl.val ≤ lat.val - mn.val := by rw [← hgap]; exact hc
        have := i64_sub lat dl (by omega) (by omega)
        exact ⟨_, ite_eq_left hc, by omega, by omega⟩
      · exact ⟨_, ite_eq_right hc, by omega, by omega⟩
    obtain ⟨a, ha, ha0, ha1⟩ := hadj
    rw [ha]
    have d1 := i64_sub e.smoothed_rtt_us a (by omega) (by omega)
    have d2 := i64_sub a e.smoothed_rtt_us (by omega) (by omega)
    refine spec_bind (max_i64_spec _ _) (fun dt hdt => ?_)
    rw [d1, d2] at hdt
    have p7 := i64_mul 7#i64 e.smoothed_rtt_us (by rw [seven]; omega) (by rw [seven]; omega)
    rw [seven] at p7
    have s7 := i64_add (Pion.I64.mul 7#i64 e.smoothed_rtt_us) a (by rw [p7]; omega) (by rw [p7]; omega)
    rw [p7] at s7
    refine spec_bind (i64_div _ 8#i64 (by rw [s7]; omega) (by rw [eight]; omega)) (fun q6 hq6 => ?_)
    rw [s7, eight] at hq6
    have p3 := i64_mul 3#i64 e.rttvar_us (by rw [three]; omega) (by rw [three]; omega)
    rw [three] at p3
    have s3 := i64_add (Pion.I64.mul 3#i64 e.rttvar_us) dt (by rw [p3]; omega) (by rw [p3]; omega)
    rw [p3] at s3
    refine spec_bind (i64_div _ 4#i64 (by rw [s3]; omega) (by rw [four]; omega)) (fun q7 hq7 => spec_ok ?_)
    rw [s3, four] at hq7
    simp only [RttBounded]
    omega

/-- RFC 9002 §6.1.2: the time threshold is at least the timer granularity and stays bounded. -/
theorem loss_delay_bounded (e : RttEstimate) (h : RttBounded e) :
    Spec e.loss_delay_us (fun t => 1000 ≤ t.val ∧ t.val ≤ 9 * 4611686018427 / 8) := by
  obtain ⟨l0, l1, -, -, s0, s1, -, -⟩ := h
  have nine : (9#i64 : I64).val = 9 := by rfl
  have eight : (8#i64 : I64).val = 8 := by rfl
  unfold RttEstimate.loss_delay_us
  refine spec_bind (max_i64_spec _ _) (fun x hx => ?_)
  have p := i64_mul 9#i64 x (by rw [nine]; omega) (by rw [nine]; omega)
  rw [nine] at p
  refine spec_bind (i64_div _ 8#i64 (by rw [p]; omega) (by rw [eight]; omega)) (fun q hq => ?_)
  rw [p, eight] at hq
  refine spec_bind (max_i64_spec _ _) (fun t ht => spec_ok ?_)
  rw [granularity_val] at ht
  omega

/-- RFC 9002 §6.2.1: the probe timeout never fails, is at least the timer granularity and
never exceeds `4611686018427`, for any backoff count and any peer-advertised `max_ack_delay`. -/
theorem pto_bounded (e : RttEstimate) (mad : I64) (backoff : I32) (h : RttBounded e) :
    Spec (e.pto_us mad backoff) (fun d => 1000 ≤ d.val ∧ d.val ≤ 4611686018427) := by
  obtain ⟨-, -, -, -, s0, s1, v0, v1⟩ := h
  have zero : (0#i64 : I64).val = 0 := by rfl
  have two : (2#i64 : I64).val = 2 := by rfl
  have four : (4#i64 : I64).val = 4 := by rfl
  have mb := i64_bounds mad
  unfold RttEstimate.pto_us
  have p4 := i64_mul 4#i64 e.rttvar_us (by rw [four]; omega) (by rw [four]; omega)
  rw [four] at p4
  refine spec_bind (max_i64_spec _ _) (fun g hg => ?_)
  rw [p4, granularity_val] at hg
  refine spec_bind (max_i64_spec _ _) (fun a ha => ?_)
  rw [zero] at ha
  refine spec_bind (min_i64_spec _ _) (fun c hc => ?_)
  rw [time_max_val] at hc
  have s1' := i64_add e.smoothed_rtt_us g (by omega) (by omega)
  have s2' := i64_add (Pion.I64.add e.smoothed_rtt_us g) c (by rw [s1']; omega) (by rw [s1']; omega)
  rw [s1'] at s2'
  refine spec_bind (min_i64_spec _ _) (fun d0 hd0 => ?_)
  rw [s2', time_max_val] at hd0
  have hb := i32_max backoff
  have z32 : (0#i32 : I32).val = 0 := by rfl
  refine spec_bind (spec_loop _ (fun s : I32 × I64 => 0 ≤ s.1.val ∧ 1000 ≤ s.2.val ∧ s.2.val ≤ 4611686018427)
    (fun s => (backoff.val - s.1.val).toNat) (fun s : I32 × I64 => 1000 ≤ s.2.val ∧ s.2.val ≤ 4611686018427)
    ?_ (0#i32, d0) ⟨by dsimp only; rw [z32], by dsimp only; omega, by dsimp only; omega⟩)
    (fun r hr => spec_ok hr)
  rintro ⟨i, dur⟩ ⟨i0, d1, d2⟩
  dsimp only at i0 d1 d2 ⊢
  unfold RttEstimate.pto_us_loop0.body
  dsimp only
  split
  · rename_i hc
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    obtain ⟨hi, -⟩ := hc
    change i.val < backoff.val at hi
    have p2 := i64_mul 2#i64 dur (by rw [two]; omega) (by rw [two]; omega)
    rw [two] at p2
    refine spec_bind (min_i64_spec _ _) (fun n hn => spec_ok ?_)
    rw [p2, time_max_val] at hn
    have hs := succ_i32 i i0 (by omega)
    simp only
    refine ⟨⟨by omega, by omega, by omega⟩, by omega⟩
  · exact spec_ok ⟨d1, d2⟩

/-- The un-backed-off probe timeout: `smoothed + max(4·rttvar, granularity) + max_ack_delay`,
with the peer's `max_ack_delay` clamped to `[0, recovery_time_max]` and the sum clamped to
`recovery_time_max`. -/
def ptoBase (e : RttEstimate) (mad : I64) : Int :=
  min (e.smoothed_rtt_us.val + max (4 * e.rttvar_us.val) 1000 + min (max mad.val 0) 4611686018427)
    4611686018427

theorem pow2_succ (k : Nat) : ((2 ^ (k + 1) : Nat) : Int) = 2 * ((2 ^ k : Nat) : Int) := by
  push_cast; ring

theorem pow2_mono {k m : Nat} (h : k ≤ m) : ((2 ^ k : Nat) : Int) ≤ ((2 ^ m : Nat) : Int) := by
  exact_mod_cast Nat.pow_le_pow_right (by decide) h

/-- RFC 9002 §6.2.1 closed form: `pto_us` with backoff `b` returns
`min(ptoBase · 2^b, recovery_time_max)` (a negative backoff counts as zero). -/
theorem pto_closed_form (e : RttEstimate) (mad : I64) (backoff : I32) (h : RttBounded e) :
    Spec (e.pto_us mad backoff) (fun d =>
      d.val = min (ptoBase e mad * ((2 ^ backoff.val.toNat : Nat) : Int)) 4611686018427) := by
  obtain ⟨-, -, -, -, s0, s1, v0, v1⟩ := h
  have zero : (0#i64 : I64).val = 0 := by rfl
  have two : (2#i64 : I64).val = 2 := by rfl
  have four : (4#i64 : I64).val = 4 := by rfl
  have mb := i64_bounds mad
  have hB0 : 1000 ≤ ptoBase e mad := by simp only [ptoBase]; omega
  have hB1 : ptoBase e mad ≤ 4611686018427 := by simp only [ptoBase]; omega
  unfold RttEstimate.pto_us
  have p4 := i64_mul 4#i64 e.rttvar_us (by rw [four]; omega) (by rw [four]; omega)
  rw [four] at p4
  refine spec_bind (max_i64_spec _ _) (fun g hg => ?_)
  rw [p4, granularity_val] at hg
  refine spec_bind (max_i64_spec _ _) (fun a ha => ?_)
  rw [zero] at ha
  refine spec_bind (min_i64_spec _ _) (fun c hc => ?_)
  rw [time_max_val] at hc
  have s1' := i64_add e.smoothed_rtt_us g (by omega) (by omega)
  have s2' := i64_add (Pion.I64.add e.smoothed_rtt_us g) c (by rw [s1']; omega) (by rw [s1']; omega)
  rw [s1'] at s2'
  refine spec_bind (min_i64_spec _ _) (fun d0 hd0 => ?_)
  rw [s2', time_max_val] at hd0
  have hd0B : d0.val = ptoBase e mad := by simp only [ptoBase]; omega
  have hb := i32_max backoff
  have z32 : (0#i32 : I32).val = 0 := by rfl
  generalize hBdef : ptoBase e mad = B at hB0 hB1 hd0B ⊢
  refine spec_bind (spec_loop _
    (fun s : I32 × I64 => 0 ≤ s.1.val ∧ (s.1.val ≤ backoff.val ∨ s.1.val = 0) ∧
      s.2.val = min (B * ((2 ^ s.1.val.toNat : Nat) : Int)) 4611686018427)
    (fun s => (backoff.val - s.1.val).toNat)
    (fun s : I32 × I64 => s.2.val = min (B * ((2 ^ backoff.val.toNat : Nat) : Int)) 4611686018427)
    ?_ (0#i32, d0) ⟨by dsimp only; rw [z32], by dsimp only; right; rw [z32],
      by dsimp only; rw [z32]; simp only [Int.toNat_zero, pow_zero, Nat.cast_one, mul_one]; omega⟩)
    (fun r hr => spec_ok hr)
  rintro ⟨i, dur⟩ ⟨i0, i1, hd⟩
  dsimp only at i0 i1 hd ⊢
  unfold RttEstimate.pto_us_loop0.body
  dsimp only
  split
  · rename_i hc
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    obtain ⟨hi, hdT⟩ := hc
    change i.val < backoff.val at hi
    change dur.val < (recovery_time_max).val at hdT
    rw [time_max_val] at hdT
    have hPi := pow2_succ i.val.toNat
    have hPpos : (1 : Int) ≤ ((2 ^ i.val.toNat : Nat) : Int) := by exact_mod_cast Nat.one_le_two_pow
    generalize ((2 ^ i.val.toNat : Nat) : Int) = P at hPi hPpos hd
    have hBP : B * (2 * P) = 2 * (B * P) := by ring
    have hBPlo : B ≤ B * P := by
      have := Int.mul_le_mul_of_nonneg_left hPpos (show (0 : Int) ≤ B by omega)
      simpa using this
    have p2 := i64_mul 2#i64 dur (by rw [two]; omega) (by rw [two]; omega)
    rw [two] at p2
    refine spec_bind (min_i64_spec _ _) (fun n hn => spec_ok ?_)
    rw [p2, time_max_val] at hn
    have hs := succ_i32 i i0 (by omega)
    simp only
    have ht : (Pion.I32.add i 1#i32).val.toNat = i.val.toNat + 1 := by omega
    refine ⟨⟨by omega, Or.inl (by omega), ?_⟩, by omega⟩
    rw [ht, hPi, hBP]
    omega
  · rename_i hc
    simp only [Bool.and_eq_true, decide_eq_true_eq, not_and_or] at hc
    refine spec_ok ?_
    show dur.val = _
    rcases hc with hi | hdT
    · change ¬ i.val < backoff.val at hi
      have : i.val.toNat = backoff.val.toNat := by omega
      rw [← this]
      exact hd
    · change ¬ dur.val < (recovery_time_max).val at hdT
      rw [time_max_val] at hdT
      have hle : i.val.toNat ≤ backoff.val.toNat := by omega
      have hm := Int.mul_le_mul_of_nonneg_left (pow2_mono hle) (show (0 : Int) ≤ B by omega)
      omega

/-- RFC 9002 §6.2.1 exponential backoff never shortens the probe timeout: for the same RTT
estimate and `max_ack_delay`, a larger backoff count yields a PTO at least as long, including
once the value saturates at `recovery_time_max`. -/
theorem pto_backoff_monotone (e : RttEstimate) (mad : I64) (b1 b2 : I32) (d1 d2 : I64)
    (h : RttBounded e) (hb : b1.val ≤ b2.val)
    (h1 : e.pto_us mad b1 = ok d1) (h2 : e.pto_us mad b2 = ok d2) : d1.val ≤ d2.val := by
  have f1 := Spec.unique (pto_closed_form e mad b1 h) h1
  have f2 := Spec.unique (pto_closed_form e mad b2 h) h2
  have hB : 0 ≤ ptoBase e mad := by
    obtain ⟨-, -, -, -, s0, -, v0, -⟩ := h
    have := i64_bounds mad
    simp only [ptoBase]; omega
  have hm := Int.mul_le_mul_of_nonneg_left (pow2_mono (show b1.val.toNat ≤ b2.val.toNat by omega)) hB
  omega

end QuicProofs
