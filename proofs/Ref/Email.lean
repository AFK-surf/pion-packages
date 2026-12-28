import Reps.Email
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.email.addr_is_atext.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.addr_is_atext x0) (Px.email.addr_is_atext x0) (Ok .none .none H) := by
  unfold _root_.email.addr_is_atext Px.email.addr_is_atext; prefine
theorem _root_.Px.email.addr_is_dtext.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.addr_is_dtext x0) (Px.email.addr_is_dtext x0) (Ok .none .none H) := by
  unfold _root_.email.addr_is_dtext Px.email.addr_is_dtext; prefine
theorem _root_.Px.email.addr_is_qtext_char.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.addr_is_qtext_char x0) (Px.email.addr_is_qtext_char x0) (Ok .none .none H) := by
  unfold _root_.email.addr_is_qtext_char Px.email.addr_is_qtext_char; prefine
theorem _root_.Px.email.dt_is_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.dt_is_digit x0) (Px.email.dt_is_digit x0) (Ok .none .none H) := by
  unfold _root_.email.dt_is_digit Px.email.dt_is_digit; prefine
theorem _root_.Px.email.dt_is_valid_offset_seconds.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.dt_is_valid_offset_seconds x0) (Px.email.dt_is_valid_offset_seconds x0) (Ok .none .none H) := by
  unfold _root_.email.dt_is_valid_offset_seconds Px.email.dt_is_valid_offset_seconds; prefine
theorem _root_.Px.email.dt_numeric_offset_seconds.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.dt_numeric_offset_seconds x0 x1 x2) (Px.email.dt_numeric_offset_seconds x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.email.dt_numeric_offset_seconds Px.email.dt_numeric_offset_seconds; prefine
theorem _root_.Px.email.dt_epoch_floor_day.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.email.dt_epoch_floor_day x0) (Px.email.dt_epoch_floor_day x0) (Ok .none .none H) := by
  unfold _root_.email.dt_epoch_floor_day Px.email.dt_epoch_floor_day; prefine
theorem _root_.Px.email.dt_epoch_rem_sec.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.email.dt_epoch_rem_sec x0) (Px.email.dt_epoch_rem_sec x0) (Ok .none .none H) := by
  unfold _root_.email.dt_epoch_rem_sec Px.email.dt_epoch_rem_sec; prefine
theorem _root_.Px.email.hdr_ascii_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.hdr_ascii_lower x0) (Px.email.hdr_ascii_lower x0) (Ok .none .none H) := by
  unfold _root_.email.hdr_ascii_lower Px.email.hdr_ascii_lower; prefine
theorem _root_.Px.email.email_is_ftext.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.email_is_ftext x0) (Px.email.email_is_ftext x0) (Ok .none .none H) := by
  unfold _root_.email.email_is_ftext Px.email.email_is_ftext; prefine
theorem _root_.Px.email.email_is_injection_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.email.email_is_injection_byte x0) (Px.email.email_is_injection_byte x0) (Ok .none .none H) := by
  unfold _root_.email.email_is_injection_byte Px.email.email_is_injection_byte; prefine
end Ref
