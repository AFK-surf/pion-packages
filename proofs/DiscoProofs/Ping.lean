import DiscoProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open disco

namespace DiscoProofs

/-- A failed ping keeps the state and actions intact. A successful ping consumes
a queued ID, records the probe, clears the pending bit and emits its UDP ping. -/
theorem ping_endpoint_accounting (s : PeerPathCore) (now : I64) (i : I32)
    (actions : Pion.Array PathAction) :
    Ensures (s.ping_endpoint now i actions) (fun (sent, out, emitted) =>
      if sent then
        ∃ ep tx bytes, s.endpoints.val[i.val.toNat]? = some ep ∧
          s.tx_queue.pop.1 = some tx ∧ tx_to_bytes tx = ok bytes ∧
          s.in_flight.val.length < 32 ∧
          out.in_flight.val = s.in_flight.val ++ [⟨tx, ep.addr, now⟩] ∧
          out.endpoints.val = s.endpoints.val.set i.val.toNat
            { ep with last_ping_ms := now, cmm_need_ping := false } ∧
          out.best = s.best ∧
          emitted.val = actions.val ++ [.SendPing (.Udp ep.addr) bytes]
      else out = s ∧ emitted = actions) := by
  unfold PeerPathCore.ping_endpoint
  refine ensures_bind (get_ensures _ _) ?_
  intro ep read
  split
  · simp
  · refine ensures_bind (length_ensures _) ?_
    intro n lengthEq
    simp only [max_in_flight, bind_ok]
    by_cases full : 32#i32 ≤ n
    · simp [full]
    · have room : n.val < 32 := by
        change ¬ 32 ≤ n.val at full
        omega
      rw [ite_eq_right full]
      cases q : s.tx_queue.pop.1 with
      | none =>
        have empty : s.tx_queue.val = [] := by simpa using q
        have kept : s.tx_queue.pop.2 = s.tx_queue := by
          rw [show s.tx_queue = ⟨s.tx_queue.val⟩ from rfl]
          simp [empty]
        simp
        exact congrArg (fun queue => { s with tx_queue := queue }) kept
      | some tx =>
        refine ensures_bind (set_ensures _ _ _) ?_
        intro eps setEq
        refine ensures_bind (ensures_record (tx_to_bytes tx)) ?_
        intro bytes encoded
        refine (ensures_ok _ _).mpr ⟨ep, tx, bytes, read.2.2, rfl, encoded, ?_, rfl, setEq, rfl, rfl⟩
        omega

/-- Ping processing keeps the best endpoint and preserves both table limits. -/
theorem ping_endpoint_frame (s : PeerPathCore) (now : I64) (i : I32)
    (actions : Pion.Array PathAction) :
    Ensures (s.ping_endpoint now i actions) (fun (_, out, _) =>
      (Bounded s → Bounded out) ∧ out.best = s.best) := by
  refine (ping_endpoint_accounting s now i actions).weaken ?_
  rintro ⟨sent, out, emitted⟩ h
  cases sent
  · obtain ⟨rfl, rfl⟩ := h
    exact ⟨id, rfl⟩
  · obtain ⟨ep, tx, bytes, _, _, _, room, flight, eps, best, _⟩ := h
    refine ⟨fun bounded => ⟨?_, by simpa [eps] using bounded.2⟩, best⟩
    rw [flight]
    simp
    omega

end DiscoProofs
