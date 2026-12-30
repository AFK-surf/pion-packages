import PionLean.Refine
import Models.Quic
import Px.Quic
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.quic.AckRange.instPlain : Plain Pt.quic.AckRange := {}
instance Pt.quic.EcnCounts.instPlain : Plain Pt.quic.EcnCounts := {}
instance Pt.quic.LongPacketType.instPlain : Plain Pt.quic.LongPacketType := {}
namespace Pt.quic.LongPacketType
deriving instance ReflBEq, LawfulBEq for Pt.quic.LongPacketType
end Pt.quic.LongPacketType
instance Pt.quic.QuicError.instPlain : Plain Pt.quic.QuicError := {}
namespace Pt.quic.QuicError
deriving instance ReflBEq, LawfulBEq for Pt.quic.QuicError
end Pt.quic.QuicError
instance Pt.quic.RttEstimate.instPlain : Plain Pt.quic.RttEstimate := {}
instance Pt.quic.BbrMode.instPlain : Plain Pt.quic.BbrMode := {}
namespace Pt.quic.BbrMode
deriving instance ReflBEq, LawfulBEq for Pt.quic.BbrMode
end Pt.quic.BbrMode
instance Pt.quic.PacketLevel.instPlain : Plain Pt.quic.PacketLevel := {}
namespace Pt.quic.PacketLevel
deriving instance ReflBEq, LawfulBEq for Pt.quic.PacketLevel
end Pt.quic.PacketLevel

instance Pt.quic.AckFrame.instRep : Rep _root_.quic.AckFrame Pt.quic.AckFrame where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4, .mk y0 y1 y2 y3 y4 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ Rep.rel H F x3 y3 ∧ x4 = y4
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, Rep.mono h h3, h4⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, h1, h2, Rep.frame h h3, h4⟩
theorem Pt.quic.AckFrame.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : (Pion.Array _root_.quic.AckRange)} {y3 : _} {x4 : (Option _root_.quic.EcnCounts)} {y4 : _} (h : H.rep F (_root_.quic.AckFrame.mk x0 x1 x2 x3 x4) (Pt.quic.AckFrame.mk y0 y1 y2 y3 y4)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ H.rep F x3 y3 ∧ x4 = y4 := by
  have ⟨h0, h1, h2, h3, h4⟩ := h.rel
  exact ⟨h0, h1, h2, ⟨h3, h.dom⟩, h4⟩
theorem Pt.quic.AckFrame.mk.make {H : Heap} {F3 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : (Pion.Array _root_.quic.AckRange)} {y3 : _} {x4 : (Option _root_.quic.EcnCounts)} {y4 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : H.rep F3 x3 y3) (h4 : x4 = y4) : H.rep F3 (_root_.quic.AckFrame.mk x0 x1 x2 x3 x4) (Pt.quic.AckFrame.mk y0 y1 y2 y3 y4) := by
  refine ⟨⟨h0, h1, h2, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel, h4⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h3.dom l h
macro "pclose_quic_AckFrame_mk" : tactic => `(tactic| exact Pt.quic.AckFrame.mk.make (by peq) (by peq) (by peq) (by prep) (by peq))
theorem Pt.quic.AckFrame.largest_acked.same {H : Heap} {F : Locs} {x : _root_.quic.AckFrame} {y : Pt.quic.AckFrame} (h : H.rep F x y) : x.largest_acked = y.largest_acked := (by cases x; cases y; exact (Pt.quic.AckFrame.mk.inv h).1)
theorem Pt.quic.AckFrame.ack_delay.same {H : Heap} {F : Locs} {x : _root_.quic.AckFrame} {y : Pt.quic.AckFrame} (h : H.rep F x y) : x.ack_delay = y.ack_delay := (by cases x; cases y; exact (Pt.quic.AckFrame.mk.inv h).2.1)
theorem Pt.quic.AckFrame.first_ack_range.same {H : Heap} {F : Locs} {x : _root_.quic.AckFrame} {y : Pt.quic.AckFrame} (h : H.rep F x y) : x.first_ack_range = y.first_ack_range := (by cases x; cases y; exact (Pt.quic.AckFrame.mk.inv h).2.2.1)
theorem Pt.quic.AckFrame.ranges.rep {H : Heap} {F : Locs} {x : _root_.quic.AckFrame} {y : Pt.quic.AckFrame} (h : H.rep F x y) : H.rep F x.ranges y.ranges := (by cases x; cases y; exact (Pt.quic.AckFrame.mk.inv h).2.2.2.1)
theorem Pt.quic.AckFrame.ecn.same {H : Heap} {F : Locs} {x : _root_.quic.AckFrame} {y : Pt.quic.AckFrame} (h : H.rep F x y) : x.ecn = y.ecn := (by cases x; cases y; exact (Pt.quic.AckFrame.mk.inv h).2.2.2.2)

instance Pt.quic.StreamFrame.instRep : Rep _root_.quic.StreamFrame Pt.quic.StreamFrame where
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
theorem Pt.quic.StreamFrame.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Bool} {y2 : _} {x3 : Bool} {y3 : _} {x4 : Pion.Bytes} {y4 : _} (h : H.rep F (_root_.quic.StreamFrame.mk x0 x1 x2 x3 x4) (Pt.quic.StreamFrame.mk y0 y1 y2 y3 y4)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ x3 = y3 ∧ H.rep F x4 y4 := by
  have ⟨h0, h1, h2, h3, h4⟩ := h.rel
  exact ⟨h0, h1, h2, h3, ⟨h4, h.dom⟩⟩
theorem Pt.quic.StreamFrame.mk.make {H : Heap} {F4 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Bool} {y2 : _} {x3 : Bool} {y3 : _} {x4 : Pion.Bytes} {y4 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : x3 = y3) (h4 : H.rep F4 x4 y4) : H.rep F4 (_root_.quic.StreamFrame.mk x0 x1 x2 x3 x4) (Pt.quic.StreamFrame.mk y0 y1 y2 y3 y4) := by
  refine ⟨⟨h0, h1, h2, h3, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h4.dom l h
macro "pclose_quic_StreamFrame_mk" : tactic => `(tactic| exact Pt.quic.StreamFrame.mk.make (by peq) (by peq) (by peq) (by peq) (by prep))
theorem Pt.quic.StreamFrame.stream_id.same {H : Heap} {F : Locs} {x : _root_.quic.StreamFrame} {y : Pt.quic.StreamFrame} (h : H.rep F x y) : x.stream_id = y.stream_id := (by cases x; cases y; exact (Pt.quic.StreamFrame.mk.inv h).1)
theorem Pt.quic.StreamFrame.offset.same {H : Heap} {F : Locs} {x : _root_.quic.StreamFrame} {y : Pt.quic.StreamFrame} (h : H.rep F x y) : x.offset = y.offset := (by cases x; cases y; exact (Pt.quic.StreamFrame.mk.inv h).2.1)
theorem Pt.quic.StreamFrame.fin.same {H : Heap} {F : Locs} {x : _root_.quic.StreamFrame} {y : Pt.quic.StreamFrame} (h : H.rep F x y) : x.fin = y.fin := (by cases x; cases y; exact (Pt.quic.StreamFrame.mk.inv h).2.2.1)
theorem Pt.quic.StreamFrame.has_length.same {H : Heap} {F : Locs} {x : _root_.quic.StreamFrame} {y : Pt.quic.StreamFrame} (h : H.rep F x y) : x.has_length = y.has_length := (by cases x; cases y; exact (Pt.quic.StreamFrame.mk.inv h).2.2.2.1)
theorem Pt.quic.StreamFrame.data.rep {H : Heap} {F : Locs} {x : _root_.quic.StreamFrame} {y : Pt.quic.StreamFrame} (h : H.rep F x y) : H.rep F x.data y.data := (by cases x; cases y; exact (Pt.quic.StreamFrame.mk.inv h).2.2.2.2)

instance Pt.quic.ConnectionCloseFrame.instRep : Rep _root_.quic.ConnectionCloseFrame Pt.quic.ConnectionCloseFrame where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3, .mk y0 y1 y2 y3 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ Rep.rel H F x3 y3
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, h2, Rep.mono h h3⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, h2, Rep.frame h h3⟩
theorem Pt.quic.ConnectionCloseFrame.mk.inv {H : Heap} {F : Locs} {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : Pion.Bytes} {y3 : _} (h : H.rep F (_root_.quic.ConnectionCloseFrame.mk x0 x1 x2 x3) (Pt.quic.ConnectionCloseFrame.mk y0 y1 y2 y3)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 ∧ H.rep F x3 y3 := by
  have ⟨h0, h1, h2, h3⟩ := h.rel
  exact ⟨h0, h1, h2, ⟨h3, h.dom⟩⟩
theorem Pt.quic.ConnectionCloseFrame.mk.make {H : Heap} {F3 : Locs} {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} {x3 : Pion.Bytes} {y3 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) (h3 : H.rep F3 x3 y3) : H.rep F3 (_root_.quic.ConnectionCloseFrame.mk x0 x1 x2 x3) (Pt.quic.ConnectionCloseFrame.mk y0 y1 y2 y3) := by
  refine ⟨⟨h0, h1, h2, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h3.dom l h
macro "pclose_quic_ConnectionCloseFrame_mk" : tactic => `(tactic| exact Pt.quic.ConnectionCloseFrame.mk.make (by peq) (by peq) (by peq) (by prep))
theorem Pt.quic.ConnectionCloseFrame.is_app.same {H : Heap} {F : Locs} {x : _root_.quic.ConnectionCloseFrame} {y : Pt.quic.ConnectionCloseFrame} (h : H.rep F x y) : x.is_app = y.is_app := (by cases x; cases y; exact (Pt.quic.ConnectionCloseFrame.mk.inv h).1)
theorem Pt.quic.ConnectionCloseFrame.error_code.same {H : Heap} {F : Locs} {x : _root_.quic.ConnectionCloseFrame} {y : Pt.quic.ConnectionCloseFrame} (h : H.rep F x y) : x.error_code = y.error_code := (by cases x; cases y; exact (Pt.quic.ConnectionCloseFrame.mk.inv h).2.1)
theorem Pt.quic.ConnectionCloseFrame.frame_type.same {H : Heap} {F : Locs} {x : _root_.quic.ConnectionCloseFrame} {y : Pt.quic.ConnectionCloseFrame} (h : H.rep F x y) : x.frame_type = y.frame_type := (by cases x; cases y; exact (Pt.quic.ConnectionCloseFrame.mk.inv h).2.2.1)
theorem Pt.quic.ConnectionCloseFrame.reason_phrase.rep {H : Heap} {F : Locs} {x : _root_.quic.ConnectionCloseFrame} {y : Pt.quic.ConnectionCloseFrame} (h : H.rep F x y) : H.rep F x.reason_phrase y.reason_phrase := (by cases x; cases y; exact (Pt.quic.ConnectionCloseFrame.mk.inv h).2.2.2)

instance Pt.quic.NewConnectionIdFrame.instRep : Rep _root_.quic.NewConnectionIdFrame Pt.quic.NewConnectionIdFrame where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3, .mk y0 y1 y2 y3 => x0 = y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2 ∧ Rep.rel H F x3 y3
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, Rep.mono h h2, Rep.mono h h3⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, Rep.frame h h2, Rep.frame h h3⟩
theorem Pt.quic.NewConnectionIdFrame.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} (h : H.rep F (_root_.quic.NewConnectionIdFrame.mk x0 x1 x2 x3) (Pt.quic.NewConnectionIdFrame.mk y0 y1 y2 y3)) : x0 = y0 ∧ x1 = y1 ∧ H.rep F x2 y2 ∧ H.rep F x3 y3 := by
  have ⟨h0, h1, h2, h3⟩ := h.rel
  exact ⟨h0, h1, ⟨h2, h.dom⟩, ⟨h3, h.dom⟩⟩
theorem Pt.quic.NewConnectionIdFrame.mk.make {H : Heap} {F2 F3 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) : H.rep (F2.or F3) (_root_.quic.NewConnectionIdFrame.mk x0 x1 x2 x3) (Pt.quic.NewConnectionIdFrame.mk y0 y1 y2 y3) := by
  refine ⟨⟨h0, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h2.dom l h | exact h3.dom l h | rcases h with h | h
macro "pclose_quic_NewConnectionIdFrame_mk" : tactic => `(tactic| exact Pt.quic.NewConnectionIdFrame.mk.make (by peq) (by peq) (by prep) (by prep))
theorem Pt.quic.NewConnectionIdFrame.sequence_number.same {H : Heap} {F : Locs} {x : _root_.quic.NewConnectionIdFrame} {y : Pt.quic.NewConnectionIdFrame} (h : H.rep F x y) : x.sequence_number = y.sequence_number := (by cases x; cases y; exact (Pt.quic.NewConnectionIdFrame.mk.inv h).1)
theorem Pt.quic.NewConnectionIdFrame.retire_prior_to.same {H : Heap} {F : Locs} {x : _root_.quic.NewConnectionIdFrame} {y : Pt.quic.NewConnectionIdFrame} (h : H.rep F x y) : x.retire_prior_to = y.retire_prior_to := (by cases x; cases y; exact (Pt.quic.NewConnectionIdFrame.mk.inv h).2.1)
theorem Pt.quic.NewConnectionIdFrame.connection_id.rep {H : Heap} {F : Locs} {x : _root_.quic.NewConnectionIdFrame} {y : Pt.quic.NewConnectionIdFrame} (h : H.rep F x y) : H.rep F x.connection_id y.connection_id := (by cases x; cases y; exact (Pt.quic.NewConnectionIdFrame.mk.inv h).2.2.1)
theorem Pt.quic.NewConnectionIdFrame.stateless_reset_token.rep {H : Heap} {F : Locs} {x : _root_.quic.NewConnectionIdFrame} {y : Pt.quic.NewConnectionIdFrame} (h : H.rep F x y) : H.rep F x.stateless_reset_token y.stateless_reset_token := (by cases x; cases y; exact (Pt.quic.NewConnectionIdFrame.mk.inv h).2.2.2)

instance Pt.quic.ShortHeader.instRep : Rep _root_.quic.ShortHeader Pt.quic.ShortHeader where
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
theorem Pt.quic.ShortHeader.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h : H.rep F (_root_.quic.ShortHeader.mk x0 x1 x2) (Pt.quic.ShortHeader.mk y0 y1 y2)) : x0 = y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩, h2⟩
theorem Pt.quic.ShortHeader.mk.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.I32} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep F1 (_root_.quic.ShortHeader.mk x0 x1 x2) (Pt.quic.ShortHeader.mk y0 y1 y2) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_quic_ShortHeader_mk" : tactic => `(tactic| exact Pt.quic.ShortHeader.mk.make (by peq) (by prep) (by peq))
theorem Pt.quic.ShortHeader.first_byte.same {H : Heap} {F : Locs} {x : _root_.quic.ShortHeader} {y : Pt.quic.ShortHeader} (h : H.rep F x y) : x.first_byte = y.first_byte := (by cases x; cases y; exact (Pt.quic.ShortHeader.mk.inv h).1)
theorem Pt.quic.ShortHeader.dcid.rep {H : Heap} {F : Locs} {x : _root_.quic.ShortHeader} {y : Pt.quic.ShortHeader} (h : H.rep F x y) : H.rep F x.dcid y.dcid := (by cases x; cases y; exact (Pt.quic.ShortHeader.mk.inv h).2.1)
theorem Pt.quic.ShortHeader.pn_offset.same {H : Heap} {F : Locs} {x : _root_.quic.ShortHeader} {y : Pt.quic.ShortHeader} (h : H.rep F x y) : x.pn_offset = y.pn_offset := (by cases x; cases y; exact (Pt.quic.ShortHeader.mk.inv h).2.2)

instance Pt.quic.VersionNegotiationPacket.instRep : Rep _root_.quic.VersionNegotiationPacket Pt.quic.VersionNegotiationPacket where
  rel H F x y := match x, y with
    | .mk x0 x1 x2, .mk y0 y1 y2 => Rep.rel H F x0 y0 ∧ Rep.rel H F x1 y1 ∧ Rep.rel H F x2 y2
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.mono h h0, Rep.mono h h1, Rep.mono h h2⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.frame h h0, Rep.frame h h1, Rep.frame h h2⟩
theorem Pt.quic.VersionNegotiationPacket.mk.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : (Pion.Array Aeneas.Std.U32)} {y2 : _} (h : H.rep F (_root_.quic.VersionNegotiationPacket.mk x0 x1 x2) (Pt.quic.VersionNegotiationPacket.mk y0 y1 y2)) : H.rep F x0 y0 ∧ H.rep F x1 y1 ∧ H.rep F x2 y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩, ⟨h2, h.dom⟩⟩
theorem Pt.quic.VersionNegotiationPacket.mk.make {H : Heap} {F0 F1 F2 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : (Pion.Array Aeneas.Std.U32)} {y2 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) : H.rep ((F0.or F1).or F2) (_root_.quic.VersionNegotiationPacket.mk x0 x1 x2) (Pt.quic.VersionNegotiationPacket.mk y0 y1 y2) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | exact h2.dom l h | rcases h with h | h
macro "pclose_quic_VersionNegotiationPacket_mk" : tactic => `(tactic| exact Pt.quic.VersionNegotiationPacket.mk.make (by prep) (by prep) (by prep))
theorem Pt.quic.VersionNegotiationPacket.dcid.rep {H : Heap} {F : Locs} {x : _root_.quic.VersionNegotiationPacket} {y : Pt.quic.VersionNegotiationPacket} (h : H.rep F x y) : H.rep F x.dcid y.dcid := (by cases x; cases y; exact (Pt.quic.VersionNegotiationPacket.mk.inv h).1)
theorem Pt.quic.VersionNegotiationPacket.scid.rep {H : Heap} {F : Locs} {x : _root_.quic.VersionNegotiationPacket} {y : Pt.quic.VersionNegotiationPacket} (h : H.rep F x y) : H.rep F x.scid y.scid := (by cases x; cases y; exact (Pt.quic.VersionNegotiationPacket.mk.inv h).2.1)
theorem Pt.quic.VersionNegotiationPacket.versions.rep {H : Heap} {F : Locs} {x : _root_.quic.VersionNegotiationPacket} {y : Pt.quic.VersionNegotiationPacket} (h : H.rep F x y) : H.rep F x.versions y.versions := (by cases x; cases y; exact (Pt.quic.VersionNegotiationPacket.mk.inv h).2.2)

instance Pt.quic.RetryPacket.instRep : Rep _root_.quic.RetryPacket Pt.quic.RetryPacket where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4, .mk y0 y1 y2 y3 y4 => x0 = y0 ∧ Rep.rel H F x1 y1 ∧ Rep.rel H F x2 y2 ∧ Rep.rel H F x3 y3 ∧ Rep.rel H F x4 y4
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, Rep.mono h h1, Rep.mono h h2, Rep.mono h h3, Rep.mono h h4⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4⟩ => ⟨h0, Rep.frame h h1, Rep.frame h h2, Rep.frame h h3, Rep.frame h h4⟩
theorem Pt.quic.RetryPacket.mk.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U32} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} {x4 : Pion.Bytes} {y4 : _} (h : H.rep F (_root_.quic.RetryPacket.mk x0 x1 x2 x3 x4) (Pt.quic.RetryPacket.mk y0 y1 y2 y3 y4)) : x0 = y0 ∧ H.rep F x1 y1 ∧ H.rep F x2 y2 ∧ H.rep F x3 y3 ∧ H.rep F x4 y4 := by
  have ⟨h0, h1, h2, h3, h4⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩, ⟨h2, h.dom⟩, ⟨h3, h.dom⟩, ⟨h4, h.dom⟩⟩
theorem Pt.quic.RetryPacket.mk.make {H : Heap} {F1 F2 F3 F4 : Locs} {x0 : Aeneas.Std.U32} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} {x4 : Pion.Bytes} {y4 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) : H.rep (((F1.or F2).or F3).or F4) (_root_.quic.RetryPacket.mk x0 x1 x2 x3 x4) (Pt.quic.RetryPacket.mk y0 y1 y2 y3 y4) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h1.dom l h | exact h2.dom l h | exact h3.dom l h | exact h4.dom l h | rcases h with h | h
macro "pclose_quic_RetryPacket_mk" : tactic => `(tactic| exact Pt.quic.RetryPacket.mk.make (by peq) (by prep) (by prep) (by prep) (by prep))
theorem Pt.quic.RetryPacket.version.same {H : Heap} {F : Locs} {x : _root_.quic.RetryPacket} {y : Pt.quic.RetryPacket} (h : H.rep F x y) : x.version = y.version := (by cases x; cases y; exact (Pt.quic.RetryPacket.mk.inv h).1)
theorem Pt.quic.RetryPacket.dcid.rep {H : Heap} {F : Locs} {x : _root_.quic.RetryPacket} {y : Pt.quic.RetryPacket} (h : H.rep F x y) : H.rep F x.dcid y.dcid := (by cases x; cases y; exact (Pt.quic.RetryPacket.mk.inv h).2.1)
theorem Pt.quic.RetryPacket.scid.rep {H : Heap} {F : Locs} {x : _root_.quic.RetryPacket} {y : Pt.quic.RetryPacket} (h : H.rep F x y) : H.rep F x.scid y.scid := (by cases x; cases y; exact (Pt.quic.RetryPacket.mk.inv h).2.2.1)
theorem Pt.quic.RetryPacket.token.rep {H : Heap} {F : Locs} {x : _root_.quic.RetryPacket} {y : Pt.quic.RetryPacket} (h : H.rep F x y) : H.rep F x.token y.token := (by cases x; cases y; exact (Pt.quic.RetryPacket.mk.inv h).2.2.2.1)
theorem Pt.quic.RetryPacket.integrity_tag.rep {H : Heap} {F : Locs} {x : _root_.quic.RetryPacket} {y : Pt.quic.RetryPacket} (h : H.rep F x y) : H.rep F x.integrity_tag y.integrity_tag := (by cases x; cases y; exact (Pt.quic.RetryPacket.mk.inv h).2.2.2.2)

instance Pt.quic.LongHeader.instRep : Rep _root_.quic.LongHeader Pt.quic.LongHeader where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4 x5 x6 x7 x8, .mk y0 y1 y2 y3 y4 y5 y6 y7 y8 => x0 = y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2 ∧ Rep.rel H F x3 y3 ∧ Rep.rel H F x4 y4 ∧ x5 = y5 ∧ x6 = y6 ∧ x7 = y7 ∧ x8 = y8
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8⟩ => ⟨h0, h1, Rep.mono h h2, Rep.mono h h3, Rep.mono h h4, h5, h6, h7, h8⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8⟩ => ⟨h0, h1, Rep.frame h h2, Rep.frame h h3, Rep.frame h h4, h5, h6, h7, h8⟩
theorem Pt.quic.LongHeader.mk.inv {H : Heap} {F : Locs} {x0 : _root_.quic.LongPacketType} {y0 : _} {x1 : Aeneas.Std.U32} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} {x4 : Pion.Bytes} {y4 : _} {x5 : Aeneas.Std.I32} {y5 : _} {x6 : Aeneas.Std.I32} {y6 : _} {x7 : Aeneas.Std.I32} {y7 : _} {x8 : Aeneas.Std.I32} {y8 : _} (h : H.rep F (_root_.quic.LongHeader.mk x0 x1 x2 x3 x4 x5 x6 x7 x8) (Pt.quic.LongHeader.mk y0 y1 y2 y3 y4 y5 y6 y7 y8)) : x0 = y0 ∧ x1 = y1 ∧ H.rep F x2 y2 ∧ H.rep F x3 y3 ∧ H.rep F x4 y4 ∧ x5 = y5 ∧ x6 = y6 ∧ x7 = y7 ∧ x8 = y8 := by
  have ⟨h0, h1, h2, h3, h4, h5, h6, h7, h8⟩ := h.rel
  exact ⟨h0, h1, ⟨h2, h.dom⟩, ⟨h3, h.dom⟩, ⟨h4, h.dom⟩, h5, h6, h7, h8⟩
theorem Pt.quic.LongHeader.mk.make {H : Heap} {F2 F3 F4 : Locs} {x0 : _root_.quic.LongPacketType} {y0 : _} {x1 : Aeneas.Std.U32} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Pion.Bytes} {y3 : _} {x4 : Pion.Bytes} {y4 : _} {x5 : Aeneas.Std.I32} {y5 : _} {x6 : Aeneas.Std.I32} {y6 : _} {x7 : Aeneas.Std.I32} {y7 : _} {x8 : Aeneas.Std.I32} {y8 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) (h5 : x5 = y5) (h6 : x6 = y6) (h7 : x7 = y7) (h8 : x8 = y8) : H.rep ((F2.or F3).or F4) (_root_.quic.LongHeader.mk x0 x1 x2 x3 x4 x5 x6 x7 x8) (Pt.quic.LongHeader.mk y0 y1 y2 y3 y4 y5 y6 y7 y8) := by
  refine ⟨⟨h0, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h3.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel, h5, h6, h7, h8⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h2.dom l h | exact h3.dom l h | exact h4.dom l h | rcases h with h | h
macro "pclose_quic_LongHeader_mk" : tactic => `(tactic| exact Pt.quic.LongHeader.mk.make (by peq) (by peq) (by prep) (by prep) (by prep) (by peq) (by peq) (by peq) (by peq))
theorem Pt.quic.LongHeader.packet_type.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.packet_type = y.packet_type := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).1)
theorem Pt.quic.LongHeader.version.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.version = y.version := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.1)
theorem Pt.quic.LongHeader.dcid.rep {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : H.rep F x.dcid y.dcid := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.1)
theorem Pt.quic.LongHeader.scid.rep {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : H.rep F x.scid y.scid := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.1)
theorem Pt.quic.LongHeader.token.rep {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : H.rep F x.token y.token := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.2.1)
theorem Pt.quic.LongHeader.payload_len.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.payload_len = y.payload_len := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.2.2.1)
theorem Pt.quic.LongHeader.pn_offset.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.pn_offset = y.pn_offset := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.2.2.2.1)
theorem Pt.quic.LongHeader.packet_end.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.packet_end = y.packet_end := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.2.2.2.2.1)
theorem Pt.quic.LongHeader.first_byte.same {H : Heap} {F : Locs} {x : _root_.quic.LongHeader} {y : Pt.quic.LongHeader} (h : H.rep F x y) : x.first_byte = y.first_byte := (by cases x; cases y; exact (Pt.quic.LongHeader.mk.inv h).2.2.2.2.2.2.2.2)

instance Pt.quic.PreferredAddress.instRep : Rep _root_.quic.PreferredAddress Pt.quic.PreferredAddress where
  rel H F x y := match x, y with
    | .mk x0 x1 x2 x3 x4 x5, .mk y0 y1 y2 y3 y4 y5 => Rep.rel H F x0 y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2 ∧ x3 = y3 ∧ Rep.rel H F x4 y4 ∧ Rep.rel H F x5 y5
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5⟩ => ⟨Rep.mono h h0, h1, Rep.mono h h2, h3, Rep.mono h h4, Rep.mono h h5⟩
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2, h3, h4, h5⟩ => ⟨Rep.frame h h0, h1, Rep.frame h h2, h3, Rep.frame h h4, Rep.frame h h5⟩
theorem Pt.quic.PreferredAddress.mk.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} {y3 : _} {x4 : Pion.Bytes} {y4 : _} {x5 : Pion.Bytes} {y5 : _} (h : H.rep F (_root_.quic.PreferredAddress.mk x0 x1 x2 x3 x4 x5) (Pt.quic.PreferredAddress.mk y0 y1 y2 y3 y4 y5)) : H.rep F x0 y0 ∧ x1 = y1 ∧ H.rep F x2 y2 ∧ x3 = y3 ∧ H.rep F x4 y4 ∧ H.rep F x5 y5 := by
  have ⟨h0, h1, h2, h3, h4, h5⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, h1, ⟨h2, h.dom⟩, h3, ⟨h4, h.dom⟩, ⟨h5, h.dom⟩⟩
theorem Pt.quic.PreferredAddress.mk.make {H : Heap} {F0 F2 F4 F5 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} {y3 : _} {x4 : Pion.Bytes} {y4 : _} {x5 : Pion.Bytes} {y5 : _} (h0 : H.rep F0 x0 y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) (h3 : x3 = y3) (h4 : H.rep F4 x4 y4) (h5 : H.rep F5 x5 y5) : H.rep (((F0.or F2).or F4).or F5) (_root_.quic.PreferredAddress.mk x0 x1 x2 x3 x4 x5) (Pt.quic.PreferredAddress.mk y0 y1 y2 y3 y4 y5) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, h3, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h4.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h5.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h2.dom l h | exact h4.dom l h | exact h5.dom l h | rcases h with h | h
macro "pclose_quic_PreferredAddress_mk" : tactic => `(tactic| exact Pt.quic.PreferredAddress.mk.make (by prep) (by peq) (by prep) (by peq) (by prep) (by prep))
theorem Pt.quic.PreferredAddress.ipv4_addr.rep {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : H.rep F x.ipv4_addr y.ipv4_addr := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).1)
theorem Pt.quic.PreferredAddress.ipv4_port.same {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : x.ipv4_port = y.ipv4_port := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).2.1)
theorem Pt.quic.PreferredAddress.ipv6_addr.rep {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : H.rep F x.ipv6_addr y.ipv6_addr := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).2.2.1)
theorem Pt.quic.PreferredAddress.ipv6_port.same {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : x.ipv6_port = y.ipv6_port := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).2.2.2.1)
theorem Pt.quic.PreferredAddress.connection_id.rep {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : H.rep F x.connection_id y.connection_id := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).2.2.2.2.1)
theorem Pt.quic.PreferredAddress.stateless_reset_token.rep {H : Heap} {F : Locs} {x : _root_.quic.PreferredAddress} {y : Pt.quic.PreferredAddress} (h : H.rep F x y) : H.rep F x.stateless_reset_token y.stateless_reset_token := (by cases x; cases y; exact (Pt.quic.PreferredAddress.mk.inv h).2.2.2.2.2)

instance Pt.quic.TransportParams.instRep : Rep _root_.quic.TransportParams Addr where
  rel H F x a := ∃ (c : Pt.quic.TransportParams) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.max_idle_timeout = c.max_idle_timeout ∧ x.max_udp_payload_size = c.max_udp_payload_size ∧ x.initial_max_data = c.initial_max_data ∧ x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local ∧ x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote ∧ x.initial_max_stream_data_uni = c.initial_max_stream_data_uni ∧ x.initial_max_streams_bidi = c.initial_max_streams_bidi ∧ x.initial_max_streams_uni = c.initial_max_streams_uni ∧ x.ack_delay_exponent = c.ack_delay_exponent ∧ x.max_ack_delay = c.max_ack_delay ∧ x.disable_active_migration = c.disable_active_migration ∧ x.active_connection_id_limit = c.active_connection_id_limit ∧ x.max_datagram_frame_size = c.max_datagram_frame_size ∧ Rep.rel H (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id ∧ Rep.rel H (F.Part t 2) x.stateless_reset_token c.stateless_reset_token ∧ Rep.rel H (F.Part t 3) x.preferred_address c.preferred_address ∧ Rep.rel H (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id ∧ Rep.rel H (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id
  mono h := fun ⟨c, t, h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, r0, r2, r13, r15, r16⟩ => ⟨c, t, h0, h _ h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r0, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r2, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r13, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r15, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r16⟩
  frame h := fun ⟨c, t, h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, r0, r2, r13, r15, r16⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.frame (fun l hl => h l hl.1) r0, Rep.frame (fun l hl => h l hl.1) r2, Rep.frame (fun l hl => h l hl.1) r13, Rep.frame (fun l hl => h l hl.1) r15, Rep.frame (fun l hl => h l hl.1) r16⟩
theorem Pt.quic.TransportParams.open {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.quic.TransportParams) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.max_idle_timeout = c.max_idle_timeout ∧ x.max_udp_payload_size = c.max_udp_payload_size ∧ x.initial_max_data = c.initial_max_data ∧ x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local ∧ x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote ∧ x.initial_max_stream_data_uni = c.initial_max_stream_data_uni ∧ x.initial_max_streams_bidi = c.initial_max_streams_bidi ∧ x.initial_max_streams_uni = c.initial_max_streams_uni ∧ x.ack_delay_exponent = c.ack_delay_exponent ∧ x.max_ack_delay = c.max_ack_delay ∧ x.disable_active_migration = c.disable_active_migration ∧ x.active_connection_id_limit = c.active_connection_id_limit ∧ x.max_datagram_frame_size = c.max_datagram_frame_size ∧ H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id ∧ H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token ∧ H.rep (F.Part t 3) x.preferred_address c.preferred_address ∧ H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id ∧ H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id := by
  obtain ⟨c, t, h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, r0, r2, r13, r15, r16⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, ⟨r0, fun l hl => h.dom l hl.1⟩, ⟨r2, fun l hl => h.dom l hl.1⟩, ⟨r13, fun l hl => h.dom l hl.1⟩, ⟨r15, fun l hl => h.dom l hl.1⟩, ⟨r16, fun l hl => h.dom l hl.1⟩⟩
theorem Pt.quic.TransportParams.close {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id) (r2 : H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token) (r13 : H.rep (F.Part t 3) x.preferred_address c.preferred_address) (r15 : H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, r0.rel, r2.rel, r13.rel, r15.rel, r16.rel⟩, hF⟩
theorem Pt.quic.TransportParams.close1 {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r2 : H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token) (r13 : H.rep (F.Part t 3) x.preferred_address c.preferred_address) (r15 : H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id) (r0 : H.rep G x.original_destination_connection_id c.original_destination_connection_id) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 1, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun _ => Locs.retag_new hd) r0.rel, Rep.mono (fun _ => Locs.retag_old) r2.rel, Rep.mono (fun _ => Locs.retag_old) r13.rel, Rep.mono (fun _ => Locs.retag_old) r15.rel, Rep.mono (fun _ => Locs.retag_old) r16.rel⟩,
    fun l h => h.elim (hF l) (r0.dom l)⟩
theorem Pt.quic.TransportParams.close2 {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id) (r13 : H.rep (F.Part t 3) x.preferred_address c.preferred_address) (r15 : H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id) (r2 : H.rep G x.stateless_reset_token c.stateless_reset_token) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 2, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun _ => Locs.retag_old) r0.rel, Rep.mono (fun _ => Locs.retag_new hd) r2.rel, Rep.mono (fun _ => Locs.retag_old) r13.rel, Rep.mono (fun _ => Locs.retag_old) r15.rel, Rep.mono (fun _ => Locs.retag_old) r16.rel⟩,
    fun l h => h.elim (hF l) (r2.dom l)⟩
theorem Pt.quic.TransportParams.close3 {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id) (r2 : H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token) (r15 : H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id) (r13 : H.rep G x.preferred_address c.preferred_address) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 3, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun _ => Locs.retag_old) r0.rel, Rep.mono (fun _ => Locs.retag_old) r2.rel, Rep.mono (fun _ => Locs.retag_new hd) r13.rel, Rep.mono (fun _ => Locs.retag_old) r15.rel, Rep.mono (fun _ => Locs.retag_old) r16.rel⟩,
    fun l h => h.elim (hF l) (r13.dom l)⟩
theorem Pt.quic.TransportParams.close4 {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id) (r2 : H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token) (r13 : H.rep (F.Part t 3) x.preferred_address c.preferred_address) (r16 : H.rep (F.Part t 5) x.retry_source_connection_id c.retry_source_connection_id) (r15 : H.rep G x.initial_source_connection_id c.initial_source_connection_id) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 4, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun _ => Locs.retag_old) r0.rel, Rep.mono (fun _ => Locs.retag_old) r2.rel, Rep.mono (fun _ => Locs.retag_old) r13.rel, Rep.mono (fun _ => Locs.retag_new hd) r15.rel, Rep.mono (fun _ => Locs.retag_old) r16.rel⟩,
    fun l h => h.elim (hF l) (r15.dom l)⟩
theorem Pt.quic.TransportParams.close5 {H : Heap} {F : Locs} {x : _root_.quic.TransportParams} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep (F.Part t 1) x.original_destination_connection_id c.original_destination_connection_id) (r2 : H.rep (F.Part t 2) x.stateless_reset_token c.stateless_reset_token) (r13 : H.rep (F.Part t 3) x.preferred_address c.preferred_address) (r15 : H.rep (F.Part t 4) x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep G x.retry_source_connection_id c.retry_source_connection_id) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 5, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun _ => Locs.retag_old) r0.rel, Rep.mono (fun _ => Locs.retag_old) r2.rel, Rep.mono (fun _ => Locs.retag_old) r13.rel, Rep.mono (fun _ => Locs.retag_old) r15.rel, Rep.mono (fun _ => Locs.retag_new hd) r16.rel⟩,
    fun l h => h.elim (hF l) (r16.dom l)⟩
open Classical in
theorem Pt.quic.TransportParams.closeNew {H : Heap} {x : _root_.quic.TransportParams} {a : Addr} {G0 G2 G13 G15 G16 : Locs} {c : Pt.quic.TransportParams} (h0 : H.at _ a c)
    (r0 : H.rep G0 x.original_destination_connection_id c.original_destination_connection_id) (r2 : H.rep G2 x.stateless_reset_token c.stateless_reset_token) (r13 : H.rep G13 x.preferred_address c.preferred_address) (r15 : H.rep G15 x.initial_source_connection_id c.initial_source_connection_id) (r16 : H.rep G16 x.retry_source_connection_id c.retry_source_connection_id) (p1 : x.max_idle_timeout = c.max_idle_timeout) (p3 : x.max_udp_payload_size = c.max_udp_payload_size) (p4 : x.initial_max_data = c.initial_max_data) (p5 : x.initial_max_stream_data_bidi_local = c.initial_max_stream_data_bidi_local) (p6 : x.initial_max_stream_data_bidi_remote = c.initial_max_stream_data_bidi_remote) (p7 : x.initial_max_stream_data_uni = c.initial_max_stream_data_uni) (p8 : x.initial_max_streams_bidi = c.initial_max_streams_bidi) (p9 : x.initial_max_streams_uni = c.initial_max_streams_uni) (p10 : x.ack_delay_exponent = c.ack_delay_exponent) (p11 : x.max_ack_delay = c.max_ack_delay) (p12 : x.disable_active_migration = c.disable_active_migration) (p14 : x.active_connection_id_limit = c.active_connection_id_limit) (p17 : x.max_datagram_frame_size = c.max_datagram_frame_size)
    (e0 : (Locs.one a).Disj G0) (e2 : (Locs.one a).Disj G2) (e13 : (Locs.one a).Disj G13) (e15 : (Locs.one a).Disj G15) (e16 : (Locs.one a).Disj G16) (d0_2 : G0.Disj G2) (d0_13 : G0.Disj G13) (d0_15 : G0.Disj G15) (d0_16 : G0.Disj G16) (d2_13 : G2.Disj G13) (d2_15 : G2.Disj G15) (d2_16 : G2.Disj G16) (d13_15 : G13.Disj G15) (d13_16 : G13.Disj G16) (d15_16 : G15.Disj G16) : H.rep ((Locs.one a).or (G0.or (G2.or (G13.or (G15.or G16))))) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else if G0 l then 1 else if G2 l then 2 else if G13 l then 3 else if G15 l then 4 else if G16 l then 5 else 0, h0, .inl rfl, if_pos rfl, p1, p3, p4, p5, p6, p7, p8, p9, p10, p11, p12, p14, p17, Rep.mono (fun l h => ⟨.inr (.inl h), (if_neg (fun e => e0 l e h)).trans <| if_pos h⟩) r0.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inl h)), (if_neg (fun e => e2 l e h)).trans <| (if_neg (fun g => d0_2 l g h)).trans <| if_pos h⟩) r2.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inr (.inl h))), (if_neg (fun e => e13 l e h)).trans <| (if_neg (fun g => d0_13 l g h)).trans <| (if_neg (fun g => d2_13 l g h)).trans <| if_pos h⟩) r13.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inr (.inr (.inl h)))), (if_neg (fun e => e15 l e h)).trans <| (if_neg (fun g => d0_15 l g h)).trans <| (if_neg (fun g => d2_15 l g h)).trans <| (if_neg (fun g => d13_15 l g h)).trans <| if_pos h⟩) r15.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inr (.inr (.inr h)))), (if_neg (fun e => e16 l e h)).trans <| (if_neg (fun g => d0_16 l g h)).trans <| (if_neg (fun g => d2_16 l g h)).trans <| (if_neg (fun g => d13_16 l g h)).trans <| (if_neg (fun g => d15_16 l g h)).trans <| if_pos h⟩) r16.rel⟩,
    fun l h => by
      rcases h with h | h | h | h | h | h
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
      · exact r0.dom l h
      · exact r2.dom l h
      · exact r13.dom l h
      · exact r15.dom l h
      · exact r16.dom l h⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.quic.TransportParams.open $h)
macro "pclose_quic_TransportParams" : tactic => `(tactic| first
  | exact Pt.quic.TransportParams.close (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.quic.TransportParams.close1 (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.quic.TransportParams.close2 (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.quic.TransportParams.close3 (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.quic.TransportParams.close4 (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.quic.TransportParams.close5 (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.quic.TransportParams.closeNew (by assumption) (by prep) (by prep) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj))

instance Pt.quic.Frame.instRep : Rep _root_.quic.Frame Pt.quic.Frame where
  rel H F x y := match x, y with
    | .Padding x0, .Padding y0 => x0 = y0
    | .Ping, .Ping => True
    | .Ack x0, .Ack y0 => Rep.rel H F x0 y0
    | .ResetStream x0 x1 x2, .ResetStream y0 y1 y2 => x0 = y0 ∧ x1 = y1 ∧ x2 = y2
    | .StopSending x0 x1, .StopSending y0 y1 => x0 = y0 ∧ x1 = y1
    | .Crypto x0 x1, .Crypto y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | .NewToken x0, .NewToken y0 => Rep.rel H F x0 y0
    | .Stream x0, .Stream y0 => Rep.rel H F x0 y0
    | .MaxData x0, .MaxData y0 => x0 = y0
    | .MaxStreamData x0 x1, .MaxStreamData y0 y1 => x0 = y0 ∧ x1 = y1
    | .MaxStreams x0 x1, .MaxStreams y0 y1 => x0 = y0 ∧ x1 = y1
    | .DataBlocked x0, .DataBlocked y0 => x0 = y0
    | .StreamDataBlocked x0 x1, .StreamDataBlocked y0 y1 => x0 = y0 ∧ x1 = y1
    | .StreamsBlocked x0 x1, .StreamsBlocked y0 y1 => x0 = y0 ∧ x1 = y1
    | .NewConnectionId x0, .NewConnectionId y0 => Rep.rel H F x0 y0
    | .RetireConnectionId x0, .RetireConnectionId y0 => x0 = y0
    | .PathChallenge x0, .PathChallenge y0 => Rep.rel H F x0 y0
    | .PathResponse x0, .PathResponse y0 => Rep.rel H F x0 y0
    | .ConnectionClose x0, .ConnectionClose y0 => Rep.rel H F x0 y0
    | .HandshakeDone, .HandshakeDone => True
    | .Datagram x0 x1, .Datagram y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, h1, h2⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, h1, h2⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun h => h.elim
theorem Pt.quic.Frame.Padding.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.quic.Frame.Padding x0) (Pt.quic.Frame.Padding y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.quic.Frame.Padding.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.quic.Frame.Padding x0) (Pt.quic.Frame.Padding y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_Padding" : tactic => `(tactic| exact Pt.quic.Frame.Padding.make (by peq))
theorem Pt.quic.Frame.Ping.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.quic.Frame.Ping ) (Pt.quic.Frame.Ping )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.quic.Frame.Ping.make {H : Heap}    : H.rep .none (_root_.quic.Frame.Ping ) (Pt.quic.Frame.Ping ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_Ping" : tactic => `(tactic| exact Pt.quic.Frame.Ping.make)
theorem Pt.quic.Frame.Ack.inv {H : Heap} {F : Locs} {x0 : _root_.quic.AckFrame} {y0 : _} (h : H.rep F (_root_.quic.Frame.Ack x0) (Pt.quic.Frame.Ack y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.Ack.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.AckFrame} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.Ack x0) (Pt.quic.Frame.Ack y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_Ack" : tactic => `(tactic| exact Pt.quic.Frame.Ack.make (by prep))
theorem Pt.quic.Frame.ResetStream.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} (h : H.rep F (_root_.quic.Frame.ResetStream x0 x1 x2) (Pt.quic.Frame.ResetStream y0 y1 y2)) : x0 = y0 ∧ x1 = y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, h1, h2⟩
theorem Pt.quic.Frame.ResetStream.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} {x2 : Aeneas.Std.U64} {y2 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : x2 = y2) : H.rep .none (_root_.quic.Frame.ResetStream x0 x1 x2) (Pt.quic.Frame.ResetStream y0 y1 y2) := by
  refine ⟨⟨h0, h1, h2⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_ResetStream" : tactic => `(tactic| exact Pt.quic.Frame.ResetStream.make (by peq) (by peq) (by peq))
theorem Pt.quic.Frame.StopSending.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h : H.rep F (_root_.quic.Frame.StopSending x0 x1) (Pt.quic.Frame.StopSending y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.quic.Frame.StopSending.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.quic.Frame.StopSending x0 x1) (Pt.quic.Frame.StopSending y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_StopSending" : tactic => `(tactic| exact Pt.quic.Frame.StopSending.make (by peq) (by peq))
theorem Pt.quic.Frame.Crypto.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h : H.rep F (_root_.quic.Frame.Crypto x0 x1) (Pt.quic.Frame.Crypto y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.quic.Frame.Crypto.make {H : Heap} {F1 : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.quic.Frame.Crypto x0 x1) (Pt.quic.Frame.Crypto y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_quic_Frame_Crypto" : tactic => `(tactic| exact Pt.quic.Frame.Crypto.make (by peq) (by prep))
theorem Pt.quic.Frame.NewToken.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} (h : H.rep F (_root_.quic.Frame.NewToken x0) (Pt.quic.Frame.NewToken y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.NewToken.make {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.NewToken x0) (Pt.quic.Frame.NewToken y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_NewToken" : tactic => `(tactic| exact Pt.quic.Frame.NewToken.make (by prep))
theorem Pt.quic.Frame.Stream.inv {H : Heap} {F : Locs} {x0 : _root_.quic.StreamFrame} {y0 : _} (h : H.rep F (_root_.quic.Frame.Stream x0) (Pt.quic.Frame.Stream y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.Stream.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.StreamFrame} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.Stream x0) (Pt.quic.Frame.Stream y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_Stream" : tactic => `(tactic| exact Pt.quic.Frame.Stream.make (by prep))
theorem Pt.quic.Frame.MaxData.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} (h : H.rep F (_root_.quic.Frame.MaxData x0) (Pt.quic.Frame.MaxData y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.quic.Frame.MaxData.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.quic.Frame.MaxData x0) (Pt.quic.Frame.MaxData y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_MaxData" : tactic => `(tactic| exact Pt.quic.Frame.MaxData.make (by peq))
theorem Pt.quic.Frame.MaxStreamData.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h : H.rep F (_root_.quic.Frame.MaxStreamData x0 x1) (Pt.quic.Frame.MaxStreamData y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.quic.Frame.MaxStreamData.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.quic.Frame.MaxStreamData x0 x1) (Pt.quic.Frame.MaxStreamData y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_MaxStreamData" : tactic => `(tactic| exact Pt.quic.Frame.MaxStreamData.make (by peq) (by peq))
theorem Pt.quic.Frame.MaxStreams.inv {H : Heap} {F : Locs} {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h : H.rep F (_root_.quic.Frame.MaxStreams x0 x1) (Pt.quic.Frame.MaxStreams y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.quic.Frame.MaxStreams.make {H : Heap}  {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.quic.Frame.MaxStreams x0 x1) (Pt.quic.Frame.MaxStreams y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_MaxStreams" : tactic => `(tactic| exact Pt.quic.Frame.MaxStreams.make (by peq) (by peq))
theorem Pt.quic.Frame.DataBlocked.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} (h : H.rep F (_root_.quic.Frame.DataBlocked x0) (Pt.quic.Frame.DataBlocked y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.quic.Frame.DataBlocked.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.quic.Frame.DataBlocked x0) (Pt.quic.Frame.DataBlocked y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_DataBlocked" : tactic => `(tactic| exact Pt.quic.Frame.DataBlocked.make (by peq))
theorem Pt.quic.Frame.StreamDataBlocked.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h : H.rep F (_root_.quic.Frame.StreamDataBlocked x0 x1) (Pt.quic.Frame.StreamDataBlocked y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.quic.Frame.StreamDataBlocked.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.quic.Frame.StreamDataBlocked x0 x1) (Pt.quic.Frame.StreamDataBlocked y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_StreamDataBlocked" : tactic => `(tactic| exact Pt.quic.Frame.StreamDataBlocked.make (by peq) (by peq))
theorem Pt.quic.Frame.StreamsBlocked.inv {H : Heap} {F : Locs} {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h : H.rep F (_root_.quic.Frame.StreamsBlocked x0 x1) (Pt.quic.Frame.StreamsBlocked y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.quic.Frame.StreamsBlocked.make {H : Heap}  {x0 : Bool} {y0 : _} {x1 : Aeneas.Std.U64} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.quic.Frame.StreamsBlocked x0 x1) (Pt.quic.Frame.StreamsBlocked y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_StreamsBlocked" : tactic => `(tactic| exact Pt.quic.Frame.StreamsBlocked.make (by peq) (by peq))
theorem Pt.quic.Frame.NewConnectionId.inv {H : Heap} {F : Locs} {x0 : _root_.quic.NewConnectionIdFrame} {y0 : _} (h : H.rep F (_root_.quic.Frame.NewConnectionId x0) (Pt.quic.Frame.NewConnectionId y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.NewConnectionId.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.NewConnectionIdFrame} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.NewConnectionId x0) (Pt.quic.Frame.NewConnectionId y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_NewConnectionId" : tactic => `(tactic| exact Pt.quic.Frame.NewConnectionId.make (by prep))
theorem Pt.quic.Frame.RetireConnectionId.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U64} {y0 : _} (h : H.rep F (_root_.quic.Frame.RetireConnectionId x0) (Pt.quic.Frame.RetireConnectionId y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.quic.Frame.RetireConnectionId.make {H : Heap}  {x0 : Aeneas.Std.U64} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.quic.Frame.RetireConnectionId x0) (Pt.quic.Frame.RetireConnectionId y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_RetireConnectionId" : tactic => `(tactic| exact Pt.quic.Frame.RetireConnectionId.make (by peq))
theorem Pt.quic.Frame.PathChallenge.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} (h : H.rep F (_root_.quic.Frame.PathChallenge x0) (Pt.quic.Frame.PathChallenge y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.PathChallenge.make {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.PathChallenge x0) (Pt.quic.Frame.PathChallenge y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_PathChallenge" : tactic => `(tactic| exact Pt.quic.Frame.PathChallenge.make (by prep))
theorem Pt.quic.Frame.PathResponse.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} (h : H.rep F (_root_.quic.Frame.PathResponse x0) (Pt.quic.Frame.PathResponse y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.PathResponse.make {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.PathResponse x0) (Pt.quic.Frame.PathResponse y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_PathResponse" : tactic => `(tactic| exact Pt.quic.Frame.PathResponse.make (by prep))
theorem Pt.quic.Frame.ConnectionClose.inv {H : Heap} {F : Locs} {x0 : _root_.quic.ConnectionCloseFrame} {y0 : _} (h : H.rep F (_root_.quic.Frame.ConnectionClose x0) (Pt.quic.Frame.ConnectionClose y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.Frame.ConnectionClose.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.ConnectionCloseFrame} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.Frame.ConnectionClose x0) (Pt.quic.Frame.ConnectionClose y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_Frame_ConnectionClose" : tactic => `(tactic| exact Pt.quic.Frame.ConnectionClose.make (by prep))
theorem Pt.quic.Frame.HandshakeDone.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.quic.Frame.HandshakeDone ) (Pt.quic.Frame.HandshakeDone )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.quic.Frame.HandshakeDone.make {H : Heap}    : H.rep .none (_root_.quic.Frame.HandshakeDone ) (Pt.quic.Frame.HandshakeDone ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_quic_Frame_HandshakeDone" : tactic => `(tactic| exact Pt.quic.Frame.HandshakeDone.make)
theorem Pt.quic.Frame.Datagram.inv {H : Heap} {F : Locs} {x0 : Bool} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h : H.rep F (_root_.quic.Frame.Datagram x0 x1) (Pt.quic.Frame.Datagram y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.quic.Frame.Datagram.make {H : Heap} {F1 : Locs} {x0 : Bool} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.quic.Frame.Datagram x0 x1) (Pt.quic.Frame.Datagram y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_quic_Frame_Datagram" : tactic => `(tactic| exact Pt.quic.Frame.Datagram.make (by peq) (by prep))

instance Pt.quic.ParsedHeader.instRep : Rep _root_.quic.ParsedHeader Pt.quic.ParsedHeader where
  rel H F x y := match x, y with
    | .Long x0, .Long y0 => Rep.rel H F x0 y0
    | .Short x0, .Short y0 => Rep.rel H F x0 y0
    | .Retry x0, .Retry y0 => Rep.rel H F x0 y0
    | .VersionNegotiation x0, .VersionNegotiation y0 => Rep.rel H F x0 y0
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
theorem Pt.quic.ParsedHeader.Long.inv {H : Heap} {F : Locs} {x0 : _root_.quic.LongHeader} {y0 : _} (h : H.rep F (_root_.quic.ParsedHeader.Long x0) (Pt.quic.ParsedHeader.Long y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.ParsedHeader.Long.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.LongHeader} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.ParsedHeader.Long x0) (Pt.quic.ParsedHeader.Long y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_ParsedHeader_Long" : tactic => `(tactic| exact Pt.quic.ParsedHeader.Long.make (by prep))
theorem Pt.quic.ParsedHeader.Short.inv {H : Heap} {F : Locs} {x0 : _root_.quic.ShortHeader} {y0 : _} (h : H.rep F (_root_.quic.ParsedHeader.Short x0) (Pt.quic.ParsedHeader.Short y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.ParsedHeader.Short.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.ShortHeader} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.ParsedHeader.Short x0) (Pt.quic.ParsedHeader.Short y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_ParsedHeader_Short" : tactic => `(tactic| exact Pt.quic.ParsedHeader.Short.make (by prep))
theorem Pt.quic.ParsedHeader.Retry.inv {H : Heap} {F : Locs} {x0 : _root_.quic.RetryPacket} {y0 : _} (h : H.rep F (_root_.quic.ParsedHeader.Retry x0) (Pt.quic.ParsedHeader.Retry y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.ParsedHeader.Retry.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.RetryPacket} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.ParsedHeader.Retry x0) (Pt.quic.ParsedHeader.Retry y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_ParsedHeader_Retry" : tactic => `(tactic| exact Pt.quic.ParsedHeader.Retry.make (by prep))
theorem Pt.quic.ParsedHeader.VersionNegotiation.inv {H : Heap} {F : Locs} {x0 : _root_.quic.VersionNegotiationPacket} {y0 : _} (h : H.rep F (_root_.quic.ParsedHeader.VersionNegotiation x0) (Pt.quic.ParsedHeader.VersionNegotiation y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.quic.ParsedHeader.VersionNegotiation.make {H : Heap} {F0 : Locs} {x0 : _root_.quic.VersionNegotiationPacket} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.quic.ParsedHeader.VersionNegotiation x0) (Pt.quic.ParsedHeader.VersionNegotiation y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_quic_ParsedHeader_VersionNegotiation" : tactic => `(tactic| exact Pt.quic.ParsedHeader.VersionNegotiation.make (by prep))
