/- Models of functions of the package `sqlite_verify_core`, kept by hand. -/
import Aeneas
import PionLean
import Pt.SqliteVerifyCore
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace sqlite_verify_core

/-- Pion struct `sqlite_verify_core::KeySplit`. -/
structure KeySplit where
  left : (_root_.Pion.Array _root_.Aeneas.Std.I64)
  divider : _root_.Aeneas.Std.I64
  right : (_root_.Pion.Array _root_.Aeneas.Std.I64)

/-- Pion `sqlite_verify_core::TextEnc`. -/
abbrev TextEnc := _root_.Pt.sqlite_verify_core.TextEnc
@[match_pattern] abbrev TextEnc.Utf8 := @_root_.Pt.sqlite_verify_core.TextEnc.Utf8
@[match_pattern] abbrev TextEnc.Utf16Le := @_root_.Pt.sqlite_verify_core.TextEnc.Utf16Le
@[match_pattern] abbrev TextEnc.Utf16Be := @_root_.Pt.sqlite_verify_core.TextEnc.Utf16Be
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.TextEnc
instance : _root_.Pion.Eq TextEnc := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::DbHeader`. -/
abbrev DbHeader := _root_.Pt.sqlite_verify_core.DbHeader
@[match_pattern] abbrev DbHeader.mk := @_root_.Pt.sqlite_verify_core.DbHeader.mk

abbrev _root_.Pt.sqlite_verify_core.LocalSpan.start := @_root_.Pt.sqlite_verify_core.LocalSpan.start_
/-- Pion `sqlite_verify_core::LocalSpan`. -/
abbrev LocalSpan := _root_.Pt.sqlite_verify_core.LocalSpan
@[match_pattern] abbrev LocalSpan.mk := @_root_.Pt.sqlite_verify_core.LocalSpan.mk

/-- Pion `sqlite_verify_core::PageLayout`. -/
abbrev PageLayout := _root_.Pt.sqlite_verify_core.PageLayout
@[match_pattern] abbrev PageLayout.mk := @_root_.Pt.sqlite_verify_core.PageLayout.mk

/-- Pion `sqlite_verify_core::FreeSpaceEdit`. -/
abbrev FreeSpaceEdit := _root_.Pt.sqlite_verify_core.FreeSpaceEdit
@[match_pattern] abbrev FreeSpaceEdit.LowerTop := @_root_.Pt.sqlite_verify_core.FreeSpaceEdit.LowerTop
@[match_pattern] abbrev FreeSpaceEdit.ShrinkBlock := @_root_.Pt.sqlite_verify_core.FreeSpaceEdit.ShrinkBlock
@[match_pattern] abbrev FreeSpaceEdit.UnlinkBlock := @_root_.Pt.sqlite_verify_core.FreeSpaceEdit.UnlinkBlock

/-- Pion `sqlite_verify_core::InsertPlan`. -/
abbrev InsertPlan := _root_.Pt.sqlite_verify_core.InsertPlan
@[match_pattern] abbrev InsertPlan.mk := @_root_.Pt.sqlite_verify_core.InsertPlan.mk

/-- Pion `sqlite_verify_core::WalFrame`. -/
abbrev WalFrame := _root_.Pt.sqlite_verify_core.WalFrame
@[match_pattern] abbrev WalFrame.mk := @_root_.Pt.sqlite_verify_core.WalFrame.mk

/-- Pion `sqlite_verify_core::SqliteError`. -/
abbrev SqliteError := _root_.Pt.sqlite_verify_core.SqliteError
@[match_pattern] abbrev SqliteError.Corrupt := @_root_.Pt.sqlite_verify_core.SqliteError.Corrupt
@[match_pattern] abbrev SqliteError.NoSpace := @_root_.Pt.sqlite_verify_core.SqliteError.NoSpace
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.SqliteError
instance : _root_.Pion.Eq SqliteError := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::IndexAffinity`. -/
abbrev IndexAffinity := _root_.Pt.sqlite_verify_core.IndexAffinity
@[match_pattern] abbrev IndexAffinity.NoAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.NoAffinity
@[match_pattern] abbrev IndexAffinity.BlobAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.BlobAffinity
@[match_pattern] abbrev IndexAffinity.TextAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.TextAffinity
@[match_pattern] abbrev IndexAffinity.NumericAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.NumericAffinity
@[match_pattern] abbrev IndexAffinity.IntegerAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.IntegerAffinity
@[match_pattern] abbrev IndexAffinity.RealAffinity := @_root_.Pt.sqlite_verify_core.IndexAffinity.RealAffinity
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.IndexAffinity
instance : _root_.Pion.Eq IndexAffinity := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::IndexCoercion`. -/
abbrev IndexCoercion := _root_.Pt.sqlite_verify_core.IndexCoercion
@[match_pattern] abbrev IndexCoercion.IndexNoCoercion := @_root_.Pt.sqlite_verify_core.IndexCoercion.IndexNoCoercion
@[match_pattern] abbrev IndexCoercion.IndexTextCoercion := @_root_.Pt.sqlite_verify_core.IndexCoercion.IndexTextCoercion
@[match_pattern] abbrev IndexCoercion.IndexNumericCoercion := @_root_.Pt.sqlite_verify_core.IndexCoercion.IndexNumericCoercion
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.IndexCoercion
instance : _root_.Pion.Eq IndexCoercion := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::Collation`. -/
abbrev Collation := _root_.Pt.sqlite_verify_core.Collation
@[match_pattern] abbrev Collation.Binary := @_root_.Pt.sqlite_verify_core.Collation.Binary
@[match_pattern] abbrev Collation.NoCase := @_root_.Pt.sqlite_verify_core.Collation.NoCase
@[match_pattern] abbrev Collation.RTrim := @_root_.Pt.sqlite_verify_core.Collation.RTrim
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.Collation
instance : _root_.Pion.Eq Collation := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::IndexPredicate`. -/
abbrev IndexPredicate := _root_.Pt.sqlite_verify_core.IndexPredicate
@[match_pattern] abbrev IndexPredicate.IndexEq := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexEq
@[match_pattern] abbrev IndexPredicate.IndexLt := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexLt
@[match_pattern] abbrev IndexPredicate.IndexLe := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexLe
@[match_pattern] abbrev IndexPredicate.IndexGt := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexGt
@[match_pattern] abbrev IndexPredicate.IndexGe := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexGe
@[match_pattern] abbrev IndexPredicate.IndexIsNull := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexIsNull
@[match_pattern] abbrev IndexPredicate.IndexUnsupported := @_root_.Pt.sqlite_verify_core.IndexPredicate.IndexUnsupported
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.IndexPredicate
instance : _root_.Pion.Eq IndexPredicate := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::JournalState`. -/
abbrev JournalState := _root_.Pt.sqlite_verify_core.JournalState
@[match_pattern] abbrev JournalState.Clean := @_root_.Pt.sqlite_verify_core.JournalState.Clean
@[match_pattern] abbrev JournalState.RecordingOld := @_root_.Pt.sqlite_verify_core.JournalState.RecordingOld
@[match_pattern] abbrev JournalState.SyncingJournal := @_root_.Pt.sqlite_verify_core.JournalState.SyncingJournal
@[match_pattern] abbrev JournalState.WritingDatabase := @_root_.Pt.sqlite_verify_core.JournalState.WritingDatabase
@[match_pattern] abbrev JournalState.SyncingDatabase := @_root_.Pt.sqlite_verify_core.JournalState.SyncingDatabase
@[match_pattern] abbrev JournalState.DeletingJournal := @_root_.Pt.sqlite_verify_core.JournalState.DeletingJournal
@[match_pattern] abbrev JournalState.Committed := @_root_.Pt.sqlite_verify_core.JournalState.Committed
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.JournalState
instance : _root_.Pion.Eq JournalState := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::JournalEvent`. -/
abbrev JournalEvent := _root_.Pt.sqlite_verify_core.JournalEvent
@[match_pattern] abbrev JournalEvent.Begin := @_root_.Pt.sqlite_verify_core.JournalEvent.Begin
@[match_pattern] abbrev JournalEvent.JournalWritten := @_root_.Pt.sqlite_verify_core.JournalEvent.JournalWritten
@[match_pattern] abbrev JournalEvent.JournalSynced := @_root_.Pt.sqlite_verify_core.JournalEvent.JournalSynced
@[match_pattern] abbrev JournalEvent.DatabaseWritten := @_root_.Pt.sqlite_verify_core.JournalEvent.DatabaseWritten
@[match_pattern] abbrev JournalEvent.DatabaseSynced := @_root_.Pt.sqlite_verify_core.JournalEvent.DatabaseSynced
@[match_pattern] abbrev JournalEvent.JournalDeleted := @_root_.Pt.sqlite_verify_core.JournalEvent.JournalDeleted
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.JournalEvent
instance : _root_.Pion.Eq JournalEvent := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::IoOp`. -/
abbrev IoOp := _root_.Pt.sqlite_verify_core.IoOp
@[match_pattern] abbrev IoOp.WriteOldImage := @_root_.Pt.sqlite_verify_core.IoOp.WriteOldImage
@[match_pattern] abbrev IoOp.SyncJournal := @_root_.Pt.sqlite_verify_core.IoOp.SyncJournal
@[match_pattern] abbrev IoOp.OverwriteDatabase := @_root_.Pt.sqlite_verify_core.IoOp.OverwriteDatabase
@[match_pattern] abbrev IoOp.SyncDatabase := @_root_.Pt.sqlite_verify_core.IoOp.SyncDatabase
@[match_pattern] abbrev IoOp.DeleteJournal := @_root_.Pt.sqlite_verify_core.IoOp.DeleteJournal
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.IoOp
instance : _root_.Pion.Eq IoOp := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::JournalMode`. -/
abbrev JournalMode := _root_.Pt.sqlite_verify_core.JournalMode
@[match_pattern] abbrev JournalMode.Delete := @_root_.Pt.sqlite_verify_core.JournalMode.Delete
@[match_pattern] abbrev JournalMode.Truncate := @_root_.Pt.sqlite_verify_core.JournalMode.Truncate
@[match_pattern] abbrev JournalMode.Persist := @_root_.Pt.sqlite_verify_core.JournalMode.Persist
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.JournalMode
instance : _root_.Pion.Eq JournalMode := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::TxJournalSm`. -/
abbrev TxJournalSm := _root_.Pt.sqlite_verify_core.TxJournalSm
@[match_pattern] abbrev TxJournalSm.TxClean := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxClean
@[match_pattern] abbrev TxJournalSm.TxRecordingOld := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxRecordingOld
@[match_pattern] abbrev TxJournalSm.TxSyncingJournal := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxSyncingJournal
@[match_pattern] abbrev TxJournalSm.TxWritingMain := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxWritingMain
@[match_pattern] abbrev TxJournalSm.TxSyncingMain := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxSyncingMain
@[match_pattern] abbrev TxJournalSm.TxFinalizing := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxFinalizing
@[match_pattern] abbrev TxJournalSm.TxSyncingFinalization := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxSyncingFinalization
@[match_pattern] abbrev TxJournalSm.TxCommitted := @_root_.Pt.sqlite_verify_core.TxJournalSm.TxCommitted

/-- Pion `sqlite_verify_core::TxJournalEvent`. -/
abbrev TxJournalEvent := _root_.Pt.sqlite_verify_core.TxJournalEvent
@[match_pattern] abbrev TxJournalEvent.TxBegin := @_root_.Pt.sqlite_verify_core.TxJournalEvent.TxBegin
@[match_pattern] abbrev TxJournalEvent.OldImagesWritten := @_root_.Pt.sqlite_verify_core.TxJournalEvent.OldImagesWritten
@[match_pattern] abbrev TxJournalEvent.TxJournalSynced := @_root_.Pt.sqlite_verify_core.TxJournalEvent.TxJournalSynced
@[match_pattern] abbrev TxJournalEvent.DirtyPagesWritten := @_root_.Pt.sqlite_verify_core.TxJournalEvent.DirtyPagesWritten
@[match_pattern] abbrev TxJournalEvent.MainSynced := @_root_.Pt.sqlite_verify_core.TxJournalEvent.MainSynced
@[match_pattern] abbrev TxJournalEvent.JournalFinalized := @_root_.Pt.sqlite_verify_core.TxJournalEvent.JournalFinalized
@[match_pattern] abbrev TxJournalEvent.FinalizationSynced := @_root_.Pt.sqlite_verify_core.TxJournalEvent.FinalizationSynced
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.TxJournalEvent
instance : _root_.Pion.Eq TxJournalEvent := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::TxIoOp`. -/
abbrev TxIoOp := _root_.Pt.sqlite_verify_core.TxIoOp
@[match_pattern] abbrev TxIoOp.WriteOldImages := @_root_.Pt.sqlite_verify_core.TxIoOp.WriteOldImages
@[match_pattern] abbrev TxIoOp.TxSyncJournal := @_root_.Pt.sqlite_verify_core.TxIoOp.TxSyncJournal
@[match_pattern] abbrev TxIoOp.WriteDirtyPages := @_root_.Pt.sqlite_verify_core.TxIoOp.WriteDirtyPages
@[match_pattern] abbrev TxIoOp.SyncMain := @_root_.Pt.sqlite_verify_core.TxIoOp.SyncMain
@[match_pattern] abbrev TxIoOp.FinalizeJournal := @_root_.Pt.sqlite_verify_core.TxIoOp.FinalizeJournal
@[match_pattern] abbrev TxIoOp.SyncDirOrJournal := @_root_.Pt.sqlite_verify_core.TxIoOp.SyncDirOrJournal

/-- Pion enum `sqlite_verify_core::RollbackImage`. -/
inductive RollbackImage where
  | UnchangedPage
  | BeforeImage (a0 : _root_.Pion.ImmBytes)
  | AppendedPage

/-- Pion enum `sqlite_verify_core::DiskVal`. -/
inductive DiskVal where
  | Null
  | Integer (a0 : _root_.Aeneas.Std.I64)
  | Real (a0 : _root_.Pion.Double)
  | Text (a0 : _root_.Pion.ImmBytes)
  | Blob (a0 : _root_.Pion.ImmBytes)

/-- Pion `sqlite_verify_core::WalCheckpoint`. -/
abbrev WalCheckpoint := _root_.Pt.sqlite_verify_core.WalCheckpoint
@[match_pattern] abbrev WalCheckpoint.WalReady := @_root_.Pt.sqlite_verify_core.WalCheckpoint.WalReady
@[match_pattern] abbrev WalCheckpoint.WalWriting := @_root_.Pt.sqlite_verify_core.WalCheckpoint.WalWriting
@[match_pattern] abbrev WalCheckpoint.WalSyncing := @_root_.Pt.sqlite_verify_core.WalCheckpoint.WalSyncing

/-- Pion `sqlite_verify_core::WalCheckpointEvent`. -/
abbrev WalCheckpointEvent := _root_.Pt.sqlite_verify_core.WalCheckpointEvent
@[match_pattern] abbrev WalCheckpointEvent.WalNext := @_root_.Pt.sqlite_verify_core.WalCheckpointEvent.WalNext
@[match_pattern] abbrev WalCheckpointEvent.WalWritten := @_root_.Pt.sqlite_verify_core.WalCheckpointEvent.WalWritten
@[match_pattern] abbrev WalCheckpointEvent.WalSynced := @_root_.Pt.sqlite_verify_core.WalCheckpointEvent.WalSynced
deriving instance _root_.BEq for _root_.Pt.sqlite_verify_core.WalCheckpointEvent
instance : _root_.Pion.Eq WalCheckpointEvent := { toBEq := _root_.inferInstance }

/-- Pion `sqlite_verify_core::WalCheckpointIo`. -/
abbrev WalCheckpointIo := _root_.Pt.sqlite_verify_core.WalCheckpointIo
@[match_pattern] abbrev WalCheckpointIo.WalWriteFrame := @_root_.Pt.sqlite_verify_core.WalCheckpointIo.WalWriteFrame
@[match_pattern] abbrev WalCheckpointIo.WalSyncDatabase := @_root_.Pt.sqlite_verify_core.WalCheckpointIo.WalSyncDatabase

def split_sorted_keys_loop0.body (__t_3 : _root_.Aeneas.Std.I32) (keys : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (i : _root_.Aeneas.Std.I32) (right : (_root_.Pion.Array _root_.Aeneas.Std.I64)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.I64)) (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.I64))) := do
  if i < __t_3 then
    let __t_4 ← _root_.Pion.Array.get keys i
    let right1 := (_root_.Pion.Array.push right __t_4)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, right1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, right))

def split_sorted_keys_loop0 (__t_3 : _root_.Aeneas.Std.I32) (keys : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (i : _root_.Aeneas.Std.I32) (right : (_root_.Pion.Array _root_.Aeneas.Std.I64)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.Aeneas.Std.I64)) :=
  _root_.Aeneas.Std.loop (fun (i, right) => _root_.sqlite_verify_core.split_sorted_keys_loop0.body __t_3 keys i right) (i, right)

/-- `fn:sqlite_verify_core::split_sorted_keys` -/
def split_sorted_keys (keys : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (min_slots : _root_.Aeneas.Std.I32) (max_slots : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError) := do
  let count ← _root_.Pion.Array.length keys
  if ((count == 0#i32) || (_root_.Decidable.decide (min_slots < 0#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.NoSpace : (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError))
  else
    let pivot ← _root_.Pion.I32.div (_root_.Pion.I32.sub count 1#i32) 2#i32
    let right_count := (_root_.Pion.I32.sub (_root_.Pion.I32.sub count 1#i32) pivot)
    if ((((_root_.Decidable.decide (pivot < min_slots)) || (_root_.Decidable.decide (right_count < min_slots))) || (_root_.Decidable.decide (pivot > max_slots))) || (_root_.Decidable.decide (right_count > max_slots))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.NoSpace : (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError))
    else
      let left := (_root_.Pion.Array.copy keys)
      let left1 := (_root_.Pion.Array.truncate left pivot)
      let divider ← _root_.Pion.Array.get keys pivot
      let right := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.Aeneas.Std.I64))
      let __t_3 := count
      let i := (_root_.Pion.I32.add pivot 1#i32)
      let (i1, right1) ← _root_.sqlite_verify_core.split_sorted_keys_loop0 __t_3 keys i right
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.KeySplit.mk left1 divider right1) : (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::merge_sorted_keys` -/
def merge_sorted_keys (left : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (divider : _root_.Aeneas.Std.I64) (right : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (max_slots : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Pion.Array _root_.Aeneas.Std.I64) _root_.sqlite_verify_core.SqliteError) := do
  let count ← _root_.Pion.Array.length left
  let __t_2 ← do
    if count >= max_slots then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.Array.length right
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_1 > (_root_.Pion.I32.sub (_root_.Pion.I32.sub max_slots count) 1#i32)))
  if __t_2 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.NoSpace : (_root_.Pion.Res (_root_.Pion.Array _root_.Aeneas.Std.I64) _root_.sqlite_verify_core.SqliteError))
  else
    let joined := (_root_.Pion.Array.copy left)
    let joined1 := (_root_.Pion.Array.push joined divider)
    let joined2 := (_root_.Pion.Array.extend joined1 right)
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok joined2 : (_root_.Pion.Res (_root_.Pion.Array _root_.Aeneas.Std.I64) _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::redistribute_sorted_keys` -/
def redistribute_sorted_keys (left : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (divider : _root_.Aeneas.Std.I64) (right : (_root_.Pion.Array _root_.Aeneas.Std.I64)) (min_slots : _root_.Aeneas.Std.I32) (max_slots : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError) := do
  let __t ← _root_.sqlite_verify_core.merge_sorted_keys left divider right 2147483647#i32
  match __t with
  | .Ok __t_2 =>
    let joined := __t_2
    let __t_4 ← _root_.sqlite_verify_core.split_sorted_keys joined min_slots max_slots
    _root_.Aeneas.Std.Result.ok __t_4
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.sqlite_verify_core.KeySplit _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::SqliteError::to_string` -/
def SqliteError.to_string (self : _root_.sqlite_verify_core.SqliteError) :
    _root_.Aeneas.Std.Result _root_.String := do
  match self with
  | .Corrupt =>
    _root_.Aeneas.Std.Result.ok ("corrupt SQLite data")
  | .NoSpace =>
    _root_.Aeneas.Std.Result.ok ("no space on SQLite page")

def encode_varint_loop0.body (value : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 8#i32 then
    let __t_1 := i
    let __t_2 ← _root_.Pion.U64.shr_i32 value (_root_.Pion.I32.sub 57#i32 (_root_.Pion.I32.mul 7#i32 i))
    let out1 ← _root_.Pion.Bytes.set out __t_1 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bor (_root_.Pion.I32.band (_root_.Pion.U64.to_int __t_2) 127#i32) 128#i32))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, out))

def encode_varint_loop0 (value : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, out) => _root_.sqlite_verify_core.encode_varint_loop0.body value i out) (i, out)

def encode_varint_loop1.body (rest : _root_.Aeneas.Std.U64) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32)) := do
  if rest >= 128#u64 then
    let rest1 ← _root_.Pion.U64.shr rest 7#u64
    let width1 := (_root_.Pion.I32.add width 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (rest1, width1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (rest, width))

def encode_varint_loop1 (rest : _root_.Aeneas.Std.U64) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (rest, width) => _root_.sqlite_verify_core.encode_varint_loop1.body rest width) (rest, width)

def encode_varint_loop2.body (__t_7 : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) (i_1 : _root_.Aeneas.Std.I32) (out_1 : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i_1 < __t_7 then
    let shift := (_root_.Pion.I32.mul 7#i32 (_root_.Pion.I32.sub (_root_.Pion.I32.sub width 1#i32) i_1))
    let __t_8 := i_1
    let __t_9 ← _root_.Pion.U64.shr_i32 value shift
    let out_11 ← _root_.Pion.Bytes.set out_1 __t_8 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bor (_root_.Pion.I32.band (_root_.Pion.U64.to_int __t_9) 127#i32) 128#i32))
    let i_11 := (_root_.Pion.I32.add i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, out_11))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i_1, out_1))

def encode_varint_loop2 (__t_7 : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) (i_1 : _root_.Aeneas.Std.I32) (out_1 : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i_1, out_1) => _root_.sqlite_verify_core.encode_varint_loop2.body __t_7 width value i_1 out_1) (i_1, out_1)

/-- `fn:sqlite_verify_core::encode_varint` -/
def encode_varint (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  if value >= 72057594037927936#u64 then
    let out := (_root_.Pion.Bytes.new 9#i32)
    let out1 ← _root_.Pion.Bytes.set out 8#i32 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int value))
    let i := 0#i32
    let (i1, out2) ← _root_.sqlite_verify_core.encode_varint_loop0 value i out1
    _root_.Aeneas.Std.Result.ok out2
  else
    let width := 1#i32
    let rest := value
    let (rest1, width1) ← _root_.sqlite_verify_core.encode_varint_loop1 rest width
    let out_1 := (_root_.Pion.Bytes.new width1)
    let __t_5 := (_root_.Pion.I32.sub width1 1#i32)
    let out_11 ← _root_.Pion.Bytes.set out_1 __t_5 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band (_root_.Pion.U64.to_int value) 127#i32))
    let __t_7 := (_root_.Pion.I32.sub width1 1#i32)
    let i_1 := 0#i32
    let (i_11, out_12) ← _root_.sqlite_verify_core.encode_varint_loop2 __t_7 width1 value i_1 out_11
    _root_.Aeneas.Std.Result.ok out_12

def read_varint_loop0.body (__t_2 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64))) := do
  if offset < __t_2 then
    let __t_3 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add start offset)
    let byte := (_root_.Pion.U8.to_int __t_3)
    let __t_4 ← _root_.Pion.U64.shl value 7#u64
    let value1 := (_root_.Pion.U64.bor __t_4 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band byte 127#i32))))
    if byte < 128#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Ok (value1, (_root_.Pion.I32.add (_root_.Pion.I32.add start offset) 1#i32)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))))
    else
      let offset1 := (_root_.Pion.I32.add offset 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (offset1, value1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (offset, value)))

def read_varint_loop0 (__t_2 : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) :=
  _root_.Aeneas.Std.loop (fun (offset, value) => _root_.sqlite_verify_core.read_varint_loop0.body __t_2 data start offset value) (offset, value)

/-- `fn:sqlite_verify_core::read_varint` -/
def read_varint (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (start >= «end»))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length data
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
  else
    let count := (if (_root_.Pion.I32.sub «end» start) < 8#i32 then (_root_.Pion.I32.sub «end» start) else 8#i32)
    let value := 0#u64
    let __t_2 := count
    let offset := 0#i32
    let __s ← _root_.sqlite_verify_core.read_varint_loop0 __t_2 data start offset value
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (offset1, value1) =>
      if (_root_.Pion.I32.sub «end» start) < 9#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
      else
        let __t_5 ← _root_.Pion.U64.shl value1 8#u64
        let __t_6 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.add start 8#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.Pion.U64.bor __t_5 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_6)))), (_root_.Pion.I32.add start 9#i32)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::read_be16` -/
def read_be16 (bytes : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Bytes.get bytes offset
  let __t_1 ← _root_.Pion.Bytes.get bytes (_root_.Pion.I32.add offset 1#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add (_root_.Pion.I32.mul (_root_.Pion.U8.to_int __t) 256#i32) (_root_.Pion.U8.to_int __t_1))

/-- `fn:sqlite_verify_core::read_be32` -/
def read_be32 (bytes : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.sqlite_verify_core.read_be16 bytes offset
  let __t_1 ← _root_.sqlite_verify_core.read_be16 bytes (_root_.Pion.I32.add offset 2#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.add (_root_.Pion.U32.mul (_root_.Pion.I32.to_uint __t) 65536#u32) (_root_.Pion.I32.to_uint __t_1))

/-- `fn:sqlite_verify_core::page_size_valid` -/
def page_size_valid (size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (size >= 512#i32)) && (_root_.Decidable.decide (size <= 65536#i32))) && ((_root_.Pion.I32.band size (_root_.Pion.I32.sub size 1#i32)) == 0#i32))

def parse_header_loop0.body (data : _root_.Pion.Bytes) (magic : _root_.Pion.ImmBytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) _root_.Aeneas.Std.I32)) := do
  if i < 15#i32 then
    let __t_1 ← _root_.Pion.Bytes.get data i
    let __t_2 ← _root_.Pion.ImmBytes.get magic i
    if __t_1 ≠ __t_2 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def parse_header_loop0 (data : _root_.Pion.Bytes) (magic : _root_.Pion.ImmBytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.sqlite_verify_core.parse_header_loop0.body data magic i) i

def parse_header_loop1.body (data : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) _root_.Aeneas.Std.I32)) := do
  if i_1 < 92#i32 then
    let __t_26 ← _root_.Pion.Bytes.get data i_1
    if (_root_.Pion.U8.to_int __t_26) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))))
    else
      let i_11 := (_root_.Pion.I32.add i_1 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i_11)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i_1))

def parse_header_loop1 (data : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i_1 => _root_.sqlite_verify_core.parse_header_loop1.body data i_1) i_1

/-- `fn:sqlite_verify_core::parse_header` -/
def parse_header (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) := do
  let __t ← _root_.Pion.Bytes.length data
  if __t < 100#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))
  else
    let magic := (_root_.Pion.ImmBytes.from_string ("SQLite format 3"))
    let i := 0#i32
    let __s ← _root_.sqlite_verify_core.parse_header_loop0 data magic i
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr i1 =>
      let __t_3 ← _root_.Pion.Bytes.get data 15#i32
      if (_root_.Pion.U8.to_int __t_3) ≠ 0#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))
      else
        let encoded_size ← _root_.sqlite_verify_core.read_be16 data 16#i32
        let page_size := (if encoded_size = 1#i32 then 65536#i32 else encoded_size)
        let __t_5 ← _root_.Pion.Bytes.get data 20#i32
        let reserved_bytes := (_root_.Pion.U8.to_int __t_5)
        let usable := (_root_.Pion.I32.sub page_size reserved_bytes)
        let __t_6 ← _root_.Pion.Bytes.get data 18#i32
        let write_format := (_root_.Pion.U8.to_int __t_6)
        let __t_7 ← _root_.Pion.Bytes.get data 19#i32
        let read_format := (_root_.Pion.U8.to_int __t_7)
        let __t_8 ← _root_.sqlite_verify_core.page_size_valid page_size
        let __t_10 ← do
          if ((((((!__t_8) || (_root_.Decidable.decide (usable < 480#i32))) || (_root_.Decidable.decide (write_format < 1#i32))) || (_root_.Decidable.decide (write_format > 2#i32))) || (_root_.Decidable.decide (read_format < 1#i32))) || (_root_.Decidable.decide (read_format > 2#i32))) then
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          else
            let __t_9 ← _root_.Pion.Bytes.get data 21#i32
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_9) != 64#i32)
        let __t_12 ← do
          if __t_10 then
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          else
            let __t_11 ← _root_.Pion.Bytes.get data 22#i32
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_11) != 32#i32)
        let __t_14 ← do
          if __t_12 then
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          else
            let __t_13 ← _root_.Pion.Bytes.get data 23#i32
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_13) != 32#i32)
        if __t_14 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))
        else
          let schema_format ← _root_.sqlite_verify_core.read_be32 data 44#i32
          if schema_format > 4#u32 then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))
          else
            let __t_16 ← _root_.sqlite_verify_core.read_be32 data 56#i32
            let __t_18 := __t_16
            let __s1 : (_root_.Sum (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError) (_root_.Option _root_.sqlite_verify_core.TextEnc)) ← do
              if __t_18 = 0#u32 then
                _root_.Aeneas.Std.Result.ok (.inr (_root_.Option.none : (_root_.Option _root_.sqlite_verify_core.TextEnc)))
              else
                let __t_20 := __t_16
                if __t_20 = 1#u32 then
                  _root_.Aeneas.Std.Result.ok (.inr (_root_.Option.some _root_.sqlite_verify_core.TextEnc.Utf8 : (_root_.Option _root_.sqlite_verify_core.TextEnc)))
                else
                  let __t_22 := __t_16
                  if __t_22 = 2#u32 then
                    _root_.Aeneas.Std.Result.ok (.inr (_root_.Option.some _root_.sqlite_verify_core.TextEnc.Utf16Le : (_root_.Option _root_.sqlite_verify_core.TextEnc)))
                  else
                    let __t_24 := __t_16
                    if __t_24 = 3#u32 then
                      _root_.Aeneas.Std.Result.ok (.inr (_root_.Option.some _root_.sqlite_verify_core.TextEnc.Utf16Be : (_root_.Option _root_.sqlite_verify_core.TextEnc)))
                    else
                      _root_.Aeneas.Std.Result.ok (.inl (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError)))
            match __s1 with
            | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
            | .inr encoding =>
              let i_1 := 72#i32
              let __s2 ← _root_.sqlite_verify_core.parse_header_loop1 data i_1
              match __s2 with
              | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
              | .inr i_11 =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.DbHeader.mk page_size reserved_bytes usable (_root_.Pion.U32.to_int schema_format) encoding) : (_root_.Pion.Res _root_.sqlite_verify_core.DbHeader _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::local_payload` -/
def local_payload (usable : _root_.Aeneas.Std.I32) (payload_len : _root_.Aeneas.Std.U64) (is_table_leaf : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.sqlite_verify_core.SqliteError) := do
  if ((_root_.Decidable.decide (usable < 480#i32)) || (_root_.Decidable.decide (usable > 65536#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.sqlite_verify_core.SqliteError))
  else
    let maximum ← do
      if is_table_leaf then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub usable 35#i32)
      else
        let __t ← _root_.Pion.I32.div (_root_.Pion.I32.mul (_root_.Pion.I32.sub usable 12#i32) 64#i32) 255#i32
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub __t 23#i32)
    if payload_len <= (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 maximum)) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.U64.to_int payload_len) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.sqlite_verify_core.SqliteError))
    else
      let __t_2 ← _root_.Pion.I32.div (_root_.Pion.I32.mul (_root_.Pion.I32.sub usable 12#i32) 32#i32) 255#i32
      let minimum := (_root_.Pion.I32.sub __t_2 23#i32)
      let remaining := (_root_.Pion.U64.sub payload_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 minimum)))
      let __t_3 ← _root_.Pion.U64.rem remaining (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub usable 4#i32)))
      let candidate := (_root_.Pion.I32.add minimum (_root_.Pion.U64.to_int __t_3))
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (if candidate <= maximum then candidate else minimum) : (_root_.Pion.Res _root_.Aeneas.Std.I32 _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::overflow_pages` -/
def overflow_pages (usable : _root_.Aeneas.Std.I32) (payload_len : _root_.Aeneas.Std.U64) (is_table_leaf : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError) := do
  let __t ← _root_.sqlite_verify_core.local_payload usable payload_len is_table_leaf
  match __t with
  | .Ok __t_2 =>
    let «local» := __t_2
    let remaining := (_root_.Pion.U64.sub payload_len (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 «local»)))
    let capacity := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub usable 4#i32)))
    if remaining = 0#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
    else
      let __t_4 ← _root_.Pion.U64.div (_root_.Pion.U64.sub remaining 1#u64) capacity
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.U64.add 1#u64 __t_4) : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
  | .Err __t_3 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_3 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::serial_length` -/
def serial_length (serial : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError) := do
  let __t_1 := serial
  if __t_1 = 0#u64 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
  else
    let __t_3 := serial
    if __t_3 = 8#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
    else
      let __t_5 := serial
      if __t_5 = 9#u64 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
      else
        let __t_7 := serial
        if __t_7 = 1#u64 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok serial : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
        else
          let __t_9 := serial
          if __t_9 = 2#u64 then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok serial : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
          else
            let __t_11 := serial
            if __t_11 = 3#u64 then
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok serial : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
            else
              let __t_13 := serial
              if __t_13 = 4#u64 then
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok serial : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
              else
                let __t_15 := serial
                if __t_15 = 5#u64 then
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 6#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                else
                  let __t_17 := serial
                  if __t_17 = 6#u64 then
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 8#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                  else
                    let __t_19 := serial
                    if __t_19 = 7#u64 then
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 8#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                    else
                      let __t_21 := serial
                      if __t_21 = 10#u64 then
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                      else
                        let __t_23 := serial
                        if __t_23 = 11#u64 then
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                        else
                          let __t_25 ← _root_.Pion.U64.div (_root_.Pion.U64.sub serial 12#u64) 2#u64
                          let __t_24 := (_root_.Pion.Res.Ok __t_25 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
                          _root_.Aeneas.Std.Result.ok __t_24

/-- `fn:sqlite_verify_core::checked_span` -/
def checked_span (start : _root_.Aeneas.Std.I32) (length : _root_.Aeneas.Std.U64) (limit : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.sqlite_verify_core.LocalSpan _root_.sqlite_verify_core.SqliteError) := do
  _root_.Aeneas.Std.Result.ok (if (((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (start > limit))) || (_root_.Decidable.decide (length > (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub limit start)))))) then (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.LocalSpan _root_.sqlite_verify_core.SqliteError)) else (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.LocalSpan.mk start (_root_.Pion.U64.to_int length)) : (_root_.Pion.Res _root_.sqlite_verify_core.LocalSpan _root_.sqlite_verify_core.SqliteError)))

def record_spans_loop0.body (header_end : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (limit : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (body : _root_.Aeneas.Std.I32) (spans : (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan)) (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan)))) := do
  if offset < header_end then
    let __t_5 ← _root_.sqlite_verify_core.read_varint data offset header_end
    match __t_5 with
    | .Ok __t_7 =>
      let __t_6 := __t_7
      let (serial, next) := __t_6
      let __t_9 ← _root_.sqlite_verify_core.serial_length serial
      match __t_9 with
      | .Ok __t_11 =>
        let length := __t_11
        let __t_13 ← _root_.sqlite_verify_core.checked_span body length limit
        match __t_13 with
        | .Ok __t_15 =>
          let span := __t_15
          let spans1 := (_root_.Pion.Array.push spans span)
          let offset1 := next
          let body1 := (_root_.Pion.I32.add span.start span.length)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (offset1, body1, spans1))
        | .Err __t_16 =>
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_16 : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))))
      | .Err __t_12 =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_12 : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))))
    | .Err __t_8 =>
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err __t_8 : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (offset, body, spans)))

def record_spans_loop0 (header_end : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (limit : _root_.Aeneas.Std.I32) (offset : _root_.Aeneas.Std.I32) (body : _root_.Aeneas.Std.I32) (spans : (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan))) :=
  _root_.Aeneas.Std.loop (fun (offset, body, spans) => _root_.sqlite_verify_core.record_spans_loop0.body header_end data limit offset body spans) (offset, body, spans)

/-- `fn:sqlite_verify_core::record_spans` -/
def record_spans (data : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError) := do
  let limit ← _root_.Pion.Bytes.length data
  let __t_1 ← _root_.sqlite_verify_core.read_varint data 0#i32 limit
  match __t_1 with
  | .Ok __t_3 =>
    let __t_2 := __t_3
    let (header_size, first_type) := __t_2
    if ((_root_.Decidable.decide (header_size < (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 first_type)))) || (_root_.Decidable.decide (header_size > (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 limit))))) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))
    else
      let header_end := (_root_.Pion.U64.to_int header_size)
      let offset := first_type
      let body := header_end
      let spans := (_root_.Pion.Array.ofList [] : (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan))
      let __s ← _root_.sqlite_verify_core.record_spans_loop0 header_end data limit offset body spans
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (offset1, body1, spans1) =>
        if body1 ≠ limit then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok spans1 : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))
  | .Err __t_4 =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err __t_4 : (_root_.Pion.Res (_root_.Pion.Array _root_.sqlite_verify_core.LocalSpan) _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::read_varint_fast` -/
def read_varint_fast (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (start >= «end»))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length data
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide («end» > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
  else
    let __t_2 ← _root_.Pion.Bytes.get data start
    let first := (_root_.Pion.U8.to_int __t_2)
    if first < 128#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band first 127#i32))), (_root_.Pion.I32.add start 1#i32)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
    else
      let next := (_root_.Pion.I32.add start 1#i32)
      if next >= «end» then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
      else
        let __t_3 ← _root_.Pion.Bytes.get data next
        let second := (_root_.Pion.U8.to_int __t_3)
        if second < 128#i32 then
          let high := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band first 127#i32)))
          let low := (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.band second 127#i32)))
          let __t_4 ← _root_.Pion.U64.shl high 7#u64
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.Pion.U64.bor __t_4 low), (_root_.Pion.I32.add next 1#i32)) : (_root_.Pion.Res (_root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
        else
          let __t_5 ← _root_.sqlite_verify_core.read_varint data start «end»
          _root_.Aeneas.Std.Result.ok __t_5

/-- `fn:sqlite_verify_core::decode_small_serial_fast` -/
def decode_small_serial_fast (serial : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError) := do
  if serial <= 4#u64 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok serial : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
  else
    if ((serial == 8#u64) || (serial == 9#u64)) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#u64 : (_root_.Pion.Res _root_.Aeneas.Std.U64 _root_.sqlite_verify_core.SqliteError))
    else
      let __t ← _root_.sqlite_verify_core.serial_length serial
      _root_.Aeneas.Std.Result.ok __t

/-- `fn:sqlite_verify_core::index_numeric_affinity` -/
def index_numeric_affinity (affinity : _root_.sqlite_verify_core.IndexAffinity) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match affinity with
  | .NumericAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | .IntegerAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | .RealAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:sqlite_verify_core::index_affinity_coercion` -/
def index_affinity_coercion (affinity : _root_.sqlite_verify_core.IndexAffinity) :
    _root_.Aeneas.Std.Result _root_.sqlite_verify_core.IndexCoercion := do
  match affinity with
  | .TextAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.sqlite_verify_core.IndexCoercion.IndexTextCoercion
  | .NumericAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.sqlite_verify_core.IndexCoercion.IndexNumericCoercion
  | .IntegerAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.sqlite_verify_core.IndexCoercion.IndexNumericCoercion
  | .RealAffinity =>
    _root_.Aeneas.Std.Result.ok _root_.sqlite_verify_core.IndexCoercion.IndexNumericCoercion
  | _ =>
    _root_.Aeneas.Std.Result.ok _root_.sqlite_verify_core.IndexCoercion.IndexNoCoercion

/-- `fn:sqlite_verify_core::index_comparison_coercion` -/
def index_comparison_coercion (lhs : _root_.sqlite_verify_core.IndexAffinity) (rhs_type : _root_.sqlite_verify_core.IndexAffinity) :
    _root_.Aeneas.Std.Result _root_.sqlite_verify_core.IndexCoercion := do
  let __t := (lhs, rhs_type)
  match __t with
  | (.NoAffinity, _) =>
    let __t_2 ← _root_.sqlite_verify_core.index_affinity_coercion rhs_type
    _root_.Aeneas.Std.Result.ok __t_2
  | (_, .NoAffinity) =>
    let __t_3 ← _root_.sqlite_verify_core.index_affinity_coercion lhs
    _root_.Aeneas.Std.Result.ok __t_3
  | _ =>
    let __t_4 ← _root_.sqlite_verify_core.index_numeric_affinity lhs
    if __t_4 then
      let __t_6 := _root_.Bool.true
      _root_.Aeneas.Std.Result.ok (if __t_6 then _root_.sqlite_verify_core.IndexCoercion.IndexNumericCoercion else _root_.sqlite_verify_core.IndexCoercion.IndexNoCoercion)
    else
      let __t_5 ← _root_.sqlite_verify_core.index_numeric_affinity rhs_type
      let __t_61 := __t_5
      _root_.Aeneas.Std.Result.ok (if __t_61 then _root_.sqlite_verify_core.IndexCoercion.IndexNumericCoercion else _root_.sqlite_verify_core.IndexCoercion.IndexNoCoercion)

/-- `fn:sqlite_verify_core::index_usable` -/
def index_usable (index_col_affinity : _root_.sqlite_verify_core.IndexAffinity) (index_collation : _root_.sqlite_verify_core.Collation) (query_collation : _root_.sqlite_verify_core.Collation) (pred_op : _root_.sqlite_verify_core.IndexPredicate) (rhs_type : _root_.sqlite_verify_core.IndexAffinity) (is_partial : _root_.Bool) (partial_matched : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (is_partial && (!partial_matched)) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    match pred_op with
    | .IndexIsNull =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    | .IndexUnsupported =>
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    | _ =>
      let __t := (index_collation, query_collation)
      let __s : (_root_.Sum _root_.Bool _root_.Unit) ← do
        match __t with
        | (.Binary, .Binary) =>
          _root_.Aeneas.Std.Result.ok (.inr ())
        | (.NoCase, .NoCase) =>
          _root_.Aeneas.Std.Result.ok (.inr ())
        | (.RTrim, .RTrim) =>
          _root_.Aeneas.Std.Result.ok (.inr ())
        | _ =>
          _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr () =>
        let __t_1 ← _root_.sqlite_verify_core.index_comparison_coercion index_col_affinity rhs_type
        match __t_1 with
        | .IndexNoCoercion =>
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        | .IndexTextCoercion =>
          match index_col_affinity with
          | .TextAffinity =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.true
          | _ =>
            _root_.Aeneas.Std.Result.ok _root_.Bool.false
        | .IndexNumericCoercion =>
          let __t_4 ← _root_.sqlite_verify_core.index_numeric_affinity index_col_affinity
          _root_.Aeneas.Std.Result.ok __t_4

/-- `fn:sqlite_verify_core::next_journal` -/
def next_journal (state : _root_.sqlite_verify_core.JournalState) (event : _root_.sqlite_verify_core.JournalEvent) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError) := do
  let __t := (state, event)
  match __t with
  | (.Clean, .Begin) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.RecordingOld, (_root_.Option.some _root_.sqlite_verify_core.IoOp.WriteOldImage : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.RecordingOld, .JournalWritten) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.SyncingJournal, (_root_.Option.some _root_.sqlite_verify_core.IoOp.SyncJournal : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.SyncingJournal, .JournalSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.WritingDatabase, (_root_.Option.some _root_.sqlite_verify_core.IoOp.OverwriteDatabase : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.WritingDatabase, .DatabaseWritten) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.SyncingDatabase, (_root_.Option.some _root_.sqlite_verify_core.IoOp.SyncDatabase : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.SyncingDatabase, .DatabaseSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.DeletingJournal, (_root_.Option.some _root_.sqlite_verify_core.IoOp.DeleteJournal : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.DeletingJournal, .JournalDeleted) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.JournalState.Committed, (_root_.Option.none : (_root_.Option _root_.sqlite_verify_core.IoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))
  | _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.sqlite_verify_core.JournalState × (_root_.Option _root_.sqlite_verify_core.IoOp)) _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::next_tx_journal` -/
def next_tx_journal (state : _root_.sqlite_verify_core.TxJournalSm) (event : _root_.sqlite_verify_core.TxJournalEvent) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError) := do
  let __t := (state, event)
  match __t with
  | (.TxClean mode, .TxBegin) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxRecordingOld mode), (_root_.Option.some _root_.sqlite_verify_core.TxIoOp.WriteOldImages : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxRecordingOld mode_1, .OldImagesWritten) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxSyncingJournal mode_1), (_root_.Option.some _root_.sqlite_verify_core.TxIoOp.TxSyncJournal : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxSyncingJournal mode_2, .TxJournalSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxWritingMain mode_2), (_root_.Option.some _root_.sqlite_verify_core.TxIoOp.WriteDirtyPages : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxWritingMain mode_3, .DirtyPagesWritten) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxSyncingMain mode_3), (_root_.Option.some _root_.sqlite_verify_core.TxIoOp.SyncMain : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxSyncingMain mode_4, .MainSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxFinalizing mode_4), (_root_.Option.some (_root_.sqlite_verify_core.TxIoOp.FinalizeJournal mode_4) : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxFinalizing mode_5, .JournalFinalized) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.TxJournalSm.TxSyncingFinalization mode_5), (_root_.Option.some (_root_.sqlite_verify_core.TxIoOp.SyncDirOrJournal mode_5) : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | (.TxSyncingFinalization _, .FinalizationSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.TxJournalSm.TxCommitted, (_root_.Option.none : (_root_.Option _root_.sqlite_verify_core.TxIoOp))) : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))
  | _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.sqlite_verify_core.TxJournalSm × (_root_.Option _root_.sqlite_verify_core.TxIoOp)) _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::recover_rollback_journal` -/
def recover_rollback_journal (hot : _root_.Bool) (main : (_root_.Option _root_.Pion.ImmBytes)) (image : _root_.sqlite_verify_core.RollbackImage) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Pion.ImmBytes) := do
  if (!hot) then
    _root_.Aeneas.Std.Result.ok main
  else
    match image with
    | .UnchangedPage =>
      _root_.Aeneas.Std.Result.ok main
    | .BeforeImage old =>
      _root_.Aeneas.Std.Result.ok (_root_.Option.some old : (_root_.Option _root_.Pion.ImmBytes))
    | .AppendedPage =>
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.ImmBytes))

/-- `fn:sqlite_verify_core::write_be16` -/
def write_be16 (bytes : _root_.Pion.Bytes) (offset : _root_.Aeneas.Std.I32) (value : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t := offset
  let __t_1 ← _root_.Pion.I32.shr value 8#i32
  let bytes1 ← _root_.Pion.Bytes.set bytes __t (_root_.Pion.I32.to_byte __t_1)
  let __t_3 := (_root_.Pion.I32.add offset 1#i32)
  let bytes2 ← _root_.Pion.Bytes.set bytes1 __t_3 (_root_.Pion.I32.to_byte value)
  _root_.Aeneas.Std.Result.ok bytes2

/-- `fn:sqlite_verify_core::pending_byte_page` -/
def pending_byte_page (page_size : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.I32.div 1073741824#i32 page_size
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.add (_root_.Pion.I32.to_uint __t) 1#u32)

/-- `fn:sqlite_verify_core::page_alloc` -/
def page_alloc (page_size : _root_.Aeneas.Std.I32) (last_page : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.U32 _root_.sqlite_verify_core.SqliteError) := do
  let __t ← _root_.sqlite_verify_core.page_size_valid page_size
  if ((!__t) || (_root_.Decidable.decide (last_page >= 4294967294#u32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Aeneas.Std.U32 _root_.sqlite_verify_core.SqliteError))
  else
    let next := (_root_.Pion.U32.add last_page 1#u32)
    let pending ← _root_.sqlite_verify_core.pending_byte_page page_size
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (if next = pending then (_root_.Pion.U32.add next 1#u32) else next) : (_root_.Pion.Res _root_.Aeneas.Std.U32 _root_.sqlite_verify_core.SqliteError))

def mark_extent_loop0.body (__t_4 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Sum (_root_.Bool × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes))) := do
  if i < __t_4 then
    let __t_5 ← _root_.Pion.Bytes.get occupied i
    if (_root_.Pion.U8.to_int __t_5) ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Bool.false, occupied)))
    else
      let __t_6 := i
      let occupied1 ← _root_.Pion.Bytes.set occupied __t_6 (_root_.Pion.I32.to_byte 1#i32)
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, occupied1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, occupied)))

def mark_extent_loop0 (__t_4 : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Bool × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (i, occupied) => _root_.sqlite_verify_core.mark_extent_loop0.body __t_4 i occupied) (i, occupied)

/-- `fn:sqlite_verify_core::mark_extent` -/
def mark_extent (occupied : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.Pion.Bytes) := do
  let __t_1 ← do
    if start < 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length occupied
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (start > __t))
  let __t_3 ← do
    if __t_1 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.Pion.Bytes.length occupied
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (width > (_root_.Pion.I32.sub __t_2 start)))
  if __t_3 then
    _root_.Aeneas.Std.Result.ok (_root_.Bool.false, occupied)
  else
    let __t_4 := (_root_.Pion.I32.add start width)
    let i := start
    let __s ← _root_.sqlite_verify_core.mark_extent_loop0 __t_4 i occupied
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (i1, occupied1) =>
      _root_.Aeneas.Std.Result.ok (_root_.Bool.true, occupied1)

def find_freeblock_loop1.body (usable : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (top : _root_.Aeneas.Std.I32) (tail : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  let __t_3 ← do
    if tail < usable then
      let __t_2 ← _root_.Pion.Bytes.get occupied (_root_.Pion.I32.sub tail top)
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_2) == 0#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_3 then
    let tail1 := (_root_.Pion.I32.add tail 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont tail1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done tail)

def find_freeblock_loop1 (usable : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (top : _root_.Aeneas.Std.I32) (tail : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun tail => _root_.sqlite_verify_core.find_freeblock_loop1.body usable occupied top tail) tail

def find_freeblock_loop0.body (page : _root_.Pion.Bytes) (width : _root_.Aeneas.Std.I32) (fragments : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (top : _root_.Aeneas.Std.I32) (block : _root_.Aeneas.Std.I32) (link : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if block ≠ 0#i32 then
    let following ← _root_.sqlite_verify_core.read_be16 page block
    let block_width ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add block 2#i32)
    let remainder := (_root_.Pion.I32.sub block_width width)
    if remainder >= 4#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.some ((_root_.Pion.I32.add block remainder), (_root_.sqlite_verify_core.FreeSpaceEdit.ShrinkBlock block remainder)) : (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)))))
    else
      let __s : (_root_.Sum (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)) _root_.Unit) ← do
        if ((_root_.Decidable.decide (remainder >= 0#i32)) && (_root_.Decidable.decide ((_root_.Pion.I32.add fragments remainder) <= 60#i32))) then
          let tail := (_root_.Pion.I32.add block block_width)
          let tail1 ← _root_.sqlite_verify_core.find_freeblock_loop1 usable occupied top tail
          if ((remainder == 0#i32) || (_root_.Decidable.decide ((_root_.Pion.I32.sub (_root_.Pion.I32.sub (_root_.Pion.I32.add remainder tail1) block) block_width) <= 3#i32))) then
            _root_.Aeneas.Std.Result.ok (.inl (_root_.Option.some (block, (_root_.sqlite_verify_core.FreeSpaceEdit.UnlinkBlock link following (_root_.Pion.I32.add fragments remainder))) : (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit))))
          else
            _root_.Aeneas.Std.Result.ok (.inr ())
        else
          _root_.Aeneas.Std.Result.ok (.inr ())
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
      | .inr () =>
        let link1 := block
        let block1 := following
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (block1, link1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (block, link)))

def find_freeblock_loop0 (page : _root_.Pion.Bytes) (width : _root_.Aeneas.Std.I32) (fragments : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (top : _root_.Aeneas.Std.I32) (block : _root_.Aeneas.Std.I32) (link : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (block, link) => _root_.sqlite_verify_core.find_freeblock_loop0.body page width fragments usable occupied top block link) (block, link)

/-- `fn:sqlite_verify_core::find_freeblock` -/
def find_freeblock (page : _root_.Pion.Bytes) (width : _root_.Aeneas.Std.I32) (fragments : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (top : _root_.Aeneas.Std.I32) (first : _root_.Aeneas.Std.I32) (head_link : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)) := do
  let block := first
  let link := head_link
  let __s ← _root_.sqlite_verify_core.find_freeblock_loop0 page width fragments usable occupied top block link
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (block1, link1) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option (_root_.Aeneas.Std.I32 × _root_.sqlite_verify_core.FreeSpaceEdit)))

def validate_page_space_loop0.body (__t : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) (pointers : _root_.Aeneas.Std.I32) (lengths : (_root_.Pion.Array _root_.Aeneas.Std.I32)) (top : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (first_cell : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if i < __t then
    let start ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add pointers (_root_.Pion.I32.mul 2#i32 i))
    let width ← _root_.Pion.Array.get lengths i
    let (__t_5, occupied1) ← do
      if width < 4#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Bool.true, occupied)
      else
        let (__t_4, occupied2) ← _root_.sqlite_verify_core.mark_extent occupied (_root_.Pion.I32.sub start top) width
        _root_.Aeneas.Std.Result.ok ((!__t_4), occupied2)
    if __t_5 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))))
    else
      let first_cell1 ← do
        if start < first_cell then
          let first_cell2 := start
          _root_.Aeneas.Std.Result.ok first_cell2
        else
          _root_.Aeneas.Std.Result.ok first_cell
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, occupied1, first_cell1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, occupied, first_cell)))

def validate_page_space_loop0 (__t : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) (pointers : _root_.Aeneas.Std.I32) (lengths : (_root_.Pion.Array _root_.Aeneas.Std.I32)) (top : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (first_cell : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, occupied, first_cell) => _root_.sqlite_verify_core.validate_page_space_loop0.body __t page pointers lengths top i occupied first_cell) (i, occupied, first_cell)

def validate_page_space_loop1.body (top : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) (block : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes))) := do
  if block ≠ 0#i32 then
    if ((_root_.Decidable.decide (block < top)) || (_root_.Decidable.decide (block > (_root_.Pion.I32.sub usable 4#i32)))) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))))
    else
      let following ← _root_.sqlite_verify_core.read_be16 page block
      let width_1 ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add block 2#i32)
      let (__t_11, occupied1) ← do
        if ((_root_.Decidable.decide (width_1 < 4#i32)) || ((following != 0#i32) && (_root_.Decidable.decide (following < (_root_.Pion.I32.add (_root_.Pion.I32.add block width_1) 4#i32))))) then
          _root_.Aeneas.Std.Result.ok (_root_.Bool.true, occupied)
        else
          let (__t_10, occupied2) ← _root_.sqlite_verify_core.mark_extent occupied (_root_.Pion.I32.sub block top) width_1
          _root_.Aeneas.Std.Result.ok ((!__t_10), occupied2)
      if __t_11 then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))))
      else
        let block1 := following
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (block1, occupied1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (block, occupied)))

def validate_page_space_loop1 (top : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) (block : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (block, occupied) => _root_.sqlite_verify_core.validate_page_space_loop1.body top usable page block occupied) (block, occupied)

def validate_page_space_loop2.body (__t_13 : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (run : _root_.Aeneas.Std.I32) (zeroes : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if i_1 < __t_13 then
    let __t_14 ← _root_.Pion.Bytes.get occupied i_1
    let __s : (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) ← do
      if (_root_.Pion.U8.to_int __t_14) = 0#i32 then
        let run1 := (_root_.Pion.I32.add run 1#i32)
        let zeroes1 := (_root_.Pion.I32.add zeroes 1#i32)
        if run1 > 3#i32 then
          _root_.Aeneas.Std.Result.ok (.inl (_root_.Option.none : (_root_.Option _root_.Pion.Bytes)))
        else
          _root_.Aeneas.Std.Result.ok (.inr (run1, zeroes1))
      else
        let run2 := 0#i32
        _root_.Aeneas.Std.Result.ok (.inr (run2, zeroes))
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
    | .inr (run3, zeroes2) =>
      let i_11 := (_root_.Pion.I32.add i_1 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, run3, zeroes2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i_1, run, zeroes)))

def validate_page_space_loop2 (__t_13 : _root_.Aeneas.Std.I32) (occupied : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (run : _root_.Aeneas.Std.I32) (zeroes : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i_1, run, zeroes) => _root_.sqlite_verify_core.validate_page_space_loop2.body __t_13 occupied i_1 run zeroes) (i_1, run, zeroes)

/-- `fn:sqlite_verify_core::validate_page_space` -/
def validate_page_space (page : _root_.Pion.Bytes) (lengths : (_root_.Pion.Array _root_.Aeneas.Std.I32)) (header : _root_.Aeneas.Std.I32) (usable : _root_.Aeneas.Std.I32) (pointers : _root_.Aeneas.Std.I32) (count : _root_.Aeneas.Std.I32) (top : _root_.Aeneas.Std.I32) (fragments : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Pion.Bytes) := do
  let occupied := (_root_.Pion.Bytes.new (_root_.Pion.I32.sub usable top))
  let first_cell := usable
  let __t := count
  let i := 0#i32
  let __s ← _root_.sqlite_verify_core.validate_page_space_loop0 __t page pointers lengths top i occupied first_cell
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (i1, occupied1, first_cell1) =>
    let block ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add header 1#i32)
    if ((block != 0#i32) && (_root_.Decidable.decide (first_cell1 >= block))) then
      _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))
    else
      let __s1 ← _root_.sqlite_verify_core.validate_page_space_loop1 top usable page block occupied1
      match __s1 with
      | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
      | .inr (block1, occupied2) =>
        let run := 0#i32
        let zeroes := 0#i32
        let __t_12 ← _root_.Pion.Bytes.length occupied2
        let __t_13 := __t_12
        let i_1 := 0#i32
        let __s2 ← _root_.sqlite_verify_core.validate_page_space_loop2 __t_13 occupied2 i_1 run zeroes
        match __s2 with
        | .inl __r2 => _root_.Aeneas.Std.Result.ok __r2
        | .inr (i_11, run1, zeroes1) =>
          if zeroes1 ≠ fragments then
            _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.Pion.Bytes))
          else
            _root_.Aeneas.Std.Result.ok (_root_.Option.some occupied2 : (_root_.Option _root_.Pion.Bytes))

/-- `fn:sqlite_verify_core::btree_header_size` -/
def btree_header_size (kind : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t_1 := kind
  if __t_1 = 13#i32 then
    _root_.Aeneas.Std.Result.ok 8#i32
  else
    let __t_3 := kind
    if __t_3 = 10#i32 then
      _root_.Aeneas.Std.Result.ok 8#i32
    else
      let __t_5 := kind
      if __t_5 = 5#i32 then
        _root_.Aeneas.Std.Result.ok 12#i32
      else
        let __t_7 := kind
        if __t_7 = 2#i32 then
          _root_.Aeneas.Std.Result.ok 12#i32
        else
          let __t_8 := 0#i32
          _root_.Aeneas.Std.Result.ok __t_8

/-- `fn:sqlite_verify_core::plan_insert` -/
def plan_insert (page : _root_.Pion.Bytes) (layout : _root_.sqlite_verify_core.PageLayout) (lengths : (_root_.Pion.Array _root_.Aeneas.Std.I32)) (slot : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError) := do
  let header := layout.header
  let usable := layout.usable
  let __t_1 ← do
    if ((((header != 0#i32) && (header != 100#i32)) || (_root_.Decidable.decide (usable < 480#i32))) || (_root_.Decidable.decide (usable > 65536#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length page
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (usable > __t))
  if __t_1 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
  else
    let __t_2 ← _root_.Pion.Bytes.get page header
    let header_size ← _root_.sqlite_verify_core.btree_header_size (_root_.Pion.U8.to_int __t_2)
    if header_size = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
    else
      let pointers := (_root_.Pion.I32.add header header_size)
      let count ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add header 3#i32)
      let pointer_end := (_root_.Pion.I32.add pointers (_root_.Pion.I32.mul 2#i32 count))
      let encoded_top ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add header 5#i32)
      let top := (if encoded_top = 0#i32 then 65536#i32 else encoded_top)
      let __t_6 ← _root_.Pion.Bytes.get page (_root_.Pion.I32.add header 7#i32)
      let fragments := (_root_.Pion.U8.to_int __t_6)
      let __t_7 ← _root_.Pion.Array.length lengths
      if (((((((count != __t_7) || (_root_.Decidable.decide (slot < 0#i32))) || (_root_.Decidable.decide (slot > count))) || (_root_.Decidable.decide (top > usable))) || (_root_.Decidable.decide (pointer_end > top))) || (_root_.Decidable.decide (fragments > 60#i32))) || (_root_.Decidable.decide (width < 4#i32))) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
      else
        let __t_8 ← _root_.sqlite_verify_core.validate_page_space page lengths header usable pointers count top fragments
        match __t_8 with
        | .some occupied =>
          let gap := (_root_.Pion.I32.sub top pointer_end)
          if gap < 2#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.NoSpace : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
          else
            if width <= (_root_.Pion.I32.sub gap 2#i32) then
              let target := (_root_.Pion.I32.sub top width)
              _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.InsertPlan.mk pointers count target target _root_.sqlite_verify_core.FreeSpaceEdit.LowerTop) : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
            else
              let link := (_root_.Pion.I32.add header 1#i32)
              let first ← _root_.sqlite_verify_core.read_be16 page link
              let __t_11 ← _root_.sqlite_verify_core.find_freeblock page width fragments usable occupied top first link
              match __t_11 with
              | .some (target_1, edit) =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.sqlite_verify_core.InsertPlan.mk pointers count top target_1 edit) : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
              | .none =>
                _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.NoSpace : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))
        | _ =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.sqlite_verify_core.InsertPlan _root_.sqlite_verify_core.SqliteError))

/-- `fn:sqlite_verify_core::insert_plan_fits` -/
def insert_plan_fits (plan : _root_.sqlite_verify_core.InsertPlan) (usable : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (((((((_root_.Decidable.decide (usable > 65536#i32)) || (_root_.Decidable.decide (width < 4#i32))) || (_root_.Decidable.decide (width > usable))) || (_root_.Decidable.decide (plan.count < 0#i32))) || (_root_.Decidable.decide (plan.count >= 32768#i32))) || (_root_.Decidable.decide (plan.pointers < 0#i32))) || (_root_.Decidable.decide (plan.pointers > usable))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide ((_root_.Pion.I32.add plan.pointers (_root_.Pion.I32.mul 2#i32 (_root_.Pion.I32.add plan.count 1#i32))) <= plan.top)) && (_root_.Decidable.decide (plan.top <= plan.target))) && (_root_.Decidable.decide (plan.target <= (_root_.Pion.I32.sub usable width))))

def apply_insert_loop0.body (slot : _root_.Aeneas.Std.I32) (pointers : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i > slot then
    let old ← _root_.sqlite_verify_core.read_be16 page (_root_.Pion.I32.add pointers (_root_.Pion.I32.mul 2#i32 (_root_.Pion.I32.sub i 1#i32)))
    let page1 ← _root_.sqlite_verify_core.write_be16 page (_root_.Pion.I32.add pointers (_root_.Pion.I32.mul 2#i32 i)) old
    let i1 := (_root_.Pion.I32.sub i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, page1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, page))

def apply_insert_loop0 (slot : _root_.Aeneas.Std.I32) (pointers : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, page) => _root_.sqlite_verify_core.apply_insert_loop0.body slot pointers i page) (i, page)

def apply_insert_loop1.body (__t_8 : _root_.Aeneas.Std.I32) (target : _root_.Aeneas.Std.I32) (cell : _root_.Pion.Bytes) (j : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if j < __t_8 then
    let __t_9 := (_root_.Pion.I32.add target j)
    let __t_10 ← _root_.Pion.Bytes.get cell j
    let page1 ← _root_.Pion.Bytes.set page __t_9 __t_10
    let j1 := (_root_.Pion.I32.add j 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (j1, page1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (j, page))

def apply_insert_loop1 (__t_8 : _root_.Aeneas.Std.I32) (target : _root_.Aeneas.Std.I32) (cell : _root_.Pion.Bytes) (j : _root_.Aeneas.Std.I32) (page : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (j, page) => _root_.sqlite_verify_core.apply_insert_loop1.body __t_8 target cell j page) (j, page)

/-- `fn:sqlite_verify_core::apply_insert` -/
def apply_insert (page : _root_.Pion.Bytes) (header : _root_.Aeneas.Std.I32) (plan : _root_.sqlite_verify_core.InsertPlan) (slot : _root_.Aeneas.Std.I32) (cell : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t := plan.edit
  let page1 ← do
    match __t with
    | .LowerTop =>
      _root_.Aeneas.Std.Result.ok page
    | .ShrinkBlock block remainder =>
      let page2 ← _root_.sqlite_verify_core.write_be16 page (_root_.Pion.I32.add block 2#i32) remainder
      _root_.Aeneas.Std.Result.ok page2
    | .UnlinkBlock link following fragments =>
      let page3 ← _root_.sqlite_verify_core.write_be16 page link following
      let __t_3 := (_root_.Pion.I32.add header 7#i32)
      let page4 ← _root_.Pion.Bytes.set page3 __t_3 (_root_.Pion.I32.to_byte fragments)
      _root_.Aeneas.Std.Result.ok page4
  let pointers := plan.pointers
  let count := plan.count
  let target := plan.target
  let i := count
  let (i1, page5) ← _root_.sqlite_verify_core.apply_insert_loop0 slot pointers i page1
  let __t_7 ← _root_.Pion.Bytes.length cell
  let __t_8 := __t_7
  let j := 0#i32
  let (j1, page6) ← _root_.sqlite_verify_core.apply_insert_loop1 __t_8 target cell j page5
  let page7 ← _root_.sqlite_verify_core.write_be16 page6 (_root_.Pion.I32.add pointers (_root_.Pion.I32.mul 2#i32 slot)) target
  let page8 ← _root_.sqlite_verify_core.write_be16 page7 (_root_.Pion.I32.add header 5#i32) plan.top
  let page9 ← _root_.sqlite_verify_core.write_be16 page8 (_root_.Pion.I32.add header 3#i32) (_root_.Pion.I32.add count 1#i32)
  _root_.Aeneas.Std.Result.ok page9

/-- `fn:sqlite_verify_core::insert_cell` -/
def insert_cell (page : _root_.Pion.Bytes) (layout : _root_.sqlite_verify_core.PageLayout) (lengths : (_root_.Pion.Array _root_.Aeneas.Std.I32)) (slot : _root_.Aeneas.Std.I32) (cell : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError) × _root_.Pion.Bytes) := do
  let width ← _root_.Pion.Bytes.length cell
  let __t_1 ← _root_.sqlite_verify_core.plan_insert page layout lengths slot width
  match __t_1 with
  | .Err error =>
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err error : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), page)
  | .Ok plan =>
    let __t_3 ← _root_.sqlite_verify_core.insert_plan_fits plan layout.usable width
    if (!__t_3) then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), page)
    else
      let page1 ← _root_.sqlite_verify_core.apply_insert page layout.header plan slot cell
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), page1)

/-- `fn:sqlite_verify_core::packed_cell_offset` -/
def packed_cell_offset (index : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add 2#i32 (_root_.Pion.I32.mul 64#i32 index))

def move_right_loop0.body (pos : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if pos >= 2#i32 then
    let __t_1 := (_root_.Pion.I32.add pos 64#i32)
    let __t_2 ← _root_.Pion.Bytes.get right pos
    let right1 ← _root_.Pion.Bytes.set right __t_1 __t_2
    let pos1 := (_root_.Pion.I32.sub pos 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, right1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, right))

def move_right_loop0 (pos : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (pos, right) => _root_.sqlite_verify_core.move_right_loop0.body pos right) (pos, right)

def move_right_loop1.body (left : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 64#i32 then
    let __t_5 := (_root_.Pion.I32.add 2#i32 i)
    let __t_6 ← _root_.Pion.Bytes.get left (_root_.Pion.I32.add start i)
    let right1 ← _root_.Pion.Bytes.set right __t_5 __t_6
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, right1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, right))

def move_right_loop1 (left : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, right) => _root_.sqlite_verify_core.move_right_loop1.body left start i right) (i, right)

/-- `fn:sqlite_verify_core::move_right` -/
def move_right (left : _root_.Pion.Bytes) (left_count : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) (right_count : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let __t ← _root_.sqlite_verify_core.packed_cell_offset right_count
  let pos := (_root_.Pion.I32.sub __t 1#i32)
  let (pos1, right1) ← _root_.sqlite_verify_core.move_right_loop0 pos right
  let start ← _root_.sqlite_verify_core.packed_cell_offset (_root_.Pion.I32.sub left_count 1#i32)
  let i := 0#i32
  let (i1, right2) ← _root_.sqlite_verify_core.move_right_loop1 left start i right1
  _root_.Aeneas.Std.Result.ok right2

def move_left_loop0.body (right : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < 64#i32 then
    let __t := i
    let __t_1 ← _root_.Pion.Bytes.get right (_root_.Pion.I32.add 2#i32 i)
    let scratch1 ← _root_.Pion.Bytes.set scratch __t __t_1
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, scratch1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, scratch))

def move_left_loop0 (right : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, scratch) => _root_.sqlite_verify_core.move_left_loop0.body right i scratch) (i, scratch)

def move_left_loop1.body (__t_4 : _root_.Aeneas.Std.I32) (pos : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if pos < __t_4 then
    let __t_5 := pos
    let __t_6 ← _root_.Pion.Bytes.get right (_root_.Pion.I32.add pos 64#i32)
    let right1 ← _root_.Pion.Bytes.set right __t_5 __t_6
    let pos1 := (_root_.Pion.I32.add pos 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, right1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, right))

def move_left_loop1 (__t_4 : _root_.Aeneas.Std.I32) (pos : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (pos, right) => _root_.sqlite_verify_core.move_left_loop1.body __t_4 pos right) (pos, right)

def move_left_loop2.body (dest : _root_.Aeneas.Std.I32) (scratch : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (left : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i_1 < 64#i32 then
    let __t_9 := (_root_.Pion.I32.add dest i_1)
    let __t_10 ← _root_.Pion.Bytes.get scratch i_1
    let left1 ← _root_.Pion.Bytes.set left __t_9 __t_10
    let i_11 := (_root_.Pion.I32.add i_1 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i_11, left1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i_1, left))

def move_left_loop2 (dest : _root_.Aeneas.Std.I32) (scratch : _root_.Pion.Bytes) (i_1 : _root_.Aeneas.Std.I32) (left : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i_1, left) => _root_.sqlite_verify_core.move_left_loop2.body dest scratch i_1 left) (i_1, left)

/-- `fn:sqlite_verify_core::move_left` -/
def move_left (left : _root_.Pion.Bytes) (left_count : _root_.Aeneas.Std.I32) (right : _root_.Pion.Bytes) (right_count : _root_.Aeneas.Std.I32) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes) := do
  let i := 0#i32
  let (i1, scratch1) ← _root_.sqlite_verify_core.move_left_loop0 right i scratch
  let stop ← _root_.sqlite_verify_core.packed_cell_offset (_root_.Pion.I32.sub right_count 1#i32)
  let __t_4 := stop
  let pos := 2#i32
  let (pos1, right1) ← _root_.sqlite_verify_core.move_left_loop1 __t_4 pos right
  let dest ← _root_.sqlite_verify_core.packed_cell_offset left_count
  let i_1 := 0#i32
  let (i_11, left1) ← _root_.sqlite_verify_core.move_left_loop2 dest scratch1 i_1 left
  _root_.Aeneas.Std.Result.ok (left1, right1, scratch1)

def balance_siblings_loop0.body (left_target : _root_.Aeneas.Std.I32) (right_target : _root_.Aeneas.Std.I32) (capacity : _root_.Aeneas.Std.I32) (parent : _root_.Pion.Bytes) (a : _root_.Aeneas.Std.I32) (c : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) (first : _root_.Pion.Bytes) (second : _root_.Pion.Bytes) (third : _root_.Pion.Bytes) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes) (_root_.Sum ((_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError) × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes))) := do
  if ((a != left_target) || (c != right_target)) then
    if ((_root_.Decidable.decide (a > left_target)) && (_root_.Decidable.decide (b < capacity))) then
      let second1 ← _root_.sqlite_verify_core.move_right first a second b
      let a1 := (_root_.Pion.I32.sub a 1#i32)
      let b1 := (_root_.Pion.I32.add b 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (a1, c, b1, first, second1, third, scratch))
    else
      if ((_root_.Decidable.decide (c > right_target)) && (_root_.Decidable.decide (b < capacity))) then
        let (second2, third1, scratch1) ← _root_.sqlite_verify_core.move_left second b third c scratch
        let b2 := (_root_.Pion.I32.add b 1#i32)
        let c1 := (_root_.Pion.I32.sub c 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (a, c1, b2, first, second2, third1, scratch1))
      else
        if ((_root_.Decidable.decide (a < left_target)) && (_root_.Decidable.decide (b > 0#i32))) then
          let (first1, second3, scratch2) ← _root_.sqlite_verify_core.move_left first a second b scratch
          let a2 := (_root_.Pion.I32.add a 1#i32)
          let b3 := (_root_.Pion.I32.sub b 1#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (a2, c, b3, first1, second3, third, scratch2))
        else
          if ((_root_.Decidable.decide (c < right_target)) && (_root_.Decidable.decide (b > 0#i32))) then
            let third2 ← _root_.sqlite_verify_core.move_right second b third c
            let b4 := (_root_.Pion.I32.sub b 1#i32)
            let c2 := (_root_.Pion.I32.add c 1#i32)
            _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (a, c2, b4, first, second, third2, scratch))
          else
            _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), parent, first, second, third, scratch)))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (a, c, b, first, second, third, scratch)))

def balance_siblings_loop0 (left_target : _root_.Aeneas.Std.I32) (right_target : _root_.Aeneas.Std.I32) (capacity : _root_.Aeneas.Std.I32) (parent : _root_.Pion.Bytes) (a : _root_.Aeneas.Std.I32) (c : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) (first : _root_.Pion.Bytes) (second : _root_.Pion.Bytes) (third : _root_.Pion.Bytes) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum ((_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError) × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (a, c, b, first, second, third, scratch) => _root_.sqlite_verify_core.balance_siblings_loop0.body left_target right_target capacity parent a c b first second third scratch) (a, c, b, first, second, third, scratch)

/-- `fn:sqlite_verify_core::balance_siblings` -/
def balance_siblings (parent : _root_.Pion.Bytes) (first : _root_.Pion.Bytes) (second : _root_.Pion.Bytes) (third : _root_.Pion.Bytes) (scratch : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result ((_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError) × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes × _root_.Pion.Bytes) := do
  let size ← _root_.Pion.Bytes.length first
  let __t_2 ← do
    if ((_root_.Decidable.decide (size < 66#i32)) || (_root_.Decidable.decide (size > 65536#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.Bytes.length second
      _root_.Aeneas.Std.Result.ok (__t_1 != size)
  let __t_4 ← do
    if __t_2 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_3 ← _root_.Pion.Bytes.length third
      _root_.Aeneas.Std.Result.ok (__t_3 != size)
  let __t_6 ← do
    if __t_4 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_5 ← _root_.Pion.Bytes.length parent
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_5 < 2#i32))
  let __t_8 ← do
    if __t_6 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_7 ← _root_.Pion.Bytes.length scratch
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_7 < 64#i32))
  if __t_8 then
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), parent, first, second, third, scratch)
  else
    let capacity ← _root_.Pion.I32.div (_root_.Pion.I32.sub size 2#i32) 64#i32
    let a ← _root_.sqlite_verify_core.read_be16 first 0#i32
    let b ← _root_.sqlite_verify_core.read_be16 second 0#i32
    let c ← _root_.sqlite_verify_core.read_be16 third 0#i32
    let total := (_root_.Pion.I32.add (_root_.Pion.I32.add a b) c)
    if ((((_root_.Decidable.decide (a > capacity)) || (_root_.Decidable.decide (b > capacity))) || (_root_.Decidable.decide (c > capacity))) || (_root_.Decidable.decide (total < 3#i32))) then
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), parent, first, second, third, scratch)
    else
      let left_target ← _root_.Pion.I32.div (_root_.Pion.I32.add total 2#i32) 3#i32
      let right_target ← _root_.Pion.I32.div total 3#i32
      let __s ← _root_.sqlite_verify_core.balance_siblings_loop0 left_target right_target capacity parent a c b first second third scratch
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (a1, c1, b1, first1, second1, third1, scratch1) =>
        let first2 ← _root_.sqlite_verify_core.write_be16 first1 0#i32 a1
        let second2 ← _root_.sqlite_verify_core.write_be16 second1 0#i32 b1
        let third2 ← _root_.sqlite_verify_core.write_be16 third1 0#i32 c1
        let __t_26 ← _root_.sqlite_verify_core.packed_cell_offset (_root_.Pion.I32.sub a1 1#i32)
        let __t_27 ← _root_.Pion.Bytes.get first2 __t_26
        let parent1 ← _root_.Pion.Bytes.set parent 0#i32 __t_27
        let __t_29 ← _root_.sqlite_verify_core.packed_cell_offset (_root_.Pion.I32.sub b1 1#i32)
        let __t_30 ← _root_.Pion.Bytes.get second2 __t_29
        let parent2 ← _root_.Pion.Bytes.set parent1 1#i32 __t_30
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.Res.Ok () : (_root_.Pion.Res _root_.Unit _root_.sqlite_verify_core.SqliteError)), parent2, first2, second2, third2, scratch1)

/-- `fn:sqlite_verify_core::compare_u64` -/
def compare_u64 (left : _root_.Aeneas.Std.U64) (right : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if left < right then (-1)#i32 else (if left > right then 1#i32 else 0#i32))

/-- `fn:sqlite_verify_core::compare_i64` -/
def compare_i64 (left : _root_.Aeneas.Std.I64) (right : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if left < right then (-1)#i32 else (if left > right then 1#i32 else 0#i32))

/-- `fn:sqlite_verify_core::compare_magnitude` -/
def compare_magnitude (integer : _root_.Aeneas.Std.U64) (absolute_bits : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.U64.shr absolute_bits 52#u64
  let exponent := (_root_.Pion.I32.sub (_root_.Pion.U64.to_int __t) 1023#i32)
  if exponent < 0#i32 then
    _root_.Aeneas.Std.Result.ok (if integer > 0#u64 then 1#i32 else (if absolute_bits = 0#u64 then 0#i32 else (-1)#i32))
  else
    if exponent > 63#i32 then
      _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      let significand := (_root_.Pion.U64.bor (_root_.Pion.U64.band absolute_bits 4503599627370495#u64) 4503599627370496#u64)
      if exponent >= 52#i32 then
        let __t_1 ← _root_.Pion.U64.shl_i32 significand (_root_.Pion.I32.sub exponent 52#i32)
        let __t_2 ← _root_.sqlite_verify_core.compare_u64 integer __t_1
        _root_.Aeneas.Std.Result.ok __t_2
      else
        let fraction_width := (_root_.Pion.I32.sub 52#i32 exponent)
        let whole ← _root_.Pion.U64.shr_i32 significand fraction_width
        let order ← _root_.sqlite_verify_core.compare_u64 integer whole
        if order = 0#i32 then
          let __t_5 ← _root_.Pion.U64.shl_i32 whole fraction_width
          let __t_6 := (significand != __t_5)
          _root_.Aeneas.Std.Result.ok (if __t_6 then (-1)#i32 else order)
        else
          let __t_61 := _root_.Bool.false
          _root_.Aeneas.Std.Result.ok (if __t_61 then (-1)#i32 else order)

/-- `fn:sqlite_verify_core::compare_int_double` -/
def compare_int_double (integer : _root_.Aeneas.Std.I64) (real : _root_.Pion.Double) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (_root_.Pion.Double.is_nan real) then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    let bits := (_root_.Pion.I64.to_uint64 (_root_.Pion.Double.to_bits real))
    let absolute_bits := (_root_.Pion.U64.band bits 9223372036854775807#u64)
    if absolute_bits = 0#u64 then
      let __t ← _root_.sqlite_verify_core.compare_i64 integer 0#i64
      _root_.Aeneas.Std.Result.ok __t
    else
      let real_negative := (bits != absolute_bits)
      if integer < 0#i64 then
        if (!real_negative) then
          _root_.Aeneas.Std.Result.ok (-1)#i32
        else
          let __t_1 ← _root_.sqlite_verify_core.compare_magnitude (_root_.Pion.U64.sub 0#u64 (_root_.Pion.I64.to_uint64 integer)) absolute_bits
          _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.neg __t_1)
      else
        if real_negative then
          _root_.Aeneas.Std.Result.ok 1#i32
        else
          let __t_2 ← _root_.sqlite_verify_core.compare_magnitude (_root_.Pion.I64.to_uint64 integer) absolute_bits
          _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:sqlite_verify_core::compare_reals` -/
def compare_reals (left : _root_.Pion.Double) (right : _root_.Pion.Double) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let a := (_root_.Pion.I64.to_uint64 (_root_.Pion.Double.to_bits left))
  let b := (_root_.Pion.I64.to_uint64 (_root_.Pion.Double.to_bits right))
  let magnitude_a := (_root_.Pion.U64.band a 9223372036854775807#u64)
  let magnitude_b := (_root_.Pion.U64.band b 9223372036854775807#u64)
  if ((magnitude_a == 0#u64) && (magnitude_b == 0#u64)) then
    _root_.Aeneas.Std.Result.ok 0#i32
  else
    let negative_a := (a != magnitude_a)
    let negative_b := (b != magnitude_b)
    if negative_a then
      if negative_b then
        let __t ← _root_.sqlite_verify_core.compare_u64 magnitude_a magnitude_b
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.neg __t)
      else
        _root_.Aeneas.Std.Result.ok (-1)#i32
    else
      if negative_b then
        _root_.Aeneas.Std.Result.ok 1#i32
      else
        let __t_2 ← _root_.sqlite_verify_core.compare_u64 magnitude_a magnitude_b
        _root_.Aeneas.Std.Result.ok __t_2

/-- `fn:sqlite_verify_core::storage_class` -/
def storage_class (value : _root_.sqlite_verify_core.DiskVal) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match value with
  | .Null =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .Integer _ =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .Real number =>
    _root_.Aeneas.Std.Result.ok (if (_root_.Pion.Double.is_nan number) then 0#i32 else 1#i32)
  | .Text _ =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .Blob _ =>
    _root_.Aeneas.Std.Result.ok 3#i32

/-- `fn:sqlite_verify_core::compare_int` -/
def compare_int (left : _root_.Aeneas.Std.I32) (right : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if left < right then (-1)#i32 else (if left > right then 1#i32 else 0#i32))

/-- `fn:sqlite_verify_core::ascii_lower` -/
def ascii_lower (byte : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (byte >= 65#i32)) && (_root_.Decidable.decide (byte <= 90#i32))) then (_root_.Pion.I32.add byte 32#i32) else byte)

def bytes_compare_loop0.body (__t : _root_.Aeneas.Std.I32) (left : _root_.Pion.ImmBytes) (right : _root_.Pion.ImmBytes) (nocase : _root_.Bool) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if i < __t then
    let __t_1 ← _root_.Pion.ImmBytes.get left i
    let a := (_root_.Pion.U8.to_int __t_1)
    let __t_2 ← _root_.Pion.ImmBytes.get right i
    let b := (_root_.Pion.U8.to_int __t_2)
    let order ← do
      if nocase then
        let __t_3 ← _root_.sqlite_verify_core.ascii_lower a
        let __t_4 ← _root_.sqlite_verify_core.ascii_lower b
        let __t_5 ← _root_.sqlite_verify_core.compare_int __t_3 __t_4
        _root_.Aeneas.Std.Result.ok __t_5
      else
        let __t_6 ← _root_.sqlite_verify_core.compare_int a b
        _root_.Aeneas.Std.Result.ok __t_6
    if order ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl order))
    else
      if (nocase && (a == 0#i32)) then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))
      else
        let i1 := (_root_.Pion.I32.add i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def bytes_compare_loop0 (__t : _root_.Aeneas.Std.I32) (left : _root_.Pion.ImmBytes) (right : _root_.Pion.ImmBytes) (nocase : _root_.Bool) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.sqlite_verify_core.bytes_compare_loop0.body __t left right nocase i) i

/-- `fn:sqlite_verify_core::bytes_compare` -/
def bytes_compare (left : _root_.Pion.ImmBytes) (left_len : _root_.Aeneas.Std.I32) (right : _root_.Pion.ImmBytes) (right_len : _root_.Aeneas.Std.I32) (nocase : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let common := (if left_len < right_len then left_len else right_len)
  let __t := common
  let i := 0#i32
  let __s ← _root_.sqlite_verify_core.bytes_compare_loop0 __t left right nocase i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    let __t_8 ← _root_.sqlite_verify_core.compare_int left_len right_len
    _root_.Aeneas.Std.Result.ok __t_8

/-- `fn:sqlite_verify_core::utf16_unit` -/
def utf16_unit (bytes : _root_.Pion.ImmBytes) (offset : _root_.Aeneas.Std.I32) (little_endian : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.ImmBytes.get bytes offset
  let a := (_root_.Pion.U8.to_int __t)
  let __t_1 ← _root_.Pion.ImmBytes.get bytes (_root_.Pion.I32.add offset 1#i32)
  let b := (_root_.Pion.U8.to_int __t_1)
  _root_.Aeneas.Std.Result.ok (if little_endian then (_root_.Pion.I32.add (_root_.Pion.I32.mul b 256#i32) a) else (_root_.Pion.I32.add (_root_.Pion.I32.mul a 256#i32) b))

/-- `fn:sqlite_verify_core::next_utf16` -/
def next_utf16 (bytes : _root_.Pion.ImmBytes) (offset : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (little_endian : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) := do
  let first ← _root_.sqlite_verify_core.utf16_unit bytes offset little_endian
  if (((_root_.Decidable.decide (first >= 55296#i32)) && (_root_.Decidable.decide (first < 57344#i32))) && (_root_.Decidable.decide ((_root_.Pion.I32.sub «end» offset) >= 4#i32))) then
    let second ← _root_.sqlite_verify_core.utf16_unit bytes (_root_.Pion.I32.add offset 2#i32) little_endian
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.add (_root_.Pion.I32.add 65536#i32 (_root_.Pion.I32.mul (_root_.Pion.I32.band first 1023#i32) 1024#i32)) (_root_.Pion.I32.band second 1023#i32)), (_root_.Pion.I32.add offset 4#i32))
  else
    _root_.Aeneas.Std.Result.ok (first, (_root_.Pion.I32.add offset 2#i32))

/-- `fn:sqlite_verify_core::utf8_width` -/
def utf8_width (scalar : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if scalar < 128#i32 then 1#i64 else (if scalar < 2048#i32 then 2#i64 else (if scalar < 65536#i32 then 3#i64 else 4#i64)))

def utf16_as_utf8_length_loop0.body («end» : _root_.Aeneas.Std.I32) (bytes : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (offset : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64)) := do
  if offset < «end» then
    let __t ← _root_.sqlite_verify_core.next_utf16 bytes offset «end» little_endian
    let (scalar, stop) := __t
    let __t_1 ← _root_.sqlite_verify_core.utf8_width scalar
    let size1 := (_root_.Pion.I64.add size __t_1)
    let offset1 := stop
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (offset1, size1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (offset, size))

def utf16_as_utf8_length_loop0 («end» : _root_.Aeneas.Std.I32) (bytes : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (offset : _root_.Aeneas.Std.I32) (size : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (offset, size) => _root_.sqlite_verify_core.utf16_as_utf8_length_loop0.body «end» bytes little_endian offset size) (offset, size)

/-- `fn:sqlite_verify_core::utf16_as_utf8_length` -/
def utf16_as_utf8_length (bytes : _root_.Pion.ImmBytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) (little_endian : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let offset := start
  let size := 0#i64
  let (offset1, size1) ← _root_.sqlite_verify_core.utf16_as_utf8_length_loop0 «end» bytes little_endian offset size
  _root_.Aeneas.Std.Result.ok size1

def trimmed_utf8_loop0.body (bytes : _root_.Pion.ImmBytes) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  let __t_2 ← do
    if «end» > 0#i32 then
      let __t_1 ← _root_.Pion.ImmBytes.get bytes (_root_.Pion.I32.sub «end» 1#i32)
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_1) == 32#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_2 then
    let end1 := (_root_.Pion.I32.sub «end» 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont end1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done «end»)

def trimmed_utf8_loop0 (bytes : _root_.Pion.ImmBytes) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun «end» => _root_.sqlite_verify_core.trimmed_utf8_loop0.body bytes «end») «end»

/-- `fn:sqlite_verify_core::trimmed_utf8` -/
def trimmed_utf8 (bytes : _root_.Pion.ImmBytes) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let «end» ← _root_.Pion.ImmBytes.length bytes
  let end1 ← _root_.sqlite_verify_core.trimmed_utf8_loop0 bytes «end»
  _root_.Aeneas.Std.Result.ok end1

def utf16_end_loop0.body («end» : _root_.Aeneas.Std.I32) (bytes : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (offset : _root_.Aeneas.Std.I32) (trimmed_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if offset < «end» then
    let __t_3 ← _root_.sqlite_verify_core.next_utf16 bytes offset «end» little_endian
    let (character, next) := __t_3
    let trimmed_end1 ← do
      if character ≠ 32#i32 then
        let trimmed_end2 := next
        _root_.Aeneas.Std.Result.ok trimmed_end2
      else
        _root_.Aeneas.Std.Result.ok trimmed_end
    let offset1 := next
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (offset1, trimmed_end1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (offset, trimmed_end))

def utf16_end_loop0 («end» : _root_.Aeneas.Std.I32) (bytes : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (offset : _root_.Aeneas.Std.I32) (trimmed_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (offset, trimmed_end) => _root_.sqlite_verify_core.utf16_end_loop0.body «end» bytes little_endian offset trimmed_end) (offset, trimmed_end)

/-- `fn:sqlite_verify_core::utf16_end` -/
def utf16_end (bytes : _root_.Pion.ImmBytes) (trim : _root_.Bool) (little_endian : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.ImmBytes.length bytes
  let «end» := (_root_.Pion.I32.band __t (-2)#i32)
  let __t_2 ← do
    if ((!trim) || («end» == 0#i32)) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.sqlite_verify_core.utf16_unit bytes (_root_.Pion.I32.sub «end» 2#i32) little_endian
      _root_.Aeneas.Std.Result.ok (__t_1 != 32#i32)
  if __t_2 then
    _root_.Aeneas.Std.Result.ok «end»
  else
    let offset := 0#i32
    let trimmed_end := 0#i32
    let (offset1, trimmed_end1) ← _root_.sqlite_verify_core.utf16_end_loop0 «end» bytes little_endian offset trimmed_end
    _root_.Aeneas.Std.Result.ok trimmed_end1

def compare_utf16_loop0.body (left_end : _root_.Aeneas.Std.I32) (right_end : _root_.Aeneas.Std.I32) (left : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (right : _root_.Pion.ImmBytes) (nocase : _root_.Bool) (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if ((_root_.Decidable.decide (a < left_end)) && (_root_.Decidable.decide (b < right_end))) then
    let __t_2 ← _root_.sqlite_verify_core.next_utf16 left a left_end little_endian
    let (x, next_a) := __t_2
    let __t_3 ← _root_.sqlite_verify_core.next_utf16 right b right_end little_endian
    let (y, next_b) := __t_3
    let order ← do
      if nocase then
        let __t_4 ← _root_.sqlite_verify_core.ascii_lower x
        let __t_5 ← _root_.sqlite_verify_core.ascii_lower y
        let __t_6 ← _root_.sqlite_verify_core.compare_int __t_4 __t_5
        _root_.Aeneas.Std.Result.ok __t_6
      else
        let __t_7 ← _root_.sqlite_verify_core.compare_int x y
        _root_.Aeneas.Std.Result.ok __t_7
    if order ≠ 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl order))
    else
      if (nocase && (x == 0#i32)) then
        let __t_9 ← _root_.sqlite_verify_core.utf16_as_utf8_length left next_a left_end little_endian
        let __t_10 ← _root_.sqlite_verify_core.utf16_as_utf8_length right next_b right_end little_endian
        let __t_11 ← _root_.sqlite_verify_core.compare_i64 __t_9 __t_10
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __t_11))
      else
        let a1 := next_a
        let b1 := next_b
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (a1, b1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (a, b)))

def compare_utf16_loop0 (left_end : _root_.Aeneas.Std.I32) (right_end : _root_.Aeneas.Std.I32) (left : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (right : _root_.Pion.ImmBytes) (nocase : _root_.Bool) (a : _root_.Aeneas.Std.I32) (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (a, b) => _root_.sqlite_verify_core.compare_utf16_loop0.body left_end right_end left little_endian right nocase a b) (a, b)

/-- `fn:sqlite_verify_core::compare_utf16` -/
def compare_utf16 (left : _root_.Pion.ImmBytes) (right : _root_.Pion.ImmBytes) (little_endian : _root_.Bool) (nocase : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let left_end ← _root_.sqlite_verify_core.utf16_end left (!nocase) little_endian
  let right_end ← _root_.sqlite_verify_core.utf16_end right (!nocase) little_endian
  let a := 0#i32
  let b := 0#i32
  let __s ← _root_.sqlite_verify_core.compare_utf16_loop0 left_end right_end left little_endian right nocase a b
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr (a1, b1) =>
    let __t_12 ← _root_.sqlite_verify_core.compare_int (_root_.Pion.I32.sub left_end a1) (_root_.Pion.I32.sub right_end b1)
    _root_.Aeneas.Std.Result.ok __t_12

/-- `fn:sqlite_verify_core::compare_text` -/
def compare_text (left : _root_.Pion.ImmBytes) (right : _root_.Pion.ImmBytes) (encoding : _root_.sqlite_verify_core.TextEnc) (collation : _root_.sqlite_verify_core.Collation) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t := (encoding, collation)
  match __t with
  | (_, .Binary) =>
    let __t_2 ← _root_.Pion.ImmBytes.length left
    let __t_3 ← _root_.Pion.ImmBytes.length right
    let __t_4 ← _root_.sqlite_verify_core.bytes_compare left __t_2 right __t_3 _root_.Bool.false
    _root_.Aeneas.Std.Result.ok __t_4
  | (.Utf8, .NoCase) =>
    let __t_5 ← _root_.Pion.ImmBytes.length left
    let __t_6 ← _root_.Pion.ImmBytes.length right
    let __t_7 ← _root_.sqlite_verify_core.bytes_compare left __t_5 right __t_6 _root_.Bool.true
    _root_.Aeneas.Std.Result.ok __t_7
  | (.Utf8, .RTrim) =>
    let __t_8 ← _root_.sqlite_verify_core.trimmed_utf8 left
    let __t_9 ← _root_.sqlite_verify_core.trimmed_utf8 right
    let __t_10 ← _root_.sqlite_verify_core.bytes_compare left __t_8 right __t_9 _root_.Bool.false
    _root_.Aeneas.Std.Result.ok __t_10
  | (.Utf16Le, .NoCase) =>
    let __t_11 ← _root_.sqlite_verify_core.compare_utf16 left right _root_.Bool.true _root_.Bool.true
    _root_.Aeneas.Std.Result.ok __t_11
  | (.Utf16Be, .NoCase) =>
    let __t_12 ← _root_.sqlite_verify_core.compare_utf16 left right _root_.Bool.false _root_.Bool.true
    _root_.Aeneas.Std.Result.ok __t_12
  | (.Utf16Le, .RTrim) =>
    let __t_13 ← _root_.sqlite_verify_core.compare_utf16 left right _root_.Bool.true _root_.Bool.false
    _root_.Aeneas.Std.Result.ok __t_13
  | (.Utf16Be, .RTrim) =>
    let __t_14 ← _root_.sqlite_verify_core.compare_utf16 left right _root_.Bool.false _root_.Bool.false
    _root_.Aeneas.Std.Result.ok __t_14

/-- `fn:sqlite_verify_core::compare_values` -/
def compare_values (left : _root_.sqlite_verify_core.DiskVal) (right : _root_.sqlite_verify_core.DiskVal) (encoding : _root_.sqlite_verify_core.TextEnc) (collation : _root_.sqlite_verify_core.Collation) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let class_left ← _root_.sqlite_verify_core.storage_class left
  let class_right ← _root_.sqlite_verify_core.storage_class right
  if class_left ≠ class_right then
    let __t_2 ← _root_.sqlite_verify_core.compare_int class_left class_right
    _root_.Aeneas.Std.Result.ok __t_2
  else
    if class_left = 0#i32 then
      _root_.Aeneas.Std.Result.ok 0#i32
    else
      let __t_3 := (left, right)
      match __t_3 with
      | (.Integer a, .Integer b) =>
        let __t_5 ← _root_.sqlite_verify_core.compare_i64 a b
        _root_.Aeneas.Std.Result.ok __t_5
      | (.Integer a_1, .Real b_1) =>
        let __t_6 ← _root_.sqlite_verify_core.compare_int_double a_1 b_1
        _root_.Aeneas.Std.Result.ok __t_6
      | (.Real a_2, .Integer b_2) =>
        let __t_7 ← _root_.sqlite_verify_core.compare_int_double b_2 a_2
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.neg __t_7)
      | (.Real a_3, .Real b_3) =>
        let __t_8 ← _root_.sqlite_verify_core.compare_reals a_3 b_3
        _root_.Aeneas.Std.Result.ok __t_8
      | (.Text a_4, .Text b_4) =>
        let __t_9 ← _root_.sqlite_verify_core.compare_text a_4 b_4 encoding collation
        _root_.Aeneas.Std.Result.ok __t_9
      | (.Blob a_5, .Blob b_5) =>
        let __t_10 ← _root_.Pion.ImmBytes.length a_5
        let __t_11 ← _root_.Pion.ImmBytes.length b_5
        let __t_12 ← _root_.sqlite_verify_core.bytes_compare a_5 __t_10 b_5 __t_11 _root_.Bool.false
        _root_.Aeneas.Std.Result.ok __t_12
      | _ =>
        _root_.Aeneas.Std.Result.ok 0#i32

/-- `fn:sqlite_verify_core::wal_append_frame` -/
def wal_append_frame (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (last_commit : _root_.Aeneas.Std.I32) (frame : _root_.sqlite_verify_core.WalFrame) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res ((_root_.Pion.Array _root_.sqlite_verify_core.WalFrame) × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError) := do
  let count ← _root_.Pion.Array.length frames
  if ((((_root_.Decidable.decide (last_commit < 0#i32)) || (_root_.Decidable.decide (last_commit > count))) || (count == 2147483647#i32)) || (frame.pgno == 0#u32)) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res ((_root_.Pion.Array _root_.sqlite_verify_core.WalFrame) × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))
  else
    let appended := (_root_.Pion.Array.copy frames)
    let appended1 := (_root_.Pion.Array.push appended frame)
    let __t_1 := appended1
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (__t_1, (if frame.commits then (_root_.Pion.I32.add count 1#i32) else last_commit)) : (_root_.Pion.Res ((_root_.Pion.Array _root_.sqlite_verify_core.WalFrame) × _root_.Aeneas.Std.I32) _root_.sqlite_verify_core.SqliteError))

def wal_resolve_page_loop0.body (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (pgno : _root_.Aeneas.Std.U32) (cursor : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Option _root_.Aeneas.Std.U64) _root_.Aeneas.Std.I32)) := do
  if cursor > 0#i32 then
    let cursor1 := (_root_.Pion.I32.sub cursor 1#i32)
    let frame ← _root_.Pion.Array.get frames cursor1
    if frame.pgno = pgno then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Option.some frame.version : (_root_.Option _root_.Aeneas.Std.U64))))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont cursor1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr cursor))

def wal_resolve_page_loop0 (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (pgno : _root_.Aeneas.Std.U32) (cursor : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.Aeneas.Std.U64) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun cursor => _root_.sqlite_verify_core.wal_resolve_page_loop0.body frames pgno cursor) cursor

/-- `fn:sqlite_verify_core::wal_resolve_page` -/
def wal_resolve_page (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (mx_frame : _root_.Aeneas.Std.I32) (last_commit : _root_.Aeneas.Std.I32) (pgno : _root_.Aeneas.Std.U32) (main : (_root_.Option _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  let count ← _root_.Pion.Array.length frames
  let visible := (if mx_frame < last_commit then mx_frame else last_commit)
  let cursor := (if visible < count then visible else count)
  let __s ← _root_.sqlite_verify_core.wal_resolve_page_loop0 frames pgno cursor
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr cursor1 =>
    _root_.Aeneas.Std.Result.ok main

/-- `fn:sqlite_verify_core::clamp_wal_mark` -/
def clamp_wal_mark (safe : _root_.Aeneas.Std.I32) (mark : (_root_.Option _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match mark with
  | .some frame =>
    _root_.Aeneas.Std.Result.ok (if frame >= safe then safe else (if frame < 0#i32 then 0#i32 else frame))
  | .none =>
    _root_.Aeneas.Std.Result.ok safe

def wal_safe_backfill_frame_loop0.body (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (safe : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32)) := do
  if safe > 0#i32 then
    let __t_4 ← _root_.Pion.Array.get frames (_root_.Pion.I32.sub safe 1#i32)
    if __t_4.commits then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl safe))
    else
      let safe1 := (_root_.Pion.I32.sub safe 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont safe1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr safe))

def wal_safe_backfill_frame_loop0 (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (safe : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun safe => _root_.sqlite_verify_core.wal_safe_backfill_frame_loop0.body frames safe) safe

/-- `fn:sqlite_verify_core::wal_safe_backfill_frame` -/
def wal_safe_backfill_frame (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (local_min_reader : (_root_.Option _root_.Aeneas.Std.I32)) (external_min_reader : (_root_.Option _root_.Aeneas.Std.I32)) (has_unmarked_reader : _root_.Bool) (other_writer_frame : (_root_.Option _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.Array.length frames
  let «local» ← _root_.sqlite_verify_core.clamp_wal_mark __t local_min_reader
  let external ← _root_.sqlite_verify_core.clamp_wal_mark «local» external_min_reader
  let fenced ← _root_.sqlite_verify_core.clamp_wal_mark external other_writer_frame
  let safe := (if has_unmarked_reader then 0#i32 else fenced)
  let __s ← _root_.sqlite_verify_core.wal_safe_backfill_frame_loop0 frames safe
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr safe1 =>
    _root_.Aeneas.Std.Result.ok 0#i32

def wal_backfill_page_loop0.body (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (pgno : _root_.Aeneas.Std.U32) (prev_backfilled : _root_.Aeneas.Std.I32) (safe : _root_.Aeneas.Std.I32) (main : (_root_.Option _root_.Aeneas.Std.U64)) (cursor : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum (_root_.Option _root_.Aeneas.Std.U64) _root_.Aeneas.Std.I32)) := do
  if cursor > 0#i32 then
    let cursor1 := (_root_.Pion.I32.sub cursor 1#i32)
    let frame ← _root_.Pion.Array.get frames cursor1
    if frame.pgno = pgno then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (if ((_root_.Decidable.decide (prev_backfilled <= cursor1)) && (_root_.Decidable.decide (cursor1 < safe))) then (_root_.Option.some frame.version : (_root_.Option _root_.Aeneas.Std.U64)) else main)))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont cursor1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr cursor))

def wal_backfill_page_loop0 (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (pgno : _root_.Aeneas.Std.U32) (prev_backfilled : _root_.Aeneas.Std.I32) (safe : _root_.Aeneas.Std.I32) (main : (_root_.Option _root_.Aeneas.Std.U64)) (cursor : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Option _root_.Aeneas.Std.U64) _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun cursor => _root_.sqlite_verify_core.wal_backfill_page_loop0.body frames pgno prev_backfilled safe main cursor) cursor

/-- `fn:sqlite_verify_core::wal_backfill_page` -/
def wal_backfill_page (frames : (_root_.Pion.Array _root_.sqlite_verify_core.WalFrame)) (prev_backfilled : _root_.Aeneas.Std.I32) (safe : _root_.Aeneas.Std.I32) (pgno : _root_.Aeneas.Std.U32) (main : (_root_.Option _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  let cursor ← _root_.Pion.Array.length frames
  let __s ← _root_.sqlite_verify_core.wal_backfill_page_loop0 frames pgno prev_backfilled safe main cursor
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr cursor1 =>
    _root_.Aeneas.Std.Result.ok main

/-- `fn:sqlite_verify_core::next_wal_checkpoint` -/
def next_wal_checkpoint (state : _root_.sqlite_verify_core.WalCheckpoint) (event : _root_.sqlite_verify_core.WalCheckpointEvent) (durable_commit : _root_.Aeneas.Std.I32) (min_reader_mark : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError) := do
  let __t := (state, event)
  match __t with
  | (.WalReady backfilled, .WalNext) =>
    if backfilled < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))
    else
      if ((_root_.Decidable.decide (backfilled >= durable_commit)) || (_root_.Decidable.decide (backfilled >= min_reader_mark))) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.WalCheckpoint.WalReady backfilled), (_root_.Option.none : (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo))) : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))
      else
        let frame := (_root_.Pion.I32.add backfilled 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.WalCheckpoint.WalWriting frame), (_root_.Option.some (_root_.sqlite_verify_core.WalCheckpointIo.WalWriteFrame frame) : (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo))) : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))
  | (.WalWriting frame_1, .WalWritten) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.WalCheckpoint.WalSyncing frame_1), (_root_.Option.some _root_.sqlite_verify_core.WalCheckpointIo.WalSyncDatabase : (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo))) : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))
  | (.WalSyncing frame_2, .WalSynced) =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok ((_root_.sqlite_verify_core.WalCheckpoint.WalReady frame_2), (_root_.Option.none : (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo))) : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))
  | _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.sqlite_verify_core.SqliteError.Corrupt : (_root_.Pion.Res (_root_.sqlite_verify_core.WalCheckpoint × (_root_.Option _root_.sqlite_verify_core.WalCheckpointIo)) _root_.sqlite_verify_core.SqliteError))

end sqlite_verify_core
