import Reps.Http1
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.http1.chunk_size_hex_step.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.chunk_size_hex_step x0 x1 x2) (Px.http1.chunk_size_hex_step x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http1.chunk_size_hex_step Px.http1.chunk_size_hex_step; prefine
theorem _root_.Px.http1.is_tchar_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.is_tchar_byte x0) (Px.http1.is_tchar_byte x0) (Ok .none .none H) := by
  unfold _root_.http1.is_tchar_byte Px.http1.is_tchar_byte; prefine
theorem _root_.Px.http1.is_header_val_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.is_header_val_byte x0) (Px.http1.is_header_val_byte x0) (Ok .none .none H) := by
  unfold _root_.http1.is_header_val_byte Px.http1.is_header_val_byte; prefine
theorem _root_.Px.http1.is_crlf_or_nul_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.is_crlf_or_nul_byte x0) (Px.http1.is_crlf_or_nul_byte x0) (Ok .none .none H) := by
  unfold _root_.http1.is_crlf_or_nul_byte Px.http1.is_crlf_or_nul_byte; prefine
theorem _root_.Px.http1.hex_digit_value.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.hex_digit_value x0) (Px.http1.hex_digit_value x0) (Ok .none .none H) := by
  unfold _root_.http1.hex_digit_value Px.http1.hex_digit_value; prefine
theorem _root_.Px.http1.ascii_lower_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.ascii_lower_byte x0) (Px.http1.ascii_lower_byte x0) (Ok .none .none H) := by
  unfold _root_.http1.ascii_lower_byte Px.http1.ascii_lower_byte; prefine
theorem _root_.Px.http1.u63_decimal_step.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.u63_decimal_step x0 x1) (Px.http1.u63_decimal_step x0 x1) (Ok .none .none H) := by
  unfold _root_.http1.u63_decimal_step Px.http1.u63_decimal_step; prefine
theorem _root_.Px.http1.te_coding_step.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool} {x2 : Bool}   :
    Refines Γ H (_root_.http1.te_coding_step x0 x1 x2) (Px.http1.te_coding_step x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http1.te_coding_step Px.http1.te_coding_step; prefine
theorem _root_.Px.http1.parse_status_digits.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.parse_status_digits x0 x1 x2) (Px.http1.parse_status_digits x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http1.parse_status_digits Px.http1.parse_status_digits; prefine
theorem _root_.Px.http1.version_eq.ref {H : Heap} {x0 : _root_.http1.Version} {x1 : _root_.http1.Version}   :
    Refines Γ H (_root_.http1.version_eq x0 x1) (Px.http1.version_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.http1.version_eq Px.http1.version_eq; prefine
theorem _root_.Px.http1.is_bodyless_status.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.is_bodyless_status x0) (Px.http1.is_bodyless_status x0) (Ok .none .none H) := by
  unfold _root_.http1.is_bodyless_status Px.http1.is_bodyless_status; prefine
theorem _root_.Px.http1.effective_response_framing.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : _root_.http1.Framing}   :
    Refines Γ H (_root_.http1.effective_response_framing x0 x1) (Px.http1.effective_response_framing x0 x1) (Ok .none .none H) := by
  unfold _root_.http1.effective_response_framing Px.http1.effective_response_framing; prefine
theorem _root_.Px.http1.check_framing_cl.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http1.check_framing_cl x0 x1 x2) (Px.http1.check_framing_cl x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http1.check_framing_cl Px.http1.check_framing_cl; prefine
theorem _root_.Px.http1.check_framing_te.ref {H : Heap} {x0 : Bool} {x1 : _root_.http1.Version} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http1.check_framing_te x0 x1 x2) (Px.http1.check_framing_te x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http1.check_framing_te Px.http1.check_framing_te; prefine
theorem _root_.Px.http1.check_framing_host.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.http1.check_framing_host x0 x1) (Px.http1.check_framing_host x0 x1) (Ok .none .none H) := by
  unfold _root_.http1.check_framing_host Px.http1.check_framing_host; prefine
theorem _root_.Px.http1.check_framing_finalize.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Bool} {x5 : _root_.http1.Version}   :
    Refines Γ H (_root_.http1.check_framing_finalize x0 x1 x2 x3 x4 x5) (Px.http1.check_framing_finalize x0 x1 x2 x3 x4 x5) (Ok .none .none H) := by
  unfold _root_.http1.check_framing_finalize Px.http1.check_framing_finalize; prefine
end Ref
