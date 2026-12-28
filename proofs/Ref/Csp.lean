import Reps.Csp
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.csp.cors_is_unsafe_request_header_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.cors_is_unsafe_request_header_byte x0) (Px.csp.cors_is_unsafe_request_header_byte x0) (Ok .none .none H) := by
  unfold _root_.csp.cors_is_unsafe_request_header_byte Px.csp.cors_is_unsafe_request_header_byte; prefine
theorem _root_.Px.csp.cors_is_language_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.cors_is_language_byte x0) (Px.csp.cors_is_language_byte x0) (Ok .none .none H) := by
  unfold _root_.csp.cors_is_language_byte Px.csp.cors_is_language_byte; prefine
theorem _root_.Px.csp.cors_clamp_max_age.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.cors_clamp_max_age x0) (Px.csp.cors_clamp_max_age x0) (Ok .none .none H) := by
  unfold _root_.csp.cors_clamp_max_age Px.csp.cors_clamp_max_age; prefine
theorem _root_.Px.csp.csp_is_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_ws x0) (Px.csp.csp_is_ws x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_ws Px.csp.csp_is_ws; prefine
theorem _root_.Px.csp.csp_is_alpha.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_alpha x0) (Px.csp.csp_is_alpha x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_alpha Px.csp.csp_is_alpha; prefine
theorem _root_.Px.csp.csp_is_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_digit x0) (Px.csp.csp_is_digit x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_digit Px.csp.csp_is_digit; prefine
theorem _root_.Px.csp.csp_port_step.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_port_step x0 x1) (Px.csp.csp_port_step x0 x1) (Ok .none .none H) := by
  unfold _root_.csp.csp_port_step Px.csp.csp_port_step; prefine
theorem _root_.Px.csp.csp_is_safe_serialized_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_safe_serialized_byte x0) (Px.csp.csp_is_safe_serialized_byte x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_safe_serialized_byte Px.csp.csp_is_safe_serialized_byte; prefine
theorem _root_.Px.csp.csp_is_safe_directive_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_safe_directive_byte x0) (Px.csp.csp_is_safe_directive_byte x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_safe_directive_byte Px.csp.csp_is_safe_directive_byte; prefine
theorem _root_.Px.csp.csp_is_illegal_header_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.csp.csp_is_illegal_header_byte x0) (Px.csp.csp_is_illegal_header_byte x0) (Ok .none .none H) := by
  unfold _root_.csp.csp_is_illegal_header_byte Px.csp.csp_is_illegal_header_byte; prefine
end Ref
