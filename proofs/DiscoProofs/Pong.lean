import DiscoProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open disco

namespace DiscoProofs

local instance : DecidableEq TxId := fun a b =>
  decidable_of_iff (a.hi = b.hi ∧ a.lo = b.lo) (by cases a; cases b; simp)

private theorem tx_eq_spec (a b : TxId) :
    tx_eq a b = ok (decide (a = b)) := by
  classical
  cases a
  cases b
  simp only [tx_eq]
  congr 2 <;> apply Bool.eq_iff_iff.mpr <;> simp

private theorem find_tx_hit (a : Pion.Array SentPing) (tx : TxId) :
    Ensures (find_tx a tx) (fun i => i.val < 0 ∨
      ∃ e, a.val[i.val.toNat]? = some e ∧ e.tx = tx) := by
  unfold find_tx
  refine ensures_bind (length_ensures a) ?_
  intro cap capEq
  refine ensures_bind (p := fun r => match r with
    | .inl i => ∃ e, a.val[i.val.toNat]? = some e ∧ e.tx = tx
    | .inr _ => True) ?_ ?_
  · unfold find_tx_loop0
    refine ensures_loop _ (fun i => 0 ≤ i.val)
      (fun i => (cap.val - i.val).toNat) _ ?_ _ (by decide)
    intro i lo
    unfold find_tx_loop0.body
    split
    · rename_i hi
      have hiVal : i.val < cap.val := hi
      refine ensures_bind (get_ensures a i) ?_
      intro e he
      classical
      simp only [tx_eq_spec]
      by_cases matchId : e.tx = tx
      · simp [matchId, he.2.2]
      · have inc := succ_i32 i lo (lt_of_lt_of_le hiVal (i32_max cap))
        simp only [matchId, decide_false, bind_ok, Bool.false_eq_true, ↓reduceIte, ensures_ok]
        exact ⟨by omega, by omega⟩
    · simp
  · intro r hr
    cases r with
    | inl i => simpa using Or.inr (a := i.val < 0) hr
    | inr i => simp

private theorem find_tx_absent (a : Pion.Array SentPing) (tx : TxId)
    (limit : a.val.length ≤ 2147483647)
    (absent : ∀ e ∈ a.val, e.tx ≠ tx) : find_tx a tx = ok (-1)#i32 := by
  have loopDone (cap i : I32) (capEq : cap.val = a.val.length) (lo : 0 ≤ i.val) :
      ∃ j, find_tx_loop0 cap a tx i = ok (.inr j) := by
    induction fuel : (cap.val - i.val).toNat using Nat.strong_induction_on generalizing i with
    | ind n ih =>
      by_cases hi : i < cap
      · have hiVal : i.val < cap.val := hi
        have small : i.val < a.val.length := by omega
        have inc := succ_i32 i lo (lt_of_lt_of_le hiVal (i32_max cap))
        obtain ⟨j, next⟩ := ih (cap.val - (Pion.I32.add i 1#i32).val).toNat (by omega)
          (Pion.I32.add i 1#i32) (by omega) rfl
        let e := a.val[i.val.toNat]'(by omega)
        have getEq : a.get i = ok e := by
          simp [Pion.Array.get, Pion.listGet, Pion.inBounds, lo, small, e, List.get_eq_getElem]
        have neq : e.tx ≠ tx := absent e (List.getElem_mem (by omega))
        refine ⟨j, ?_⟩
        classical
        conv_lhs => unfold find_tx_loop0; rw [loop.eq_1]
        simpa [find_tx_loop0, find_tx_loop0.body, hi, getEq, tx_eq_spec, neq] using next
      · refine ⟨i, ?_⟩
        conv_lhs => unfold find_tx_loop0; rw [loop.eq_1]
        simp [find_tx_loop0.body, hi]
  let cap := I32.ofIntCore a.val.length ⟨by simp [IScalarTy.numBits], by
    simp [IScalarTy.numBits]; omega⟩
  have capEq : cap.val = a.val.length := by simp [cap]
  obtain ⟨j, hj⟩ := loopDone cap 0#i32 capEq (by decide)
  have lenEq : a.length = ok cap := by simp [Pion.Array.length, Pion.lengthOf, limit, cap]
  simp [find_tx, lenEq, hj]

private theorem promote_spec (s : PeerPathCore) (now : I64) (target : netaddr.SocketAddr)
    (rtt : I32) : Ensures (s.promote now target rtt) (fun out =>
      (out.best = s.best ∨ out.best = some target) ∧
      out.in_flight = s.in_flight ∧ out.endpoints = s.endpoints) := by
  unfold PeerPathCore.promote
  refine ensures_bind (ensures_any _) ?_
  intro untrusted _
  refine ensures_bind (ensures_any _) ?_
  intro better _
  refine ensures_bind (p := fun (mid : PeerPathCore) =>
    (mid.best = s.best ∨ mid.best = some target) ∧
      mid.in_flight = s.in_flight ∧ mid.endpoints = s.endpoints) ?_ ?_
  · cases better <;> simp
  · intro mid hm
    refine ensures_bind (ensures_any (is_best mid.best target)) ?_
    intro best _
    cases best <;> simpa using hm

/-- A successful change of the selected path is bound to the decoded transaction
and its original probe target. -/
theorem pong_best_target (s out : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes)
    (run : s.on_rx_pong now via source packet = ok out) (changed : out.best ≠ s.best) :
    ∃ tx e, tx_from_bytes packet = ok (some tx) ∧ e ∈ s.in_flight.val ∧
      e.tx = tx ∧ out.best = some e.«to» := by
  have post : Ensures (s.on_rx_pong now via source packet) (fun out =>
      out.best = s.best ∨
        ∃ tx e, tx_from_bytes packet = ok (some tx) ∧ e ∈ s.in_flight.val ∧
          e.tx = tx ∧ out.best = some e.«to») := by
    unfold PeerPathCore.on_rx_pong
    refine ensures_bind (ensures_record (tx_from_bytes packet)) ?_
    intro decoded eq
    cases decoded with
    | none => simp
    | some tx =>
      refine ensures_bind (find_tx_hit _ _) ?_
      intro i hi
      by_cases neg : i < 0#i32
      · simp [neg]
      · simp only [neg, ↓reduceIte]
        refine ensures_bind (get_ensures _ _) ?_
        intro e he
        have txMatches : e.tx = tx := by
          obtain h | ⟨entry, mem, h⟩ := hi
          · exact (neg h).elim
          · exact Option.some.inj (mem.symm.trans he.2.2) ▸ h
        refine ensures_bind (ensures_any _) ?_
        intro n _
        refine ensures_bind (p := fun (mid : PeerPathCore) => mid.best = s.best) ?_ ?_
        · split
          · refine ensures_bind (ensures_any _) ?_
            simp
          · simp
        · intro mid keep
          have bestAfterPop : ({ mid with in_flight := mid.in_flight.pop.2 } : PeerPathCore).best
              = s.best := keep
          refine ensures_bind (ensures_any _) ?_
          intro direct _
          refine ensures_bind (ensures_any _) ?_
          intro eligible _
          cases eligible
          · exact (ensures_ok _ _).mpr (Or.inl keep)
          · refine ensures_bind (promote_spec _ _ _ _) ?_
            intro after verified
            apply (ensures_ok _ _).mpr
            rcases verified.1 with unchanged | selected
            · exact Or.inl (unchanged.trans bestAfterPop)
            · exact Or.inr ⟨tx, e, eq, List.mem_of_getElem? he.2.2, txMatches, selected⟩
  exact (post.holds out run).resolve_left changed

/-- Replies without a matching in-flight transaction are side-effect-free. -/
theorem pong_missing_tx (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) (tx : TxId)
    (decoded : tx_from_bytes packet = ok (some tx))
    (limit : s.in_flight.val.length ≤ 2147483647)
    (absent : ∀ e ∈ s.in_flight.val, e.tx ≠ tx) :
    s.on_rx_pong now via source packet = ok s := by
  simp [PeerPathCore.on_rx_pong, decoded, find_tx_absent _ _ limit absent]

private def removeMatched (a : Pion.Array SentPing) (i : I32) : Result (Pion.Array SentPing) := do
  let n ← a.length
  let last := Pion.I32.sub n 1#i32
  let swapped ← if i ≠ last then a.swap i last else ok a
  ok swapped.pop.2

private theorem removal_spec (a : Pion.Array SentPing) (i : I32) (hit : SentPing)
    (getHit : a.val[i.val.toNat]? = some hit) (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    Ensures (removeMatched a i) (fun after =>
      after.val.length = a.val.length - 1 ∧
      ((a.val.map Pt.disco.SentPing.tx).Nodup → ∀ e ∈ after.val, e.tx ≠ hit.tx)) := by
  unfold removeMatched
  refine ensures_bind (length_ensures _) ?_
  intro n nEq
  have nPos : 0 < n.val := by omega
  let last := Pion.I32.sub n 1#i32
  have lastVal : last.val = n.val - 1 := pred_i32 n nPos (i32_max n)
  have lastNat : last.val.toNat = a.val.length - 1 := by omega
  have lastLt : last.val.toNat < a.val.length := by omega
  have hitLt : i.val.toNat < a.val.length := by omega
  have uniqueAt (unique : (a.val.map Pt.disco.SentPing.tx).Nodup) (k : Nat) (e : SentPing)
      (entry : a.val[k]? = some e) (sameTx : e.tx = hit.tx) : k = i.val.toNat := by
    apply (unique.eq_of_getElem?_eq (i := i.val.toNat) (j := k) (by simpa using hitLt)
      (by simp [List.getElem?_map, getHit, entry, sameTx])).symm
  refine ensures_bind (p := fun (swapped : Pion.Array SentPing) =>
    swapped.val.length = a.val.length ∧
      ((a.val.map Pt.disco.SentPing.tx).Nodup → ∀ k < last.val.toNat, ∀ e,
        swapped.val[k]? = some e → e.tx ≠ hit.tx)) ?_ ?_
  · change Ensures (if i ≠ last then a.swap i last else ok a) _
    by_cases same : i = last
    · rw [ite_eq_right (not_not.mpr same)]
      apply (ensures_ok _ _).mpr
      refine ⟨rfl, ?_⟩
      intro unique k kLt e entry tx
      have eq := uniqueAt unique k e entry tx
      rw [same] at eq
      omega
    · rw [ite_eq_left same]
      unfold Pion.Array.swap Pion.listSwap
      simp only [Aeneas.Std.bind_assoc, bind_ok]
      refine ensures_bind (get_ensures a i) ?_
      intro e he
      refine ensures_bind (get_ensures a last) ?_
      intro endEntry endRead
      have eq : e = hit := Option.some.inj (he.2.2.symm.trans getHit)
      have ne : i.val.toNat ≠ last.val.toNat := by
        intro h
        apply same
        apply IScalar.val_eq_imp
        omega
      subst e
      apply (ensures_ok _ _).mpr
      refine ⟨by simp, ?_⟩
      intro unique k kLt e entry sameTx
      change ((a.val.set i.val.toNat endEntry).set last.val.toNat hit)[k]? = some e at entry
      rw [List.getElem?_set_ne (Nat.ne_of_gt kLt)] at entry
      by_cases atHit : k = i.val.toNat
      · subst k
        rw [List.getElem?_set_self hitLt] at entry
        have eEq := Option.some.inj entry
        exact ne (uniqueAt unique last.val.toNat e (eEq ▸ endRead.2.2) sameTx).symm
      · rw [List.getElem?_set_ne (Ne.symm atHit)] at entry
        exact atHit (uniqueAt unique k e entry sameTx)
  · intro swapped ⟨len, kept⟩
    apply (ensures_ok _ _).mpr
    refine ⟨by simp [len], ?_⟩
    intro nodup e membership
    obtain ⟨k, hk, entry⟩ := List.mem_iff_getElem.mp membership
    have kLt : k < last.val.toNat := by simpa [Pion.Array.pop, len, lastNat] using hk
    have valid : k < swapped.val.length := by omega
    exact kept nodup k kLt e
      ((List.getElem?_eq_getElem valid).trans (congrArg some (by simpa using entry)))

private def finishPong (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (e : SentPing) : Result PeerPathCore := do
  let direct ← match via with
    | .Udp => match source with
      | .some _ => ok true
      | .none => ok false
    | .Derp _ => ok false
  let hit ← if direct then
      let i ← find_endpoint s.endpoints e.«to»
      ok (decide (i ≥ 0#i32))
    else ok false
  if hit then
    let elapsed := Pion.I64.sub now e.at_ms
    let rtt := if elapsed > 3600000#i64 then 3600000#i32 else Pion.I64.to_int elapsed
    let out ← s.promote now e.«to» rtt
    ok out
  else ok s

private theorem pong_factor (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) :
    s.on_rx_pong now via source packet = (do
      let decoded ← tx_from_bytes packet
      match decoded with
      | .none => ok s
      | .some tx =>
        let i ← find_tx s.in_flight tx
        if i < 0#i32 then ok s else
          let e ← s.in_flight.get i
          let remaining ← removeMatched s.in_flight i
          finishPong {s with in_flight := remaining} now via source e) := by
  unfold PeerPathCore.on_rx_pong removeMatched finishPong
  simp only [Aeneas.Std.bind_assoc, Aeneas.Std.bind_pure, bind_ok]
  refine congrArg (Aeneas.Std.bind (tx_from_bytes packet)) ?_
  funext decoded
  cases decoded with
  | none => rfl
  | some tx =>
    refine congrArg (Aeneas.Std.bind (find_tx s.in_flight tx)) ?_
    funext i
    by_cases miss : i < 0#i32
    · simp [miss]
    · simp only [miss, ↓reduceIte]
      refine congrArg (Aeneas.Std.bind (s.in_flight.get i)) ?_
      funext e
      refine congrArg (Aeneas.Std.bind s.in_flight.length) ?_
      funext n
      by_cases same : i = Pion.I32.sub n 1#i32
      · simp only [ite_eq_right (not_not.mpr same), bind_ok]
        rfl
      · simp only [ite_eq_left same, Aeneas.Std.bind_assoc, bind_ok]
        rfl

/-- Receiving a Pong over DERP preserves the best path even when it consumes a probe. -/
theorem pong_derp_no_promotion (s : PeerPathCore) (now : I64) (region : I32)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) :
    Ensures (s.on_rx_pong now (.Derp region) source packet) (fun out => out.best = s.best) := by
  rw [pong_factor]
  refine ensures_bind (ensures_any _) ?_
  intro decoded _
  cases decoded with
  | none => exact (ensures_ok _ _).mpr rfl
  | some tx =>
    refine ensures_bind (ensures_any _) ?_
    intro i _
    split
    · exact (ensures_ok _ _).mpr rfl
    · refine ensures_bind (ensures_any _) ?_
      intro e _
      refine ensures_bind (ensures_any _) ?_
      intro remaining _
      simp [finishPong]

private theorem finish_frame (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (e : SentPing) :
    Ensures (finishPong s now via source e) (fun out =>
      out.in_flight = s.in_flight ∧ out.endpoints = s.endpoints) := by
  unfold finishPong
  refine ensures_bind (ensures_any _) ?_
  intro direct _
  refine ensures_bind (ensures_any _) ?_
  intro eligible _
  cases eligible
  · exact (ensures_ok _ _).mpr ⟨rfl, rfl⟩
  · refine ensures_bind (promote_spec _ _ _ _) ?_
    intro out h
    exact (ensures_ok _ _).mpr h.2

private theorem pong_tables (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) :
    Ensures (s.on_rx_pong now via source packet) (fun out =>
      out.endpoints = s.endpoints ∧ (out = s ∨
        out.in_flight.val.length = s.in_flight.val.length - 1 ∧
        ∃ t, tx_from_bytes packet = ok (some t) ∧
          ((s.in_flight.val.map Pt.disco.SentPing.tx).Nodup → ∀ e ∈ out.in_flight.val, e.tx ≠ t))) := by
  rw [pong_factor]
  refine ensures_bind (ensures_record (tx_from_bytes packet)) ?_
  intro decoded h
  cases decoded with
  | none => simp
  | some tx =>
    refine ensures_bind (find_tx_hit _ _) ?_
    intro i hi
    by_cases miss : i < 0#i32
    · simp [miss]
    · simp only [miss, ↓reduceIte]
      refine ensures_bind (get_ensures _ _) ?_
      intro e he
      have id : e.tx = tx := by
        obtain h | ⟨other, indexEq, matched⟩ := hi
        · exact (miss h).elim
        · exact Option.some.inj (indexEq.symm.trans he.2.2) ▸ matched
      refine ensures_bind (removal_spec _ _ _ he.2.2 he.1 he.2.1) ?_
      intro remaining spec
      refine (finish_frame _ _ _ _ _).weaken ?_
      intro out ⟨flight, eps⟩
      exact ⟨eps, Or.inr ⟨by rw [flight]; exact spec.1, tx, h, by
        rw [flight, ← id]
        exact spec.2⟩⟩

theorem pong_bounded (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) (bounded : Bounded s) :
    Ensures (s.on_rx_pong now via source packet) Bounded := by
  refine (pong_tables s now via source packet).weaken ?_
  rintro out ⟨eps, unchanged | ⟨flight, _⟩⟩
  · exact unchanged.symm ▸ bounded
  · exact ⟨by rw [flight]; exact Nat.sub_le _ _ |>.trans bounded.1,
      by rw [eps]; exact bounded.2⟩

private theorem pong_hit_shrinks (s : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) (tx : TxId) (i : I32)
    (decoded : tx_from_bytes packet = ok (some tx))
    (lookup : find_tx s.in_flight tx = ok i) (hit : 0 ≤ i.val) :
    Ensures (s.on_rx_pong now via source packet) (fun out =>
      out.in_flight.val.length < s.in_flight.val.length) := by
  rw [pong_factor]
  simp only [decoded, lookup, bind_ok]
  have nonnegative : ¬ i < 0#i32 := by change ¬ i.val < 0; omega
  rw [ite_eq_right nonnegative]
  refine ensures_bind (get_ensures _ _) ?_
  intro e he
  refine ensures_bind (removal_spec _ _ _ he.2.2 he.1 he.2.1) ?_
  intro remaining size
  refine (finish_frame _ _ _ _ _).weaken ?_
  intro out ⟨flight, _⟩
  change out.in_flight = remaining at flight
  rw [flight, size.1]
  have inBounds := he.2.1
  omega

private theorem pong_consumes_changed (s out : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) (tx : TxId)
    (decoded : tx_from_bytes packet = ok (some tx))
    (run : s.on_rx_pong now via source packet = ok out)
    (matched : out ≠ s) (unique : (s.in_flight.val.map Pt.disco.SentPing.tx).Nodup) :
    ∀ e ∈ out.in_flight.val, e.tx ≠ tx := by
  obtain ⟨_, unchanged | ⟨_, t, h, consumed⟩⟩ := (pong_tables s now via source packet).holds out run
  · exact (matched unchanged).elim
  · have id : t = tx := by
      have spec : tx_from_bytes packet ⦃ fun v => v = some tx ⦄ := by
        rw [decoded]
        simp [WP.spec_ok]
      rw [h] at spec
      have eq : (some t : Option TxId) = some tx := by simpa [WP.spec_ok] using spec
      exact Option.some.inj eq
    exact id ▸ consumed unique

/-- On a hit, swap-pop removes the matching ID from a table with distinct IDs. -/
theorem pong_consumes_tx (s out : PeerPathCore) (now : I64) (via : RxVia)
    (source : Option netaddr.SocketAddr) (packet : Pion.Bytes) (tx : TxId) (i : I32)
    (decoded : tx_from_bytes packet = ok (some tx))
    (lookup : find_tx s.in_flight tx = ok i) (hit : 0 ≤ i.val)
    (run : s.on_rx_pong now via source packet = ok out)
    (unique : (s.in_flight.val.map Pt.disco.SentPing.tx).Nodup) :
    ∀ e ∈ out.in_flight.val, e.tx ≠ tx := by
  have shrunk := (pong_hit_shrinks s now via source packet tx i decoded lookup hit).holds out run
  have changed : out ≠ s := by intro eq; subst out; exact (Nat.lt_irrefl _) shrunk
  exact pong_consumes_changed s out now via source packet tx decoded run changed unique

/-- A claimed source cannot become the new path without a matching probe to that address. -/
theorem pong_unprobed_source (s out : PeerPathCore) (now : I64) (via : RxVia)
    (outer : Option netaddr.SocketAddr) (packet : Pion.Bytes) (claimed : netaddr.SocketAddr)
    (run : s.on_rx_pong now via outer packet = ok out)
    (changed : out.best ≠ s.best)
    (unprobed : ∀ e ∈ s.in_flight.val, tx_from_bytes packet = ok (some e.tx) → e.«to» ≠ claimed) :
    out.best ≠ some claimed := by
  obtain ⟨tx, e, decoded, pending, id, selected⟩ := pong_best_target s out now via outer packet run changed
  intro selectedClaim
  apply unprobed e pending (by simpa only [id] using decoded)
  exact Option.some.inj (selected.symm.trans selectedClaim)

/-- The decoded Pong payload address is ignored by the path step. -/
theorem pong_payload_independent (s : PeerPathCore) (now : I64) (via : RxVia)
    (outer : Option netaddr.SocketAddr) (packet : Pion.Bytes) (first second : netaddr.SocketAddr)
    (ids : Pion.Array Pion.Bytes) :
    s.step now (.RxPong via outer packet first) ids =
      s.step now (.RxPong via outer packet second) ids := by
  rfl

/-- An immediate replay leaves the entire state, including the selection tuple, unchanged. -/
theorem pong_replay (s out : PeerPathCore) (now again : I64) (via viaAgain : RxVia)
    (source sourceAgain : Option netaddr.SocketAddr) (packet : Pion.Bytes) (tx : TxId) (i : I32)
    (decoded : tx_from_bytes packet = ok (some tx))
    (run : s.on_rx_pong now via source packet = ok out)
    (lookup : find_tx s.in_flight tx = ok i) (hit : 0 ≤ i.val)
    (unique : (s.in_flight.val.map Pt.disco.SentPing.tx).Nodup)
    (bounded : Bounded s) :
    out.on_rx_pong again viaAgain sourceAgain packet = ok out := by
  have bound := (pong_bounded s now via source packet bounded).holds out run
  exact pong_missing_tx out again viaAgain sourceAgain packet tx decoded
    (bound.1.trans (by decide)) (pong_consumes_tx s out now via source packet tx i decoded lookup hit run unique)

end DiscoProofs
