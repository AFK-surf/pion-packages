import PionLean.Refine
import Models.Masque
import Px.Masque
import Reps.Http3
import Reps.Quic
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.masque.MasqueError.instPlain : Plain Pt.masque.MasqueError := {}
namespace Pt.masque.MasqueError
deriving instance ReflBEq, LawfulBEq for Pt.masque.MasqueError
end Pt.masque.MasqueError

instance Pt.masque.IpAddressRange.instRep : Rep _root_.masque.IpAddressRange Pt.masque.IpAddressRange where
  rel H F x y := match x, y with
    | .mk x0 x1 x2, .mk y0 y1 y2 => Rep.rel H F x0 y0 ∧ Rep.rel H F x1 y1 ∧ x2 = y2
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.mono h h0, Rep.mono h h1, h2⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.frame h h0, Rep.frame h h1, h2⟩
theorem Pt.masque.IpAddressRange.mk.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h : H.rep F (_root_.masque.IpAddressRange.mk x0 x1 x2) (Pt.masque.IpAddressRange.mk y0 y1 y2)) : H.rep F x0 y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩, h2⟩
theorem Pt.masque.IpAddressRange.mk.make {H : Heap} {F0 F1 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep (F0.or F1) (_root_.masque.IpAddressRange.mk x0 x1 x2) (Pt.masque.IpAddressRange.mk y0 y1 y2) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | rcases h with h | h
macro "pclose_masque_IpAddressRange_mk" : tactic => `(tactic| exact Pt.masque.IpAddressRange.mk.make (by prep) (by prep) (by peq))
theorem Pt.masque.IpAddressRange.start_.rep {H : Heap} {F : Locs} {x : _root_.masque.IpAddressRange} {y : Pt.masque.IpAddressRange} (h : H.rep F x y) : H.rep F x.start y.start_ := (by cases x; cases y; exact (Pt.masque.IpAddressRange.mk.inv h).1)
theorem Pt.masque.IpAddressRange.«end».rep {H : Heap} {F : Locs} {x : _root_.masque.IpAddressRange} {y : Pt.masque.IpAddressRange} (h : H.rep F x y) : H.rep F x.«end» y.«end» := (by cases x; cases y; exact (Pt.masque.IpAddressRange.mk.inv h).2.1)
theorem Pt.masque.IpAddressRange.protocol.same {H : Heap} {F : Locs} {x : _root_.masque.IpAddressRange} {y : Pt.masque.IpAddressRange} (h : H.rep F x y) : x.protocol = y.protocol := (by cases x; cases y; exact (Pt.masque.IpAddressRange.mk.inv h).2.2)

instance Pt.masque.AssignedAddress.instRep : Rep _root_.masque.AssignedAddress Pt.masque.AssignedAddress where
  rel H F x y := match x, y with
    | .mk x0 x1 x2, .mk y0 y1 y2 => x0 = y0 ∧ Rep.rel H F x1 y1 ∧ x2 = y2
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.mono h h1, h2⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.frame h h1, h2⟩
theorem Pt.masque.AssignedAddress.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h : H.rep F (_root_.masque.AssignedAddress.mk x0 x1 x2) (Pt.masque.AssignedAddress.mk y0 y1 y2)) : x0 = y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩, h2⟩
theorem Pt.masque.AssignedAddress.mk.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep F1 (_root_.masque.AssignedAddress.mk x0 x1 x2) (Pt.masque.AssignedAddress.mk y0 y1 y2) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_masque_AssignedAddress_mk" : tactic => `(tactic| exact Pt.masque.AssignedAddress.mk.make (by peq) (by prep) (by peq))
theorem Pt.masque.AssignedAddress.id.same {H : Heap} {F : Locs} {x : _root_.masque.AssignedAddress} {y : Pt.masque.AssignedAddress} (h : H.rep F x y) : x.id = y.id := (by cases x; cases y; exact (Pt.masque.AssignedAddress.mk.inv h).1)
theorem Pt.masque.AssignedAddress.ip.rep {H : Heap} {F : Locs} {x : _root_.masque.AssignedAddress} {y : Pt.masque.AssignedAddress} (h : H.rep F x y) : H.rep F x.ip y.ip := (by cases x; cases y; exact (Pt.masque.AssignedAddress.mk.inv h).2.1)
theorem Pt.masque.AssignedAddress.«prefix».same {H : Heap} {F : Locs} {x : _root_.masque.AssignedAddress} {y : Pt.masque.AssignedAddress} (h : H.rep F x y) : x.«prefix» = y.«prefix» := (by cases x; cases y; exact (Pt.masque.AssignedAddress.mk.inv h).2.2)

instance Pt.masque.RequestedAddress.instRep : Rep _root_.masque.RequestedAddress Pt.masque.RequestedAddress where
  rel H F x y := match x, y with
    | .mk x0 x1 x2, .mk y0 y1 y2 => x0 = y0 ∧ Rep.rel H F x1 y1 ∧ x2 = y2
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.mono h h1, h2⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.frame h h1, h2⟩
theorem Pt.masque.RequestedAddress.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h : H.rep F (_root_.masque.RequestedAddress.mk x0 x1 x2) (Pt.masque.RequestedAddress.mk y0 y1 y2)) : x0 = y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩, h2⟩
theorem Pt.masque.RequestedAddress.mk.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep F1 (_root_.masque.RequestedAddress.mk x0 x1 x2) (Pt.masque.RequestedAddress.mk y0 y1 y2) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_masque_RequestedAddress_mk" : tactic => `(tactic| exact Pt.masque.RequestedAddress.mk.make (by peq) (by prep) (by peq))
theorem Pt.masque.RequestedAddress.id.same {H : Heap} {F : Locs} {x : _root_.masque.RequestedAddress} {y : Pt.masque.RequestedAddress} (h : H.rep F x y) : x.id = y.id := (by cases x; cases y; exact (Pt.masque.RequestedAddress.mk.inv h).1)
theorem Pt.masque.RequestedAddress.ip.rep {H : Heap} {F : Locs} {x : _root_.masque.RequestedAddress} {y : Pt.masque.RequestedAddress} (h : H.rep F x y) : H.rep F x.ip y.ip := (by cases x; cases y; exact (Pt.masque.RequestedAddress.mk.inv h).2.1)
theorem Pt.masque.RequestedAddress.«prefix».same {H : Heap} {F : Locs} {x : _root_.masque.RequestedAddress} {y : Pt.masque.RequestedAddress} (h : H.rep F x y) : x.«prefix» = y.«prefix» := (by cases x; cases y; exact (Pt.masque.RequestedAddress.mk.inv h).2.2)

instance Pt.masque.Datagram.instRep : Rep _root_.masque.Datagram Pt.masque.Datagram where
  rel H F x y := match x, y with
    | .mk x0 x1, .mk y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
theorem Pt.masque.Datagram.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h : H.rep F (_root_.masque.Datagram.mk x0 x1) (Pt.masque.Datagram.mk y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.masque.Datagram.mk.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.masque.Datagram.mk x0 x1) (Pt.masque.Datagram.mk y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_masque_Datagram_mk" : tactic => `(tactic| exact Pt.masque.Datagram.mk.make (by peq) (by prep))
theorem Pt.masque.Datagram.context.same {H : Heap} {F : Locs} {x : _root_.masque.Datagram} {y : Pt.masque.Datagram} (h : H.rep F x y) : x.context = y.context := (by cases x; cases y; exact (Pt.masque.Datagram.mk.inv h).1)
theorem Pt.masque.Datagram.payload.rep {H : Heap} {F : Locs} {x : _root_.masque.Datagram} {y : Pt.masque.Datagram} (h : H.rep F x y) : H.rep F x.payload y.payload := (by cases x; cases y; exact (Pt.masque.Datagram.mk.inv h).2)

instance Pt.masque.CapsuleDecoder.instRep : Rep _root_.masque.CapsuleDecoder Addr where
  rel H F x a := ∃ (c : Pt.masque.CapsuleDecoder) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.failure = c.failure ∧ x.finished = c.finished ∧ Rep.rel H (F.Part t 1) x.inner c.inner
  mono h := fun ⟨c, t, h0, h1, ht, p1, p2, r0⟩ => ⟨c, t, h0, h _ h1, ht, p1, p2, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r0⟩
  frame h := fun ⟨c, t, h0, h1, ht, p1, p2, r0⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p1, p2, Rep.frame (fun l hl => h l hl.1) r0⟩
theorem Pt.masque.CapsuleDecoder.open {H : Heap} {F : Locs} {x : _root_.masque.CapsuleDecoder} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.masque.CapsuleDecoder) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.failure = c.failure ∧ x.finished = c.finished ∧ H.rep (F.Part t 1) x.inner c.inner := by
  obtain ⟨c, t, h0, h1, ht, p1, p2, r0⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p1, p2, ⟨r0, fun l hl => h.dom l hl.1⟩⟩
theorem Pt.masque.CapsuleDecoder.close {H : Heap} {F : Locs} {x : _root_.masque.CapsuleDecoder} {a : Addr} {t : Loc → Nat} {c : Pt.masque.CapsuleDecoder} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.inner c.inner) (p1 : x.failure = c.failure) (p2 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p1, p2, r0.rel⟩, hF⟩
theorem Pt.masque.CapsuleDecoder.close1 {H : Heap} {F : Locs} {x : _root_.masque.CapsuleDecoder} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.masque.CapsuleDecoder} (h0 : H.at _ a c)
     (r0 : H.rep G x.inner c.inner) (p1 : x.failure = c.failure) (p2 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 1, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p2, Rep.mono (fun _ => Locs.retag_new hd) r0.rel⟩,
    fun l h => h.elim (hF l) (r0.dom l)⟩
open Classical in
theorem Pt.masque.CapsuleDecoder.closeNew {H : Heap} {x : _root_.masque.CapsuleDecoder} {a : Addr} {G0 : Locs} {c : Pt.masque.CapsuleDecoder} (h0 : H.at _ a c)
    (r0 : H.rep G0 x.inner c.inner) (p1 : x.failure = c.failure) (p2 : x.finished = c.finished)
    (e0 : (Locs.one a).Disj G0) : H.rep ((Locs.one a).or G0) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else if G0 l then 1 else 0, h0, .inl rfl, if_pos rfl, p1, p2, Rep.mono (fun l h => ⟨.inr h, (if_neg (fun e => e0 l e h)).trans <| if_pos h⟩) r0.rel⟩,
    fun l h => by
      rcases h with h | h
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
      · exact r0.dom l h⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.masque.CapsuleDecoder.open $h)
macro "pclose_masque_CapsuleDecoder" : tactic => `(tactic| first
  | exact Pt.masque.CapsuleDecoder.close (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.masque.CapsuleDecoder.close1 (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.masque.CapsuleDecoder.closeNew (by assumption) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by heap_disj))

instance Pt.masque.Capsule.instRep : Rep _root_.masque.Capsule Pt.masque.Capsule where
  rel H F x y := match x, y with
    | .Datagram x0, .Datagram y0 => Rep.rel H F x0 y0
    | .AddressAssign x0, .AddressAssign y0 => Rep.rel H F x0 y0
    | .AddressRequest x0, .AddressRequest y0 => Rep.rel H F x0 y0
    | .RouteAdvertisement x0, .RouteAdvertisement y0 => Rep.rel H F x0 y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h => h.elim
theorem Pt.masque.Capsule.Datagram.inv {H : Heap} {F : Locs} {x0 : _root_.masque.Datagram} {y0 : _} (h : H.rep F (_root_.masque.Capsule.Datagram x0) (Pt.masque.Capsule.Datagram y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.masque.Capsule.Datagram.make {H : Heap} {F0 : Locs} {x0 : _root_.masque.Datagram} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.masque.Capsule.Datagram x0) (Pt.masque.Capsule.Datagram y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_masque_Capsule_Datagram" : tactic => `(tactic| exact Pt.masque.Capsule.Datagram.make (by prep))
theorem Pt.masque.Capsule.AddressAssign.inv {H : Heap} {F : Locs} {x0 : (Pion.Array _root_.masque.AssignedAddress)} {y0 : _} (h : H.rep F (_root_.masque.Capsule.AddressAssign x0) (Pt.masque.Capsule.AddressAssign y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.masque.Capsule.AddressAssign.make {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.AssignedAddress)} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.masque.Capsule.AddressAssign x0) (Pt.masque.Capsule.AddressAssign y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_masque_Capsule_AddressAssign" : tactic => `(tactic| exact Pt.masque.Capsule.AddressAssign.make (by prep))
theorem Pt.masque.Capsule.AddressRequest.inv {H : Heap} {F : Locs} {x0 : (Pion.Array _root_.masque.RequestedAddress)} {y0 : _} (h : H.rep F (_root_.masque.Capsule.AddressRequest x0) (Pt.masque.Capsule.AddressRequest y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.masque.Capsule.AddressRequest.make {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.RequestedAddress)} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.masque.Capsule.AddressRequest x0) (Pt.masque.Capsule.AddressRequest y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_masque_Capsule_AddressRequest" : tactic => `(tactic| exact Pt.masque.Capsule.AddressRequest.make (by prep))
theorem Pt.masque.Capsule.RouteAdvertisement.inv {H : Heap} {F : Locs} {x0 : (Pion.Array _root_.masque.IpAddressRange)} {y0 : _} (h : H.rep F (_root_.masque.Capsule.RouteAdvertisement x0) (Pt.masque.Capsule.RouteAdvertisement y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.masque.Capsule.RouteAdvertisement.make {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.masque.IpAddressRange)} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.masque.Capsule.RouteAdvertisement x0) (Pt.masque.Capsule.RouteAdvertisement y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_masque_Capsule_RouteAdvertisement" : tactic => `(tactic| exact Pt.masque.Capsule.RouteAdvertisement.make (by prep))
