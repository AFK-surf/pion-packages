import ProofSupport

open Aeneas Aeneas.Std Result
open sqlite_verify_core

namespace SqliteProofs

theorem tx_journal_overwrite_fence (state next : TxJournalSm) (event : TxJournalEvent)
    (h : next_tx_journal state event = ok (.Ok (next, some .WriteDirtyPages))) :
    ∃ mode, state = .TxSyncingJournal mode ∧ event = .TxJournalSynced ∧
      next = .TxWritingMain mode := by
  cases state <;> cases event <;> simp_all [next_tx_journal]

theorem tx_journal_finalize_fence (state next : TxJournalSm) (event : TxJournalEvent)
    (mode : JournalMode)
    (h : next_tx_journal state event = ok (.Ok (next, some (.FinalizeJournal mode)))) :
    state = .TxSyncingMain mode ∧ event = .MainSynced ∧ next = .TxFinalizing mode := by
  cases state <;> cases event <;> simp_all [next_tx_journal]
  exact h.1.symm.trans (congrArg TxJournalSm.TxFinalizing h.2)

theorem tx_journal_commit_fence (state : TxJournalSm) (event : TxJournalEvent)
    (h : next_tx_journal state event = ok (.Ok (.TxCommitted, none))) :
    ∃ mode, state = .TxSyncingFinalization mode ∧ event = .FinalizationSynced := by
  cases state <;> cases event <;> simp_all [next_tx_journal]

/-- Page numbers may range over any finite set. Absent pages describe file
    length changes. A shared hot flag governs the entire recovery. -/
def PageSnapshot (Page : Type) := Page → Option Pion.ImmBytes

def JournalImages {Page : Type} (old disk : PageSnapshot Page)
    (images : Page → RollbackImage) : Prop :=
  ∀ p, match images p with
    | .UnchangedPage => disk p = old p
    | .BeforeImage bytes => old p = some bytes
    | .AppendedPage => old p = none

/-- Durability guarantees of successful driver completions. Before journal
    sync only old images can survive and the main file remains untouched.
    After journal sync and before main sync, logged main pages can contain
    arbitrary bytes. During finalization a surviving journal is either still
    fully replayable or cold. DELETE and TRUNCATE must not expose a replayable
    reachable. For PERSIST the decoded header must be the original header or
    invalid even when only part of the zeroing persisted. -/
def TxCrash {Page : Type} (state : TxJournalSm)
    (old new disk : PageSnapshot Page) (hot : Bool)
    (images : Page → RollbackImage) : Prop :=
  match state with
  | .TxClean _ | .TxRecordingOld _ | .TxSyncingJournal _ =>
      disk = old ∧ (hot = true → JournalImages old disk images)
  | .TxWritingMain _ | .TxSyncingMain _ =>
      hot = true ∧ JournalImages old disk images
  | .TxFinalizing _ | .TxSyncingFinalization _ =>
      disk = new ∧ (hot = true → JournalImages old disk images)
  | .TxCommitted => disk = new ∧ hot = false

private theorem recover_hot {Page : Type} {old disk : PageSnapshot Page}
    {images : Page → RollbackImage} (h : JournalImages old disk images) :
    ∀ p, recover_rollback_journal true (disk p) (images p) = ok (old p) := by
  intro p
  specialize h p
  cases e : images p <;> rw [e] at h <;> simp [recover_rollback_journal, h]

/-- The disjunction is outside the pointwise equality, so every page
    recovers to the same transaction snapshot. -/
theorem rollback_journal_crash_atomic {Page : Type} (state : TxJournalSm)
    (old new disk : PageSnapshot Page) (hot : Bool) (images : Page → RollbackImage)
    (h : TxCrash state old new disk hot images) :
    (∀ p, recover_rollback_journal hot (disk p) (images p) = ok (old p)) ∨
    (∀ p, recover_rollback_journal hot (disk p) (images p) = ok (new p)) := by
  cases state <;> simp only [TxCrash] at h
  all_goals rcases h with ⟨hm, hj⟩
  case TxWritingMain | TxSyncingMain =>
    subst hot
    exact Or.inl (recover_hot hj)
  case TxCommitted =>
    subst disk hot
    exact Or.inr (fun _ => rfl)
  case TxClean | TxRecordingOld | TxSyncingJournal =>
    subst disk
    cases hot
    · exact Or.inl (fun _ => rfl)
    · exact Or.inl (recover_hot (hj rfl))
  case TxFinalizing | TxSyncingFinalization =>
    subst disk
    cases hot
    · exact Or.inr (fun _ => rfl)
    · exact Or.inl (recover_hot (hj rfl))

inductive MainDurability
  | original | writing | durable

inductive JournalDurability
  | cold | recording | hot | finalizing (mode : JournalMode)

structure TxDurability where
  main : MainDurability
  journal : JournalDurability

/-- Each rule is one successful completion reported by the I/O driver. The
    journal sync makes all before-images durable. Finalizing changes the file
    or its directory entry, and only the matching sync makes that durable. -/
inductive CompletedIo :
    Option TxIoOp → TxDurability → TxJournalEvent → TxDurability → Prop
  | begin : CompletedIo none ⟨.original, .cold⟩ .TxBegin ⟨.original, .cold⟩
  | writeOld :
      CompletedIo (some .WriteOldImages) ⟨.original, .cold⟩
        .OldImagesWritten ⟨.original, .recording⟩
  | syncJournal :
      CompletedIo (some .TxSyncJournal) ⟨.original, .recording⟩
        .TxJournalSynced ⟨.original, .hot⟩
  | writeMain :
      CompletedIo (some .WriteDirtyPages) ⟨.original, .hot⟩
        .DirtyPagesWritten ⟨.writing, .hot⟩
  | syncMain :
      CompletedIo (some .SyncMain) ⟨.writing, .hot⟩
        .MainSynced ⟨.durable, .hot⟩
  | finalize (mode : JournalMode) :
      CompletedIo (some (.FinalizeJournal mode)) ⟨.durable, .hot⟩
        .JournalFinalized ⟨.durable, .finalizing mode⟩
  | syncFinalization (mode : JournalMode) :
      CompletedIo (some (.SyncDirOrJournal mode)) ⟨.durable, .finalizing mode⟩
        .FinalizationSynced ⟨.durable, .cold⟩

inductive TxPrefix : TxJournalSm → Option TxIoOp → TxDurability → Prop
  | start (mode : JournalMode) : TxPrefix (.TxClean mode) none ⟨.original, .cold⟩
  | step {state next : TxJournalSm} {pending emitted : Option TxIoOp}
      {before after : TxDurability} {event : TxJournalEvent}
      (reachable : TxPrefix state pending before)
      (completion : CompletedIo pending before event after)
      (io : next_tx_journal state event = ok (.Ok (next, emitted))) :
      TxPrefix next emitted after

/-- Crash observations include effects of the operation in progress even
    without a successful completion event. -/
def crashDurability (disk : TxDurability) (pending : Option TxIoOp) : TxDurability :=
  match pending with
  | some .WriteOldImages => { disk with journal := .recording }
  | some .WriteDirtyPages => { disk with main := .writing }
  | some (.FinalizeJournal mode) => { disk with journal := .finalizing mode }
  | _ => disk

def CrashObservation {Page : Type} (atCrash : TxDurability)
    (old new disk : PageSnapshot Page) (intended visible : Page → RollbackImage) (hot : Bool) : Prop :=
  (match atCrash.main with
    | .original => disk = old
    | .writing => ∀ p, intended p = .UnchangedPage → disk p = old p
    | .durable => disk = new) ∧
  (match atCrash.journal with
    | .cold => hot = false
    | .recording => hot = true → JournalImages old old visible
    | .hot => hot = true ∧ visible = intended
    | .finalizing _ => hot = true → visible = intended)

private def expectedIo : TxJournalSm → Option TxIoOp × TxDurability
  | .TxClean _ => (none, ⟨.original, .cold⟩)
  | .TxRecordingOld _ => (some .WriteOldImages, ⟨.original, .cold⟩)
  | .TxSyncingJournal _ => (some .TxSyncJournal, ⟨.original, .recording⟩)
  | .TxWritingMain _ => (some .WriteDirtyPages, ⟨.original, .hot⟩)
  | .TxSyncingMain _ => (some .SyncMain, ⟨.writing, .hot⟩)
  | .TxFinalizing mode => (some (.FinalizeJournal mode), ⟨.durable, .hot⟩)
  | .TxSyncingFinalization mode => (some (.SyncDirOrJournal mode), ⟨.durable, .finalizing mode⟩)
  | .TxCommitted => (none, ⟨.durable, .cold⟩)

private theorem prefix_expected {state : TxJournalSm} {pending : Option TxIoOp}
    {disk : TxDurability} (reachable : TxPrefix state pending disk) :
    (pending, disk) = expectedIo state := by
  induction reachable with
  | start mode => rfl
  | @step state next pending emitted before after event _ completion io ih =>
    cases state <;> simp only [expectedIo, Prod.mk.injEq] at ih
    all_goals obtain ⟨rfl, rfl⟩ := ih
    all_goals cases completion
    all_goals simp only [next_tx_journal, Result.ok.injEq, Pion.Res.Ok.injEq, Prod.mk.injEq] at io
    all_goals obtain ⟨rfl, rfl⟩ := io
    all_goals rfl

/-- Every reachable prefix of the extracted machine, including a crash during its
    emitted I/O operation, satisfies the recovery precondition. -/
theorem tx_prefix_crash {Page : Type} {state : TxJournalSm} {pending : Option TxIoOp}
    {before : TxDurability} (reachable : TxPrefix state pending before)
    (old new disk : PageSnapshot Page) (intended visible : Page → RollbackImage)
    (hot : Bool) (hUndo : JournalImages old new intended)
    (hCrash : CrashObservation (crashDurability before pending) old new disk intended visible hot) :
    TxCrash state old new disk hot visible := by
  have expected := prefix_expected reachable
  cases state <;> simp only [expectedIo, Prod.mk.injEq] at expected
  all_goals obtain ⟨rfl, rfl⟩ := expected
  all_goals simp only [crashDurability, CrashObservation, TxCrash] at hCrash ⊢
  case TxClean =>
    exact ⟨hCrash.1, fun h => by simp_all⟩
  case TxRecordingOld | TxSyncingJournal =>
    obtain ⟨rfl, h⟩ := hCrash
    exact ⟨rfl, h⟩
  case TxWritingMain | TxSyncingMain =>
    obtain ⟨hMain, hh, rfl⟩ := hCrash
    refine ⟨hh, fun p => ?_⟩
    specialize hUndo p
    specialize hMain p
    cases e : visible p <;> rw [e] at hUndo hMain
    · exact hMain rfl
    · exact hUndo
    · exact hUndo
  case TxFinalizing | TxSyncingFinalization =>
    obtain ⟨rfl, hh⟩ := hCrash
    refine ⟨rfl, fun h => ?_⟩
    rw [hh h]
    exact hUndo
  case TxCommitted => exact hCrash

theorem tx_prefix_recovery_atomic {Page : Type} {state : TxJournalSm} {pending : Option TxIoOp}
    {before : TxDurability} (reachable : TxPrefix state pending before)
    (old new disk : PageSnapshot Page) (intended visible : Page → RollbackImage)
    (hot : Bool) (hUndo : JournalImages old new intended)
    (hCrash : CrashObservation (crashDurability before pending) old new disk intended visible hot) :
    (∀ p, recover_rollback_journal hot (disk p) (visible p) = ok (old p)) ∨
    (∀ p, recover_rollback_journal hot (disk p) (visible p) = ok (new p)) :=
  rollback_journal_crash_atomic state old new disk hot visible
    (tx_prefix_crash reachable old new disk intended visible hot hUndo hCrash)

end SqliteProofs
