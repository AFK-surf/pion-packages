import DiscoProofs.Pong
import DiscoProofs.Ping

open Aeneas Aeneas.Std Result ControlFlow
open disco

namespace DiscoProofs

private def IndexRange (cap i : I32) : Prop := 0 ≤ i.val ∧ i.val ≤ cap.val

private theorem indexed_loop (cap : I32) (body : I32 × α → Result (ControlFlow (I32 × α) β))
    (inv : I32 → α → Prop) (post : β → Prop)
    (body_ok : ∀ i a, IndexRange cap i → inv i a → Ensures (body (i, a)) (fun r => match r with
      | .cont (j, a') => IndexRange cap j ∧ inv j a' ∧ i.val < j.val
      | .done out => post out))
    (i : I32) (a : α) (range : IndexRange cap i) (init : inv i a) :
    Ensures (loop body (i, a)) post := by
  refine ensures_loop body (fun p => IndexRange cap p.1 ∧ inv p.1 p.2)
    (fun p => (cap.val - p.1.val).toNat) post ?_ (i, a) ⟨range, init⟩
  rintro ⟨j, st⟩ ⟨jRange, state⟩
  refine (body_ok j st jRange state).weaken ?_
  rintro (⟨k, st'⟩ | out) h
  · obtain ⟨kRange, state', inc⟩ := h
    exact ⟨⟨kRange, state'⟩, by
      obtain ⟨_, hk⟩ := kRange
      dsimp
      omega⟩
  · exact h

private theorem next_index (cap i : I32) (range : IndexRange cap i) (more : i < cap) :
    IndexRange cap (Pion.I32.add i 1#i32) ∧ i.val < (Pion.I32.add i 1#i32).val := by
  have hi : i.val < cap.val := more
  have lo := range.1
  rw [IndexRange, succ_i32 i range.1 (lt_of_lt_of_le hi (i32_max cap))]
  omega

private theorem start_index (cap : I32) (h : 0 ≤ cap.val) : IndexRange cap 0#i32 :=
  ⟨by decide, h⟩

private def filterBody (cap : I32) (arr : Pion.Array α) (test : α → Result Bool)
    (p : I32 × Pion.Array α) : Result (ControlFlow (I32 × Pion.Array α) (I32 × Pion.Array α)) := do
  let i := p.1
  let acc := p.2
  if i < cap then
    let e ← arr.get i
    let keep ← test e
    let out ← if keep then ok (acc.push e) else ok acc
    ok (.cont (Pion.I32.add i 1#i32, out))
  else ok (.done (i, acc))

private theorem filter_spec (cap : I32) (arr : Pion.Array α) (test : α → Result Bool)
    (len : cap.val = arr.val.length) :
    Ensures (loop (filterBody cap arr test) (0#i32, Pion.Array.ofList []))
      (fun p => p.2.val.length ≤ arr.val.length ∧ p.2.val ⊆ arr.val) := by
  refine indexed_loop cap _ (fun i acc => (acc.val.length : Int) ≤ i.val ∧ acc.val ⊆ arr.val) _ ?_ _ _
    (start_index cap (by omega)) (by simp)
  rintro i acc range ⟨count, kept⟩
  simp only [filterBody]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (get_ensures arr i) ?_
    intro e read
    refine ensures_bind (ensures_any (test e)) ?_
    intro keep _
    have hi : i.val < cap.val := more
    have inc := succ_i32 i range.1 (lt_of_lt_of_le hi (i32_max cap))
    have next := next_index cap i range more
    cases keep <;> simp only [Bool.false_eq_true, ↓reduceIte, bind_ok, ensures_ok]
    · exact ⟨next.1, ⟨by omega, kept⟩, next.2⟩
    · have size : ((acc.push e).val.length : Int) = acc.val.length + 1 := by simp
      refine ⟨next.1, ⟨by omega, ?_⟩, next.2⟩
      intro x hx
      rcases List.mem_append.mp hx with old | pushed
      · exact kept old
      · exact (List.mem_singleton.mp pushed).symm ▸ List.mem_of_getElem? read.2.2
  · rw [ite_eq_right more, ensures_ok]
    have le := range.2
    exact ⟨by change acc.val.length ≤ arr.val.length; omega, kept⟩

private theorem prune_frame (s : PeerPathCore) (now : I64) :
    Ensures (s.prune now) (fun out => (Bounded s → Bounded out) ∧ (out.best = s.best ∨ out.best = none)) := by
  unfold PeerPathCore.prune
  refine ensures_bind (length_ensures s.endpoints) ?_
  intro ec ecLen
  have eqE : PeerPathCore.prune_loop0 ec s.endpoints s now 0#i32 (Pion.Array.ofList []) =
      loop (filterBody ec s.endpoints (fun e => do let del ← s.should_delete e now; ok (!del)))
        (0#i32, Pion.Array.ofList []) := by
    unfold PeerPathCore.prune_loop0
    congr 1
    funext p
    rcases p with ⟨i, acc⟩
    unfold PeerPathCore.prune_loop0.body filterBody
    by_cases h : i.val < ec.val <;> simp [h, Aeneas.Std.bind_assoc]
  rw [eqE]
  refine ensures_bind (filter_spec _ _ _ ecLen) ?_
  rintro ⟨_, eps⟩ epsLen
  refine ensures_bind (length_ensures s.in_flight) ?_
  intro ic icLen
  let mid := { s with endpoints := eps }
  have eqI : PeerPathCore.prune_loop1 ic s.in_flight mid 0#i32 (Pion.Array.ofList []) =
      loop (filterBody ic s.in_flight (fun e => do
        let idx ← find_endpoint eps e.«to»
        ok (decide (0#i32 ≤ idx)))) (0#i32, Pion.Array.ofList []) := by
    unfold PeerPathCore.prune_loop1
    congr 1
    funext p
    rcases p with ⟨i, acc⟩
    unfold PeerPathCore.prune_loop1.body filterBody mid
    by_cases h : i.val < ic.val <;> simp [h, Aeneas.Std.bind_assoc]
  change Ensures (Aeneas.Std.bind (PeerPathCore.prune_loop1 ic s.in_flight mid 0#i32 _) _) _
  rw [eqI]
  refine ensures_bind (filter_spec _ _ _ icLen) ?_
  rintro ⟨_, live⟩ liveLen
  have bounded (h : Bounded s) : Bounded { s with endpoints := eps, in_flight := live } :=
    ⟨liveLen.1.trans h.1, epsLen.1.trans h.2⟩
  cases best : s.best
  · exact (ensures_ok _ _).mpr ⟨bounded, Or.inl rfl⟩
  · refine ensures_bind (ensures_any _) ?_
    intro idx _
    split
    · exact (ensures_ok _ _).mpr ⟨bounded, Or.inr rfl⟩
    · exact (ensures_ok _ _).mpr ⟨bounded, Or.inl rfl⟩

private theorem expire_frame (s : PeerPathCore) (now : I64) :
    Ensures (s.expire now) (fun out => (Bounded s → Bounded out) ∧
      (out.best = s.best ∨ out.best = none) ∧ out.in_flight.val ⊆ s.in_flight.val) := by
  unfold PeerPathCore.expire
  refine ensures_bind (length_ensures s.in_flight) ?_
  intro cap capLen
  have eq : PeerPathCore.expire_loop0 cap s.in_flight now s 0#i32 (Pion.Array.ofList []) =
      loop (filterBody cap s.in_flight (fun e =>
        ok (decide (Pion.I64.sub now e.at_ms < s.timings.ping_timeout_ms))))
        (0#i32, Pion.Array.ofList []) := by
    unfold PeerPathCore.expire_loop0
    congr 1
    funext p
    rcases p with ⟨i, acc⟩
    unfold PeerPathCore.expire_loop0.body filterBody
    by_cases h : i.val < cap.val <;> simp [h]
  rw [eq]
  refine ensures_bind (filter_spec _ _ _ capLen) ?_
  rintro ⟨_, live⟩ ⟨liveLen, kept⟩
  have bounded (h : Bounded s) : Bounded { s with in_flight := live } := ⟨liveLen.trans h.1, h.2⟩
  simp only
  split
  · split
    · exact (ensures_ok _ _).mpr ⟨bounded, Or.inr rfl, kept⟩
    · exact (ensures_ok _ _).mpr ⟨bounded, Or.inl rfl, kept⟩
  · exact (ensures_ok _ _).mpr ⟨bounded, Or.inl rfl, kept⟩

private theorem upsert_frame (s : PeerPathCore) (addr : netaddr.SocketAddr) (nm cmm : Bool)
    (rx : I64) :
    Ensures (s.upsert addr nm cmm rx) (fun out => (Bounded s → Bounded out) ∧ out.best = s.best) := by
  unfold PeerPathCore.upsert
  refine ensures_bind (ensures_any _) ?_
  intro idx _
  split
  · refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (set_ensures _ _ _) ?_
    intro out size
    exact (ensures_ok _ _).mpr ⟨fun h => ⟨h.1, by simpa [size] using h.2⟩, rfl⟩
  · refine ensures_bind (length_ensures s.endpoints) ?_
    intro n len
    simp only [max_endpoints, bind_ok]
    split
    · rename_i room
      have small : n.val < 64 := room
      apply (ensures_ok _ _).mpr
      exact ⟨fun h => ⟨h.1, by simp; omega⟩, rfl⟩
    · exact (ensures_ok _ _).mpr ⟨id, rfl⟩

/-- A non-DERP CallMeMaybe leaves both the state and actions intact. -/
theorem cmm_requires_derp (s : PeerPathCore) (now : I64) (eps : Pion.Array netaddr.SocketAddr)
    (actions : Pion.Array PathAction) :
    s.on_call_me_maybe now false eps actions = ok (s, actions) := by
  simp [PeerPathCore.on_call_me_maybe]


private def Stable (guard : Prop) (best : Option netaddr.SocketAddr) (s : PeerPathCore) :=
  (guard → Bounded s) ∧ s.best = best

private theorem stable_set {guard : Prop} (before : Option netaddr.SocketAddr) (s : PeerPathCore)
    (i : I32) (e : EpState) (h : Stable guard before s) :
    Ensures (s.endpoints.set i e) (fun eps => Stable guard before { s with endpoints := eps }) := by
  refine (set_ensures _ _ _).weaken ?_
  intro eps size
  exact ⟨fun g => ⟨(h.1 g).1, by simpa [size] using (h.1 g).2⟩, h.2⟩

private theorem ping_stable {guard : Prop} (before : Option netaddr.SocketAddr) (s : PeerPathCore)
    (now : I64) (idx : I32) (acts : Pion.Array PathAction) (h : Stable guard before s) :
    Ensures (s.ping_endpoint now idx acts) (fun out => Stable guard before out.2.1) := by
  exact (ping_endpoint_frame s now idx acts).weaken (fun _ k => ⟨k.1 ∘ h.1, k.2.trans h.2⟩)

private theorem upsert_stable {guard : Prop} (before : Option netaddr.SocketAddr) (s : PeerPathCore)
    (addr : netaddr.SocketAddr) (nm cmm : Bool) (now : I64) (h : Stable guard before s) :
    Ensures (s.upsert addr nm cmm now) (Stable guard before) :=
  (upsert_frame s addr nm cmm now).weaken (fun _ k => ⟨k.1 ∘ h.1, k.2.trans h.2⟩)

private theorem continue_unchanged (cap i : I32) (r : IndexRange cap i) (more : i < cap)
    (state : p) :
    IndexRange cap (Pion.I32.add i 1#i32) ∧ p ∧ i.val < (Pion.I32.add i 1#i32).val :=
  let next := next_index cap i r more
  ⟨next.1, state, next.2⟩

private theorem round_loop_frame {guard : Prop} (before : Option netaddr.SocketAddr)
    (cap start n : I32) (now : I64) (s : PeerPathCore) (acts : Pion.Array PathAction)
    (capNonnegative : 0 ≤ cap.val) (h : Stable guard before s) :
    Ensures (PeerPathCore.probe_round_loop0 cap start n now 0#i32 s acts false)
      (fun out => Stable guard before out.2.1) := by
  unfold PeerPathCore.probe_round_loop0
  refine indexed_loop cap _ (fun _ data => Stable guard before data.1) _ ?_ _ _
    (start_index cap capNonnegative) h
  rintro i ⟨st, actions, any⟩ range inv
  simp only [PeerPathCore.probe_round_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro idx _
    refine ensures_bind (ensures_any _) ?_
    intro len _
    simp only [max_in_flight, bind_ok]
    split
    · exact (ensures_ok _ _).mpr inv
    · refine ensures_bind (ping_stable before st now idx actions inv) ?_
      rintro ⟨sent, next, emitted⟩ hNext
      refine ensures_bind (ensures_any _) ?_
      intro sentAny _
      exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hNext)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem round_frame {guard : Prop} (before : Option netaddr.SocketAddr)
    (s : PeerPathCore) (now : I64) (acts : Pion.Array PathAction) (h : Stable guard before s) :
    Ensures (s.probe_round now acts) (fun out => Stable guard before out.2.1) := by
  unfold PeerPathCore.probe_round
  refine ensures_bind (length_ensures s.endpoints) ?_
  intro cap capLen
  split
  · exact (ensures_ok _ _).mpr h
  · refine ensures_bind (p := Stable guard before) ?_ ?_
    · split <;> exact (ensures_ok _ _).mpr h
    · intro st stFrame
      refine ensures_bind (round_loop_frame before cap st.probe_cursor cap now st acts
        (by omega) stFrame) ?_
      rintro ⟨_, out, emitted, sent⟩ stable
      exact (ensures_ok _ _).mpr stable

private theorem cmm_mark_loop_frame {guard : Prop} (before : Option netaddr.SocketAddr)
    (cap : I32) (s : PeerPathCore) (eps : Pion.Array netaddr.SocketAddr)
    (nonneg : 0 ≤ cap.val) (h : Stable guard before s) :
    Ensures (PeerPathCore.on_call_me_maybe_loop0 cap eps 0#i32 s)
      (fun out => Stable guard before out.2) := by
  unfold PeerPathCore.on_call_me_maybe_loop0
  refine indexed_loop cap _ (fun _ st => Stable guard before st) _ ?_ _ _
    (start_index cap nonneg) h
  intro i st range inv
  simp only [PeerPathCore.on_call_me_maybe_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (ensures_any _) ?_
    intro advertised _
    refine ensures_bind (ensures_any _) ?_
    intro listed _
    refine ensures_bind (stable_set before st _ _ inv) ?_
    intro updated hUpdated
    exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hUpdated)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem cmm_upsert_loop_frame {guard : Prop} (before : Option netaddr.SocketAddr)
    (cap : I32) (s : PeerPathCore) (eps : Pion.Array netaddr.SocketAddr)
    (nonneg : 0 ≤ cap.val) (h : Stable guard before s) :
    Ensures (PeerPathCore.on_call_me_maybe_loop1 cap eps 0#i32 s)
      (fun out => Stable guard before out.2) := by
  unfold PeerPathCore.on_call_me_maybe_loop1
  refine indexed_loop cap _ (fun _ st => Stable guard before st) _ ?_ _ _
    (start_index cap nonneg) h
  intro i st range inv
  simp only [PeerPathCore.on_call_me_maybe_loop1.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (ensures_any _) ?_
    intro linkLocal _
    refine ensures_bind (p := Stable guard before) ?_ ?_
    · split
      · simpa only [Aeneas.Std.bind_pure] using upsert_stable before st ep false true (-1)#i64 inv
      · exact (ensures_ok _ _).mpr inv
    · intro updated hUpdated
      exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hUpdated)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem cmm_rearm_loop_frame {guard : Prop} (before : Option netaddr.SocketAddr)
    (cap : I32) (s : PeerPathCore) (nonneg : 0 ≤ cap.val) (h : Stable guard before s) :
    Ensures (PeerPathCore.on_call_me_maybe_loop2 cap 0#i32 s)
      (fun out => Stable guard before out.2) := by
  unfold PeerPathCore.on_call_me_maybe_loop2
  refine indexed_loop cap _ (fun _ st => Stable guard before st) _ ?_ _ _
    (start_index cap nonneg) h
  intro i st range inv
  simp only [PeerPathCore.on_call_me_maybe_loop2.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (stable_set before st _ _ inv) ?_
    intro updated hUpdated
    exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hUpdated)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

/-- CallMeMaybe may preserve or withdraw a best path, and preserves both table limits. -/
theorem cmm_no_promotion (s : PeerPathCore) (now : I64) (via : Bool)
    (eps : Pion.Array netaddr.SocketAddr) (acts : Pion.Array PathAction) :
    Ensures (s.on_call_me_maybe now via eps acts) (fun out =>
      (Bounded s → Bounded out.1) ∧ (out.1.best = s.best ∨ out.1.best = none)) := by
  cases via
  · rw [cmm_requires_derp, ensures_ok]
    exact ⟨id, Or.inl rfl⟩
  · unfold PeerPathCore.on_call_me_maybe
    simp only [Bool.not_true, Bool.false_eq_true, ↓reduceIte]
    refine ensures_bind (length_ensures s.endpoints) ?_
    intro cap len
    refine ensures_bind (cmm_mark_loop_frame (guard := Bounded s) s.best cap s eps (by omega) ⟨id, rfl⟩) ?_
    rintro ⟨_, marked⟩ hm
    refine ensures_bind (prune_frame marked now) ?_
    intro pruned hp
    refine ensures_bind (length_ensures eps) ?_
    intro num numLen
    refine ensures_bind (cmm_upsert_loop_frame pruned.best num pruned eps
      (by omega) ⟨hp.1 ∘ hm.1, rfl⟩) ?_
    rintro ⟨_, added⟩ ha
    refine ensures_bind (ensures_any _) ?_
    intro window _
    cases window
    · exact (ensures_ok _ _).mpr ⟨ha.1, by rw [ha.2, ← hm.2]; exact hp.2⟩
    · refine ensures_bind (length_ensures added.endpoints) ?_
      intro limit limitLen
      refine ensures_bind (cmm_rearm_loop_frame pruned.best limit _ (by omega) ha) ?_
      rintro ⟨_, rearmed⟩ hr
      refine ensures_bind (round_frame pruned.best rearmed now acts hr) ?_
      rintro ⟨_, out, emitted⟩ ho
      exact (ensures_ok _ _).mpr ⟨ho.1, by rw [ho.2, ← hm.2]; exact hp.2⟩

private theorem netmap_clear_loop (s : PeerPathCore) (cap : I32)
    (eps : Pion.Array netaddr.SocketAddr) (nonneg : 0 ≤ cap.val) :
    Ensures (PeerPathCore.on_netmap_loop0 cap eps 0#i32 s) (fun out => Stable (Bounded s) s.best out.2) := by
  unfold PeerPathCore.on_netmap_loop0
  refine indexed_loop cap _ (fun _ st => Stable (Bounded s) s.best st) _ ?_ _ _
    (start_index cap nonneg) ⟨id, rfl⟩
  intro i st range inv
  simp only [PeerPathCore.on_netmap_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (ensures_any _) ?_
    intro listed _
    refine ensures_bind (stable_set s.best st _ _ inv) ?_
    intro updated hUpdated
    exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hUpdated)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem netmap_upsert_loop (s : PeerPathCore) (cap : I32)
    (eps : Pion.Array netaddr.SocketAddr) (nonneg : 0 ≤ cap.val) :
    Ensures (PeerPathCore.on_netmap_loop1 cap eps 0#i32 s) (fun out => Stable (Bounded s) s.best out.2) := by
  unfold PeerPathCore.on_netmap_loop1
  refine indexed_loop cap _ (fun _ st => Stable (Bounded s) s.best st) _ ?_ _ _
    (start_index cap nonneg) ⟨id, rfl⟩
  intro i st range inv
  simp only [PeerPathCore.on_netmap_loop1.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (upsert_stable s.best st ep true false (-1)#i64 inv) ?_
    intro updated state
    exact (ensures_ok _ _).mpr (continue_unchanged cap i range more state)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem netmap_frame (s : PeerPathCore) (now : I64)
    (eps : Pion.Array netaddr.SocketAddr) :
    Ensures (s.on_netmap now eps) (fun out =>
      (Bounded s → Bounded out) ∧ (out.best = s.best ∨ out.best = none)) := by
  unfold PeerPathCore.on_netmap
  refine ensures_bind (length_ensures s.endpoints) ?_
  intro cap len
  refine ensures_bind (netmap_clear_loop s cap eps (by omega)) ?_
  rintro ⟨_, cleared⟩ clearedBound
  refine ensures_bind (prune_frame cleared now) ?_
  intro pruned hp
  refine ensures_bind (length_ensures eps) ?_
  intro n nLen
  refine ensures_bind (netmap_upsert_loop pruned n eps (by omega)) ?_
  rintro ⟨_, out⟩ hout
  exact (ensures_ok _ _).mpr ⟨hout.1 ∘ hp.1 ∘ clearedBound.1, by
    rw [hout.2, ← clearedBound.2]
    exact hp.2⟩

private theorem generation_loop (s : PeerPathCore) (cap : I32)
    (nonneg : 0 ≤ cap.val) :
    Ensures (PeerPathCore.on_network_generation_loop0 cap 0#i32 s) (fun out => Stable (Bounded s) s.best out.2) := by
  unfold PeerPathCore.on_network_generation_loop0
  refine indexed_loop cap _ (fun _ st => Stable (Bounded s) s.best st) _ ?_ _ _
    (start_index cap nonneg) ⟨id, rfl⟩
  intro i st range inv
  simp only [PeerPathCore.on_network_generation_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro ep _
    refine ensures_bind (stable_set s.best st _ _ inv) ?_
    intro updated hUpdated
    exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hUpdated)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem generation_frame (s : PeerPathCore) (gen : I32) :
    Ensures (s.on_network_generation gen) (fun out =>
      (Bounded s → Bounded out) ∧ (out.best = s.best ∨ out.best = none)) := by
  unfold PeerPathCore.on_network_generation
  split
  · exact (ensures_ok _ _).mpr ⟨id, Or.inl rfl⟩
  · refine ensures_bind (length_ensures s.endpoints) ?_
    intro cap len
    refine ensures_bind (generation_loop _ cap (by omega)) ?_
    rintro ⟨_, out⟩ hout
    exact (ensures_ok _ _).mpr ⟨fun h => hout.1 ⟨by simp, h.2⟩, Or.inr hout.2⟩

private def TxQueueFrame (s out : PeerPathCore) : Prop :=
  (Bounded s → Bounded out) ∧ out.best = s.best ∧ out.in_flight = s.in_flight

private theorem add_tx_loop (s : PeerPathCore) (cap : I32) (ids : Pion.Array Pion.Bytes)
    (nonneg : 0 ≤ cap.val) :
    Ensures (PeerPathCore.add_tx_ids_loop0 cap ids 0#i32 s)
      (fun out => match out with | .inl st => TxQueueFrame s st | .inr (_, st) => TxQueueFrame s st) := by
  unfold PeerPathCore.add_tx_ids_loop0
  refine indexed_loop cap _ (fun _ st => TxQueueFrame s st) _ ?_ _ _
    (start_index cap nonneg) ⟨id, rfl, rfl⟩
  intro i st range inv
  simp only [PeerPathCore.add_tx_ids_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro bytes _
    refine ensures_bind (ensures_any _) ?_
    intro len _
    simp only [max_in_flight, bind_ok]
    split
    · exact (ensures_ok _ _).mpr inv
    · refine ensures_bind (ensures_any (tx_from_bytes bytes)) ?_
      intro decoded _
      refine ensures_bind (p := TxQueueFrame s) ?_ ?_
      · cases decoded with
        | none => exact (ensures_ok _ _).mpr inv
        | some id =>
          refine ensures_bind (ensures_any _) ?_
          intro queued _
          refine ensures_bind (ensures_any _) ?_
          intro add _
          cases add <;> exact (ensures_ok _ _).mpr inv
      · intro added hAdded
        exact (ensures_ok _ _).mpr (continue_unchanged cap i range more hAdded)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem add_tx_frame (s : PeerPathCore) (ids : Pion.Array Pion.Bytes) :
    Ensures (s.add_tx_ids ids) (TxQueueFrame s) := by
  unfold PeerPathCore.add_tx_ids
  refine ensures_bind (length_ensures ids) ?_
  intro cap len
  refine ensures_bind (add_tx_loop s cap ids (by omega)) ?_
  rintro (out | ⟨_, out⟩) bounded <;> exact (ensures_ok _ _).mpr bounded

private theorem recv_ping_frame (s : PeerPathCore) (now : I64) (via : RxVia)
    (src : netaddr.SocketAddr) (packet : Pion.Bytes) (acts : Pion.Array PathAction) :
    Ensures (s.on_rx_ping now via src packet acts) (fun out => Stable (Bounded s) s.best out.1) := by
  unfold PeerPathCore.on_rx_ping
  refine ensures_bind (ensures_any _) ?_
  intro decoded _
  cases decoded with
  | none => exact (ensures_ok _ _).mpr ⟨id, rfl⟩
  | some tx =>
    cases via with
    | Udp =>
      refine ensures_bind (upsert_frame s src false false now) ?_
      intro added ha
      refine ensures_bind (ensures_any _) ?_
      intro data _
      exact (ensures_ok _ _).mpr ha
    | Derp region =>
      dsimp only
      split
      · refine ensures_bind (ensures_any _) ?_
        intro data _
        exact (ensures_ok _ _).mpr ⟨id, rfl⟩
      · exact (ensures_ok _ _).mpr ⟨id, rfl⟩

private theorem ping_addr_frame (s : PeerPathCore) (now : I64) (addr : netaddr.SocketAddr)
    (acts : Pion.Array PathAction) :
    Ensures (s.ping_addr now addr acts) (fun out => Stable (Bounded s) s.best out.1) := by
  unfold PeerPathCore.ping_addr
  refine ensures_bind (ensures_any _) ?_
  intro idx _
  split
  · refine ensures_bind (ping_endpoint_frame s now idx acts) ?_
    rintro ⟨_, out, emitted⟩ hout
    exact (ensures_ok _ _).mpr hout
  · exact (ensures_ok _ _).mpr ⟨id, rfl⟩

private theorem pending_loop_frame (cap start n : I32) (now : I64)
    (s : PeerPathCore) (acts : Pion.Array PathAction) (capNonneg : 0 ≤ cap.val) :
    Ensures (PeerPathCore.probe_pending_cmm_loop0 cap start n now 0#i32 s acts)
      (fun out => Stable (Bounded s) s.best out.2.1) := by
  unfold PeerPathCore.probe_pending_cmm_loop0
  refine indexed_loop cap _ (fun _ data => Stable (Bounded s) s.best data.1) _ ?_ _ _
    (start_index cap capNonneg) ⟨id, rfl⟩
  rintro i ⟨st, actions⟩ range inv
  simp only [PeerPathCore.probe_pending_cmm_loop0.body]
  by_cases more : i < cap
  · rw [ite_eq_left more]
    refine ensures_bind (ensures_any _) ?_
    intro idx _
    refine ensures_bind (ensures_any _) ?_
    intro len _
    simp only [max_in_flight, bind_ok]
    split
    · exact (ensures_ok _ _).mpr inv
    · refine ensures_bind (ensures_any _) ?_
      intro ep _
      refine ensures_bind (p := fun out : PeerPathCore × Pion.Array PathAction => Stable (Bounded s) s.best out.1) ?_ ?_
      · split
        · refine ensures_bind (ping_stable s.best st now idx actions inv) ?_
          rintro ⟨_, out, emitted⟩ hOut
          exact (ensures_ok _ _).mpr hOut
        · exact (ensures_ok _ _).mpr inv
      · rintro ⟨out, emitted⟩ bOut
        exact (ensures_ok _ _).mpr (continue_unchanged cap i range more bOut)
  · rw [ite_eq_right more, ensures_ok]
    exact inv

private theorem pending_frame (s : PeerPathCore) (now : I64)
    (acts : Pion.Array PathAction) :
    Ensures (s.probe_pending_cmm now acts) (fun out => Stable (Bounded s) s.best out.1) := by
  unfold PeerPathCore.probe_pending_cmm
  refine ensures_bind (length_ensures s.endpoints) ?_
  intro cap capLen
  split
  · exact (ensures_ok _ _).mpr ⟨id, rfl⟩
  · refine ensures_bind (p := Stable (Bounded s) s.best) ?_ ?_
    · split <;> exact (ensures_ok _ _).mpr ⟨id, rfl⟩
    · intro st stBound
      refine ensures_bind (pending_loop_frame cap st.probe_cursor cap now st acts
        (by omega)) ?_
      rintro ⟨_, out, emitted⟩ bounded
      exact (ensures_ok _ _).mpr ⟨bounded.1 ∘ stBound.1, bounded.2.trans stBound.2⟩

private theorem full_ping_frame (s : PeerPathCore) (now : I64) (cmm : Bool)
    (acts : Pion.Array PathAction) :
    Ensures (s.full_ping now cmm acts) (fun out => (Bounded s → Bounded out.1) ∧
      (out.1.best = s.best ∨ out.1.best = none)) := by
  unfold PeerPathCore.full_ping
  refine ensures_bind (prune_frame _ now) ?_
  intro pruned hp
  refine ensures_bind (round_frame (guard := Bounded s) pruned.best pruned now acts ⟨hp.1, rfl⟩) ?_
  rintro ⟨sent, probed, emitted⟩ hProbed
  refine ensures_bind (ensures_any _) ?_
  intro any _
  refine ensures_bind (p := Stable (Bounded s) pruned.best) ?_ ?_
  · cases any <;> exact (ensures_ok _ _).mpr hProbed
  · intro out hout
    have best : out.best = s.best ∨ out.best = none := by rw [hout.2]; exact hp.2
    split <;> exact (ensures_ok _ _).mpr ⟨hout.1, best⟩

private theorem tick_frame (s : PeerPathCore) (now : I64) (acts : Pion.Array PathAction) :
    Ensures (s.on_tick now acts) (fun out => (Bounded s → Bounded out.1) ∧
      (out.1.best = s.best ∨ out.1.best = none)) := by
  unfold PeerPathCore.on_tick
  refine ensures_bind (ensures_any _) ?_
  intro pending _
  refine ensures_bind (ensures_any _) ?_
  intro window _
  refine ensures_bind
    (p := fun out : PeerPathCore × Pion.Array PathAction => Stable (Bounded s) s.best out.1) ?_ ?_
  · cases window
    · exact (ensures_ok _ _).mpr ⟨id, rfl⟩
    · refine ensures_bind (pending_frame s now acts) ?_
      rintro ⟨out, emitted⟩ hout
      exact (ensures_ok _ _).mpr hout
  · rintro ⟨st, actions⟩ unst
    refine ensures_bind (ensures_any _) ?_
    intro active _
    cases active
    · exact (ensures_ok _ _).mpr ⟨unst.1, Or.inl unst.2⟩
    · refine ensures_bind
        (p := fun out : PeerPathCore × Pion.Array PathAction => Stable (Bounded s) s.best out.1) ?_ ?_
      · split
        · refine ensures_bind (ping_addr_frame st now _ actions) ?_
          rintro ⟨out, emitted⟩ hout
          exact (ensures_ok _ _).mpr ⟨hout.1 ∘ unst.1, hout.2.trans unst.2⟩
        · exact (ensures_ok _ _).mpr unst
      · rintro ⟨probed, emitted⟩ hProbed
        refine ensures_bind (ensures_any _) ?_
        intro wanted _
        cases wanted
        · exact (ensures_ok _ _).mpr ⟨hProbed.1, Or.inl hProbed.2⟩
        · refine ensures_bind (full_ping_frame probed now true emitted) ?_
          rintro ⟨out, final⟩ hout
          exact (ensures_ok _ _).mpr ⟨hout.1 ∘ hProbed.1, by rw [← hProbed.2]; exact hout.2⟩

/-- A newly initialized core satisfies both capacity limits. -/
theorem new_bounded (timings : Timings) : Ensures (PeerPathCore.new timings) Bounded := by
  simp [PeerPathCore.new, no_path_status, Bounded]

/-- A step may keep or clear its best path, or choose the target of a matching
UDP Pong in the pre-step in-flight table. -/
def StepBest (s : PeerPathCore) (ev : PathEvent) (out : PeerPathCore) : Prop :=
  out.best = s.best ∨ out.best = none ∨
    ∃ outer packet claimed tx ping, ev = .RxPong .Udp outer packet claimed ∧
      tx_from_bytes packet = ok (some tx) ∧ ping ∈ s.in_flight.val ∧
      ping.tx = tx ∧ out.best = some ping.«to»

private theorem step_frame (s : PeerPathCore) (nowMs : I64) (ev : PathEvent)
    (ids : Pion.Array Pion.Bytes) :
    Ensures (s.step nowMs ev ids) (fun out => (Bounded s → Bounded out.2) ∧ StepBest s ev out.2) := by
  unfold PeerPathCore.step
  refine ensures_bind (add_tx_frame s ids) ?_
  intro withIds hIds
  refine ensures_bind (expire_frame _ _) ?_
  intro active hActive
  have bounded : Bounded s → Bounded active := hActive.1 ∘ hIds.1
  have oldBest : active.best = s.best ∨ active.best = none := by
    rw [← hIds.2.1]
    exact hActive.2.1
  have pending : active.in_flight.val ⊆ s.in_flight.val := by
    rw [← hIds.2.2]
    exact hActive.2.2
  have safe (out : PeerPathCore) (h : out.best = active.best ∨ out.best = none) :
      StepBest s ev out := by
    rcases h with keep | clear
    · rcases oldBest with old | empty
      · exact Or.inl (keep.trans old)
      · exact Or.inr (Or.inl (keep.trans empty))
    · exact Or.inr (Or.inl clear)
  refine ensures_bind (p := fun out : PeerPathCore × Pion.Array PathAction =>
    (Bounded s → Bounded out.1) ∧ StepBest s ev out.1) ?_ ?_
  · let now := if nowMs < withIds.clock_ms then withIds.clock_ms else nowMs
    let acts := Pion.Array.ofList ([] : List PathAction)
    cases ev with
    | Tick =>
      refine ensures_bind (tick_frame active now acts) ?_
      rintro ⟨out, emitted⟩ hout
      exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out hout.2⟩
    | NetworkGeneration gen =>
      refine ensures_bind (generation_frame active gen) ?_
      intro out hout
      exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out hout.2⟩
    | SetDerpRegion region =>
      exact (ensures_ok _ _).mpr ⟨bounded, safe _ (Or.inl rfl)⟩
    | EndpointsFromNetmap eps =>
      refine ensures_bind (netmap_frame active now eps) ?_
      intro out hout
      exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out hout.2⟩
    | RxPing via src tx =>
      refine ensures_bind (recv_ping_frame active now via src tx acts) ?_
      rintro ⟨out, emitted⟩ hout
      exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out (Or.inl hout.2)⟩
    | RxPong via src tx claimed =>
      refine ensures_bind (ensures_record (active.on_rx_pong now via src tx)) ?_
      intro out run
      apply (ensures_ok _ _).mpr
      refine ⟨fun h => (pong_bounded active now via src tx (bounded h)).holds out run, ?_⟩
      cases via with
      | Derp region =>
        exact safe out (Or.inl ((pong_derp_no_promotion active now region src tx).holds out run))
      | Udp =>
        by_cases keep : out.best = active.best
        · exact safe out (Or.inl keep)
        · obtain ⟨id, ping, decoded, mem, matched, selected⟩ :=
            pong_best_target active out now .Udp src tx run keep
          exact Or.inr (Or.inr ⟨src, tx, claimed, id, ping, rfl, decoded, pending mem,
            matched, selected⟩)
    | RxCallMeMaybe derp eps =>
      refine ensures_bind (cmm_no_promotion active now derp eps acts) ?_
      rintro ⟨out, emitted⟩ hout
      exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out hout.2⟩
    | RxWireGuardData src =>
      change Ensures (match active.best with
        | .some _ => ok (active, acts)
        | .none => do
          let (out, emitted) ← active.ping_addr now src acts
          ok (out, emitted)) _
      cases active.best
      · refine ensures_bind (ping_addr_frame active now src acts) ?_
        rintro ⟨out, emitted⟩ hout
        exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out (Or.inl hout.2)⟩
      · exact (ensures_ok _ _).mpr ⟨bounded, safe active (Or.inl rfl)⟩
    | TxActivity =>
      let activeTx := { active with last_tx_ms := now }
      change Ensures (match active.best with
        | .some _ => ok (activeTx, acts)
        | .none => do
          let (out, emitted) ← activeTx.full_ping now true acts
          ok (out, emitted)) _
      cases active.best
      · refine ensures_bind (full_ping_frame activeTx now true acts) ?_
        rintro ⟨out, emitted⟩ hout
        exact (ensures_ok _ _).mpr ⟨hout.1 ∘ bounded, safe out hout.2⟩
      · exact (ensures_ok _ _).mpr ⟨bounded, safe _ (Or.inl rfl)⟩
  · rintro ⟨out, emitted⟩ hout
    refine ensures_bind (ensures_any _) ?_
    intro status _
    refine ensures_bind (ensures_any _) ?_
    intro same _
    cases same <;> exact (ensures_ok _ _).mpr hout

/-- Every successful step preserves the in-flight and endpoint caps for every event. -/
theorem step_bounded (s : PeerPathCore) (nowMs : I64) (ev : PathEvent)
    (ids : Pion.Array Pion.Bytes) (h : Bounded s) :
    Ensures (s.step nowMs ev ids) (fun out => Bounded out.2) :=
  (step_frame s nowMs ev ids).weaken (fun _ frame => frame.1 h)

/-- Across all events, a new direct path must come from a matching UDP Pong. -/
theorem step_best_safety (s : PeerPathCore) (nowMs : I64) (ev : PathEvent)
    (ids : Pion.Array Pion.Bytes) :
    Ensures (s.step nowMs ev ids) (fun out => StepBest s ev out.2) :=
  (step_frame s nowMs ev ids).weaken (fun _ frame => frame.2)

end DiscoProofs
