import Http3Proofs.Common

open Aeneas Aeneas.Std Result Pion http3

namespace Http3Proofs

/-! RFC 9114 §6.2.1 Control stream uniqueness and frame admission rules. -/

/-- Control stream state machine invariants for `accept_control_frame`:
1. Before peer `SETTINGS` (`settings_received = false`), ONLY `SETTINGS` (`0x04`) is accepted;
   any other frame type is rejected with `H3_MISSING_SETTINGS` (`0x010a`).
2. After peer `SETTINGS` (`settings_received = true`), a second `SETTINGS` frame is rejected
   with `H3_FRAME_UNEXPECTED` (`0x0105`), and stream/forbidden frame types (`DATA`, `HEADERS`,
   `PUSH_PROMISE`, `MAX_PUSH_ID`) are rejected with `H3_FRAME_UNEXPECTED`. -/
theorem settings_unique (ftype : Std.U64) :
    (accept_control_frame false ftype = ok (.Ok true) ↔ ftype = frame_settings) ∧
    (ftype ≠ frame_settings →
      accept_control_frame false ftype =
        ok (.Err (.ProtocolError h3_missing_settings "first frame on control stream must be SETTINGS"))) ∧
    (accept_control_frame true frame_settings =
      ok (.Err (.ProtocolError h3_frame_unexpected "duplicate SETTINGS frame"))) ∧
    (ftype = frame_data ∨ ftype = frame_headers ∨ ftype = frame_push_promise ∨ ftype = frame_max_push_id →
      accept_control_frame true ftype =
        ok (.Err (.ProtocolError h3_frame_unexpected "unexpected frame on control stream"))) := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · unfold accept_control_frame
    by_cases hf : ftype = frame_settings
    · simp [hf]
    · simp [hf]
  · intro hf
    unfold accept_control_frame
    simp [hf]
  · unfold accept_control_frame
    simp
  · intro h_forb
    unfold accept_control_frame
    have hne : ftype ≠ frame_settings := by
      rcases h_forb with rfl | rfl | rfl | rfl <;> decide
    have hcond : ((((ftype == frame_data) || (ftype == frame_headers)) || (ftype == frame_push_promise)) || (ftype == frame_max_push_id)) = true := by
      rcases h_forb with rfl | rfl | rfl | rfl <;> rfl
    simp [hne, hcond]

end Http3Proofs
