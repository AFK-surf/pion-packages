import PionLean.Refine
import Models.Http3
import Px.Http3
import Reps.Quic
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000


instance Pt.http3.H3Error.instRep : Rep _root_.http3.H3Error Pt.http3.H3Error where
  rel H F x y := match x, y with
    | .ProtocolError x0 x1, .ProtocolError y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | .QpackError x0 x1, .QpackError y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | .SettingsError x0, .SettingsError y0 => Rep.rel H F x0 y0
    | .FrameError x0, .FrameError y0 => Rep.rel H F x0 y0
    | .MessageError x0, .MessageError y0 => Rep.rel H F x0 y0
    | .LimitExceeded x0, .LimitExceeded y0 => Rep.rel H F x0 y0
    | .Truncated, .Truncated => True
    | .InvalidState x0, .InvalidState y0 => Rep.rel H F x0 y0
    | .ConnectNotEnabled, .ConnectNotEnabled => True
    | .InvalidStreamId, .InvalidStreamId => True
    | .CapsuleError x0, .CapsuleError y0 => Rep.rel H F x0 y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun h => h.elim
instance Pt.http3.H3Error.instNoLocs : NoLocs _root_.http3.H3Error := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1⟩ => ⟨h0, NoLocs.nl h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, NoLocs.nl h1⟩
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun h => h.elim⟩
theorem Pt.http3.H3Error.ProtocolError.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : String} {y1 : _} (h : H.rep F (_root_.http3.H3Error.ProtocolError x0 x1) (Pt.http3.H3Error.ProtocolError y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.http3.H3Error.ProtocolError.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : String} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.http3.H3Error.ProtocolError x0 x1) (Pt.http3.H3Error.ProtocolError y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_http3_H3Error_ProtocolError" : tactic => `(tactic| exact Pt.http3.H3Error.ProtocolError.make (by peq) (by prep))
theorem Pt.http3.H3Error.QpackError.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : String} {y1 : _} (h : H.rep F (_root_.http3.H3Error.QpackError x0 x1) (Pt.http3.H3Error.QpackError y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.http3.H3Error.QpackError.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : String} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.http3.H3Error.QpackError x0 x1) (Pt.http3.H3Error.QpackError y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_http3_H3Error_QpackError" : tactic => `(tactic| exact Pt.http3.H3Error.QpackError.make (by peq) (by prep))
theorem Pt.http3.H3Error.SettingsError.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.SettingsError x0) (Pt.http3.H3Error.SettingsError y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.SettingsError.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.SettingsError x0) (Pt.http3.H3Error.SettingsError y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_SettingsError" : tactic => `(tactic| exact Pt.http3.H3Error.SettingsError.make (by prep))
theorem Pt.http3.H3Error.FrameError.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.FrameError x0) (Pt.http3.H3Error.FrameError y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.FrameError.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.FrameError x0) (Pt.http3.H3Error.FrameError y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_FrameError" : tactic => `(tactic| exact Pt.http3.H3Error.FrameError.make (by prep))
theorem Pt.http3.H3Error.MessageError.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.MessageError x0) (Pt.http3.H3Error.MessageError y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.MessageError.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.MessageError x0) (Pt.http3.H3Error.MessageError y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_MessageError" : tactic => `(tactic| exact Pt.http3.H3Error.MessageError.make (by prep))
theorem Pt.http3.H3Error.LimitExceeded.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.LimitExceeded x0) (Pt.http3.H3Error.LimitExceeded y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.LimitExceeded.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.LimitExceeded x0) (Pt.http3.H3Error.LimitExceeded y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_LimitExceeded" : tactic => `(tactic| exact Pt.http3.H3Error.LimitExceeded.make (by prep))
theorem Pt.http3.H3Error.Truncated.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.http3.H3Error.Truncated ) (Pt.http3.H3Error.Truncated )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.http3.H3Error.Truncated.make {H : Heap}    : H.rep .none (_root_.http3.H3Error.Truncated ) (Pt.http3.H3Error.Truncated ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_http3_H3Error_Truncated" : tactic => `(tactic| exact Pt.http3.H3Error.Truncated.make)
theorem Pt.http3.H3Error.InvalidState.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.InvalidState x0) (Pt.http3.H3Error.InvalidState y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.InvalidState.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.InvalidState x0) (Pt.http3.H3Error.InvalidState y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_InvalidState" : tactic => `(tactic| exact Pt.http3.H3Error.InvalidState.make (by prep))
theorem Pt.http3.H3Error.ConnectNotEnabled.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.http3.H3Error.ConnectNotEnabled ) (Pt.http3.H3Error.ConnectNotEnabled )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.http3.H3Error.ConnectNotEnabled.make {H : Heap}    : H.rep .none (_root_.http3.H3Error.ConnectNotEnabled ) (Pt.http3.H3Error.ConnectNotEnabled ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_http3_H3Error_ConnectNotEnabled" : tactic => `(tactic| exact Pt.http3.H3Error.ConnectNotEnabled.make)
theorem Pt.http3.H3Error.InvalidStreamId.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.http3.H3Error.InvalidStreamId ) (Pt.http3.H3Error.InvalidStreamId )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.http3.H3Error.InvalidStreamId.make {H : Heap}    : H.rep .none (_root_.http3.H3Error.InvalidStreamId ) (Pt.http3.H3Error.InvalidStreamId ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_http3_H3Error_InvalidStreamId" : tactic => `(tactic| exact Pt.http3.H3Error.InvalidStreamId.make)
theorem Pt.http3.H3Error.CapsuleError.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.http3.H3Error.CapsuleError x0) (Pt.http3.H3Error.CapsuleError y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.http3.H3Error.CapsuleError.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.http3.H3Error.CapsuleError x0) (Pt.http3.H3Error.CapsuleError y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_http3_H3Error_CapsuleError" : tactic => `(tactic| exact Pt.http3.H3Error.CapsuleError.make (by prep))

instance Pt.http3.CapsuleDecoder.instRep : Rep _root_.http3.CapsuleDecoder Addr where
  rel H F x a := ∃ (c : Pt.http3.CapsuleDecoder) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.limit = c.limit ∧ x.max_known_kind = c.max_known_kind ∧ x.skip_oversized_datagram = c.skip_oversized_datagram ∧ x.used = c.used ∧ x.kind = c.kind ∧ x.remaining = c.remaining ∧ x.skip_body = c.skip_body ∧ x.finished = c.finished ∧ Rep.rel H (F.Part t 1) x.header c.header ∧ Rep.rel H (F.Part t 2) x.payload c.payload ∧ Rep.rel H (F.Part t 3) x.failure c.failure
  mono h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, r3, r8, r9⟩ => ⟨c, t, h0, h _ h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r3, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r8, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r9⟩
  frame h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, r3, r8, r9⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, Rep.frame (fun l hl => h l hl.1) r3, Rep.frame (fun l hl => h l hl.1) r8, Rep.frame (fun l hl => h l hl.1) r9⟩
theorem Pt.http3.CapsuleDecoder.open {H : Heap} {F : Locs} {x : _root_.http3.CapsuleDecoder} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.http3.CapsuleDecoder) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.limit = c.limit ∧ x.max_known_kind = c.max_known_kind ∧ x.skip_oversized_datagram = c.skip_oversized_datagram ∧ x.used = c.used ∧ x.kind = c.kind ∧ x.remaining = c.remaining ∧ x.skip_body = c.skip_body ∧ x.finished = c.finished ∧ H.rep (F.Part t 1) x.header c.header ∧ H.rep (F.Part t 2) x.payload c.payload ∧ H.rep (F.Part t 3) x.failure c.failure := by
  obtain ⟨c, t, h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, r3, r8, r9⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, ⟨r3, fun l hl => h.dom l hl.1⟩, ⟨r8, fun l hl => h.dom l hl.1⟩, ⟨r9, fun l hl => h.dom l hl.1⟩⟩
theorem Pt.http3.CapsuleDecoder.close {H : Heap} {F : Locs} {x : _root_.http3.CapsuleDecoder} {a : Addr} {t : Loc → Nat} {c : Pt.http3.CapsuleDecoder} (h0 : H.at _ a c)
    (r3 : H.rep (F.Part t 1) x.header c.header) (r8 : H.rep (F.Part t 2) x.payload c.payload) (r9 : H.rep (F.Part t 3) x.failure c.failure) (p0 : x.limit = c.limit) (p1 : x.max_known_kind = c.max_known_kind) (p2 : x.skip_oversized_datagram = c.skip_oversized_datagram) (p4 : x.used = c.used) (p5 : x.kind = c.kind) (p6 : x.remaining = c.remaining) (p7 : x.skip_body = c.skip_body) (p10 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p0, p1, p2, p4, p5, p6, p7, p10, r3.rel, r8.rel, r9.rel⟩, hF⟩
theorem Pt.http3.CapsuleDecoder.close1 {H : Heap} {F : Locs} {x : _root_.http3.CapsuleDecoder} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.http3.CapsuleDecoder} (h0 : H.at _ a c)
    (r8 : H.rep (F.Part t 2) x.payload c.payload) (r9 : H.rep (F.Part t 3) x.failure c.failure) (r3 : H.rep G x.header c.header) (p0 : x.limit = c.limit) (p1 : x.max_known_kind = c.max_known_kind) (p2 : x.skip_oversized_datagram = c.skip_oversized_datagram) (p4 : x.used = c.used) (p5 : x.kind = c.kind) (p6 : x.remaining = c.remaining) (p7 : x.skip_body = c.skip_body) (p10 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 1, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p4, p5, p6, p7, p10, Rep.mono (fun _ => Locs.retag_new hd) r3.rel, Rep.mono (fun _ => Locs.retag_old) r8.rel, Rep.mono (fun _ => Locs.retag_old) r9.rel⟩,
    fun l h => h.elim (hF l) (r3.dom l)⟩
theorem Pt.http3.CapsuleDecoder.close2 {H : Heap} {F : Locs} {x : _root_.http3.CapsuleDecoder} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.http3.CapsuleDecoder} (h0 : H.at _ a c)
    (r3 : H.rep (F.Part t 1) x.header c.header) (r9 : H.rep (F.Part t 3) x.failure c.failure) (r8 : H.rep G x.payload c.payload) (p0 : x.limit = c.limit) (p1 : x.max_known_kind = c.max_known_kind) (p2 : x.skip_oversized_datagram = c.skip_oversized_datagram) (p4 : x.used = c.used) (p5 : x.kind = c.kind) (p6 : x.remaining = c.remaining) (p7 : x.skip_body = c.skip_body) (p10 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 2, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p4, p5, p6, p7, p10, Rep.mono (fun _ => Locs.retag_old) r3.rel, Rep.mono (fun _ => Locs.retag_new hd) r8.rel, Rep.mono (fun _ => Locs.retag_old) r9.rel⟩,
    fun l h => h.elim (hF l) (r8.dom l)⟩
theorem Pt.http3.CapsuleDecoder.close3 {H : Heap} {F : Locs} {x : _root_.http3.CapsuleDecoder} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.http3.CapsuleDecoder} (h0 : H.at _ a c)
    (r3 : H.rep (F.Part t 1) x.header c.header) (r8 : H.rep (F.Part t 2) x.payload c.payload) (r9 : H.rep G x.failure c.failure) (p0 : x.limit = c.limit) (p1 : x.max_known_kind = c.max_known_kind) (p2 : x.skip_oversized_datagram = c.skip_oversized_datagram) (p4 : x.used = c.used) (p5 : x.kind = c.kind) (p6 : x.remaining = c.remaining) (p7 : x.skip_body = c.skip_body) (p10 : x.finished = c.finished)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 3, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p4, p5, p6, p7, p10, Rep.mono (fun _ => Locs.retag_old) r3.rel, Rep.mono (fun _ => Locs.retag_old) r8.rel, Rep.mono (fun _ => Locs.retag_new hd) r9.rel⟩,
    fun l h => h.elim (hF l) (r9.dom l)⟩
open Classical in
theorem Pt.http3.CapsuleDecoder.closeNew {H : Heap} {x : _root_.http3.CapsuleDecoder} {a : Addr} {G3 G8 G9 : Locs} {c : Pt.http3.CapsuleDecoder} (h0 : H.at _ a c)
    (r3 : H.rep G3 x.header c.header) (r8 : H.rep G8 x.payload c.payload) (r9 : H.rep G9 x.failure c.failure) (p0 : x.limit = c.limit) (p1 : x.max_known_kind = c.max_known_kind) (p2 : x.skip_oversized_datagram = c.skip_oversized_datagram) (p4 : x.used = c.used) (p5 : x.kind = c.kind) (p6 : x.remaining = c.remaining) (p7 : x.skip_body = c.skip_body) (p10 : x.finished = c.finished)
    (e3 : (Locs.one a).Disj G3) (e8 : (Locs.one a).Disj G8) (e9 : (Locs.one a).Disj G9) (d3_8 : G3.Disj G8) (d3_9 : G3.Disj G9) (d8_9 : G8.Disj G9) : H.rep ((Locs.one a).or (G3.or (G8.or G9))) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else if G3 l then 1 else if G8 l then 2 else if G9 l then 3 else 0, h0, .inl rfl, if_pos rfl, p0, p1, p2, p4, p5, p6, p7, p10, Rep.mono (fun l h => ⟨.inr (.inl h), (if_neg (fun e => e3 l e h)).trans <| if_pos h⟩) r3.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inl h)), (if_neg (fun e => e8 l e h)).trans <| (if_neg (fun g => d3_8 l g h)).trans <| if_pos h⟩) r8.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inr h)), (if_neg (fun e => e9 l e h)).trans <| (if_neg (fun g => d3_9 l g h)).trans <| (if_neg (fun g => d8_9 l g h)).trans <| if_pos h⟩) r9.rel⟩,
    fun l h => by
      rcases h with h | h | h | h
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
      · exact r3.dom l h
      · exact r8.dom l h
      · exact r9.dom l h⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.http3.CapsuleDecoder.open $h)
macro "pclose_http3_CapsuleDecoder" : tactic => `(tactic| first
  | exact Pt.http3.CapsuleDecoder.close (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.http3.CapsuleDecoder.close1 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.http3.CapsuleDecoder.close2 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.http3.CapsuleDecoder.close3 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.http3.CapsuleDecoder.closeNew (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj))

instance Pt.http3.RawCapsule.instRep : Rep _root_.http3.RawCapsule Pt.http3.RawCapsule where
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
theorem Pt.http3.RawCapsule.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h : H.rep F (_root_.http3.RawCapsule.mk x0 x1) (Pt.http3.RawCapsule.mk y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.http3.RawCapsule.mk.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.http3.RawCapsule.mk x0 x1) (Pt.http3.RawCapsule.mk y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_http3_RawCapsule_mk" : tactic => `(tactic| exact Pt.http3.RawCapsule.mk.make (by peq) (by prep))
theorem Pt.http3.RawCapsule.kind.same {H : Heap} {F : Locs} {x : _root_.http3.RawCapsule} {y : Pt.http3.RawCapsule} (h : H.rep F x y) : x.kind = y.kind := (by cases x; cases y; exact (Pt.http3.RawCapsule.mk.inv h).1)
theorem Pt.http3.RawCapsule.payload.rep {H : Heap} {F : Locs} {x : _root_.http3.RawCapsule} {y : Pt.http3.RawCapsule} (h : H.rep F x y) : H.rep F x.payload y.payload := (by cases x; cases y; exact (Pt.http3.RawCapsule.mk.inv h).2)

instance Pt.http3.StaticEntry.instRep : Rep _root_.http3.StaticEntry Pt.http3.StaticEntry where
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
instance Pt.http3.StaticEntry.instNoLocs : NoLocs _root_.http3.StaticEntry := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun ⟨h0, h1⟩ => ⟨NoLocs.nl h0, NoLocs.nl h1⟩⟩
theorem Pt.http3.StaticEntry.mk.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} {x1 : String} {y1 : _} (h : H.rep F (_root_.http3.StaticEntry.mk x0 x1) (Pt.http3.StaticEntry.mk y0 y1)) : H.rep F x0 y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩⟩
theorem Pt.http3.StaticEntry.mk.make {H : Heap} {F0 F1 : Locs} {x0 : String} {y0 : _} {x1 : String} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) : H.rep (F0.or F1) (_root_.http3.StaticEntry.mk x0 x1) (Pt.http3.StaticEntry.mk y0 y1) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | rcases h with h | h
macro "pclose_http3_StaticEntry_mk" : tactic => `(tactic| exact Pt.http3.StaticEntry.mk.make (by prep) (by prep))
theorem Pt.http3.StaticEntry.«name».rep {H : Heap} {F : Locs} {x : _root_.http3.StaticEntry} {y : Pt.http3.StaticEntry} (h : H.rep F x y) : H.rep F x.«name» y.«name» := (by cases x; cases y; exact (Pt.http3.StaticEntry.mk.inv h).1)
theorem Pt.http3.StaticEntry.value.rep {H : Heap} {F : Locs} {x : _root_.http3.StaticEntry} {y : Pt.http3.StaticEntry} (h : H.rep F x y) : H.rep F x.value y.value := (by cases x; cases y; exact (Pt.http3.StaticEntry.mk.inv h).2)
