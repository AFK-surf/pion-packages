import PionLean.Refine
import Models.SqliteVerifyCore
import Px.SqliteVerifyCore
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.sqlite_verify_core.TextEnc.instPlain : Plain Pt.sqlite_verify_core.TextEnc := {}
namespace Pt.sqlite_verify_core.TextEnc
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.TextEnc
end Pt.sqlite_verify_core.TextEnc
instance Pt.sqlite_verify_core.DbHeader.instPlain : Plain Pt.sqlite_verify_core.DbHeader := {}
instance Pt.sqlite_verify_core.LocalSpan.instPlain : Plain Pt.sqlite_verify_core.LocalSpan := {}
instance Pt.sqlite_verify_core.PageLayout.instPlain : Plain Pt.sqlite_verify_core.PageLayout := {}
instance Pt.sqlite_verify_core.FreeSpaceEdit.instPlain : Plain Pt.sqlite_verify_core.FreeSpaceEdit := {}
instance Pt.sqlite_verify_core.InsertPlan.instPlain : Plain Pt.sqlite_verify_core.InsertPlan := {}
instance Pt.sqlite_verify_core.WalFrame.instPlain : Plain Pt.sqlite_verify_core.WalFrame := {}
instance Pt.sqlite_verify_core.SqliteError.instPlain : Plain Pt.sqlite_verify_core.SqliteError := {}
namespace Pt.sqlite_verify_core.SqliteError
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.SqliteError
end Pt.sqlite_verify_core.SqliteError
instance Pt.sqlite_verify_core.IndexAffinity.instPlain : Plain Pt.sqlite_verify_core.IndexAffinity := {}
namespace Pt.sqlite_verify_core.IndexAffinity
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.IndexAffinity
end Pt.sqlite_verify_core.IndexAffinity
instance Pt.sqlite_verify_core.IndexCoercion.instPlain : Plain Pt.sqlite_verify_core.IndexCoercion := {}
namespace Pt.sqlite_verify_core.IndexCoercion
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.IndexCoercion
end Pt.sqlite_verify_core.IndexCoercion
instance Pt.sqlite_verify_core.Collation.instPlain : Plain Pt.sqlite_verify_core.Collation := {}
namespace Pt.sqlite_verify_core.Collation
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.Collation
end Pt.sqlite_verify_core.Collation
instance Pt.sqlite_verify_core.IndexPredicate.instPlain : Plain Pt.sqlite_verify_core.IndexPredicate := {}
namespace Pt.sqlite_verify_core.IndexPredicate
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.IndexPredicate
end Pt.sqlite_verify_core.IndexPredicate
instance Pt.sqlite_verify_core.JournalState.instPlain : Plain Pt.sqlite_verify_core.JournalState := {}
namespace Pt.sqlite_verify_core.JournalState
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.JournalState
end Pt.sqlite_verify_core.JournalState
instance Pt.sqlite_verify_core.JournalEvent.instPlain : Plain Pt.sqlite_verify_core.JournalEvent := {}
namespace Pt.sqlite_verify_core.JournalEvent
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.JournalEvent
end Pt.sqlite_verify_core.JournalEvent
instance Pt.sqlite_verify_core.IoOp.instPlain : Plain Pt.sqlite_verify_core.IoOp := {}
namespace Pt.sqlite_verify_core.IoOp
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.IoOp
end Pt.sqlite_verify_core.IoOp
instance Pt.sqlite_verify_core.JournalMode.instPlain : Plain Pt.sqlite_verify_core.JournalMode := {}
namespace Pt.sqlite_verify_core.JournalMode
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.JournalMode
end Pt.sqlite_verify_core.JournalMode
instance Pt.sqlite_verify_core.TxJournalSm.instPlain : Plain Pt.sqlite_verify_core.TxJournalSm := {}
instance Pt.sqlite_verify_core.TxJournalEvent.instPlain : Plain Pt.sqlite_verify_core.TxJournalEvent := {}
namespace Pt.sqlite_verify_core.TxJournalEvent
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.TxJournalEvent
end Pt.sqlite_verify_core.TxJournalEvent
instance Pt.sqlite_verify_core.TxIoOp.instPlain : Plain Pt.sqlite_verify_core.TxIoOp := {}
instance Pt.sqlite_verify_core.WalCheckpoint.instPlain : Plain Pt.sqlite_verify_core.WalCheckpoint := {}
instance Pt.sqlite_verify_core.WalCheckpointEvent.instPlain : Plain Pt.sqlite_verify_core.WalCheckpointEvent := {}
namespace Pt.sqlite_verify_core.WalCheckpointEvent
deriving instance ReflBEq, LawfulBEq for Pt.sqlite_verify_core.WalCheckpointEvent
end Pt.sqlite_verify_core.WalCheckpointEvent
instance Pt.sqlite_verify_core.WalCheckpointIo.instPlain : Plain Pt.sqlite_verify_core.WalCheckpointIo := {}

instance Pt.sqlite_verify_core.KeySplit.instRep : Rep _root_.sqlite_verify_core.KeySplit Pt.sqlite_verify_core.KeySplit where
  rel H F x y := match x, y with
    | .mk x0 x1 x2, .mk y0 y1 y2 => Rep.rel H F x0 y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.mono h h0, h1, Rep.mono h h2⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.frame h h0, h1, Rep.frame h h2⟩
theorem Pt.sqlite_verify_core.KeySplit.mk.inv {H : Heap} {F : Locs} {x0 : (Pion.Array Aeneas.Std.I64)} {y0 : _} {x1 : Aeneas.Std.I64} {y1 : _} {x2 : (Pion.Array Aeneas.Std.I64)} {y2 : _} (h : H.rep F (_root_.sqlite_verify_core.KeySplit.mk x0 x1 x2) (Pt.sqlite_verify_core.KeySplit.mk y0 y1 y2)) : H.rep F x0 y0 ∧ x1 = y1 ∧ H.rep F x2 y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, h1, ⟨h2, h.dom⟩⟩
theorem Pt.sqlite_verify_core.KeySplit.mk.make {H : Heap} {F0 F2 : Locs} {x0 : (Pion.Array Aeneas.Std.I64)} {y0 : _} {x1 : Aeneas.Std.I64} {y1 : _} {x2 : (Pion.Array Aeneas.Std.I64)} {y2 : _} (h0 : H.rep F0 x0 y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) : H.rep (F0.or F2) (_root_.sqlite_verify_core.KeySplit.mk x0 x1 x2) (Pt.sqlite_verify_core.KeySplit.mk y0 y1 y2) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h2.dom l h | rcases h with h | h
macro "pclose_sqlite_verify_core_KeySplit_mk" : tactic => `(tactic| exact Pt.sqlite_verify_core.KeySplit.mk.make (by prep) (by peq) (by prep))
theorem Pt.sqlite_verify_core.KeySplit.left.rep {H : Heap} {F : Locs} {x : _root_.sqlite_verify_core.KeySplit} {y : Pt.sqlite_verify_core.KeySplit} (h : H.rep F x y) : H.rep F x.left y.left := (by cases x; cases y; exact (Pt.sqlite_verify_core.KeySplit.mk.inv h).1)
theorem Pt.sqlite_verify_core.KeySplit.divider.same {H : Heap} {F : Locs} {x : _root_.sqlite_verify_core.KeySplit} {y : Pt.sqlite_verify_core.KeySplit} (h : H.rep F x y) : x.divider = y.divider := (by cases x; cases y; exact (Pt.sqlite_verify_core.KeySplit.mk.inv h).2.1)
theorem Pt.sqlite_verify_core.KeySplit.right.rep {H : Heap} {F : Locs} {x : _root_.sqlite_verify_core.KeySplit} {y : Pt.sqlite_verify_core.KeySplit} (h : H.rep F x y) : H.rep F x.right y.right := (by cases x; cases y; exact (Pt.sqlite_verify_core.KeySplit.mk.inv h).2.2)

instance Pt.sqlite_verify_core.RollbackImage.instRep : Rep _root_.sqlite_verify_core.RollbackImage Pt.sqlite_verify_core.RollbackImage where
  rel H F x y := match x, y with
    | .UnchangedPage, .UnchangedPage => True
    | .BeforeImage x0, .BeforeImage y0 => Rep.rel H F x0 y0
    | .AppendedPage, .AppendedPage => True
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun h => h.elim
instance Pt.sqlite_verify_core.RollbackImage.instNoLocs : NoLocs _root_.sqlite_verify_core.RollbackImage := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun h => h.elim⟩
theorem Pt.sqlite_verify_core.RollbackImage.UnchangedPage.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.sqlite_verify_core.RollbackImage.UnchangedPage ) (Pt.sqlite_verify_core.RollbackImage.UnchangedPage )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.sqlite_verify_core.RollbackImage.UnchangedPage.make {H : Heap}    : H.rep .none (_root_.sqlite_verify_core.RollbackImage.UnchangedPage ) (Pt.sqlite_verify_core.RollbackImage.UnchangedPage ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_sqlite_verify_core_RollbackImage_UnchangedPage" : tactic => `(tactic| exact Pt.sqlite_verify_core.RollbackImage.UnchangedPage.make)
theorem Pt.sqlite_verify_core.RollbackImage.BeforeImage.inv {H : Heap} {F : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h : H.rep F (_root_.sqlite_verify_core.RollbackImage.BeforeImage x0) (Pt.sqlite_verify_core.RollbackImage.BeforeImage y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.sqlite_verify_core.RollbackImage.BeforeImage.make {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.sqlite_verify_core.RollbackImage.BeforeImage x0) (Pt.sqlite_verify_core.RollbackImage.BeforeImage y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_sqlite_verify_core_RollbackImage_BeforeImage" : tactic => `(tactic| exact Pt.sqlite_verify_core.RollbackImage.BeforeImage.make (by prep))
theorem Pt.sqlite_verify_core.RollbackImage.AppendedPage.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.sqlite_verify_core.RollbackImage.AppendedPage ) (Pt.sqlite_verify_core.RollbackImage.AppendedPage )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.sqlite_verify_core.RollbackImage.AppendedPage.make {H : Heap}    : H.rep .none (_root_.sqlite_verify_core.RollbackImage.AppendedPage ) (Pt.sqlite_verify_core.RollbackImage.AppendedPage ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_sqlite_verify_core_RollbackImage_AppendedPage" : tactic => `(tactic| exact Pt.sqlite_verify_core.RollbackImage.AppendedPage.make)

instance Pt.sqlite_verify_core.DiskVal.instRep : Rep _root_.sqlite_verify_core.DiskVal Pt.sqlite_verify_core.DiskVal where
  rel H F x y := match x, y with
    | .Null, .Null => True
    | .Integer x0, .Integer y0 => x0 = y0
    | .Real x0, .Real y0 => x0 = y0
    | .Text x0, .Text y0 => Rep.rel H F x0 y0
    | .Blob x0, .Blob y0 => Rep.rel H F x0 y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h => h.elim
instance Pt.sqlite_verify_core.DiskVal.instNoLocs : NoLocs _root_.sqlite_verify_core.DiskVal := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h => h.elim⟩
theorem Pt.sqlite_verify_core.DiskVal.Null.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.sqlite_verify_core.DiskVal.Null ) (Pt.sqlite_verify_core.DiskVal.Null )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.sqlite_verify_core.DiskVal.Null.make {H : Heap}    : H.rep .none (_root_.sqlite_verify_core.DiskVal.Null ) (Pt.sqlite_verify_core.DiskVal.Null ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_sqlite_verify_core_DiskVal_Null" : tactic => `(tactic| exact Pt.sqlite_verify_core.DiskVal.Null.make)
theorem Pt.sqlite_verify_core.DiskVal.Integer.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I64} {y0 : _} (h : H.rep F (_root_.sqlite_verify_core.DiskVal.Integer x0) (Pt.sqlite_verify_core.DiskVal.Integer y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.sqlite_verify_core.DiskVal.Integer.make {H : Heap}  {x0 : Aeneas.Std.I64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.sqlite_verify_core.DiskVal.Integer x0) (Pt.sqlite_verify_core.DiskVal.Integer y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_sqlite_verify_core_DiskVal_Integer" : tactic => `(tactic| exact Pt.sqlite_verify_core.DiskVal.Integer.make (by peq))
theorem Pt.sqlite_verify_core.DiskVal.Real.inv {H : Heap} {F : Locs} {x0 : Pion.Double} {y0 : _} (h : H.rep F (_root_.sqlite_verify_core.DiskVal.Real x0) (Pt.sqlite_verify_core.DiskVal.Real y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.sqlite_verify_core.DiskVal.Real.make {H : Heap}  {x0 : Pion.Double} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.sqlite_verify_core.DiskVal.Real x0) (Pt.sqlite_verify_core.DiskVal.Real y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_sqlite_verify_core_DiskVal_Real" : tactic => `(tactic| exact Pt.sqlite_verify_core.DiskVal.Real.make (by peq))
theorem Pt.sqlite_verify_core.DiskVal.Text.inv {H : Heap} {F : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h : H.rep F (_root_.sqlite_verify_core.DiskVal.Text x0) (Pt.sqlite_verify_core.DiskVal.Text y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.sqlite_verify_core.DiskVal.Text.make {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.sqlite_verify_core.DiskVal.Text x0) (Pt.sqlite_verify_core.DiskVal.Text y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_sqlite_verify_core_DiskVal_Text" : tactic => `(tactic| exact Pt.sqlite_verify_core.DiskVal.Text.make (by prep))
theorem Pt.sqlite_verify_core.DiskVal.Blob.inv {H : Heap} {F : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h : H.rep F (_root_.sqlite_verify_core.DiskVal.Blob x0) (Pt.sqlite_verify_core.DiskVal.Blob y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.sqlite_verify_core.DiskVal.Blob.make {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.sqlite_verify_core.DiskVal.Blob x0) (Pt.sqlite_verify_core.DiskVal.Blob y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_sqlite_verify_core_DiskVal_Blob" : tactic => `(tactic| exact Pt.sqlite_verify_core.DiskVal.Blob.make (by prep))
