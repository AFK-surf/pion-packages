import QuicProofs.HeaderProtection

open Aeneas Aeneas.Std Result
open quic

namespace QuicProofs

/-- The decoder's GREASE parameter dispatch rejects a nonempty RFC 9287 advertisement. -/
theorem grease_quic_bit_nonempty_rejected (plen : I32) (advertised : Bool)
    (h : plen ≠ 0#i32) :
    decode_grease_quic_bit 10930#u64 plen advertised = ok (.Err .InvalidTransportParam) := by
  simp [decode_grease_quic_bit, grease_quic_bit_id, h]

/-- The check shared by short and non-Version-Negotiation long headers rejects a cleared
fixed bit when this connection has not advertised RFC 9287. -/
theorem ungreased_fixed_bit_enforced (b0 : I32)
    (h : (b0.bv &&& 64#32).toNat = 0) :
    validate_packet_fixed_bit b0 false = ok (.Err .InvalidPacket) := by
  have masked : Pion.I32.band b0 64#i32 = 0#i32 := by
    rw [I32.eq_equiv_bv_eq]
    apply BitVec.eq_of_toNat_eq
    exact h
  unfold validate_packet_fixed_bit
  rw [masked] <;> rfl

end QuicProofs
