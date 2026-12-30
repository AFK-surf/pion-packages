import PionLean.Refine
import Models.Wireguard
import Px.Wireguard
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.wireguard.Tai64n.instPlain : Plain Pt.wireguard.Tai64n := {}
instance Pt.wireguard.Rotation.instPlain : Plain Pt.wireguard.Rotation := {}
namespace Pt.wireguard.Rotation
deriving instance ReflBEq, LawfulBEq for Pt.wireguard.Rotation
end Pt.wireguard.Rotation
instance Pt.wireguard.Slot.instPlain : Plain Pt.wireguard.Slot := {}
namespace Pt.wireguard.Slot
deriving instance ReflBEq, LawfulBEq for Pt.wireguard.Slot
end Pt.wireguard.Slot

instance Pt.wireguard.ReplayWindow.instRep : Rep _root_.wireguard.ReplayWindow Addr where
  rel H F x a := ∃ (c : Pt.wireguard.ReplayWindow) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.high = c.high ∧ Rep.rel H (F.Part t 1) x.blocks c.blocks
  mono h := fun ⟨c, t, h0, h1, ht, p0, r1⟩ => ⟨c, t, h0, h _ h1, ht, p0, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r1⟩
  frame h := fun ⟨c, t, h0, h1, ht, p0, r1⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p0, Rep.frame (fun l hl => h l hl.1) r1⟩
theorem Pt.wireguard.ReplayWindow.open {H : Heap} {F : Locs} {x : _root_.wireguard.ReplayWindow} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.wireguard.ReplayWindow) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.high = c.high ∧ H.rep (F.Part t 1) x.blocks c.blocks := by
  obtain ⟨c, t, h0, h1, ht, p0, r1⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p0, ⟨r1, fun l hl => h.dom l hl.1⟩⟩
theorem Pt.wireguard.ReplayWindow.close {H : Heap} {F : Locs} {x : _root_.wireguard.ReplayWindow} {a : Addr} {t : Loc → Nat} {c : Pt.wireguard.ReplayWindow} (h0 : H.at _ a c)
    (r1 : H.rep (F.Part t 1) x.blocks c.blocks) (p0 : x.high = c.high)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p0, r1.rel⟩, hF⟩
theorem Pt.wireguard.ReplayWindow.close1 {H : Heap} {F : Locs} {x : _root_.wireguard.ReplayWindow} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.wireguard.ReplayWindow} (h0 : H.at _ a c)
     (r1 : H.rep G x.blocks c.blocks) (p0 : x.high = c.high)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 1, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, Rep.mono (fun _ => Locs.retag_new hd) r1.rel⟩,
    fun l h => h.elim (hF l) (r1.dom l)⟩
open Classical in
theorem Pt.wireguard.ReplayWindow.closeNew {H : Heap} {x : _root_.wireguard.ReplayWindow} {a : Addr} {G1 : Locs} {c : Pt.wireguard.ReplayWindow} (h0 : H.at _ a c)
    (r1 : H.rep G1 x.blocks c.blocks) (p0 : x.high = c.high)
    (e1 : (Locs.one a).Disj G1) : H.rep ((Locs.one a).or G1) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else if G1 l then 1 else 0, h0, .inl rfl, if_pos rfl, p0, Rep.mono (fun l h => ⟨.inr h, (if_neg (fun e => e1 l e h)).trans <| if_pos h⟩) r1.rel⟩,
    fun l h => by
      rcases h with h | h
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
      · exact r1.dom l h⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.wireguard.ReplayWindow.open $h)
macro "pclose_wireguard_ReplayWindow" : tactic => `(tactic| first
  | exact Pt.wireguard.ReplayWindow.close (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.wireguard.ReplayWindow.close1 (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.wireguard.ReplayWindow.closeNew (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by heap_disj))
