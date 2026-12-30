import PionLean.Refine
import Models.Time
import Px.Time
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.time.Date.instPlain : Plain Pt.time.Date := {}
instance Pt.time.Time.instPlain : Plain Pt.time.Time := {}
instance Pt.time.DateTime.instPlain : Plain Pt.time.DateTime := {}
instance Pt.time.Timestamp.instPlain : Plain Pt.time.Timestamp := {}
instance Pt.time.SignedDuration.instPlain : Plain Pt.time.SignedDuration := {}

instance Pt.time.TimeError.instRep : Rep _root_.time.TimeError Pt.time.TimeError where
  rel H F x y := match x, y with
    | .mk x0 x1, .mk y0 y1 => Rep.rel H F x0 y0 ∧ Rep.rel H F x1 y1
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨Rep.mono h h0, Rep.mono h h1⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨Rep.frame h h0, Rep.frame h h1⟩
instance Pt.time.TimeError.instNoLocs : NoLocs _root_.time.TimeError := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1⟩ => ⟨NoLocs.nl h0, NoLocs.nl h1⟩⟩
theorem Pt.time.TimeError.mk.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} {x1 : String} {y1 : _} (h : H.rep F (_root_.time.TimeError.mk x0 x1) (Pt.time.TimeError.mk y0 y1)) : H.rep F x0 y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩⟩
theorem Pt.time.TimeError.mk.make {H : Heap} {F0 F1 : Locs} {x0 : String} {y0 : _} {x1 : String} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) : H.rep (F0.or F1) (_root_.time.TimeError.mk x0 x1) (Pt.time.TimeError.mk y0 y1) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | rcases h with h | h
macro "pclose_time_TimeError_mk" : tactic => `(tactic| exact Pt.time.TimeError.mk.make (by prep) (by prep))
theorem Pt.time.TimeError.code_.rep {H : Heap} {F : Locs} {x : _root_.time.TimeError} {y : Pt.time.TimeError} (h : H.rep F x y) : H.rep F x.code y.code_ := (by cases x; cases y; exact (Pt.time.TimeError.mk.inv h).1)
theorem Pt.time.TimeError.message.rep {H : Heap} {F : Locs} {x : _root_.time.TimeError} {y : Pt.time.TimeError} (h : H.rep F x y) : H.rep F x.message y.message := (by cases x; cases y; exact (Pt.time.TimeError.mk.inv h).2)
