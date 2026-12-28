import PionLean.Refine
import Models.Huffman
import Px.Huffman
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.huffman.HuffmanError.instPlain : Plain Pt.huffman.HuffmanError := {}
namespace Pt.huffman.HuffmanError
deriving instance ReflBEq, LawfulBEq for Pt.huffman.HuffmanError
end Pt.huffman.HuffmanError

instance Pt.huffman.HuffDecodeTables.instRep : Rep _root_.huffman.HuffDecodeTables Pt.huffman.HuffDecodeTables where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3, .mk y0 y1 y2 y3 => Rep.rel H F x0 y0 ∧ Rep.rel H F x1 y1 ∧ Rep.rel H F x2 y2 ∧ Rep.rel H F x3 y3
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨Rep.mono h h0, Rep.mono h h1, Rep.mono h h2, Rep.mono h h3⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨Rep.frame h h0, Rep.frame h h1, Rep.frame h h2, Rep.frame h h3⟩
theorem Pt.huffman.HuffDecodeTables.mk.inv {H : Heap} {F : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {x1 : (Pion.FixedArray Aeneas.Std.I32)} {y1 : _} {x2 : (Pion.FixedArray Aeneas.Std.I32)} {y2 : _} {x3 : (Pion.FixedArray Aeneas.Std.I32)} {y3 : _} (h : H.rep F (_root_.huffman.HuffDecodeTables.mk x0 x1 x2 x3) (Pt.huffman.HuffDecodeTables.mk y0 y1 y2 y3)) : H.rep F x0 y0 ∧ H.rep F x1 y1 ∧ H.rep F x2 y2 ∧ H.rep F x3 y3 := by
  have ⟨h0, h1, h2, h3⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩, ⟨h2, h.dom⟩, ⟨h3, h.dom⟩⟩
theorem Pt.huffman.HuffDecodeTables.mk.make {H : Heap} {F0 F1 F2 F3 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {x1 : (Pion.FixedArray Aeneas.Std.I32)} {y1 : _} {x2 : (Pion.FixedArray Aeneas.Std.I32)} {y2 : _} {x3 : (Pion.FixedArray Aeneas.Std.I32)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) : H.rep (((F0.or F1).or F2).or F3) (_root_.huffman.HuffDecodeTables.mk x0 x1 x2 x3) (Pt.huffman.HuffDecodeTables.mk y0 y1 y2 y3) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | exact h2.dom l h | exact h3.dom l h | rcases h with h | h
macro "pclose_huffman_HuffDecodeTables_mk" : tactic => `(tactic| exact Pt.huffman.HuffDecodeTables.mk.make (by prep) (by prep) (by prep) (by prep))
theorem Pt.huffman.HuffDecodeTables.lut12.rep {H : Heap} {F : Locs} {x : _root_.huffman.HuffDecodeTables} {y : Pt.huffman.HuffDecodeTables} (h : H.rep F x y) : H.rep F x.lut12 y.lut12 := (by cases x; cases y; exact (Pt.huffman.HuffDecodeTables.mk.inv h).1)
theorem Pt.huffman.HuffDecodeTables.left.rep {H : Heap} {F : Locs} {x : _root_.huffman.HuffDecodeTables} {y : Pt.huffman.HuffDecodeTables} (h : H.rep F x y) : H.rep F x.left y.left := (by cases x; cases y; exact (Pt.huffman.HuffDecodeTables.mk.inv h).2.1)
theorem Pt.huffman.HuffDecodeTables.right.rep {H : Heap} {F : Locs} {x : _root_.huffman.HuffDecodeTables} {y : Pt.huffman.HuffDecodeTables} (h : H.rep F x y) : H.rep F x.right y.right := (by cases x; cases y; exact (Pt.huffman.HuffDecodeTables.mk.inv h).2.2.1)
theorem Pt.huffman.HuffDecodeTables.leaf_sym.rep {H : Heap} {F : Locs} {x : _root_.huffman.HuffDecodeTables} {y : Pt.huffman.HuffDecodeTables} (h : H.rep F x y) : H.rep F x.leaf_sym y.leaf_sym := (by cases x; cases y; exact (Pt.huffman.HuffDecodeTables.mk.inv h).2.2.2)
