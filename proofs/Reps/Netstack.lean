import PionLean.Refine
import Models.Netstack
import Px.Netstack
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.netstack.IpAddress.instPlain : Plain Pt.netstack.IpAddress := {}
instance Pt.netstack.Endpoint.instPlain : Plain Pt.netstack.Endpoint := {}
instance Pt.netstack.IpHeader.instPlain : Plain Pt.netstack.IpHeader := {}
instance Pt.netstack.PacketError.instPlain : Plain Pt.netstack.PacketError := {}
namespace Pt.netstack.PacketError
deriving instance ReflBEq, LawfulBEq for Pt.netstack.PacketError
end Pt.netstack.PacketError

instance Pt.netstack.IpView.instRep : Rep _root_.netstack.IpView Addr where
  rel H F x a := ∃ (c : Pt.netstack.IpView) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.version = c.version ∧ x.source_start = c.source_start ∧ x.destination_start = c.destination_start ∧ x.protocol = c.protocol ∧ x.hop_limit = c.hop_limit ∧ x.payload_start = c.payload_start ∧ x.packet_end = c.packet_end
  mono h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩ => ⟨c, t, h0, h _ h1, ht, p0, p1, p2, p3, p4, p5, p6⟩
  frame h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩
theorem Pt.netstack.IpView.open {H : Heap} {F : Locs} {x : _root_.netstack.IpView} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.netstack.IpView) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.version = c.version ∧ x.source_start = c.source_start ∧ x.destination_start = c.destination_start ∧ x.protocol = c.protocol ∧ x.hop_limit = c.hop_limit ∧ x.payload_start = c.payload_start ∧ x.packet_end = c.packet_end := by
  obtain ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩
theorem Pt.netstack.IpView.close {H : Heap} {F : Locs} {x : _root_.netstack.IpView} {a : Addr} {t : Loc → Nat} {c : Pt.netstack.IpView} (h0 : H.at _ a c)
     (p0 : x.version = c.version) (p1 : x.source_start = c.source_start) (p2 : x.destination_start = c.destination_start) (p3 : x.protocol = c.protocol) (p4 : x.hop_limit = c.hop_limit) (p5 : x.payload_start = c.payload_start) (p6 : x.packet_end = c.packet_end)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p0, p1, p2, p3, p4, p5, p6⟩, hF⟩
open Classical in
theorem Pt.netstack.IpView.closeNew {H : Heap} {x : _root_.netstack.IpView} {a : Addr}  {c : Pt.netstack.IpView} (h0 : H.at _ a c)
     (p0 : x.version = c.version) (p1 : x.source_start = c.source_start) (p2 : x.destination_start = c.destination_start) (p3 : x.protocol = c.protocol) (p4 : x.hop_limit = c.hop_limit) (p5 : x.payload_start = c.payload_start) (p6 : x.packet_end = c.packet_end)
     : H.rep (Locs.one a) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else 0, h0, rfl, if_pos rfl, p0, p1, p2, p3, p4, p5, p6⟩,
    fun l h => by
      skip
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.netstack.IpView.open $h)
macro "pclose_netstack_IpView" : tactic => `(tactic| first
  | exact Pt.netstack.IpView.close (by assumption) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.netstack.IpView.closeNew (by assumption) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq))
