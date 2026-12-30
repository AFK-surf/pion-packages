import PionLean.Refine
import Models.Cron
import Px.Cron
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.cron.DateTime.instPlain : Plain Pt.cron.DateTime := {}

instance Pt.cron.Cron.instRep : Rep _root_.cron.Cron Pt.cron.Cron where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15, .mk y0 y1 y2 y3 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ x3 = y3 ∧ x4 = y4 ∧ x5 = y5 ∧ x6 = y6 ∧ x7 = y7 ∧ x8 = y8 ∧ x9 = y9 ∧ x10 = y10 ∧ x11 = y11 ∧ x12 = y12 ∧ x13 = y13 ∧ Rep.rel H F x14 y14 ∧ Rep.rel H F x15 y15
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14, h15⟩ => ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, Rep.mono h h14, Rep.mono h h15⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14, h15⟩ => ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, Rep.frame h h14, Rep.frame h h15⟩
instance Pt.cron.Cron.instNoLocs : NoLocs _root_.cron.Cron := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14, h15⟩ => ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, NoLocs.nl h14, NoLocs.nl h15⟩⟩
theorem Pt.cron.Cron.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : Aeneas.Std.U64} {y3 : _} {x4 : Aeneas.Std.U64} {y4 : _} {x5 : Aeneas.Std.U64} {y5 : _} {x6 : Aeneas.Std.U32} {y6 : _} {x7 : Aeneas.Std.U64} {y7 : _} {x8 : Aeneas.Std.U64} {y8 : _} {x9 : Aeneas.Std.U32} {y9 : _} {x10 : Aeneas.Std.U64} {y10 : _} {x11 : Aeneas.Std.I32} {y11 : _} {x12 : Aeneas.Std.I32} {y12 : _} {x13 : Aeneas.Std.I32} {y13 : _} {x14 : String} {y14 : _} {x15 : String} {y15 : _} (h : H.rep F (_root_.cron.Cron.mk x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15) (Pt.cron.Cron.mk y0 y1 y2 y3 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ x3 = y3 ∧ x4 = y4 ∧ x5 = y5 ∧ x6 = y6 ∧ x7 = y7 ∧ x8 = y8 ∧ x9 = y9 ∧ x10 = y10 ∧ x11 = y11 ∧ x12 = y12 ∧ x13 = y13 ∧ H.rep F x14 y14 ∧ H.rep F x15 y15 := by
  have ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, h14, h15⟩ := h.rel
  exact ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, ⟨h14, h.dom⟩, ⟨h15, h.dom⟩⟩
theorem Pt.cron.Cron.mk.make {H : Heap} {F14 F15 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : Aeneas.Std.U64} {y3 : _} {x4 : Aeneas.Std.U64} {y4 : _} {x5 : Aeneas.Std.U64} {y5 : _} {x6 : Aeneas.Std.U32} {y6 : _} {x7 : Aeneas.Std.U64} {y7 : _} {x8 : Aeneas.Std.U64} {y8 : _} {x9 : Aeneas.Std.U32} {y9 : _} {x10 : Aeneas.Std.U64} {y10 : _} {x11 : Aeneas.Std.I32} {y11 : _} {x12 : Aeneas.Std.I32} {y12 : _} {x13 : Aeneas.Std.I32} {y13 : _} {x14 : String} {y14 : _} {x15 : String} {y15 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : x3 = y3) (h4 : x4 = y4) (h5 : x5 = y5) (h6 : x6 = y6) (h7 : x7 = y7) (h8 : x8 = y8) (h9 : x9 = y9) (h10 : x10 = y10) (h11 : x11 = y11) (h12 : x12 = y12) (h13 : x13 = y13) (h14 : H.rep F14 x14 y14) (h15 : H.rep F15 x15 y15) : H.rep (F14.or F15) (_root_.cron.Cron.mk x0 x1 x2 x3 x4 x5 x6 x7 x8 x9 x10 x11 x12 x13 x14 x15) (Pt.cron.Cron.mk y0 y1 y2 y3 y4 y5 y6 y7 y8 y9 y10 y11 y12 y13 y14 y15) := by
  refine ⟨⟨h0, h1, h2, h3, h4, h5, h6, h7, h8, h9, h10, h11, h12, h13, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h14.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h15.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h14.dom l h | exact h15.dom l h | rcases h with h | h
macro "pclose_cron_Cron_mk" : tactic => `(tactic| exact Pt.cron.Cron.mk.make (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by peq) (by prep) (by prep))
theorem Pt.cron.Cron.seconds_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.seconds_mask = y.seconds_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).1)
theorem Pt.cron.Cron.minutes_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.minutes_mask = y.minutes_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.1)
theorem Pt.cron.Cron.hours_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.hours_mask = y.hours_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.1)
theorem Pt.cron.Cron.dom_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dom_mask = y.dom_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.1)
theorem Pt.cron.Cron.months_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.months_mask = y.months_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.1)
theorem Pt.cron.Cron.dow_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dow_mask = y.dow_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.1)
theorem Pt.cron.Cron.flags.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.flags = y.flags := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.1)
theorem Pt.cron.Cron.dom_last_offset_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dom_last_offset_mask = y.dom_last_offset_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.dom_nearest_weekday_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dom_nearest_weekday_mask = y.dom_nearest_weekday_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.dow_last_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dow_last_mask = y.dow_last_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.dow_nth_mask.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.dow_nth_mask = y.dow_nth_mask := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.year_min.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.year_min = y.year_min := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.year_max.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.year_max = y.year_max := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.year_step.same {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : x.year_step = y.year_step := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.year_spec.rep {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : H.rep F x.year_spec y.year_spec := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.2.2.2.2.1)
theorem Pt.cron.Cron.year_bitmap.rep {H : Heap} {F : Locs} {x : _root_.cron.Cron} {y : Pt.cron.Cron} (h : H.rep F x y) : H.rep F x.year_bitmap y.year_bitmap := (by cases x; cases y; exact (Pt.cron.Cron.mk.inv h).2.2.2.2.2.2.2.2.2.2.2.2.2.2.2)

instance Pt.cron.CronError.instRep : Rep _root_.cron.CronError Pt.cron.CronError where
  rel H F x y := match x, y with
    | .EmptyExpression, .EmptyExpression => True
    | .InvalidFieldCount x0, .InvalidFieldCount y0 => x0 = y0
    | .InvalidSyntax x0, .InvalidSyntax y0 => Rep.rel H F x0 y0
    | .InvalidValue x0, .InvalidValue y0 => Rep.rel H F x0 y0
    | .OutOfRange x0, .OutOfRange y0 => Rep.rel H F x0 y0
    | .InvalidStep x0, .InvalidStep y0 => Rep.rel H F x0 y0
    | .InvalidRange x0, .InvalidRange y0 => Rep.rel H F x0 y0
    | .UnsupportedMacro x0, .UnsupportedMacro y0 => Rep.rel H F x0 y0
    | .InvalidDateTime x0, .InvalidDateTime y0 => Rep.rel H F x0 y0
    | .NoMatchingTime, .NoMatchingTime => True
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun h => h.elim
instance Pt.cron.CronError.instNoLocs : NoLocs _root_.cron.CronError := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun h => h.elim⟩
theorem Pt.cron.CronError.EmptyExpression.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cron.CronError.EmptyExpression ) (Pt.cron.CronError.EmptyExpression )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cron.CronError.EmptyExpression.make {H : Heap}    : H.rep .none (_root_.cron.CronError.EmptyExpression ) (Pt.cron.CronError.EmptyExpression ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cron_CronError_EmptyExpression" : tactic => `(tactic| exact Pt.cron.CronError.EmptyExpression.make)
theorem Pt.cron.CronError.InvalidFieldCount.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidFieldCount x0) (Pt.cron.CronError.InvalidFieldCount y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.cron.CronError.InvalidFieldCount.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.cron.CronError.InvalidFieldCount x0) (Pt.cron.CronError.InvalidFieldCount y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cron_CronError_InvalidFieldCount" : tactic => `(tactic| exact Pt.cron.CronError.InvalidFieldCount.make (by peq))
theorem Pt.cron.CronError.InvalidSyntax.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidSyntax x0) (Pt.cron.CronError.InvalidSyntax y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.InvalidSyntax.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.InvalidSyntax x0) (Pt.cron.CronError.InvalidSyntax y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_InvalidSyntax" : tactic => `(tactic| exact Pt.cron.CronError.InvalidSyntax.make (by prep))
theorem Pt.cron.CronError.InvalidValue.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidValue x0) (Pt.cron.CronError.InvalidValue y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.InvalidValue.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.InvalidValue x0) (Pt.cron.CronError.InvalidValue y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_InvalidValue" : tactic => `(tactic| exact Pt.cron.CronError.InvalidValue.make (by prep))
theorem Pt.cron.CronError.OutOfRange.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.OutOfRange x0) (Pt.cron.CronError.OutOfRange y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.OutOfRange.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.OutOfRange x0) (Pt.cron.CronError.OutOfRange y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_OutOfRange" : tactic => `(tactic| exact Pt.cron.CronError.OutOfRange.make (by prep))
theorem Pt.cron.CronError.InvalidStep.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidStep x0) (Pt.cron.CronError.InvalidStep y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.InvalidStep.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.InvalidStep x0) (Pt.cron.CronError.InvalidStep y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_InvalidStep" : tactic => `(tactic| exact Pt.cron.CronError.InvalidStep.make (by prep))
theorem Pt.cron.CronError.InvalidRange.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidRange x0) (Pt.cron.CronError.InvalidRange y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.InvalidRange.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.InvalidRange x0) (Pt.cron.CronError.InvalidRange y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_InvalidRange" : tactic => `(tactic| exact Pt.cron.CronError.InvalidRange.make (by prep))
theorem Pt.cron.CronError.UnsupportedMacro.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.UnsupportedMacro x0) (Pt.cron.CronError.UnsupportedMacro y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.UnsupportedMacro.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.UnsupportedMacro x0) (Pt.cron.CronError.UnsupportedMacro y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_UnsupportedMacro" : tactic => `(tactic| exact Pt.cron.CronError.UnsupportedMacro.make (by prep))
theorem Pt.cron.CronError.InvalidDateTime.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.cron.CronError.InvalidDateTime x0) (Pt.cron.CronError.InvalidDateTime y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cron.CronError.InvalidDateTime.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cron.CronError.InvalidDateTime x0) (Pt.cron.CronError.InvalidDateTime y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cron_CronError_InvalidDateTime" : tactic => `(tactic| exact Pt.cron.CronError.InvalidDateTime.make (by prep))
theorem Pt.cron.CronError.NoMatchingTime.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cron.CronError.NoMatchingTime ) (Pt.cron.CronError.NoMatchingTime )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cron.CronError.NoMatchingTime.make {H : Heap}    : H.rep .none (_root_.cron.CronError.NoMatchingTime ) (Pt.cron.CronError.NoMatchingTime ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cron_CronError_NoMatchingTime" : tactic => `(tactic| exact Pt.cron.CronError.NoMatchingTime.make)
