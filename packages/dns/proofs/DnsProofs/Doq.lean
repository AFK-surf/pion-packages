import Models.Dns
import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open dns QuicProofs

namespace DnsProofs

/-! RFC 9250 §4.2 / §4.2.1: DoQ length-prefix bounds and Message ID == 0 check. -/

private theorem doq_v0 : (0#i32 : I32).val = 0 := rfl
private theorem doq_v12 : (12#i32 : I32).val = 12 := rfl
private theorem doq_v65535 : (65535#i32 : I32).val = 65535 := rfl

theorem doq_length_bounds (wire_len : I32) :
    Spec (doq_wire_length_valid wire_len) (fun r =>
      (r = true ↔ (12 ≤ wire_len.val ∧ wire_len.val ≤ 65535)) ∧
      (r = true →
        14 ≤ wire_len.val + 2 ∧ wire_len.val + 2 ≤ 65537 ∧
        (wire_len.val / 256) * 256 + (wire_len.val % 256) = wire_len.val ∧
        0 ≤ wire_len.val / 256 ∧ wire_len.val / 256 ≤ 255 ∧
        0 ≤ wire_len.val % 256 ∧ wire_len.val % 256 ≤ 255)) := by
  unfold doq_wire_length_valid
  refine spec_ok ?_
  have hge : (wire_len >= 12#i32) ↔ 12 ≤ wire_len.val := by
    change (12#i32 : I32).val ≤ wire_len.val ↔ 12 ≤ wire_len.val
    rw [doq_v12]
  have hle : (wire_len <= 65535#i32) ↔ wire_len.val ≤ 65535 := by
    change wire_len.val ≤ (65535#i32 : I32).val ↔ wire_len.val ≤ 65535
    rw [doq_v65535]
  have hiff : ((decide (wire_len >= 12#i32) && decide (wire_len <= 65535#i32)) = true) ↔
      (12 ≤ wire_len.val ∧ wire_len.val ≤ 65535) := by
    simp [Bool.and_eq_true, decide_eq_true_eq, hge, hle]
  refine ⟨hiff, fun hr => ?_⟩
  have hb := hiff.mp hr
  omega

theorem doq_id_zero_spec (b0 b1 : I32) :
    Spec (doq_message_id_zero b0 b1) (fun r => r = true ↔ (b0.val = 0 ∧ b1.val = 0)) := by
  unfold doq_message_id_zero
  refine spec_ok ?_
  have h0 : (b0 == 0#i32) = true ↔ b0.val = 0 := by
    rw [beq_iff_eq, IScalar.eq_equiv, doq_v0]
  have h1 : (b1 == 0#i32) = true ↔ b1.val = 0 := by
    rw [beq_iff_eq, IScalar.eq_equiv, doq_v0]
  simp [Bool.and_eq_true, h0, h1]

end DnsProofs
