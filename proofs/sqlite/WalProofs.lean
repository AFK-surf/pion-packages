import ProofSupport

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

/-- The newest frame for a page in a prefix, independent of the main file. -/
def walPage (frames : List WalFrame) (page : U32) : Option U64 :=
  (frames.reverse.find? fun frame => frame.pgno == page).map Pt.sqlite_verify_core.WalFrame.version

private theorem walPage_snoc (frames : List WalFrame) (frame : WalFrame) (page : U32) :
    walPage (frames ++ [frame]) page =
      if frame.pgno = page then some frame.version else walPage frames page := by
  by_cases h : frame.pgno = page
  · simp [walPage, List.reverse_append, h]
  · have hb : (frame.pgno == page) = false := beq_eq_false_iff_ne.mpr h
    simp [walPage, List.reverse_append, h, hb]

private theorem resolve_loop (frames : Pion.Array WalFrame) (page : U32) (cursor : I32)
    (hle : cursor.val ≤ frames.val.length) :
    Spec (wal_resolve_page_loop0 frames page cursor)
      (fun out => match out with
        | .inl v => v = walPage (frames.val.take cursor.val.toNat) page ∧ ∃ u, v = some u
        | .inr _ => walPage (frames.val.take cursor.val.toNat) page = none) := by
  unfold wal_resolve_page_loop0
  refine spec_loop _ (fun i : I32 => i.val ≤ frames.val.length ∧
      walPage (frames.val.take i.val.toNat) page = walPage (frames.val.take cursor.val.toNat) page)
    (fun i => i.val.toNat) _ ?_ _ ⟨hle, rfl⟩
  intro i ⟨hi, heq⟩
  unfold wal_resolve_page_loop0.body
  by_cases hn : i > 0#i32
  · rw [ite_eq_left hn]
    change 0 < i.val at hn
    let prev := Pion.I32.sub i 1#i32
    have hm := i32_max i
    have hp : prev.val = i.val - 1 :=
      i32_sub _ _ (by change -2147483648 ≤ i.val - 1; omega)
        (by change i.val - 1 ≤ _; omega)
    have hpn : prev.val.toNat + 1 = i.val.toNat := by omega
    have hidx : prev.val.toNat < frames.val.length := by omega
    dsimp only
    rw [show frames.get (Pion.I32.sub i 1#i32) = _ from array_get frames prev (by omega) hidx, bind_ok]
    rw [← hpn, List.take_succ_eq_append_getElem hidx, walPage_snoc] at heq
    split
    · rename_i hpg
      exact ⟨_, rfl, ⟨by simpa [hpg] using heq, _, rfl⟩⟩
    · rename_i hpg
      refine ⟨.cont prev, rfl, ⟨by omega, ?_⟩, by omega⟩
      rw [ite_eq_right hpg] at heq
      exact heq
  · rw [ite_eq_right hn]
    change ¬ 0 < i.val at hn
    have hz : i.val.toNat = 0 := by omega
    exact ⟨_, rfl, by simpa [hz, walPage] using heq.symm⟩

/-- Read the newest page in the intersection of the snapshot, committed
    and physically present prefixes. A missing page falls back to main. -/
theorem wal_resolve_page_prefix (frames : Pion.Array WalFrame) (mx last : I32)
    (page : U32) (main : Option U64) (hsize : frames.val.length ≤ 2147483647) :
    wal_resolve_page frames mx last page main =
      ok ((walPage (frames.val.take (min mx.val.toNat last.val.toNat)) page).or main) := by
  unfold wal_resolve_page
  obtain ⟨count, hc, hcv⟩ := array_length_fits frames hsize
  rw [hc, bind_ok]
  let visible := if mx < last then mx else last
  let cursor := if visible < count then visible else count
  have hv : visible.val.toNat = min mx.val.toNat last.val.toNat := by
    unfold visible
    split
    · rename_i hl
      change mx.val < last.val at hl
      omega
    · rename_i hl
      change ¬ mx.val < last.val at hl
      omega
  have hcur : cursor.val.toNat = min visible.val.toNat frames.val.length := by
    unfold cursor
    split
    · rename_i hl
      change visible.val < count.val at hl
      omega
    · rename_i hl
      change ¬ visible.val < count.val at hl
      omega
  have hbound : cursor.val ≤ frames.val.length := by
    unfold cursor
    split
    · rename_i hl
      change visible.val < count.val at hl
      omega
    · exact hcv.le
  have htake : frames.val.take cursor.val.toNat =
      frames.val.take (min mx.val.toNat last.val.toNat) := by
    rw [hcur, hv]
    by_cases hs : min mx.val.toNat last.val.toNat ≤ frames.val.length
    · rw [Nat.min_eq_left hs]
    · rw [Nat.min_eq_right (by omega), List.take_of_length_le (by omega), List.take_of_length_le (by omega)]
  obtain ⟨out, hout, hp⟩ := resolve_loop frames page cursor hbound
  change (do
    let r ← wal_resolve_page_loop0 frames page cursor
    match r with | .inl v => ok v | .inr _ => ok main) = _
  rw [hout, ← htake]
  cases out with
  | inl v =>
    obtain ⟨u, rfl⟩ := hp.2
    rw [← hp.1]
    rw [bind_tc_ok]
    rfl
  | inr _ =>
    change walPage (frames.val.take cursor.val.toNat) page = none at hp
    rw [hp]
    rw [bind_tc_ok]
    rfl

/-- Frame number of the last complete commit, or zero if there was none. -/
def walLastCommit (frames : List WalFrame) : Nat :=
  frames.length - (frames.reverse.takeWhile fun frame => !frame.commits).length

private theorem lastCommit_append (frames : List WalFrame) (frame : WalFrame) :
    walLastCommit (frames ++ [frame]) =
      if frame.commits then frames.length + 1 else walLastCommit frames := by
  cases h : frame.commits <;> simp [walLastCommit, List.reverse_append, h]

private theorem lastCommit_le (frames : List WalFrame) : walLastCommit frames ≤ frames.length :=
  Nat.sub_le _ _

/-- A history starts at the empty WAL and only grows by successful extracted appends. -/
inductive WalReachable : Pion.Array WalFrame → I32 → Prop where
  | empty : WalReachable (Pion.Array.ofList []) 0#i32
  | append : WalReachable frames last →
      wal_append_frame frames last frame = ok (.Ok (next, nextLast)) →
      WalReachable next nextLast

private theorem append_properties (frames next : Pion.Array WalFrame) (last nextLast : I32)
    (frame : WalFrame) (h : wal_append_frame frames last frame = ok (.Ok (next, nextLast))) :
    next.val = frames.val ++ [frame] ∧ next.val.length ≤ 2147483647 ∧
      nextLast.val = if frame.commits then (next.val.length : Int) else last.val := by
  unfold wal_append_frame at h
  obtain ⟨count, hc, hcv⟩ := array_length_fits frames (by
    unfold Pion.Array.length Pion.lengthOf at h
    split at h
    · assumption
    · simp at h)
  rw [hc, bind_ok] at h
  split at h
  · simp at h
  · rename_i hg
    simp only [Bool.or_eq_true, beq_iff_eq, decide_eq_true_eq, not_or, not_lt] at hg
    have hb := i32_max count
    have hn : count.val < 2147483647 := by
      by_contra he
      exact hg.1.2 (IScalar.eq_of_val_eq (by change count.val = 2147483647; omega))
    have hp : (Pion.I32.add count 1#i32).val = count.val + 1 :=
      add_i32 _ _ (by change 0 ≤ count.val + 1; omega) (by change count.val + 1 ≤ _; omega)
    obtain ⟨hnext, hlast⟩ := Prod.mk.inj (Pion.Res.Ok.inj (Result.ok_injective h))
    rw [← hnext, ← hlast]
    simp only [Pion.Array.copy, Pion.Array.push, List.length_append, List.length_singleton]
    refine ⟨trivial, by omega, ?_⟩
    split <;> omega

theorem wal_reachable_commit_boundary {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) :
    frames.val.length ≤ 2147483647 ∧ last.val = walLastCommit frames.val := by
  induction h with
  | empty => exact ⟨by decide, rfl⟩
  | @append frames last frame next nextLast _ hstep ih =>
    obtain ⟨heq, hsize, hc⟩ := append_properties frames next last nextLast frame hstep
    refine ⟨hsize, ?_⟩
    rw [hc, heq, lastCommit_append]
    split <;> simp [ih.2]

private theorem commit_bounds {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) : 0 ≤ last.val ∧ last.val ≤ frames.val.length := by
  rw [(wal_reachable_commit_boundary h).2]
  exact ⟨by omega, by have := lastCommit_le frames.val; omega⟩

theorem wal_append_preserves_snapshot {frames next : Pion.Array WalFrame} {last nextLast : I32}
    {frame : WalFrame} (h : WalReachable frames last)
    (happend : wal_append_frame frames last frame = ok (.Ok (next, nextLast)))
    (mx : I32) (hmx : mx.val ≤ last.val) (page : U32) (main : Option U64) :
    wal_resolve_page next mx nextLast page main = wal_resolve_page frames mx last page main := by
  obtain ⟨heq, hn, hcommit⟩ := append_properties frames next last nextLast frame happend
  obtain ⟨_, hb⟩ := commit_bounds h
  have hmx' : mx.val ≤ nextLast.val := by
    rw [hcommit, heq]
    simp only [List.length_append, List.length_singleton]
    split <;> omega
  rw [wal_resolve_page_prefix _ _ _ _ _ hn,
    wal_resolve_page_prefix _ _ _ _ _ (wal_reachable_commit_boundary h).1,
    Nat.min_eq_left (by omega : mx.val.toNat ≤ nextLast.val.toNat),
    Nat.min_eq_left (by omega : mx.val.toNat ≤ last.val.toNat), heq,
    List.take_append_of_le_length (by omega)]

theorem wal_uncommitted_tail_hidden {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) (mx : I32) (hmx : last.val ≤ mx.val)
    (page : U32) (main : Option U64) :
    wal_resolve_page frames mx last page main =
      ok ((walPage (frames.val.take (walLastCommit frames.val)) page).or main) := by
  obtain ⟨hsize, hc⟩ := wal_reachable_commit_boundary h
  rw [wal_resolve_page_prefix _ _ _ _ _ hsize, Nat.min_eq_right (by omega)]
  rw [hc]
  simp

private theorem wal_prefix_reachable {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) (cut : Nat) (hc : cut ≤ frames.val.length) :
    ∃ kept mark, kept.val = frames.val.take cut ∧ WalReachable kept mark := by
  induction h with
  | empty =>
    exact ⟨Pion.Array.ofList [], 0#i32, by simp, .empty⟩
  | @append frames last frame next nextLast hreach hstep ih =>
    obtain ⟨heq, _, _⟩ := append_properties frames next last nextLast frame hstep
    by_cases ht : cut ≤ frames.val.length
    · rw [heq, List.take_append_of_le_length ht]
      exact ih ht
    · have ht' : next.val.length ≤ cut := by simp [heq] at hc ⊢; omega
      exact ⟨next, nextLast, (List.take_of_length_le ht').symm, .append hreach hstep⟩

/-- Torn or missing WAL suffixes are excluded by the disk decoder. For every
    possible surviving complete-frame count, every page sees the same complete
    commit prefix, with its mark derived by replaying the extracted append. -/
theorem wal_crash_committed_prefix {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) (cut : Nat) (hc : cut ≤ frames.val.length)
    (main : U32 → Option U64) :
    ∃ kept mark, kept.val = frames.val.take cut ∧ WalReachable kept mark ∧
      ∀ page, wal_resolve_page kept mark mark page (main page) =
        ok ((walPage (frames.val.take (walLastCommit (frames.val.take cut))) page).or (main page)) := by
  obtain ⟨kept, mark, heq, hkept⟩ := wal_prefix_reachable h cut hc
  refine ⟨kept, mark, heq, hkept, fun page => ?_⟩
  rw [wal_uncommitted_tail_hidden hkept mark (by omega) page (main page), heq,
    List.take_take, Nat.min_eq_left (by have := lastCommit_le (frames.val.take cut); simp at this; omega)]

theorem wal_checkpoint_write_fenced (state next : WalCheckpoint) (event : WalCheckpointEvent)
    (durable oldest frame : I32)
    (h : next_wal_checkpoint state event durable oldest = ok (.Ok (next, some (.WalWriteFrame frame)))) :
    0 < frame.val ∧ frame.val ≤ durable.val ∧ frame.val ≤ oldest.val := by
  cases state <;> cases event <;> simp [next_wal_checkpoint] at h
  case WalReady.WalNext backfilled =>
    split at h
    · simp at h
    · rename_i hstart
      split at h
      · simp at h
      · rename_i hfence
        simp only [not_or, not_le] at hfence
        simp only [not_lt] at hstart
        obtain ⟨_, heq⟩ := Prod.mk.inj (Pion.Res.Ok.inj (Result.ok_injective h))
        injection heq with heq
        injection heq with heq
        subst frame
        have hm := i32_max durable
        obtain ⟨hd, ho⟩ := hfence
        change backfilled.val < durable.val at hd
        change backfilled.val < oldest.val at ho
        have he : (backfilled.wrapping_add 1#i32).val = backfilled.val + 1 :=
          add_i32 backfilled 1#i32 (by change 0 ≤ backfilled.val + 1; omega)
            (by change backfilled.val + 1 ≤ _; omega)
        rw [he]
        omega

/-- The database sync is emitted only after the write completion. -/
theorem wal_checkpoint_sync_follows_write (state next : WalCheckpoint) (event : WalCheckpointEvent)
    (durable oldest : I32)
    (h : next_wal_checkpoint state event durable oldest = ok (.Ok (next, some .WalSyncDatabase))) :
    ∃ frame, state = .WalWriting frame ∧ event = .WalWritten ∧ next = .WalSyncing frame := by
  cases state <;> cases event <;> simp [next_wal_checkpoint] at h
  case WalReady.WalNext backfilled =>
    split at h
    · simp at h
    · split at h <;> simp at h
  case WalWriting.WalWritten frame => exact ⟨frame, rfl, rfl, h.symm⟩

/-- A successful transition to a different ready cursor acknowledges a sync
    for precisely that frame. A checkpoint blocked by a mark may stay ready. -/
theorem wal_checkpoint_advance_follows_sync (state : WalCheckpoint) (event : WalCheckpointEvent)
    (durable oldest frame : I32)
    (h : next_wal_checkpoint state event durable oldest = ok (.Ok (.WalReady frame, none)))
    (hchanged : state ≠ .WalReady frame) :
    state = .WalSyncing frame ∧ event = .WalSynced := by
  cases state <;> cases event <;> simp [next_wal_checkpoint] at h
  case WalReady.WalNext backfilled =>
    split at h
    · simp at h
    · split at h
      · exact False.elim (hchanged ((Prod.mk.inj (Pion.Res.Ok.inj (Result.ok_injective h))).1))
      · simp at h
  case WalSyncing.WalSynced before => exact ⟨congrArg WalCheckpoint.WalSyncing h, rfl⟩

private def CheckpointTouches (frames : Pion.Array WalFrame) (io : Option WalCheckpointIo)
    (page : U32) : Prop :=
  ∃ frameNo frame, io = some (.WalWriteFrame frameNo) ∧
    frames.val[frameNo.val.toNat - 1]? = some frame ∧ frame.pgno = page

/-- An observation may occur immediately after issuing a write, before sync.
    At that observation its target page may already contain any image. All
    other pages retain their preceding value. The WAL itself stays intact. -/
inductive WalCheckpointReach (frames : Pion.Array WalFrame) (durable oldest : I32)
    (initial : U32 → Option U64) : WalCheckpoint → (U32 → Option U64) → Prop where
  | start : WalCheckpointReach frames durable oldest initial (.WalReady 0#i32) initial
  | observe : WalCheckpointReach frames durable oldest initial state oldMain →
      next_wal_checkpoint state event durable oldest = ok (.Ok (next, io)) →
      (∀ page, ¬ CheckpointTouches frames io page → newMain page = oldMain page) →
      WalCheckpointReach frames durable oldest initial next newMain

private theorem walPage_of_mem {frames : List WalFrame} {frame : WalFrame}
    (hm : frame ∈ frames) : ∃ version, walPage frames frame.pgno = some version := by
  have hmem : frame ∈ frames.reverse := by simpa using hm
  unfold walPage
  cases hfind : frames.reverse.find? (fun f => f.pgno == frame.pgno) with
  | none =>
    rw [List.find?_eq_none] at hfind
    have := hfind frame hmem
    simp at this
  | some f => exact ⟨f.version, rfl⟩

/-- Every reachable checkpoint observation, including an issued or torn write,
    has the same snapshot reads as before the checkpoint. This holds for a
    reader whose end mark is at or above the oldest protected mark and whose
    committed prefix is retained. -/
private theorem checkpoint_preserves_visible {frames : Pion.Array WalFrame} {last : I32}
    (reachable : WalReachable frames last) {durable oldest : I32}
    {initial main : U32 → Option U64} {state : WalCheckpoint}
    (h : WalCheckpointReach frames durable oldest initial state main)
    (mx : I32) (hmark : oldest.val ≤ mx.val ∨ durable.val ≤ mx.val) (hvisible : mx.val ≤ last.val)
    (pgno : U32) :
    wal_resolve_page frames mx last pgno (main pgno) =
      wal_resolve_page frames mx last pgno (initial pgno) := by
  have hsize := (wal_reachable_commit_boundary reachable).1
  induction h with
  | start => rfl
  | @observe state oldMain event next io newMain _ hstep hmem ih =>
    rw [← ih]
    by_cases ht : CheckpointTouches frames io pgno
    · obtain ⟨frameNo, frame, rfl, hidx, hpage⟩ := ht
      have ⟨hpos, hdurable, holdest⟩ := wal_checkpoint_write_fenced _ _ _ _ _ _ hstep
      have hfence : frameNo.val ≤ mx.val := hmark.elim (holdest.trans) (hdurable.trans)
      obtain ⟨hbound, hframe⟩ := List.getElem?_eq_some_iff.mp hidx
      have hx : frameNo.val.toNat - 1 < (frames.val.take mx.val.toNat).length := by
        rw [List.length_take]
        omega
      have hmem : frame ∈ frames.val.take mx.val.toNat := by
        have hx' := List.getElem_mem (l := frames.val.take mx.val.toNat) (n := frameNo.val.toNat - 1) hx
        simpa [List.getElem_take, hframe] using hx'
      obtain ⟨v, hv⟩ := walPage_of_mem hmem
      rw [hpage] at hv
      rw [wal_resolve_page_prefix _ _ _ _ _ hsize, wal_resolve_page_prefix _ _ _ _ _ hsize,
        Nat.min_eq_left (by omega : mx.val.toNat ≤ last.val.toNat), hv]
      rfl
    · rw [hmem pgno ht]

theorem wal_checkpoint_preserves_snapshot {frames : Pion.Array WalFrame} {last : I32}
    (reachable : WalReachable frames last) {durable oldest : I32}
    {initial main : U32 → Option U64} {state : WalCheckpoint}
    (h : WalCheckpointReach frames durable oldest initial state main)
    (mx : I32) (holdest : oldest.val ≤ mx.val) (hvisible : mx.val ≤ last.val) (page : U32) :
    wal_resolve_page frames mx last page (main page) =
      wal_resolve_page frames mx last page (initial page) :=
  checkpoint_preserves_visible reachable h mx (.inl holdest) hvisible page

/-- The durable WAL is retained through checkpoint I/O. If the crash decoder
    kept a prefix that includes the issued writes' durable commit fence,
    recovery after any reachable main-file observation returns the same
    committed snapshot that it would have read from the original main file. -/
theorem wal_crash_after_checkpoint {frames kept : Pion.Array WalFrame} {last mark durable oldest : I32}
    (h : WalReachable frames last) (hk : WalReachable kept mark)
    (cut : Nat) (hcut : kept.val = frames.val.take cut)
    (hdurable : durable.val ≤ mark.val) (hmark : mark.val ≤ last.val)
    {initial main : U32 → Option U64} {state : WalCheckpoint}
    (hcheckpoint : WalCheckpointReach frames durable oldest initial state main) :
    ∀ page, wal_resolve_page kept mark mark page (main page) =
      ok ((walPage (frames.val.take (walLastCommit (frames.val.take cut))) page).or (initial page)) := by
  intro page
  have hsize := (wal_reachable_commit_boundary h).1
  obtain ⟨hksize, hkc⟩ := wal_reachable_commit_boundary hk
  have hb := (commit_bounds hk).2
  have hview : ∀ file : U32 → Option U64,
      wal_resolve_page kept mark mark page (file page) =
        wal_resolve_page frames mark last page (file page) := by
    intro file
    rw [wal_resolve_page_prefix _ _ _ _ _ hksize, wal_resolve_page_prefix _ _ _ _ _ hsize,
      Nat.min_self, Nat.min_eq_left (by omega : mark.val.toNat ≤ last.val.toNat), hcut, List.take_take]
    have hc : mark.val.toNat ≤ cut := by
      rw [hcut, List.length_take] at hb
      omega
    rw [Nat.min_eq_left hc]
  rw [hview, checkpoint_preserves_visible h hcheckpoint mark (.inr hdurable) hmark,
    ← hview, wal_uncommitted_tail_hidden hk mark (by omega), hcut, List.take_take]
  rw [Nat.min_eq_left (by have := lastCommit_le (frames.val.take cut); simp at this; omega)]

private theorem walPage_split (frames : List WalFrame) (n : Nat) (page : U32) :
    walPage frames page = (walPage (frames.drop n) page).or (walPage (frames.take n) page) := by
  conv_lhs => rw [← List.take_append_drop n frames]
  simp only [walPage, List.reverse_append, List.find?_append, Option.map_or]

private theorem walPage_drop (frames : List WalFrame) {m n : Nat} (hle : m ≤ n) (page : U32) :
    walPage (frames.drop m) page =
      (walPage (frames.drop n) page).or (walPage ((frames.drop m).take (n - m)) page) := by
  rw [walPage_split (frames.drop m) (n - m), List.drop_drop, Nat.add_sub_cancel' hle]

private theorem last_commit_ge (frames : List WalFrame) (i : Nat) (frame : WalFrame)
    (hi : frames[i]? = some frame) (hc : frame.commits = true) : i + 1 ≤ walLastCommit frames := by
  induction frames using List.reverseRecOn with
  | nil => simp at hi
  | append_singleton rest last ih =>
    rw [lastCommit_append]
    by_cases hlt : i < rest.length
    · rw [List.getElem?_append_left hlt] at hi
      have := ih hi
      split <;> omega
    · obtain ⟨hb, hval⟩ := List.getElem?_eq_some_iff.mp hi
      have he : i = rest.length := by simp at hb; omega
      subst he
      simp at hval
      simp [hval, hc]

private theorem clamp_mark (safe : I32) (mark : Option I32) (h : 0 ≤ safe.val) :
    Spec (clamp_wal_mark safe mark) (fun out => 0 ≤ out.val ∧ out.val ≤ safe.val ∧
      ∀ m, mark = some m → out.val ≤ max 0 m.val) := by
  cases mark with
  | none => exact ⟨safe, rfl, h, le_rfl, by simp⟩
  | some m =>
    unfold clamp_wal_mark
    dsimp only
    split
    · rename_i hm
      change safe.val ≤ m.val at hm
      exact ⟨_, rfl, h, le_rfl, by rintro _ ⟨⟩; omega⟩
    · rename_i hm
      change ¬ safe.val ≤ m.val at hm
      split
      · exact ⟨_, rfl, by decide, h, by rintro _ ⟨⟩; exact le_max_left _ _⟩
      · rename_i hz
        change ¬ m.val < 0 at hz
        exact ⟨_, rfl, by omega, by omega, by rintro _ ⟨⟩; exact le_max_right _ _⟩

private theorem safe_loop (frames : Pion.Array WalFrame) (start : I32)
    (hle : start.val ≤ frames.val.length) :
    Spec (wal_safe_backfill_frame_loop0 frames start) (fun out => match out with
      | .inl v => 0 < v.val ∧ v.val ≤ start.val ∧
          ∃ frame, frames.val[v.val.toNat - 1]? = some frame ∧ frame.commits = true
      | .inr _ => True) := by
  unfold wal_safe_backfill_frame_loop0
  refine spec_loop _ (fun i : I32 => i.val ≤ start.val) (fun i => i.val.toNat) _ ?_ _ le_rfl
  intro i hi
  unfold wal_safe_backfill_frame_loop0.body
  by_cases hn : i > 0#i32
  · rw [ite_eq_left hn]
    change 0 < i.val at hn
    have hm := i32_max i
    have hp : (Pion.I32.sub i 1#i32).val = i.val - 1 :=
      i32_sub _ _ (by change -2147483648 ≤ i.val - 1; omega) (by change i.val - 1 ≤ _; omega)
    have hidx : (Pion.I32.sub i 1#i32).val.toNat < frames.val.length := by omega
    dsimp only
    rw [array_get frames _ (by omega) hidx, bind_ok]
    split
    · rename_i hc
      refine ⟨_, rfl, hn, hi, _, List.getElem?_eq_some_iff.mpr ⟨by omega, rfl⟩, ?_⟩
      simpa only [hp, show (i.val - 1).toNat = i.val.toNat - 1 by omega] using hc
    · exact ⟨_, rfl, by change (Pion.I32.sub i 1#i32).val ≤ _; omega,
        by change (Pion.I32.sub i 1#i32).val.toNat < _; omega⟩
  · rw [ite_eq_right hn]
    exact ⟨_, rfl, trivial⟩

/-- The backfill limit is a commit boundary inside the committed prefix. It
    stays at or below every reader mark and the concurrent writer's mark
    (negative marks count as zero). An unmarked reader forces it to zero. -/
theorem wal_safe_backfill_fenced {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) (localMark external other : Option I32) (unmarked : Bool) :
    ∃ safe, wal_safe_backfill_frame frames localMark external unmarked other = ok safe ∧
      0 ≤ safe.val ∧ safe.val ≤ walLastCommit frames.val ∧
      (∀ mark, localMark = some mark ∨ external = some mark ∨ other = some mark →
        safe.val ≤ max 0 mark.val) ∧
      (unmarked = true → safe.val = 0) ∧
      (0 < safe.val → ∃ frame, frames.val[safe.val.toNat - 1]? = some frame ∧
        frame.commits = true) := by
  obtain ⟨count, hc, hcv⟩ := array_length_fits frames (wal_reachable_commit_boundary h).1
  obtain ⟨a, ha, ha0, hac, ham⟩ := clamp_mark count localMark (by omega)
  obtain ⟨b, hb, hb0, hba, hbm⟩ := clamp_mark a external ha0
  obtain ⟨c, hcl, hc0, hcb, hcm⟩ := clamp_mark b other hb0
  let start := if unmarked then 0#i32 else c
  have hstart : 0 ≤ start.val ∧ start.val ≤ c.val ∧ (unmarked = true → start.val = 0) := by
    unfold start
    cases unmarked <;> simp [hc0]
  obtain ⟨out, hout, hp⟩ := safe_loop frames start (by omega)
  have heq : wal_safe_backfill_frame frames localMark external unmarked other =
      ok (out.elim id fun _ => 0#i32) := by
    unfold wal_safe_backfill_frame
    rw [hc, bind_ok, ha, bind_ok, hb, bind_ok, hcl, bind_ok]
    change (do
      let r ← wal_safe_backfill_frame_loop0 frames start
      match r with | .inl v => ok v | .inr _ => ok 0#i32) = _
    rw [hout]
    cases out <;> rw [bind_tc_ok] <;> rfl
  cases out with
  | inr _ =>
    exact ⟨0#i32, heq, le_rfl, Int.natCast_nonneg _, fun _ _ => le_max_left _ _, fun _ => rfl,
      fun hpos => absurd hpos (by decide)⟩
  | inl v =>
    obtain ⟨hv, hvs, frame, hf, hcommit⟩ := hp
    have hcommitted := last_commit_ge _ _ _ hf hcommit
    refine ⟨v, heq, hv.le, by omega, ?_, fun hu => ?_, fun _ => ⟨frame, hf, hcommit⟩⟩
    · rintro mark (hm | hm | hm)
      · have := ham mark hm; omega
      · have := hbm mark hm; omega
      · have := hcm mark hm; omega
    · have := hstart.2.2 hu; omega

/-- Backfilling writes a page only if its newest frame lies in the window. -/
private def backfillImage (frames : List WalFrame) (prev safe : Nat) (page : U32)
    (main : Option U64) : Option U64 :=
  if walPage (frames.drop safe) page = none then (walPage (frames.drop prev) page).or main else main

private theorem backfill_loop (frames : Pion.Array WalFrame) (prev safe : I32) (page : U32)
    (main : Option U64) (cursor : I32) (hlen : cursor.val = frames.val.length) :
    Spec (wal_backfill_page_loop0 frames page prev safe main cursor) (fun out => match out with
      | .inl v => v = backfillImage frames.val prev.val.toNat safe.val.toNat page main
      | .inr _ => walPage frames.val page = none) := by
  unfold wal_backfill_page_loop0
  refine spec_loop _ (fun i : I32 => 0 ≤ i.val ∧ i.val ≤ frames.val.length ∧
      walPage (frames.val.drop i.val.toNat) page = none)
    (fun i => i.val.toNat) _ ?_ _ ⟨by omega, by omega, by simp [hlen, walPage]⟩
  intro i ⟨h0, hi, hnone⟩
  unfold wal_backfill_page_loop0.body
  by_cases hn : i > 0#i32
  · rw [ite_eq_left hn]
    change 0 < i.val at hn
    let at_ := Pion.I32.sub i 1#i32
    have hm := i32_max i
    have hp : at_.val = i.val - 1 :=
      i32_sub _ _ (by change -2147483648 ≤ i.val - 1; omega) (by change i.val - 1 ≤ _; omega)
    have hidx : at_.val.toNat < frames.val.length := by omega
    have hhere := walPage_drop frames.val (Nat.le_succ at_.val.toNat) page
    rw [show at_.val.toNat.succ = i.val.toNat by omega, hnone, Option.none_or,
      show i.val.toNat - at_.val.toNat = 1 by omega, List.drop_eq_getElem_cons hidx,
      List.take_succ_cons, List.take_zero] at hhere
    dsimp only
    rw [show frames.get (Pion.I32.sub i 1#i32) = _ from array_get frames at_ (by omega) hidx, bind_ok]
    by_cases hpg : frames.val[at_.val.toNat].pgno = page
    · rw [ite_eq_left hpg]
      have hv : walPage (frames.val.drop at_.val.toNat) page =
          some frames.val[at_.val.toNat].version := by
        rw [List.drop_eq_getElem_cons hidx, hhere]
        simp [walPage, hpg]
      have hlater : ∀ n : I32, at_.val < n.val →
          walPage (frames.val.drop n.val.toNat) page = none := fun n hlt => by
        rw [walPage_drop _ (show i.val.toNat ≤ n.val.toNat by omega), Option.or_eq_none_iff] at hnone
        exact hnone.1
      have hearlier : ∀ n : I32, n.val ≤ at_.val →
          walPage (frames.val.drop n.val.toNat) page = some frames.val[at_.val.toNat].version :=
        fun n hge => by
          rw [walPage_drop _ (show n.val.toNat ≤ at_.val.toNat by omega), hv, Option.some_or]
      have hcond : (decide (prev ≤ at_) && decide (at_ < safe)) = true ↔
          prev.val ≤ at_.val ∧ at_.val < safe.val := by
        rw [Bool.and_eq_true, decide_eq_true_eq, decide_eq_true_eq]
        exact Iff.rfl
      refine ⟨_, rfl, ?_⟩
      change (if (decide (prev ≤ at_) && decide (at_ < safe)) = true then
        some frames.val[at_.val.toNat].version else main) = _
      unfold backfillImage
      by_cases hs : at_.val < safe.val
      · rw [ite_eq_left (hlater safe hs)]
        by_cases hpv : prev.val ≤ at_.val
        · rw [ite_eq_left (hcond.mpr ⟨hpv, hs⟩), hearlier prev hpv, Option.some_or]
        · rw [ite_eq_right (fun hc => hpv (hcond.mp hc).1), hlater prev (by omega), Option.none_or]
      · rw [ite_eq_right (fun hc => hs (hcond.mp hc).2), hearlier safe (by omega),
          ite_eq_right (by simp)]
    · rw [ite_eq_right hpg]
      refine ⟨.cont at_, rfl, ⟨by omega, by omega, ?_⟩, by omega⟩
      rw [List.drop_eq_getElem_cons hidx, hhere]
      simp [walPage, beq_eq_false_iff_ne.mpr hpg]
  · rw [ite_eq_right hn]
    change ¬ 0 < i.val at hn
    exact ⟨_, rfl, by simpa [show i.val.toNat = 0 by omega] using hnone⟩

private theorem backfill_image (frames : Pion.Array WalFrame) (prev safe : I32) (page : U32)
    (main : Option U64) (hsize : frames.val.length ≤ 2147483647) :
    wal_backfill_page frames prev safe page main =
      ok (backfillImage frames.val prev.val.toNat safe.val.toNat page main) := by
  obtain ⟨count, hc, hcv⟩ := array_length_fits frames hsize
  obtain ⟨out, hout, hp⟩ := backfill_loop frames prev safe page main count hcv
  unfold wal_backfill_page
  rw [hc, bind_ok, hout, bind_ok]
  cases out with
  | inl v => exact congrArg ok hp
  | inr _ =>
    change walPage frames.val page = none at hp
    have hdrop : ∀ n, walPage (frames.val.drop n) page = none := fun n => by
      rw [walPage_split _ n, Option.or_eq_none_iff] at hp
      exact hp.1
    simp [backfillImage, hdrop]

/-- At any point of a backfill, with any subset of the pages already written,
    a reader pinned at or above the limit sees the same page contents. -/
theorem wal_backfill_page_preserves_readers {frames : Pion.Array WalFrame} {last : I32}
    (h : WalReachable frames last) (prev safe : I32) (flushed : U32 → Prop)
    (main midMain : U32 → Option U64)
    (hflushed : ∀ page, flushed page →
      wal_backfill_page frames prev safe page (main page) = ok (midMain page))
    (hpending : ∀ page, ¬ flushed page → midMain page = main page)
    (mx : I32) (hsafe : safe.val ≤ mx.val) (hvisible : mx.val ≤ last.val) (pgno : U32) :
    wal_resolve_page frames mx last pgno (midMain pgno) =
      wal_resolve_page frames mx last pgno (main pgno) := by
  have hsize := (wal_reachable_commit_boundary h).1
  by_cases hf : flushed pgno
  · have himage := hflushed pgno hf
    rw [backfill_image _ _ _ _ _ hsize] at himage
    rw [← Result.ok_injective himage, wal_resolve_page_prefix _ _ _ _ _ hsize,
      wal_resolve_page_prefix _ _ _ _ _ hsize, Nat.min_eq_left (by omega)]
    unfold backfillImage
    split
    · rename_i hnone
      rw [walPage_drop _ (show safe.val.toNat ≤ mx.val.toNat by omega),
        Option.or_eq_none_iff] at hnone
      have hprefix := walPage_split frames.val mx.val.toNat pgno
      rw [hnone.1, Option.none_or, walPage_split frames.val prev.val.toNat] at hprefix
      rw [← hprefix]
      cases walPage (frames.val.drop prev.val.toNat) pgno <;> simp
    · rfl
  · rw [hpending pgno hf]

/-- Backfill `[0, k)`, let writers append committed frames, resume at `k`
    without rewriting earlier pages, then truncate the WAL. The main file alone
    then gives every page the contents the full WAL gave over the original. -/
theorem wal_incremental_backfill_truncate_sound {frames₁ frames₂ : Pion.Array WalFrame}
    {log : I32} (h : WalReachable frames₂ log) (tail : List WalFrame)
    (happend : frames₂.val = frames₁.val ++ tail) (hlog : log.val = frames₂.val.length)
    (k : I32) (hk : k.val ≤ frames₁.val.length)
    (main₀ main₁ main₂ : U32 → Option U64)
    (hfirst : ∀ page, wal_backfill_page frames₁ 0#i32 k page (main₀ page) = ok (main₁ page))
    (hresume : ∀ page, wal_backfill_page frames₂ k log page (main₁ page) = ok (main₂ page))
    (pgno : U32) :
    wal_resolve_page (Pion.Array.ofList []) 0#i32 0#i32 pgno (main₂ pgno) =
      wal_resolve_page frames₂ log log pgno (main₀ pgno) := by
  have hsize := (wal_reachable_commit_boundary h).1
  have hsize₁ : frames₁.val.length ≤ 2147483647 := by
    rw [happend, List.length_append] at hsize
    omega
  have h₁ := hfirst pgno
  have h₂ := hresume pgno
  rw [backfill_image _ _ _ _ _ hsize₁] at h₁
  rw [backfill_image _ _ _ _ _ hsize] at h₂
  rw [wal_resolve_page_prefix _ _ _ _ _ (by simp), wal_resolve_page_prefix _ _ _ _ _ hsize,
    ← Result.ok_injective h₂, ← Result.ok_injective h₁, Nat.min_self, Nat.min_self,
    show log.val.toNat = frames₂.val.length by omega, List.take_length, happend]
  have hjoin : ∀ front : List WalFrame, walPage (front ++ tail) pgno =
      (walPage tail pgno).or (walPage front pgno) := fun front => by
    simpa using walPage_split (front ++ tail) front.length pgno
  have hnil : walPage [] pgno = none := rfl
  simp only [backfillImage, List.drop_length, List.drop_append_of_le_length
    (show k.val.toNat ≤ frames₁.val.length by omega), hjoin, hnil,
    show (0#i32).val.toNat = 0 from rfl, List.drop_zero, List.take_zero,
    walPage_split frames₁.val k.val.toNat pgno]
  cases walPage tail pgno <;> cases walPage (frames₁.val.drop k.val.toNat) pgno <;> simp


/-- Resetting a fully backfilled WAL (`nBackfill = log`, matching `walRestartLog`)
    and appending a fresh transaction `fresh` over the backfilled main image yields
    the exact same page contents as appending `fresh` without resetting the WAL. -/
theorem wal_restart_log_preserves_pages {frames fresh combined : Pion.Array WalFrame}
    {log freshMx combMx : I32} (h : WalReachable frames log)
    (hlog : log.val = frames.val.length)
    (hfresh : freshMx.val = fresh.val.length)
    (hcomb_val : combined.val = frames.val ++ fresh.val)
    (hcomb_mx : combMx.val = combined.val.length)
    (hcomb_len : combined.val.length ≤ 2147483647)
    (main₀ main₁ : U32 → Option U64)
    (hbackfill : ∀ page, wal_backfill_page frames 0#i32 log page (main₀ page) = ok (main₁ page))
    (pgno : U32) :
    wal_resolve_page fresh freshMx freshMx pgno (main₁ pgno) =
      wal_resolve_page combined combMx combMx pgno (main₀ pgno) := by
  have hsize := (wal_reachable_commit_boundary h).1
  have hbf := hbackfill pgno
  rw [backfill_image _ _ _ _ _ hsize] at hbf
  have hfresh_len : fresh.val.length ≤ 2147483647 := by
    rw [hcomb_val, List.length_append] at hcomb_len; omega
  rw [wal_resolve_page_prefix _ _ _ _ _ hfresh_len,
    wal_resolve_page_prefix _ _ _ _ _ hcomb_len, ← Result.ok_injective hbf]
  have hjoin : walPage (frames.val ++ fresh.val) pgno =
      (walPage fresh.val pgno).or (walPage frames.val pgno) := by
    simpa using walPage_split (frames.val ++ fresh.val) frames.val.length pgno
  have hnil : walPage [] pgno = none := rfl
  simp only [backfillImage, hcomb_val, Nat.min_self,
    show freshMx.val.toNat = fresh.val.length by omega,
    show combMx.val.toNat = (frames.val ++ fresh.val).length by rw [← hcomb_val]; omega,
    show (0#i32).val.toNat = 0 from rfl, show log.val.toNat = frames.val.length by omega,
    List.take_length, List.drop_zero, List.drop_length, hnil, ↓ite_true, hjoin]
  cases walPage fresh.val pgno <;> cases walPage frames.val pgno <;> simp

end SqliteProofs
