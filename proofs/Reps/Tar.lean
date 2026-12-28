import PionLean.Refine
import Models.Tar
import Px.Tar
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000


instance Pt.tar.TarError.instRep : Rep _root_.tar.TarError Pt.tar.TarError where
  rel H F x y := match x, y with
    | .InvalidHeader x0, .InvalidHeader y0 => Rep.rel H F x0 y0
    | .InvalidChecksum x0, .InvalidChecksum y0 => x0 = y0
    | .UnexpectedEof, .UnexpectedEof => True
    | .FieldTooLong x0, .FieldTooLong y0 => Rep.rel H F x0 y0
    | .WriteTooLong, .WriteTooLong => True
    | .WriteAfterClose, .WriteAfterClose => True
    | .IncompleteWrite x0, .IncompleteWrite y0 => x0 = y0
    | .InsecurePath x0, .InsecurePath y0 => Rep.rel H F x0 y0
    | .LimitExceeded x0, .LimitExceeded y0 => Rep.rel H F x0 y0
    | .InvalidSparse x0, .InvalidSparse y0 => Rep.rel H F x0 y0
    | .IoError x0, .IoError y0 => Rep.rel H F x0 y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h => h.elim
instance Pt.tar.TarError.instNoLocs : NoLocs _root_.tar.TarError := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h => h.elim⟩
theorem Pt.tar.TarError.InvalidHeader.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.InvalidHeader x0) (Pt.tar.TarError.InvalidHeader y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.InvalidHeader.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.InvalidHeader x0) (Pt.tar.TarError.InvalidHeader y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_InvalidHeader" : tactic => `(tactic| exact Pt.tar.TarError.InvalidHeader.make (by prep))
theorem Pt.tar.TarError.InvalidChecksum.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I64} {y0 : _} (h : H.rep F (_root_.tar.TarError.InvalidChecksum x0) (Pt.tar.TarError.InvalidChecksum y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.tar.TarError.InvalidChecksum.make {H : Heap}  {x0 : Aeneas.Std.I64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.tar.TarError.InvalidChecksum x0) (Pt.tar.TarError.InvalidChecksum y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_tar_TarError_InvalidChecksum" : tactic => `(tactic| exact Pt.tar.TarError.InvalidChecksum.make (by peq))
theorem Pt.tar.TarError.UnexpectedEof.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.tar.TarError.UnexpectedEof ) (Pt.tar.TarError.UnexpectedEof )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.tar.TarError.UnexpectedEof.make {H : Heap}    : H.rep .none (_root_.tar.TarError.UnexpectedEof ) (Pt.tar.TarError.UnexpectedEof ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_tar_TarError_UnexpectedEof" : tactic => `(tactic| exact Pt.tar.TarError.UnexpectedEof.make)
theorem Pt.tar.TarError.FieldTooLong.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.FieldTooLong x0) (Pt.tar.TarError.FieldTooLong y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.FieldTooLong.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.FieldTooLong x0) (Pt.tar.TarError.FieldTooLong y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_FieldTooLong" : tactic => `(tactic| exact Pt.tar.TarError.FieldTooLong.make (by prep))
theorem Pt.tar.TarError.WriteTooLong.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.tar.TarError.WriteTooLong ) (Pt.tar.TarError.WriteTooLong )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.tar.TarError.WriteTooLong.make {H : Heap}    : H.rep .none (_root_.tar.TarError.WriteTooLong ) (Pt.tar.TarError.WriteTooLong ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_tar_TarError_WriteTooLong" : tactic => `(tactic| exact Pt.tar.TarError.WriteTooLong.make)
theorem Pt.tar.TarError.WriteAfterClose.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.tar.TarError.WriteAfterClose ) (Pt.tar.TarError.WriteAfterClose )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.tar.TarError.WriteAfterClose.make {H : Heap}    : H.rep .none (_root_.tar.TarError.WriteAfterClose ) (Pt.tar.TarError.WriteAfterClose ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_tar_TarError_WriteAfterClose" : tactic => `(tactic| exact Pt.tar.TarError.WriteAfterClose.make)
theorem Pt.tar.TarError.IncompleteWrite.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I64} {y0 : _} (h : H.rep F (_root_.tar.TarError.IncompleteWrite x0) (Pt.tar.TarError.IncompleteWrite y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.tar.TarError.IncompleteWrite.make {H : Heap}  {x0 : Aeneas.Std.I64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.tar.TarError.IncompleteWrite x0) (Pt.tar.TarError.IncompleteWrite y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_tar_TarError_IncompleteWrite" : tactic => `(tactic| exact Pt.tar.TarError.IncompleteWrite.make (by peq))
theorem Pt.tar.TarError.InsecurePath.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.InsecurePath x0) (Pt.tar.TarError.InsecurePath y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.InsecurePath.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.InsecurePath x0) (Pt.tar.TarError.InsecurePath y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_InsecurePath" : tactic => `(tactic| exact Pt.tar.TarError.InsecurePath.make (by prep))
theorem Pt.tar.TarError.LimitExceeded.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.LimitExceeded x0) (Pt.tar.TarError.LimitExceeded y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.LimitExceeded.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.LimitExceeded x0) (Pt.tar.TarError.LimitExceeded y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_LimitExceeded" : tactic => `(tactic| exact Pt.tar.TarError.LimitExceeded.make (by prep))
theorem Pt.tar.TarError.InvalidSparse.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.InvalidSparse x0) (Pt.tar.TarError.InvalidSparse y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.InvalidSparse.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.InvalidSparse x0) (Pt.tar.TarError.InvalidSparse y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_InvalidSparse" : tactic => `(tactic| exact Pt.tar.TarError.InvalidSparse.make (by prep))
theorem Pt.tar.TarError.IoError.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.tar.TarError.IoError x0) (Pt.tar.TarError.IoError y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.tar.TarError.IoError.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.tar.TarError.IoError x0) (Pt.tar.TarError.IoError y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_tar_TarError_IoError" : tactic => `(tactic| exact Pt.tar.TarError.IoError.make (by prep))
