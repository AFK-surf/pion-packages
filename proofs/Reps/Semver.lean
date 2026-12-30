import PionLean.Refine
import Models.Semver
import Px.Semver
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.semver.Op.instPlain : Plain Pt.semver.Op := {}
namespace Pt.semver.Op
deriving instance ReflBEq, LawfulBEq for Pt.semver.Op
end Pt.semver.Op

instance Pt.semver.Prerelease.instRep : Rep _root_.semver.Prerelease Pt.semver.Prerelease where
  rel H F x y := match x, y with
    | .mk x0, .mk y0 => Rep.rel H F x0 y0
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.mono h h0
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.frame h h0
instance Pt.semver.Prerelease.instNoLocs : NoLocs _root_.semver.Prerelease := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun h0 => NoLocs.nl h0⟩
theorem Pt.semver.Prerelease.mk.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.semver.Prerelease.mk x0) (Pt.semver.Prerelease.mk y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.semver.Prerelease.mk.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.semver.Prerelease.mk x0) (Pt.semver.Prerelease.mk y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_semver_Prerelease_mk" : tactic => `(tactic| exact Pt.semver.Prerelease.mk.make (by prep))


instance Pt.semver.BuildMetadata.instRep : Rep _root_.semver.BuildMetadata Pt.semver.BuildMetadata where
  rel H F x y := match x, y with
    | .mk x0, .mk y0 => Rep.rel H F x0 y0
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.mono h h0
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.frame h h0
instance Pt.semver.BuildMetadata.instNoLocs : NoLocs _root_.semver.BuildMetadata := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun h0 => NoLocs.nl h0⟩
theorem Pt.semver.BuildMetadata.mk.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.semver.BuildMetadata.mk x0) (Pt.semver.BuildMetadata.mk y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.semver.BuildMetadata.mk.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.semver.BuildMetadata.mk x0) (Pt.semver.BuildMetadata.mk y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_semver_BuildMetadata_mk" : tactic => `(tactic| exact Pt.semver.BuildMetadata.mk.make (by prep))


instance Pt.semver.Version.instRep : Rep _root_.semver.Version Pt.semver.Version where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4, .mk y0 y1 y2 y3 y4 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ Rep.rel H F x3 y3 ∧ Rep.rel H F x4 y4
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, Rep.mono h h3, Rep.mono h h4⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, Rep.frame h h3, Rep.frame h h4⟩
instance Pt.semver.Version.instNoLocs : NoLocs _root_.semver.Version := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, NoLocs.nl h3, NoLocs.nl h4⟩⟩
theorem Pt.semver.Version.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : _root_.semver.Prerelease} {y3 : _} {x4 : _root_.semver.BuildMetadata} {y4 : _} (h : H.rep F (_root_.semver.Version.mk x0 x1 x2 x3 x4) (Pt.semver.Version.mk y0 y1 y2 y3 y4)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ H.rep F x3 y3 ∧ H.rep F x4 y4 := by
  have ⟨h0, h1, h2, h3, h4⟩ := h.rel
  exact ⟨h0, h1, h2, ⟨h3, h.dom⟩, ⟨h4, h.dom⟩⟩
theorem Pt.semver.Version.mk.make {H : Heap} {F3 F4 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : _root_.semver.Prerelease} {y3 : _} {x4 : _root_.semver.BuildMetadata} {y4 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) : H.rep (F3.or F4) (_root_.semver.Version.mk x0 x1 x2 x3 x4) (Pt.semver.Version.mk y0 y1 y2 y3 y4) := by
  refine ⟨⟨h0, h1, h2, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h3.dom l h | exact h4.dom l h | rcases h with h | h
macro "pclose_semver_Version_mk" : tactic => `(tactic| exact Pt.semver.Version.mk.make (by peq) (by peq) (by peq) (by prep) (by prep))
theorem Pt.semver.Version.major.same {H : Heap} {F : Locs} {x : _root_.semver.Version} {y : Pt.semver.Version} (h : H.rep F x y) : x.major = y.major := (by cases x; cases y; exact (Pt.semver.Version.mk.inv h).1)
theorem Pt.semver.Version.minor.same {H : Heap} {F : Locs} {x : _root_.semver.Version} {y : Pt.semver.Version} (h : H.rep F x y) : x.minor = y.minor := (by cases x; cases y; exact (Pt.semver.Version.mk.inv h).2.1)
theorem Pt.semver.Version.patch.same {H : Heap} {F : Locs} {x : _root_.semver.Version} {y : Pt.semver.Version} (h : H.rep F x y) : x.patch = y.patch := (by cases x; cases y; exact (Pt.semver.Version.mk.inv h).2.2.1)
theorem Pt.semver.Version.pre.rep {H : Heap} {F : Locs} {x : _root_.semver.Version} {y : Pt.semver.Version} (h : H.rep F x y) : H.rep F x.pre y.pre := (by cases x; cases y; exact (Pt.semver.Version.mk.inv h).2.2.2.1)
theorem Pt.semver.Version.build.rep {H : Heap} {F : Locs} {x : _root_.semver.Version} {y : Pt.semver.Version} (h : H.rep F x y) : H.rep F x.build y.build := (by cases x; cases y; exact (Pt.semver.Version.mk.inv h).2.2.2.2)

instance Pt.semver.Comparator.instRep : Rep _root_.semver.Comparator Pt.semver.Comparator where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4, .mk y0 y1 y2 y3 y4 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ x3 = y3 ∧ Rep.rel H F x4 y4
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, h3, Rep.mono h h4⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, h3, Rep.frame h h4⟩
instance Pt.semver.Comparator.instNoLocs : NoLocs _root_.semver.Comparator := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, h3, NoLocs.nl h4⟩⟩
theorem Pt.semver.Comparator.mk.inv {H : Heap} {F : Locs} {x0 : _root_.semver.Op} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : (Option Aeneas.Std.U64)} {y2 : _} {x3 : (Option Aeneas.Std.U64)} {y3 : _} {x4 : _root_.semver.Prerelease} {y4 : _} (h : H.rep F (_root_.semver.Comparator.mk x0 x1 x2 x3 x4) (Pt.semver.Comparator.mk y0 y1 y2 y3 y4)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ x3 = y3 ∧ H.rep F x4 y4 := by
  have ⟨h0, h1, h2, h3, h4⟩ := h.rel
  exact ⟨h0, h1, h2, h3, ⟨h4, h.dom⟩⟩
theorem Pt.semver.Comparator.mk.make {H : Heap} {F4 : Locs} {x0 : _root_.semver.Op} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : (Option Aeneas.Std.U64)} {y2 : _} {x3 : (Option Aeneas.Std.U64)} {y3 : _} {x4 : _root_.semver.Prerelease} {y4 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : x3 = y3) (h4 : H.rep F4 x4 y4) : H.rep F4 (_root_.semver.Comparator.mk x0 x1 x2 x3 x4) (Pt.semver.Comparator.mk y0 y1 y2 y3 y4) := by
  refine ⟨⟨h0, h1, h2, h3, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h4.dom l h
macro "pclose_semver_Comparator_mk" : tactic => `(tactic| exact Pt.semver.Comparator.mk.make (by peq) (by peq) (by peq) (by peq) (by prep))
theorem Pt.semver.Comparator.op.same {H : Heap} {F : Locs} {x : _root_.semver.Comparator} {y : Pt.semver.Comparator} (h : H.rep F x y) : x.op = y.op := (by cases x; cases y; exact (Pt.semver.Comparator.mk.inv h).1)
theorem Pt.semver.Comparator.major.same {H : Heap} {F : Locs} {x : _root_.semver.Comparator} {y : Pt.semver.Comparator} (h : H.rep F x y) : x.major = y.major := (by cases x; cases y; exact (Pt.semver.Comparator.mk.inv h).2.1)
theorem Pt.semver.Comparator.minor.same {H : Heap} {F : Locs} {x : _root_.semver.Comparator} {y : Pt.semver.Comparator} (h : H.rep F x y) : x.minor = y.minor := (by cases x; cases y; exact (Pt.semver.Comparator.mk.inv h).2.2.1)
theorem Pt.semver.Comparator.patch.same {H : Heap} {F : Locs} {x : _root_.semver.Comparator} {y : Pt.semver.Comparator} (h : H.rep F x y) : x.patch = y.patch := (by cases x; cases y; exact (Pt.semver.Comparator.mk.inv h).2.2.2.1)
theorem Pt.semver.Comparator.pre.rep {H : Heap} {F : Locs} {x : _root_.semver.Comparator} {y : Pt.semver.Comparator} (h : H.rep F x y) : H.rep F x.pre y.pre := (by cases x; cases y; exact (Pt.semver.Comparator.mk.inv h).2.2.2.2)
